#!/usr/bin/env python3
"""ClassIntel leveling sim PROTOTYPE (D-014, Phase 0 "Leveling sim"). Ours, MIT. Not a WoWSims fork.

Runs on the user's PC, not in a Code session (D-014). Python 3.9+, standard library only.

What it is: a small model of a Retribution Paladin killing same-level mobs while leveling, used to measure
(1) seconds per sim and (2) what a talent-order beam search costs, before anyone decides on a WoWSims fork.
Its numbers are NOT advice and never go into the add-on. Every input is labelled:
  sim         read from the user's own WoWSims Forever checkout (MIT, github.com/wowsims/forever): creature
              stats by level (sim/core/base_stats_auto_gen.go), spell ranks with their level, mana cost, base
              points and points per level (sim/paladin/spell_data_auto_gen.go + sim/core/spelldata/
              spells_auto_gen.go), the Retribution talent tree (ui/sim/talents/trees/paladin.json).
  levelstats  --levelstats CSV: class,race,level,str,agi,sta,int,spi (the user's CMaNGOS + Forever racials
              model, D-009 point 7). Not shipped here.
  PLACEHOLDER everything else (weapon by level, crit per Agility below 60, mob hit rate, drink rate, how a
              spell's base points turn into damage). Each is a constant in PH below, to be replaced.

Usage (see ClassIntel_Docs/Leveling_Sim_Phase0.md, "Running it"):
  python levelsim.py rotation --wowsims PATH [--levelstats CSV] [--iterations N]
  python levelsim.py beam --wowsims PATH [--levelstats CSV] [--from 10 --to 30] [--beam 50] [--workers 8]
  python levelsim.py selftest            (no WoWSims needed; built-in tiny data; checks the script runs)
"""
import argparse, csv, json, math, os, random, re, sys, time
from concurrent.futures import ProcessPoolExecutor

# ---------------------------------------------------------------------------------------------- placeholders
PH = {
    'weapon_dps': lambda L: 2.5 + 0.75 * L,        # 2-hand leveling weapon (M5 estimate not built yet)
    'weapon_speed': 3.4,
    'armor': lambda L: 25 * L,
    'crit_per_agi': lambda L: 1 / 20.0,            # percent per Agility (WoWSims keeps only level 60)
    'base_crit': 5.0,                              # percent
    'miss': 5.0, 'mob_dodge': 5.0,                 # percent, same-level mob (D-001: about 5% miss)
    'mob_dps_mult': 1.0,                           # CreatureStatsByLevel AutoAttackDps taken as is
    'player_dodge_parry': 10.0,                    # percent before Deflection
    'base_hp': lambda L: 20 + 14 * L, 'base_mana': lambda L: 30 + 18 * L,
    'drink_per_sec': lambda L: 8 + 2.2 * L, 'eat_per_sec': lambda L: 8 + 2.2 * L,
    'rest_mana_pct': 40, 'rest_hp_pct': 50,
    'death_seconds': 120,                          # run back and wait
    'sor_scale': 0.08, 'judge_scale': 0.9, 'holy_strike_scale': 0.6, 'conse_scale': 0.25,
    'soc_ppm': 7.0, 'soc_weapon': 0.70,
    'gcd': 1.5, 'judgement_cd': 10.0, 'holy_strike_cd': 6.0, 'conse_cd': 8.0,
    'pulls': 12, 'dt': 0.1, 'max_fight': 180.0,
}
PLACEHOLDER_STATS = lambda L: {'str': 22 + 1.6 * L, 'agi': 18 + 0.9 * L, 'sta': 22 + 1.5 * L, 'int': 20 + 1.0 * L, 'spi': 21 + 1.1 * L}

SPELLS = ['SealOfRighteousness', 'SealOfCommand', 'Judgement', 'HolyStrike', 'Consecration', 'HammerOfWrath']

# ---------------------------------------------------------------------------------------------- inputs
def read_wowsims(root):
    gen = open(os.path.join(root, 'sim/core/base_stats_auto_gen.go'), encoding='utf-8').read()
    body = gen.split('var CreatureStatsByLevel', 1)[1].split('\n}', 1)[0]
    mobs = {}
    for m in re.finditer(r'(\d+):\s*\{Health: ([\d.]+), Armor: ([\d.]+), AutoAttackDps: ([\d.]+)', body):
        mobs[int(m.group(1))] = {'hp': float(m.group(2)), 'armor': float(m.group(3)), 'dps': float(m.group(4))}
    ranked = open(os.path.join(root, 'sim/paladin/spell_data_auto_gen.go'), encoding='utf-8').read()
    spells_src = open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), encoding='utf-8').read()
    rows = {}
    for chunk in spells_src.split('\n\t{ID: ')[1:]:
        m = re.match(r'(\d+), Name: "([^"]+)"', chunk)
        if not m: continue
        head = chunk.split('\n', 1)[0]
        sl = re.search(r'SpellLevel: (\d+)', head); cost = re.search(r'Cost: (\d+)', chunk[:4000].split('\n\t{ID:')[0])
        bp = re.search(r'BasePoints: (-?\d+)(?:, PPL: ([\d.]+))?', chunk)
        rows[int(m.group(1))] = {'name': m.group(2), 'level': int(sl.group(1)) if sl else 1, 'cost': int(cost.group(1)) if cost else 0,
                                 'bp': int(bp.group(1)) if bp else 0, 'ppl': float(bp.group(2) or 0) if bp else 0.0}
    ranks = {}
    for key in SPELLS:
        m = re.search(r'\b' + key + r':\s*spelldata\.Ranked\(([\d, ]+)\)', ranked)
        if m:
            ranks[key] = sorted([rows[int(x)] for x in m.group(1).split(',') if int(x) in rows], key=lambda r: r['level'])
    tree = json.load(open(os.path.join(root, 'ui/sim/talents/trees/paladin.json'), encoding='utf-8'))
    ret = next(t for t in tree if t['name'] == 'Retribution')
    return {'mobs': mobs, 'ranks': ranks, 'tree': ret['talents']}

def read_levelstats(path, race='Human'):
    if not path: return None
    out = {}
    with open(path, newline='', encoding='utf-8') as f:
        for r in csv.DictReader(f):
            if r['class'].upper() == 'PALADIN' and r['race'].lower() == race.lower():
                out[int(r['level'])] = {k: float(r[k]) for k in ('str', 'agi', 'sta', 'int', 'spi')}
    return out

TINY = {  # selftest only: invented round numbers, not game data
    'mobs': {L: {'hp': 40 + 72 * L, 'armor': 20 + 59 * L, 'dps': 0.9 + 1.2 * L} for L in range(1, 64)},
    'ranks': {'SealOfRighteousness': [{'level': 1, 'cost': 20, 'bp': 108, 'ppl': 18}], 'Judgement': [{'level': 4, 'cost': 30, 'bp': 0, 'ppl': 0}],
              'HolyStrike': [{'level': 6, 'cost': 25, 'bp': 20, 'ppl': 2}], 'Consecration': [{'level': 20, 'cost': 135, 'bp': 30, 'ppl': 1}],
              'SealOfCommand': [{'level': 20, 'cost': 65, 'bp': 70, 'ppl': 0}], 'HammerOfWrath': [{'level': 44, 'cost': 295, 'bp': 300, 'ppl': 5}]},
    'tree': [{'fieldName': n, 'location': {'rowIdx': r, 'colIdx': 0}, 'maxPoints': m} for n, r, m in
             [('deflection', 0, 5), ('benediction', 0, 5), ('improvedJudgement', 1, 2), ('conviction', 1, 3), ('sealOfCommand', 2, 1),
              ('twohandedWeaponSpecialization', 3, 3), ('vengeance', 4, 3), ('repentance', 4, 1), ('unsealedWrath', 6, 1)]],
}

# ---------------------------------------------------------------------------------------------- the model
MODELLED = {'deflection', 'benediction', 'improvedJudgement', 'conviction', 'sanctifiedJudgement', 'sealOfCommand',
            'twohandedWeaponSpecialization', 'vengeance', 'unsealedWrath'}

def rank_at(ranks, key, L):
    best = None
    for r in ranks.get(key, []):
        if r['level'] <= L: best = r
    return best

def value(r, L):
    return r['bp'] + r['ppl'] * max(0, L - r['level'])

def fight_series(data, stats, L, talents, enemies, rng, uw_build=None):
    """A string of pulls; returns seconds per mob, deaths, and the kill and rest seconds."""
    tal = lambda n: talents.get(n, 0)
    st = stats.get(L) if stats else None
    st = st or PLACEHOLDER_STATS(L)
    mob = data['mobs'][min(L, max(data['mobs']))]
    ap = 2 * st['str'] + 3 * L - 20
    wdps = PH['weapon_dps'](L); speed = PH['weapon_speed']
    crit = PH['base_crit'] + st['agi'] * PH['crit_per_agi'](L) + 2 * tal('conviction')
    hit = (100 - PH['miss'] - PH['mob_dodge']) / 100
    max_hp = PH['base_hp'](L) + 10 * st['sta']; max_mana = PH['base_mana'](L) + 15 * st['int']
    dmg_mult = 1 + 0.02 * tal('twohandedWeaponSpecialization')
    arm = mob['armor'] / (mob['armor'] + 400 + 85 * L)
    my_arm = PH['armor'](L) / (PH['armor'](L) + 400 + 85 * L)
    avoid = (PH['player_dodge_parry'] + tal('deflection')) / 100
    cost_mult = 1 - 0.02 * tal('benediction')
    sor = rank_at(data['ranks'], 'SealOfRighteousness', L)
    soc = rank_at(data['ranks'], 'SealOfCommand', L) if tal('sealOfCommand') else None
    jud = rank_at(data['ranks'], 'Judgement', L); hs = rank_at(data['ranks'], 'HolyStrike', L)
    con = rank_at(data['ranks'], 'Consecration', L) if enemies > 1 else None
    how = rank_at(data['ranks'], 'HammerOfWrath', L)
    uw = tal('unsealedWrath') > 0 and soc is not None if uw_build is None else uw_build
    hp, mana = max_hp, max_mana
    total_t = kill_t = rest_t = 0.0; deaths = 0; mobs_killed = 0
    dt = PH['dt']
    for _ in range(PH['pulls']):
        if mana < max_mana * PH['rest_mana_pct'] / 100 or hp < max_hp * PH['rest_hp_pct'] / 100:
            r = max((max_mana - mana) / PH['drink_per_sec'](L), (max_hp - hp) / PH['eat_per_sec'](L))
            rest_t += r; total_t += r; hp, mana = max_hp, max_mana
        mobs = [mob['hp']] * enemies
        t = 0.0; swing = 0.0; gcd = 0.0; jcd = 0.0; hcd = 0.0; ccd = 0.0
        seal = 'soc' if soc else 'sor'; echo = {'soc': 0, 'sor': 0}; veng = 0; veng_t = 0.0
        while any(h > 0 for h in mobs) and t < PH['max_fight']:
            tgt = next(i for i, h in enumerate(mobs) if h > 0)
            mult = dmg_mult * ((1 + 0.01 * tal('vengeance') * veng) if veng_t > t else 1)
            def hit_it(base, phys=True, i=None):
                nonlocal veng, veng_t
                if rng.random() > hit: return 0.0
                d = base * (1 - arm if phys else 1) * mult
                if rng.random() * 100 < crit:
                    d *= 2
                    if tal('vengeance'): veng = min(5, veng + 1); veng_t = t + 30
                k = tgt if i is None else i
                mobs[k] -= d
                return d
            if t >= swing:
                swing = t + speed
                hit_it((wdps + ap / 14) * speed)
                if seal == 'sor' and sor: hit_it(value(sor, L) * PH['sor_scale'] * speed, phys=False)
                if seal == 'soc' and soc and rng.random() < PH['soc_ppm'] * speed / 60: hit_it(PH['soc_weapon'] * (wdps + ap / 14) * speed, phys=False)
                if uw: echo[seal] = min(3, echo[seal] + 1)
            if t >= jcd and jud and mana >= jud['cost'] * cost_mult:
                mana -= jud['cost'] * cost_mult; jcd = t + PH['judgement_cd'] - tal('improvedJudgement')
                hit_it(PH['judge_scale'] * (wdps + ap / 14) * speed, phys=False)
                if tal('sanctifiedJudgement'): mana += 0.2 * tal('sanctifiedJudgement') * (sor or {'cost': 0})['cost']
            if t >= gcd:
                h_pct = mobs[tgt] / mob['hp']
                if how and h_pct < 0.2 and mana >= how['cost'] * cost_mult:
                    mana -= how['cost'] * cost_mult; gcd = t + PH['gcd']; hit_it(value(how, L), phys=False)
                elif con and t >= ccd and mana >= max_mana * 0.10 + con['cost']:
                    mana -= con['cost'] * cost_mult; gcd = t + PH['gcd']; ccd = t + PH['conse_cd']
                    for i in range(enemies):
                        if mobs[i] > 0: hit_it(value(con, L) * PH['conse_scale'] * 8, phys=False, i=i)
                elif hs and t >= hcd and mana >= hs['cost'] * cost_mult:
                    mana -= hs['cost'] * cost_mult; gcd = t + PH['gcd']; hcd = t + PH['holy_strike_cd']
                    hit_it((wdps + ap / 14) * speed * PH['holy_strike_scale'] + value(hs, L))
                elif uw and seal == 'soc' and echo['soc'] >= 3 and jcd - t > (swing - t) + PH['gcd'] and mana >= sor['cost']:
                    mana -= sor['cost'] * cost_mult; gcd = t + PH['gcd']
                    for _ in range(echo['soc']):
                        if rng.random() < PH['soc_ppm'] * speed / 60: hit_it(PH['soc_weapon'] * (wdps + ap / 14) * speed, phys=False)
                    echo['soc'] = 0; seal = 'sor'
                elif uw and seal == 'sor' and echo['sor'] >= 1 and mana >= soc['cost']:
                    mana -= soc['cost'] * cost_mult; gcd = t + PH['gcd']
                    for _ in range(echo['sor']): hit_it(value(sor, L) * PH['sor_scale'] * speed, phys=False)
                    echo['sor'] = 0; seal = 'soc'
            alive = sum(1 for h in mobs if h > 0)
            hp -= mob['dps'] * PH['mob_dps_mult'] * alive * (1 - my_arm) * (1 - avoid) * dt
            if hp <= 0: break
            t += dt
        kill_t += t; total_t += t
        if hp <= 0:
            deaths += 1; total_t += PH['death_seconds']; hp, mana = max_hp, max_mana
        else:
            mobs_killed += enemies
    per_mob = total_t / max(1, mobs_killed)
    return {'per_mob': per_mob, 'deaths': deaths, 'kill': kill_t, 'rest': rest_t}

def score(data, stats, L, talents, enemies, iterations, seed=1, uw_build=None):
    """The leveling-speed score: seconds per mob (kill + rest + deaths), lower is better; mean over iterations."""
    rng = random.Random(seed)
    res = [fight_series(data, stats, L, talents, enemies, rng, uw_build) for _ in range(iterations)]
    return {'per_mob': sum(r['per_mob'] for r in res) / len(res), 'deaths': sum(r['deaths'] for r in res) / len(res),
            'kill': sum(r['kill'] for r in res) / len(res), 'rest': sum(r['rest'] for r in res) / len(res)}

# ---------------------------------------------------------------------------------------------- talents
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
    """A plain all-Retribution build for the rotation prototype (not a recommendation)."""
    order = ['benediction'] * 5 + ['improvedJudgement'] * 2 + ['conviction'] * 3 + ['sealOfCommand'] + ['twohandedWeaponSpecialization'] * 3 + \
            ['deflection'] * 5 + ['vengeance'] * 3 + ['repentance'] + ['sanctifiedJudgement'] * 3 + ['unsealedWrath']
    tal = {}
    for n in order[:max(0, L - 9)]: tal[n] = tal.get(n, 0) + 1
    return tal

def _eval(args):
    data, stats, L, tal, enemies, iterations = args
    return score(data, stats, L, tal, enemies, iterations)['per_mob']

def beam(data, stats, lo, hi, width, enemies, iterations, workers):
    beams = [({}, 0.0, [])]
    sims = 0
    for L in range(lo, hi + 1):
        cands, seen = [], {}
        for tal, total, path in beams:
            for n in legal_adds(data['tree'], tal):
                t2 = dict(tal); t2[n] = t2.get(n, 0) + 1
                key = tuple(sorted(t2.items()))
                if key in seen and seen[key][1] <= total: continue
                seen[key] = (t2, total, path + [n])
        items = list(seen.values())
        jobs = [(data, stats, L, t2, enemies, iterations) for t2, _, _ in items]
        if workers > 1:
            with ProcessPoolExecutor(workers) as ex: scores = list(ex.map(_eval, jobs, chunksize=8))
        else:
            scores = [_eval(j) for j in jobs]
        sims += len(jobs) * iterations
        for (t2, total, path), s in zip(items, scores): cands.append((t2, total + s, path))
        cands.sort(key=lambda c: c[1])
        beams = cands[:width]
    return beams, sims

# ---------------------------------------------------------------------------------------------- commands
def cmd_rotation(data, stats, a):
    print('level enemies build            sec/mob  kill_s  rest_s  deaths  ms/sim')
    for L in (10, 20, 30, 40, 50, 60):
        for enemies in (1, 3):
            for uw in (False, True):
                tal = ret_build(L)
                if uw and L < 40: continue          # Unsealed Wrath needs 30 points in the tree (row 7)
                t0 = time.perf_counter(); s = score(data, stats, L, tal, enemies, a.iterations, uw_build=uw and 'sealOfCommand' in tal)
                ms = (time.perf_counter() - t0) * 1000 / a.iterations
                print(f'{L:5d} {enemies:7d} {"Unsealed Wrath" if uw else "no Unsealed Wrath":16s} {s["per_mob"]:7.1f} {s["kill"]:7.1f} {s["rest"]:7.1f} {s["deaths"]:7.2f} {ms:7.2f}')

def cmd_beam(data, stats, a):
    for enemies in (1, 3):
        t0 = time.perf_counter()
        beams, sims = beam(data, stats, a.lo, a.hi, a.beam, enemies, a.iterations, a.workers)
        sec = time.perf_counter() - t0
        best = beams[0]
        print(f'enemies {enemies}: {sims} sims in {sec:.1f} s ({sec * 1000 / max(1, sims):.2f} ms per sim, {a.workers} workers)')
        print('  best order:', ', '.join(f'{L}:{n}' for L, n in zip(range(a.lo, a.hi + 1), best[2])))
        unmod = sorted({t['fieldName'] for t in data['tree']} - MODELLED)
        print('  not modelled (score zero):', ', '.join(unmod))

def main(argv):
    p = argparse.ArgumentParser(description='ClassIntel leveling sim prototype (D-014). Not advice.')
    p.add_argument('command', choices=['rotation', 'beam', 'selftest'])
    p.add_argument('--wowsims'); p.add_argument('--levelstats'); p.add_argument('--race', default='Human')
    p.add_argument('--iterations', type=int, default=20)
    p.add_argument('--from', dest='lo', type=int, default=10); p.add_argument('--to', dest='hi', type=int, default=30)
    p.add_argument('--beam', type=int, default=50); p.add_argument('--workers', type=int, default=os.cpu_count() or 1)
    a = p.parse_args(argv[1:])
    if a.command == 'selftest':
        a.iterations = 2; a.lo, a.hi, a.beam, a.workers = 10, 12, 5, 1
        cmd_rotation(TINY, None, a); cmd_beam(TINY, None, a)
        print('selftest: ok (tiny invented data: these numbers mean nothing)')
        return 0
    if not a.wowsims: p.error('--wowsims PATH (a checkout of github.com/wowsims/forever) is needed')
    data = read_wowsims(a.wowsims)
    stats = read_levelstats(a.levelstats, a.race)
    if not stats: print('note: no --levelstats file, so base stats are PLACEHOLDER numbers')
    (cmd_rotation if a.command == 'rotation' else cmd_beam)(data, stats, a)
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
