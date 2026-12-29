#!/usr/bin/env python3
"""ClassIntel / Tests / test_fightlen.py: the caster fight-length model (D-021) and the wand filler (D-022).
Run: python3 -I Tests/test_fightlen.py

No WoWSims file is needed: a small invented Data object (round numbers, not game data) stands in for the sim files.
"""
import os, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import fightlen as FL   # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

def eff(t, bp, period=0.0):
    return {'type': t, 'bp': bp, 'ppl': 0, 'base': 1, 'max': 0, 'sp': 0, 'trigger': 0, 'period': period}

def row(i, name, level, cast, cost, dur=0.0, effects=None):
    return {'id': i, 'name': name, 'level': level, 'cast': cast, 'cd': 0, 'dur': dur, 'cost': cost, 'var': 0.0,
            'effects': effects or {}}

class Fake(FL.Data):
    """Invented: a mob of 100 health at every level; Shadow Bolt 25 damage, 2.5 s, 25 mana; an Agony-like
    spell of 12 ticks of 2 every 2 s for 10 mana; a long 60 s spell; a Wrath that is cheap per damage."""
    def __init__(self, hp=100.0):
        self.hp = {L: hp for L in range(1, 64)}
        self.mob_dps = {L: 5.0 for L in range(1, 64)}
        self.rows = {
            1: row(1, 'Shadow Bolt', 1, 2.5, 25, effects={0: eff('E_SCHOOL_DAMAGE', 25)}),
            2: row(2, 'Bane of Agony', 1, 0, 10, 24, {0: eff('E_APPLY_AURA', 2, 2.0)}),
            3: row(3, 'Bane of Doom', 1, 0, 10, 60, {0: eff('E_APPLY_AURA', 100, 60.0)}),
        }
        self.ranks = {('WARLOCK', 'ShadowBolt'): [1], ('WARLOCK', 'BaneOfAgony'): [2], ('WARLOCK', 'BaneOfDoom'): [3]}
        self.wands = [(20, 2, 17.2), (40, 2, 34.4), (60, 2, 51.6), (30, 3, 40.0)]

D = Fake()

# Bane of Agony's ramp (agony.go): thirds at 0.5x, 1x, 1.5x; the average stays the listed tick
r = [FL.agony_ramp(i, 12) for i in range(1, 13)]
check('agony ramp: 4 ticks at 0.5, 4 at 1, 4 at 1.5 (12 ticks)', r == [0.5] * 4 + [1.0] * 4 + [1.5] * 4, r)
check('agony ramp: the average is 1 (the full damage is the listed one)', abs(sum(r) / 12 - 1) < 1e-9)

# the fight length: 100 health / (25 x 0.96 / 2.5 s) = 10.4 s
T = FL.kill_s(D, 'WARLOCK', 20)
check('kill_s: health / filler damage per second, at 96% hit', abs(T - 100 / (25 * 0.96 / 2.5)) < 1e-6, T)
check('kill_s: E-19 replaces the model where it has the level', FL.kill_s(D, 'WARLOCK', 20, {20: 33.0}) == 33.0)
check('kill_s: ... and not where it has none', abs(FL.kill_s(D, 'WARLOCK', 30, {20: 33.0}) - T) < 1e-6)

# what lands inside the fight: Agony's first ticks are the small ones
got, full, _ = FL.landed(D, 'WARLOCK', 'BaneOfAgony', 'agony', 20, 10.4)
check('landed: 5 ticks inside 10.4 s, 4 of them at 0.5x', abs(got - (4 * 0.5 + 1.0) * 2 * 0.96) < 1e-6, got)
check('landed: the full damage is 12 ticks at the average', abs(full - 24 * 0.96) < 1e-6, full)
v = FL.verdict(D, 'WARLOCK', 'Bane of Agony', 20, 10.4)
check('verdict: the share landed in the fight', abs(v['share'] - got / full) < 1e-9, v)
long = FL.verdict(D, 'WARLOCK', 'Bane of Agony', 20, 60)
check('verdict: in a long fight all of it lands and it pays per GCD and per mana', long['share'] == 1 and long['pays'], long)
doom = FL.verdict(D, 'WARLOCK', 'Bane of Doom', 20, 30)
check('verdict: a 60 s tick lands nothing in a 30 s fight: does not pay', doom['share'] == 0 and not doom['pays'], doom)
D3 = Fake(); D3.rows[2] = dict(D3.rows[2], level=30)
check('verdict: a spell not learned by the level has no verdict', FL.verdict(D3, 'WARLOCK', 'Bane of Agony', 20, 10) is None
      and FL.verdict(D3, 'WARLOCK', 'Bane of Agony', 30, 10) is not None)

# pays needs both: per global cooldown and per mana
D2 = Fake(); D2.rows[2] = row(2, 'Bane of Agony', 1, 0, 1000, 24, {0: eff('E_APPLY_AURA', 2, 2.0)})
v2 = FL.verdict(D2, 'WARLOCK', 'Bane of Agony', 20, 60)
check('verdict: good per GCD but dear per mana does not pay', v2['per_gcd'] > 1 and v2['per_mana'] < 1 and not v2['pays'], v2)

# wands (D-022)
check('wand dps: a green wand of item level L, fitted from the green wands (0.86 x L here)', abs(FL.wand_dps(D, 30) - 0.86 * 30) < 1e-6, FL.wand_dps(D, 30))
check('wand dps: none below level 5', FL.wand_dps(D, 4) == 0.0)
b = FL.per_kill(D, 'WARLOCK', 20)
check('per kill: no wand: all spells, no wand share', b['wand_share'] == 0 and b['mana'] > 0, b)
w = FL.per_kill(D, 'WARLOCK', 20, 40.0)
check('per kill: a strong wand takes the kill and cuts the rest', w['wand_share'] > 0 and w['kill'] + w['rest'] < b['kill'] + b['rest'], (b, w))
weak = FL.per_kill(D, 'WARLOCK', 20, 0.5)
check('per kill: a very weak wand is not used (the rotation decides on time per kill)', weak['wand_share'] == 0, weak)
s0, s2 = FL.per_kill(D, 'WARLOCK', 20, 9.0), FL.per_kill(D, 'WARLOCK', 20, 9.0, 2)
check('per kill: Wand Specialization 2/2 (+25%) never makes a kill + rest longer', s2['kill'] + s2['rest'] <= s0['kill'] + s0['rest'] + 1e-9, (s0, s2))
check('Wand Specialization: +13% and +25% (the sim curve)', FL.WAND_SPEC == {0: 0.0, 1: 0.13, 2: 0.25})
check('wand classes: Mage, Warlock, Priest; never Druid or Shaman', set(FL.WAND_CLASSES) == {'MAGE', 'WARLOCK', 'PRIEST'})

# E-19 file reading
tmp = tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False)
tmp.write('ClassIntelCheckDB = { ["leveling"] = { ["byLevel"] = {\n ["14"] = { ["fights"] = 4, ["fightSec"] = 80.0, ["restSec"] = 30, ["deaths"] = 0, },\n'
          ' ["15"] = { ["fights"] = 0, ["fightSec"] = 0, ["restSec"] = 0, },\n}, }, }\n')
tmp.close()
e = FL.parse_e19(tmp.name)
os.unlink(tmp.name)
check('E-19: average fight seconds per level; a level with no fight is left out', e == {14: 20.0}, e)

print('%d failed' % len(FAILS))
sys.exit(1 if FAILS else 0)
