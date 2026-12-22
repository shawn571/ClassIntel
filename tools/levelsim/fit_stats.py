"""D-033: check Forever's health and mana formulas against the probe's stats records.

    python tools/levelsim/fit_stats.py <ClassIntelCheck.lua> --levelstats <levelstats.csv>

For each E-17 stats record (no names: class, race, level, form, gear and buffs only) it prints the recorded max health
and mana, the formula's value, and the per-Stamina and per-Intellect value that would fit that record exactly:
    health = (basehp + min(Sta, 20) + HP_PER_STA * (Sta - 20)) * race share + flat buffs
    mana   = (basemana + min(Int, 20) + MANA_PER_INT * (Int - 20)) * race share
Sta and Int are UnitStat's totals (buffs included). Flat buffs: Might of Stormwind +300 health (a Forever world buff).
basehp and basemana come from the levelstats CSV (built locally from CMaNGOS; never committed).
"""
import argparse, csv, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bandsim import HP_PER_STA, MANA_PER_INT, max_health, max_mana   # noqa: E402

FLAT_HP = {'Might of Stormwind': 300}
RACE_FILE = {'Scourge': 'Undead', 'NightElf': 'Night Elf'}

# ------------------------------------------------------------------ a small reader for WoW's SavedVariables (Lua tables)
TOK = re.compile(r'\s*(?:(--[^\n]*)|("(?:\\.|[^"\\])*")|(\[|\]|\{|\}|=|,|;)|(-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)|([A-Za-z_][A-Za-z0-9_]*))', re.S)

def tokens(text):
    pos = 0
    while pos < len(text):
        m = TOK.match(text, pos)
        if not m or m.end() == pos:
            if text[pos:].strip() == '': return
            raise ValueError('cannot read the file at character %d' % pos)
        pos = m.end()
        if m.group(1): continue
        if m.group(2) is not None: yield ('s', bytes(m.group(2)[1:-1], 'utf-8').decode('unicode_escape'))
        elif m.group(3): yield ('p', m.group(3))
        elif m.group(4): yield ('n', float(m.group(4)) if ('.' in m.group(4) or 'e' in m.group(4).lower()) else int(m.group(4)))
        elif m.group(5): yield ('w', m.group(5))

def parse_value(ts, i):
    k, v = ts[i]
    if k in ('s', 'n'): return v, i + 1
    if k == 'w':
        return {'true': True, 'false': False, 'nil': None}.get(v, v), i + 1
    if (k, v) == ('p', '{'):
        out, n, i = {}, 1, i + 1
        while ts[i] != ('p', '}'):
            if ts[i] == ('p', '['):
                key, i = parse_value(ts, i + 1); i += 2          # ] =
                val, i = parse_value(ts, i)
            elif ts[i][0] == 'w' and i + 1 < len(ts) and ts[i + 1] == ('p', '='):
                key = ts[i][1]; val, i = parse_value(ts, i + 2)
            else:
                key = n; n += 1; val, i = parse_value(ts, i)
            out[key] = val
            if ts[i] in (('p', ','), ('p', ';')): i += 1
        return out, i + 1
    raise ValueError('unexpected %r' % (v,))

def read_saved(path):
    ts = list(tokens(open(path, encoding='utf-8', errors='replace').read()))
    out, i = {}, 0
    while i < len(ts):
        name = ts[i][1]; val, i = parse_value(ts, i + 2); out[name] = val
    return out

# ------------------------------------------------------------------ the fit
def num(v): return v if isinstance(v, (int, float)) and not isinstance(v, bool) else None

def base_rows(path):
    rows = {}
    with open(path, newline='', encoding='utf-8') as f:
        for r in csv.DictReader(f):
            rows[(r['class'].upper(), r['race'].lower(), int(r['level']))] = r
    return rows

def fit(db, ls):
    out = []
    for key, rec in sorted((db.get('stats') or {}).items()):
        if not isinstance(rec, dict) or rec.get('statsSecret'): continue
        st = rec.get('stats') or {}
        sta = num((st.get('sta') or {}).get('stat')) if isinstance(st.get('sta'), dict) else None
        it = num((st.get('int') or {}).get('stat')) if isinstance(st.get('int'), dict) else None
        hp, mp = num(rec.get('maxHealth')), num(rec.get('maxMana'))
        race = RACE_FILE.get(rec.get('race'), rec.get('race') or '')
        cls, lvl = str(rec.get('class')).upper(), int(rec.get('level') or 0)
        row = ls.get((cls, race.lower(), lvl))
        borrowed = None
        # Proof for borrowing (D-035, lesson 7): CMaNGOS's player_classlevelstats, where basehp and basemana come from,
        # has no race column, and the user's Undead Paladin 60 records fit exactly with it. Stats are never borrowed.
        if row is None:                                   # e.g. an Undead Paladin, which Classic has no row for: basehp
            for (c, rc, l), rw in sorted(ls.items()):     # and basemana are the class's at that level (same for every
                if c == cls and l == lvl: row, borrowed = dict(rw, hp_mult='1', mana_mult='1'), rc; break   # race)
        buffs = [b.get('name') for b in ((rec.get('buffs') or {}).get('list') or {}).values() if isinstance(b, dict)]
        flat = sum(FLAT_HP.get(b, 0) for b in buffs)
        r = {'key': key, 'sta': sta, 'int': it, 'hp': hp, 'mana': mp, 'flat': flat, 'buffs': buffs,
             'noGear': ((rec.get('gear') or {}).get('noGear') is True), 'row': bool(row), 'borrowed': borrowed}
        if row and sta is not None and hp is not None:
            bh, hm = float(row['basehp']), float(row.get('hp_mult') or 1)
            r['hp_model'] = max_health(bh, sta, hm, flat)
            r['hp_per_sta'] = ((hp - flat) / hm - bh - min(sta, 20)) / (sta - 20) if sta > 20 else None
        if row and it is not None and mp:
            bm, mm = float(row['basemana']), float(row.get('mana_mult') or 1)
            r['mana_model'] = max_mana(bm, it, mm)
            r['mana_per_int'] = (mp / mm - bm - min(it, 20)) / (it - 20) if it > 20 else None
        out.append(r)
    return out

def main(argv=None, say=print):
    a = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    a.add_argument('saved'); a.add_argument('--levelstats', required=True)
    a = a.parse_args(argv)
    rows = fit(read_saved(a.saved).get('ClassIntelCheckDB') or {}, base_rows(a.levelstats))
    say('model: %d health per Stamina above 20, %d mana per Intellect above 20' % (HP_PER_STA, MANA_PER_INT))
    for r in rows:
        tag = '%s%s' % (' no gear' if r['noGear'] else '', (', buffs: ' + ', '.join(map(str, r['buffs']))) if r['buffs'] else '')
        if not r['row']: say('%s: no levelstats row for this class, race and level' % r['key']); continue
        parts = []
        if 'hp_model' in r:
            parts.append('health %s, model %.0f (%+.0f), fits %s per Stamina' % (r['hp'], r['hp_model'], r['hp'] - r['hp_model'],
                         '%.2f' % r['hp_per_sta'] if r['hp_per_sta'] is not None else 'n/a'))
        if 'mana_model' in r:
            parts.append('mana %s, model %.0f (%+.0f), fits %s per Intellect' % (r['mana'], r['mana_model'], r['mana'] - r['mana_model'],
                         '%.2f' % r['mana_per_int'] if r['mana_per_int'] is not None else 'n/a'))
        if r['borrowed']: tag += ' (basehp and basemana from the %s row; race share 1.0)' % r['borrowed']
        say('%s (Sta %s, Int %s%s): %s' % (r['key'], r['sta'], r['int'], tag, '; '.join(parts) or 'no health or mana'))
    return 0

if __name__ == '__main__':
    sys.exit(main())
