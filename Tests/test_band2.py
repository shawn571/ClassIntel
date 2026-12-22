#!/usr/bin/env python3
"""ClassIntel / Tests / test_band2.py: band 2 of the leveling model (levels 10-19), the talent search, and the D-029
imbue sweep and guide thresholds. Run: python3 -I Tests/test_band2.py

No WoWSims file is needed: everything runs on the built-in invented data (--wowsims :tiny).
"""
import json, os, random, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIM = os.path.join(ROOT, 'tools', 'levelsim', 'bandsim.py')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import bandsim as B   # noqa: E402
import band2 as X     # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

def run(args, env=None):
    e = dict(os.environ); e.pop('BANDSIM_TEST_CRASH', None); e.update(env or {})
    return subprocess.run([sys.executable, '-I', SIM] + args, capture_output=True, text=True, env=e)

D = B.tiny_data()
P = dict(B.PH, iterations=2, pulls=4)
# the d030 changes switched off (the enemies' side of the fight as it was in d029)
OLD = {'hit_table': 'd029', 'heal_cast': False, 'use_cc': False, 'arrive_gap_s': 0.0, 'potions': False,
       'hp_per_sta': 10, 'agi_armor': False, 'weapon_spread': 0.0,   # d035: no weapon damage range before D-035
       'armor': {'WARRIOR': 30, 'PALADIN': 30, 'ROGUE': 20, 'HUNTER': 20, 'MAGE': 10, 'WARLOCK': 10, 'PRIEST': 10, 'DRUID': 20, 'SHAMAN': 20}}   # d034: the old armor                                   # d033: the d028 scores had Classic's 10 health per Stamina

# ---- band 1 is unchanged by band 2 (values from the d028 code, before band 2), except the Warrior's Heroic Strike fix
GOLD = {'PALADIN|seal|1': 29.375872, 'PALADIN|seal|3': 723.45, 'PALADIN|judge|1': 18.2, 'PALADIN|judge|3': 61.201585, 'PALADIN|strike|1': 17.275, 'PALADIN|strike|3': 20.747125, 'ROGUE|evis5|1': 15.725, 'ROGUE|evis5|3': 18.833002, 'ROGUE|evis3|1': 15.5, 'ROGUE|evis3|3': 30.513498, 'HUNTER|auto|1': 18.95, 'HUNTER|auto|3': 40.041499, 'HUNTER|arcane|1': 16.2625, 'HUNTER|arcane|3': 18.843139, 'HUNTER|sting|1': 15.1, 'HUNTER|sting|3': 26.60096, 'HUNTER|kite|1': 17.7, 'HUNTER|kite|3': 17.001707, 'MAGE|fireball|1': 16.9, 'MAGE|fireball|3': 15.170318, 'MAGE|frostbolt|1': 17.1, 'MAGE|frostbolt|3': 13.612998, 'MAGE|bolt_wand|1': 35.824665, 'MAGE|bolt_wand|3': 734.8, 'MAGE|blast|1': 18.3, 'MAGE|blast|3': 783.6, 'WARLOCK|bolt|1': 15.1125, 'WARLOCK|bolt|3': 8.193643, 'WARLOCK|dots_wand|1': 17.325, 'WARLOCK|dots_wand|3': 24.585407, 'WARLOCK|dots_bolt|1': 17.3, 'WARLOCK|dots_bolt|3': 15.403127, 'PRIEST|smite|1': 18.7, 'PRIEST|smite|3': 12.726213, 'PRIEST|pain_wand|1': 35.5125, 'PRIEST|pain_wand|3': 755.6, 'PRIEST|smite_pain|1': 20.05, 'PRIEST|smite_pain|3': 16.182772, 'DRUID|wrath|1': 16.7, 'DRUID|wrath|3': 14.275663, 'DRUID|moon|1': 20.844466, 'DRUID|moon|3': 20.551909, 'DRUID|wrath_melee|1': 18.1, 'DRUID|wrath_melee|3': 750.2, 'DRUID|thorns_melee|1': 34.008859, 'DRUID|thorns_melee|3': 729.6, 'SHAMAN|melee|1': 28.22784, 'SHAMAN|melee|3': 722.9, 'SHAMAN|shock|1': 18.95, 'SHAMAN|shock|3': 64.93569, }
# D-035: the Shaman "Bolt to pull" way never cast Lightning Bolt before D-035 ("first cast" was used up by the buffs), so
# its d028 values were the bug's (22.14534 and 61.499881). They are left out here, and the right behaviour is a known-answer
# test in Tests/test_d035.py (one Lightning Bolt a fight). Every other class and way still matches d028 exactly.
got = {}
for cls in B.CLASSES:
    if cls == 'WARRIOR': continue
    for w in B.WAYS[1][cls]:
        if (cls, w[0]) == ('SHAMAN', 'bolt'): continue
        for e in (1, 3):
            got['%s|%s|%d' % (cls, w[0], e)] = round(B.score(D, cls, 6, w[0], 'typical', e, P=dict(P, **OLD))['per_mob'], 6)
diff = {k: (GOLD[k], got.get(k)) for k in GOLD if abs(GOLD[k] - got.get(k, -1)) > 1e-6}
check('with the d030 changes switched off, band 1 scores of every class but the Warrior are the d028 ones', not diff and len(got) == len(GOLD), diff)
check('a build with no points has no talent effects (band 1 runs on the neutral hooks)', B.Kit(D, 'MAGE', 6).fx is B.NOFX)

# ---- Heroic Strike is paid once, when the swing lands (it was paid twice: at the queue and at the swing)
k = B.Kit(D, 'WARRIOR', 6)
f = B.Fight(k, 1, random.Random(1), k.max_hp, 0); f.res = f.cost('Heroic Strike') + 1
B.use(f, 'Heroic Strike')
check('queueing Heroic Strike costs nothing yet', abs(f.res - (f.cost('Heroic Strike') + 1)) < 1e-9 and f.queued == 'Heroic Strike', f.res)
low = []
def w_hs(ff):
    low.append(ff.res)
    return 'Heroic Strike' if ff.ready('Heroic Strike') and ff.queued is None else None
for seed in range(6): B.fight(k, w_hs, 1, random.Random(seed), k.max_hp, 0)
check('a fight with Heroic Strike never takes rage below zero', min(low) >= -1e-9, min(low))

# ---- talent effects (invented Improved Rend / Deflection / Tactical Mastery rows, as WoWSims writes them)
L = 12
k0 = B.Kit(D, 'WARRIOR', L)
k1 = B.Kit(D, 'WARRIOR', L, P=dict(B.PH, talents={'Improved Rend': 1}))
f0 = B.Fight(k0, 1, random.Random(1), k0.max_hp, 0); f1 = B.Fight(k1, 1, random.Random(1), k1.max_hp, 0)
B.land(f0, 'Rend'); B.land(f1, 'Rend')
t0 = f0.dots[('Rend', 0, 'tick')][0]; t1 = f1.dots[('Rend', 0, 'tick')][0]
check('Improved Rend 1 adds its curve value (12%) to Rend ticks, matched by class flags', abs(t1 / t0 - 1.12) < 1e-9, (t0, t1))
k2 = B.Kit(D, 'WARRIOR', L, P=dict(B.PH, talents={'Deflection': 2}))
check('Deflection 2 adds 2% parry (base points x rank, no curve)', abs(k2.fx.parry - 2.0) < 1e-9, k2.fx.parry)
k3 = B.Kit(D, 'WARRIOR', 15, P=dict(B.PH, talents={'Deflection': 5, 'Tactical Mastery': 1}))
whys = [w for _, _, w in k3.fx.unmodelled]
check('a scripted talent (A_DUMMY) is listed as not modelled, with its reason', whys and 'A_DUMMY' in whys[0], whys)
s_none = X.score_way(D, 'WARRIOR', L, B.WAYS[2]['WARRIOR'][1], 'typical', 1, None, dict(P, talents={'Improved Rend': 1}), 1)
s_none = X.score_way(D, 'WARRIOR', 15, B.WAYS[2]['WARRIOR'][1], 'typical', 1, None, dict(P, talents={'Deflection': 5}), 1)
s_tm = X.score_way(D, 'WARRIOR', 15, B.WAYS[2]['WARRIOR'][1], 'typical', 1, None, dict(P, talents={'Deflection': 5, 'Tactical Mastery': 1}), 1)
check('a talent with no modelled effect scores exactly the same (same random draws)', s_none == s_tm, (s_none['per_mob'], s_tm['per_mob']))
s_def = X.score_way(D, 'WARRIOR', L, B.WAYS[2]['WARRIOR'][0], 'typical', 3, None, dict(P, talents={'Deflection': 3}), 1)
s_plain = X.score_way(D, 'WARRIOR', L, B.WAYS[2]['WARRIOR'][0], 'typical', 3, None, dict(P, talents={'Improved Rend': 3}), 1)
check('parry lowers the health lost a pull (through the mobs\' swings only)', s_def['hp_lost'] < s_plain['hp_lost'] * 1.0 + 1e-9, (s_def['hp_lost'], s_plain['hp_lost']))
try:
    B.Kit(D, 'WARRIOR', 11, P=dict(B.PH, talents={'Tactical Mastery': 1})); ok = False
except ValueError: ok = True
check('a tier 2 talent is refused before 5 points are in its tree', ok)

# ---- the search's candidates: one point a level, tiers by points
c10 = X.expand(D, 'WARRIOR', 1, {}, 10)
check('level 10 offers only tier 1 talents, rank 1', sorted(build for b in c10 for build in b) == ['Deflection', 'Improved Rend'], c10)
b5 = {'Deflection': 5}
c15 = X.expand(D, 'WARRIOR', 1, b5, 15)
check('5 points in the tree open tier 2 (Tactical Mastery) at level 15', any('Tactical Mastery' in b for b in c15), c15)
check('no talent goes past its max rank', not any(b.get('Deflection', 0) > 5 for b in c15))

# ---- Sunder Armor, per target
k = B.Kit(D, 'WARRIOR', 12)
f = B.Fight(k, 2, random.Random(1), k.max_hp, 0)
before = f.mob_arm(0)
B.land(f, 'Sunder Armor'); B.land(f, 'Sunder Armor')
check('two Sunder Armors lower the first target\'s armor by 2 x 90', f.sunders.get(0) == 2 and f.mob_arm(0) < before, (f.sunders, before, f.mob_arm(0)))
check('Sunder Armor on one target leaves the other\'s armor as it was', f.mob_arm(1) == before)
check('Sunder stacks stop at 5', [B.land(f, 'Sunder Armor') for _ in range(6)] and f.sunders[0] == 5)
f = B.Fight(k, 2, random.Random(1), k.max_hp, 0); f.mobs[0] = 0
B.land(f, 'Sunder Armor')
check('once the first target is dead, Sunder goes on the next one', f.sunders.get(1) == 1 and not f.sunders.get(0), f.sunders)
check('a talent\'s class flags apply only within the same spell family', X.matches((4, [1, 0, 0, 0]), (4, [1, 0, 0, 0])) and not X.matches((4, [1, 0, 0, 0]), (8, [1, 0, 0, 0])) and not X.matches((4, [1, 0, 0, 0]), (4, [2, 0, 0, 0])))

# ---- the pet holds the mobs, and they turn on you when it dies
P_pet = X.way_P('HUNTER', 12, ('pet_auto', '', B.w_hunter_auto, 'pet'), dict(P), D=D)
k = B.Kit(D, 'HUNTER', 12, P=P_pet)
f = B.Fight(k, 1, random.Random(1), k.max_hp, 0, keep={'pet_hp': P_pet['pet']['hp']})
check('with a pet the mob does not reach you', not f.melee and f.reach > 1e6)
t, hp, _, died, keep = B.fight(k, B.w_hunter_auto, 1, random.Random(2), k.max_hp, 0, keep={'pet_hp': P_pet['pet']['hp']})
check('a fight with the pet up costs you no health while it lives', keep['pet_dead'] or abs(hp - k.max_hp) < 1e-9, (hp, k.max_hp, keep))
t, hp, _, died, keep = B.fight(k, B.w_hunter_auto, 1, random.Random(2), k.max_hp, 0, keep={'pet_hp': 1.0})
check('when the pet dies the mobs turn on you', keep['pet_dead'] == 1 and hp < k.max_hp, (hp, keep))
r1 = X.score_way(D, 'HUNTER', 12, ('pet_auto', '', B.w_hunter_auto, 'pet'), 'typical', 1, None, P, 1)
check('the pet way runs and scores', r1['per_mob'] > 0, r1)

# ---- Bear Form
k = B.Kit(D, 'DRUID', 12)
f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana)
B.land(f, 'Bear Form')
check('Bear Form: rage, a 2.5 s swing, more armor and health (rows 5487 and 1178)',
      f.form == 'bear' and f.buffs['form_speed'] == 2.5 and f.buffs['form_arm'] > k.my_arm and f.max_hp > k.max_hp, f.buffs)
f.rage = 20
check('Maul is paid with rage in Bear Form', f.cost_ok('Maul') and f.rage_paid('Maul'))
r = X.score_way(D, 'DRUID', 12, B.WAYS[2]['DRUID'][-2], 'typical', 1, None, P, 1)
check('the Bear Form way runs and scores', r['per_mob'] > 0 and r['kill'] > 0, r)

# ---- imbues
check('Elemental Weapons rank by level: 0 at 19, 1 at 20, 3 from 22', [X.ew_rank(L) for L in (19, 20, 22, 30)] == [0, 1, 3, 3])
fl = X.filler_build(dict(D, talent_rows={'SHAMAN': {'Elemental Weapons': {'tree': 2, 'tier': 3, 'max': 3, 'id': 1},
                                                    'A': {'tree': 2, 'tier': 1, 'max': 5, 'id': 2}, 'B': {'tree': 2, 'tier': 2, 'max': 5, 'id': 3}}}), 21, 2)
check('the sweep\'s filler build holds Elemental Weapons and fills the points below it', fl == {'Elemental Weapons': 2, 'A': 5, 'B': 5}, fl)
k = B.Kit(D, 'SHAMAN', 12)
f = B.Fight(k, 1, random.Random(1), k.max_hp, k.max_mana); f.buffs['imbue'] = 'ft'; f.buffs['imbue_until'] = 99
f.mobs = [1e9]; before = f.mobs[0]
for _ in range(20): X.on_swing_imbue(f, 10.0)
k.speed = 3.6; f.mobs = [1e9]; slow = 0.0
for _ in range(20): X.on_swing_imbue(f, 10.0)
slow = 1e9 - f.mobs[0]
k.speed = 1.8; f.mobs = [1e9]
for _ in range(20): X.on_swing_imbue(f, 10.0)
fast = 1e9 - f.mobs[0]
check('Flametongue adds fire damage on a main-hand hit', fast > 0)
check('Flametongue: a hit with a 3.6 s weapon adds about twice what a 1.8 s one adds (perSwing x speed / 100)', 1.6 < slow / fast < 2.4, (slow, fast))
check('Windfury and Frostbrand are offered only from their learn levels', X.imbues_at(D, 12) == ['Rockbiter Weapon', 'Flametongue Weapon'], X.imbues_at(D, 12))
# Windfury's 1.5 s wait and Frostbrand's procs a minute scaled by weapon speed (stubbed rows: counts only)
_ir = X.imbue_rows
X.imbue_rows = lambda D_, n, L: ({'id': 1}, [999999])
try:
    k = B.Kit(D, 'SHAMAN', 12)
    f = B.Fight(k, 1, random.Random(3), k.max_hp, k.max_mana); f.mobs = [1e12]
    n = [0]; f.hit = lambda *a, **kw: n.__setitem__(0, n[0] + 1)
    Dsave = dict(D); D['wf_chance'] = 100.0
    f.buffs['imbue'] = 'wf'; f.buffs['imbue_until'] = 99
    X.on_swing_imbue(f, 10.0); first = n[0]
    X.on_swing_imbue(f, 10.0); again = n[0] - first
    f.t = 2.0; X.on_swing_imbue(f, 10.0); later = n[0] - first - again
    check('Windfury: two extra hits, then none within its 1.5 s wait, then two again', (first, again, later) == (2, 0, 2), (first, again, later))
    f.buffs['imbue'] = 'fb'; D['fb_ppm'] = 9.0
    cnt = {}
    for sp in (1.8, 3.6):
        k.speed = sp; n[0] = 0; f.rng = random.Random(5)
        for _ in range(4000): X.on_swing_imbue(f, 10.0)
        cnt[sp] = n[0]
    check('Frostbrand: a 3.6 s weapon procs about twice as often a swing as a 1.8 s one (procs a minute)', 1.7 < cnt[3.6] / max(1, cnt[1.8]) < 2.3, cnt)
    D.clear(); D.update(Dsave)
finally:
    X.imbue_rows = _ir

# rescore: the search's best is robust only if it wins (or ties) at every grid point
_bs = X.build_score
X.build_score = lambda D_, c, L, b, e, P_, ls, sd, gear=None, travel=None: (10.0 if b.get('x') else (9.0 if gear == 'poor' else 10.0),)
try:
    rs = X.rescore(D, 'WARRIOR', '1', [{'x': 1}, {'y': 1}], {}, None, 1)
    check('rescore: a finalist beaten at one gear point is not robust', rs['robust'] is False and len(rs['points']) == len(B.GEAR) * len(B.TRAVEL), rs['robust'])
    X.build_score = lambda D_, c, L, b, e, P_, ls, sd, gear=None, travel=None: (10.0,)
    check('rescore: a tie everywhere is robust', X.rescore(D, 'WARRIOR', '1', [{'x': 1}, {'y': 1}], {}, None, 1)['robust'] is True)
finally:
    X.build_score = _bs

for w in B.WAYS[2]['SHAMAN'][:6]:
    check('Shaman way %s carries its weapon speed' % w[0], isinstance(w[3], dict) and w[3]['melee_speed'] in X.SPEEDS.values())

check('Furor, modelled by hand in Bear Form, is not listed as having no effect', 'Furor' not in X.filler(D, 'DRUID', {'Furor': 1}) and ('DRUID', 'Furor') in X.HAND_MODELLED)
# ---- crossovers and claims (synthetic sweep rows)
res = {(12, '2h', False, 1, sp, n, 'typical'): {'per_mob': v, 'kill': v} for sp, d in {1.5: {'Rockbiter Weapon': 10.0, 'Flametongue Weapon': 10.1}, 1.6: {'Rockbiter Weapon': 10.0, 'Flametongue Weapon': 12.0}}.items() for n, v in d.items()}
rep = X.sweep_report(res)
check('the sweep summary calls speeds within the tie margin a tie, even at the first speed', 'tie 1.5-1.5, Rockbiter 1.6-1.6' in rep[0], rep)
a_ = X.sweep_cell((':tiny', None, 12, '2h', False, 1, 2.6, 'Rockbiter Weapon', 'typical', 1, {'iterations': 1, 'pulls': 2}))[1]
b_ = X.sweep_cell((':tiny', None, 12, '2h', False, 1, 2.6, 'Rockbiter Weapon', 'typical', 1, {'iterations': 1, 'pulls': 2}))[1]
check('a sweep cell is repeatable (same draws)', a_ == b_)
import inspect
check('the sweep opens one worker pool for the whole run, not one a chunk', inspect.getsource(X.cmd_sweep).count('ProcessPoolExecutor(') == 1 and 'for i in range' in inspect.getsource(X.cmd_sweep).split('ProcessPoolExecutor(')[1])
check('every imbue in the sweep shares one seed key (common random numbers)', "w = ('imbue sweep', name" in inspect.getsource(X.sweep_cell))
rows = {1.5: {'A': 10.0, 'B': 12.0}, 2.0: {'A': 10.0, 'B': 10.1}, 2.5: {'A': 12.0, 'B': 10.0}, 3.0: {'A': 13.0, 'B': 10.0}}
check('a swap is reported between the last clear lead and the first clear lead of the other', X.crossovers(rows, 'A', 'B') == [(1.5, 2.5)], X.crossovers(rows, 'A', 'B'))
check('speeds within the tie margin are no swap', X.crossovers({1.5: {'A': 10.0, 'B': 10.1}, 2.0: {'A': 10.1, 'B': 10.0}}, 'A', 'B') == [])
res = {}
for sp in [round(1.5 + 0.1 * i, 1) for i in range(24)]:
    for e in (1, 3):
        res[(30, '2h', True, e, sp, 'Rockbiter Weapon', 'typical')] = {'per_mob': 10.0 if sp >= 2.9 else 14.0, 'kill': 5}
        res[(30, '2h', True, e, sp, 'Windfury Weapon', 'typical')] = {'per_mob': 12.0, 'kill': 5}
v = dict((c[2], x[2]) for c, x in zip(X.CLAIMS, X.claim_verdicts(res)))
check('claim "Rockbiter beats Windfury at 2.9 and above" agrees on rows built that way', v['rb_beats_wf_29'] == 'agrees', v)
check('claim "Rockbiter before 30, Windfury from 30" disagrees when Rockbiter wins at 30 and above 2.9', v['rb_until_30_then_wf'].startswith('depends'), v)

# ---- guide views and exports
for cls in B.CLASSES:
    keys = [w[0] for w in B.WAYS[2][cls]]
    gv = B.GUIDE_VIEW[2][cls]
    check('%s: the band 2 guide view names a band 2 way' % cls, all(gv[s][0] in keys for s in gv), gv)
    check('%s: every band 2 way has the spells a shown step needs' % cls, all(k_ in B.WAY_SPELLS for k_ in keys), [k_ for k_ in keys if k_ not in B.WAY_SPELLS])
lua = B.export_lua({1: [('MAGE', '1', 'show', 'frostbolt', 'frostbolt', 'n')], 2: [('PRIEST', '1', 'show', 'mind_blast', 'mind_blast', 'n')]}, 'abc1234')
check('the export writes every band given into the one file', 'BANDSIM[1]' in lua and 'BANDSIM[2]' in lua and 'Mind Blast' in lua, lua)

# ---- the search: a crash mid-run, then --resume, gives the unbroken result; another model version is refused
tmp = tempfile.mkdtemp()
try:
    SR = ['search', '--wowsims', ':tiny', '--classes', 'WARRIOR', '--workers', '1', '--normal-priority', '--iterations', '1', '--pulls', '3', '--beam', '4']
    a = os.path.join(tmp, 'a'); b = os.path.join(tmp, 'b')
    r = run(SR + ['--out', a])
    check('an unbroken search runs every tree and situation', r.returncode == 0, r.stderr[-400:])
    r = run(SR + ['--out', b], env={'BANDSIM_TEST_CRASH': 'search:WARRIOR:13'})
    check('a crash stops the search mid-way', r.returncode != 0)
    r = run(SR + ['--out', b, '--resume'])
    pa = X.search_path(a, 'WARRIOR', 1, '1'); pb = X.search_path(b, 'WARRIOR', 1, '1')
    same = os.path.exists(pb) and json.load(open(pa))['beam'] == json.load(open(pb))['beam']
    check('--resume after the crash ends with the same builds as the unbroken search', r.returncode == 0 and same, r.stderr[-300:])
    r = run(SR + ['--out', a])
    check('a second search into finished results is refused without --resume', r.returncode != 0 and '--resume' in (r.stderr + r.stdout))
    st = json.load(open(pa)); st['model'] = 'old-1'; st['level'] = 12; json.dump(st, open(pa, 'w'))
    r = run(SR + ['--out', a, '--resume'])
    check('a search state saved by another model version is not resumed', r.returncode != 0 and 'not resumed' in (r.stderr + r.stdout), r.stderr[-300:])
    st = json.load(open(pb))
    check('every kept build is legal at 19 and spends 10 points', all(B.build_ok(D, 'WARRIOR', x[0], 19) and sum(x[0].values()) == 10 for x in st['beam']), st['beam'][:2])
    check('each kept build carries the order its points were bought in', all(len(x[3]) == 10 for x in st['beam']))
    check('the finalists are rescored over every gear x travel point', len(st['rescore']['points']) == len(B.GEAR) * len(B.TRAVEL))
    hist = sum(h['candidates'] for h in st['history'])
    X.SEARCH['beam'], keep_b = 4, X.SEARCH['beam']
    counted = sum(1 for _ in [0]) and X.count_candidates(D, ['WARRIOR']); X.SEARCH['beam'] = keep_b
    real = sum(sum(h['candidates'] for h in json.load(open(X.search_path(b, 'WARRIOR', t, '1')))['history']) for t in (1, 2, 3))
    check('the estimate counts the candidates the search really scores (within 25%)', abs(counted - real) <= 0.25 * real, (counted, real))
    r = run(['report', '--wowsims', ':tiny', '--out', b])
    check('the report runs on saved search results and names the guide comparison', r.returncode == 0 and 'against the guides' in r.stdout, r.stderr[-300:])
    # sweep on invented data: runs, saves, resumes, and is refused into finished results without --resume
    SW = ['sweep', '--wowsims', ':tiny', '--levels', '10', '--workers', '1', '--normal-priority', '--iterations', '1', '--pulls', '2']
    r = run(SW + ['--out', b])
    check('the imbue sweep runs and judges the guide claims', r.returncode == 0 and 'guide claims' in r.stdout, r.stderr[-300:])
    r = run(SW + ['--out', b])
    check('a second sweep into saved results is refused without --resume', r.returncode != 0)
    r = run(SW + ['--out', b, '--resume'])
    check('--resume goes on from the saved sweep (nothing left to run)', r.returncode == 0 and '0 scores to run' in r.stdout, r.stdout[-300:])
    r = run(['thresholds', '--wowsims', ':tiny', '--out', b, '--normal-priority', '--iterations', '1', '--pulls', '2'])
    check('the threshold checks run', r.returncode == 0 and 'thresholds done' in r.stdout, r.stderr[-300:])
finally:
    shutil.rmtree(tmp, ignore_errors=True)

# ---- run scripts: -All runs every built band, with the band 2 parts
ps = open(os.path.join(ROOT, 'tools', 'levelsim', 'run_band.ps1'), encoding='utf-8').read()
sh = open(os.path.join(ROOT, 'tools', 'levelsim', 'run_band.sh'), encoding='utf-8').read()
check('ps1: -All runs bands 1 and 2 in order', '[switch]$All' in ps and '@(1, 2)' in ps)
check('ps1 and sh: the search, report, sweep and thresholds steps', all(('bandsim.py ' + x) in ps and ('$PY ' + x) in sh for x in ('search', 'report', 'sweep', 'thresholds')) and 'PY="python3 -I tools/levelsim/bandsim.py"' in sh)
check('ps1 and sh: --resume reaches the run, the search and the sweep', ps.count('@extra') >= 3 and sh.count('$RESUME') >= 3)
check('sh: --all runs bands 1 and 2', '--all) BANDS="1 2"' in sh)
check('ps1 and sh: step 8 is skipped, said so, when the search did not finish', 'skipped: step 8' in ps and 'skipped: step 8' in sh)

print('%d failed' % len(FAILS) if FAILS else 'all band 2 checks pass')
sys.exit(1 if FAILS else 0)
