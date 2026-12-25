#!/usr/bin/env python3
"""ClassIntel leveling sim (D-014 Phase 0, D-016). Ours, MIT. Not a WoWSims fork: it READS a WoWSims checkout.

Runs on the user's PC, not in a Code session (D-014). Python 3.9+, standard library only.

A model of a Retribution Paladin leveling: a string of pulls against same-level mobs, scored by seconds per
mob (time to kill + time to rest + travel + time lost to deaths). Its numbers are NOT advice and never go
into the add-on. Every input carries a label:
  sim         read from the user's WoWSims Forever checkout (MIT, github.com/wowsims/forever): creature stats by
              level (sim/core/base_stats_auto_gen.go CreatureStatsByLevel), Paladin crit per Agility at 60
              (CritPerAgiMaxLevel), every spell rank with its level, cost, cast time, cooldown and effects
              (base points, points per level, spell power coefficient: sim/core/spelldata/spells_auto_gen.go,
              ranks from sim/paladin/spell_data_auto_gen.go), how the seals, judgements, Holy Strike and
              Consecration use them (sim/paladin/*.go), the Paladin talent trees (ui/sim/talents/trees).
  levelstats  --levelstats CSV from make_levelstats.py: base Str/Agi/Sta/Int/Spi, base health and mana by
              class, race and level (CMaNGOS 1.12 tables + the Forever racials model, D-009 point 7).
  MODEL       a classic rule written here (armor formula, hit table, health from Stamina); named in RULES.
  PLACEHOLDER everything else, in PH, to be replaced or calibrated against E-19 (real kill, rest, deaths).

Usage (ClassIntel_Docs/archive/Leveling_Sim_Phase0.md, "Running it"):
  python levelsim.py selftest
  python levelsim.py rotation --wowsims PATH [--levelstats CSV]
  python levelsim.py beam --wowsims PATH [--levelstats CSV] [--from 10 --to 60] [--out DIR] [--resume]
  python levelsim.py check60 --wowsims PATH [--levelstats CSV]   (our model against WoWSims's own result)
  python levelsim.py estimate --wowsims PATH --ms1 1.33 --ms3 3.88 (full-run time from measured ms per sim)
Pause: create the file PAUSE in the --out folder; the run finishes its level, saves and waits. Delete it to go
on. Stop any time (Ctrl+C, a crash, a restart): --resume continues from the last saved level.
"""
import argparse, csv, json, math, os, random, re, sys, time
from concurrent.futures import ProcessPoolExecutor

VERSION = 2
# ---------------------------------------------------------------------------------------------- placeholders
PH = {
    'weapon_dps': lambda L: 2.5 + 0.75 * L,        # 2-hand leveling weapon (the M5 gear estimate is not built)
    'weapon_speed': 3.4,
    'gear_armor': lambda L: (30 if L < 40 else 50) * L,   # mail below 40, plate after (guess: about 3000 at 60)
    'gear_stats': lambda L: 1.5 * L,               # Str and Sta from leveling gear, each (guess: about 90 at 60)
    'miss': 5.0, 'mob_dodge': 5.0,                 # percent, same-level mob from behind (D-001: about 5% miss)
    'mob_crit': 5.0,                               # percent, a mob's crit on you
    'mob_miss': 5.0,                               # percent, a same-level mob's miss on you (MODEL, classic)
    'mob_dps_mult': 1.0,                           # calibrate against E-19 (calibrate command, later)
    'player_avoid': 10.0,                          # percent dodge + parry before Deflection
    'drink_per_sec': lambda L: 6 + 2.4 * L, 'eat_per_sec': lambda L: 5 + 2.0 * L,
    'rest_mana_pct': 40, 'rest_hp_pct': 50,
    'travel_seconds': 12.0,                        # walking to the next pull
    'death_seconds': 150,                          # run back and wait
    'heal_at_pct': 35,                             # cast a heal under this health share
    'humanoid_share': 0.5, 'undead_share': 0.15,   # of the mobs in a pull (Repentance, Turn Undead)
    'soc_ppm': 7.0, 'vindication_ppm': 5.0,        # procs a minute (classic numbers; WoWSims names 5 for Vindication)
    'gcd': 1.5, 'pulls': 12, 'dt': 0.1, 'max_fight': 180.0,
}
PLACEHOLDER_STATS = lambda L: {'str': 22 + 1.6 * L, 'agi': 18 + 0.9 * L, 'sta': 22 + 1.5 * L, 'int': 20 + 1.0 * L,
                               'spi': 21 + 1.1 * L, 'basehp': 20 + 14 * L, 'basemana': 30 + 18 * L}
RULES = ('armor: reduction = armor / (armor + 400 + 85 x attacker level); health: base + 1 per Stamina for the '
         'first 20, 10 after; mana: base + 1 per Intellect for the first 20, 15 after; attack power: 2 per '
         'Strength + 3 x level - 20; weapon hit: (weapon DPS + AP / 14) x speed; a crit doubles')

RANKED = ['SealOfRighteousness', 'JudgementOfRighteousness', 'SealOfCommand', 'SealOfCommandTriggered', 'HolyStrike',
          'Consecration', 'ConsecrationTriggered', 'HammerOfWrath', 'HolyLight', 'FlashOfLight', 'DivineProtection',
          'DivineShield', 'Judgement', 'Repentance', 'TurnUndead', 'LayOnHands', 'Exorcism']

# ---------------------------------------------------------------------------------------------- inputs
EFF = re.compile(r'\{ID: \d+, SpellID: \d+(?:, Index: (\d+))?, Type: dbcenums\.(\w+)(.*?)\},?\s*$', re.M)

def num(body, key, default=0.0):
    m = re.search(r'\b' + key + r': (-?[\d.]+)', body)
    return float(m.group(1)) if m else default

def parse_spells(src, ids):
    """Spell rows of sim/core/spelldata/spells_auto_gen.go for the IDs asked: level, cost, cast, cooldown, effects."""
    out = {}
    for chunk in src.split('\n\t{ID: ')[1:]:
        m = re.match(r'(\d+), Name: "([^"]+)"', chunk)
        if not m or int(m.group(1)) not in ids: continue
        chunk = chunk.split('\n\t{ID: ')[0]
        head = chunk.split('\n', 1)[0]
        row = {'id': int(m.group(1)), 'name': m.group(2), 'level': int(num(head, 'SpellLevel', 1)) or 1,
               'cast': num(head, 'CastTimeMs') / 1000, 'cd': max(num(head, 'CooldownMs'), num(head, 'CategoryCooldownMs')) / 1000,
               'dur': num(head, 'DurationMs') / 1000, 'cost': num(chunk, 'Cost'), 'effects': {}}
        for e in EFF.finditer(chunk):
            body = e.group(3)
            row['effects'][int(e.group(1) or 0)] = {
                'type': e.group(2), 'bp': num(body, 'BasePoints'), 'ppl': num(body, 'PPL'), 'base': num(body, 'BaseLevel', row['level']),
                'max': num(body, 'MaxLevel', 0), 'sp': num(body, 'SPCoef'), 'trigger': int(num(body, 'TriggerID')),
                'period': num(body, 'PeriodMs') / 1000}
        out[row['id']] = row
    return out

def eff_value(e, L):
    """An effect's points at character level L: base points + points per level, up to the effect's max level."""
    top = L if not e['max'] else min(L, e['max'])
    return e['bp'] + e['ppl'] * max(0, top - e['base'])

def eff_of(row, kind):
    for i in sorted(row['effects']):
        if row['effects'][i]['type'] == kind: return row['effects'][i]
    return None

def read_wowsims(root):
    rd = lambda p: open(os.path.join(root, p), encoding='utf-8').read()
    gen = rd('sim/core/base_stats_auto_gen.go')
    body = gen.split('var CreatureStatsByLevel', 1)[1].split('\n}', 1)[0]
    mobs = {}
    for m in re.finditer(r'(\d+):\s*\{Health: ([\d.]+), Armor: ([\d.]+), AutoAttackDps: ([\d.]+)', body):
        mobs[int(m.group(1))] = {'hp': float(m.group(2)), 'armor': float(m.group(3)), 'dps': float(m.group(4))}
    cpa = re.search(r'Class_ClassPaladin: ([\d.]+)', gen.split('var CritPerAgiMaxLevel', 1)[1])
    rating = {'hit': num(gen, 'HitRatingPerHitPercent', 10), 'crit': num(gen, 'CritRatingPerCritPercent', 14)}
    ranked = rd('sim/paladin/spell_data_auto_gen.go')
    lists = {}
    for key in RANKED:
        m = re.search(r'\b' + key + r':\s*spelldata\.Ranked\(([\d, ]+)\)', ranked)
        if m: lists[key] = [int(x) for x in m.group(1).split(',')]
    want = {i for v in lists.values() for i in v}
    src = rd('sim/core/spelldata/spells_auto_gen.go')
    rows = parse_spells(src, want)
    # the spells the seals point at (judgements, Seal of Command's proc), read in a second pass
    more = set()
    for i in lists.get('SealOfRighteousness', []) + lists.get('SealOfCommand', []):
        r = rows.get(i)
        if not r: continue
        if 2 in r['effects']: more.add(int(r['effects'][2]['bp']))
        if 0 in r['effects'] and r['effects'][0]['trigger']: more.add(r['effects'][0]['trigger'])
    rows.update(parse_spells(src, more - set(rows)))
    for i in list(more):
        r = rows.get(i)
        if r and r['name'] == 'Judgement of Command' and 0 in r['effects']: more.add(int(r['effects'][0]['bp']))
    rows.update(parse_spells(src, more - set(rows)))
    ranks = {k: sorted([rows[i] for i in v if i in rows], key=lambda r: r['level']) for k, v in lists.items()}
    tree = json.load(open(os.path.join(root, 'ui/sim/talents/trees/paladin.json'), encoding='utf-8'))
    ret = next(t for t in tree if t['name'] == 'Retribution')
    return {'mobs': mobs, 'ranks': ranks, 'rows': rows, 'tree': ret['talents'],
            'crit_per_agi': float(cpa.group(1)) if cpa else 0.0506, 'rating': rating, 'root': root}

def read_levelstats(path, race='Human', cls='PALADIN'):
    if not path: return None
    out = {}
    with open(path, newline='', encoding='utf-8') as f:
        for r in csv.DictReader(f):
            if r['class'].upper() == cls and r['race'].lower() == race.lower():
                out[int(r['level'])] = {k: float(r.get(k) or (1 if k.endswith('_mult') else 0)) for k in
                                        ('str', 'agi', 'sta', 'int', 'spi', 'basehp', 'basemana', 'hp_mult', 'mana_mult')}
    return out

# ---------------------------------------------------------------------------------------------- selftest data
def _tiny_row(i, name, level, cost=0, cast=0, cd=0, dur=0, effects=None):
    return {'id': i, 'name': name, 'level': level, 'cost': cost, 'cast': cast, 'cd': cd, 'dur': dur, 'effects': effects or {}}
def _e(t, bp, ppl=0, base=1, sp=0, trigger=0, period=0):
    return {'type': t, 'bp': bp, 'ppl': ppl, 'base': base, 'max': 0, 'sp': sp, 'trigger': trigger, 'period': period}
TINY_ROWS = {  # selftest only: invented round numbers, not game data
    1: _tiny_row(1, 'Seal of Righteousness', 1, 20, effects={0: _e('E_APPLY_AURA', 0), 2: _e('E_APPLY_AURA', 2)}),
    2: _tiny_row(2, 'Judgement of Righteousness', 1, effects={0: _e('E_SCHOOL_DAMAGE', 15, 3, sp=0.4), 2: _e('E_DUMMY', 300, 20)}),
    3: _tiny_row(3, 'Seal of Command', 20, 60, effects={0: _e('E_APPLY_AURA', 0, trigger=4), 2: _e('E_APPLY_AURA', 5)}),
    4: _tiny_row(4, 'Seal of Command', 20, effects={0: _e('E_WEAPON_PERCENT_DAMAGE', 70, sp=0.29)}),
    5: _tiny_row(5, 'Judgement of Command', 20, effects={0: _e('E_DUMMY', 6)}),
    6: _tiny_row(6, 'Judgement of Command', 20, effects={0: _e('E_SCHOOL_DAMAGE', 50, 4, 20, sp=0.43)}),
    7: _tiny_row(7, 'Holy Strike', 6, 25, cd=10, effects={0: _e('E_NORMALIZED_WEAPON_DMG', 10, 1.5, 6, 0.43), 1: _e('E_WEAPON_PERCENT_DAMAGE', 50)}),
    8: _tiny_row(8, 'Consecration', 20, 135, cd=8, dur=8, effects={2: _e('E_APPLY_AURA', 4, period=1)}),
    9: _tiny_row(9, 'Consecration', 20, effects={0: _e('E_SCHOOL_DAMAGE', 6), 1: _e('E_SCHOOL_DAMAGE', 12, sp=0.04)}),
    10: _tiny_row(10, 'Hammer of Wrath', 44, 295, 1, 6, effects={0: _e('E_SCHOOL_DAMAGE', 300, 3, 44, 0.43)}),
    11: _tiny_row(11, 'Holy Light', 1, 35, 2.5, effects={0: _e('E_HEAL', 40, 6, 1, 0.71)}),
    12: _tiny_row(12, 'Judgement', 4, 0, cd=10),
    13: _tiny_row(13, 'Divine Protection', 6, 0, cd=300, dur=6),
}
TINY = {
    'mobs': {L: {'hp': 40 + 72 * L, 'armor': 20 + 59 * L, 'dps': 0.9 + 1.2 * L} for L in range(1, 64)},
    'rows': TINY_ROWS, 'crit_per_agi': 0.05, 'root': None,
    'ranks': {'SealOfRighteousness': [TINY_ROWS[1]], 'JudgementOfRighteousness': [TINY_ROWS[2]], 'SealOfCommand': [TINY_ROWS[3]],
              'SealOfCommandTriggered': [TINY_ROWS[6]], 'HolyStrike': [TINY_ROWS[7]], 'Consecration': [TINY_ROWS[8]],
              'ConsecrationTriggered': [TINY_ROWS[9]], 'HammerOfWrath': [TINY_ROWS[10]], 'HolyLight': [TINY_ROWS[11]],
              'Judgement': [TINY_ROWS[12]], 'DivineProtection': [TINY_ROWS[13]]},
    'tree': [{'fieldName': n, 'location': {'rowIdx': r, 'colIdx': c}, 'maxPoints': m} for n, r, c, m in
             [('deflection', 0, 1, 5), ('benediction', 0, 2, 5), ('improvedJudgement', 1, 0, 2), ('conviction', 1, 1, 3),
              ('sanctifiedJudgement', 1, 2, 3), ('vindication', 2, 0, 3), ('sealOfCommand', 2, 2, 1), ('pursuitOfJustice', 2, 3, 2),
              ('eyeForAnEye', 3, 0, 2), ('sacredArbiter', 3, 1, 1), ('twohandedWeaponSpecialization', 3, 3, 3),
              ('repentance', 4, 1, 1), ('vengeance', 4, 2, 3), ('championOfTheLight', 5, 2, 5), ('unsealedWrath', 6, 1, 1)]],
}

# ---------------------------------------------------------------------------------------------- the model
MODELLED = {'deflection', 'benediction', 'improvedJudgement', 'conviction', 'sanctifiedJudgement', 'sealOfCommand',
            'twohandedWeaponSpecialization', 'vengeance', 'unsealedWrath', 'vindication', 'eyeForAnEye', 'pursuitOfJustice',
            'repentance', 'sacredArbiter', 'championOfTheLight'}
NOT_MODELLED = {  # why each Retribution talent outside MODELLED scores zero
    'unyieldingFaith': 'shortens fear and disorient on you; the model has no mobs that fear (a mob-ability table is missing)',
    'turnEvil': 'changes Turn Undead, which no WoWSims Retribution list casts; it would need Turn Undead in the rotation',
}

def rank_at(data, key, L):
    best = None
    for r in data['ranks'].get(key, []):
        if r['level'] <= L: best = r
    return best

def linked(data, row, idx=2):
    """The spell a seal's effect points at (its judgement), from the effect's base points."""
    e = row['effects'].get(idx) if row else None
    return data['rows'].get(int(e['bp'])) if e else None

class Kit:
    """Everything a fight needs at level L, worked out once per candidate."""
    def __init__(self, data, stats, L, tal, gear=None, target=None):
        t = lambda n: tal.get(n, 0)
        self.t = t; self.L = L
        st = dict((stats or {}).get(L) or PLACEHOLDER_STATS(L))
        g = gear or {}
        for k in ('str', 'sta'): st[k] += g.get(k, PH['gear_stats'](L))
        for k in ('agi', 'int', 'spi'): st[k] += g.get(k, 0)
        self.wdps = g.get('wdps', PH['weapon_dps'](L)); self.speed = g.get('speed', PH['weapon_speed'])
        self.two_hand = g.get('two_hand', True)
        self.ap = 2 * st['str'] + 3 * L - 20 + g.get('ap', 0)
        cpa = data['crit_per_agi'] if L >= 60 else data['crit_per_agi'] * 60 / max(L, 10)   # PLACEHOLDER below 60
        self.crit = 0.7 + st['agi'] * cpa + g.get('crit', 0) + t('conviction')
        self.sp = g.get('sp', 0) + (st['int'] * t('championOfTheLight') / 5 if t('championOfTheLight') else 0)
        sta, it = st['sta'], st['int']
        self.max_hp = (st['basehp'] + min(sta, 20) + max(sta - 20, 0) * 10) * st.get('hp_mult', 1)
        self.max_mana = (st['basemana'] + min(it, 20) + max(it - 20, 0) * 15) * st.get('mana_mult', 1)
        tgt = target or {}
        self.target = tgt
        miss = tgt.get('miss', PH['miss']) - max(0.0, g.get('hit', 0) - tgt.get('hit_lost', 0))
        self.hit = max(0.0, (100 - max(0.0, miss) - tgt.get('dodge', PH['mob_dodge'])) / 100)
        self.glance = tgt.get('glance', 0.0); self.glance_mult = tgt.get('glance_mult', 1.0)
        self.crit_lost = tgt.get('crit_lost', 0.0)
        self.mult = 1 + (0.02 * t('twohandedWeaponSpecialization') if self.two_hand else 0)
        self.cost_mult = 1 - 0.02 * t('benediction')
        self.avoid = (PH['player_avoid'] + t('deflection')) / 100
        armor = g.get('armor', PH['gear_armor'](L))
        self.my_arm = armor / (armor + 400 + 85 * L)
        self.sor = rank_at(data, 'SealOfRighteousness', L); self.jor = linked(data, self.sor)
        self.soc = rank_at(data, 'SealOfCommand', L) if t('sealOfCommand') else None
        self.soc_proc = data['rows'].get(self.soc['effects'][0]['trigger']) if self.soc and 0 in self.soc['effects'] else None
        joc = linked(data, self.soc)
        self.joc = linked(data, joc, 0) if joc else None
        self.jud = rank_at(data, 'Judgement', L)
        self.hs = rank_at(data, 'HolyStrike', L)
        self.con = rank_at(data, 'Consecration', L)
        cts = data['ranks'].get('ConsecrationTriggered', [])
        self.con_tick = cts[data['ranks']['Consecration'].index(self.con)] if self.con and len(cts) == len(data['ranks']['Consecration']) else None
        self.how = rank_at(data, 'HammerOfWrath', L)
        self.heal = rank_at(data, 'HolyLight', L)
        fol = rank_at(data, 'FlashOfLight', L)
        if fol: self.heal = fol if not self.heal else self.heal
        self.bubble = rank_at(data, 'DivineShield', L) or rank_at(data, 'DivineProtection', L)
        self.pacify = bool(self.bubble) and self.bubble['name'] == 'Divine Protection'   # it stops your attacks
        self.loh = rank_at(data, 'LayOnHands', L)
        self.rep = rank_at(data, 'Repentance', L) if t('repentance') else None
        self.uw = t('unsealedWrath') > 0 and self.soc is not None
        self.mob = data['mobs'][min(L, max(data['mobs']))]
        self.arm = self.mob_armor(tgt.get('armor', self.mob['armor']))
        self.vind = (3.5 * (L - 1) - 6) * t('vindication') / 3 / 14 if t('vindication') else 0.0   # mob AP -> dps
    def mob_armor(self, armor): return armor / (armor + 400 + 85 * self.L)
    def swing(self): return (self.wdps + self.ap / 14) * self.speed
    def norm(self): return (self.wdps + self.ap / 14) * (3.3 if self.two_hand else 2.4)

def fight_series(k, enemies, rng, pulls=None, dummy=None):
    """A string of pulls; returns kill, rest, travel and death seconds, mobs killed and damage done."""
    t_ = k.t; dt = PH['dt']
    hp, mana = k.max_hp, k.max_mana
    kill_t = rest_t = travel_t = 0.0; deaths = 0; killed = 0; dealt = 0.0
    bubble_ready = 0.0; loh_ready = 0.0; clock = 0.0; by = {}
    for _ in range(pulls or PH['pulls']):
        if dummy is None:
            if mana < k.max_mana * PH['rest_mana_pct'] / 100 or hp < k.max_hp * PH['rest_hp_pct'] / 100:
                r = max((k.max_mana - mana) / PH['drink_per_sec'](k.L), (k.max_hp - hp) / PH['eat_per_sec'](k.L))
                rest_t += r; clock += r; hp, mana = k.max_hp, k.max_mana
            tr = PH['travel_seconds'] / (1 + 0.075 * t_('pursuitOfJustice')); travel_t += tr; clock += tr
        mob_hp = k.mob['hp'] if dummy is None else float('inf')
        mobs = [mob_hp] * enemies
        out_of_fight = [0.0] * enemies          # Repentance: a humanoid kept out until this time
        vind_on = [False] * enemies
        if k.rep and enemies > 1 and rng.random() < PH['humanoid_share']:
            out_of_fight[enemies - 1] = k.rep['dur'] or 6.0
        t = 0.0; swing = 0.0; gcd = 0.0; jcd = 0.0; hcd = 0.0; ccd = 0.0; cast_end = -1.0; con_end = -1.0; con_next = 0.0
        seal = 'soc' if k.soc else 'sor'; echo = {'soc': 0, 'sor': 0}; veng = 0; veng_t = 0.0; immune = -1.0
        limit = PH['max_fight'] if dummy is None else dummy
        while any(h > 0 for h in mobs) and t < limit:
            tgt = next(i for i, h in enumerate(mobs) if h > 0)
            mult = k.mult * ((1 + 0.01 * t_('vengeance') * veng) if veng_t > t else 1)
            def deal(base, phys=True, i=None, can_crit=True, white=False, src='other'):
                nonlocal veng, veng_t, dealt
                if rng.random() > k.hit: return 0.0
                d = base * (1 - k.arm if phys else 1) * mult
                if white and rng.random() < k.glance: d *= k.glance_mult
                elif can_crit and rng.random() * 100 < k.crit - k.crit_lost:
                    d *= 2
                    if t_('vengeance'): veng = min(5, veng + 1); veng_t = t + 30
                j = tgt if i is None else i
                mobs[j] -= d; dealt += d; by[src] = by.get(src, 0.0) + d
                return d
            casting = t < cast_end or (k.pacify and t < immune)
            if t >= swing and not casting:
                swing = t + k.speed
                if deal(k.swing(), white=True, src='white') > 0 and k.vind and rng.random() < PH['vindication_ppm'] * k.speed / 60: vind_on[tgt] = True
                if seal == 'sor' and k.jor:
                    per = eff_of(k.jor, 'E_DUMMY')
                    hand, coef = (1.2, 0.12) if k.two_hand else (0.85 - 0.17 * max(0, 2.0 - k.speed), 0.1)
                    if per: deal(eff_value(per, k.L) / 100 * k.speed * hand + coef * k.sp, phys=False, src='Seal of Righteousness')
                if seal == 'soc' and k.soc_proc and rng.random() < PH['soc_ppm'] * k.speed / 60:
                    e = eff_of(k.soc_proc, 'E_WEAPON_PERCENT_DAMAGE')
                    deal((k.swing() + e['sp'] * k.sp) * e['bp'] / 100, phys=False, src='Seal of Command')
                if k.uw: echo[seal] = min(3, echo[seal] + 1)
            if t >= jcd and k.jud and not casting:
                jcd = t + (k.jud['cd'] or 10) - t_('improvedJudgement')
                jrow = k.jor if seal == 'sor' else k.joc
                e = eff_of(jrow, 'E_SCHOOL_DAMAGE') if jrow else None
                if e: deal(eff_value(e, k.L) + e['sp'] * k.sp, phys=False, src='Judgement')
                if t_('sanctifiedJudgement'):
                    srow = k.sor if seal == 'sor' else k.soc
                    if rng.random() < t_('sanctifiedJudgement') / 3: mana += 0.2 * t_('sanctifiedJudgement') * srow['cost'] * k.cost_mult
                srow = k.sor if seal == 'sor' else k.soc
                mana -= srow['cost'] * k.cost_mult      # seal again after judging it
            if t >= gcd and not casting:
                low = hp < k.max_hp * PH['heal_at_pct'] / 100
                if low and k.loh and t + clock >= loh_ready and dummy is None:
                    hp = k.max_hp; mana = 0.0; loh_ready = t + clock + (k.loh['cd'] or 3600); gcd = t + PH['gcd']
                elif low and k.bubble and t + clock >= bubble_ready and dummy is None:
                    immune = t + (k.bubble['dur'] or 8); bubble_ready = t + clock + (k.bubble['cd'] or 300); gcd = t + PH['gcd']
                elif low and k.heal and mana >= k.heal['cost'] and dummy is None:
                    mana -= k.heal['cost']; cast_end = t + (k.heal['cast'] or 1.5); gcd = cast_end
                    e = eff_of(k.heal, 'E_HEAL'); hp = min(k.max_hp, hp + eff_value(e, k.L) + e['sp'] * k.sp)
                elif k.how and mobs[tgt] < 0.2 * mob_hp and mana >= k.how['cost'] * k.cost_mult:
                    mana -= k.how['cost'] * k.cost_mult; gcd = t + max(PH['gcd'], k.how['cast'])
                    e = eff_of(k.how, 'E_SCHOOL_DAMAGE'); deal(eff_value(e, k.L) + e['sp'] * k.sp, phys=False, src='Hammer of Wrath')
                elif k.con and enemies > 1 and t >= ccd and mana >= k.max_mana * 0.10 + k.con['cost']:
                    mana -= k.con['cost'] * k.cost_mult; gcd = t + PH['gcd']; ccd = t + (k.con['cd'] or 8)
                    con_end = t + (k.con['dur'] or 8); con_next = t + 1.0
                elif k.hs and t >= hcd and mana >= k.hs['cost'] * k.cost_mult:
                    mana -= k.hs['cost'] * k.cost_mult; gcd = t + PH['gcd']; hcd = t + (k.hs['cd'] or 10)
                    e = eff_of(k.hs, 'E_NORMALIZED_WEAPON_DMG'); pct = eff_of(k.hs, 'E_WEAPON_PERCENT_DAMAGE')
                    base = (k.norm() + eff_value(e, k.L)) * (pct['bp'] / 100 if pct else 1) + e['sp'] * k.sp
                    deal(base * (1.2 if t_('sacredArbiter') else 1), src='Holy Strike')
                elif k.uw and seal == 'soc' and echo['soc'] >= 3 and jcd - t > (swing - t) + PH['gcd'] and mana >= k.sor['cost']:
                    mana -= k.sor['cost'] * k.cost_mult; gcd = t + PH['gcd']
                    for _ in range(echo['soc']):
                        if rng.random() < PH['soc_ppm'] * k.speed / 60:
                            e = eff_of(k.soc_proc, 'E_WEAPON_PERCENT_DAMAGE'); deal((k.swing() + e['sp'] * k.sp) * e['bp'] / 100, phys=False, src='Echo of Command')
                    echo['soc'] = 0; seal = 'sor'
                elif k.uw and seal == 'sor' and echo['sor'] >= 1 and mana >= k.soc['cost']:
                    mana -= k.soc['cost'] * k.cost_mult; gcd = t + PH['gcd']
                    per = eff_of(k.jor, 'E_DUMMY')
                    for _ in range(echo['sor']):
                        if per: deal(eff_value(per, k.L) / 100 * k.speed * 1.2 + 0.12 * k.sp, phys=False, src='Echo of Righteousness')
                    echo['sor'] = 0; seal = 'soc'
            if t < con_end and t >= con_next and k.con_tick:
                con_next += 1.0
                a, b = eff_of(k.con_tick, 'E_SCHOOL_DAMAGE'), k.con_tick['effects'].get(1)
                n = 0
                for i in range(enemies):
                    if mobs[i] > 0 and out_of_fight[i] <= t:
                        n += 1
                        deal((a['bp'] if a else 0) + ((b['bp'] + b['sp'] * k.sp) if b and n <= 4 else 0), phys=False, i=i, src='Consecration')
            if dummy is None and t >= immune:
                for i in range(enemies):
                    if mobs[i] > 0 and out_of_fight[i] <= t:
                        d = max(0.0, k.mob['dps'] - (k.vind if vind_on[i] else 0)) * PH['mob_dps_mult'] * (1 - k.my_arm) * (1 - k.avoid - PH['mob_miss'] / 100) * dt
                        hp -= d
                        if t_('eyeForAnEye'):
                            refl = d * PH['mob_crit'] / 100 * 2 * 0.05 * t_('eyeForAnEye')
                            mobs[i] -= refl; dealt += refl
                if hp <= 0: break
            t += dt
        kill_t += t; clock += t
        if hp <= 0:
            deaths += 1; clock += PH['death_seconds']; hp, mana = k.max_hp, k.max_mana
        else:
            killed += enemies
    total = kill_t + rest_t + travel_t + deaths * PH['death_seconds']
    return {'per_mob': total / max(1, killed), 'deaths': deaths, 'kill': kill_t, 'rest': rest_t, 'travel': travel_t, 'dealt': dealt, 'by': by}

def score(data, stats, L, talents, enemies, iterations, seed=1):
    """The leveling-speed score: seconds per mob (kill + rest + travel + deaths), lower is better; mean over iterations."""
    rng = random.Random(seed * 1000003 + L * 101 + enemies)
    k = Kit(data, stats, L, talents)
    res = [fight_series(k, enemies, rng) for _ in range(iterations)]
    keys = ('per_mob', 'deaths', 'kill', 'rest', 'travel')
    return {x: sum(r[x] for r in res) / len(res) for x in keys}

# ---------------------------------------------------------------------------------------------- talents and the beam
def legal_adds(tree, talents):
    spent = sum(talents.values())
    at = {(t['location']['rowIdx'], t['location']['colIdx']): t for t in tree}
    out = []
    for t in tree:
        n = t['fieldName']
        if talents.get(n, 0) >= t['maxPoints']: continue
        if spent < 5 * t['location']['rowIdx']: continue
        pre = t.get('prereqLocation')
        if pre:
            p = at.get((pre['rowIdx'], pre['colIdx']))
            if p and talents.get(p['fieldName'], 0) < p['maxPoints']: continue
        out.append(n)
    return out

def ret_build(L):
    """A plain all-Retribution build for the rotation table (not a recommendation)."""
    order = ['benediction'] * 5 + ['improvedJudgement'] * 2 + ['conviction'] * 3 + ['sealOfCommand'] + ['twohandedWeaponSpecialization'] * 3 + \
            ['deflection'] * 5 + ['vengeance'] * 3 + ['repentance'] + ['sanctifiedJudgement'] * 3 + ['unsealedWrath']
    tal = {}
    for n in order[:max(0, L - 9)]: tal[n] = tal.get(n, 0) + 1
    return tal

def _eval(args):
    data, stats, L, tal, enemies, iterations, seed = args
    if os.environ.get('LEVELSIM_TEST_CRASH') == '%d:%d' % (L, enemies):
        os._exit(9)                       # test hook: a crash in the middle of a level
    return score(data, stats, L, tal, enemies, iterations, seed)['per_mob']

def low_priority():
    """Idle priority on Windows, nice 10 elsewhere; workers inherit it."""
    try:
        if os.name == 'nt':
            import ctypes
            k32 = ctypes.windll.kernel32
            k32.SetPriorityClass(k32.GetCurrentProcess(), 0x40)     # IDLE_PRIORITY_CLASS
        else:
            os.nice(10)
        return True
    except Exception:
        return False

def default_workers():
    return max(1, (os.cpu_count() or 1) - 2)

def ck_path(out, enemies): return os.path.join(out, 'beam_ret_%de.json' % enemies)

def save_json(path, obj):
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f: json.dump(obj, f, sort_keys=True)
    os.replace(tmp, path)                  # never a half-written checkpoint

def wait_if_paused(out, say=print):
    p = os.path.join(out, 'PAUSE')
    if os.path.exists(p):
        say('paused: level saved. Delete %s to go on.' % p)
        while os.path.exists(p): time.sleep(1)
        say('going on')

def beam(data, stats, lo, hi, width, enemies, iterations, workers, out=None, resume=False, seed=1, sig=None, say=print):
    """Beam search, one talent point per level; with out, a checkpoint after every level."""
    beams, sims, start = [({}, 0.0, [])], 0, lo
    path = ck_path(out, enemies) if out else None
    if path and os.path.exists(path):
        ck = json.load(open(path, encoding='utf-8'))
        if not resume: raise SystemExit('%s exists: add --resume to go on from it, or use another --out folder' % path)
        if ck.get('sig') != sig: raise SystemExit('%s was made with other settings: %s' % (path, ck.get('sig')))
        beams = [(b[0], b[1], b[2]) for b in ck['beams']]; sims = ck['sims']; start = ck['level_done'] + 1
        say('resuming enemies %d from level %d' % (enemies, start))
    return beam_from(data, stats, start, hi, width, enemies, iterations, workers, beams, sims, path, out, seed, sig, say)

def beam_from(data, stats, start, hi, width, enemies, iterations, workers, beams, sims=0, path=None, out=None, seed=1, sig=None, say=print):
    ex = ProcessPoolExecutor(workers) if workers > 1 else None     # one pool for the whole run
    try:
        return _levels(data, stats, start, hi, width, enemies, iterations, ex, beams, sims, path, out, seed, sig, say)
    finally:
        if ex: ex.shutdown()

def _levels(data, stats, start, hi, width, enemies, iterations, ex, beams, sims, path, out, seed, sig, say):
    for L in range(start, hi + 1):
        seen = {}
        for tal, total, p in beams:
            for n in legal_adds(data['tree'], tal):
                t2 = dict(tal); t2[n] = t2.get(n, 0) + 1
                key = tuple(sorted(t2.items()))
                if key in seen and seen[key][1] <= total: continue
                seen[key] = (t2, total, p + [n])
        items = [seen[k] for k in sorted(seen)]
        jobs = [(data, stats, L, t2, enemies, iterations, seed) for t2, _, _ in items]
        if ex:
            scores = list(ex.map(_eval, jobs, chunksize=8))
        else:
            scores = [_eval(j) for j in jobs]
        sims += len(jobs) * iterations
        cands = [(t2, total + s, p) for (t2, total, p), s in zip(items, scores)]
        cands.sort(key=lambda c: (round(c[1], 9), c[2]))
        beams = cands[:width]
        if path:
            save_json(path, {'version': VERSION, 'sig': sig, 'level_done': L, 'sims': sims, 'seed': seed,
                             'beams': [[b[0], b[1], b[2]] for b in beams]})
            wait_if_paused(out, say)
    return beams, sims

# ---------------------------------------------------------------------------------------------- level 60 check
STAT_INDEX = {0: 'str', 1: 'agi', 2: 'sta', 3: 'int', 5: 'sp', 9: 'sp', 13: 'spi', 14: 'ap', 17: 'hit', 18: 'crit', 27: 'armor'}

def gear_from_wowsims(root, rating, gear_name='default'):
    """The stats of a WoWSims Retribution gear set: items and enchants summed (random suffixes and procs left out)."""
    names = json.load(open(os.path.join(root, 'sim/siml/names.json'), encoding='utf-8'))
    db = json.load(open(os.path.join(root, 'assets/database/db.json'), encoding='utf-8'))
    items = {i['id']: i for i in db['items']}
    ench = {e.get('effectId'): e for e in db.get('enchants', [])}
    g = {k: 0.0 for k in set(STAT_INDEX.values())}
    skipped = []
    text = open(os.path.join(root, 'ui/specs/paladin/retribution/gear_sets/%s.gear.siml' % gear_name), encoding='utf-8').read()
    for line in text.splitlines():
        parts = line.split()
        if len(parts) < 2 or parts[0] == 'siml': continue
        slot, rest = parts[0], ' '.join(parts[1:]).split('+')
        item_key = rest[0].strip()
        iid = names['items'].get(item_key)
        it = items.get(iid)
        if not it: skipped.append(item_key); continue
        so = it.get('scalingOptions', {}).get('0', {})
        for idx, v in so.get('stats', {}).items():
            k = STAT_INDEX.get(int(idx))
            if k: g[k] += v
        if slot == 'main_hand':
            g['wdps'] = (so.get('weaponDamageMin', 0) + so.get('weaponDamageMax', 0)) / 2 / it.get('weaponSpeed', 1)
            g['speed'] = it.get('weaponSpeed', 3.4); g['two_hand'] = it.get('handType') == 4
        for e_key in rest[1:]:
            eid = (names['enchants'].get(e_key.strip()) or {}).get('effectId')
            e = ench.get(eid)
            if not e: skipped.append(e_key.strip()); continue
            for idx, v in enumerate(e.get('unitStats', {}).get('stats', [])):
                k = STAT_INDEX.get(idx)
                if k and v: g[k] += v
    g['hit'] /= rating['hit']; g['crit'] /= rating['crit']     # ratings to percent (sim: base_stats_auto_gen.go)
    return g, skipped

def wowsims_result(root, key):
    txt = open(os.path.join(root, 'sim/paladin/retribution/TestRetribution.results'), encoding='utf-8').read()
    m = re.search(r'key: "' + re.escape(key) + r'"\s*value: \{\s*dps: ([\d.]+)', txt)
    return float(m.group(1)) if m else None

def talents_from_string(tree, s):
    return {t['fieldName']: int(c) for t, c in zip(tree, s) if c.isdigit() and int(c) > 0}

CHECK60_MISSING = ['weapon and enchant procs (Destiny, Crusader)', 'Seal of Fury and Seal of the Crusader', 'the Libram',
                   'Judgement of Command halved on a target that is not stunned', 'Echoes used on the next landed hit, not at the seal cast',
                   'mana regeneration in the fight', 'the WoWSims APL timings (we use our own simple order)']

def cmd_check60(data, stats, a, say=print):
    root = data['root']
    key = 'TestRetribution-Settings-Human-default-Default-default-NoBuffs-25.0yards-LongSingleTarget'
    ref = wowsims_result(root, key)
    src = open(os.path.join(root, 'sim/paladin/retribution/retribution_test.go'), encoding='utf-8').read()
    m = re.search(r'UnsealedWrathTalents = "([\d-]+)"', src)
    tal = talents_from_string(data['tree'], m.group(1).split('-')[2]) if m else ret_build(60)
    gear, skipped = gear_from_wowsims(root, data['rating'])
    target = {'armor': 3731, 'miss': 9.0, 'dodge': 6.5, 'glance': 0.40, 'glance_mult': 0.65, 'crit_lost': 1.8, 'hit_lost': 1.0}
    k = Kit(data, stats, 60, tal, gear=gear, target=target)
    rng = random.Random(7); runs = max(5, a.iterations)
    res = [fight_series(k, 1, rng, pulls=1, dummy=180.0) for _ in range(runs)]
    dps = sum(r['dealt'] for r in res) / 180.0 / runs
    by = {}
    for r in res:
        for src_, d in r['by'].items(): by[src_] = by.get(src_, 0.0) + d / 180.0 / runs
    say('WoWSims %s: %.1f DPS' % (key, ref or float('nan')))
    say('our model, same gear and talents, 180 s on a level 63 target: %.1f DPS' % dps)
    if ref: say('gap: %+.1f%% (goal: within 10%%)' % (100 * (dps - ref) / ref))
    say('our DPS by source: ' + ', '.join('%s %.1f' % (n, d) for n, d in sorted(by.items(), key=lambda x: -x[1])))
    say('not in our model yet: ' + '; '.join(CHECK60_MISSING))
    say('gear read: ' + ', '.join('%s %.0f' % (x, gear[x]) for x in sorted(gear) if isinstance(gear[x], float) and gear[x]))
    if skipped: say('not read (left out): ' + ', '.join(skipped))
    say('target (MODEL, classic +3 level table): ' + json.dumps(target, sort_keys=True))
    return dps, ref

# ---------------------------------------------------------------------------------------------- commands
def cmd_rotation(data, stats, a, say=print):
    say('level enemies build              sec/mob  kill_s  rest_s  deaths  ms/sim')
    for L in (10, 20, 30, 40, 50, 60):
        for enemies in (1, 3):
            for uw in (False, True):
                tal = ret_build(L)
                if uw and L < 40: continue          # Unsealed Wrath needs 30 points in the tree (row 7)
                if not uw: tal.pop('unsealedWrath', None)
                t0 = time.perf_counter(); s = score(data, stats, L, tal, enemies, a.iterations)
                ms = (time.perf_counter() - t0) * 1000 / a.iterations
                say(f'{L:5d} {enemies:7d} {"Unsealed Wrath" if uw else "no Unsealed Wrath":18s} {s["per_mob"]:7.1f} {s["kill"]:7.1f} {s["rest"]:7.1f} {s["deaths"]:7.2f} {ms:7.2f}')

def cmd_beam(data, stats, a, say=print):
    sig = 'v%d %s-%s beam %d it %d seed %d stats %s' % (VERSION, a.lo, a.hi, a.beam, a.iterations, a.seed, 'csv' if stats else 'placeholder')
    if a.out: os.makedirs(a.out, exist_ok=True)
    for enemies in (1, 3):
        t0 = time.perf_counter()
        beams, sims = beam(data, stats, a.lo, a.hi, a.beam, enemies, a.iterations, a.workers, a.out, a.resume, a.seed, sig, say)
        sec = time.perf_counter() - t0
        best = beams[0]
        say(f'enemies {enemies}: {sims} sims in {sec:.1f} s ({sec * 1000 / max(1, sims):.2f} ms per sim, {a.workers} workers)')
        say('  best order: ' + ', '.join(f'{L}:{n}' for L, n in zip(range(a.lo, a.hi + 1), best[2])))
        if a.out:
            save_json(os.path.join(a.out, 'best_ret_%de.json' % enemies), {'sig': sig, 'order': best[2], 'score': best[1], 'sims': sims,
                                                                          'seconds': sec, 'lo': a.lo, 'hi': a.hi, 'workers': a.workers})
    unmod = sorted({t['fieldName'] for t in data['tree']} - MODELLED)
    say('  not modelled (score zero): ' + (', '.join('%s (%s)' % (n, NOT_MODELLED.get(n, 'no reason written')) for n in unmod) or 'none'))

def cmd_estimate(data, stats, a, say=print):
    """The full run's time: the same search at iterations 1 (about 1/20 of the work), timed level by level here.

    Each level's sims at --iterations are priced at that level's measured ms per sim, scaled to the ms per sim
    the real run measured (--out best_ret_*e.json from the beam step, or --ms1 / --ms3) over the levels both ran."""
    total_h = 0.0
    for enemies, ms_given in ((1, a.ms1), (3, a.ms3)):
        per_level = []
        b, sims_before = [({}, 0.0, [])], 0
        for L in range(a.lo, a.hi + 1):
            t0 = time.perf_counter()
            b, sims = beam_from(data, stats, L, L, a.beam, enemies, 1, a.workers, b)
            per_level.append((L, sims, (time.perf_counter() - t0) * 1000 / max(1, sims)))
        ref = None
        if a.out and os.path.exists(os.path.join(a.out, 'best_ret_%de.json' % enemies)):
            bj = json.load(open(os.path.join(a.out, 'best_ret_%de.json' % enemies), encoding='utf-8'))
            if bj.get('seconds') and bj.get('sims'): ref = (bj['seconds'] * 1000 / bj['sims'], bj.get('lo', 10), bj.get('hi', 30))
        ms_real, lo_r, hi_r = ref or (ms_given, 10, 30)
        here = [ms for L, n, ms in per_level if lo_r <= L <= hi_r]
        scale = ms_real / (sum(here) / len(here)) if here else 1.0
        full = sum(n for _, n, _ in per_level) * a.iterations
        hours = sum(n * a.iterations * ms * scale for _, n, ms in per_level) / 3.6e6
        total_h += hours
        say(f'enemies {enemies}: {full} sims at {a.iterations} iterations, levels {a.lo}-{a.hi}; {hours:.2f} h for one spec '
            f'(at {ms_real:.2f} ms per sim over levels {lo_r}-{hi_r}, cost by level measured here)')
    say(f'one spec, both settings: {total_h:.2f} h; 27 specs (9 classes x 3): {27 * total_h:.1f} h, with one tree searched per spec')

def main(argv):
    p = argparse.ArgumentParser(description='ClassIntel leveling sim (D-014, D-016). Not advice.')
    p.add_argument('command', choices=['rotation', 'beam', 'selftest', 'check60', 'estimate'])
    p.add_argument('--wowsims'); p.add_argument('--levelstats'); p.add_argument('--race', default='Human')
    p.add_argument('--iterations', type=int, default=20); p.add_argument('--seed', type=int, default=1)
    p.add_argument('--from', dest='lo', type=int, default=10); p.add_argument('--to', dest='hi', type=int, default=30)
    p.add_argument('--beam', type=int, default=50); p.add_argument('--workers', type=int, default=default_workers())
    p.add_argument('--out', help='results folder: checkpoints, best orders, the PAUSE file')
    p.add_argument('--resume', action='store_true'); p.add_argument('--normal-priority', action='store_true')
    p.add_argument('--tiny', action='store_true', help='built-in invented data (tests only)')
    p.add_argument('--ms1', type=float, default=1.33); p.add_argument('--ms3', type=float, default=3.88)
    p.add_argument('--mob-dps-mult', type=float, default=PH['mob_dps_mult'], help='scales the mobs\' damage (calibration)')
    a = p.parse_args(argv[1:])
    PH['mob_dps_mult'] = a.mob_dps_mult
    if not a.normal_priority: low_priority()
    if a.command == 'selftest':
        a.iterations = 2; a.lo, a.hi, a.beam, a.workers = 10, 12, 5, 1
        cmd_rotation(TINY, None, a); cmd_beam(TINY, None, a)
        print('selftest: ok (tiny invented data: these numbers mean nothing)')
        return 0
    if a.tiny: data = TINY
    elif not a.wowsims: p.error('--wowsims PATH (a checkout of github.com/wowsims/forever) is needed')
    else: data = read_wowsims(a.wowsims)
    stats = read_levelstats(a.levelstats, a.race)
    if not stats: print('note: no --levelstats file, so base stats are PLACEHOLDER numbers')
    {'rotation': cmd_rotation, 'beam': cmd_beam, 'check60': cmd_check60, 'estimate': cmd_estimate}[a.command](data, stats, a)
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
