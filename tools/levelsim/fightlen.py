#!/usr/bin/env python3
"""ClassIntel leveling model: caster fight length and "does this spell pay in this fight" (D-021), and the wand
as a no-mana filler (D-022). Our own model, from WoWSims Forever data (MIT, THIRD_PARTY.md): spell rows
(sim/core/spelldata/spells_auto_gen.go), class spell ranks (sim/<class>/spell_data_auto_gen.go), mob health by
level (sim/core/base_stats_auto_gen.go, CreatureStatsByLevel), Bane of Agony's ramp (sim/warlock/agony.go) and
wands (assets/database/db.json). Label: sim. No WoWSims code is run or copied.

What it is: an upper bound on a same-level normal mob's kill time with the class's filler alone (no spell power,
talents, pet or gear), at 96% hit. A spell "pays" in that fight when the damage it lands inside the fight beats
the filler both per global cooldown and per mana (D-021 point 1). E-19's real fight lengths replace the model's
when given (--e19 FILE --e19-class CLASS).

    python3 -I tools/levelsim/fightlen.py <wowsims checkout>                    # the table, every class and band
    python3 -I tools/levelsim/fightlen.py <wowsims> --wand                      # Mage and Warlock rest, before/after a wand
    python3 -I tools/levelsim/fightlen.py <wowsims> --e19 ClassIntelCheck.lua --e19-class WARLOCK
"""
import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levelsim as LS  # noqa: E402  (parse_spells, eff_value, the rest placeholders)

BANDS = (10, 20, 30, 40, 50, 60)
HIT = 0.96                 # same-level mob (D-001: about 5% miss; spells 4%)
GCD = 1.5

# class: (filler used for the fight length, {our spell name: (WoWSims ranked field, kind)})
# kind: 'dot' damage over time (with any direct part), 'agony' Bane of Agony's ramp, 'stack' Scorch's Fire Vulnerability
CANDIDATES = {
    'WARLOCK': ('ShadowBolt', {'Corruption': ('Corruption', 'dot'), 'Bane of Agony': ('BaneOfAgony', 'agony'),
                               'Siphon Life': ('SiphonLife', 'dot'), 'Immolate': ('Immolate', 'dot'),
                               'Bane of Doom': ('BaneOfDoom', 'dot')}),
    'MAGE': ('Frostbolt', {'Scorch': ('Scorch', 'stack')}),
    'DRUID': ('Wrath', {'Moonfire': ('Moonfire', 'dot'), 'Insect Swarm': ('InsectSwarm', 'dot')}),
    'PRIEST': ('Smite', {'Shadow Word: Pain': ('ShadowWordPain', 'dot'), 'Devouring Plague': ('DevouringPlague', 'dot')}),
}
# Fire Vulnerability (22959, Improved Scorch's debuff): +3% fire damage taken per stack, 5 stacks (sim row)
FIRE_VULN = {'per_stack': 0.03, 'stacks': 5}
# Wand Specialization (Mage 6057, Priest 14524): wand damage +13% / +25% by rank (spells_auto_gen.go curves)
WAND_SPEC = {0: 0.0, 1: 0.13, 2: 0.25}
WAND_CLASSES = ('MAGE', 'WARLOCK', 'PRIEST')


def agony_ramp(i, n):
    """Bane of Agony's tick i of n (1-based): 0.5x the average tick for the first third, 1x, then 1.5x
    (sim/warlock/agony.go, baneOfAgonyRamp)."""
    if 3 * i <= n: return 0.5
    if 3 * i <= 2 * n: return 1.0
    return 1.5


class Data:
    def __init__(self, root):
        rd = lambda p: open(os.path.join(root, p), encoding='utf-8').read()
        gen = rd('sim/core/base_stats_auto_gen.go')
        body = gen.split('var CreatureStatsByLevel', 1)[1].split('\n}', 1)[0]
        self.hp, self.mob_dps = {}, {}
        for m in re.finditer(r'(\d+):\s*\{Health: ([\d.]+), Armor: [\d.]+, AutoAttackDps: ([\d.]+)', body):
            self.hp[int(m.group(1))], self.mob_dps[int(m.group(1))] = float(m.group(2)), float(m.group(3))
        self.src = rd('sim/core/spelldata/spells_auto_gen.go')
        self.ranks, ids = {}, set()
        for cls, (filler, cands) in CANDIDATES.items():
            g = rd('sim/%s/spell_data_auto_gen.go' % cls.lower())
            for field in [filler] + [f for f, _ in cands.values()] + (['Fireball'] if cls == 'MAGE' else []):
                m = re.search(r'\t' + field + r':\s+spelldata\.Ranked\(([\d, ]+)\)', g)
                if m:
                    self.ranks[(cls, field)] = [int(x) for x in m.group(1).split(',')]
                    ids |= set(self.ranks[(cls, field)])
        self.rows = LS.parse_spells(self.src, ids)
        for r in self.rows.values():
            m = re.search(r'Variance: ([\d.]+)', self.src.split('{ID: %d, Name' % r['id'], 1)[1].split('\n\t{ID: ')[0])
            r['var'] = float(m.group(1)) if m else 0.0
        self.wands = wands(root)

    def at(self, cls, field, L):
        """The highest rank of a spell learned by level L (sim SpellLevel), or None."""
        best = None
        for i in self.ranks.get((cls, field), []):
            r = self.rows.get(i)
            if r and r['level'] <= L and (best is None or r['level'] >= best['level']): best = r
        return best


def direct(r, L):
    e = LS.eff_of(r, 'E_SCHOOL_DAMAGE')
    return LS.eff_value(e, L) * (1 + r['var'] / 2) if e else 0.0


def tick(r, L):
    for i in sorted(r['effects']):
        e = r['effects'][i]
        if e['type'] == 'E_APPLY_AURA' and e['period'] > 0 and e['bp'] > 0: return LS.eff_value(e, L), e['period']
    return 0.0, 0.0


def filler(D, cls, L):
    """(damage, cast seconds, mana) of the class filler at level L."""
    r = D.at(cls, CANDIDATES[cls][0], L)
    return direct(r, L) * HIT, max(r['cast'], GCD), r['cost'] or 1


def kill_s(D, cls, L, e19=None):
    """Seconds to kill a same-level normal mob with the filler alone (upper bound), or E-19's average if given."""
    if e19 and L in e19: return e19[L]
    d, t, _ = filler(D, cls, L)
    return D.hp[L] / (d / t)


def landed(D, cls, field, kind, L, T):
    """(damage landed inside a fight of T seconds, its full damage, the spell row) when cast at the pull."""
    r = D.at(cls, field, L)
    if not r: return None
    d0 = direct(r, L) * HIT
    t, p = tick(r, L)
    n = int(round(r['dur'] / p)) if p else 0
    start = max(r['cast'], 0.0)
    got = full = d0
    for i in range(1, n + 1):
        k = agony_ramp(i, n) if kind == 'agony' else 1.0
        full += t * k * HIT
        if start + i * p <= T: got += t * k * HIT
    return got, full, r


def verdict(D, cls, name, L, T):
    """{'share', 'per_gcd', 'per_mana', 'pays'} for one candidate spell at level L in a T-second fight, or None
    when it isn't learned by L."""
    field, kind = CANDIDATES[cls][1][name]
    fd, ft, fm = filler(D, cls, L)
    if kind == 'stack':
        # Scorch x stacks at the pull, then Fireball to the end, against Fireball alone (both at the same T)
        sc, fb = D.at(cls, field, L), D.at(cls, 'Fireball', L)
        if not (sc and fb): return None
        sd, st, sm = direct(sc, L) * HIT, max(sc['cast'], GCD), sc['cost'] or 1
        bd, bt, bm = direct(fb, L) * HIT, max(fb['cast'], GCD), fb['cost'] or 1
        n = FIRE_VULN['stacks']
        pre = n * st
        if pre >= T: plan, mana = sd * T / st, sm * T / st
        else:
            bonus = 1 + FIRE_VULN['per_stack'] * n
            plan = n * sd + bd * bonus * (T - pre) / bt
            mana = n * sm + bm * (T - pre) / bt
        base, bmana = bd * T / bt, bm * T / bt
        g, m = plan / base, (plan / mana) / (base / bmana)
        return {'share': 1.0, 'per_gcd': g, 'per_mana': m, 'pays': g >= 1 and m >= 1}
    got = landed(D, cls, field, kind, L, T)
    if not got: return None
    g, full, r = got
    gcd = max(r['cast'], GCD)
    per_gcd = (g / gcd) / (fd / ft)
    per_mana = (g / (r['cost'] or 1)) / (fd / fm)
    return {'share': g / full if full else 0.0, 'per_gcd': per_gcd, 'per_mana': per_mana,
            'pays': per_gcd >= 1 and per_mana >= 1}


def pays_table(D, e19=None):
    """{class: {spell: {band: verdict}}} for the Questing fight (trash uses the same length for now)."""
    out = {}
    for cls, (_, cands) in CANDIDATES.items():
        out[cls] = {}
        for name in cands:
            row = {}
            for L in BANDS:
                v = verdict(D, cls, name, L, kill_s(D, cls, L, (e19 or {}).get(cls)))
                if v: row[L] = v
            out[cls][name] = row
    return out


# ------------------------------------------------------------------------------------------------- wands (D-022)
def wands(root):
    """[(item level, quality, dps)] of the wands in WoWSims' item database (rangedWeaponType 5)."""
    p = os.path.join(root, 'assets/database/db.json')
    if not os.path.exists(p): return []
    db = json.load(open(p, encoding='utf-8'))
    out = []
    for i in db.get('items', []):
        if i.get('rangedWeaponType') != 5: continue
        so = (i.get('scalingOptions') or {}).get('0', {})
        if so.get('unroundedDps') and so.get('ilvl'): out.append((int(so['ilvl']), int(i.get('quality') or 0), float(so['unroundedDps'])))
    return sorted(out)


def wand_dps(D, L):
    """A typical leveling wand's DPS at level L (label sim, the first piece of the M5 gear estimate): WoWSims'
    green (uncommon) wands give DPS in proportion to item level; we fit that ratio and take a green wand of item
    level L. The database has no wand below item level 18, so the low levels use the same ratio. 0 below level 5
    (no wand assumed yet)."""
    g = [(lv, d) for lv, q, d in D.wands if q == 2]
    if L < 5 or not g: return 0.0
    k = sum(lv * d for lv, d in g) / sum(lv * lv for lv, d in g)     # least squares through zero
    return k * L


MOB_REACH_S = 3.0      # MODEL, guess: seconds before a pulled mob reaches a caster and starts hitting
CLOTH = 0.9            # MODEL, guess: share of a mob's hits that land on a caster in cloth (misses, a little armor)


def per_kill(D, cls, L, wand=0.0, spec=0):
    """One normal mob at level L, with the rest it costs: the rotation spends spells or the wand on the share of
    the mob's health that gives the least kill + rest time (D-022 point 4: decided on mana per kill). Rest is the
    longer of drinking back the mana and eating back the health the mob took (levelsim's rates, placeholders).
    Returns {'kill', 'rest', 'mana', 'hp', 'wand_share'}."""
    H, mob = D.hp[L], D.mob_dps[L] * LS.PH['mob_dps_mult'] * CLOTH
    sd, st, sm = filler(D, cls, L)
    s, mpd = sd / st, sm / sd
    w = wand * (1 + WAND_SPEC.get(spec, 0.0)) * HIT
    best = None
    for k in range(0, 11):                       # the wand's share of the mob's health, in tenths
        if k and not w: break
        x = H * (1 - k / 10)                     # damage done by spells
        kill = x / s + (H - x) / w if k else H / s
        mana, hp = x * mpd, mob * max(0.0, kill - MOB_REACH_S)
        rest = max(mana / LS.PH['drink_per_sec'](L), hp / LS.PH['eat_per_sec'](L))
        cand = {'kill': kill, 'rest': rest, 'mana': mana, 'hp': hp, 'wand_share': k / 10}
        if best is None or kill + rest < best['kill'] + best['rest'] - 1e-9: best = cand
    return best


def parse_e19(path):
    """{level: average fight seconds} from ClassIntelCheck's SavedVariables (E-19 byLevel)."""
    txt = open(path, encoding='utf-8', errors='replace').read()
    out = {}
    for m in re.finditer(r'\["(\d+)"\]\s*=\s*\{([^{}]*)\}', txt):
        body = m.group(2)
        f = re.search(r'\["fights"\]\s*=\s*(\d+)', body)
        s = re.search(r'\["fightSec"\]\s*=\s*([\d.]+)', body)
        if f and s and int(f.group(1)) > 0 and '["restSec"]' in body:
            out[int(m.group(1))] = float(s.group(1)) / int(f.group(1))
    return out


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('wowsims')
    p.add_argument('--wand', action='store_true', help='Mage and Warlock kill and rest, without and with a wand')
    p.add_argument('--e19', help='ClassIntelCheck.lua with E-19 fights: replaces the model\'s fight length')
    p.add_argument('--e19-class', help='the class the E-19 file was recorded on (E-19 is not keyed by class)')
    a = p.parse_args(argv)
    D = Data(a.wowsims)
    e19 = {}
    if a.e19:
        if not a.e19_class: p.error('--e19 needs --e19-class')
        e19[a.e19_class.upper()] = parse_e19(a.e19)
    if a.wand:
        print('class   level wand dps | no wand: kill  rest  total | wand: kill  rest  total  wand share | Mage + Wand Spec 2/2: total')
        for cls in ('MAGE', 'WARLOCK'):
            for L in BANDS:
                wd = wand_dps(D, L)
                b, w = per_kill(D, cls, L), per_kill(D, cls, L, wd)
                s2 = per_kill(D, cls, L, wd, 2) if cls == 'MAGE' else None
                print('%-7s %3d  %7.1f | %8.1f %5.1f %6.1f | %8.1f %5.1f %6.1f %6.0f%% | %s' % (
                    cls, L, wd, b['kill'], b['rest'], b['kill'] + b['rest'], w['kill'], w['rest'], w['kill'] + w['rest'],
                    100 * w['wand_share'], '%.1f (wand %d%%)' % (s2['kill'] + s2['rest'], 100 * s2['wand_share']) if s2 else '-'))
        return 0
    T = pays_table(D, e19)
    for cls in CANDIDATES:
        print('%s  fight length (s): %s' % (cls, '  '.join('L%d %.1f' % (L, kill_s(D, cls, L, e19.get(cls))) for L in BANDS)))
        for name, row in T[cls].items():
            print('  %-14s %s' % (name, '  '.join('L%d %s %3.0f%% g%.2f m%.2f' % (L, 'pays' if v['pays'] else 'NO  ', 100 * v['share'], v['per_gcd'], v['per_mana'])
                                                   for L, v in sorted(row.items()))))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
