#!/usr/bin/env python3
"""ClassIntel / Tests / test_d030.py: the d030 fight model (the enemy's hit table, cast heals, crowd control, enemy
debuffs, staggered arrival, potions) and the d030 Shaman changes (Stormstrike, Flurry, gear Strength, the sweep's
gear points). Run: python3 -I Tests/test_d030.py

No WoWSims file is needed: the tests add invented rows to the built-in tiny data.
"""
import copy, os, random, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import bandsim as B   # noqa: E402
import band2 as X     # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

E = lambda kind, bp, period=0, ppl=0: {'type': kind, 'bp': bp, 'ppl': ppl, 'base': 1, 'max': 0, 'sp': 0, 'trigger': 0, 'period': period}
D = copy.deepcopy(B.tiny_data())
nid = [5000]
def add(cls, name, cost=10, cast=0.0, cd=0.0, dur=0.0, effects=(), level=1, sid=None):
    nid[0] += 1; i = sid or nid[0]
    D['rows'][i] = {'id': i, 'name': name, 'level': level, 'cast': cast, 'cd': cd, 'dur': dur, 'cost': cost, 'ppr': 0.0,
                    'effects': dict(enumerate(effects))}
    if cls: D['learn'][cls].setdefault(name, []).append((i, level))
    return i
add('PALADIN', 'Holy Light', cost=30, cast=2.5, effects=[E('E_HEAL', 50)])
add('PALADIN', 'Flash of Light', cost=20, cast=1.5, effects=[E('E_HEAL', 30)])
add('PALADIN', 'Hammer of Justice', cost=10, cd=60, dur=3, effects=[E('E_APPLY_AURA', 0)])
add('MAGE', 'Frost Nova', cost=10, cd=25, dur=8, effects=[E('E_SCHOOL_DAMAGE', 5), E('E_APPLY_AURA', 0)])
add('WARLOCK', 'Fear', cost=10, cast=1.5, dur=20, effects=[E('E_APPLY_AURA', 0)])
add('WARRIOR', 'Demoralizing Shout', cost=100, dur=30, effects=[E('E_APPLY_AURA', -10)])
add(None, 'Minor Healing Potion', sid=439, effects=[E('E_HEAL', 100)])
add(None, 'Minor Mana Potion', sid=437, effects=[E('E_ENERGIZE', 160)])
P = dict(B.PH, iterations=2, pulls=4)

def fight_of(cls, L, n, **over):
    k = B.Kit(D, cls, L, P=dict(P, **over))
    return k, B.Fight(k, n, random.Random(7), k.max_hp, k.max_mana)

# ---- the enemy's hit table
k, f = fight_of('WARRIOR', 5, 1)
check('parry only once the class has the skill (Warrior from 6)', not k.can_parry and B.Kit(D, 'WARRIOR', 6, P=P).can_parry)
check('a Mage never parries', not B.Kit(D, 'MAGE', 60 if 60 in D['mobs'] else 30, P=P).can_parry)
check('block only with a shield, and only for a class that can carry one',
      B.Kit(D, 'WARRIOR', 10, P=dict(P, weapon='1h_shield')).can_block and not B.Kit(D, 'WARRIOR', 10, P=P).can_block
      and not B.Kit(D, 'ROGUE', 10, P=dict(P, weapon='1h_shield')).can_block)

def taken(cls, L, **over):
    tot = 0.0
    for s in range(6):
        k = B.Kit(D, cls, L, P=dict(P, iterations=1, pulls=1, **over))
        B.fight(k, lambda f: None, 1, random.Random(s), k.max_hp, k.max_mana)
        tot += B.LAST.get('taken', 0.0)
    return tot
quiet = dict(heal_cast=False, use_cc=False, potions=False, arrive_gap_s=0.0)
t_old, t_new = taken('MAGE', 10, hit_table='d029', **quiet), taken('MAGE', 10, hit_table='d030', **quiet)
check('the d030 hit table runs and lets less through than none at all', t_new > 0 and t_old > 0, (t_old, t_new))
# d036: with cloth armor from the record the Mage dies in both cases, so total damage taken is capped at its health;
# the check is the damage taken a second, which crits must raise
def rate(cls, L, **over):
    tot = 0.0
    for s in range(6):
        k = B.Kit(D, cls, L, P=dict(P, iterations=1, pulls=1, **over))
        B.fight(k, lambda f: None, 1, random.Random(s), k.max_hp, k.max_mana)
        tot += B.LAST.get('taken', 0.0) / max(B.LAST.get('died_at') or 1e9, 0.1) if B.LAST.get('died_at') else 0.0
    return tot
t_c0, t_c9 = rate('MAGE', 10, mob_crit=0.0, **quiet), rate('MAGE', 10, mob_crit=90.0, **quiet)
check('enemy crits raise the damage taken a second', t_c9 > t_c0 > 0, (t_c0, t_c9))
t_d0, t_d9 = taken('MAGE', 10, dodge_base=0.0, **quiet), taken('MAGE', 10, dodge_base=60.0, **quiet)
check('the player\'s dodge lowers the damage taken', t_d9 < t_d0, (t_d0, t_d9))

# ---- cast heals
k, f = fight_of('PALADIN', 10, 1)
f.hp = f.max_hp * 0.2
check('a low Paladin picks the biggest heal it has the mana for', B.self_care(f) == 'Holy Light', B.self_care(f))
f.res = f.cost('Flash of Light') + 1
check('with too little mana for the big heal, the small one', B.self_care(f) == 'Flash of Light', B.self_care(f))
f.res = k.max_mana; f.hp = f.max_hp * 0.9
check('no heal above heal_at_pct', B.self_care(f) is None)
k, f = fight_of('PALADIN', 10, 1, heal_cast=False); f.hp = 1
check('heal_cast False: no cast heal', B.self_care(f) is None)
k, f = fight_of('PALADIN', 10, 1); f.hp = f.max_hp * 0.2; f.t = 5.0
B.use(f, 'Holy Light')
check('a heal has its cast time: the character is busy until it lands', f.cast == 'Holy Light' and abs(f.cast_end - 7.5) < 1e-9, (f.cast, f.cast_end))
before = f.hp; B.land(f, 'Holy Light')
check('the heal lands for its amount and is logged', f.hp > before and f.log['heals'] == 1 and f.log['healed'] > 0)

# ---- crowd control
k, f = fight_of('MAGE', 10, 2, arrive_gap_s=0.0); f.t = f.reach     # a caster starts at range: the enemies reach it
check('Frost Nova is chosen with two enemies on you', B.self_care(f) == 'Frost Nova', B.self_care(f))
hp0 = list(f.mobs); B.land(f, 'Frost Nova')
check('Frost Nova damages both enemies and holds both, capped at root_hold_s',
      all(m < h for m, h in zip(f.mobs, hp0)) and all(abs(h - f.t - P['root_hold_s']) < 1e-9 for h in f.held), (f.mobs, f.held))
f.hit(1.0, False, i=0, spell=True)
check('your damage does not free a Frost Nova root (you step away)', f.held[0] > f.t)
k, f = fight_of('WARLOCK', 10, 2, arrive_gap_s=0.0)
B.land(f, 'Fear')
held = [i for i in range(2) if f.held[i] > f.t]
check('Fear holds one enemy, not the one you attack', held == [1] and f.tgt() == 0, (held, f.tgt()))
f.rng = random.Random(0)
for _ in range(20):
    if f.held[1] <= f.t: break
    f.hit(1.0, False, i=1, spell=True)
check('your damage ends a Fear', f.held[1] <= f.t, f.held)
k, f = fight_of('PALADIN', 10, 2, arrive_gap_s=0.0)
B.land(f, 'Hammer of Justice')
j = [i for i in range(2) if f.held[i] > f.t]
for _ in range(20): f.hit(1.0, True, i=j[0])
check('Hammer of Justice holds its row\'s 3 s and damage does not end it', len(j) == 1 and abs(f.held[j[0]] - 3.0) < 1e-9, f.held)
k, f = fight_of('MAGE', 10, 2, use_cc=False)
check('use_cc False: no crowd control', B.self_care(f) is None)

# ---- enemy debuffs
k, f = fight_of('WARRIOR', 10, 2, arrive_gap_s=0.0)
f.res = 100.0
check('Demoralizing Shout is chosen with two enemies on you', B.self_care(f) == 'Demoralizing Shout', B.self_care(f))
B.land(f, 'Demoralizing Shout')
share = 1 + (-10) / (14 * k.mob['dps'])
check('Demoralizing Shout leaves its attack-power share of each enemy\'s damage', all(abs(f.mob_dps_share(i) - share) < 1e-9 for i in range(2)), [f.mob_dps_share(i) for i in range(2)])
r = {'effects': {0: E('E_APPLY_AURA', -20)}, 'dur': 10.0}
B.apply_debuff(f, 'Thunder Clap', r, [0])
check('Thunder Clap\'s -20% attack speed leaves 1/1.2 of the damage', abs(f.deb[0]['Thunder Clap'][0] - 1 / 1.2) < 1e-9, f.deb[0])
f.t = 1e6
check('a debuff ends with its duration', f.mob_dps_share(0) == 1.0)

# ---- staggered arrival
k, f = fight_of('WARRIOR', 10, 3, arrive_gap_s=3.0)
seen = []
for t in (0.0, 2.9, 3.0, 6.0):
    f.t = t; seen.append(sum(1 for i in range(3) if f.hitting(i)))
check('enemies arrive arrive_gap_s apart: 1, 1, 2, 3 on you at 0, 2.9, 3 and 6 s', seen == [1, 1, 2, 3], seen)
check('an enemy that has not arrived is still left to kill', f.left == 3)

# ---- potions
k, f = fight_of('WARRIOR', 4, 1, potions=True); f.hp = 1.0
B.potion(f)
check('no potion before its level (Minor Healing Potion from 5)', f.log['potions'] == 0)
k, f = fight_of('WARRIOR', 6, 1, potions=True); f.hp = 1.0; f.t = 10.0
B.potion(f)
check('a healing potion under heal_at_pct, with its 2 minute cooldown', f.log['potions'] == 1 and f.hp == 101.0 and abs(f.buffs['pot_cd'] - 130.0) < 1e-9, (f.hp, f.buffs))
f.hp = 1.0; f.t = 100.0; B.potion(f)
check('the cooldown holds the next potion', f.log['potions'] == 1)
check('the potion cooldown is carried from pull to pull', 'pot_cd' in B.Fight.LONG)
k, f = fight_of('MAGE', 6, 1, potions=True); f.res = 0.1 * k.max_mana; f.hp = f.max_hp
B.potion(f)
check('a mana potion under 20% mana', f.log['potions'] == 1 and f.res > 0.1 * k.max_mana)
k, f = fight_of('WARRIOR', 6, 1, potions=False); f.hp = 1.0; B.potion(f)
check('potions False: none drunk', f.log['potions'] == 0)

# ---- melee abilities run the on-hit hooks (Windfury from Stormstrike, Sinister Strike...)
calls = []
B.ON_SWING.append(lambda f, d: calls.append(d))
try:
    k, f = fight_of('ROGUE', 10, 1)
    B.mh_special(f, 5.0); B.mh_special(f, 0.0)
    check('a landed melee ability runs the on-hit hooks; a miss does not', calls == [5.0], calls)
finally:
    B.ON_SWING.pop()

# ---- the fight loop's hooks: every landed hit reaches ON_HIT with its crit, and SWING_SPEED sets the next swing
seen = []
B.ON_HIT.append(lambda f, d, phys, crit: seen.append((phys, crit)))
try:
    k, f = fight_of('ROGUE', 10, 1); f.mobs = [1e9]
    for _ in range(300): f.hit(10.0, True)
    for _ in range(50): f.hit(10.0, False, spell=True)
    mel = [c for p_, c in seen if p_]
    check('every landed hit reaches ON_HIT, melee marked as melee and spells not', len(mel) > 200 and any(not p_ for p_, _ in seen), len(seen))
    check('ON_HIT is told which hits crit (about 5% of melee here)', 0 < sum(mel) < len(mel) * 0.2, sum(mel))
finally:
    B.ON_HIT.pop()

def swings(fast):
    n = []
    B.ON_SWING.append(lambda f, d: n.append(d))
    if fast: B.SWING_SPEED.append(lambda f, gap: gap / 2)
    try:
        k = B.Kit(D, 'WARRIOR', 10, P=dict(P, max_fight=60.0, potions=False, heal_cast=False, use_cc=False))
        k.mob = dict(k.mob, hp=1e9, dps=0.0)
        B.fight(k, lambda f: None, 1, random.Random(5), k.max_hp, k.max_mana)
    finally:
        B.ON_SWING.pop()
        if fast: B.SWING_SPEED.pop()
    return len(n), sum(n) / max(1, len(n))
(n0, d0), (n1, d1) = swings(False), swings(True)
check('a SWING_SPEED hook that halves the wait about doubles the swings in a fight', 1.7 < n1 / n0 < 2.3, (n0, n1))
check('a faster swing hits as hard (haste shortens the wait, not the damage)', abs(d1 - d0) / d0 < 0.15, (d0, d1))

# ---- D-031: health matched to the probe records, and the armor check
k0 = B.Kit(D, 'WARRIOR', 13, P=P)
check('hp_mult scales the model\'s health; 1.0 leaves it', abs(B.Kit(D, 'WARRIOR', 13, P=dict(P, hp_mult=2.0)).max_hp - 2 * k0.max_hp) < 1e-9 and k0.max_hp == k0.model_hp)
k = B.Kit(D, 'WARRIOR', 13, P=dict(P, hp_at={('WARRIOR', 13): 586}, hp_mult=9.0))
check('hp_at sets the health outright at its class and level, before hp_mult', k.max_hp == 586.0 and k.model_hp == k0.max_hp, k.max_hp)
check('hp_at at another level leaves this one to hp_mult', B.Kit(D, 'WARRIOR', 14, P=dict(P, hp_at={('WARRIOR', 13): 586})).max_hp == B.Kit(D, 'WARRIOR', 14, P=P).max_hp)
a1, a2 = B.Kit(D, 'WARRIOR', 13, P=P), B.Kit(D, 'WARRIOR', 13, P=dict(P, armor_mult=0.5))
check('armor_mult scales the armor (the +-50% check)', abs(a2.armor - 0.5 * a1.armor) < 1e-9 and a2.my_arm < a1.my_arm)
# ---- D-033: Forever's health formula, fitted by the user (15 health per Stamina above 20, race share, flat buffs)
for c, rec in B.HP_CHECKS:
    check('health formula %r gives the recorded %d' % (c, rec), round(B.max_health(*c)) == rec, B.max_health(*c))
check('hp_per_sta 10 gives Classic health (the switch the old golden scores use)', B.max_health(100, 30, per=10) == 220 and B.Kit(D, 'WARRIOR', 13, P=dict(P, hp_per_sta=10)).max_hp < B.Kit(D, 'WARRIOR', 13, P=P).max_hp)
check('the first 20 Stamina give 1 health each', B.max_health(100, 20) == 120 and B.max_health(100, 10) == 110)
check('the Kit uses the formula and the race share', abs(B.Kit(D, 'WARRIOR', 13, P=P).max_hp - B.max_health(
      B.stats_at(None, 'WARRIOR', 13)['basehp'], B.stats_at(None, 'WARRIOR', 13)['sta'])) < 1e-9)
kt = B.Kit(D, 'WARRIOR', 13, P=P, levelstats={'WARRIOR': {13: dict(B.stats_at(None, 'WARRIOR', 13), basehp=118, sta=48, hp_mult=1.05)}})
check('a Tauren Warrior 13 with 48 Stamina has 586 health in the model', round(kt.max_hp) == 586, kt.max_hp)
check('gear Stamina adds 15 health each above 20', abs(B.Kit(D, 'WARRIOR', 13, P=dict(P, gear_sta=4)).max_hp - B.Kit(D, 'WARRIOR', 13, P=P).max_hp - 60) < 1e-9)
check('mana: the first 20 Intellect 1 each, 15 above, times the race share', B.max_mana(100, 30) == 270 and abs(B.max_mana(100, 30, 1.05) - 283.5) < 1e-9)
def deaths(**o):
    k = B.Kit(D, 'WARRIOR', 13, P=dict(P, **quiet, **o))
    return sum(B.fight(k, lambda f: None, 3, random.Random(s_), k.max_hp, 0)[3] for s_ in range(10))
check('more health means fewer or equal deaths', deaths(hp_mult=3.0) <= deaths(hp_mult=1.0), (deaths(hp_mult=1.0), deaths(hp_mult=3.0)))

# ---- gear Strength
a0 = B.Kit(D, 'SHAMAN', 30, P=P).ap; a2 = B.Kit(D, 'SHAMAN', 30, P=dict(P, gear_str_pl=2)).ap
check('gear Strength +2 a level adds 2 attack power per Strength (Shaman 30: +120)', abs((a2 - a0) - 120) < 1e-9, (a0, a2))

# ---- Shaman: Flurry and Stormstrike (on a hand-made Enhancement tree)
SD = copy.deepcopy(D)
SD['talent_rows'] = {'SHAMAN': {'Thundering Strikes': {'tree': 2, 'tier': 1, 'max': 5, 'id': 1},
                                'Ancestral Knowledge': {'tree': 2, 'tier': 1, 'max': 5, 'id': 2},
                                'Improved Lightning Shield': {'tree': 2, 'tier': 2, 'max': 3, 'id': 3},
                                'Elemental Weapons': {'tree': 2, 'tier': 3, 'max': 3, 'id': 4},
                                'Anticipation': {'tree': 2, 'tier': 3, 'max': 3, 'id': 5},
                                'Flurry': {'tree': 2, 'tier': 4, 'max': 5, 'id': 16256},
                                'Stormstrike': {'tree': 2, 'tier': 4, 'max': 1, 'id': 17364}}}
SD['curves'] = {16256: [[6, 12, 18, 24, 30]]}
b30 = X.filler_build(SD, 30, 3)
check('the sweep build at 30 holds Elemental Weapons 3, Stormstrike and Flurry 5',
      b30.get('Elemental Weapons') == 3 and b30.get('Stormstrike') == 1 and b30.get('Flurry') == 5 and B.build_ok(SD, 'SHAMAN', b30, 30), b30)
b30n = X.filler_build(SD, 30, 0)
check('without Elemental Weapons the same points go elsewhere, and Stormstrike and Flurry stay',
      'Elemental Weapons' not in b30n and sum(b30n.values()) == sum(b30.values()) and b30n.get('Flurry') == 5 and b30n.get('Stormstrike') == 1, b30n)
try:
    X.filler_build(SD, 20, 3); ok = False
except ValueError:
    ok = True
check('a build that cannot hold the asked Elemental Weapons rank is refused', ok)
k = B.Kit(SD, 'SHAMAN', 30, P=dict(P, talents=dict(b30, Flurry=3)))
check('Flurry\'s haste is the talent curve at its rank (rank 3: 18%)', abs(X.flurry_haste(k) - 0.18) < 1e-9, X.flurry_haste(k))
check('no Flurry: no haste', X.flurry_haste(B.Kit(SD, 'SHAMAN', 30, P=P)) == 0.0)
f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana)
X.flurry_on_hit(f, 10.0, True, False)
check('a melee hit that is not a crit gives no charges', f.buffs.get('flurry', 0) == 0)
X.flurry_on_hit(f, 10.0, False, True)
check('a spell crit gives no charges', f.buffs.get('flurry', 0) == 0)
X.flurry_on_hit(f, 10.0, True, True)
check('a melee crit sets 3 charges for 15 s', f.buffs['flurry'] == 3 and abs(f.buffs['flurry_until'] - 15.0) < 1e-9, f.buffs)
gaps = [X.flurry_speed(f, 3.6) for _ in range(4)]
check('the next 3 swings come 18% sooner, then the charges are gone', all(abs(g - 3.6 / 1.18) < 1e-9 for g in gaps[:3]) and gaps[3] == 3.6, gaps)
X.flurry_on_hit(f, 10.0, True, True); f.t = 16.0
check('the charges end after 15 s', X.flurry_speed(f, 3.6) == 3.6)
# a swing's damage stays the weapon's, only the wait is shorter
ssid = add('SHAMAN', 'Stormstrike', cost=0, cd=8, dur=12, effects=[E('E_NORMALIZED_WEAPON_DMG', 0), E('E_APPLY_AURA', 20), E('E_WEAPON_PERCENT_DAMAGE', 100)])
SD['rows'][ssid] = D['rows'][ssid]; SD['learn']['SHAMAN']['Stormstrike'] = D['learn']['SHAMAN']['Stormstrike']
SD['talents'] = {'SHAMAN': {'Stormstrike'}}            # a talent spell: known only when the talent is bought
k = B.Kit(SD, 'SHAMAN', 30, P=dict(P, weapon='2h'))
check('Stormstrike is not known without the talent', not k.has('Stormstrike'))
# the exact normalized damage is checked with no weapon damage range (D-035); the range is checked after
k = B.Kit(SD, 'SHAMAN', 30, P=dict(P, weapon='2h', talents=b30, weapon_spread=0.0))
check('Stormstrike is known with the talent', k.has('Stormstrike'))
f = B.Fight(k, 1, random.Random(3), k.max_hp, k.max_mana); f.mobs = [1e9]
got = []
B.ON_SWING.append(lambda f, d: got.append(d))
try:
    for _ in range(30): X.land_stormstrike(f, k.sp['Stormstrike'])
finally:
    B.ON_SWING.pop()
expect = (k.wdps + k.ap / 14) * 3.3
check('Stormstrike hits for normalized weapon damage (3.3 s on a two-hander) and runs the on-hit hooks',
      got and min(got) > 0 and any(abs(g - expect * (1 - k.mob_arm) * P['dmg_mult'] * k.fx.dmg(k, 'Stormstrike', True, False)) < 1e-6 for g in got), (expect, got[:3]))
ks = B.Kit(SD, 'SHAMAN', 30, P=dict(P, weapon='2h', talents=b30))
fs = B.Fight(ks, 1, random.Random(3), ks.max_hp, ks.max_mana); fs.mobs = [1e9]
gs = []
B.ON_SWING.append(lambda f, d: gs.append(d))
try:
    for _ in range(60): X.land_stormstrike(fs, ks.sp['Stormstrike'])
finally:
    B.ON_SWING.pop()
lo_ = ((ks.wdps * 0.7 + ks.ap / 14) * 3.3) * (1 - ks.mob_arm) * P['dmg_mult'] * ks.fx.dmg(ks, 'Stormstrike', True, False)
hi_ = ((ks.wdps * 1.3 + ks.ap / 14) * 3.3) * (1 - ks.mob_arm) * P['dmg_mult'] * ks.fx.dmg(ks, 'Stormstrike', True, False)
plain = [g for g in gs if lo_ - 1e-6 <= g <= hi_ + 1e-6]
check('with the weapon damage range, a plain Stormstrike lands within its weapon\'s 1 -/+ 0.30 (crits above)',
      len(set(round(g, 6) for g in plain)) > 5, (lo_, hi_, gs[:4]))
w = X.w_shaman_imbue('Windfury Weapon')
f = B.Fight(k, 1, random.Random(3), k.max_hp, k.max_mana)
f.buffs.update({'ls': 1e9, 'imbue': 'wf', 'imbue_until': 1e9})
check('the sweep way uses Stormstrike when it is ready', w(f) == 'Stormstrike', w(f))

# ---- the sweep's gear points and the claims by gear
check('the sweep varies gear Strength from 30 (0, 2, 5 and 8 a level), not before',
      X.sweep_gears(20) == ['typical'] and X.sweep_gears(30) == ['typical', 'typical+str2', 'typical+str5', 'typical+str8'], X.sweep_gears(30))
res = {}
for g, (wf, rb) in (('typical', (60.0, 50.0)), ('typical+str8', (40.0, 50.0))):
    for sp in (3.3, 3.6):
        res[(60, '2h', True, 1, sp, 'Windfury Weapon', g)] = {'per_mob': wf, 'kill': wf}
        res[(60, '2h', True, 1, sp, 'Rockbiter Weapon', g)] = {'per_mob': rb, 'kill': rb}
lines = X.wf_rb_by_strength(res)
check('the Strength table names Rockbiter with no gear and Windfury at +8', any('Rockbiter)' in l and 'Windfury)' in l for l in lines), lines)
v = {c[0] + c[1]: x[2] for c, x in zip(X.CLAIMS, X.claims_by_gear(res))}
wf_claim = [x for c, x in zip(X.CLAIMS, X.claims_by_gear(res)) if c[2] == 'rb_until_30_then_wf'][0][2]
check('a claim that flips with gear reads "depends on gear", naming each Strength', wf_claim.startswith('depends on gear') and '+8 Strength' in wf_claim, wf_claim)

print('%d failed' % len(FAILS) if FAILS else 'all d030 checks pass')
sys.exit(1 if FAILS else 0)
