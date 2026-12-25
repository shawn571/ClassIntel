#!/usr/bin/env python3
"""ClassIntel / Tests / test_d035.py: the D-035 known answers (weapon damage range, Lightning Shield rank, the Shaman
Bolt way) and the BiSIntel lessons (input fingerprint, noise margin, sense checks, the shipped ledger).
Run: python3 -I Tests/test_d035.py   (no WoWSims file needed: the built-in tiny data)
"""
import copy, json, os, random, subprocess, sys, tempfile, types, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import bandsim as B          # noqa: E402
import build_package as BP   # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

D = B.tiny_data()
E = lambda kind, bp: {'type': kind, 'bp': bp, 'ppl': 0, 'base': 1, 'max': 0, 'sp': 0, 'trigger': 0, 'period': 0}

# ---- known answer 1: a weapon hit lands anywhere in its range (no spread: every hit the same, kill time in swings)
k = B.Kit(D, 'WARRIOR', 5)
f = B.Fight(k, 1, random.Random(4), k.max_hp, k.max_mana)
rolls = [f.wroll() for _ in range(4000)]
check('the weapon spread is the WoWSims median, 0.30', B.PH['weapon_spread'] == 0.30)
check('each hit lands within 1 -/+ 0.30 of the average', 0.70 <= min(rolls) and max(rolls) <= 1.30, (min(rolls), max(rolls)))
check('the hits average the weapon\'s damage', abs(sum(rolls) / len(rolls) - 1) < 0.01, sum(rolls) / len(rolls))
k0 = B.Kit(D, 'WARRIOR', 5, P=dict(B.PH, weapon_spread=0.0))
f0 = B.Fight(k0, 1, random.Random(4), k0.max_hp, k0.max_mana)
state = f0.rng.getstate()
check('no spread: every hit the same, and no random number used (old results stay comparable)',
      f0.wroll() == 1.0 and f0.rng.getstate() == state)

# ---- known answer 2: Lightning Shield deals the damage of the rank the Shaman has
D2 = copy.deepcopy(D)
for i, (lvl, bp) in {26364: (8, 13), 26365: (16, 24), 26363: (56, 178)}.items():
    D2['rows'][i] = {'id': i, 'name': 'Lightning Shield', 'level': lvl, 'cast': 0, 'cd': 0, 'dur': 0, 'cost': 0, 'ppr': 0,
                     'effects': {0: E('E_SCHOOL_DAMAGE', bp)}}
D2['rows'][26545] = {'id': 26545, 'name': 'Lightning Shield', 'level': 60, 'cast': 0, 'cd': 0, 'dur': 0, 'cost': 0, 'ppr': 0,
                     'effects': {0: E('E_DUMMY', 0)}}
D2['ls_trig'] = [26363, 26545, 26364, 26365]          # the list starts at the top rank, as WoWSims' does
for L, want in ((9, 26364), (15, 26364), (16, 26365), (60, 26363)):
    r = B.ls_trigger(B.Kit(D2, 'SHAMAN', L))
    check('Lightning Shield at level %d uses row %d' % (L, want), r and r['id'] == want, r and r['id'])
check('below its first rank there is no Lightning Shield damage', B.ls_trigger(B.Kit(D2, 'SHAMAN', 5)) is None)
check('the level 60 dummy row never deals the damage', all(B.ls_trigger(B.Kit(D2, 'SHAMAN', L))['id'] != 26545 for L in (8, 30, 60)))

# ---- known answer 3: the Shaman's Bolt way casts Lightning Bolt (once a fight); before D-035 it never did
used = []
orig = B.use
B.use = lambda f, n: (used.append(n), orig(f, n))[1]
try:
    k = B.Kit(D, 'SHAMAN', 6)
    way = dict((w[0], w[2]) for w in B.WAYS[1]['SHAMAN'])['bolt']
    B.fight(k, way, 1, random.Random(2), k.max_hp, k.max_mana, {})
finally:
    B.use = orig
check('the Bolt way casts Lightning Bolt exactly once a fight', used.count('Lightning Bolt') == 1, used)

# ---- the tie check (lesson 3 and the 22.9 s Warrior)
check('no class\'s ways all tie at level 6 on the test data', not any(B.way_ties(D, c, 6, iterations=20)[1] for c in B.CLASSES))
saved = B.WAYS[1]['WARRIOR']
try:
    # two ways that cast different spells but cannot differ: Thunder Clap is only cast with 2+ enemies
    B.WAYS[1]['WARRIOR'] = [('a', 'a', lambda f: 'Thunder Clap' if f.alive > 1 and f.ready('Thunder Clap') else
                             ('Battle Shout' if f.ready('Battle Shout') and not f.buffs.get('bs') else None)),
                            ('b', 'b', lambda f: None)]
    D3 = copy.deepcopy(D)
    i = max(D3['rows']) + 1
    D3['rows'][i] = {'id': i, 'name': 'Battle Shout', 'level': 1, 'cast': 0, 'cd': 0, 'dur': 120, 'cost': 0, 'ppr': 0, 'effects': {}}
    D3['learn']['WARRIOR']['Battle Shout'] = [(i, 1)]
    t, tied = B.way_ties(D3, 'WARRIOR', 6, iterations=20)
    check('ways that cast different spells and take exactly the same time are flagged', tied, t)
    B.WAYS[1]['WARRIOR'] = [('a', 'a', lambda f: None), ('b', 'b', lambda f: None)]
    check('ways that cast the same spells may tie (level 1: one spell each)', not B.way_ties(D, 'WARRIOR', 6, iterations=4)[1])
finally:
    B.WAYS[1]['WARRIOR'] = saved
check('the sense checks pass on the test data', B.sense_checks(D, None, 1) == [], B.sense_checks(D, None, 1))
D4 = copy.deepcopy(D)
i = max(D4['rows']) + 1
D4['rows'][i] = {'id': i, 'name': 'Exorcism', 'level': 1, 'cast': 0, 'cd': 15, 'dur': 0, 'cost': 10, 'ppr': 0,
                 'effects': {0: E('E_SCHOOL_DAMAGE', 50)}}
D4['learn']['PALADIN']['Exorcism'] = [(i, 1)]
savedp = B.WAYS[1]['PALADIN']
try:
    B.WAYS[1]['PALADIN'] = savedp + [('exo', 'exo', lambda f: 'Exorcism' if f.ready('Exorcism') else None)]
    bad = B.sense_checks(D4, None, 1)
finally:
    B.WAYS[1]['PALADIN'] = savedp
check('a way that casts Exorcism on the typeless enemy fails the sense check', any('Exorcism' in b for b in bad), bad)
savedw = B.WAYS[1]['WARRIOR']
try:   # Thunder Clap cast against one enemy (it must not be): the tc way then differs from rend
    B.WAYS[1]['WARRIOR'] = [w if w[0] != 'tc' else ('tc', w[1], lambda f: 'Thunder Clap' if f.ready('Thunder Clap') else w[2](f))
                            for w in savedw]
    bad = B.sense_checks(D, None, 1)
finally:
    B.WAYS[1]['WARRIOR'] = savedw
check('Thunder Clap changing a one-enemy fight fails the sense check', any('Thunder Clap' in b or 'tc' in b for b in bad), bad)
check('Spearing Strike counts as limited by creature type', 'Spearing Strike' in B.TYPE_LIMITED)
named = set()
for band in B.WAYS.values():
    for ws in band.values():
        for w in ws:
            named.add(w[1])
check('no way\'s plain words name a creature-type spell', not any(n in w for w in named for n in B.TYPE_LIMITED), sorted(named)[:3])

# ---- the noise margin (lesson 2)
check('a way must win by twice the noise', B.tie_margin(4.0) == 8.0)
check('and never by less than tie_pct', B.tie_margin(0.2) == B.PH['tie_pct'] and B.tie_margin(None) == B.PH['tie_pct'])
P = dict(B.PH, iterations=2, pulls=3)
n = B.noise_pct(D, 'WARRIOR', 6, None, P, 1)
check('the noise is measured, a positive share', 0 < n < 100, n)
res = {'x|typical|1|mid|walk': {'per_mob': 100.0}, 'y|typical|1|mid|walk': {'per_mob': 100.0 / (1 - B.tie_margin(n) * 1.5 / 100)}}
B.WAYS[1]['WARRIOR'] = [('x', 'x', lambda f: None), ('y', 'y', lambda f: None)]
try:
    done = B.confirm_finalists(D, 'WARRIOR', 6, None, P, 1, res, n)
finally:
    B.WAYS[1]['WARRIOR'] = saved
check('a narrow win is scored again before it counts', done == ['typical|1|mid|walk'], done)
res2 = {'x|typical|1|mid|walk': {'per_mob': 100.0}, 'y|typical|1|mid|walk': {'per_mob': 100.2}}
check('a tie is not scored again (it is a tie already)', B.confirm_finalists(D, 'WARRIOR', 6, None, P, 1, res2, n) == [])

# ---- the fingerprint (lesson 1)
tmp = tempfile.mkdtemp()
csv1 = os.path.join(tmp, 'ls.csv'); open(csv1, 'w').write('class,race,level\n')
fp = B.fingerprint(None, csv1, None, {'iterations': 8}, 1)
check('the fingerprint has every part', set(fp) == {'wowsims', 'levelstats', 'calib', 'model', 'setup'}, fp)
check('the same inputs give the same fingerprint', B.fingerprint(None, csv1, None, {'iterations': 8}, 1) == fp)
open(csv1, 'a').write('WARRIOR,Human,1\n')
check('a changed levelstats file is named', B.fingerprint_diff(fp, B.fingerprint(None, csv1, None, {'iterations': 8}, 1)) == ['the levelstats file'])
check('changed iterations change the setup part',
      B.fingerprint_diff(fp, B.fingerprint(None, csv1, None, {'iterations': 16}, 1)) == ['the levelstats file', 'the setup (gear, armor, enemies, travel, iterations)'])
saved_ph = B.PH['weapon_spread']; B.PH['weapon_spread'] = 0.25
try:
    check('a changed setup value (weapon spread) changes the setup part',
          'the setup (gear, armor, enemies, travel, iterations)' in B.fingerprint_diff(fp, B.fingerprint(None, csv1, None, {'iterations': 8}, 1)))
finally:
    B.PH['weapon_spread'] = saved_ph
check('results with no fingerprint are never resumed', B.fingerprint_diff(None, fp) == ['no fingerprint (results from before D-035)'])
out = os.path.join(tmp, 'out')
r = subprocess.run([sys.executable, '-I', '-B', os.path.join(ROOT, 'tools/levelsim/bandsim.py'), 'run', '--band', '1', '--wowsims', ':tiny',
                    '--out', out, '--workers', '1', '--normal-priority', '--iterations', '1', '--pulls', '2', '--classes', 'WARRIOR'],
                   capture_output=True, text=True)
check('a band runs and stamps its inputs', r.returncode == 0 and 'inputs' in json.load(open(B.stamp_path(out, 1))), r.stderr[-300:])
r2 = subprocess.run([sys.executable, '-I', '-B', os.path.join(ROOT, 'tools/levelsim/bandsim.py'), 'run', '--band', '1', '--wowsims', ':tiny',
                     '--out', out, '--workers', '1', '--normal-priority', '--iterations', '2', '--pulls', '2', '--classes', 'WARRIOR', '--resume'],
                    capture_output=True, text=True)
check('resuming with other inputs is refused, naming what differs', r2.returncode != 0 and 'other inputs' in (r2.stderr + r2.stdout)
      and 'setup' in (r2.stderr + r2.stdout), (r2.returncode, (r2.stderr + r2.stdout)[-300:]))
meta = json.load(open(B.task_path(out, 1, 'WARRIOR', 3))).get('_meta')
check('each result file holds its noise and the cells scored again', meta and 'noise_pct' in meta and 'confirmed' in meta, meta)

# ---- the shipped ledger (lesson 5)
led = json.load(open(BP.LEDGER))['shipped']
check('0.3.20-m3 is in the ledger as the zip that was sent',
      led.get('ClassIntel_M3_v0.3.20-m3.zip') == '848f2c86cbb2b1d2c85d98f446e86d759f6345668a3eb2dff94d33d50054bcad')
za, zb = os.path.join(tmp, 'a.zip'), os.path.join(tmp, 'b.zip')
for p, body in ((za, b'one'), (zb, b'two')):
    with zipfile.ZipFile(p, 'w') as z: z.writestr('X/a.lua', body); z.writestr('X/b.lua', b'same')
check('--diff names exactly the changed file', BP.diff_zip(za, zb) == ['changed X/a.lua'], BP.diff_zip(za, zb))
check('--diff says so when nothing changed', BP.diff_zip(za, za)[0].startswith('no change'))
# the guard itself: a temp ledger lists the current name with another sha256, so the build must refuse it
tl = os.path.join(tmp, 'shipped.json')
real = BP.LEDGER
import io, contextlib, re
toc = open(os.path.join(ROOT, 'ClassIntel', 'ClassIntel.toc')).read()
ver = [l.split(':', 1)[1].strip() for l in toc.splitlines() if l.startswith('## Version:')][0]
ms = re.search(r'-m(\d+)$', ver)                      # named as the build names it (D-039: 0.3.25 has no -mN)
name = 'ClassIntel_%s_v%s.zip' % ('M' + ms.group(1) if ms else 'pkg', ver)
json.dump({'shipped': {name: '0' * 64}}, open(tl, 'w'))
BP.LEDGER = tl
argv = sys.argv
try:
    sys.argv = ['build_package.py']
    try:
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            BP.main()
        refused = False
    except SystemExit as e:
        refused = e.code not in (0, None)
finally:
    BP.LEDGER, sys.argv = real, argv
check('the build refuses a different zip under a version that was sent', refused)
check('the model version moved with these changes (d035 or later)', B.MODEL_VERSION >= 'd035', B.MODEL_VERSION)

# ---- the pilot step in both run scripts (lesson 6)
for f in ('tools/levelsim/run_band.ps1', 'tools/levelsim/run_band.sh'):
    txt = open(os.path.join(ROOT, f), encoding='utf-8').read()
    p_at, r_at = txt.find('bandsim.py pilot') if f.endswith('.ps1') else txt.find('$PY pilot'), txt.find('band $b run' if f.endswith('.ps1') else 'band $BAND run')
    check('%s runs the pilot before each band run' % f, 0 < p_at < r_at, (p_at, r_at))
    seg = txt[p_at:r_at]
    check('%s skips the band when its pilot fails' % f, 'continue' in seg and 'skipped' in seg, seg[:200])

print('%d failed' % len(FAILS) if FAILS else 'all d035 checks pass')
sys.exit(1 if FAILS else 0)
