#!/usr/bin/env python3
"""ClassIntel leveling model by level band, every class (D-025). Ours, MIT. Not a WoWSims fork: it READS a WoWSims
Forever checkout (MIT, THIRD_PARTY.md) and our own ClassIntel/Data/Learn.lua.

Runs on the user's PC with the pause and resume script (D-025 point 6). Python 3.9+, standard library only.

What it does: for each class, the ways of playing a band allows (WAYS), each scored by seconds per mob (kill +
rest + travel + deaths) for 1 and 3 mobs at every level of the band, with gear as an input (weak, typical, good
weapon or wand). A way goes into the add-on's steps only if it wins at every gear level, and only for a band that
is calibrated against E-19 (point 3); `verdict` says which and `fit` calibrates. Until then nothing is exported.

Labels on every input:
  sim          WoWSims rows: creature health, armor and damage by level (CreatureStatsByLevel); every spell
               rank's cost, cast, cooldown, duration and effects (spells_auto_gen.go); Learn.lua's learn levels.
  levelstats   --levelstats CSV from make_levelstats.py (base stats, health and mana by class, race, level).
  MODEL        a classic rule written here (rage from damage, energy 10 a second, armor, hit table), in RULES.
  PLACEHOLDER  everything in PH: replaced or fitted from E-19 (`fit`) before a band is used.

Bands: 1 = levels 1-9 (no talents), 2 = 10-19 (talents start; later), ... Only band 1 is built.

  python bandsim.py selftest
  python bandsim.py run --band 1 --wowsims PATH --out DIR [--levelstats CSV] [--calib FILE] [--resume] [--workers N]
  python bandsim.py verdict --band 1 --out DIR [--calib FILE]
  python bandsim.py fit --band 1 --wowsims PATH --e19 ClassIntelCheck.lua --out DIR [--levelstats CSV]
  python bandsim.py estimate --band 1 --wowsims PATH
Pause: create PAUSE in DIR; the run finishes the class levels in flight, saves and waits. Delete it to go on.
Stop any time (Ctrl+C, a crash): --resume goes on from the last saved class and level.
"""
import argparse, json, math, os, random, re, sys, time, zlib
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levelsim as LS   # noqa: E402  parse_spells, eff_value, read_levelstats, low_priority, save_json, wait_if_paused
import fightlen as FL   # noqa: E402  wands, wand_dps (D-022)

VERSION = 1
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CLASSES = ('WARRIOR', 'PALADIN', 'ROGUE', 'HUNTER', 'MAGE', 'WARLOCK', 'PRIEST', 'DRUID', 'SHAMAN')
BANDS = {1: (1, 9)}
GEAR = {'weak': 0.75, 'typical': 1.0, 'good': 1.3}          # PLACEHOLDER: weapon or wand DPS x (M5 not built)
ENEMIES = (1, 3)
WAND_CLASSES = ('MAGE', 'WARLOCK', 'PRIEST')                # D-022
CLOTH, LEATHER, MAIL = 10, 20, 30                           # PLACEHOLDER armor per level

PH = {
    'melee_dps': lambda L: 2.5 + 0.75 * L, 'melee_speed': 3.0,      # a leveling weapon (same curve as levelsim)
    'caster_melee_dps': lambda L: 1.5 + 0.5 * L, 'caster_speed': 2.9,
    'bow_dps': lambda L: 2.0 + 0.65 * L, 'bow_speed': 2.8,
    'rogue_dual': 1.3,                                       # off hand on top of the main hand
    'armor': {'WARRIOR': MAIL, 'PALADIN': MAIL, 'ROGUE': LEATHER, 'HUNTER': LEATHER, 'MAGE': CLOTH,
              'WARLOCK': CLOTH, 'PRIEST': CLOTH, 'DRUID': LEATHER, 'SHAMAN': LEATHER},
    'reach_s': 3.0,                    # seconds before a pulled mob reaches a ranged class (as fightlen)
    'kite_s': 2.5,                     # Hunter: seconds of shooting won by Concussive Shot and a step back
    'mob_swing_s': 2.0,                # a mob's swing time, for Thorns and Lightning Shield charges
    'ooc_regen': lambda spi, L: spi / 5 + 2,  # mana a second out of combat, before drinking
    'rest_mana_pct': 40, 'rest_hp_pct': 50, 'heal_at_pct': 35,
    'travel_s': 12.0, 'death_s': 150.0, 'pulls': 10, 'iterations': 8, 'dt': 0.1, 'max_fight': 120.0,
    # fitted by `fit` (D-025): shared by every class in a band: mob_dps_mult (on CreatureStatsByLevel's damage by
    # level), drink_mult, eat_mult, travel_s; per class: dmg_mult (that class's spell and weapon math)
    'mob_dps_mult': 1.0, 'drink_mult': 1.0, 'eat_mult': 1.0, 'dmg_mult': 1.0,
    'tie_pct': 3.0,                    # a winner must beat the next way by this much, or it is a tie
    'calib_max_err': 20.0,
    # fights (or rests, or trips) a band needs before a setting counts as calibrated
    'need': {'travel_s': 30, 'mob_dps_mult': 40, 'drink_mult': 20, 'eat_mult': 20, 'class': 30},
}
RULES = ('rage: 7.5 x damage dealt / c and 2.5 x damage taken / c, c = 0.0091107836 L^2 + 3.225598133 L + 4.2652911 '
         '(classic); energy 10 a second, 100 max; armor: reduction = armor / (armor + 400 + 85 L); melee 5% miss and '
         '5% dodge, spells 4% miss (D-001); crits 5%, x2 melee, x1.5 spells; health base + 10 per Stamina over 20; '
         'mana base + 15 per Intellect over 20')

# ---------------------------------------------------------------------------------------------- inputs
TALENTS = {}   # {CLASS: talent names}: bought with points, never learned by level

def read_learn(path=None):
    """{CLASS: {spell: [(id, level), ...]}} from ClassIntel/Data/Learn.lua (generated from WoWSims, label sim)."""
    txt = open(path or os.path.join(ROOT, 'ClassIntel/Data/Learn.lua'), encoding='utf-8').read()
    out = {}
    for cls in CLASSES:
        m = re.search(r'\n  %s = \{(.*?)\n  \},' % cls, txt, re.S)
        if not m: continue
        talents = set(re.findall(r'\["([^"]+)"\] = \{ tree = ', m.group(1).split('spells = {', 1)[0]))
        body = m.group(1).split('spells = {', 1)[-1].split('long = {', 1)[0]
        out[cls] = {}
        TALENTS[cls] = talents
        for sm in re.finditer(r'\["([^"]+)"\] = \{ ((?:\{ \d+, \d+ \},? ?)+)\}', body):
            out[cls][sm.group(1)] = [(int(a), int(b)) for a, b in re.findall(r'\{ (\d+), (\d+) \}', sm.group(2))]
    return out

def read_data(root, learn_path=None):
    rd = lambda p: open(os.path.join(root, p), encoding='utf-8').read()
    gen = rd('sim/core/base_stats_auto_gen.go')
    body = gen.split('var CreatureStatsByLevel', 1)[1].split('\n}', 1)[0]
    mobs = {}
    for m in re.finditer(r'(\d+):\s*\{Health: ([\d.]+), Armor: ([\d.]+), AutoAttackDps: ([\d.]+)', body):
        mobs[int(m.group(1))] = {'hp': float(m.group(2)), 'armor': float(m.group(3)), 'dps': float(m.group(4))}
    learn = read_learn(learn_path)
    sham = rd('sim/shaman/spell_data_auto_gen.go')
    m = re.search(r'LightningShieldTriggered:\s*spelldata\.Ranked\(([\d, ]+)\)', sham)
    ls_trig = [int(x) for x in m.group(1).split(',')] if m else []
    ids = {i for c in learn.values() for v in c.values() for i, _ in v} | set(ls_trig)
    src = rd('sim/core/spelldata/spells_auto_gen.go')
    rows = LS.parse_spells(src, ids)
    for r in rows.values():                                # points per combo point (Eviscerate): not in parse_spells
        chunk = src.split('{ID: %d, Name' % r['id'], 1)[1].split('\n\t{ID: ')[0]
        pm = re.search(r'PointsPerResource: ([\d.]+)', chunk)
        r['ppr'] = float(pm.group(1)) if pm else 0.0
    # Rockbiter Weapon on Forever: each rank refers to a passive that adds attack power (A_MOD_ATTACK_POWER,
    # label sim; weapon_imbues.go RegisterRockbiterImbue). Read the passive rows through the ranks' RefIDs.
    refs = {}
    for i, _ in learn.get('SHAMAN', {}).get('Rockbiter Weapon', []):
        m = re.search(r'\{ID: %d, Name[^\n]*RefIDs: \[\]int32\{(\d+)' % i, src)
        if m: refs[i] = int(m.group(1))
    prow = LS.parse_spells(src, set(refs.values()))
    rb = {i: prow[j] for i, j in refs.items() if j in prow}
    d = {'mobs': mobs, 'rb_passive': rb, 'learn': learn, 'talents': {c: set(v) for c, v in TALENTS.items()}, 'rows': rows, 'ls_trig': ls_trig, 'wands': FL.wands(root)}
    return d

def tiny_data():
    """Invented data for the tests and selftest (no WoWSims needed): every spell the band-1 ways name, at level 1."""
    E = lambda kind, bp, period=0, ppl=0: {'type': kind, 'bp': bp, 'ppl': ppl, 'base': 1, 'max': 0, 'sp': 0, 'trigger': 0, 'period': period}
    kinds = {'cast': ('Fireball', 'Shadow Bolt', 'Smite', 'Wrath', 'Lightning Bolt', 'Firebolt'),
             'slow': ('Frostbolt',),
             'instant': ('Arcane Shot', 'Fire Blast', 'Earth Shock', 'Judgement of Righteousness', 'Thunder Clap'),
             'dot': ('Rend', 'Serpent Sting', 'Shadow Word: Pain', 'Moonfire', 'Immolate', 'Corruption', 'Bane of Agony')}
    rows, learn, nid = {}, {c: {} for c in CLASSES}, [1000]
    def add(cls, name, cost, cast=0.0, cd=0.0, dur=0.0, effects=None, ppr=0.0):
        nid[0] += 1; i = nid[0]
        rows[i] = {'id': i, 'name': name, 'level': 1, 'cast': cast, 'cd': cd, 'dur': dur, 'cost': cost, 'ppr': ppr,
                   'effects': dict(enumerate(effects or []))}
        learn[cls][name] = [(i, 1)]
    need = {'WARRIOR': ('Heroic Strike', 'Rend', 'Thunder Clap'), 'PALADIN': ('Seal of Righteousness', 'Judgement', 'Judgement of Righteousness', 'Holy Strike'),
            'ROGUE': ('Sinister Strike', 'Eviscerate'), 'HUNTER': ('Raptor Strike', 'Arcane Shot', 'Serpent Sting', 'Concussive Shot'),
            'MAGE': ('Frostbolt', 'Fireball', 'Fire Blast'), 'WARLOCK': ('Shadow Bolt', 'Immolate', 'Corruption', 'Bane of Agony', 'Summon Imp', 'Firebolt'),
            'PRIEST': ('Smite', 'Shadow Word: Pain', 'Power Word: Shield'), 'DRUID': ('Wrath', 'Moonfire', 'Thorns'),
            'SHAMAN': ('Lightning Bolt', 'Earth Shock', 'Lightning Shield', 'Rockbiter Weapon')}
    rage = {'WARRIOR'}
    for cls, names in need.items():
        for n in names:
            c = (150 if cls in rage else 40) if cls != 'ROGUE' else 40
            if n in kinds['slow']: add(cls, n, 20, cast=1.5, dur=5, effects=[E('E_APPLY_AURA', -40), E('E_SCHOOL_DAMAGE', 18, ppl=4)])
            elif n == 'Thorns': add(cls, n, 35, dur=600, effects=[E('E_APPLY_AURA', 3)])
            elif n == 'Concussive Shot': add(cls, n, 10, cd=12, dur=4, effects=[E('E_APPLY_AURA', -50)])
            elif n in kinds['cast']: add(cls, n, 20, cast=1.5, effects=[E('E_SCHOOL_DAMAGE', 20, ppl=4)])
            elif n in kinds['instant']: add(cls, n, c if cls in rage else 25, cd=6, effects=[E('E_SCHOOL_DAMAGE', 15, ppl=3)])
            elif n in kinds['dot']: add(cls, n, c if cls in rage else 20, dur=12, effects=[E('E_APPLY_AURA', 6, period=3, ppl=1)])
            elif n == 'Heroic Strike': add(cls, n, 150, effects=[E('E_WEAPON_DAMAGE_NOSCHOOL', 11)])
            elif n == 'Sinister Strike': add(cls, n, 45, effects=[E('E_NORMALIZED_WEAPON_DMG', 3)])
            elif n == 'Eviscerate': add(cls, n, 35, effects=[E('E_SCHOOL_DAMAGE', 3)], ppr=6)
            elif n == 'Raptor Strike': add(cls, n, 15, cd=6, effects=[E('E_WEAPON_DAMAGE', 5)])
            elif n == 'Holy Strike': add(cls, n, 15, cd=6, effects=[E('E_NORMALIZED_WEAPON_DMG', 5)])
            elif n == 'Judgement': add(cls, n, 10, cd=10)
            elif n == 'Power Word: Shield': add(cls, n, 30, dur=30, effects=[E('E_APPLY_AURA', 40, ppl=4)])
            else: add(cls, n, 20, dur=600)
    mobs = {L: {'hp': 40 + 12 * L, 'armor': 20 * L, 'dps': 2 + 0.6 * L} for L in range(1, 64)}
    return {'mobs': mobs, 'rows': rows, 'learn': learn, 'talents': {}, 'ls_trig': [], 'wands': [(20, 2, 10.0)], 'rb_passive': {}}

def load(root, learn=None):
    return tiny_data() if root == ':tiny' else read_data(root, learn)

def rank(D, cls, name, L):
    """The highest rank of a spell learned by level L, or None (label sim)."""
    best = None
    for i, lv in D['learn'].get(cls, {}).get(name, []):
        r = D['rows'].get(i)
        if r and lv <= L and (best is None or lv >= best[1]): best = (r, lv)
    return best[0] if best else None

def eff(r, kind):
    for i in sorted(r['effects']):
        if r['effects'][i]['type'] == kind: return r['effects'][i]
    return None

def direct(r, L):
    e = eff(r, 'E_SCHOOL_DAMAGE')
    return LS.eff_value(e, L) if e else 0.0

def dot(r, L):
    """(damage a tick, seconds a tick, ticks) of a periodic damage effect, or None."""
    for i in sorted(r['effects']):
        e = r['effects'][i]
        if e['type'] == 'E_APPLY_AURA' and e['period'] > 0 and e['bp'] > 0:
            n = max(1, int(round((r['dur'] or e['period']) / e['period'])))
            return LS.eff_value(e, L), e['period'], n
    return None

def wand_dps(D, L):
    class _W: pass
    w = _W(); w.wands = D['wands']
    return FL.wand_dps(w, L)

# ---------------------------------------------------------------------------------------------- stats
def stats_at(levelstats, cls, L):
    st = (levelstats or {}).get(cls, {}).get(L)
    if st: return dict(st)
    caster = cls in ('MAGE', 'WARLOCK', 'PRIEST')
    return {'str': (18 if caster else 23) + (0.5 if caster else 1.6) * L, 'agi': 18 + 0.9 * L, 'sta': 20 + 1.3 * L,
            'int': (23 if caster else 18) + (1.4 if caster else 0.8) * L, 'spi': (22 if caster else 20) + (1.4 if caster else 0.8) * L,
            'basehp': 20 + 14 * L, 'basemana': 0 if cls in ('WARRIOR', 'ROGUE') else 30 + 18 * L}

# ---------------------------------------------------------------------------------------------- the kit
RESOURCE = {'WARRIOR': 'rage', 'ROGUE': 'energy'}

class Kit:
    def __init__(self, D, cls, L, gear='typical', levelstats=None, P=None):
        P = P or PH
        self.P, self.cls, self.L = P, cls, L
        st = stats_at(levelstats, cls, L)
        g = GEAR[gear]
        self.res = RESOURCE.get(cls, 'mana')
        sta, it = st['sta'], st['int']
        self.max_hp = st['basehp'] + min(sta, 20) + max(sta - 20, 0) * 10
        self.max_mana = (st['basemana'] + min(it, 20) + max(it - 20, 0) * 15) if self.res == 'mana' else 0
        self.spi = st['spi']
        melee_cls = cls in ('WARRIOR', 'PALADIN', 'ROGUE', 'SHAMAN')
        self.ap = (2 * st['str'] + 3 * L - 20) if cls in ('WARRIOR', 'PALADIN', 'SHAMAN', 'DRUID') else (st['str'] + st['agi'] + 2 * L - 20)
        self.ap = max(0.0, self.ap)
        if melee_cls or cls == 'HUNTER':
            self.wdps, self.speed = P['melee_dps'](L) * g, P['melee_speed']
        else:
            self.wdps, self.speed = P['caster_melee_dps'](L) * g, P['caster_speed']
        if cls == 'ROGUE': self.wdps *= P['rogue_dual']; self.speed = 2.0
        self.bow = (P['bow_dps'](L) * g, P['bow_speed']) if cls == 'HUNTER' else None
        self.mob = D['mobs'][min(L, max(D['mobs']))]
        self.mob_arm = self.mob['armor'] / (self.mob['armor'] + 400 + 85 * L)
        a = P['armor'][cls] * L
        self.my_arm = a / (a + 400 + 85 * L)
        self.D = D
        self.sp = {}
        for name in D['learn'].get(cls, {}):
            if name in D.get('talents', {}).get(cls, ()) and band_of(L) == 1: continue   # band 1: no talents
            r = rank(D, cls, name, L)
            if r: self.sp[name] = r
        self.wand = wand_dps(D, L) * g if cls in WAND_CLASSES else 0.0
        self.rb_ap = 0.0
        rb = self.sp.get('Rockbiter Weapon')
        if rb and rb['id'] in D.get('rb_passive', {}):
            pr = D['rb_passive'][rb['id']]
            e = next((pr['effects'][i] for i in sorted(pr['effects'])), None)
            self.rb_ap = LS.eff_value(e, L) if e else 0.0
    def has(self, n): return n in self.sp
    def swing(self, extra_ap=0.0): return (self.wdps + (self.ap + extra_ap) / 14) * self.speed
    def rage_c(self): L = self.L; return 0.0091107836 * L * L + 3.225598133 * L + 4.2652911

# ---------------------------------------------------------------------------------------------- one fight
class Fight:
    """The state a way of playing reads: s.t, s.res (mana, rage or energy), s.cp, s.mana_pct, s.alive, s.melee,
    s.ready(spell), s.on(dot), s.pull (the first GCD), s.has(spell)."""
    LONG = ('ls', 'ls_charges', 'rb', 'thorns', 'thorns_dmg')     # buffs that last minutes: carried from one pull to the next

    def __init__(self, k, enemies, rng, hp, mana, keep=None):
        self.k, self.rng, self.n = k, rng, enemies
        self.mobs = [k.mob['hp']] * enemies
        self.t = 0.0; self.hp = hp; self.res = mana if k.res == 'mana' else 0.0
        if k.res == 'energy': self.res = 100.0
        self.cp = 0; self.cd = {}; self.dots = {}; self.gcd = 0.0; self.cast_end = -1.0; self.cast = None
        self.swing_at = 0.0; self.queued = None; self.shoot_at = 0.0; self.pet_at = 1.0
        self.shield = 0.0; self.buffs = dict(keep or {}); self.casts = 0; self.last_cast = -99.0
        self.reach = 0.0 if k.cls in ('WARRIOR', 'PALADIN', 'ROGUE', 'SHAMAN') else k.P['reach_s']
        if k.cls == 'SHAMAN': self.reach = 0.0
        self.dealt = 0.0; self.mode = None
    @property
    def alive(self): return sum(1 for h in self.mobs if h > 0)
    @property
    def melee(self): return self.t >= self.reach
    @property
    def mana_pct(self): return 100 * self.res / self.k.max_mana if self.k.max_mana else 0
    @property
    def pull(self): return self.casts == 0
    def has(self, n): return self.k.has(n)
    def ready(self, n, group=None):
        return self.k.has(n) and self.cd.get(group or n, 0) <= self.t and self.cost_ok(n)
    def cost(self, n):
        c = self.k.sp[n]['cost']
        return c / 10 if self.k.res == 'rage' else c
    def cost_ok(self, n): return self.res >= self.cost(n)
    def on(self, n): return self.dots.get((n, self.tgt()), -1) > self.t
    def tgt(self):
        for i, h in enumerate(self.mobs):
            if h > 0: return i
        return 0
    def hit(self, base, phys, i=None, spell=False):
        k, rng = self.k, self.rng
        if rng.random() < (0.04 if spell else 0.10): return 0.0
        d = base * (1 - k.mob_arm if phys else 1) * k.P['dmg_mult']
        if rng.random() < 0.05: d *= 1.5 if spell else 2.0
        j = self.tgt() if i is None else i
        if self.mobs[j] > 0:
            self.mobs[j] -= d; self.dealt += d
        return d

def rage_gain(f, dealt=0.0, taken=0.0):
    k = f.k
    if k.res != 'rage': return
    f.res = min(100.0, f.res + (7.5 * dealt + 2.5 * taken) / k.rage_c())

# A way of playing: a function (fight) -> spell name to use now, 'wand', 'melee' or None (wait / auto attacks).
# Spells unknown at the level are skipped by `ready`, so a way falls back to what it has.
def _filler(f, names):
    for n in names:
        if f.ready(n): return n
    return None

def w_warrior_hs(f):
    return 'Heroic Strike' if f.ready('Heroic Strike') and f.queued is None else None
def w_warrior_rend(f):
    if f.ready('Rend') and not f.on('Rend'): return 'Rend'
    return w_warrior_hs(f)
def w_warrior_tc(f):
    if f.alive > 1 and f.ready('Thunder Clap'): return 'Thunder Clap'
    return w_warrior_rend(f)
def w_paladin_seal(f):
    if f.ready('Seal of Righteousness') and not f.buffs.get('seal', -1) > f.t: return 'Seal of Righteousness'
    return None
def w_paladin_judge(f):
    if f.buffs.get('seal', -1) > f.t and f.ready('Judgement'): return 'Judgement'
    return w_paladin_seal(f)
def w_paladin_strike(f):
    n = w_paladin_judge(f)
    if n: return n
    return 'Holy Strike' if f.ready('Holy Strike') else None
def w_rogue(at):
    def w(f):
        if f.cp >= at and f.ready('Eviscerate'): return 'Eviscerate'
        if f.cp < 5 and f.ready('Sinister Strike'): return 'Sinister Strike'
        return None
    return w
def w_hunter_auto(f):
    if f.melee and f.ready('Raptor Strike'): return 'Raptor Strike'
    return None
def w_hunter_arcane(f):
    if not f.melee and f.ready('Arcane Shot'): return 'Arcane Shot'
    return w_hunter_auto(f)
def w_hunter_sting(f):
    if not f.melee and f.ready('Serpent Sting') and not f.on('Serpent Sting'): return 'Serpent Sting'
    return w_hunter_arcane(f)
def w_caster(names, dots=(), wand_below=0.0, opener=0, shield=False, end='wand'):
    """A caster's way: dots first, then the filler names; the wand (or melee) once mana is under wand_below %
    of max, or after `opener` filler casts (0: never by count)."""
    def w(f):
        if shield and f.ready('Power Word: Shield') and f.shield <= 0 and f.buffs.get('ws', -1) <= f.t: return 'Power Word: Shield'
        for n in dots:
            if f.ready(n) and not f.on(n): return n
        by_count = opener and f.casts >= opener + len([n for n in dots if f.has(n)])
        if by_count or f.mana_pct < wand_below:
            return end
        n = _filler(f, names)
        return n or end
    return w
def w_hunter_kite(f):
    # before the pet: Serpent Sting and Arcane Shot while the mob runs in, then Concussive Shot and a step back for
    # more shots each time it is ready (PLACEHOLDER kite_s); melee only while it is not
    if f.melee and f.ready('Concussive Shot'): return 'Concussive Shot'
    return w_hunter_sting(f)
def w_druid_thorns(f):
    if f.ready('Thorns') and not f.buffs.get('thorns', -1) > f.t: return 'Thorns'
    return 'melee'
def w_shaman_melee(f):
    if f.ready('Lightning Shield') and not f.buffs.get('ls', -1) > f.t: return 'Lightning Shield'
    if f.ready('Rockbiter Weapon') and not f.buffs.get('rb', -1) > f.t: return 'Rockbiter Weapon'
    return None
def w_shaman_es(f):
    n = w_shaman_melee(f)
    if n: return n
    return 'Earth Shock' if f.ready('Earth Shock', 'shock') else None
def w_shaman_bolt(f):
    n = w_shaman_melee(f)
    if n: return n
    if f.pull and f.ready('Lightning Bolt'): return 'Lightning Bolt'
    if f.ready('Earth Shock', 'shock'): return 'Earth Shock'
    return None

# the ways of playing, per class and band: (key, plain words, function). Band 1 = levels 1-9.
# Planned for band 2 (10-19), Warrior: Sunder Armor (learned at 10) at 0, 1, 2, 3 and 5 stacks before Heroic Strike
# only; Hunter: the pet (Bite and Claw, from 10) with and without kiting. Shaman: Rockbiter against Flametongue Weapon, each at weak / typical / good gear and
# at fast, middle and slow weapon speeds (Forever: Rockbiter adds flat attack power; Flametongue adds fire damage on
# every main-hand hit scaled by swing speed; weapon_imbues.go). Frostbrand joins at 20 and Windfury at 30: an imbue
# is offered only from the level the learn table gives (rank() never returns a spell above the level).
WAYS = {
    1: {
        'WARRIOR': [('hs', 'melee and Heroic Strike when you have the rage', w_warrior_hs),
                    ('rend', 'Rend first, then Heroic Strike', w_warrior_rend),
                    ('tc', 'Thunder Clap with several enemies, Rend, Heroic Strike', w_warrior_tc)],
        'PALADIN': [('seal', 'Seal of Righteousness and melee', w_paladin_seal),
                    ('judge', 'Seal, Judgement when ready, Seal again', w_paladin_judge),
                    ('strike', 'Seal, Judgement and Holy Strike', w_paladin_strike)],
        'ROGUE': [('evis5', 'Sinister Strike to 5 combo points, then Eviscerate', w_rogue(5)),
                  ('evis3', 'Eviscerate at 3 combo points', w_rogue(3))],
        'HUNTER': [('auto', 'Auto Shot, then melee with Raptor Strike', w_hunter_auto),
                   ('arcane', 'Arcane Shot while it comes, then melee', w_hunter_arcane),
                   ('sting', 'Serpent Sting and Arcane Shot while it comes, then melee', w_hunter_sting),
                   ('kite', 'Serpent Sting and Arcane Shot, then Concussive Shot and step back to shoot again', w_hunter_kite)],
        'MAGE': [('fireball', 'Fireball until your mana runs out, then the wand', w_caster(('Fireball',))),
                 ('frostbolt', 'Frostbolt (it slows the enemy) until your mana runs out, then the wand', w_caster(('Frostbolt', 'Fireball'))),
                 ('bolt_wand', 'two bolts, then finish with the wand', w_caster(('Frostbolt', 'Fireball'), opener=2)),
                 ('blast', 'Fire Blast when ready, your bolt, then the wand at half mana', w_caster(('Fire Blast', 'Frostbolt', 'Fireball'), wand_below=50))],
        'WARLOCK': [('bolt', 'Shadow Bolt until your mana runs out, then the wand', w_caster(('Shadow Bolt',))),
                    ('dots_wand', 'Immolate, Corruption and Agony, then the wand', w_caster(('Shadow Bolt',), dots=('Immolate', 'Corruption', 'Bane of Agony'), opener=0, wand_below=101)),
                    ('dots_bolt', 'the damage over time spells, then Shadow Bolt', w_caster(('Shadow Bolt',), dots=('Immolate', 'Corruption', 'Bane of Agony')))],
        'PRIEST': [('smite', 'Smite until your mana runs out, then the wand', w_caster(('Smite',), shield=True)),
                   ('pain_wand', 'Shadow Word: Pain, then the wand', w_caster(('Smite',), dots=('Shadow Word: Pain',), wand_below=101, shield=True)),
                   ('smite_pain', 'Smite, Shadow Word: Pain, Smite', w_caster(('Smite',), dots=('Shadow Word: Pain',), shield=True))],
        'DRUID': [('wrath', 'Wrath until your mana runs out, then melee', w_caster(('Wrath',), end='melee')),
                  ('moon', 'Moonfire, then Wrath', w_caster(('Wrath',), dots=('Moonfire',), end='melee')),
                  ('wrath_melee', 'two Wraths, then melee', w_caster(('Wrath',), opener=2, end='melee')),
                  ('thorns_melee', 'Thorns on yourself, then melee', w_druid_thorns)],
        'SHAMAN': [('melee', 'Rockbiter Weapon, Lightning Shield and melee', w_shaman_melee),
                   ('shock', 'melee and Earth Shock when ready', w_shaman_es),
                   ('bolt', 'Lightning Bolt to pull, Earth Shock, then melee', w_shaman_bolt)],
    },
}

def use(f, n):
    """Use spell n now (the way chose it): pay, start its cooldown and GCD, deal its effect."""
    k, t = f.k, f.t
    if n in ('wand', 'melee'):
        return
    r = k.sp[n]
    f.res -= f.cost(n); f.casts += 1; f.last_cast = t
    group = 'shock' if n.endswith('Shock') and k.cls == 'SHAMAN' else n
    if r['cd']: f.cd[group] = t + r['cd']
    cast = max(0.0, r['cast'])
    f.gcd = t + max(1.5 if k.res != 'energy' else 1.0, cast)
    if cast > 0:
        f.cast_end = t + cast; f.cast = n; return
    land(f, n)

SLOWS = ('Frostbolt',)    # spells whose slow is modelled (A_MOD_DECREASE_SPEED); Concussive Shot is kiting
def P_of(f): return f.k.P

def land(f, n):
    k, L, r = f.k, f.k.L, f.k.sp[n]
    t = f.t
    if n == 'Heroic Strike': f.queued = n; return
    if n == 'Seal of Righteousness': f.buffs['seal'] = t + (r['dur'] or 30); return
    if n == 'Judgement':
        jr = k.sp.get('Judgement of Righteousness')
        if jr: f.hit(direct(jr, L), False, spell=True)
        f.buffs['seal'] = -1; return
    if n == 'Thorns':
        e = eff(r, 'E_APPLY_AURA'); f.buffs['thorns'] = t + (r['dur'] or 600); f.buffs['thorns_dmg'] = LS.eff_value(e, L) if e else 0
        return
    if n == 'Concussive Shot':
        f.reach = t + P_of(f)['kite_s']; return
    if n == 'Lightning Shield': f.buffs['ls'] = t + (r['dur'] or 600); f.buffs['ls_charges'] = 3; return
    if n == 'Rockbiter Weapon': f.buffs['rb'] = t + 300; return
    if n == 'Power Word: Shield':
        e = eff(r, 'E_APPLY_AURA'); f.shield = LS.eff_value(e, L) if e else 0.0; f.buffs['ws'] = t + 15; return
    if n == 'Sinister Strike':
        e = eff(r, 'E_NORMALIZED_WEAPON_DMG'); f.hit(k.swing() + (LS.eff_value(e, L) if e else 0), True); f.cp = min(5, f.cp + 1); return
    if n == 'Eviscerate':
        e = eff(r, 'E_SCHOOL_DAMAGE'); base = (LS.eff_value(e, L) if e else 0) + r.get('ppr', 0) * f.cp
        f.hit(base, True); f.cp = 0; return
    if n == 'Raptor Strike':
        e = eff(r, 'E_WEAPON_DAMAGE'); f.hit(k.swing() + (LS.eff_value(e, L) if e else 0), True); return
    if n == 'Holy Strike':
        e = eff(r, 'E_NORMALIZED_WEAPON_DMG'); pct = eff(r, 'E_WEAPON_PERCENT_DAMAGE')
        f.hit((k.swing() + (LS.eff_value(e, L) if e else 0)) * (pct['bp'] / 100 if pct else 1), True); return
    if n == 'Thunder Clap':
        for i in range(f.n):
            if f.mobs[i] > 0: f.hit(direct(r, L), False, i=i, spell=True)
        return
    slow = next((e for e in r['effects'].values() if e['type'] == 'E_APPLY_AURA' and e['bp'] < 0 and e['period'] == 0
                 and n in SLOWS), None)
    if slow and not f.melee:
        # a slow that lands before the mob reaches you keeps it off longer: it covers the rest of the way at (1 - p)
        p_ = min(0.9, -slow['bp'] / 100.0); left = f.reach - t
        f.reach += min(r['dur'] or 0, left / (1 - p_)) * p_
    dt = dot(r, L)
    if dt:
        f.dots[(n, f.tgt())] = t + dt[1] * dt[2]
        f.dots[(n, f.tgt(), 'tick')] = (dt[0], dt[1], t + dt[1])
    d = direct(r, L)
    if d: f.hit(d, False, spell=True)

def fight(k, way, enemies, rng, hp, mana, keep=None):
    """One pull: returns (seconds, health left, mana left, died, long buffs left with their seconds to run)."""
    f = Fight(k, enemies, rng, hp, mana, keep)
    P, dt = k.P, k.P['dt']
    imp = k.sp.get('Firebolt') if k.cls == 'WARLOCK' and k.has('Summon Imp') else None
    while f.alive and f.t < P['max_fight']:
        t = f.t
        if f.cast and t >= f.cast_end:
            n = f.cast; f.cast = None; land(f, n)
        busy = f.cast is not None
        # auto attacks: melee once in reach, the bow before (Hunter), the wand when the way says so
        choice = way(f) if (t >= f.gcd and not busy) else None
        if choice and choice not in ('wand', 'melee'):
            use(f, choice); busy = f.cast is not None
        wanding = choice == 'wand' and k.wand > 0
        if choice == 'wand' and k.wand <= 0: choice = 'melee'
        if wanding and not busy and t >= f.shoot_at:
            f.shoot_at = t + 1.5; f.hit(k.wand * 1.5, False, spell=True); f.gcd = t + 1.5
        if k.bow and not f.melee and not busy and t >= f.shoot_at:
            f.shoot_at = t + k.bow[1]; f.hit((k.bow[0] + k.ap / 14) * k.bow[1], True)
        if choice: f.mode = choice
        caster_idle = k.cls in ('MAGE', 'WARLOCK', 'PRIEST', 'DRUID') and f.mode != 'melee'
        if f.melee and not busy and not wanding and not caster_idle and t >= f.swing_at:
            f.swing_at = t + k.speed
            base = k.swing(k.rb_ap if f.buffs.get('rb', -1) > t else 0.0)
            if f.queued == 'Heroic Strike':
                e = eff(k.sp['Heroic Strike'], 'E_WEAPON_DAMAGE_NOSCHOOL'); base += LS.eff_value(e, k.L) if e else 0
                f.res -= f.cost('Heroic Strike'); f.queued = None
                f.hit(base, True)
            else:
                d = f.hit(base, True); rage_gain(f, dealt=d)
        # damage over time
        for key, v in list(f.dots.items()):
            if len(key) == 3 and v[2] <= t:
                n, i = key[0], key[1]
                if f.dots.get((n, i), -1) >= t - 1e-9 and f.mobs[i] > 0:
                    d = v[0] * P['dmg_mult']; f.mobs[i] -= d; f.dealt += d
                    f.dots[key] = (v[0], v[1], v[2] + v[1])
                else:
                    del f.dots[key]
        if imp and t >= f.pet_at:
            f.pet_at = t + max(2.0, imp['cast'] or 2.0)
            f.hit(direct(imp, k.L), False, spell=True)
        # energy
        if k.res == 'energy': f.res = min(100.0, f.res + 10 * dt)
        # the mobs hit back once they reach you
        if f.melee:
            for i in range(f.n):
                if f.mobs[i] > 0:
                    d = k.mob['dps'] * P['mob_dps_mult'] * (1 - k.my_arm) * 0.9 * dt
                    if f.shield > 0:
                        a = min(f.shield, d); f.shield -= a; d -= a
                    f.hp -= d; rage_gain(f, taken=d)
                    swing = f.rng.random() < dt / P['mob_swing_s']   # this tick holds one of the mob's swings
                    if swing and f.buffs.get('thorns', -1) > t:
                        d2 = f.buffs.get('thorns_dmg', 0) * P['dmg_mult']; f.mobs[i] -= d2; f.dealt += d2
                    ls = f.buffs.get('ls', -1) > t and f.buffs.get('ls_charges', 0) > 0
                    if ls and swing:
                        trig = k.D['rows'].get(k.D['ls_trig'][0]) if k.D['ls_trig'] else None
                        f.buffs['ls_charges'] -= 1
                        if trig: f.hit(direct(trig, k.L), False, i=i, spell=True)
            # a heal when low, if the class has one and the mana
            heal = next((k.sp[h] for h in ('Lesser Heal', 'Healing Touch', 'Healing Wave', 'Holy Light') if h in k.sp), None)
            if heal and not busy and t >= f.gcd and f.hp < k.max_hp * P['heal_at_pct'] / 100 and f.res >= heal['cost']:
                e = eff(heal, 'E_HEAL'); f.res -= heal['cost']; f.gcd = t + max(1.5, heal['cast'])
                f.cast_end = t + heal['cast']
                f.hp = min(k.max_hp, f.hp + (LS.eff_value(e, k.L) if e else 0))
            if f.hp <= 0: return f.t, 0.0, f.res, True, {}
        f.t += dt
    keep = {b: (v - f.t if b not in ('ls_charges', 'thorns_dmg') else v) for b, v in f.buffs.items() if b in Fight.LONG}
    return f.t, f.hp, (f.res if k.res == 'mana' else 0.0), f.hp <= 0, keep

def series(k, way, enemies, rng):
    """A string of pulls, scored by seconds per mob (kill + rest + travel + deaths)."""
    P = k.P
    hp, mana = k.max_hp, k.max_mana
    kill = rest = travel = lost = used = 0.0; deaths = killed = 0; keep = {}
    for _ in range(P['pulls']):
        gap = 0.0
        low_m = k.max_mana and mana < k.max_mana * P['rest_mana_pct'] / 100
        if low_m or hp < k.max_hp * P['rest_hp_pct'] / 100:
            drink = LS.PH['drink_per_sec'](k.L) * P['drink_mult']; eat = LS.PH['eat_per_sec'](k.L) * P['eat_mult']
            r = max((k.max_mana - mana) / drink if k.max_mana else 0, (k.max_hp - hp) / eat)
            rest += r; hp, mana = k.max_hp, k.max_mana; gap += r
        tr = P['travel_s']; travel += tr; gap += tr
        keep = {b: (v - gap if b not in ('ls_charges', 'thorns_dmg') else v) for b, v in keep.items()}
        if k.max_mana: mana = min(k.max_mana, mana + P['ooc_regen'](k.spi, k.L) * tr)
        hp_before, mana_before = hp, mana
        s, hp, mana, died, keep = fight(k, way, enemies, rng, hp, mana, keep)
        kill += s
        lost += 100 * (hp_before - (0 if died else hp)) / k.max_hp
        if k.max_mana: used += 100 * max(0.0, mana_before - mana) / k.max_mana
        if died:
            deaths += 1; hp, mana = k.max_hp, k.max_mana
        else:
            killed += enemies
    total = kill + rest + travel + deaths * P['death_s']
    return {'per_mob': total / max(1, killed), 'kill': kill / P['pulls'], 'rest': rest / P['pulls'], 'travel': travel / P['pulls'],
            'deaths': deaths / P['pulls'], 'hp_lost': lost / P['pulls'], 'mana_used': used / P['pulls']}

def seed_of(*parts):
    return zlib.crc32('|'.join(str(p) for p in parts).encode())

def score(D, cls, L, key, gear, enemies, levelstats=None, P=None, seed=1):
    P = P or PH
    way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
    k = Kit(D, cls, L, gear, levelstats, P)
    keys = ('per_mob', 'kill', 'rest', 'travel', 'deaths', 'hp_lost', 'mana_used')
    acc = dict.fromkeys(keys, 0.0)
    for it in range(P['iterations']):
        r = series(k, way, enemies, random.Random(seed_of(seed, cls, L, key, gear, enemies, it)))
        for x in keys: acc[x] += r[x] / P['iterations']
    return acc

def band_of(L):
    for b, (lo, hi) in BANDS.items():
        if lo <= L <= hi: return b
    raise SystemExit('level %d is in no band built yet (D-025: band 1 = 1-9 first)' % L)

# ---------------------------------------------------------------------------------------------- calibration
def parse_sv(text):
    """A small reader for a WoW SavedVariables file: {name: value}, tables as dicts (no code is run)."""
    pos = 0
    tok = re.compile(r'\s*(?:--[^\n]*\n\s*)*(\{|\}|\[|\]|=|,|;|"(?:\\.|[^"\\])*"|-?\d+(?:\.\d+)?(?:e-?\d+)?|true|false|nil|[A-Za-z_]\w*)', re.S)
    toks = [m.group(1) for m in tok.finditer(text)]
    def val(i):
        t = toks[i]
        if t == '{':
            out, n, i = {}, 1, i + 1
            while toks[i] != '}':
                if toks[i] == '[':
                    k, i = val(i + 1); i += 2                      # ']' '='
                    v, i = val(i)
                elif i + 1 < len(toks) and toks[i + 1] == '=' and re.match(r'[A-Za-z_]', toks[i]):
                    k = toks[i]; v, i = val(i + 2)
                else:
                    k = n; n += 1; v, i = val(i)
                out[k] = v
                if toks[i] in (',', ';'): i += 1
            return out, i + 1
        if t.startswith('"'): return bytes(t[1:-1], 'utf-8').decode('unicode_escape'), i + 1
        if t == 'true': return True, i + 1
        if t == 'false': return False, i + 1
        if t == 'nil': return None, i + 1
        return float(t) if ('.' in t or 'e' in t) else int(t), i + 1
    out, i = {}, 0
    while i < len(toks):
        name = toks[i]
        v, i = val(i + 2)
        out[name] = v
    return out

def e19_rows(path, cls, band):
    """{level: {'kill', 'rest', 'travel', 'deaths', 'fights'}} of one class from ClassIntelCheck.lua (E-19 schema 2):
    seconds a fight, rest seconds a fight (as the model's), seconds a trip, deaths a fight.
    Tough fights are not split out of the averages (E-19 counts them; a band with many is flagged)."""
    sv = parse_sv(open(path, encoding='utf-8', errors='replace').read())
    lv = ((sv.get('ClassIntelCheckDB') or {}).get('leveling') or {})
    rows = ((lv.get('byClass') or {}).get(cls) or {}).get('byLevel') or {}
    lo, hi = BANDS[band]
    out = {}
    for k, r in rows.items():
        try: L = int(k)
        except ValueError: continue
        if not (lo <= L <= hi) or not r.get('fights'): continue
        out[L] = {'kill': r['fightSec'] / r['fights'], 'rest': r.get('restSec', 0) / r['fights'], 'rests': r.get('rests', 0),
                  'travel': (r['travelSec'] / r['travels']) if r.get('travels') else None,
                  'deaths': r.get('deaths', 0) / r['fights'], 'fights': r['fights'], 'tough': r.get('toughFights', 0),
                  'hp_lost': (r['hpLost'] / r['hpFights']) if r.get('hpFights') else None, 'hp_fights': r.get('hpFights', 0)}
    return out

def model_at(D, cls, L, key, P, levelstats):
    """The model's kill and rest seconds a pull for one mob (the way the character was most likely played)."""
    P1 = dict(P); P1['pulls'] = 8; P1['iterations'] = 3
    return score(D, cls, L, key, 'typical', 1, levelstats, P1)

MANA_FREE = ('WARRIOR', 'ROGUE')
GRID = [0.25 * 1.25 ** i for i in range(13)]            # 0.25 .. about 3.6

def fit_band(D, band, obs, levelstats=None, P=None):
    """Calibrate one band from every class that has E-19 fights in it (D-025). obs = {CLASS: e19_rows(...)}.
    Shared by every class (fitted from all of them together): travel_s, mob_dps_mult, drink_mult, eat_mult.
    Per class (only from that class): its way of playing and dmg_mult. A class with no fights gets the shared
    settings and the model's own spell and weapon math. Returns {'shared': ..., 'classes': ..., 'needs': ...}."""
    P0 = dict(P or PH); need = P0['need']
    obs = {c: o for c, o in obs.items() if o}
    sh = {k: P0[k] for k in ('travel_s', 'mob_dps_mult', 'drink_mult', 'eat_mult')}
    trips = [(o['travel'], o['fights']) for rows in obs.values() for o in rows.values() if o.get('travel')]
    n_trips = sum(n for _, n in trips)
    if trips: sh['travel_s'] = sum(t * n for t, n in trips) / n_trips
    # 1. per class: the way and dmg_mult from kill time (kill time barely depends on the shared settings)
    cl = {}
    for cls, rows in obs.items():
        best = None
        for key, _, _ in WAYS[band][cls]:
            pp = dict(P0, **sh)
            kerr = lambda g: sum(math.log(max(model_at(D, cls, L, key, dict(pp, dmg_mult=g), levelstats)['kill'], 0.1)
                                          / max(o['kill'], 0.1)) ** 2 for L, o in rows.items())
            g = min(GRID, key=kerr); e = kerr(g)
            if best is None or e < best[0]: best = (e, key, g)
        cl[cls] = {'way': best[1], 'dmg_mult': best[2]}
    # 2. shared: enemy damage from the health lost in each fight (every class together), then drink and food
    #    rates from every class's rest time together
    def herr(shp):
        e = 0.0
        for cls, rows in obs.items():
            pp = dict(P0, **shp); pp['dmg_mult'] = cl[cls]['dmg_mult']
            for L, o in rows.items():
                if o.get('hp_lost') is None: continue
                m = model_at(D, cls, L, cl[cls]['way'], pp, levelstats)
                e += o['hp_fights'] * math.log(max(m['hp_lost'], 0.5) / max(o['hp_lost'], 0.5)) ** 2
        return e
    hp_fights = sum(o.get('hp_fights', 0) for rows in obs.values() for o in rows.values())
    if hp_fights: sh['mob_dps_mult'] = min(GRID, key=lambda g: herr(dict(sh, mob_dps_mult=g)))
    def rerr(shp):
        e = 0.0
        for cls, rows in obs.items():
            pp = dict(P0, **shp); pp['dmg_mult'] = cl[cls]['dmg_mult']
            for L, o in rows.items():
                m = model_at(D, cls, L, cl[cls]['way'], pp, levelstats)
                e += o['fights'] * math.log(max(m['rest'], 0.5) / max(o['rest'], 0.5)) ** 2
        return e
    rests_mana = sum(o['rests'] for c, rows in obs.items() if c not in MANA_FREE for o in rows.values())
    rests_free = sum(o['rests'] for c, rows in obs.items() if c in MANA_FREE for o in rows.values())
    rests_all = rests_mana + rests_free
    if rests_all:
        for _ in range(2):
            for name in ('drink_mult', 'eat_mult'):
                if name == 'drink_mult' and not rests_mana: continue
                if name == 'eat_mult' and rests_free < need['eat_mult']: continue     # tied to drink below
                sh[name] = min(GRID, key=lambda g: rerr(dict(sh, **{name: g})))
    tied = rests_free < need['eat_mult']
    if tied and rests_mana:
        sh['eat_mult'] = sh['drink_mult']     # food assumed as fast as drink until a Warrior or Rogue rests enough
    have = {'travel_s': n_trips, 'mob_dps_mult': hp_fights, 'drink_mult': rests_mana, 'eat_mult': rests_free}
    shared_ok = {k: have[k] >= need[k] for k in have}
    if tied: shared_ok['eat_mult'] = shared_ok['drink_mult']
    # 3. errors per class, with everything fitted
    for cls, rows in obs.items():
        pp = dict(P0, **sh); pp['dmg_mult'] = cl[cls]['dmg_mult']
        ek, er, eh = [], [], []
        for L, o in rows.items():
            m = model_at(D, cls, L, cl[cls]['way'], pp, levelstats)
            ek.append(abs(m['kill'] - o['kill']) / max(o['kill'], 0.1) * 100)
            if o['rest'] > 0: er.append(abs(m['rest'] - o['rest']) / o['rest'] * 100)
            if o.get('hp_lost'): eh.append(abs(m['hp_lost'] - o['hp_lost']) / o['hp_lost'] * 100)
        f = sum(o['fights'] for o in rows.values())
        cl[cls].update({'fights': f, 'levels': sorted(rows), 'err_kill_pct': sum(ek) / max(1, len(ek)),
                        'err_rest_pct': sum(er) / max(1, len(er)), 'err_hp_pct': sum(eh) / max(1, len(eh))})
        cl[cls]['calibrated'] = (all(shared_ok.values()) and f >= need['class'] and cl[cls]['err_kill_pct'] <= P0['calib_max_err']
                                 and cl[cls]['err_rest_pct'] <= P0['calib_max_err'])
    needs = {k: {'have': have[k], 'need': need[k], 'ok': shared_ok[k]} for k in have}
    if tied: needs['eat_mult']['tied_to_drink'] = True
    needs['class'] = {c: {'have': cl[c]['fights'] if c in cl else 0, 'need': need['class'],
                          'ok': c in cl and cl[c]['fights'] >= need['class']} for c in CLASSES}
    return {'shared': sh, 'shared_ok': shared_ok, 'classes': cl, 'needs': needs}

def params_for(calib, band, cls):
    """The settings one class runs with, and whether that class is calibrated in the band."""
    P = dict(PH)
    b = (calib or {}).get(str(band)) or {}
    P.update(b.get('shared') or {})
    c = (b.get('classes') or {}).get(cls)
    if c: P['dmg_mult'] = c['dmg_mult']
    return P, bool(c and c.get('calibrated'))

# ---------------------------------------------------------------------------------------------- runs
def task_path(out, band, cls, L): return os.path.join(out, 'band_%02d' % band, '%s_%02d.json' % (cls, L))

def run_task(args):
    root, learn, cls, L, band, levelstats, calib, seed, over = args
    if os.environ.get('BANDSIM_TEST_CRASH') == '%s:%d' % (cls, L): os._exit(9)    # test hook: a crash mid-run
    D = DATA_CACHE.get(root) or load(root, learn)
    DATA_CACHE[root] = D
    P, _ = params_for(calib, band, cls)
    P.update(over or {})
    res = {}
    for key, _, _ in WAYS[band][cls]:
        for g in GEAR:
            for e in ENEMIES:
                res['%s|%s|%d' % (key, g, e)] = score(D, cls, L, key, g, e, levelstats, P, seed)
    return cls, L, res
DATA_CACHE = {}

def load_levelstats(path):
    if not path: return None
    out = {}
    import csv
    races = {}
    with open(path, newline='', encoding='utf-8') as f:
        for r in csv.DictReader(f): races.setdefault(r['class'].upper(), r['race'])
    for cls in CLASSES:
        race = 'Human' if cls in ('WARRIOR', 'PALADIN', 'ROGUE', 'MAGE', 'WARLOCK', 'PRIEST') else races.get(cls, 'Human')
        out[cls] = LS.read_levelstats(path, race, cls) or LS.read_levelstats(path, races.get(cls, 'Human'), cls)
    return out

def cmd_run(a, say=print):
    lo, hi = BANDS[a.band]
    calib = json.load(open(a.calib)) if a.calib else None
    levelstats = load_levelstats(a.levelstats)
    os.makedirs(os.path.join(a.out, 'band_%02d' % a.band), exist_ok=True)
    todo = [(cls, L) for cls in (a.classes or CLASSES) for L in range(lo, hi + 1)
            if not (a.resume and os.path.exists(task_path(a.out, a.band, cls, L)))]
    have = [1 for cls in CLASSES for L in range(lo, hi + 1) if os.path.exists(task_path(a.out, a.band, cls, L))]
    if have and not a.resume:
        raise SystemExit('%s already holds band %d results: add --resume to go on from them, or use another --out folder'
                         % (a.out, a.band))
    say('band %d (levels %d-%d): %d class levels to run, %d workers' % (a.band, lo, hi, len(todo), a.workers))
    t0 = time.time()
    over = {k: v for k, v in (('iterations', a.iterations), ('pulls', a.pulls)) if v}
    args = [(a.wowsims, a.learn, cls, L, a.band, levelstats, calib, a.seed, over) for cls, L in todo]
    done = 0
    if a.workers <= 1:
        for x in args:
            LS.wait_if_paused(a.out, say)
            cls, L, res = run_task(x)
            LS.save_json(task_path(a.out, a.band, cls, L), res); done += 1
            say('  %s %d saved (%d/%d)' % (cls, L, done, len(todo)))
    else:
        with ProcessPoolExecutor(max_workers=a.workers) as ex:
            i = 0
            while i < len(args):
                LS.wait_if_paused(a.out, say)
                chunk = args[i:i + a.workers]; i += len(chunk)
                for cls, L, res in ex.map(run_task, chunk):
                    LS.save_json(task_path(a.out, a.band, cls, L), res); done += 1
                    say('  %s %d saved (%d/%d)' % (cls, L, done, len(todo)))
    say('band %d done in %.1f s' % (a.band, time.time() - t0))
    return 0

def verdict(out, band, calib=None):
    """Per class and number of mobs: the way that wins at every gear level (and by tie_pct), or 'depends on gear'
    with each gear's winner, or a tie. Averages seconds per mob over the band's levels."""
    lo, hi = BANDS[band]
    res = {}
    for cls in CLASSES:
        rows = {}
        for L in range(lo, hi + 1):
            p = task_path(out, band, cls, L)
            if not os.path.exists(p): rows = None; break
            rows[L] = json.load(open(p))
        if rows is None: res[cls] = {'missing': True}; continue
        _, cal = params_for(calib, band, cls)
        res[cls] = {'calibrated': cal}
        for e in ENEMIES:
            per_gear = {}
            for g in GEAR:
                means = {}
                for key, _, _ in WAYS[band][cls]:
                    means[key] = sum(rows[L]['%s|%s|%d' % (key, g, e)]['per_mob'] for L in rows) / len(rows)
                order = sorted(means, key=means.get)
                win = order[0]
                margin = (means[order[1]] - means[win]) / means[order[1]] * 100 if len(order) > 1 else 100
                per_gear[g] = {'winner': win if margin >= PH['tie_pct'] else None, 'means': means, 'margin_pct': margin}
            wins = {v['winner'] for v in per_gear.values()}
            if len(wins) == 1 and None not in wins: kind = 'wins'
            elif None in wins and len(wins) == 1: kind = 'tie'
            else: kind = 'depends on gear'
            res[cls]['%d' % e] = {'kind': kind, 'winner': next(iter(wins)) if kind == 'wins' else None, 'by_gear': per_gear}
    return res

def plain(cls, band, v):
    """One plain line per class and number of mobs, for the report (and later the step). A winner shared by every
    gear level is said once; when only one gear level differs, only that one is named."""
    names = dict((w[0], w[1]) for w in WAYS[band][cls])
    say_ = lambda w: names[w] if w else 'no clear winner'
    lines = []
    for e in ENEMIES:
        x = v.get('%d' % e)
        if not x: continue
        who = 'one enemy' if e == 1 else '%d enemies' % e
        wins = [(g, x['by_gear'][g]['winner']) for g in GEAR if g in x['by_gear']]
        ws = [w for _, w in wins]
        common = max(set(ws), key=ws.count)
        if ws.count(common) == len(ws):
            lines.append('%s: %s%s' % (who, say_(common), ' at every gear level' if common else ''))
        elif ws.count(common) == len(ws) - 1:
            g, w = next((g, w) for g, w in wins if w != common)
            lines.append('%s: %s, except with a %s weapon: %s' % (who, say_(common), g, say_(w)))
        else:
            lines.append('%s: it depends on your weapon: %s' % (who, '; '.join('with a %s weapon, %s' % (g, say_(w)) for g, w in wins)))
    return lines

def cmd_verdict(a, say=print):
    calib = json.load(open(a.calib)) if a.calib else None
    v = verdict(a.out, a.band, calib)
    LS.save_json(os.path.join(a.out, 'verdict_band_%02d.json' % a.band), v)
    for cls in CLASSES:
        if v[cls].get('missing'): say('%-8s not run yet' % cls); continue
        tag = 'calibrated' if v[cls]['calibrated'] else 'NOT calibrated: no sim step (D-025 point 3)'
        say('%-8s %s' % (cls, tag))
        for line in plain(cls, a.band, v[cls]): say('    ' + line)
    return 0

NAMES = {'travel_s': 'travel between fights (trips, any class)', 'mob_dps_mult': 'enemy damage by level (fights, any class)',
         'drink_mult': 'drinking (rests, classes with mana)', 'eat_mult': 'eating (rests, Warrior or Rogue)'}

def needs_lines(r):
    out = []
    for k in ('travel_s', 'mob_dps_mult', 'drink_mult', 'eat_mult'):
        n = r['needs'][k]
        extra = '; until then food is taken as fast as drink' if n.get('tied_to_drink') else ''
        out.append('  shared  %-44s %4d of %3d  %s%s' % (NAMES[k], n['have'], n['need'], 'ok' if n['ok'] else 'NEEDS MORE', extra))
    lack = [c for c, n in r['needs']['class'].items() if not n['ok']]
    out.append('  per class: %d fights in the band each; still short: %s' % (PH['need']['class'], ', '.join(
        '%s %d' % (c, r['needs']['class'][c]['have']) for c in lack) or 'none'))
    return out

def cmd_fit(a, say=print):
    D = load(a.wowsims, a.learn)
    levelstats = load_levelstats(a.levelstats)
    path = os.path.join(a.out, 'calib.json')
    calib = json.load(open(path)) if os.path.exists(path) else {}
    obs = {cls: e19_rows(a.e19, cls, a.band) for cls in (a.classes or CLASSES)}
    if not any(obs.values()):
        say('no E-19 fights in band %d yet: nothing to fit' % a.band)
    r = fit_band(D, a.band, obs, levelstats)
    calib[str(a.band)] = r
    say('band %d shared settings: travel %.0f s, enemy damage x%.2f, drinking x%.2f, eating x%.2f' % (
        a.band, r['shared']['travel_s'], r['shared']['mob_dps_mult'], r['shared']['drink_mult'], r['shared']['eat_mult']))
    for line in needs_lines(r): say(line)
    for cls, c in r['classes'].items():
        say('%-8s %d fights, levels %s: way %s, damage x%.2f, kill error %.0f%%, rest error %.0f%%, %s' % (
            cls, c['fights'], ','.join(map(str, c['levels'])), c['way'], c['dmg_mult'], c['err_kill_pct'], c['err_rest_pct'],
            'calibrated' if c['calibrated'] else 'not calibrated'))
    os.makedirs(a.out, exist_ok=True)
    LS.save_json(path, calib)
    say('wrote ' + path)
    return 0

def cmd_estimate(a, say=print):
    D = load(a.wowsims, a.learn)
    lo, hi = BANDS[a.band]
    t0 = time.time()
    _ = run_task((a.wowsims, a.learn, 'MAGE', hi, a.band, None, None, 1, {}))
    one = time.time() - t0
    n = sum(len(WAYS[a.band][c]) for c in CLASSES) * len(GEAR) * len(ENEMIES) * (hi - lo + 1)
    per = one / (len(WAYS[a.band]['MAGE']) * len(GEAR) * len(ENEMIES))
    total = per * n
    say('band %d: %d scores (%d iterations of %d pulls each); %.2f s a score here' % (a.band, n, PH['iterations'], PH['pulls'], per))
    say('one core: about %.0f s; on %d workers: about %.0f s here; on a Windows PC at low priority about %.0f s'
        ' (x2.5, measured in D-017)' % (total, a.workers, total / max(1, a.workers), 2.5 * total / max(1, a.workers)))
    return 0

def selftest(say=print):
    D = tiny_data(); bad = []
    for cls in CLASSES:
        for key, _, _ in WAYS[1][cls]:
            r = score(D, cls, 6, key, 'typical', 1, P=dict(PH, iterations=2, pulls=4))
            if not (r['per_mob'] > 0 and r['kill'] > 0): bad.append('%s/%s' % (cls, key))
    say('selftest: %s (%d classes, every band-1 way)' % ('ok' if not bad else 'FAIL ' + ', '.join(bad), len(CLASSES)))
    return 0 if not bad else 1

def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = p.add_subparsers(dest='cmd', required=True)
    for name in ('run', 'verdict', 'fit', 'estimate', 'selftest'):
        s = sub.add_parser(name)
        s.add_argument('--band', type=int, default=1)
        s.add_argument('--wowsims'); s.add_argument('--learn'); s.add_argument('--levelstats'); s.add_argument('--calib')
        s.add_argument('--out', default='ClassIntel_levelsim'); s.add_argument('--resume', action='store_true')
        s.add_argument('--workers', type=int, default=LS.default_workers()); s.add_argument('--seed', type=int, default=1)
        s.add_argument('--iterations', type=int); s.add_argument('--pulls', type=int)
        s.add_argument('--e19'); s.add_argument('--classes', nargs='*'); s.add_argument('--normal-priority', action='store_true')
    a = p.parse_args(argv)
    if a.cmd == 'selftest': return selftest()
    if a.band not in BANDS: raise SystemExit('band %d is not built yet (D-025: 1 = levels 1-9 first)' % a.band)
    if a.cmd in ('run', 'fit', 'estimate') and not a.wowsims: raise SystemExit('--wowsims PATH is needed (or :tiny, invented test data)')
    if a.cmd == 'run' and not a.normal_priority: LS.low_priority()
    return {'run': cmd_run, 'verdict': cmd_verdict, 'fit': cmd_fit, 'estimate': cmd_estimate}[a.cmd](a)

if __name__ == '__main__':
    sys.exit(main())
