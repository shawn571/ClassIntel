#!/usr/bin/env python3
"""Builds the levelstats CSV for levelsim.py (D-009 point 7, D-016). Ours, MIT. Runs on the user's PC.

It reads CMaNGOS's 1.12 tables (github.com/cmangos/mangos-classic, sql/base/mangos.sql: player_levelstats and
player_classlevelstats). CMaNGOS is GPL-2.0, so its file is never committed here and neither is the CSV: the
script downloads the file at a pinned commit (or takes a local copy) and writes the CSV on the user's PC.

The model (the user's evidence, D-009 point 7, checked on 7 characters):
  base stat = the CMaNGOS row for that race, class and level, where it has one. For a pair it has no row for
  (Skyborne, or a race and class Classic did not allow) = the class row for that level + a flat race offset.
  CMaNGOS's Human Spirit and Gnome Intellect rows carry Classic's x1.05 racial (rounded to nearest); Forever's
  UnitStat counts racials in the bonus, so they are taken out here.
  Skyborne (a Forever race) = the Dwarf offset + (-6 Str, +7 Agi, -3 Sta, 0 Int, +4 Spi): ONE data point (a level
  11 Druid in caster form); confirm with a second Skyborne.
  Forever racials, applied by levelsim and only listed here: Human Spirit +10%, Gnome +5% maximum mana,
  Tauren Endurance +5% health (sources: wowhead news 383597, Warcraft Tavern, October 26).
Base health and mana come from player_classlevelstats.

Usage:
  python make_levelstats.py --out levelstats.csv                 (downloads mangos.sql at PIN)
  python make_levelstats.py --sql C:\\path\\mangos.sql --out levelstats.csv
It prints how many CMaNGOS rows the model reproduces; any row it does not is listed.
"""
import argparse, csv, hashlib, os, re, sys, urllib.request

PIN = 'e3e1c6872e2e9e5b9f97562dcef586d4bfec0a7a'
URL = 'https://raw.githubusercontent.com/cmangos/mangos-classic/%s/sql/base/mangos.sql' % PIN
RACES = {1: 'Human', 2: 'Orc', 3: 'Dwarf', 4: 'NightElf', 5: 'Undead', 6: 'Tauren', 7: 'Gnome', 8: 'Troll'}
CLASSES = {1: 'WARRIOR', 2: 'PALADIN', 3: 'HUNTER', 4: 'ROGUE', 5: 'PRIEST', 7: 'SHAMAN', 8: 'MAGE', 9: 'WARLOCK', 11: 'DRUID'}
STATS = ('str', 'agi', 'sta', 'int', 'spi')
CLASSIC_RACIAL = {('Human', 'spi'), ('Gnome', 'int')}        # x1.05, rounded, in CMaNGOS's rows
SKYBORNE = {'str': -6, 'agi': 7, 'sta': -3, 'int': 0, 'spi': 4}  # over Dwarf, one data point
FOREVER_RACIAL = {'Human': (1.0, 1.0, 1.10), 'Gnome': (1.0, 1.05, 1.0), 'Tauren': (1.05, 1.0, 1.0)}  # hp, mana, spirit
# D-035 (BiSIntel lesson 7): each racial applies to its own race only, and says what proves it. Never copy one to
# another race, or assume a race has none, without a record.
RACIAL_PROOF = {'Tauren': 'game: the user\'s Tauren Warrior 13 record (586 health, fits exactly)',
                'Human': 'guide: wowhead news 383597 and Warcraft Tavern (Spirit +10%); not checked in game',
                'Gnome': 'guide: wowhead news 383597 and Warcraft Tavern (mana +5%); not checked in game'}

def rows_of(sql, table):
    body = sql.split('INSERT INTO `%s` VALUES' % table, 1)[1].split(';', 1)[0]
    return [tuple(int(x) for x in m.group(1).split(',')) for m in re.finditer(r'\(([-\d,]+)\)', body)]

def r105(x):
    """Classic's x1.05 racial, rounded to nearest (half up)."""
    return int(x * 1.05 + 0.5)

def unracial(v):
    """The x with r105(x) == v (there is at most one); the nearest when none."""
    for x in (int(v / 1.05), int(v / 1.05) + 1, int(v / 1.05) - 1):
        if r105(x) == v: return x
    return round(v / 1.05)

def median(xs):
    xs = sorted(xs); return xs[len(xs) // 2]

def build(sql):
    raw = {}
    for race, cls, level, *vals in rows_of(sql, 'player_levelstats'):
        if race in RACES and cls in CLASSES:
            raw[(RACES[race], CLASSES[cls], level)] = dict(zip(STATS, vals))
    base = {(CLASSES[c], L): (hp, mana) for c, L, hp, mana in rows_of(sql, 'player_classlevelstats') if c in CLASSES}
    races = sorted({r for r, _, _ in raw})
    off = {r: {} for r in races}
    for s in STATS:
        # offsets against Orc from rows with no Classic racial on this stat, joined race by race
        clean = [r for r in races if (r, s) not in CLASSIC_RACIAL]
        got = {'Orc': 0}
        while True:
            added = False
            for r in clean:
                if r in got: continue
                for q in list(got):
                    d = [raw[(r, c, L)][s] - raw[(q, c, L)][s] for (rr, c, L) in raw if rr == r and (q, c, L) in raw]
                    if d: got[r] = got[q] + median(d); added = True; break
            if not added: break
        for r in got: off[r][s] = got[r]
    # class rows from the clean races, then the offset of a race with a racial on a stat that matches most rows
    crow = {}
    for (r, c, L), v in raw.items():
        for s in STATS:
            if s in off[r]: crow.setdefault((c, L, s), []).append(v[s] - off[r][s])
    crow = {k: median(v) for k, v in crow.items()}
    for r, s in CLASSIC_RACIAL:
        best = max(range(-15, 16), key=lambda o: sum(r105(crow[(c, L, s)] + o) == v[s] for (rr, c, L), v in raw.items() if rr == r and (c, L, s) in crow))
        off[r][s] = best
    # Human is 0: shift every offset and class row by Human's
    for s in STATS:
        h = off['Human'][s]
        for r in races: off[r][s] -= h
        for k in [k for k in crow if k[2] == s]: crow[k] += h
    off['Skyborne'] = {s: off['Dwarf'][s] + SKYBORNE[s] for s in STATS}
    bad = []
    for (r, c, L), v in sorted(raw.items()):
        want = {s: crow[(c, L, s)] + off[r][s] for s in STATS}
        seen = {s: r105(want[s]) if (r, s) in CLASSIC_RACIAL else want[s] for s in STATS}
        if seen != v: bad.append((r, c, L, seen, v))
    out = []
    for (c, L) in sorted({(c, L) for c, L, _ in crow}):
        hp, mana = base.get((c, L), (0, 0))
        for r in sorted(off):
            if (r, c, L) in raw:      # CMaNGOS has the row: use it, with Classic's racial taken out
                v = {s: unracial(raw[(r, c, L)][s]) if (r, s) in CLASSIC_RACIAL else raw[(r, c, L)][s] for s in STATS}
            else:                     # no row (Skyborne, or a pair Classic did not allow): class row + race offset
                v = {s: crow[(c, L, s)] + off[r][s] for s in STATS}
            hm, mm, sm = FOREVER_RACIAL.get(r, (1.0, 1.0, 1.0))
            out.append({'class': c, 'race': r, 'level': L, **v, 'basehp': hp, 'basemana': mana, 'hp_mult': hm, 'mana_mult': mm,
                        'spi_mult': sm, 'racial_proof': RACIAL_PROOF.get(r, 'none listed'), 'classic_combo': 'yes' if (r, c, L) in raw else 'no',
                        'source': ('CMaNGOS row' if (r, c, L) in raw else 'class row + race offset') + ('; Skyborne: one data point' if r == 'Skyborne' else '')})
    return out, bad, len(raw), off

def main(argv):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--sql', help='a local copy of mangos.sql; without it the file is downloaded at PIN')
    p.add_argument('--out', default='levelstats.csv')
    a = p.parse_args(argv[1:])
    if a.sql:
        data = open(a.sql, 'rb').read()
    else:
        print('downloading', URL)
        data = urllib.request.urlopen(URL, timeout=120).read()
    print('mangos.sql sha256', hashlib.sha256(data).hexdigest())
    out, bad, n, off = build(data.decode('utf-8', 'replace'))
    with open(a.out, 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
    print('race offsets (against Human):', ', '.join('%s %s' % (r, '/'.join(str(o[s]) for s in STATS)) for r, o in sorted(off.items())))
    print('%d CMaNGOS rows, used as they are; the class row + offset model alone gives %d of them (it fills only the' % (n, n - len(bad)))
    print('  pairs CMaNGOS has no row for: Skyborne, and race and class pairs Classic did not allow); %d rows in %s' % (len(out), a.out))
    for b in bad[:5]: print('  the offset model differs on, for example:', b)
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
