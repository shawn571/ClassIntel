#!/usr/bin/env python3
"""ClassIntel / Tests / test_d034.py: the WoWSims re-pin (one commit everywhere), the armor fitted from the user's
E-17 record (gear armor + 2 x Agility), the enemy health switch and the damage-side check.
Run: python3 -I Tests/test_d034.py   (no WoWSims file needed: the built-in tiny data)
"""
import os, re, sys, types

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import bandsim as B          # noqa: E402
import import_wowsims as IW  # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)
def read(p): return open(os.path.join(ROOT, p), encoding='utf-8').read()

# ---- one pin everywhere
PIN = IW.COMMIT
check('the pin is the newest commit read for D-034', PIN == 'fd919354c16973308ebd32ae94fc11916dead020', PIN)
for f in ('ClassIntel/Data/Rotations.lua', 'ClassIntel/Data/Learn.lua'):
    m = re.search(r'commit = "([0-9a-f]{40})"', read(f))
    check('%s carries the pin' % f, m and m.group(1) == PIN, m and m.group(1))
check('THIRD_PARTY.md names the pin', PIN in read('THIRD_PARTY.md'))
for f in ('tools/levelsim/run_band.ps1', 'tools/levelsim/run_band.sh', 'tools/levelsim/run_phase0.ps1', 'tools/levelsim/run_phase0.sh'):
    shas = set(re.findall(r'\b[0-9a-f]{40}\b', read(f)))
    check('%s checks out the pin and no other commit' % f, shas == {PIN}, shas)
    check('%s has no old short pin left' % f, '784897e' not in read(f))

# ---- armor: gear armor + 2 x Agility, fitted from the user's Human Warrior 13 (630 = 572 from gear + 2 x 29)
LS = {'WARRIOR': {13: {'str': 33, 'agi': 29, 'sta': 39, 'int': 20, 'spi': 23, 'basehp': 118, 'basemana': 0}},
      'MAGE': {13: {'str': 20, 'agi': 22, 'sta': 25, 'int': 38, 'spi': 36, 'basehp': 110, 'basemana': 200}}}
D = B.tiny_data()
k = B.Kit(D, 'WARRIOR', 13, 'typical', LS, dict(B.PH))
check('a Warrior 13 with Agility 29 has the recorded 630 armor', abs(k.armor - 630) < 0.5, k.armor)
k0 = B.Kit(D, 'WARRIOR', 13, 'typical', LS, dict(B.PH, agi_armor=False))
check('agi_armor False drops the 2 x Agility part only', abs(k.armor - k0.armor - 58) < 1e-6, (k.armor, k0.armor))
km = B.Kit(D, 'MAGE', 13, 'typical', LS, dict(B.PH))
# d036: the D-034 placeholder (a third of mail) was replaced by the user's Priest 11 record (74 / 11 a level); the
# known answer for the record itself is in Tests/test_d036.py. This checks the same Mage 13 against the new rule.
check('cloth gear armor follows the Priest record (74 / 11 a level), plus 2 x Agility', abs(km.armor - (74 / 11.0 * 13 + 44)) < 0.5, km.armor)
check('more armor, more of a hit stopped', k.my_arm > k0.my_arm > 0)

# ---- enemy health switch
base = D['mobs'][13]['hp']
kh = B.Kit(D, 'WARRIOR', 13, 'typical', LS, dict(B.PH, mob_hp_mult=0.85))
check('mob_hp_mult scales the enemy health', abs(kh.mob['hp'] - 0.85 * base) < 1e-9, (kh.mob['hp'], base))
check('mob_hp_mult leaves the data and the enemy damage alone', D['mobs'][13]['hp'] == base and kh.mob['dps'] == D['mobs'][13]['dps'])
check('no switch, no change', B.Kit(D, 'WARRIOR', 13, 'typical', LS, dict(B.PH)).mob['hp'] == base)

# ---- the damage-side check
lines = []
a = types.SimpleNamespace(iterations=4, classes=['WARRIOR', 'MAGE'], levels=[13], seed=1)
out = B.damage_side(a, D, LS, lines.append)
labels = [c[0] for c in B.DAMAGE_CASES]
WANT = ('now', 'enemy health', 'enemy damage', 'both CMaNGOS', 'weapon damage', 'your damage', 'gear Strength', 'Might of Stormwind', 'kiting')
check('the nine cases of the D-034 report are all there, in order',
      len(labels) == len(WANT) and all(w in l for w, l in zip(WANT, labels)), labels)
check('every case runs for every class', all((c, 13, l) in out for c in ('WARRIOR', 'MAGE') for l in labels), sorted(out)[:3])
check('each result is a death share', all(0 <= v <= 100 for v in out.values()), out)
check('every case is labelled with where its value comes from',
      all(any(w in l for w in ('CMaNGOS', 'PLACEHOLDER', 'game', 'model', 'Stormwind', 'kiting', 'math')) for l in labels), labels)
more = B.damage_side(types.SimpleNamespace(iterations=4, classes=['WARRIOR'], levels=[13], seed=1), D, LS, lambda s: None)
check('the check is repeatable with one seed', more[('WARRIOR', 13, labels[0])] == out[('WARRIOR', 13, labels[0])])
check('less enemy damage never means more deaths',
      out[('WARRIOR', 13, labels[2])] <= out[('WARRIOR', 13, labels[0])], (out[('WARRIOR', 13, labels[2])], out[('WARRIOR', 13, labels[0])]))
check('the model version moved with the armor change (d034 or later)', B.MODEL_VERSION not in ('d033-1',) and B.MODEL_VERSION >= 'd034', B.MODEL_VERSION)

print('%d failed' % len(FAILS) if FAILS else 'all d034 checks pass')
sys.exit(1 if FAILS else 0)
