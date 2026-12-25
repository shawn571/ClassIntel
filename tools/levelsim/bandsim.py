#!/usr/bin/env python3
"""ClassIntel leveling model by level band, every class (D-025). Ours, MIT. Not a WoWSims fork: it READS a WoWSims
Forever checkout (MIT, THIRD_PARTY.md) and our own ClassIntel/Data/Learn.lua.

Runs on the user's PC with the pause and resume script (D-025 point 6). Python 3.9+, standard library only.

What it does: for each class, the ways of playing a band allows (WAYS), each scored by seconds per mob (kill +
rest + travel + deaths) for 1 and 3 mobs at every level of the band, with gear as an input (weak, typical, good
weapon or wand), at three travel distances and pull sizes 1-4, for each way to travel. D-028: sim first, play
data later. A way goes into the add-on's steps (`export`, label sim) only if it wins at every gear level, distance
and pull size, and the guides agree; E-19 and E-23 refine the settings later (`fit`).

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
import argparse, hashlib, json, math, os, random, re, subprocess, sys, time, zlib
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levelsim as LS   # noqa: E402  parse_spells, eff_value, read_levelstats, low_priority, save_json, wait_if_paused
import fightlen as FL   # noqa: E402  wands, wand_dps (D-022)

VERSION = 1
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CLASSES = ('WARRIOR', 'PALADIN', 'ROGUE', 'HUNTER', 'MAGE', 'WARLOCK', 'PRIEST', 'DRUID', 'SHAMAN')
BANDS = {1: (1, 9)}
# PLACEHOLDER: weapon or wand DPS x (M5 not built). d029: five points, not three (the band 2 overnight run had time to spare)
GEAR = {'poor': 0.6, 'weak': 0.75, 'typical': 1.0, 'good': 1.3, 'great': 1.6}
ENEMIES = (1, 2, 3, 4)        # 1 = one enemy; 2-4 = the pull sizes of "several enemies" (D-028 sensitivity range)
MULTI = (2, 3, 4)
# PLACEHOLDER range of yards between pulls (D-028 points 2 and 6); d029: five points, not three
TRAVEL = {'vlow': 21.0, 'low': 42.0, 'mid': 84.0, 'high': 168.0, 'vhigh': 252.0}
RUN_YPS = 7.0                 # MODEL: base run speed, yards a second (classic); travel = yards / speed
# Movement (D-028 points 6 and 7). Speeds, durations, cooldowns, casts and costs come from the WoWSims rows (label sim)
# where they hold them; the rest is labelled here and checked in game by E-23.
MOVE_SPELLS = {'ROGUE': {'sprint': 'Sprint'}, 'DRUID': {'dash': 'Dash', 'travel': 'Travel Form'},
               'MAGE': {'blink': 'Blink'}, 'HUNTER': {'cheetah': 'Aspect of the Cheetah'}, 'SHAMAN': {'wolf': 'Ghost Wolf'}}
TRAVEL_FORM_PCT = 40          # game: the Travel Form tooltip (classic); its WoWSims row holds no speed aura. E-23 proves it
MOUNT = {'level': 40, 'pct': 60, 'cast': 3.0}   # PLACEHOLDER: the classic 1.12 riding rule; Forever's level unproven (E-23)
SPEED_TALENTS = {'PALADIN': 'Pursuit of Justice'}   # passive speed talents on Forever (Feline Swiftness is not in Learn.lua)
MOVE_TALENTS = {'Pursuit of Justice', 'Improved Ghost Wolf', 'Improved Sprint'}
WAND_CLASSES = ('MAGE', 'WARLOCK', 'PRIEST')                # D-022
# d034: gear armor per level. MAIL is fitted from the user's E-17 record (Human Warrior 13: 572 of its 630 armor from
# gear, the other 58 = 2 x Agility 29), label game. Armor = 2 x Agility + gear armor (the Classic rule; both records fit it).
# d036: CLOTH is fitted from the user's E-17 record of a Dwarf Priest 11 (74 of its 110 armor from gear, the other
# 36 = 2 x Agility 18), label game, one record; the old MAIL / 3 gave 161, 2.2x too much. LEATHER keeps 2/3 of MAIL:
# PLACEHOLDER until a leather record exists (no source gives the leather share).
MAIL = 572 / 13.0
CLOTH = 74 / 11.0
LEATHER = 2 * MAIL / 3

PH = {
    'melee_dps': lambda L: 2.5 + 0.75 * L, 'melee_speed': 3.0,      # a leveling weapon (same curve as levelsim)
    'caster_melee_dps': lambda L: 1.5 + 0.5 * L, 'caster_speed': 2.9,
    'bow_dps': lambda L: 2.0 + 0.65 * L, 'bow_speed': 2.8,
    'rogue_dual': 1.3,                                       # off hand on top of the main hand
    'armor': {'WARRIOR': MAIL, 'PALADIN': MAIL, 'ROGUE': LEATHER, 'HUNTER': LEATHER, 'MAGE': CLOTH,
              'WARLOCK': CLOTH, 'PRIEST': CLOTH, 'DRUID': LEATHER, 'SHAMAN': LEATHER},
    # d035: a weapon's hit lands anywhere between its min and max damage. Half-range share 0.30 = the median of the
    # 455 weapons up to required level 30 in WoWSims' assets/database/db.json (label sim). Without it every hit of a
    # weapon was the same, so kill time moved in whole swings and different ways of playing tied exactly (D-035).
    'weapon_spread': 0.30,
    'reach_s': 3.0,                    # seconds before a pulled mob reaches a ranged class (as fightlen)
    'kite_s': 2.5,                     # Hunter: seconds of shooting won by Concussive Shot and a step back
    'mob_swing_s': 2.0,                # a mob's swing time, for Thorns and Lightning Shield charges
    'ooc_regen': lambda spi, L: spi / 5 + 2,  # mana a second out of combat, before drinking
    'rest_mana_pct': 40, 'rest_hp_pct': 50, 'heal_at_pct': 35,
    'daze_share': 0.3,                 # PLACEHOLDER: share of the way walked near enemies, where Cheetah goes off (daze)
    'aspect_back_cost': 20,            # PLACEHOLDER: mana of the combat aspect cast again before each pull
    'travel_s': 12.0, 'death_s': 150.0, 'pulls': 10, 'iterations': 8, 'dt': 0.1, 'max_fight': 120.0,
    # fitted by `fit` (D-025): shared by every class in a band: mob_dps_mult (on CreatureStatsByLevel's damage by
    # level), drink_mult, eat_mult, travel_s; per class: dmg_mult (that class's spell and weapon math)
    'mob_dps_mult': 1.0, 'drink_mult': 1.0, 'eat_mult': 1.0, 'dmg_mult': 1.0,
    'tie_pct': 3.0,                    # a winner must beat the next way by this much, or it is a tie
    'calib_max_err': 20.0,
    # fights (or rests, or trips) a band needs before a setting counts as calibrated
    'need': {'travel_s': 30, 'mob_dps_mult': 40, 'drink_mult': 20, 'eat_mult': 20, 'class': 30},
    # band 2 on (D-029 point 1): the one-hand-and-shield set, PLACEHOLDER until the M5 gear estimate exists
    'onehand_mult': 0.77,              # PLACEHOLDER: a one-hander's DPS against a two-hander's at the same level
    'shield_armor': lambda L: 20 * L,  # PLACEHOLDER: a leveling shield's armor
    'shield_block': 5.0,               # game (classic rule): base block chance with a shield, %
    'block_share': 0.5,                # PLACEHOLDER: the share of a blocked hit the block stops
    # d030: the enemies' side of the fight (Reports/D030_Report.md)
    'mob_miss': 5.0,                   # game (classic rule): a same-level mob misses a same-level player 5%
    'dodge_base': 5.0,                 # PLACEHOLDER: the player's dodge, % (E-17 records the real one by level)
    'parry_base': 5.0,                 # game (classic rule): 5% parry once the class has the Parry skill
    'mob_crit': 5.0,                   # game (classic rule): a same-level mob crits 5%, for double damage
    'hit_table': 'd030',               # 'd029': the old flat 0.9 (5% miss + 5% dodge, no parry, block or crits)
    'heal_cast': True,                 # False: the old instant heal (no cast time, nothing else done meanwhile)
    'use_cc': True,                    # crowd control and enemy debuffs when more than one enemy is up (CC_RULES)
    'root_hold_s': 5.0,                # PLACEHOLDER: seconds Frost Nova keeps the enemies off (damage may break it)
    'fear_hold_s': 8.0,                # PLACEHOLDER: seconds a fear keeps an enemy off (damage breaks it)
    'arrive_gap_s': 3.0,               # PLACEHOLDER: seconds between one enemy of a pull reaching you and the next
    # D-031: the model's health is 2-3x below the user's probe records (Classic base health and Stamina rule, no gear).
    # hp_at {(class, level): health} sets it outright; hp_mult scales it elsewhere (1.0: the model as it is), until
    # E-17's new fields fit base health and health per Stamina. armor_mult: the +-50% check on the armor PLACEHOLDER.
    'hp_at': {}, 'hp_mult': 1.0, 'armor_mult': 1.0,
    'potions': False,                  # True: a healing or mana potion when low, one per 2 minutes (WoWSims db)
}
# classes with the Parry skill, and from which level. PLACEHOLDER (classic trainer levels as remembered, not read from
# any file here): proposed probe addition reads GetParryChance() by level
PARRY_FROM = {'WARRIOR': 6, 'PALADIN': 8, 'ROGUE': 12, 'HUNTER': 8}
HEALS = ('Holy Light', 'Flash of Light', 'Healing Wave', 'Lesser Healing Wave', 'Lesser Heal', 'Heal', 'Flash Heal',
         'Healing Touch')
# Healing and mana potions: item id, the level the WoWSims item db gives ("lvl"), the spell row it casts (sim)
POTIONS = {'hp': ((118, 5, 439), (858, 3, 440), (929, 12, 441), (1710, 21, 2024), (3928, 35, 4042), (13446, 45, 17534)),
           'mana': ((2455, 5, 437), (3385, 14, 438), (3827, 22, 2023), (6149, 31, 11903), (13443, 41, 17530), (13444, 49, 17531))}
RULES = ('rage: 7.5 x damage dealt / c and 2.5 x damage taken / c, c = 0.0091107836 L^2 + 3.225598133 L + 4.2652911 '
         '(classic); energy 10 a second, 100 max; armor: reduction = armor / (armor + 400 + 85 L); melee 5% miss and '
         '5% dodge, spells 4% miss (D-001); crits 5%, x2 melee, x1.5 spells; health base + 10 per Stamina over 20; '
         'mana base + 15 per Intellect over 20')

# ---------------------------------------------------------------------------------------------- inputs
class NoFx:
    """The talent effects of an empty build: every hook is neutral, so band 1 (no talents) is unchanged."""
    stat_pct = {}; hp_pct = power_pct = armor_pct = wand_pct = ranged_pct = taken_pct = 0.0
    melee_crit = spell_crit = melee_hit = spell_hit = dodge = parry = block = 0.0
    def cost(self, k, n, c): return c
    def cast(self, k, n, c): return c
    def cd(self, k, n, c): return c
    def dur(self, k, n, d): return d
    def dmg(self, k, n, phys, spell): return 1.0
    def dot(self, k, n): return 1.0
    def crit(self, k, n): return 0.0
    def critdmg(self, k, n): return 0.0
    def hit(self, k, n): return 0.0
    def row_pct(self, k, flags, op): return 0.0
NOFX = NoFx()
FX_READER = None        # band2.Fx: set when band2 is imported (talent effects for band 2 on)
KEEP_ABS = {'ls_charges', 'thorns_dmg', 'pet_hp', 'pet_dead'}   # carried values that are not timers
EXTRA_LAND = {}         # {spell: function(fight, row)}: band 2 spells with their own effect
ON_SWING = []           # functions(fight, damage) called after each main-hand auto attack that lands
ON_HIT = []             # d030: functions(fight, damage, phys, crit) called after every hit that lands (Flurry)
SWING_SPEED = []        # d030: functions(fight, seconds) -> seconds, the next white swing's time (Flurry)
QUEUED = {'Heroic Strike': 'E_WEAPON_DAMAGE_NOSCHOOL'}       # next-swing spells and the effect that adds damage
BEAR_SPELLS = {'Maul', 'Swipe', 'Demoralizing Roar', 'Growl', 'Enrage'}   # paid with rage in Bear Form

TALENTS = {}   # {CLASS: talent names}: bought with points, never learned by level
TALENT_ROWS = {}   # {CLASS: {talent: {tree, tier, max, id}}} (WoWSims talent trees, via Learn.lua)

def read_learn(path=None):
    """{CLASS: {spell: [(id, level), ...]}} from ClassIntel/Data/Learn.lua (generated from WoWSims, label sim)."""
    txt = open(path or os.path.join(ROOT, 'ClassIntel/Data/Learn.lua'), encoding='utf-8').read()
    out = {}
    for cls in CLASSES:
        m = re.search(r'\n  %s = \{(.*?)\n  \},' % cls, txt, re.S)
        if not m: continue
        head = m.group(1).split('spells = {', 1)[0]
        talents = set(re.findall(r'\["([^"]+)"\] = \{ tree = ', head))
        for tm in re.finditer(r'\["([^"]+)"\] = \{ tree = (\d+), tier = (\d+), col = \d+, max = (\d+), id = (\d+)', head):
            TALENT_ROWS.setdefault(cls, {})[tm.group(1)] = {'tree': int(tm.group(2)), 'tier': int(tm.group(3)),
                                                           'max': int(tm.group(4)), 'id': int(tm.group(5))}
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
    ids |= {sid for kind in POTIONS.values() for _, _, sid in kind}     # d030: healing and mana potions (sim)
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
    # Food and water (D-028 point 1, label sim): WoWSims's Drink and Food spell rows (A_MOD_POWER_REGEN and A_MOD_REGEN
    # base points), restoring their base points every 5 seconds (how CMaNGOS handles both auras). The vendor
    # tiers pair by duration (18, 21, 24, 27, 30, 30 s); a tier is usable from its Drink row's SpellLevel.
    d0 = {'mobs': mobs, 'rb_passive': rb}
    d0['rest_tiers'] = rest_tiers(src)
    d0['moves'] = move_rows(src, learn)
    d0['curves'] = curves(src, {t['id'] for c in TALENT_ROWS.values() for n, t in c.items() if n in MOVE_TALENTS})
    d0['talent_rows'] = {c: dict(v) for c, v in TALENT_ROWS.items()}
    d = {**d0, 'learn': learn, 'talents': {c: set(v) for c, v in TALENTS.items()}, 'rows': rows, 'ls_trig': ls_trig, 'wands': FL.wands(root)}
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
    return {'mobs': mobs, 'rows': rows, 'learn': learn, 'talents': {}, 'ls_trig': [], 'wands': [(20, 2, 10.0)], 'rb_passive': {},
            'rest_tiers': [(5, 10.6, 4.2), (15, 26.0, 14.6)]}

def move_rows(src, learn):
    """{spell id: {pct, dur, cd, cast, cost, cost_pct, leap}} for every rank of the movement spells (label sim)."""
    out = {}
    names = {n for c in MOVE_SPELLS.values() for n in c.values()} | {'Cat Form'}
    for cls, spells in learn.items():
        for n, ranks in spells.items():
            if n not in names: continue
            for i, _ in ranks:
                m = re.search(r'\n\t\{ID: %d, Name: "[^"]+"([^\n]*)\n\t\tEffects: \[\]Effect\{\n((?:\t\t\t[^\n]*\n)+)\t\t\},?\n?(\t\t[^\n]*)?' % i, src)
                if not m: continue
                head, effs, tail = m.group(1), m.group(2), m.group(3) or ''
                num = lambda pat, txt: float(re.search(pat, txt).group(1)) if re.search(pat, txt) else 0.0
                sp = re.search(r'Aura: dbcenums\.A_MOD_INCREASE_SPEED, BasePoints: (\d+)', effs)
                out[i] = {'name': n, 'pct': float(sp.group(1)) if sp else (TRAVEL_FORM_PCT if n == 'Travel Form' else 0.0),
                          'pct_src': 'sim' if sp else ('game' if n == 'Travel Form' else 'none'),
                          'dur': max(0.0, num(r'DurationMs: (-?\d+)', head) / 1000.0),
                          'cd': max(num(r' CooldownMs: (\d+)', head), num(r'CategoryCooldownMs: (\d+)', head)) / 1000.0,
                          'cast': num(r'CastTimeMs: (\d+)', head) / 1000.0,
                          'cost': num(r'Cost: (\d+)', tail), 'cost_pct': num(r'CostPct: (\d+)', tail),
                          'leap': num(r'E_LEAP[^\n]*RadiusMax: (\d+)', effs)}
    return out

def curves(src, ids):
    """{talent id: [[value per rank], ...]} from WoWSims's talent curve table (one list per effect)."""
    out = {}
    for i in ids:
        m = re.search(r'\n\t%d:\s+\{(\{[^\n]*\})\},' % i, src)
        if m: out[i] = [[float(x) for x in g.split(',')] for g in re.findall(r'\{([-\d, ]+)\}', m.group(1))]
    return out

def talent_ok(D, cls, name, L, spent_in_tree):
    """A talent can be held at level L only if its tier is open: points = L - 9 in all, and 5 points in its tree
    for each tier above the first before it (D-028 point 7)."""
    t = (D.get('talent_rows') or {}).get(cls, {}).get(name)
    if not t or L < 10: return False
    return spent_in_tree >= 5 * (t['tier'] - 1) and spent_in_tree + 1 <= L - 9

def build_ok(D, cls, talents, L):
    """A build fits level L: points = L - 9 in all, no talent past its max rank, and every talent's tier open by the
    points in its own tree at lower tiers (5 a tier). A talent with no tree row is refused."""
    rows = (D.get('talent_rows') or {}).get(cls, {})
    if any(n not in rows or r < 0 or r > rows[n]['max'] for n, r in talents.items()): return False
    if sum(talents.values()) > max(0, L - 9): return False
    for n, r in talents.items():
        if r <= 0: continue
        t = rows[n]
        below = sum(rr for m, rr in talents.items() if rows[m]['tree'] == t['tree'] and rows[m]['tier'] < t['tier'])
        if below < 5 * (t['tier'] - 1): return False
    return True

def talent_val(D, cls, name, rank, eff_i=0):
    t = (D.get('talent_rows') or {}).get(cls, {}).get(name)
    c = (D.get('curves') or {}).get(t['id']) if t else None
    if not c or rank <= 0: return 0.0
    row = c[min(eff_i, len(c) - 1)]
    return row[min(rank, len(row)) - 1]

def load(root, learn=None):
    return tiny_data() if root == ':tiny' else read_data(root, learn)

DRINKS = (430, 431, 432, 1133, 1135, 1137)
FOODS = (433, 434, 435, 1127, 1129, 1131)

def rest_tiers(src):
    """[(level, drink a second, food a second)] from the Drink and Food rows, tier by tier."""
    def row(i, aura):
        m = re.search(r'\{ID: %d, Name: "(?:Drink|Food)"([^\n]*)\n\t\tEffects: \[\]Effect\{\n((?:\t\t\t[^\n]*\n)+)' % i, src)
        if not m: return None, None
        lv = re.search(r'SpellLevel: (\d+)', m.group(1))
        bp = re.search(r'Aura: dbcenums\.%s, BasePoints: (\d+)' % aura, m.group(2))
        return (int(lv.group(1)) if lv else None), (int(bp.group(1)) if bp else None)
    out = []
    for dr, fo in zip(DRINKS, FOODS):
        lv, dbp = row(dr, 'A_MOD_POWER_REGEN')
        _, fbp = row(fo, 'A_MOD_REGEN')
        if lv and dbp and fbp: out.append((lv, dbp / 5.0, fbp / 5.0))
    return out

def rest_rates(D, L):
    """(drink, food) per second at level L: the best tier usable at L (the first tier below its level)."""
    tiers = D.get('rest_tiers') or []
    if not tiers: return LS.PH['drink_per_sec'](L), LS.PH['eat_per_sec'](L)     # no rows (old data): placeholder
    best = tiers[0]
    for t in tiers:
        if t[0] <= L: best = t
    return best[1], best[2]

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

# d033: Forever's max health, fitted exactly by the user from 0.3.19-m3 records (Tauren Warrior 13; Paladin 60 at
# three Stamina values; Human Warrior 13 with and without gear): basehp (CMaNGOS Classic) + the first 20 Stamina
# 1 each + 15 for each Stamina above 20 (Classic gives 10), times the race's health share (Tauren 1.05), plus flat buffs.
HP_PER_STA = 15
# Mana: basemana + the first 20 Intellect 1 each + 15 for each above 20 (the Classic rule), times the race's mana share
# (Gnome 1.05). d034: the user's fit_stats.py run fits it exactly on all 8 Paladin records (unchanged from Classic).
MANA_PER_INT = 15

def max_health(basehp, sta, race_mult=1.0, flat=0.0, per=None):
    return (basehp + min(sta, 20) + max(sta - 20, 0) * (HP_PER_STA if per is None else per)) * race_mult + flat

def max_mana(basemana, intellect, race_mult=1.0, flat=0.0):
    return (basemana + min(intellect, 20) + max(intellect - 20, 0) * MANA_PER_INT) * race_mult + flat

# ---------------------------------------------------------------------------------------------- the kit
RESOURCE = {'WARRIOR': 'rage', 'ROGUE': 'energy'}

class Kit:
    def __init__(self, D, cls, L, gear='typical', levelstats=None, P=None):
        P = P or PH
        self.P, self.cls, self.L = P, cls, L
        st = stats_at(levelstats, cls, L)
        g = GEAR[gear]
        self.talents = dict(P.get('talents') or {})      # {talent: rank} of the build being scored (band 2 on)
        if self.talents and not build_ok(D, cls, self.talents, L):
            raise ValueError('%s level %d cannot hold this talent build yet: %r' % (cls, L, self.talents))
        self.D = D
        self.fx = FX_READER(D, cls, self.talents, P) if (self.talents and FX_READER) else NOFX
        # d030: Strength from gear, per level (PLACEHOLDER until the M5 gear estimate; the imbue sweep varies it)
        st['str'] = st['str'] + P.get('gear_str_pl', 0) * L
        for s_, pct in self.fx.stat_pct.items(): st[s_] = st[s_] * (1 + pct / 100.0)
        self.res = RESOURCE.get(cls, 'mana')
        sta, it = st['sta'], st['int']
        sta = sta + P.get('gear_sta', 0)                  # d033: Stamina from gear (PLACEHOLDER 0 until M5's estimate)
        self.max_hp = max_health(st['basehp'], sta, st.get('hp_mult', 1.0), per=P.get('hp_per_sta'))   # hp_per_sta 10: Classic (old runs)
        self.max_mana = max_mana(st['basemana'], it, st.get('mana_mult', 1.0)) if self.res == 'mana' else 0
        self.max_hp *= 1 + self.fx.hp_pct / 100.0
        self.max_hp += P.get('flat_hp', 0)                # d033: flat health buffs (Might of Stormwind +300)
        self.max_mana *= 1 + self.fx.power_pct / 100.0
        self.model_hp = self.max_hp
        hp_at = P.get('hp_at') or {}
        if (cls, L) in hp_at: self.max_hp = float(hp_at[(cls, L)])
        else: self.max_hp *= P.get('hp_mult', 1.0)
        self.spi = st['spi']
        self.base_mana = st['basemana']
        melee_cls = cls in ('WARRIOR', 'PALADIN', 'ROGUE', 'SHAMAN')
        self.ap = (2 * st['str'] + 3 * L - 20) if cls in ('WARRIOR', 'PALADIN', 'SHAMAN', 'DRUID') else (st['str'] + st['agi'] + 2 * L - 20)
        self.ap = max(0.0, self.ap)
        if melee_cls or cls == 'HUNTER':
            self.wdps, self.speed = P['melee_dps'](L) * g, P['melee_speed']
        else:
            self.wdps, self.speed = P['caster_melee_dps'](L) * g, P['caster_speed']
        if cls == 'ROGUE': self.wdps *= P['rogue_dual']; self.speed = 2.0
        self.style = P.get('weapon', '2h')               # '2h' or '1h_shield' (band 2 on; PLACEHOLDER weapon models)
        self.block = self.fx.block
        if self.style == '1h_shield':
            self.wdps *= P['onehand_mult']; self.block += P['shield_block']
        self.bow = (P['bow_dps'](L) * g * (1 + self.fx.ranged_pct / 100.0), P['bow_speed']) if cls == 'HUNTER' else None
        self.mob = D['mobs'][min(L, max(D['mobs']))]
        if P.get('mob_hp_mult', 1.0) != 1.0:              # d034: the damage-side check (CMaNGOS median health x0.85)
            self.mob = dict(self.mob, hp=self.mob['hp'] * P['mob_hp_mult'])
        self.mob_arm = self.mob['armor'] / (self.mob['armor'] + 400 + 85 * L)
        a = P['armor'][cls] * L + (2 * st['agi'] if P.get('agi_armor', True) else 0)   # d034: + 2 x Agility
        if self.style == '1h_shield': a += P['shield_armor'](L)
        a *= 1 + self.fx.armor_pct / 100.0
        a *= P.get('armor_mult', 1.0)
        self.armor = a
        self.my_arm = a / (a + 400 + 85 * L)
        self.can_parry = L >= PARRY_FROM.get(cls, 999)
        self.can_block = self.style == '1h_shield' and cls in ('WARRIOR', 'PALADIN', 'SHAMAN')
        self.sp = {}
        for name in D['learn'].get(cls, {}):
            if name in D.get('talents', {}).get(cls, ()) and not self.talents.get(name): continue   # talents only when bought
            r = rank(D, cls, name, L)
            if r: self.sp[name] = r
        self.wand = wand_dps(D, L) * g * (1 + self.fx.wand_pct / 100.0) if cls in WAND_CLASSES else 0.0
        self.rb_ap = 0.0
        rb = self.sp.get('Rockbiter Weapon')
        if rb and rb['id'] in D.get('rb_passive', {}):
            pr = D['rb_passive'][rb['id']]
            e = next((pr['effects'][i] for i in sorted(pr['effects'])), None)
            self.rb_ap = LS.eff_value(e, L) if e else 0.0
            if self.fx is not NOFX: self.rb_ap *= 1 + self.fx.row_pct(self, D.get('spell_flags', {}).get(pr.get('id')), 3) / 100.0
    def has(self, n): return n in self.sp
    def move_row(self, name):
        """The highest rank of a movement spell learned by this level, or None (D-028 point 7)."""
        best = None
        for i, lv in self.D['learn'].get(self.cls, {}).get(name, []):
            r = self.D.get('moves', {}).get(i)
            if r and lv <= self.L and (best is None or lv >= best[1]): best = (r, lv)
        return best[0] if best else None
    def moves(self):
        """The ways to travel this character has at this level: walk, its class's speed spells, a mount."""
        out = ['walk']
        for key, name in MOVE_SPELLS.get(self.cls, {}).items():
            r = self.move_row(name)
            if r and (r['pct'] or r['leap']) and (key != 'dash' or self.move_row('Cat Form')): out.append(key)
        if self.L >= self.P.get('mount_level', MOUNT['level']): out.append('mount')
        return out
    def passive_pct(self, mounted=False):
        """Speed from talents (Pursuit of Justice: movement, then mounted), label sim."""
        n = SPEED_TALENTS.get(self.cls)
        return talent_val(self.D, self.cls, n, self.talents.get(n, 0), 1 if mounted else 0) if n else 0.0
    def swing(self, extra_ap=0.0): return (self.wdps + (self.ap + extra_ap) / 14) * self.speed
    def rage_c(self): L = self.L; return 0.0091107836 * L * L + 3.225598133 * L + 4.2652911

# ---------------------------------------------------------------------------------------------- one fight
class Fight:
    """The state a way of playing reads: s.t, s.res (mana, rage or energy), s.cp, s.mana_pct, s.alive, s.melee,
    s.ready(spell), s.on(dot), s.pull (the first GCD), s.has(spell)."""
    LONG = ('ls', 'ls_charges', 'rb', 'thorns', 'thorns_dmg', 'pot_cd')     # buffs that last minutes: carried from one pull to the next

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
        self.sunders = {}; self.form = None; self.rage = 0.0; self.max_hp = k.max_hp
        self.pet_hp = self.buffs.get('pet_hp', 0.0) if k.P.get('pet') else 0.0
        if self.pet_hp > 0: self.reach = 1e9            # the mobs go for the pet; they turn on you if it dies
        # d030: enemy i joins the fight arrive_gap_s after enemy i-1; held[i]: crowd control keeps it off until then;
        # deb[i]: its damage debuffs {name: (share of its damage left, until)}
        gap = k.P.get('arrive_gap_s', 0.0)
        self.arrive = [i * gap for i in range(enemies)]
        self.held = [-1.0] * enemies; self.breaks = [True] * enemies; self.deb = [{} for _ in range(enemies)]
        self.log = {'taken': 0.0, 'healed': 0.0, 'heals': 0, 'potions': 0, 'cc': 0, 'held_s': 0.0, 'most_at_once': 0}
    def present(self, i): return self.mobs[i] > 0 and self.t >= self.arrive[i]
    @property
    def alive(self): return sum(1 for i in range(self.n) if self.present(i))
    @property
    def left(self): return sum(1 for h in self.mobs if h > 0)
    def hitting(self, i):
        """Enemy i is on you: alive, arrived, in reach and not held by crowd control."""
        return self.present(i) and self.held[i] <= self.t and self.melee
    def mob_dps_share(self, i):
        m = 1.0
        for v, until in self.deb[i].values():
            if until > self.t: m *= v
        return m
    @property
    def melee(self): return self.t >= self.reach
    @property
    def mana_pct(self): return 100 * self.res / self.k.max_mana if self.k.max_mana else 0
    @property
    def pull(self): return self.casts == 0
    def has(self, n): return self.k.has(n)
    def ready(self, n, group=None):
        return self.k.has(n) and self.cd.get(group or n, 0) <= self.t and self.cost_ok(n)
    def rage_paid(self, n): return self.k.res == 'rage' or (self.form == 'bear' and n in BEAR_SPELLS)
    def cost(self, n):
        c = self.k.fx.cost(self.k, n, self.k.sp[n]['cost'])
        return c / 10 if self.rage_paid(n) else c
    def cost_ok(self, n): return (self.rage if (self.form == 'bear' and n in BEAR_SPELLS) else self.res) >= self.cost(n)
    def pay(self, n):
        if self.form == 'bear' and n in BEAR_SPELLS: self.rage -= self.cost(n)
        else: self.res -= self.cost(n)
    @property
    def sunder(self): return self.sunders.get(self.tgt(), 0)
    def mob_arm(self, i=None):
        """The mob's armor share after Sunder Armor on it (A_MOD_ARMOR_NO_MODS per stack, label sim)."""
        n = self.sunders.get(self.tgt() if i is None else i, 0)
        if not n: return self.k.mob_arm
        a = max(0.0, self.k.mob['armor'] - n * self.buffs.get('sunder_val', 0.0))
        return a / (a + 400 + 85 * self.k.L)
    def on(self, n): return self.dots.get((n, self.tgt()), -1) > self.t
    def tgt(self):
        # an enemy on you first, then one held by crowd control (attacking it may break the hold)
        for i in range(self.n):
            if self.present(i) and self.held[i] <= self.t: return i
        for i in range(self.n):
            if self.present(i): return i
        for i, h in enumerate(self.mobs):
            if h > 0: return i
        return 0
    def wroll(self):
        """d035: this hit's share of the weapon's average damage, uniform in 1 -/+ weapon_spread (no roll at 0)."""
        v = self.k.P.get('weapon_spread', 0.0)
        return 1.0 + v * (2 * self.rng.random() - 1) if v else 1.0
    def hit(self, base, phys, i=None, spell=False, name=None):
        k, rng, fx = self.k, self.rng, self.k.fx
        miss = (0.04 if spell else 0.10) - ((fx.spell_hit if spell else fx.melee_hit) + fx.hit(k, name)) / 100.0
        if rng.random() < miss: return 0.0
        j = self.tgt() if i is None else i
        d = base * (1 - self.mob_arm(j) if phys else 1) * k.P['dmg_mult'] * fx.dmg(k, name, phys, spell)
        crit = 0.05 + ((fx.spell_crit if spell else fx.melee_crit) + fx.crit(k, name)) / 100.0
        was_crit = rng.random() < crit
        if was_crit:
            m = 1.5 if spell else 2.0
            d *= 1 + (m - 1) * (1 + fx.critdmg(k, name) / 100.0)
        for hook in ON_HIT: hook(self, d, phys and not spell, was_crit)
        if self.mobs[j] > 0:
            self.mobs[j] -= d; self.dealt += d
            if self.held[j] > self.t and self.breaks[j] and d > 0: self.held[j] = self.t
        return d

def rage_gain(f, dealt=0.0, taken=0.0):
    k = f.k
    if f.form == 'bear':
        f.rage = min(100.0, f.rage + (7.5 * dealt + 2.5 * taken) / k.rage_c()); return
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
    # d035: one Lightning Bolt a fight, after the buffs. f.pull ("no cast yet") was never true once Lightning Shield
    # and the imbue went up first, so this way was the Earth Shock way. The model starts a Shaman in melee, so the
    # Bolt is cast there (MODEL: the walk-in a real pull saves is not counted).
    if not f.buffs.get('bolted') and f.ready('Lightning Bolt'):
        f.buffs['bolted'] = 1; return 'Lightning Bolt'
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
    if n not in QUEUED: f.pay(n)          # a next-swing spell is paid when the swing lands (it was paid twice before d029)
    f.casts += 1; f.last_cast = t
    group = 'shock' if n.endswith('Shock') and k.cls == 'SHAMAN' else n
    cd = k.fx.cd(k, n, r['cd'])
    if cd > 0: f.cd[group] = t + cd
    cast = max(0.0, k.fx.cast(k, n, r['cast']))
    f.gcd = t + max(1.5 if k.res != 'energy' else 1.0, cast)
    if cast > 0:
        f.cast_end = t + cast; f.cast = n; return
    land(f, n)

SLOWS = ('Frostbolt',)    # spells whose slow is modelled (A_MOD_DECREASE_SPEED); Concussive Shot is kiting
def P_of(f): return f.k.P

def mh_special(f, d):
    """A main-hand melee ability that landed runs the on-hit hooks as a swing does (d030: WoWSims's Windfury and
    Flametongue passives take melee abilities as well as white swings, proc flags 0x14)."""
    if d > 0:
        for hook in ON_SWING: hook(f, d)
    return d

def land(f, n):
    k, L, r = f.k, f.k.L, f.k.sp[n]
    t = f.t
    if n in EXTRA_LAND: return EXTRA_LAND[n](f, r)
    if n in QUEUED: f.queued = n; return
    if land_care(f, n, r): return
    if n == 'Seal of Righteousness': f.buffs['seal'] = t + (r['dur'] or 30); return
    if n == 'Judgement':
        jr = k.sp.get('Judgement of Righteousness')
        if jr: f.hit(direct(jr, L), False, spell=True, name='Judgement of Righteousness')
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
        e = eff(r, 'E_NORMALIZED_WEAPON_DMG'); mh_special(f, f.hit(k.swing() + (LS.eff_value(e, L) if e else 0), True, name=n)); f.cp = min(5, f.cp + 1); return
    if n == 'Eviscerate':
        e = eff(r, 'E_SCHOOL_DAMAGE'); base = (LS.eff_value(e, L) if e else 0) + r.get('ppr', 0) * f.cp
        f.hit(base, True, name=n); f.cp = 0; return
    if n == 'Raptor Strike':
        e = eff(r, 'E_WEAPON_DAMAGE'); mh_special(f, f.hit(k.swing() + (LS.eff_value(e, L) if e else 0), True, name=n)); return
    if n == 'Holy Strike':
        e = eff(r, 'E_NORMALIZED_WEAPON_DMG'); pct = eff(r, 'E_WEAPON_PERCENT_DAMAGE')
        mh_special(f, f.hit((k.swing() + (LS.eff_value(e, L) if e else 0)) * (pct['bp'] / 100 if pct else 1), True, name=n)); return
    if n == 'Thunder Clap':
        js = [i for i in range(f.n) if f.present(i)]
        for i in js: f.hit(direct(r, L), False, i=i, spell=True, name=n)
        if f.k.P.get('use_cc', True): apply_debuff(f, n, r, js)    # d030: its attack speed slow (sim row)
        return
    slow = next((e for e in r['effects'].values() if e['type'] == 'E_APPLY_AURA' and e['bp'] < 0 and e['period'] == 0
                 and n in SLOWS), None)
    if slow and not f.melee:
        # a slow that lands before the mob reaches you keeps it off longer: it covers the rest of the way at (1 - p)
        p_ = min(0.9, -slow['bp'] / 100.0); left = f.reach - t
        f.reach += min(r['dur'] or 0, left / (1 - p_)) * p_
    dt = dot(r, L)
    if dt:
        ticks = dt[2]
        if k.fx is not NOFX: ticks = max(1, int(round(k.fx.dur(k, n, dt[1] * dt[2]) / dt[1])))
        f.dots[(n, f.tgt())] = t + dt[1] * ticks
        f.dots[(n, f.tgt(), 'tick')] = (dt[0] * k.fx.dot(k, n), dt[1], t + dt[1])
    d = direct(r, L)
    if d: f.hit(d, False, spell=True, name=n)

LAST = {}          # the last fight's log (taken, healed, heals, potions, crowd control, died_at), for the sanity check
TRACE = None       # a list to record (t, health %, enemies on you, enemies left) every second, or None

def heal_amount(f, n):
    e = eff(f.k.sp[n], 'E_HEAL')
    return LS.eff_value(e, f.k.L) * f.k.P['dmg_mult'] if e else 0.0

# crowd control used by every class when more than one enemy is up (use_cc). Each entry: the spell (aura from its
# sim row), whom it holds ('all' near you, or 'other': one enemy you are not attacking), the cap on the hold (a
# PH key, or None: the row's duration), and whether your damage on that enemy ends it.
CC_RULES = {
    'MAGE': [('Frost Nova', 'all', 'root_hold_s', False)],    # A_MOD_ROOT: you step away; the cap covers breaks
    'WARLOCK': [('Fear', 'other', 'fear_hold_s', True)],      # A_MOD_FEAR
    'PRIEST': [('Psychic Scream', 'all', 'fear_hold_s', True)],
    'PALADIN': [('Hammer of Justice', 'other', None, False)], # A_MOD_STUN
    'ROGUE': [('Gouge', 'other', None, True)],                # A_MOD_STUN that damage ends
}
# enemy damage debuffs (sim rows): the share of an enemy's damage left while it holds (Thunder Clap: attack speed;
# Demoralizing Shout and Roar: attack power, taken as its share of the enemy's attack power, ap = 14 x dps)
DEBUFFS = {'Thunder Clap': 'haste', 'Demoralizing Shout': 'ap', 'Demoralizing Roar': 'ap'}
# not modelled, with the reason: they only slow how an enemy moves, which counts only when it runs away or for
# kiting, and the model's enemies stand and fight
NOT_MODELLED_CC = {'Hamstring': 'a movement slow: the model\'s enemies stand and fight (fleeing not modelled)',
                   'Earthbind Totem': 'a movement slow: the model\'s enemies stand and fight',
                   'Entangling Roots': 'a root on a caster Druid\'s pull: not modelled yet',
                   'Wing Clip': 'a movement slow, for kiting: the Hunter kite way covers it as kite_s',
                   'Renew': 'a heal over time: only cast heals are modelled', 'Rejuvenation': 'a heal over time: only cast heals are modelled',
                   'Lay on Hands': 'a 20 minute cooldown: once in many pulls, not modelled'}

def self_care(f):
    """d030: what the character does for itself before the way's choice: a cast heal when low (the biggest it has
    the mana for), then crowd control or an enemy debuff when more than one enemy is up. None: nothing now."""
    k, P, t = f.k, f.k.P, f.t
    if P.get('heal_cast', True) and f.form is None and f.hp < f.max_hp * P['heal_at_pct'] / 100:
        best = max((n for n in HEALS if n in k.sp and f.cost_ok(n)), key=lambda n: heal_amount(f, n), default=None)
        if best: return best
    if not P.get('use_cc', True): return None
    on_me = [i for i in range(f.n) if f.hitting(i)]
    if len(on_me) >= 2:
        for n, who, _, _ in CC_RULES.get(k.cls, ()):
            if f.ready(n) and not any(f.held[i] > t for i in range(f.n)): return n
        for n, kind in DEBUFFS.items():
            if n == 'Thunder Clap': continue                     # the Warrior's ways cast it already; its slow is in land
            if f.ready(n) and any(n not in f.deb[i] or f.deb[i][n][1] <= t for i in on_me): return n
    return None

def land_care(f, n, r):
    """The landing of a self_care spell, or False if n is not one."""
    k, t = f.k, f.t
    if n in HEALS and eff(r, 'E_HEAL'):
        h = heal_amount(f, n); f.hp = min(f.max_hp, f.hp + h); f.log['healed'] += h; f.log['heals'] += 1
        return True
    rule = next((x for x in CC_RULES.get(k.cls, ()) if x[0] == n), None)
    if rule:
        _, who, cap, breaks = rule
        dur = r['dur'] or 0.0
        hold = min(dur, k.P[cap]) if cap else dur
        tg = f.tgt()
        if who == 'all': js = [i for i in range(f.n) if f.present(i)]
        else:   # an enemy you are not attacking, with none of your damage over time on it (that would end a fear)
            js = [i for i in range(f.n) if f.present(i) and i != tg and not any(key[1] == i for key in f.dots if len(key) == 2 and f.dots[key] > t)][:1]
        d = direct(r, k.L)
        if d and who == 'all':
            for i in js: f.hit(d, False, i=i, spell=True, name=n)   # its own damage lands before the hold
        for i in js: f.held[i] = t + hold; f.breaks[i] = breaks; f.log['held_s'] += hold
        f.log['cc'] += 1
        return True
    if n in DEBUFFS and n != 'Thunder Clap':
        apply_debuff(f, n, r, [i for i in range(f.n) if f.present(i)])
        return True
    return False

def apply_debuff(f, n, r, js):
    k = f.k
    e = next((e for e in r['effects'].values() if e['type'] == 'E_APPLY_AURA' and e['bp'] < 0), None)
    if not e: return
    v = LS.eff_value(e, k.L)
    # haste -20: swings take 1 / (1 - 0.2)... read conservatively as 1 / 1.2 of the damage; attack power -x: x / 14 dps off
    share = 1 / (1 - v / 100.0) if DEBUFFS[n] == 'haste' else max(0.0, 1 + v / (14 * k.mob['dps']))
    for i in js: f.deb[i][n] = (share, f.t + (r['dur'] or 10.0))

def potion(f):
    """d030 (potions True): a healing potion under heal_at_pct health, a mana potion under 20% mana; they share
    one 2 minute cooldown (WoWSims db: category 4, 120000 ms), carried from pull to pull; no global cooldown."""
    k, P, t = f.k, f.k.P, f.t
    if not P.get('potions') or f.buffs.get('pot_cd', -1) > t: return
    kind = 'hp' if f.hp < f.max_hp * P['heal_at_pct'] / 100 else ('mana' if k.max_mana and f.res < 0.2 * k.max_mana else None)
    if not kind: return
    row = None
    for item, lvl, sid in POTIONS[kind]:
        if lvl <= k.L and sid in k.D['rows']: row = k.D['rows'][sid]
    if not row: return
    e = eff(row, 'E_HEAL' if kind == 'hp' else 'E_ENERGIZE')
    v = e['bp'] if e else 0.0
    if kind == 'hp': f.hp = min(f.max_hp, f.hp + v); f.log['healed'] += v
    else: f.res = min(k.max_mana, f.res + v)
    f.buffs['pot_cd'] = t + 120.0; f.log['potions'] += 1

def fight(k, way, enemies, rng, hp, mana, keep=None):
    """One pull: returns (seconds, health left, mana left, died, long buffs left with their seconds to run)."""
    f = Fight(k, enemies, rng, hp, mana, keep)
    P, dt = k.P, k.P['dt']
    imp = k.sp.get('Firebolt') if k.cls == 'WARLOCK' and k.has('Summon Imp') else None
    while f.left and f.t < P['max_fight']:
        t = f.t
        if f.cast and t >= f.cast_end:
            n = f.cast; f.cast = None; land(f, n)
        busy = f.cast is not None
        if f.left and not f.alive:                      # the next enemy has not arrived yet: wait for it
            f.t += dt; continue
        f.log['most_at_once'] = max(f.log['most_at_once'], sum(1 for i in range(f.n) if f.hitting(i)))
        # d030: heal, potion and crowd control come before the way's own choice
        if not busy and t >= f.gcd:
            pick = self_care(f)
            if pick: use(f, pick); f.casts -= 1; busy = f.cast is not None
        potion(f)
        # auto attacks: melee once in reach, the bow before (Hunter), the wand when the way says so
        choice = way(f) if (t >= f.gcd and not busy) else None
        if choice and choice not in ('wand', 'melee'):
            use(f, choice); busy = f.cast is not None
        wanding = choice == 'wand' and k.wand > 0
        if choice == 'wand' and k.wand <= 0: choice = 'melee'
        if wanding and not busy and t >= f.shoot_at:
            f.shoot_at = t + 1.5; f.hit(k.wand * 1.5, False, spell=True); f.gcd = t + 1.5
        if k.bow and not f.melee and not busy and t >= f.shoot_at:
            f.shoot_at = t + k.bow[1]; f.hit((k.bow[0] * f.wroll() + k.ap / 14) * k.bow[1], True)
        if choice: f.mode = choice
        caster_idle = k.cls in ('MAGE', 'WARLOCK', 'PRIEST', 'DRUID') and f.mode != 'melee'
        if f.form == 'bear': caster_idle = False
        swing_ok = f.melee or (f.pet_hp > 0 and f.mode == 'melee')      # with a pet tanking you walk in to hit
        if swing_ok and not busy and not wanding and not caster_idle and t >= f.swing_at:
            speed = f.buffs.get('form_speed', k.speed) if f.form else k.speed
            gap = speed                                   # haste shortens the wait, not the damage of a swing
            for h in SWING_SPEED: gap = h(f, gap)
            f.swing_at = t + gap
            extra = (k.rb_ap if f.buffs.get('rb', -1) > t else 0.0) + (f.buffs.get('form_ap', 0.0) if f.form else 0.0)
            base = (k.wdps * f.wroll() + (k.ap + extra) / 14) * speed
            q = f.queued
            if q in QUEUED and f.cost_ok(q):
                e = eff(k.sp[q], QUEUED[q]); base += LS.eff_value(e, k.L) if e else 0
                f.pay(q); f.queued = None
                d = f.hit(base, True, name=q)
            else:
                f.queued = None if q in QUEUED else q
                d = f.hit(base, True); rage_gain(f, dealt=d)
            if d > 0:
                for hook in ON_SWING: hook(f, d)
        # damage over time
        for key, v in list(f.dots.items()):
            if len(key) == 3 and v[2] <= t:
                n, i = key[0], key[1]
                if f.dots.get((n, i), -1) >= t - 1e-9 and f.mobs[i] > 0:
                    d = v[0] * P['dmg_mult']; f.mobs[i] -= d; f.dealt += d
                    if f.held[i] > t and f.breaks[i]: f.held[i] = t
                    f.dots[key] = (v[0], v[1], v[2] + v[1])
                else:
                    del f.dots[key]
        if imp and t >= f.pet_at:
            f.pet_at = t + max(2.0, imp['cast'] or 2.0)
            f.hit(direct(imp, k.L), False, spell=True, name='Firebolt')
        # energy
        if k.res == 'energy': f.res = min(100.0, f.res + 10 * dt)
        # a pet (Hunter, Warlock Voidwalker: band 2 on) holds the mobs while it lives, and hits them
        if f.pet_hp > 0:
            pk = P['pet']
            d = k.mob['dps'] * pk['dps_mult'] * (1 - f.mob_arm()) * dt
            j = f.tgt(); f.mobs[j] -= d; f.dealt += d
            f.pet_hp -= sum(f.mob_dps_share(i) for i in range(f.n) if f.present(i) and f.held[i] <= t) * k.mob['dps'] * P['mob_dps_mult'] * pk['taken_mult'] * dt
            if f.pet_hp <= 0:
                f.pet_hp = 0.0; f.buffs['pet_dead'] = 1; f.reach = t     # the mobs turn on you
        # the mobs hit back once they reach you
        elif f.melee:
            arm = f.buffs.get('form_arm', k.my_arm) if f.form else k.my_arm
            fx = k.fx
            if P.get('hit_table') == 'd029':
                avoid = (fx.dodge + fx.parry + k.block * P['block_share']) / 100.0
                lands = 0.9
            else:
                # the enemy's hit table (game, classic rule): miss, your dodge, parry with the skill, block with a
                # shield (half of the blocked hit stopped, PLACEHOLDER), and its 5% crits for double damage
                avoid = (P['dodge_base'] + fx.dodge + (P['parry_base'] + fx.parry if k.can_parry else 0)
                         + ((P['shield_block'] if k.can_block else 0) + fx.block) * P['block_share']) / 100.0
                lands = (1 - P['mob_miss'] / 100.0) * (1 + P['mob_crit'] / 100.0)
            taken = (1 - fx.taken_pct / 100.0) * (1 - min(0.9, avoid))
            for i in range(f.n):
                if f.hitting(i):
                    d = k.mob['dps'] * P['mob_dps_mult'] * f.mob_dps_share(i) * (1 - arm) * lands * dt * taken
                    if f.shield > 0:
                        a = min(f.shield, d); f.shield -= a; d -= a
                    f.hp -= d; f.log['taken'] += d; rage_gain(f, taken=d)
                    swing = f.rng.random() < dt / P['mob_swing_s']   # this tick holds one of the mob's swings
                    if swing and f.buffs.get('thorns', -1) > t:
                        d2 = f.buffs.get('thorns_dmg', 0) * P['dmg_mult']; f.mobs[i] -= d2; f.dealt += d2
                    ls = f.buffs.get('ls', -1) > t and f.buffs.get('ls_charges', 0) > 0
                    if ls and swing:
                        trig = ls_trigger(k)
                        f.buffs['ls_charges'] -= 1
                        if trig: f.hit(direct(trig, k.L), False, i=i, spell=True)
            # the d029 heal: instant, no cast time (kept only for the before-and-after check, heal_cast False)
            heal = next((k.sp[h] for h in ('Lesser Heal', 'Healing Touch', 'Healing Wave', 'Holy Light') if h in k.sp), None)
            if not P.get('heal_cast', True) and heal and f.form is None and not busy and t >= f.gcd and f.hp < f.max_hp * P['heal_at_pct'] / 100 and f.res >= heal['cost']:
                e = eff(heal, 'E_HEAL'); f.res -= heal['cost']; f.gcd = t + max(1.5, heal['cast'])
                f.cast_end = t + heal['cast']
                f.hp = min(f.max_hp, f.hp + (LS.eff_value(e, k.L) if e else 0))
            if f.hp <= 0:
                if TRACE is not None: TRACE.append((round(f.t, 1), 0.0, sum(1 for i in range(f.n) if f.hitting(i)), f.left))
                LAST.clear(); LAST.update(f.log, died_at=f.t, left=f.left)
                return f.t, 0.0, f.res, True, {}
        if TRACE is not None and int(round(f.t / dt)) % int(round(1 / dt)) == 0:
            TRACE.append((round(f.t, 1), round(100 * f.hp / f.max_hp, 1), sum(1 for i in range(f.n) if f.hitting(i)), f.left))
        f.t += dt
    LAST.clear(); LAST.update(f.log, died_at=None, left=f.left)
    keep = {b: (v - f.t if b not in KEEP_ABS else v) for b, v in f.buffs.items() if b in Fight.LONG}
    if P.get('pet'): keep['pet_hp'] = f.pet_hp; keep['pet_dead'] = f.buffs.get('pet_dead', 0)
    hp = f.hp * k.max_hp / f.max_hp if f.form else f.hp       # leaving a form keeps the health share
    return f.t, hp, (f.res if k.res == 'mana' else 0.0), f.hp <= 0, keep

def travel(k, mv, yards, clock, cds, mana):
    """Seconds and mana to cover the way to the next pull (D-028 point 6). Speed effects do not stack: the highest
    counts, as A_MOD_INCREASE_SPEED does; a mount adds Pursuit of Justice's mounted part. cds holds cooldowns."""
    P = k.P
    walk_v = RUN_YPS * (1 + k.passive_pct() / 100)
    walk = yards / walk_v
    if mv == 'walk': return walk, 0.0
    if mv == 'mount':
        v = RUN_YPS * (1 + (MOUNT['pct'] + k.passive_pct(True)) / 100)
        return P.get('mount_cast', MOUNT['cast']) + yards / v, 0.0
    r = k.move_row(MOVE_SPELLS[k.cls][mv])
    cost = r['cost'] + r['cost_pct'] / 100 * k.base_mana
    if mv == 'dash':
        cat = k.move_row('Cat Form'); cost += cat['cost_pct'] / 100 * k.base_mana if cat else 0
    if mv == 'cheetah': cost += P['aspect_back_cost']
    if k.max_mana and cost > mana: return walk, 0.0              # not the mana for it: walk
    fast_v = RUN_YPS * (1 + max(k.passive_pct(), r['pct']) / 100)
    if mv == 'cheetah':                                          # off near enemies, so a hit does not daze
        near = P['daze_share']
        return near * yards / walk_v + (1 - near) * yards / fast_v, cost
    if mv in ('wolf', 'travel'):
        cast = r['cast']
        if mv == 'wolf': cast = max(0.0, cast + talent_val(k.D, k.cls, 'Improved Ghost Wolf', k.talents.get('Improved Ghost Wolf', 0)) / 1000)
        return cast + yards / fast_v, cost
    if mv in ('sprint', 'dash'):                                 # 15 s of speed, then the cooldown
        if clock < cds.get(mv, -1e9): return walk, 0.0
        cds[mv] = clock + r['cd']
        burst = fast_v * r['dur']
        t = yards / fast_v if yards <= burst else r['dur'] + (yards - burst) / walk_v
        return t, cost
    if mv == 'blink':                                            # a leap each time the cooldown allows
        t, left, spent = 0.0, yards, 0.0
        while left > 0:
            ready = cds.get(mv, -1e9) - clock
            if ready <= t and (not k.max_mana or spent + cost <= mana):
                left -= r['leap']; spent += cost; cds[mv] = clock + t + r['cd']
                continue
            step = min(left, max(0.0, ready - t) * walk_v) if ready > t and (not k.max_mana or spent + cost <= mana) else left
            t += step / walk_v; left -= step
        return t, spent
    return walk, 0.0

def series(k, way, enemies, rng, mv='walk'):
    """A string of pulls, scored by seconds per mob (kill + rest + travel + deaths)."""
    P = k.P
    hp, mana = k.max_hp, k.max_mana
    kill = rest = trav = lost = used = 0.0; deaths = killed = 0; keep = {}; clock = 0.0; cds = {}
    yards = P.get('travel_yd', TRAVEL['mid'])
    for _ in range(P['pulls']):
        gap = 0.0
        low_m = k.max_mana and mana < k.max_mana * P['rest_mana_pct'] / 100
        pet = P.get('pet')
        pet_low = pet and keep.get('pet_hp', pet['hp']) < pet['hp'] * P['rest_hp_pct'] / 100
        if low_m or pet_low or hp < k.max_hp * P['rest_hp_pct'] / 100:
            dr, fo = rest_rates(k.D, k.L)
            drink = dr * P['drink_mult'] + P['ooc_regen'](k.spi, k.L); eat = fo * P['eat_mult']
            r = max((k.max_mana - mana) / drink if k.max_mana else 0, (k.max_hp - hp) / eat)
            if pet:
                # the pet heals as fast as you eat, scaled to its health (PLACEHOLDER); a dead pet is revived first
                r = max(r, (pet['hp'] - keep.get('pet_hp', pet['hp'])) / eat * k.max_hp / pet['hp'])
                if keep.get('pet_dead'): r += pet['revive_s']
                keep['pet_hp'] = pet['hp']; keep['pet_dead'] = 0
            rest += r; hp, mana = k.max_hp, k.max_mana; gap += r
        if pet and 'pet_hp' not in keep: keep['pet_hp'] = pet['hp']
        tr, tmana = travel(k, mv, yards, clock + gap, cds, mana)
        if k.max_mana: mana -= tmana
        trav += tr; gap += tr
        keep = {b: (v - gap if b not in KEEP_ABS else v) for b, v in keep.items()}
        if k.max_mana: mana = min(k.max_mana, mana + P['ooc_regen'](k.spi, k.L) * tr)
        hp_before, mana_before = hp, mana
        s, hp, mana, died, keep = fight(k, way, enemies, rng, hp, mana, keep)
        clock += gap + s
        kill += s
        lost += 100 * (hp_before - (0 if died else hp)) / k.max_hp
        if k.max_mana: used += 100 * max(0.0, mana_before - mana) / k.max_mana
        if died:
            deaths += 1; hp, mana = k.max_hp, k.max_mana
            if pet: keep['pet_hp'] = pet['hp']; keep['pet_dead'] = 0
        else:
            killed += enemies
    total = kill + rest + trav + deaths * P['death_s']
    return {'per_mob': total / max(1, killed), 'kill': kill / P['pulls'], 'rest': rest / P['pulls'], 'travel': trav / P['pulls'],
            'deaths': deaths / P['pulls'], 'hp_lost': lost / P['pulls'], 'mana_used': used / P['pulls']}

def seed_of(*parts):
    return zlib.crc32('|'.join(str(p) for p in parts).encode())

def score(D, cls, L, key, gear, enemies, levelstats=None, P=None, seed=1, mv='walk'):
    P = P or PH
    way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
    k = Kit(D, cls, L, gear, levelstats, P)
    keys = ('per_mob', 'kill', 'rest', 'travel', 'deaths', 'hp_lost', 'mana_used')
    acc = dict.fromkeys(keys, 0.0)
    for it in range(P['iterations']):
        r = series(k, way, enemies, random.Random(seed_of(seed, cls, L, key, gear, enemies, it)), mv)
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
    P1['travel_yd'] = P1['travel_s'] * RUN_YPS        # E-19 trips are seconds walked: the same seconds here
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
    # 1. per class: the way and dmg_mult. Pass 1 from kill time alone (it barely depends on the shared settings).
    #    d036: kill time can't tell a way from a damage multiplier (Heroic Strike at x1.3 kills as fast as Thunder
    #    Clap at x1.19), so pass 2 picks again from kill time, health lost and rest time, with pass 1's shared
    #    settings, then the shared settings are fitted again.
    cl = {}
    def pick(cls, rows, with_hp):
        best = None
        for key in [w[0] for w in WAYS[band][cls]]:
            pp = dict(P0, **sh)
            def kerr(g, key=key, pp=pp):
                e = 0.0
                for L, o in rows.items():
                    m = model_at(D, cls, L, key, dict(pp, dmg_mult=g), levelstats)
                    e += math.log(max(m['kill'], 0.1) / max(o['kill'], 0.1)) ** 2
                    if with_hp and o.get('hp_fights') and o.get('hp_lost') is not None:
                        e += math.log(max(m['hp_lost'], 0.5) / max(o['hp_lost'], 0.5)) ** 2
                    if with_hp and o.get('rest') is not None:
                        e += math.log(max(m['rest'], 0.5) / max(o['rest'], 0.5)) ** 2
                return e
            g = min(GRID, key=kerr); e = kerr(g)
            if best is None or e < best[0]: best = (e, key, g)
        return {'way': best[1], 'dmg_mult': best[2]}
    for pass_ in (1, 2):
        for cls, rows in obs.items():
            cl[cls] = pick(cls, rows, pass_ == 2)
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
    P['travel_scale'] = P['travel_s'] * RUN_YPS / TRAVEL['mid']   # a fitted trip time moves the whole distance range
    c = (b.get('classes') or {}).get(cls)
    if c: P['dmg_mult'] = c['dmg_mult']
    return P, bool(c and c.get('calibrated'))

# ---------------------------------------------------------------------------------------------- runs
# Saved results are stamped with the model version. A new version runs into its own subfolder, so results of
# an older model are never resumed or read by a newer one (0.3.17 bug: 0.3.14 results crashed the verdict).
MODEL_VERSION = 'd036-1'      # d033: Forever health formula (15 per Stamina, race share); d029: Heroic Strike paid once (was twice), 5 gear and 5 travel points, band 2      # raise when a change alters what a result file holds or means

def _sha(path):
    if not path or not os.path.exists(path): return 'none'
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()

def _plain(v):
    """A setup value as JSON: a function by its values at levels 1-63 (the gear and weapon curves)."""
    if callable(v):
        try: return [round(v(L), 6) for L in range(1, 64)]
        except TypeError: return [round(v(100, L), 6) for L in range(1, 64)]     # ooc_regen(spirit, level)
    if isinstance(v, dict): return {str(k): _plain(x) for k, x in sorted(v.items(), key=lambda i: str(i[0]))}
    if isinstance(v, (list, tuple)): return [_plain(x) for x in v]
    return v

def fingerprint(wowsims, levelstats_path, calib_path, over=None, seed=None):
    """d035 (BiSIntel lesson 1): what a band result depends on, by part: the WoWSims checkout's commit, the
    levelstats CSV, the calibration file, the model (version and the sim's own source), and the setup (every PH
    value, gear, enemies, travel, the run's iterations, pulls and seed). Each part is a sha256, so a mismatch can
    name what changed."""
    head = 'none'
    if wowsims and os.path.isdir(os.path.join(wowsims, '.git')):
        try:
            head = subprocess.run(['git', '-C', wowsims, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip() or 'none'
        except OSError: head = 'none'
    here = os.path.dirname(os.path.abspath(__file__))
    src = hashlib.sha256(b''.join(open(os.path.join(here, f), 'rb').read() for f in ('bandsim.py', 'band2.py', 'levelsim.py', 'fightlen.py')
                                  if os.path.exists(os.path.join(here, f)))).hexdigest()
    setup = json.dumps(_plain({'PH': PH, 'GEAR': GEAR, 'ENEMIES': ENEMIES, 'TRAVEL': TRAVEL, 'over': over or {}, 'seed': seed}),
                       sort_keys=True, default=str)
    return {'wowsims': head, 'levelstats': _sha(levelstats_path), 'calib': _sha(calib_path),
            'model': MODEL_VERSION + ':' + src[:16], 'setup': hashlib.sha256(setup.encode()).hexdigest()[:16]}

def fingerprint_diff(old, new):
    """The parts of two fingerprints that differ, in plain words ([] when they match)."""
    names = {'wowsims': 'the WoWSims checkout', 'levelstats': 'the levelstats file', 'calib': 'the calibration file',
             'model': 'the sim model', 'setup': 'the setup (gear, armor, enemies, travel, iterations)'}
    if not old: return ['no fingerprint (results from before D-035)']
    return [names[k] for k in names if old.get(k) != new.get(k)]

def band_dir(out, band): return os.path.join(out, 'model_' + MODEL_VERSION, 'band_%02d' % band)
def task_path(out, band, cls, L): return os.path.join(band_dir(out, band), '%s_%02d.json' % (cls, L))
def stamp_path(out, band): return os.path.join(band_dir(out, band), 'model.json')

def other_results(out, band):
    """Folders under out that hold band results of another model version (or of none: before the stamp)."""
    found = []
    old = os.path.join(out, 'band_%02d' % band)
    if os.path.isdir(old) and any(f.endswith('.json') for f in os.listdir(old)): found.append(old)
    if os.path.isdir(out):
        for d in sorted(os.listdir(out)):
            p = os.path.join(out, d, 'band_%02d' % band)
            if d.startswith('model_') and d != 'model_' + MODEL_VERSION and os.path.isdir(p): found.append(p)
    return found

def require_results(out, band):
    """Stop with a plain message, not a traceback, when this model version has no band results in out."""
    sp = stamp_path(out, band)
    stamp = json.load(open(sp)) if os.path.exists(sp) else None
    if stamp and stamp.get('model') == MODEL_VERSION:
        made = (stamp.get('inputs') or {}).get('model')
        now = fingerprint(None, None, None)['model']
        if made and made != now:     # d035: the sim's source changed under the same version: read nothing
            raise SystemExit('band %d results in %s were made by another copy of the sim (%s, now %s): run the band again'
                             % (band, band_dir(out, band), made, now))
        return True
    old = other_results(out, band)
    msg = 'no band %d results of model %s in %s: run the band first (step 4)' % (band, MODEL_VERSION, out)
    if old: msg += '; results of another model version are kept, not read: ' + ', '.join(old)
    raise SystemExit(msg)

def run_task(args):
    root, learn, cls, L, band, levelstats, calib, seed, over = args
    if os.environ.get('BANDSIM_TEST_CRASH') == '%s:%d' % (cls, L): os._exit(9)    # test hook: a crash mid-run
    D = DATA_CACHE.get(root) or load(root, learn)
    DATA_CACHE[root] = D
    P, _ = params_for(calib, band, cls)
    P.update(over or {})
    res = {}
    moves = Kit(D, cls, L, 'typical', levelstats, P).moves()
    for key in [w[0] for w in WAYS[band][cls]]:
        for g in GEAR:
            for e in ENEMIES:
                for tk, tv in TRAVEL.items():
                    for mv in moves:
                        res['%s|%s|%d|%s|%s' % (key, g, e, tk, mv)] = score(
                            D, cls, L, key, g, e, levelstats, dict(P, travel_yd=tv * P.get('travel_scale', 1.0)), seed, mv)
    noise = noise_pct(D, cls, L, levelstats, P, seed)
    confirmed = confirm_finalists(D, cls, L, levelstats, P, seed, res, noise)
    res['_meta'] = {'noise_pct': noise, 'iterations': P['iterations'], 'confirmed': confirmed}
    return cls, L, res

# d035 (BiSIntel lesson 2): the noise of one result. The first way at typical gear, one enemy, middle travel, scored
# NOISE_REPEATS times with other seeds at the run's iterations: its spread (standard deviation over the mean, %).
# A way beats another only by more than twice that (and by tie_pct at least); close calls are scored again.
NOISE_REPEATS = 5
CONFIRM_MULT = 4

def noise_pct(D, cls, L, levelstats, P, seed):
    key = WAYS[band_of(L)][cls][0][0]
    tv = TRAVEL['mid'] * P.get('travel_scale', 1.0)
    xs = [score(D, cls, L, key, 'typical', 1, levelstats, dict(P, travel_yd=tv), seed_of(seed, 'noise', r), 'walk')['per_mob']
          for r in range(NOISE_REPEATS)]
    m = sum(xs) / len(xs)
    sd = (sum((x - m) ** 2 for x in xs) / (len(xs) - 1)) ** 0.5
    return round(100.0 * sd / m, 3) if m else 0.0

def tie_margin(noise):
    """The margin (%) a way must win by: twice the measured noise, and never under tie_pct."""
    return max(PH['tie_pct'], 2.0 * (noise or 0.0))

def confirm_finalists(D, cls, L, levelstats, P, seed, res, noise):
    """The narrow wins: each cell whose best way leads the next by at least the tie margin but less than twice it.
    Both are scored again at CONFIRM_MULT times the iterations, and those scores replace theirs, before any winner is
    claimed. A cell within the margin is a tie already and a wide lead needs no second look, so this costs little.
    Returns the cells scored again."""
    cells = {}
    for k in res:
        key, rest = k.split('|', 1)
        cells.setdefault(rest, {})[key] = res[k]['per_mob']
    done = []
    for rest, pm in sorted(cells.items()):
        if len(pm) < 2: continue
        a, b = sorted(pm, key=pm.get)[:2]
        lead = (pm[b] - pm[a]) / pm[b] * 100 if pm[b] else 0.0
        if not (tie_margin(noise) <= lead < 2 * tie_margin(noise)): continue
        g, e, tk, mv = rest.split('|')
        if mv != 'walk': continue         # ways are compared walking (cell()); the moves are compared on their own
        Pc = dict(P, iterations=P['iterations'] * CONFIRM_MULT, travel_yd=TRAVEL[tk] * P.get('travel_scale', 1.0))
        for key in (a, b):
            res['%s|%s' % (key, rest)] = score(D, cls, L, key, g, int(e), levelstats, Pc, seed_of(seed, 'confirm'), mv)
        done.append(rest)
    return done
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
    for o in other_results(a.out, a.band):
        say('results of another model version kept in %s, not used: model %s starts fresh in %s' % (o, MODEL_VERSION, band_dir(a.out, a.band)))
    os.makedirs(band_dir(a.out, a.band), exist_ok=True)
    todo = [(cls, L) for cls in (a.classes or CLASSES) for L in range(lo, hi + 1)
            if not (a.resume and os.path.exists(task_path(a.out, a.band, cls, L)))]
    have = [1 for cls in CLASSES for L in range(lo, hi + 1) if os.path.exists(task_path(a.out, a.band, cls, L))]
    if have and not a.resume:
        raise SystemExit('%s already holds band %d results: add --resume to go on from them, or use another --out folder'
                         % (a.out, a.band))
    over = {k: v for k, v in (('iterations', a.iterations), ('pulls', a.pulls)) if v}
    fp = fingerprint(a.wowsims, a.levelstats, a.calib, over, a.seed)
    sp = stamp_path(a.out, a.band)
    if have and a.resume:
        old = (json.load(open(sp)) if os.path.exists(sp) else {}).get('inputs')
        diff = fingerprint_diff(old, fp)
        if diff:
            raise SystemExit('band %d results in %s were made with other inputs (%s differ): nothing was mixed. Delete that '
                             'folder or use another --out folder to run the band again.' % (a.band, band_dir(a.out, a.band), ', '.join(diff)))
    LS.save_json(sp, {'model': MODEL_VERSION, 'band': a.band, 'inputs': fp})
    say('band %d (levels %d-%d): %d class levels to run, %d workers' % (a.band, lo, hi, len(todo), a.workers))
    t0 = time.time()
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

SITS = {'1': (1,), 'multi': MULTI}     # one enemy; several enemies over the pull sizes

def verdict(out, band, calib=None):
    """Per class and situation (one enemy; several enemies): for each gear level, the way that wins at every
    travel time and pull size by tie_pct, else no winner for that gear (D-028 point 2). kind 'wins' only when one
    way wins at every gear level. Seconds per mob are averaged over the band's levels."""
    lo, hi = BANDS[band]
    require_results(out, band)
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
        keys = [w[0] for w in WAYS[band][cls]]
        for sit, sizes in SITS.items():
            per_gear = {}
            for g in GEAR:
                winners, broke, worst = set(), [], 100.0
                for e in sizes:
                    for tk in TRAVEL:
                        means = {key: sum(cell(rows[L], '%s|%s|%d|%s' % (key, g, e, tk))['per_mob'] for L in rows) / len(rows) for key in keys}
                        order = sorted(means, key=means.get)
                        margin = (means[order[1]] - means[order[0]]) / means[order[1]] * 100 if len(order) > 1 else 100
                        need = tie_margin(max((rows[L].get('_meta') or {}).get('noise_pct', 0.0) for L in rows))
                        w = order[0] if margin >= need else None
                        winners.add(w); worst = min(worst, margin)
                        if w is None: broke.append('%d enemies, %s travel: within %.1f%% (twice the noise, at least %.0f%%)' % (e, tk, need, PH['tie_pct']))
                win = next(iter(winners)) if len(winners) == 1 else None
                if win is None and len(winners) > 1:
                    broke.append('the winner changes with travel time or pull size')
                per_gear[g] = {'winner': win, 'margin_pct': worst, 'broke': broke}
            wins = {v['winner'] for v in per_gear.values()}
            if len(wins) == 1 and None not in wins: kind = 'wins'
            elif wins == {None}: kind = 'tie'
            else: kind = 'depends on gear'
            res[cls][sit] = {'kind': kind, 'winner': next(iter(wins)) if kind == 'wins' else None, 'by_gear': per_gear}
    return res

def cell(r, k, mv='walk'):
    """One result: ways are compared walking (D-028 point 6 compares the moves on their own)."""
    return r[k + '|' + mv] if (k + '|' + mv) in r else r[k]

def load_rows(out, band, cls):
    lo, hi = BANDS[band]
    rows = {}
    for L in range(lo, hi + 1):
        p = task_path(out, band, cls, L)
        if not os.path.exists(p): return None
        rows[L] = json.load(open(p))
    return rows

def move_verdict(out, band):
    """Per class and situation: the way to travel that wins against walking and every other move, at every level of
    the band where it is learned, every fighting way, gear level, pull size and travel distance, by tie_pct. A move
    that wins at short distances and loses at long ones (or the reverse) 'depends on how far you travel'."""
    require_results(out, band)
    res = {}
    for cls in CLASSES:
        rows = load_rows(out, band, cls)
        if rows is None: res[cls] = {'missing': True}; continue
        res[cls] = {}
        for sit, sizes in SITS.items():
            by_tk, other, have = {}, set(), set()
            for tk in TRAVEL:
                wins = set()
                for L, r in rows.items():
                    mvs = sorted({k.rsplit('|', 1)[1] for k in r if k.count('|') == 4 and not k.startswith('_')})
                    if len(mvs) < 2: continue
                    have.update(m for m in mvs if m != 'walk')
                    for key in {k.split('|')[0] for k in r if not k.startswith('_')}:
                        for g in GEAR:
                            for e in sizes:
                                pm = {m: r['%s|%s|%d|%s|%s' % (key, g, e, tk, m)]['per_mob'] for m in mvs}
                                order = sorted(pm, key=pm.get)
                                margin = (pm[order[1]] - pm[order[0]]) / pm[order[1]] * 100
                                wins.add(order[0] if margin >= PH['tie_pct'] else None)
                by_tk[tk] = next(iter(wins)) if len(wins) == 1 else None
                other |= wins
            if not have: kind, win = 'none', None
            elif len(set(by_tk.values())) == 1 and None not in by_tk.values(): kind, win = 'wins', by_tk['low']
            elif len({w for w in by_tk.values() if w}) > 1 or (any(by_tk.values()) and None in by_tk.values()):
                kind, win = 'depends on distance', None
            else: kind, win = 'tie', None
            res[cls][sit] = {'kind': kind, 'winner': win, 'by_travel': by_tk, 'moves': sorted(have)}
    return res

MOVE_NAMES = {'walk': 'just walking', 'mount': 'riding a mount', 'sprint': 'Sprint between pulls', 'dash': 'Dash between pulls',
              'blink': 'Blink on the way', 'cheetah': 'Aspect of the Cheetah (off near enemies)', 'wolf': 'Ghost Wolf between pulls',
              'travel': 'Travel Form between pulls'}

def move_plain(cls, mv):
    lines = []
    for sit, who in (('1', 'one enemy'), ('multi', 'several enemies')):
        v = mv.get(sit) or {}
        if v.get('kind') in (None, 'none'): continue
        if v['kind'] == 'wins': lines.append('%s, %s: %s, at every distance' % (cls, who, MOVE_NAMES[v['winner']]))
        elif v['kind'] == 'depends on distance': lines.append('%s, %s: depends on how far you travel between pulls' % (cls, who))
        else: lines.append('%s, %s: no clear winner among %s' % (cls, who, ', '.join(MOVE_NAMES[m] for m in ['walk'] + v['moves'])))
    return lines

def plain(cls, band, v):
    """One plain line per class and number of mobs, for the report (and later the step). A winner shared by every
    gear level is said once; when only one gear level differs, only that one is named."""
    names = dict((w[0], w[1]) for w in WAYS[band][cls])
    say_ = lambda w: names[w] if w else 'no clear winner'
    lines = []
    for sit in SITS:
        x = v.get(sit)
        if not x: continue
        who = 'one enemy' if sit == '1' else 'several enemies'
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

# The guides' view per band, class and situation (D-028 point 3): the way of playing that ClassIntel's own starter
# steps describe, which cite Method or Warcraft Tavern (Data/<Class>Play.lua, starter). Our reading of our own steps,
# with the step it comes from; None = the guides say nothing that picks one of the ways.
GUIDE_VIEW = {1: {
    'WARRIOR': {'1': ('rend', 'tavern', 'Rend on enemies that will live a while; Heroic Strike with rage to spare'),
                'multi': ('tc', 'tavern', 'Thunder Clap when two or more enemies are on you')},
    'PALADIN': {'1': ('strike', 'method, tavern', 'Seal on, Judgement, Holy Strike whenever ready'),
                'multi': ('strike', 'method, tavern', 'the same steps')},
    'ROGUE': {'1': ('evis3', 'tavern', 'Eviscerate at 3 or more combo points'), 'multi': ('evis3', 'tavern', 'the same steps')},
    'HUNTER': {'1': ('kite', 'tavern, method', 'Serpent Sting, Arcane Shot, Concussive Shot and step back'),
               'multi': ('kite', 'tavern, method', 'the same steps')},
    'MAGE': {'1': ('blast', 'tavern', 'Frostbolt (Fireball before 4), Fire Blast when ready, wand when mana is low'),
             'multi': ('blast', 'tavern', 'the same steps')},
    'WARLOCK': {'1': ('dots_wand', 'method, tavern', 'Immolate, Corruption, then Shadow Bolt or your wand'),
                'multi': ('dots_wand', 'method, tavern', 'the same steps')},
    'PRIEST': {'1': ('pain_wand', 'method', 'Smite to pull, Shadow Word: Pain, then the wand'),
               'multi': ('pain_wand', 'method', 'the same steps')},
    'DRUID': {'1': ('moon', 'tavern, method', 'Wrath to pull, Moonfire, Wrath, melee when mana is low'),
              'multi': ('moon', 'tavern, method', 'the same steps')},
    'SHAMAN': {'1': ('bolt', 'tavern', 'Lightning Bolt to pull, Earth Shock, then melee'),
               'multi': ('bolt', 'tavern', 'the same steps')},
}}

def guide_check(band, v):
    """[(class, situation, status, sim way, guide way, guide note)]: status 'show' (sim wins and the guides agree),
    'disagree' (sim wins, the guides pick another way: the guide step stays, listed for the user's check),
    'no view' (sim wins, no guide view: not shown), 'no winner' (nothing to show)."""
    out = []
    for cls in CLASSES:
        for sit in SITS:
            x = (v.get(cls) or {}).get(sit)
            if not x: continue
            g = (GUIDE_VIEW.get(band, {}).get(cls) or {}).get(sit)
            if x['kind'] != 'wins': status = 'no winner'
            elif not g: status = 'no view'
            elif g[0] == x['winner']: status = 'show'
            else: status = 'disagree'
            out.append((cls, sit, status, x.get('winner'), g and g[0], g and '%s (%s)' % (g[2], g[1])))
    return out

SIT_TAGS = {'1': ('quest',), 'multi': ('multi',)}
WAY_SPELLS = {   # the spells a shown sim step needs (any one known shows it, as every step)
    'rend': ('Rend', 'Heroic Strike'), 'hs': ('Heroic Strike',), 'tc': ('Thunder Clap', 'Rend', 'Heroic Strike'),
    'seal': ('Seal of Righteousness',), 'judge': ('Judgement',), 'strike': ('Holy Strike', 'Judgement', 'Seal of Righteousness'),
    'evis5': ('Eviscerate',), 'evis3': ('Eviscerate',), 'auto': ('Auto Shot',), 'arcane': ('Arcane Shot',),
    'sting': ('Serpent Sting', 'Arcane Shot'), 'kite': ('Concussive Shot', 'Serpent Sting', 'Arcane Shot'),
    'fireball': ('Fireball',), 'frostbolt': ('Frostbolt',), 'bolt_wand': ('Frostbolt', 'Fireball'), 'blast': ('Fire Blast',),
    'dots_wand': ('Immolate', 'Corruption'), 'dots_bolt': ('Immolate', 'Corruption'), 'smite': ('Smite',),
    'pain_wand': ('Shadow Word: Pain',), 'smite_pain': ('Smite', 'Shadow Word: Pain'), 'wrath': ('Wrath',),
    'moon': ('Moonfire', 'Wrath'), 'wrath_melee': ('Wrath',), 'thorns_melee': ('Thorns',),
    'melee': ('Rockbiter Weapon', 'Lightning Shield'), 'shock': ('Earth Shock',), 'bolt': ('Lightning Bolt', 'Earth Shock'),
}

def lua_str(x): return "'" + x.replace('\\', '\\\\').replace("'", "\\'") + "'"

def export_lua(bands, x, y=None):
    """ClassIntel/Data/BandSim.lua: the sim steps that may show (status 'show' only). export_lua({band: checks}, pin)
    writes every band given; export_lua(band, checks, pin) one band."""
    if isinstance(bands, dict): pin = x
    else: bands, pin = {bands: x}, y
    lines = ['-- ClassIntel / Data / BandSim.lua: GENERATED by tools/levelsim/bandsim.py export (D-028). Do not edit.',
             '-- The leveling model winner per class and situation, shown in How to play as sim only when it wins at',
             '-- every gear level, travel distance and pull size, and agrees with the guides. WoWSims Forever %s.' % pin,
             'local _, CI = ...', 'CI = CI or {}', 'CI.Data = CI.Data or {}', 'CI.Data.BANDSIM = CI.Data.BANDSIM or {}']
    for band in sorted(bands):
        lo, hi = BANDS[band]
        lines.append('CI.Data.BANDSIM[%d] = { lo = %d, hi = %d, steps = {' % (band, lo, hi))
        names = {}
        for cls in CLASSES: names[cls] = dict((w[0], w[1]) for w in WAYS[band][cls])
        for cls, sit, status, win, gw, note in bands[band]:
            if status != 'show': continue
            sp = ', '.join(lua_str(n) for n in WAY_SPELLS[win])
            tags = ', '.join(lua_str(t) for t in SIT_TAGS[sit])
            lines.append('  { class = %s, sits = { %s }, spells = { %s }, way = %s },' % (lua_str(cls), tags, sp, lua_str(names[cls][win])))
        lines.append('} }')
    lines.append('')
    return '\n'.join(lines)

def cmd_export(a, say=print):
    calib = json.load(open(a.calib)) if a.calib else None
    v = verdict(a.out, a.band, calib)
    checks = guide_check(a.band, v)
    names = {c: dict((w[0], w[1]) for w in WAYS[a.band][c]) for c in CLASSES}
    for cls, sit, status, win, gw, note in checks:
        who = 'one enemy' if sit == '1' else 'several enemies'
        if status == 'show': say('%-8s %-15s show as sim: %s' % (cls, who, names[cls][win]))
        elif status == 'disagree': say('%-8s %-15s DISAGREE: sim %s; guides %s -> guide step stays, for your in-game check' % (
            cls, who, names[cls][win], note))
        elif status == 'no view': say('%-8s %-15s sim %s; the guides pick no way: not shown' % (cls, who, names[cls][win]))
        else: say('%-8s %-15s no clear winner across gear, travel and pull size: guide steps stand' % (cls, who))
    LS.save_json(os.path.join(a.out, 'guide_check_band_%02d.json' % a.band), checks)
    if a.lua:
        allc = {}
        for b in BANDS:
            p = os.path.join(a.out, 'guide_check_band_%02d.json' % b)
            if b == a.band: allc[b] = checks
            elif os.path.exists(p): allc[b] = [tuple(x) for x in json.load(open(p))]
        open(a.lua, 'w', encoding='utf-8', newline='\n').write(export_lua(allc, a.pin or 'pinned'))
        say('wrote %s (bands %s)' % (a.lua, ', '.join(str(b) for b in sorted(allc))))
    return 0

def compare(old, new):
    """[(class, situation, old winner or kind, new winner or kind)] for every situation whose result moved (point 4)."""
    out = []
    for cls in CLASSES:
        for sit in SITS:
            o = ((old.get(cls) or {}).get(sit) or {}); n = ((new.get(cls) or {}).get(sit) or {})
            ov = o.get('winner') or o.get('kind'); nv = n.get('winner') or n.get('kind')
            if ov != nv: out.append((cls, sit, ov, nv))
    return out

def cmd_verdict(a, say=print):
    calib = json.load(open(a.calib)) if a.calib else None
    v = verdict(a.out, a.band, calib)
    vp = os.path.join(a.out, 'verdict_band_%02d.json' % a.band)
    if a.compare:
        old = json.load(open(a.compare))
        moved = compare(old, v)
        say('moved since %s: %s' % (a.compare, '; '.join('%s %s: %s -> %s' % m for m in moved) or 'nothing'))
    LS.save_json(vp, v)
    mv = move_verdict(a.out, a.band)
    LS.save_json(os.path.join(a.out, 'moves_band_%02d.json' % a.band), mv)
    for cls in CLASSES:
        if v[cls].get('missing'): say('%-8s not run yet' % cls); continue
        tag = 'calibrated' if v[cls]['calibrated'] else 'not calibrated yet: sim first, play data later (D-028)'
        say('%-8s %s' % (cls, tag))
        for line in plain(cls, a.band, v[cls]): say('    ' + line)
        for line in move_plain(cls, mv.get(cls, {})): say('    travel: ' + line)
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
    n = sum(len(WAYS[a.band][c]) for c in CLASSES) * len(GEAR) * len(ENEMIES) * len(TRAVEL) * (hi - lo + 1)
    per = one / (len(WAYS[a.band]['MAGE']) * len(GEAR) * len(ENEMIES) * len(TRAVEL))
    total = per * n
    say('band %d: %d scores (%d iterations of %d pulls each); %.2f s a score here' % (a.band, n, PH['iterations'], PH['pulls'], per))
    say('one core: about %.0f s; on %d workers: about %.0f s here; on a Windows PC at low priority about %.0f s'
        ' (x2.5, measured in D-017)' % (total, a.workers, total / max(1, a.workers), 2.5 * total / max(1, a.workers)))
    return 0

def selftest(say=print):
    D = tiny_data(); bad = []
    for cls in CLASSES:
        for key in [w[0] for w in WAYS[1][cls]]:
            r = score(D, cls, 6, key, 'typical', 1, P=dict(PH, iterations=2, pulls=4))
            if not (r['per_mob'] > 0 and r['kill'] > 0): bad.append('%s/%s' % (cls, key))
    say('selftest: %s (%d classes, every band-1 way)' % ('ok' if not bad else 'FAIL ' + ', '.join(bad), len(CLASSES)))
    return 0 if not bad else 1

# d035 (BiSIntel lesson 3): spells that only work on, or only gain against, some creature types. The model's enemy has
# no type, so no way may cast one (Exorcism: Undead and Demons, checked in game, D-021).
TYPE_LIMITED = {'Exorcism', 'Holy Wrath', 'Turn Undead', 'Hibernate', 'Scare Beast', 'Banish', 'Shackle Undead',
                'Spearing Strike', 'Mind Soothe', 'Tame Beast', 'Beast Lore'}

def sense_checks(D, levelstats, band, P=None, iterations=20):
    """Checks a band's model before its results are used. Returns the failures, in plain words ([] = all pass).
    1. a class whose ways all tie exactly at one enemy (the 22.9 s Warrior, D-035);
    2. a change that does nothing in that situation must show about 0 difference: Thunder Clap's way against Rend's
       at one enemy (Thunder Clap is only cast with 2+ enemies), under 0.5%;
    3. the enemy has no creature type, so no way may cast a TYPE_LIMITED spell."""
    lo, hi = BANDS[band]
    levels = sorted({lo, (lo + hi) // 2, hi})
    bad = []
    used = {}
    orig = globals()['use']
    def counting(f, n):
        used[n] = used.get(n, 0) + 1
        return orig(f, n)
    globals()['use'] = counting
    try:
        for cls in CLASSES:
            for L in levels:
                t, tied = way_ties(D, cls, L, levelstats, P, iterations)
                if tied: bad.append('%s %d: every way takes exactly %.2f s against one enemy' % (cls, L, next(iter(t.values()))))
                if cls == 'WARRIOR' and 'tc' in t and 'rend' in t and t['rend'] and abs(t['tc'] - t['rend']) / t['rend'] > 0.005:
                    bad.append('WARRIOR %d: Thunder Clap changes a one-enemy fight (%.2f s against %.2f s)' % (L, t['tc'], t['rend']))
    finally:
        globals()['use'] = orig
    hit = sorted(n for n in used if n in TYPE_LIMITED)
    if hit: bad.append('a way casts a spell limited by creature type, on an enemy with no type: ' + ', '.join(hit))
    return bad

def cmd_pilot(a, say=print):
    """d035 (BiSIntel lesson 6): before a full band run, count it, run about 5% of it and check that it makes sense.
    Exit 1 (and run_band skips the band) when a sense check fails or a result is not a positive number."""
    lo, hi = BANDS[a.band]
    D = load(a.wowsims, a.learn); levelstats = load_levelstats(a.levelstats)
    calib = json.load(open(a.calib)) if a.calib else None
    tasks = [(cls, L) for cls in (a.classes or CLASSES) for L in range(lo, hi + 1)]
    n = max(1, -(-len(tasks) // 20))
    pick = tasks[::max(1, len(tasks) // n)][:n]
    over = {k: v for k, v in (('iterations', a.iterations), ('pulls', a.pulls)) if v}
    P0, _ = params_for(calib, a.band, CLASSES[0]); P0.update(over)
    cells = sum(len(WAYS[a.band][c]) for c in (a.classes or CLASSES)) * len(GEAR) * len(ENEMIES) * len(TRAVEL)
    say('band %d: %d class levels, about %d cells each, %d iterations x %d pulls a cell; pilot: %d class levels (%s)' % (
        a.band, len(tasks), cells // len(a.classes or CLASSES), P0['iterations'], P0['pulls'], len(pick),
        ', '.join('%s %d' % x for x in pick)))
    bad = []
    t0 = time.time()
    for cls, L in pick:
        _, _, res = run_task((a.wowsims, a.learn, cls, L, a.band, levelstats, calib, a.seed, over))
        for k, r in res.items():
            if k.startswith('_'): continue
            if not all(isinstance(r[x], (int, float)) and math.isfinite(r[x]) for x in ('per_mob', 'kill')) or r['kill'] <= 0:
                bad.append('%s %d %s: kill %r, per mob %r' % (cls, L, k, r['kill'], r['per_mob'])); break
        say('  %s %d: noise %.2f%% at %d iterations, tie margin %.1f%%, %d close cells scored again' % (
            cls, L, res['_meta']['noise_pct'], res['_meta']['iterations'], tie_margin(res['_meta']['noise_pct']), len(res['_meta']['confirmed'])))
    took = time.time() - t0
    say('pilot took %.0f s: the full band is about %.0f min on one worker' % (took, took * len(tasks) / len(pick) / 60))
    bad += sense_checks(D, levelstats, a.band)
    for b in bad: say('  FAIL ' + b)
    say('pilot ok: the band may run' if not bad else 'pilot FAIL: the band does not run until these are fixed')
    return 0 if not bad else 1

SANITY_WAYS = {'WARRIOR': ('tc', 'rend', 'sunder2'), 'PALADIN': ('strike',), 'MAGE': ('frostbolt', 'blast')}

# D-031: max health the user's probe recorded (UnitHealthMax, with the gear the character wore; no names). d033: the
# health formula replaces the scaling by these; they stay as the check (each with its Stamina and flat buffs).
RECORDED_HP = {('WARRIOR', 13): (586, 783), ('PRIEST', 19): (882,)}
# d033: the user's fitted cases: (basehp, Stamina, race share, flat buffs) -> recorded max health
HP_CHECKS = [((118, 48, 1.05, 0), 586), ((1381, 244, 1.0, 0), 4761), ((1381, 268, 1.0, 0), 5121), ((1381, 363, 1.0, 0), 6546),
             ((118, 39, 1.0, 300), 723), ((118, 43, 1.0, 300), 783)]

def sanity_grid(a, D, levelstats, say):
    """d033: deaths at each level with the Forever health formula: no gear; +4 Stamina from gear (the user's Warrior 13:
    43 geared against 39 naked); that with Might of Stormwind's +300; and the armor PLACEHOLDER at -50% and +50%. Two
    and three enemies 3 s apart, no potions."""
    n_f = a.iterations or 60
    say('sanity grid (d033): health = basehp + 20 + %d x (Stamina - 20), x race share; recorded checks: %s' % (
        HP_PER_STA, ', '.join('%d -> %d' % (round(max_health(*c)), r) for c, r in HP_CHECKS)))
    say('died %% of %d fights, enemies 3 s apart, no potions; health used in brackets' % n_f)
    for cls in (a.classes or ('WARRIOR', 'PALADIN', 'MAGE')):
        for L in (a.levels or [13, 15, 19]):
            cases = [('no gear', {}), ('gear +4 Sta', {'gear_sta': 4}), ('+4 Sta, +300 world buff', {'gear_sta': 4, 'flat_hp': 300}),
                     ('+4 Sta, armor -50%', {'gear_sta': 4, 'armor_mult': 0.5}), ('+4 Sta, armor +50%', {'gear_sta': 4, 'armor_mult': 1.5})]
            cells = []
            for label, over in cases:
                P = dict(PH, **over); k = Kit(D, cls, L, 'typical', levelstats, P)
                res = []
                for e in (2, 3):
                    best = None
                    for key in SANITY_WAYS.get(cls, (WAYS[band_of(L)][cls][0][0],)):
                        way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
                        d = sum(fight(k, way, e, random.Random(seed_of(a.seed, cls, L, key, e, it)), k.max_hp, k.max_mana, {'pet_hp': 0.0})[3]
                                for it in range(n_f))
                        if best is None or d < best: best = d
                    res.append(100.0 * best / n_f)
                cells.append('%s [%d]: %.0f%% / %.0f%%' % (label, k.max_hp, res[0], res[1]))
            say('  %s %d (2 / 3 enemies): %s' % (cls, L, '; '.join(cells)))
    return 0

WAY_P = None    # band2.way_P once band 2 is imported: the P overrides a way carries

def ls_trigger(k):
    """d035: the Lightning Shield damage row of the rank the character has: the highest learn level at or below its
    level (WoWSims' LightningShieldTriggered list, label sim). Before D-035 the list's first row was used, Rank 7's
    178 damage at every level, so a level 9 Shaman killed in under 2 s."""
    rows = [k.D['rows'][i] for i in k.D['ls_trig'] if i in k.D['rows'] and eff(k.D['rows'][i], 'E_SCHOOL_DAMAGE')]
    have = [r for r in rows if (r.get('level') or 0) <= k.L]
    return max(have, key=lambda r: r.get('level') or 0) if have else None

def way_ties(D, cls, L, levelstats=None, P=None, iterations=20, seed=1):
    """d035 sense check (20 fights a way at least: with fewer, short fights can tie by chance): each way's mean
    one-enemy kill time at level L. Returns (times, tied): tied is True when
    every way of the class gives exactly the same time although the ways cast different spells, which they cannot do
    (the Warrior's 22.9 s, D-035). Ways that fall back to the same spells (level 1: one spell each) may tie."""
    times, casts = {}, {}
    orig = globals()['use']
    for w in WAYS[band_of(L)][cls]:
        key, way = w[0], w[2]
        Pw = WAY_P(cls, L, w, dict(P or PH), D=D) if WAY_P else dict(P or PH)     # a weapon speed, a pet
        k = Kit(D, cls, L, 'typical', levelstats, Pw)
        if Pw.get('pet') and not (k.has('Call Pet') or k.has('Summon Voidwalker')):
            Pw = dict(Pw); Pw.pop('pet'); k = Kit(D, cls, L, 'typical', levelstats, Pw)
        start = {'pet_hp': Pw['pet']['hp'] if Pw.get('pet') else 0.0}
        # one random stream for every way (common random numbers): the same rolls, so only the abilities differ
        seen = set()
        def counting(f, n, seen=seen):
            seen.add(n); return orig(f, n)
        globals()['use'] = counting
        try:
            ts = [fight(k, way, 1, random.Random(seed_of(seed, cls, L, it)), k.max_hp, k.max_mana, dict(start))[0]
                  for it in range(iterations)]
        finally:
            globals()['use'] = orig
        times[key] = round(sum(ts) / len(ts), 6); casts[key] = frozenset(seen)
    # a fight of under 3 swings can end on the same swing whatever else is cast (level 1: two swings): not a tie
    long_enough = min(times.values() or [0]) >= 3 * Kit(D, cls, L, 'typical', levelstats, dict(P or PH)).speed
    tied = len(times) > 1 and len(set(times.values())) == 1 and len(set(casts.values())) > 1 and long_enough
    return times, tied

# d034: what each damage-side PLACEHOLDER or unproven input does to the 2-enemy deaths at level 15. Each case changes
# one input; the label says where its value comes from.
DAMAGE_CASES = [
    ('now (game armor fit, ExpectedStat enemies)', {}),
    ('enemy health x0.85 (CMaNGOS median, 1.12 data)', {'mob_hp_mult': 0.85}),
    ('enemy damage x0.72 (CMaNGOS, read as a second)', {'mob_dps_mult': 0.72}),
    ('both CMaNGOS readings', {'mob_hp_mult': 0.85, 'mob_dps_mult': 0.72}),
    ('weapon damage x1.25 (PLACEHOLDER weapon)', {'melee_dps': lambda L: (2.5 + 0.75 * L) * 1.25,
                                                  'caster_melee_dps': lambda L: (1.5 + 0.5 * L) * 1.25}),
    ('your damage x1.25 (spell and weapon math)', {'dmg_mult': 1.25}),
    ('gear Strength +1 a level (PLACEHOLDER 0)', {'gear_str_pl': 1}),
    ('Might of Stormwind +300 health (its haste not modelled)', {'flat_hp': 300}),
    ('ranged: 6 s before enemies reach you (kiting)', {'reach_s': 6.0}),
]

def damage_side(a, D, levelstats, say):
    """d034: Warrior and Mage (or --classes) at level 15 (or --levels) against 2 enemies 3 s apart: one fight against
    one enemy (kill time, damage dealt and taken a second), then the deaths of each case in DAMAGE_CASES, and the
    one-enemy budget: dying is near when 3 x kill time x damage taken a second passes your health."""
    n_f = a.iterations or 60
    out = {}
    for cls in (a.classes or ('WARRIOR', 'MAGE')):
        for L in (a.levels or [15]):
            say('%s %d (2 enemies 3 s apart, %d fights a case, best way of %s):' % (cls, L, n_f, '/'.join(SANITY_WAYS.get(cls, ('first',)))))
            for label, over in DAMAGE_CASES:
                P = dict(PH, gear_sta=4, **over); k = Kit(D, cls, L, 'typical', levelstats, P)
                best = None
                for key in SANITY_WAYS.get(cls, (WAYS[band_of(L)][cls][0][0],)):
                    way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
                    one = [fight(k, way, 1, random.Random(seed_of(a.seed, cls, L, key, 1, it)), k.max_hp, k.max_mana, {'pet_hp': 0.0})
                           for it in range(n_f)]
                    t1 = sum(r[0] for r in one) / n_f; lost = sum(k.max_hp - r[1] for r in one) / n_f
                    d = sum(fight(k, way, 2, random.Random(seed_of(a.seed, cls, L, key, 2, it)), k.max_hp, k.max_mana, {'pet_hp': 0.0})[3]
                            for it in range(n_f))
                    if best is None or d < best[0]: best = (d, key, t1, lost)
                d, key, t1, lost = best
                out[(cls, L, label)] = 100.0 * d / n_f
                say('  %-56s %3.0f%% died  (%s; one enemy: %4.1f s, %3.0f of %d health lost, need under %.0f%% for two)' % (
                    label, 100.0 * d / n_f, key, t1, lost, k.max_hp, 100.0 / 3))
    return out

def cmd_sanity(a, say=print):
    """d030 point 1: a level L Warrior, Paladin and Mage (or --classes) against 2 and 3 same-level enemies, from full
    health and mana: how often they die, health over a typical fight, and what kills them, with the d029 enemy side
    (OLD) and with d030 (arrival gap 0, 3 and 6 s; potions off and on)."""
    global TRACE
    D = load(a.wowsims, a.learn)
    levelstats = load_levelstats(a.levelstats)
    if getattr(a, 'grid', False): return sanity_grid(a, D, levelstats, say)
    if getattr(a, 'damage_side', False):
        damage_side(a, D, levelstats, say); return 0
    L = (a.levels or [15])[0]
    n_f = a.iterations or 60
    old = {'hit_table': 'd029', 'heal_cast': False, 'use_cc': False, 'arrive_gap_s': 0.0, 'potions': False}
    cfgs = [('d029 (before)', old), ('d030, all at once', {'arrive_gap_s': 0.0}), ('d030, 3 s apart', {}),
            ('d030, 6 s apart', {'arrive_gap_s': 6.0}), ('d030, 3 s apart, potions', {'potions': True})]
    say('sanity check (d030): level %d, %d fights a case from full health, typical gear%s' % (
        L, n_f, '' if levelstats else ', base stats from the built-in curve (no --levelstats)'))
    for cls in (a.classes or ('WARRIOR', 'PALADIN', 'MAGE')):
        k0 = Kit(D, cls, L, 'typical', levelstats)
        say('%s %d: %d health, %d mana, armor %d (%.0f%% off), mob %d health, %.1f damage a second (CreatureStatsByLevel)' % (
            cls, L, k0.max_hp, k0.max_mana, k0.armor, 100 * k0.my_arm, k0.mob['hp'], k0.mob['dps']))
        for e in (2, 3):
            for label, over in cfgs:
                P = dict(PH, **over)
                k = Kit(D, cls, L, 'typical', levelstats, P)
                best = None
                for key in SANITY_WAYS.get(cls, (WAYS[band_of(L)][cls][0][0],)):
                    way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
                    deaths = 0; secs = []; logs = []
                    for it in range(n_f):
                        rng = random.Random(seed_of(a.seed, cls, L, key, e, it))
                        tr = []; TRACE = tr
                        t_, hp, _, died, _ = fight(k, way, e, rng, k.max_hp, k.max_mana, {'pet_hp': 0.0})
                        TRACE = None
                        deaths += died; secs.append(t_); logs.append((dict(LAST), tr))
                    row = (deaths / n_f, sum(secs) / n_f, key, logs)
                    if best is None or row[:2] < best[:2]: best = row
                dr, mean_t, key, logs = best
                lg = [x[0] for x in logs]
                avg = lambda f_: sum(f_(x) for x in lg) / len(lg)
                say('  %d enemies, %-26s way %-9s died %3.0f%%  fight %5.1f s  taken %4.0f  healed %4.0f (%.1f heals, %.1f potions)'
                    '  crowd control %.1f (%.0f s held)  most on you at once %.1f' % (
                        e, label, key, 100 * dr, mean_t, avg(lambda x: x['taken']), avg(lambda x: x['healed']), avg(lambda x: x['heals']),
                        avg(lambda x: x['potions']), avg(lambda x: x['cc']), avg(lambda x: x['held_s']), avg(lambda x: x['most_at_once'])))
                # the typical fight: the one whose length is the median, its health every 2 s
                med = sorted(logs, key=lambda x: (x[0]['died_at'] or 1e9, len(x[1])))[len(logs) // 2]
                pts = [p_ for p_ in med[1] if p_[0] % 2 == 0]
                say('      health %% every 2 s (enemies on you / left): ' + ' '.join('%d:%.0f(%d/%d)' % (p_[0], p_[1], p_[2], p_[3]) for p_ in pts[:30]))
                if med[0]['died_at'] is not None:
                    say('      died at %.1f s with %d enemies left' % (med[0]['died_at'], med[0]['left']))
        # what enemy damage the class survives: the mob_dps_mult at which half the 2-enemy fights (d030, 3 s apart)
        # are lost, by bisection; E-19's health lost per fight sets the real multiplier
        lo, hi = 0.1, 1.5
        for _ in range(7):
            mid = (lo + hi) / 2
            P = dict(PH, mob_dps_mult=mid); k = Kit(D, cls, L, 'typical', levelstats, P)
            died = 0
            for key in SANITY_WAYS.get(cls, (WAYS[band_of(L)][cls][0][0],))[:1]:
                way = dict((w[0], w[2]) for w in WAYS[band_of(L)][cls])[key]
                for it in range(n_f):
                    died += fight(k, way, 2, random.Random(seed_of(a.seed, cls, L, 'bisect', it)), k.max_hp, k.max_mana, {'pet_hp': 0.0})[3]
            if died / n_f > 0.5: hi = mid
            else: lo = mid
        say('  survives half of its 2-enemy fights (3 s apart) up to enemy damage x%.2f of CreatureStatsByLevel' % ((lo + hi) / 2))
    say('not modelled, with the reason: ' + '; '.join('%s (%s)' % kv for kv in NOT_MODELLED_CC.items()))
    return 0

def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = p.add_subparsers(dest='cmd', required=True)
    for name in ('run', 'verdict', 'fit', 'estimate', 'selftest', 'export', 'search', 'sweep', 'thresholds', 'report', 'sanity', 'pilot'):
        s = sub.add_parser(name)
        s.add_argument('--band', type=int, default=1)
        s.add_argument('--wowsims'); s.add_argument('--learn'); s.add_argument('--levelstats'); s.add_argument('--calib')
        s.add_argument('--out', default='ClassIntel_levelsim'); s.add_argument('--resume', action='store_true')
        s.add_argument('--workers', type=int, default=LS.default_workers()); s.add_argument('--seed', type=int, default=1)
        s.add_argument('--iterations', type=int); s.add_argument('--pulls', type=int)
        s.add_argument('--e19'); s.add_argument('--lua'); s.add_argument('--pin'); s.add_argument('--compare')
        s.add_argument('--classes', nargs='*'); s.add_argument('--normal-priority', action='store_true')
        s.add_argument('--beam', type=int); s.add_argument('--levels', type=int, nargs='*')
        s.add_argument('--grid', action='store_true')      # sanity: D-031 health and armor grid
        s.add_argument('--damage-side', action='store_true')   # sanity: d034 damage-side cases
    a = p.parse_args(argv)
    if a.cmd == 'selftest': return selftest()
    if a.band not in BANDS: raise SystemExit('band %d is not built yet (D-025: 1 = levels 1-9 first)' % a.band)
    if a.cmd in ('run', 'fit', 'estimate', 'search', 'sweep', 'thresholds', 'report', 'sanity', 'pilot') and not a.wowsims:
        raise SystemExit('--wowsims PATH is needed (or :tiny, invented test data)')
    if a.cmd in ('run', 'search', 'sweep', 'thresholds') and not a.normal_priority: LS.low_priority()
    if a.cmd in ('search', 'sweep', 'thresholds', 'report') and a.band != 2: a.band = 2
    cmds = {'run': cmd_run, 'verdict': cmd_verdict, 'fit': cmd_fit, 'estimate': cmd_estimate, 'export': cmd_export,
            'search': band2.cmd_search, 'sweep': band2.cmd_sweep, 'report': band2.cmd_report,
            'thresholds': lambda a: (band2.cmd_thresholds(a), 0)[1], 'sanity': cmd_sanity, 'pilot': cmd_pilot}
    if a.cmd == 'estimate' and a.band == 2:
        cmd_estimate(a); return band2.cmd_estimate(a)
    return cmds[a.cmd](a)

import band2  # noqa: E402  band 2 (levels 10-19) adds itself: BANDS, WAYS, talent effects, search, sweep

if __name__ == '__main__':
    import bandsim as _self      # the copy band2 extended (this file run as a script is a second copy)
    sys.exit(_self.main())
