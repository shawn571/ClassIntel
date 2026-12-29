#!/usr/bin/env python3
"""ClassIntel / Tests / test_levelsim.py: the leveling sim tools (D-016). Run: python3 -I Tests/test_levelsim.py

No WoWSims or CMaNGOS file is needed: the sim runs on its built-in invented data (--tiny) and the levelstats
builder on a small invented SQL text. PowerShell is not installed where the tests run, so run_phase0.ps1 is
checked against the Windows PowerShell 5.1 rules that broke it (D-016 bugs 1 and 2) by reading it.
"""
import csv, json, os, re, shutil, signal, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIM = os.path.join(ROOT, 'tools', 'levelsim', 'levelsim.py')
MAKE = os.path.join(ROOT, 'tools', 'levelsim', 'make_levelstats.py')
PS1 = os.path.join(ROOT, 'tools', 'levelsim', 'run_phase0.ps1')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import levelsim, make_levelstats   # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

def run(args, env=None, **kw):
    e = dict(os.environ); e.pop('LEVELSIM_TEST_CRASH', None); e.update(env or {})
    return subprocess.run([sys.executable, '-I', SIM] + args, capture_output=True, text=True, env=e, **kw)

BEAM = ['beam', '--tiny', '--from', '10', '--to', '16', '--beam', '5', '--iterations', '2', '--workers', '1', '--normal-priority']

def best(folder):
    return [{k: v for k, v in json.load(open(os.path.join(folder, 'best_ret_%de.json' % e))).items() if k in ('order', 'score', 'sims')}
            for e in (1, 3)]

tmp = tempfile.mkdtemp()
try:
    # ---- the sim runs
    r = run(['selftest', '--normal-priority'])
    check('selftest runs', r.returncode == 0 and 'selftest: ok' in r.stdout, r.stderr[-400:])
    r = run(['estimate', '--tiny', '--from', '10', '--to', '14', '--beam', '3', '--workers', '1', '--normal-priority'])
    check('estimate runs and prices 27 specs', r.returncode == 0 and '27 specs' in r.stdout, r.stdout + r.stderr[-400:])

    # ---- an unbroken run, the reference
    ref = os.path.join(tmp, 'ref')
    r = run(BEAM + ['--out', ref])
    check('beam with --out runs', r.returncode == 0, r.stderr[-400:])
    want = best(ref)
    check('checkpoints are written whole (no .tmp left)', not [f for f in os.listdir(ref) if f.endswith('.tmp')])

    # ---- a crash in the middle of a level, then --resume: the same result as the unbroken run
    c = os.path.join(tmp, 'crash')
    r = run(BEAM + ['--out', c], env={'LEVELSIM_TEST_CRASH': '13:1'})
    ck = json.load(open(os.path.join(c, 'beam_ret_1e.json')))
    check('a crash mid-level stops the run and keeps the last whole level', r.returncode != 0 and ck['level_done'] == 12, (r.returncode, ck['level_done']))
    r = run(BEAM + ['--out', c])
    check('without --resume an old checkpoint is never overwritten', r.returncode != 0 and '--resume' in (r.stdout + r.stderr))
    r = run(BEAM + ['--out', c, '--resume'])
    check('--resume goes on from the checkpoint', r.returncode == 0 and 'resuming enemies 1 from level 13' in r.stdout, r.stdout + r.stderr[-400:])
    check('crash + resume gives the same result as an unbroken run (same seed)', best(c) == want, (best(c), want))

    # ---- the PAUSE file: finish the level, save, wait; killed while paused, resumed: still the same result
    p = os.path.join(tmp, 'pause'); os.makedirs(p)
    open(os.path.join(p, 'PAUSE'), 'w').close()
    e = dict(os.environ); e.pop('LEVELSIM_TEST_CRASH', None)
    proc = subprocess.Popen([sys.executable, '-I', SIM] + BEAM + ['--out', p], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=e)
    path = os.path.join(p, 'beam_ret_1e.json'); t0 = time.time()
    while not os.path.exists(path) and time.time() - t0 < 30: time.sleep(0.1)
    time.sleep(1.5)
    level = json.load(open(path))['level_done']
    check('with PAUSE it saves the level and waits', proc.poll() is None and level == 10, (proc.poll(), level))
    proc.kill(); proc.wait()        # Ctrl+C, a crash or a restart while paused
    os.remove(os.path.join(p, 'PAUSE'))
    r = run(BEAM + ['--out', p, '--resume'])
    check('killed while paused, then resumed: the same result', r.returncode == 0 and best(p) == want, (r.returncode, r.stderr[-300:]))
    # deleting PAUSE lets a waiting run go on by itself
    q = os.path.join(tmp, 'pause2'); os.makedirs(q); open(os.path.join(q, 'PAUSE'), 'w').close()
    proc = subprocess.Popen([sys.executable, '-I', SIM] + BEAM + ['--out', q], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=e)
    t0 = time.time()
    while not os.path.exists(os.path.join(q, 'beam_ret_1e.json')) and time.time() - t0 < 30: time.sleep(0.1)
    time.sleep(0.5); os.remove(os.path.join(q, 'PAUSE'))
    out, _ = proc.communicate(timeout=120)
    check('deleting PAUSE goes on to the end', proc.returncode == 0 and 'going on' in out and best(q) == want, out[-300:])

    # ---- the same settings only
    r = run([x if x != '2' else '3' for x in BEAM] + ['--out', ref, '--resume'])     # iterations 3, not 2
    check('--resume refuses a checkpoint made with other settings', r.returncode != 0 and 'other settings' in (r.stdout + r.stderr))

    # ---- workers and priority
    check('workers default to cores - 2 (at least 1)', levelsim.default_workers() == max(1, (os.cpu_count() or 1) - 2))
    r = subprocess.run([sys.executable, '-I', '-c', 'import sys; sys.path.insert(0, %r); import levelsim, os; '
                        'print(levelsim.low_priority(), os.nice(0) if os.name != "nt" else 0)' % os.path.dirname(SIM)], capture_output=True, text=True)
    ok = r.stdout.split()[:1] == ['True'] and (os.name == 'nt' or int(r.stdout.split()[1]) >= 10)
    check('low priority by default (nice 10 here; Idle on Windows)', ok, r.stdout + r.stderr)

    # ---- spell data reading
    fx = '''var x = []Spell{
\t{ID: 7, Name: "Holy Strike", Rank: "Rank 8", SpellLevel: 60, BaseLevel: 60, CastTimeMs: 0, CategoryCooldownMs: 10000,
\t\tEffects: []Effect{
\t\t\t{ID: 1, SpellID: 7, Type: dbcenums.E_NORMALIZED_WEAPON_DMG, BasePoints: 93, PPL: 3.2, BaseLevel: 60, MaxLevel: 65, SPCoef: 0.429},
\t\t\t{ID: 2, SpellID: 7, Index: 1, Type: dbcenums.E_WEAPON_PERCENT_DAMAGE, BasePoints: 50, BaseLevel: 60, MaxLevel: 65},
\t\t},
\t\tPowers: []Power{{Cost: 120}}},
\t{ID: 8, Name: "Other", SpellLevel: 1,
'''
    row = levelsim.parse_spells(fx, {7})[7]
    check('spell rows: level, cost, cooldown and every effect by index', row['level'] == 60 and row['cost'] == 120 and row['cd'] == 10
          and row['effects'][1]['bp'] == 50 and abs(row['effects'][0]['sp'] - 0.429) < 1e-9, row)
    e0 = row['effects'][0]
    check('an effect grows by points per level up to its max level', levelsim.eff_value(e0, 62) == 93 + 3.2 * 2 and levelsim.eff_value(e0, 70) == 93 + 3.2 * 5)

    # ---- the talents that score zero each have a reason; the rest are modelled
    tree = {t['fieldName'] for t in levelsim.TINY['tree']} | set(levelsim.NOT_MODELLED)
    check('every talent is modelled or has a written reason', all(n in levelsim.MODELLED or n in levelsim.NOT_MODELLED for n in tree))
    k0 = levelsim.Kit(levelsim.TINY, None, 40, {'conviction': 3}); k1 = levelsim.Kit(levelsim.TINY, None, 40, {'conviction': 3, 'vindication': 3})
    check('Vindication lowers the mobs\' damage', k0.vind == 0 and k1.vind > 0)
    k2 = levelsim.Kit(levelsim.TINY, None, 40, {'championOfTheLight': 5})
    check('Champion of the Light gives spell power from Intellect', k2.sp > 0 and k0.sp == 0)

    # ---- the levelstats builder, on invented rows (not CMaNGOS's)
    sql = '''INSERT INTO `player_classlevelstats` VALUES
(1,1,20,0),(1,2,29,0),(2,1,28,60),(2,2,36,70);
INSERT INTO `player_levelstats` VALUES
(1,1,1,23,20,22,20,21),(1,1,2,24,21,23,20,22),(2,1,1,26,17,24,17,23),(2,1,2,27,18,25,17,24),
(3,1,1,25,16,25,19,19),(3,1,2,26,17,26,19,20),(7,1,1,18,23,21,24,20),(7,1,2,19,24,22,25,21),
(1,2,1,22,20,22,21,22),(1,2,2,23,21,23,22,23),(3,2,1,24,16,25,20,20),(3,2,2,25,17,26,21,21);
'''
    out, bad, n, off = make_levelstats.build(sql)
    rows = {(r['race'], r['class'], r['level']): r for r in out}
    h = rows[('Human', 'WARRIOR', 1)]
    check('levelstats: Classic\'s Human Spirit x1.05 is taken out (21 -> 20)', h['spi'] == 20, h)
    g = rows[('Gnome', 'WARRIOR', 1)]
    check('levelstats: Classic\'s Gnome Intellect x1.05 is taken out (24 -> 23)', g['int'] == 23, g)
    s = rows[('Skyborne', 'WARRIOR', 1)]; d = rows[('Dwarf', 'WARRIOR', 1)]
    check('levelstats: Skyborne = Dwarf + (-6, +7, -3, 0, +4), with a one-data-point label',
          (s['str'] - d['str'], s['agi'] - d['agi'], s['sta'] - d['sta'], s['int'] - d['int'], s['spi'] - d['spi']) == (-6, 7, -3, 0, 4)
          and 'one data point' in s['source'])
    check('levelstats: base health and mana per class and level', h['basehp'] == 20 and rows[('Human', 'PALADIN', 2)]['basemana'] == 70)
    check('levelstats: Forever racials as multipliers (Human Spirit, Gnome mana, Tauren health)',
          h['spi_mult'] == 1.10 and g['mana_mult'] == 1.05 and make_levelstats.FOREVER_RACIAL['Tauren'][0] == 1.05)
    check('levelstats: a pair Classic did not allow comes from the class row + offset', rows[('Orc', 'PALADIN', 1)]['classic_combo'] == 'no'
          and rows[('Orc', 'PALADIN', 1)]['source'].startswith('class row'))
    csvp = os.path.join(tmp, 'ls.csv')
    with open(csvp, 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
    st = levelsim.read_levelstats(csvp, 'Human', 'WARRIOR')
    check('levelsim reads the CSV it makes', st and st[1]['spi'] == 20 and st[2]['basehp'] == 29 and st[1]['hp_mult'] == 1.0, st)
    check('the CMaNGOS file is pinned to a commit and never committed', re.fullmatch(r'[0-9a-f]{40}', make_levelstats.PIN) is not None
          and not os.path.exists(os.path.join(ROOT, 'tools', 'levelsim', 'mangos.sql')))

    # ---- run_phase0.ps1 under Windows PowerShell 5.1 rules
    ps = open(PS1, encoding='utf-8').read()
    code = '\n'.join(l for l in ps.splitlines() if not l.lstrip().startswith('#'))
    check('ps1 bug 1: no "Stop" error preference (5.1 turns native stderr under 2>&1 into a terminating error)',
          not re.search(r'\$ErrorActionPreference\s*=\s*"Stop"', code) and re.search(r'\$ErrorActionPreference\s*=\s*"Continue"', code))
    check('ps1 bug 1: a step fails on its exit code, not on stderr', '$LASTEXITCODE' in code)
    check('ps1 bug 2: no Measure-Command and no Out-File (the results file is opened by one writer at a time)',
          'Measure-Command' not in code and 'Out-File' not in code)
    check('ps1 bug 2: each step times itself with a Stopwatch and writes once with Add-Content',
          'Diagnostics.Stopwatch' in code and code.count('Add-Content') == 1)
    check('ps1: the window stays open at the end', 'Read-Host' in code.splitlines()[-1])
    check('ps1: no PowerShell 7-only syntax (&&, ||, ??, ?.)', not re.search(r'&&|\|\||\?\?|\?\.', code))
    check('ps1: workers default to cores - 2, with a -Workers option; -Resume and -Out',
          'ProcessorCount - 2' in code and '[int]$Workers' in code and '[switch]$Resume' in code and '[string]$Out' in code)
    check('ps1: the WoWSims go test step is gone (we grow our own model, D-016)', 'go test' not in code)
finally:
    shutil.rmtree(tmp, ignore_errors=True)

print('%d failed' % len(FAILS))
sys.exit(1 if FAILS else 0)
