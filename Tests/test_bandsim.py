#!/usr/bin/env python3
"""ClassIntel / Tests / test_bandsim.py: the leveling model by level band (D-025). Run: python3 -I Tests/test_bandsim.py

No WoWSims file is needed: the model runs on its built-in invented data (--wowsims :tiny). run_band.ps1 is checked
against the Windows PowerShell 5.1 rules that broke run_phase0.ps1 (D-016), by reading it.
"""
import json, os, random, re, shutil, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIM = os.path.join(ROOT, 'tools', 'levelsim', 'bandsim.py')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import bandsim as B   # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

def run(args, env=None, **kw):
    e = dict(os.environ); e.pop('BANDSIM_TEST_CRASH', None); e.update(env or {})
    return subprocess.run([sys.executable, '-I', SIM] + args, capture_output=True, text=True, env=e, **kw)

RUN = ['run', '--band', '1', '--wowsims', ':tiny', '--workers', '1', '--normal-priority', '--iterations', '1', '--pulls', '3']

def results(folder):
    d = os.path.join(folder, 'band_01')
    return {f: json.load(open(os.path.join(d, f))) for f in sorted(os.listdir(d)) if f.endswith('.json')}

D = B.tiny_data()
P = dict(B.PH, iterations=1, pulls=3)
tmp = tempfile.mkdtemp()
try:
    # ---- runs
    r = run(['selftest'])
    check('selftest runs every way of every class', r.returncode == 0 and 'selftest: ok' in r.stdout, r.stdout + r.stderr[-300:])
    a = os.path.join(tmp, 'a')
    r = run(RUN + ['--out', a])
    want = results(a) if r.returncode == 0 else {}
    check('an unbroken band-1 run saves 81 class levels (9 classes x levels 1-9)', len(want) == 81, (r.returncode, r.stderr[-300:]))
    b = os.path.join(tmp, 'b')
    run(RUN + ['--out', b])
    check('the same seed gives the same result', results(b) == want)
    r = run(RUN + ['--out', b])
    check('a second run into a full folder without --resume is refused (nothing lost)', r.returncode != 0 and '--resume' in (r.stderr + r.stdout))

    # ---- a crash mid-run, then --resume: the same result
    c = os.path.join(tmp, 'c')
    r = run(RUN + ['--out', c], env={'BANDSIM_TEST_CRASH': 'MAGE:4'})
    part = results(c)
    check('a crash mid-run keeps every class level saved before it', r.returncode != 0 and 0 < len(part) < 81
          and all(want[f] == v for f, v in part.items()), (r.returncode, len(part)))
    r = run(RUN + ['--out', c, '--resume'])
    check('crash, then --resume: the same result as an unbroken run', r.returncode == 0 and results(c) == want, r.stderr[-300:])
    check('--resume runs only the class levels not saved yet', ('%d class levels to run' % (81 - len(part))) in r.stdout, r.stdout[:200])

    # ---- PAUSE: saves, waits; deleting it goes on to the same end
    q = os.path.join(tmp, 'q'); os.makedirs(q); open(os.path.join(q, 'PAUSE'), 'w').close()
    e = dict(os.environ); e.pop('BANDSIM_TEST_CRASH', None)
    proc = subprocess.Popen([sys.executable, '-I', SIM] + RUN + ['--out', q], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=e)
    time.sleep(1.5)
    check('with PAUSE the run waits', proc.poll() is None)
    os.remove(os.path.join(q, 'PAUSE'))
    out, _ = proc.communicate(timeout=120)
    check('deleting PAUSE goes on to the same end', proc.returncode == 0 and 'going on' in out and results(q) == want, out[-300:])

    # ---- the model's rules
    check('band 1 has no talents: a talent in the learn table is never in the kit',
          'Heroic Strike' not in B.Kit(dict(D, talents={'WARRIOR': {'Heroic Strike'}}), 'WARRIOR', 5).sp
          and 'Heroic Strike' in B.Kit(D, 'WARRIOR', 5).sp)
    check('a spell is never used above the level it is learned', B.rank(dict(D, learn={'MAGE': {'Frostbolt': [(1001, 4)]}}), 'MAGE', 'Frostbolt', 3) is None)
    for cls in B.CLASSES:
        k = B.Kit(D, cls, 6)
        check('a wand only for Mage, Warlock and Priest (D-022): %s' % cls, (k.wand > 0) == (cls in B.WAND_CLASSES), k.wand)
    k = B.Kit(D, 'SHAMAN', 6)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana)
    f.k.sp['Flame Shock'] = dict(f.k.sp['Earth Shock'], name='Flame Shock')
    B.use(f, 'Earth Shock')
    check('the Shocks share one cooldown (D-024): Flame Shock waits after Earth Shock', not f.ready('Flame Shock', 'shock'))
    k = B.Kit(D, 'WARRIOR', 6)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, 0)
    check('a Warrior starts a fight with no rage, so no Heroic Strike yet', f.res == 0 and not f.ready('Heroic Strike'))
    B.rage_gain(f, dealt=100)
    c6 = 0.0091107836 * 36 + 3.225598133 * 6 + 4.2652911
    check('rage comes from damage dealt (the classic formula: 7.5 x damage / c)', abs(f.res - 750 / c6) < 1e-6, f.res)
    k = B.Kit(D, 'ROGUE', 6)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, 0)
    check('a Rogue starts with full energy', f.res == 100)
    k = B.Kit(dict(D, rb_passive={D['learn']['SHAMAN']['Rockbiter Weapon'][0][0]: {'effects': {0: {'type': 'E_APPLY_AURA', 'bp': 29, 'ppl': 4.1, 'base': 1, 'max': 6, 'sp': 0, 'trigger': 0, 'period': 0}}}}), 'SHAMAN', 6)
    check('Rockbiter Weapon adds attack power from its passive row (Forever, weapon_imbues.go)', abs(k.rb_ap - 49.5) < 0.01, k.rb_ap)
    check('Rockbiter makes a swing hit harder', k.swing(k.rb_ap) > k.swing())
    w = B.WAYS[1]
    names = {n for c in w.values() for _, n, _ in c}
    check('every class has 2 to 4 ways in band 1, each with plain words', all(2 <= len(v) <= 4 for v in w.values()) and all(names))
    check('the scenarios asked for are compared: Fireball against Frostbolt, Thorns and melee, Hunter kiting, Priest Smite and Pain',
          {'fireball', 'frostbolt'} <= {x[0] for x in w['MAGE']} and 'thorns_melee' in {x[0] for x in w['DRUID']}
          and 'kite' in {x[0] for x in w['HUNTER']} and {'smite', 'pain_wand', 'smite_pain'} <= {x[0] for x in w['PRIEST']})
    k = B.Kit(D, 'MAGE', 6)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana)
    r0 = f.reach; B.land(f, 'Frostbolt')
    check('Frostbolt landing before the mob reaches you keeps it off longer', f.reach > r0, (r0, f.reach))
    f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana); f.t = 5.0; r0 = f.reach; B.land(f, 'Frostbolt')
    check('a slow once the mob is on you changes nothing', f.reach == r0)
    k = B.Kit(D, 'HUNTER', 9)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana); f.t = 6.0
    check('Hunter kiting: Concussive Shot once the mob is on you', B.w_hunter_kite(f) == 'Concussive Shot')
    B.land(f, 'Concussive Shot')
    check('Concussive Shot puts the mob back out of melee for kite_s', not f.melee and abs(f.reach - 6.0 - B.PH['kite_s']) < 1e-9)
    k = B.Kit(D, 'DRUID', 8)
    f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana)
    B.land(f, 'Thorns')
    check('Thorns sets its damage from the spell row', f.buffs['thorns_dmg'] > 0 and f.buffs['thorns'] > 500)
    dur, hp, mana, died, keep = B.fight(k, B.w_druid_thorns, 1, random.Random(2), k.max_hp, k.max_mana, {'thorns': 590.0, 'thorns_dmg': 3.0})
    check('a long buff (Thorns) is carried to the next pull, less the fight', 'thorns' in keep and abs(keep['thorns'] - (590.0 - dur)) < 1e-6, keep)
    hp_left = B.fight(k, B.w_druid_thorns, 1, random.Random(2), k.max_hp, k.max_mana, {'thorns': 590.0, 'thorns_dmg': 3.0})
    check('Thorns kept from the last pull is not cast again', hp_left[2] == k.max_mana, hp_left[2])
    check('no class name in a way\'s words', not any(c.title() in n for c in B.CLASSES for n in names))
    try:
        B.band_of(10); ok = False
    except SystemExit:
        ok = True
    check('a level outside the built bands is refused (band 2 comes after band 1 is calibrated)', ok)

    # ---- the verdict: wins at every gear, depends on gear, or a tie
    v = os.path.join(tmp, 'v', 'band_01'); os.makedirs(v)
    for cls in B.CLASSES:
        keys = [x[0] for x in B.WAYS[1][cls]]
        for L in range(1, 10):
            res = {}
            for i, key in enumerate(keys):
                for g in B.GEAR:
                    for n in (1, 3):
                        base = 20.0 + i * 5                                   # the first way wins by default
                        if cls == 'SHAMAN' and n == 1 and g == 'good' and i == 1: base = 10.0   # gear changes it
                        if cls == 'MAGE' and n == 3: base = 20.0 + i * 0.1     # under tie_pct
                        res['%s|%s|%d' % (key, g, n)] = {'per_mob': base}
            json.dump(res, open(os.path.join(v, '%s_%02d.json' % (cls, L)), 'w'))
    V = B.verdict(os.path.dirname(v), 1)
    check('verdict: a way that wins at every gear level wins', V['WARRIOR']['1']['kind'] == 'wins' and V['WARRIOR']['1']['winner'] == 'hs', V['WARRIOR']['1']['kind'])
    check('verdict: a winner that changes with gear says "depends on gear"', V['SHAMAN']['1']['kind'] == 'depends on gear')
    lines = B.plain('SHAMAN', 1, V['SHAMAN'])
    check('one gear level differs: the common winner once, then only that gear level',
          lines[0] == 'one enemy: Rockbiter Weapon, Lightning Shield and melee, except with a good weapon: melee and Earth Shock when ready', lines)
    wl = B.plain('WARRIOR', 1, V['WARRIOR'])
    check('the same winner at every gear level is said once, "at every gear level"',
          wl[0] == 'one enemy: melee and Heroic Strike when you have the rage at every gear level' and wl[0].count('Heroic') == 1, wl)
    three = {'1': {'kind': 'depends on gear', 'by_gear': {'weak': {'winner': 'hs'}, 'typical': {'winner': 'rend'}, 'good': {'winner': None}}}}
    check('all three gear levels differ: each is named', B.plain('WARRIOR', 1, three)[0].startswith('one enemy: it depends on your weapon: with a weak weapon'))
    two_tie = {'1': {'kind': 'depends on gear', 'by_gear': {'weak': {'winner': None}, 'typical': {'winner': None}, 'good': {'winner': 'tc'}}}}
    check('mostly no clear winner, one gear level with one', B.plain('WARRIOR', 1, two_tie)[0]
          == 'one enemy: no clear winner, except with a good weapon: Thunder Clap with several enemies, Rend, Heroic Strike')
    check('verdict: closer than tie_pct is no clear winner', V['MAGE']['3']['kind'] == 'tie' and 'no clear winner' in B.plain('MAGE', 1, V['MAGE'])[1])
    check('verdict: uncalibrated without a calib file (no sim step, D-025 point 3)', not any(V[c]['calibrated'] for c in B.CLASSES))
    cal = {'1': {'shared': {'travel_s': 12}, 'classes': {'WARRIOR': {'dmg_mult': 1, 'calibrated': True}}}}
    check('verdict: calibrated only for the class the fit passed', B.verdict(os.path.dirname(v), 1, cal)['WARRIOR']['calibrated']
          and not B.verdict(os.path.dirname(v), 1, cal)['ROGUE']['calibrated'])

    # ---- calibration: the SavedVariables reader and the fit
    sv = '''
ClassIntelCheckDB = {
["leveling"] = {
["schema"] = 2,
["byClass"] = {
["MAGE"] = {
["byLevel"] = {
["4"] = { ["fights"] = 20, ["fightSec"] = 300.5, ["rests"] = 5, ["restSec"] = 60, ["deaths"] = 1, ["travels"] = 10, ["travelSec"] = 150, ["hpFights"] = 18, ["hpLost"] = 540, },
["12"] = { ["fights"] = 3, ["fightSec"] = 40, },
},
},
},
},
["name"] = "a \\"quoted\\" string", -- a comment
}
'''
    p = os.path.join(tmp, 'ClassIntelCheck.lua'); open(p, 'w').write(sv)
    t = B.parse_sv(sv)
    check('the SavedVariables reader reads nested tables, strings and numbers', t['ClassIntelCheckDB']['name'] == 'a "quoted" string'
          and t['ClassIntelCheckDB']['leveling']['schema'] == 2)
    rows = B.e19_rows(p, 'MAGE', 1)
    check('E-19 rows: per class, inside the band only (level 12 is band 2)', list(rows) == [4], rows)
    check('E-19 rows: seconds a fight, rest seconds a fight (as the model counts them), a trip, deaths a fight', abs(rows[4]['kill'] - 15.025) < 1e-9 and rows[4]['rest'] == 3 and rows[4]['rests'] == 5
          and rows[4]['travel'] == 15 and rows[4]['deaths'] == 0.05 and rows[4]['hp_lost'] == 30 and rows[4]['hp_fights'] == 18, rows[4])
    check('E-19 rows: none for a class with no data', B.e19_rows(p, 'ROGUE', 1) == {})
    # invented E-19 data from known settings: shared enemy damage x1.5 and drinking x0.6; Mage damage x0.6, Warrior x1.3
    truth = dict(B.PH, mob_dps_mult=1.5, drink_mult=0.6, eat_mult=0.6, travel_s=20.0)
    def obs_for(cls, key, g, levels=(3, 5, 7), fights=20):
        out = {}
        for L in levels:
            m = B.model_at(D, cls, L, key, dict(truth, dmg_mult=g), None)
            out[L] = {'kill': m['kill'], 'rest': m['rest'], 'rests': fights // 2, 'travel': 20.0, 'deaths': 0, 'fights': fights, 'tough': 0,
                      'hp_lost': m['hp_lost'], 'hp_fights': fights}
        return out
    obs = {'MAGE': obs_for('MAGE', 'fireball', 0.6), 'WARRIOR': obs_for('WARRIOR', 'hs', 1.3)}
    fr = B.fit_band(D, 1, obs)
    sh = fr['shared']
    check('shared: travel time from every class\'s trips', abs(sh['travel_s'] - 20.0) < 1e-9, sh)
    check('shared: drinking fitted from the classes with mana', 0.4 <= sh['drink_mult'] <= 0.9, sh)
    check('shared: enemy damage fitted from the health both classes lost', 1.15 <= sh['mob_dps_mult'] <= 1.9, sh)
    check('per class: each class\'s own damage', 0.45 <= fr['classes']['MAGE']['dmg_mult'] <= 0.8 and 1.0 <= fr['classes']['WARRIOR']['dmg_mult'] <= 1.7, fr['classes'])
    check('per class: the way the character was played', fr['classes']['MAGE']['way'] == 'fireball', fr['classes']['MAGE'])
    check('a class that was not played gets the shared settings, and is reported as short of data',
          'ROGUE' not in fr['classes'] and not fr['needs']['class']['ROGUE']['ok'] and fr['needs']['class']['ROGUE']['have'] == 0)
    P_r, cal_r = B.params_for({'1': fr}, 1, 'ROGUE')
    check('...so a later band can run every class with the shared settings, uncalibrated where unplayed',
          abs(P_r['mob_dps_mult'] - sh['mob_dps_mult']) < 1e-9 and P_r['dmg_mult'] == 1.0 and not cal_r)
    check('the report gives fights had and needed for each shared setting', all(set(fr['needs'][k]) >= {'have', 'need', 'ok'}
          for k in ('travel_s', 'mob_dps_mult', 'drink_mult', 'eat_mult')), fr['needs'])
    check('Mage and Warrior at 60 fights each: every shared setting and both classes are calibrated',
          all(fr['shared_ok'].values()) and fr['classes']['MAGE']['calibrated'] and fr['classes']['WARRIOR']['calibrated'], (fr['needs'], fr['classes']))
    only_mage = B.fit_band(D, 1, {'MAGE': obs['MAGE']})
    check('no Warrior or Rogue rests: food is taken as fast as drink, and said so',
          only_mage['needs']['eat_mult'].get('tied_to_drink') and only_mage['shared']['eat_mult'] == only_mage['shared']['drink_mult'] != 1.0,
          only_mage['shared'])
    lines = B.needs_lines(only_mage)
    check('the report lists the classes still short of data', 'still short:' in lines[-1] and 'ROGUE 0' in lines[-1] and 'MAGE' not in lines[-1], lines[-1])
    check('a class runs with its own fitted damage', B.params_for({'1': fr}, 1, 'MAGE')[0]['dmg_mult'] == fr['classes']['MAGE']['dmg_mult'])
    no_trips = {c: {L: dict(o, travel=None, fights=40) for L, o in r.items()} for c, r in obs.items()}
    nt = B.fit_band(D, 1, no_trips)
    check('enough fights but a shared setting short (no trips): no class is calibrated',
          not nt['shared_ok']['travel_s'] and not any(c['calibrated'] for c in nt['classes'].values()), nt['shared_ok'])
    k = B.Kit(D, 'WARRIOR', 6, P=dict(B.PH, mob_dps_mult=2.0))
    slow_food = B.series(k, B.w_warrior_hs, 1, random.Random(3))['rest']
    k2 = B.Kit(D, 'WARRIOR', 6, P=dict(B.PH, mob_dps_mult=2.0, eat_mult=3.0))
    check('the food rate sets a Warrior\'s rest', B.series(k2, B.w_warrior_hs, 1, random.Random(3))['rest'] < slow_food and slow_food > 0, slow_food)
    few = B.fit_band(D, 1, {'MAGE': {L: dict(o, fights=2, rests=1, hp_fights=2) for L, o in obs['MAGE'].items()}})
    check('too few fights is never calibrated', not few['classes']['MAGE']['calibrated'] and not all(few['shared_ok'].values())
          and not few['needs']['class']['MAGE']['ok'])

    # ---- the add-on side: nothing is exported until a band is calibrated
    play = ''.join(open(os.path.join(ROOT, 'ClassIntel', 'Data', f), encoding='utf-8').read()
                   for f in os.listdir(os.path.join(ROOT, 'ClassIntel', 'Data')) if f.endswith('Play.lua'))
    check('no add-on step comes from the band model yet (no band is calibrated)', 'bandsim' not in play)

    # ---- run_band.ps1 under Windows PowerShell 5.1 rules (the D-016 bugs)
    ps = open(os.path.join(ROOT, 'tools', 'levelsim', 'run_band.ps1'), encoding='utf-8').read()
    code = '\n'.join(l for l in ps.splitlines() if not l.lstrip().startswith('#'))
    check('ps1: "Continue", never "Stop"; steps fail on $LASTEXITCODE',
          not re.search(r'"Stop"', code) and '"Continue"' in code and '$LASTEXITCODE' in code)
    check('ps1: one writer (Stopwatch and one Add-Content), no Measure-Command or Out-File',
          'Diagnostics.Stopwatch' in code and code.count('Add-Content') == 1 and 'Measure-Command' not in code and 'Out-File' not in code)
    check('ps1: the window stays open at the end', 'Read-Host' in code.splitlines()[-1])
    check('ps1: no PowerShell 7-only syntax (&&, ||, ??, ?.)', not re.search(r'&&|\|\||\?\?|\?\.', code))
    check('ps1: -Band, -Workers (cores - 2), -Resume, -Out, -E19',
          all(x in code for x in ('[int]$Band', 'ProcessorCount - 2', '[switch]$Resume', '[string]$Out', '[string]$E19')))
    sh = open(os.path.join(ROOT, 'tools', 'levelsim', 'run_band.sh'), encoding='utf-8').read()
    check('sh: the same steps as the ps1', all(x in sh for x in ('selftest', 'fit --band', 'run --band', 'verdict --band', '--resume')))
finally:
    shutil.rmtree(tmp, ignore_errors=True)

print('%d failed' % len(FAILS) if FAILS else 'all bandsim checks pass')
sys.exit(1 if FAILS else 0)
