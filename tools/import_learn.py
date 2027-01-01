#!/usr/bin/env python3
"""Generate ClassIntel/Data/Learn.lua from a WoWSims Forever checkout at the pinned commit (D-019).

For each class: the three talent trees in order (each talent's tree, tier, column, max points, spell ID), from
ui/sim/talents/trees/<class>.json; and each ranked spell's learn level by rank, from the class's
sim/<class>/spell_data_auto_gen.go (spelldata.Ranked(...)) and the spell rows' SpellLevel in
sim/core/spelldata/spells_auto_gen.go. A spell row is kept when its name matches the Go field (so "Consecration"
is kept and "ConsecrationTriggered", a hidden helper spell, is not). The game's own trainer levels (E-15) win
over these at run time; these are labelled sim.

  python3 tools/import_learn.py WOWSIMS_DIR            write Data/Learn.lua
  python3 tools/import_learn.py WOWSIMS_DIR --check    exit 1 when the output differs
"""
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_wowsims import COMMIT  # noqa: E402  one pin for both generators
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'levelsim'))
import fightlen  # noqa: E402  D-021: does a damage-over-time or stacking spell pay in this class's fight

CLASSES = ('PALADIN', 'WARRIOR', 'ROGUE', 'DRUID', 'MAGE', 'WARLOCK', 'HUNTER', 'PRIEST', 'SHAMAN')
# our spec keys (Data/Specs.lua), in the order of the WoWSims tree file
TREES = {
    'PALADIN': ('holy', 'protection', 'retribution'), 'WARRIOR': ('arms', 'fury', 'protection'),
    'ROGUE': ('assassination', 'combat', 'subtlety'), 'DRUID': ('balance', 'feral', 'restoration'),
    'MAGE': ('arcane', 'fire', 'frost'), 'WARLOCK': ('affliction', 'demonology', 'destruction'),
    'HUNTER': ('beastmastery', 'marksmanship', 'survival'), 'PRIEST': ('discipline', 'holy', 'shadow'),
    'SHAMAN': ('elemental', 'enhancement', 'restoration'),
}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ClassIntel', 'Data', 'Learn.lua')




WIKI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'data', 'forever_abilities.txt')
HOW = {'T': 'trainer', 'D': 'start', 'Q': 'quest', 'B': 'book', 'O': 'other'}


def wiki(path=WIKI):
    """D-038: class -> name -> [(level, how, race or None)], from our list of the Forever ability pages."""
    out, cls = {}, None
    wiki.demon, wiki.demons = {}, {}      # D-045: class -> spell -> demon key; class -> [(key, [summon spells])]
    for line in open(path, encoding='utf-8'):
        line = line.strip()
        if line.startswith('## '):
            cls = line[3:]; out[cls] = {}; continue
        if not line or line.startswith('#'): continue
        if line.startswith('@demon '):
            key, summons = [x.strip() for x in line[7:].split('|')]
            wiki.demons.setdefault(cls, []).append((key, [x.strip() for x in summons.split(',')])); continue
        parts = [x.strip() for x in line.split('|')]
        assert len(parts) in (3, 4), line
        name, lv, src = parts[:3]
        m = re.match(r'([TDQBO])(?: \((\w+)\))?$', src)
        assert m, line
        out[cls].setdefault(name, []).append((int(lv), HOW[m.group(1)], m.group(2)))
        if len(parts) == 4:
            assert parts[3] in {k for k, _ in wiki.demons.get(cls, [])}, line
            wiki.demon.setdefault(cls, {})[name] = parts[3]
    return out


def other_version(i):
    """D-038: a spell ID from another game version's range (Season of Discovery and later, below Forever's own
    1,000,000+ IDs). Kept only when the Forever ability pages list the spell, or it is a Forever talent."""
    return 40000 <= i < 1000000


def norm(s):
    return re.sub('[^a-z]', '', s.lower())


def rows(root):
    src = open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'\{ID: (\d+), Name: "([^"]+)"(?:, Rank: "([^"]*)")?([^\n]*)', src):
        lv = re.search(r'SpellLevel: (\d+)', m.group(4))
        out[int(m.group(1))] = (m.group(2), int(lv.group(1)) if lv else 0)
    return out


DIFFER = []            # page vs game learn levels, printed by main (never used as data)
DEMON_MISSING = []     # D-045: a demon spell the pages list and the spell rows do not have, printed by main
SHORT_MS = 25000        # D-020: the short fight (Questing, Dungeon: trash) is 25 s
PULL_MS = 3000          # ... and a damage-over-time spell goes on about 3 s in


def effects(root):
    """spell ID -> (DurationMs, CooldownMs, MaxStack, [(aura, target)]) from the spell rows and their effect rows."""
    src = open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'\{ID: (\d+), Name: "[^"]+"([^\n]*)', src):
        num = lambda k: int(re.search(k + r': (\d+)', m.group(2)).group(1)) if re.search(k + r': (\d+)', m.group(2)) else 0
        out[int(m.group(1))] = (num('DurationMs'), num('CooldownMs'), num('MaxStack'), [])
    for m in re.finditer(r'\{ID: \d+, SpellID: (\d+), [^\n]*', src):
        sid = int(m.group(1))
        if sid not in out: continue
        a = re.search(r'Aura: dbcenums\.(\w+)', m.group(0)); t = re.search(r'ImplicitTarget\{(\d+)', m.group(0))
        out[sid][3].append((a.group(1) if a else '', int(t.group(1)) if t else 0))
    return out


def long_fight(e):
    """Why a spell's value shows only in a long fight (D-020, label sim), or None: a damage-over-time on the enemy
    that outlasts the short fight after the pull; a debuff on the enemy that stacks 3 or more; a cooldown of 2 min
    or more (the page counts that one only for damage spells)."""
    dur, cd, stack, eff = e
    on_enemy = [a for a, t in eff if t == 6]
    if dur > SHORT_MS - PULL_MS and any(a in ('A_PERIODIC_DAMAGE', 'A_PERIODIC_LEECH') for a in on_enemy):
        return ('dot', dur // 1000)
    if stack >= 3 and on_enemy:
        return ('stack', stack)
    if cd >= 120000:
        return ('cooldown', cd // 1000)
    return None


# D-020: a spell whose long-fight debuff comes from a talent's trigger, not its own row: the debuff row is read
# instead (still the sim's numbers). Scorch builds Fire Vulnerability (22959, 5 stacks) through Improved Scorch.
TRIGGERED = {'MAGE': {'Scorch': 22959}}


def build(root):
    R = rows(root)
    E = effects(root)
    FL = fightlen.pays_table(fightlen.Data(root))
    lines = [
        'local ADDON, CI = ...',
        '-- ClassIntel / Data / Learn.lua: GENERATED by tools/import_learn.py, do not edit by hand.',
        '-- From WoWSims Forever (github.com/wowsims/forever, MIT; THIRD_PARTY.md) at commit ' + COMMIT + '.',
        '-- trees: our spec keys in tree order. talents[name] = { tree, tier, col, max, id } (tier 1 = top row).',
        '-- spells[name] = { { id, level }, ... } by rank, from the spell rows\' SpellLevel (label sim; the',
        '-- trainer\'s own levels, E-15, win in game).',
        '-- long[name] = { why, n }: its value shows only in a long fight (D-020, label sim; highest rank):',
        '-- "dot" (lasts n s, more than the 25 s short fight after the pull), "stack" (stacks n on the enemy) or',
        '-- "cooldown" (n s; counted for damage spells only). pays[band] (D-021, tools/levelsim/fightlen.py): for',
        '-- a caster damage-over-time or stacking spell, does it beat the filler per global cooldown and per mana',
        '-- inside this class\'s Questing fight at that level band (10..60)? A band with no verdict keeps "why".',
        '-- races[name] = { race, ... }: a spell only these races get; how[name] = "trainer" | "start" | "quest" |',
        '-- "book" | "other"; howRace[name][race]: where one race learns it another way. Learn levels are the',
        '-- spell rows\' only (D-043: never a page level). From warcraft.wiki.gg\'s Forever ability',
        '-- pages (D-038, label guide; tools/data/forever_abilities.txt). A spell from another game version\'s ID',
        '-- range that the pages and talents do not list is left out. demon[name] = demon key: a Warlock demon\'s own',
        '-- spell, never the Warlock\'s (D-045); demons = { { key, summon = { spell, ... } }, ... } (label guide).',
        'CI = CI or {}',
        'CI.Data = CI.Data or {}',
        'CI.Data.LEARN = {',
        '  commit = %s,' % json.dumps(COMMIT),
    ]
    counts = {}
    WK, dropped = wiki(), []
    build.dropped = dropped
    for cls in CLASSES:
        trees = json.load(open(os.path.join(root, 'ui/sim/talents/trees/%s.json' % cls.lower()), encoding='utf-8'))
        assert len(trees) == 3, cls
        lines.append('  %s = {' % cls)
        lines.append('    trees = { %s },' % ', '.join(json.dumps(k) for k in TREES[cls]))
        lines.append('    talents = {')
        nt = 0
        for ti, tree in enumerate(trees):
            for t in sorted(tree['talents'], key=lambda t: (t['location']['rowIdx'], t['location']['colIdx'])):
                lines.append('      [%s] = { tree = %d, tier = %d, col = %d, max = %d, id = %d },' % (
                    json.dumps(t['fancyName']), ti + 1, t['location']['rowIdx'] + 1, t['location']['colIdx'] + 1,
                    t['maxPoints'], t.get('spellId') or 0))
                nt += 1
        lines.append('    },')
        lines.append('    spells = {')
        g = open(os.path.join(root, 'sim/%s/spell_data_auto_gen.go' % cls.lower()), encoding='utf-8').read()
        seen, ns, longs, lastid = set(), 0, [], {}
        talent_names = {t['fancyName'] for tree in trees for t in tree['talents']}
        ranks_of = {}
        for field, ids in re.findall(r'\t(\w+):\s+spelldata\.Ranked\(([\d, ]+)\)', g):
            ids = [int(x) for x in ids.split(',')]
            if ids[0] not in R: continue
            name = R[ids[0]][0]
            if norm(name) != field.lower() or name in seen: continue
            ranks = sorted(((R[i][1], i) for i in ids if i in R), key=lambda x: (x[0], ids.index(x[1])))
            if not any(lv for lv, _ in ranks): continue
            listed = name in WK[cls] or name in talent_names
            if not listed and any(other_version(i) for _, i in ranks):
                dropped.append((cls, name)); continue                # D-038: another game version's spell
            seen.add(name); ns += 1; lastid[name] = ranks[-1][1]; ranks_of[name] = ranks
            lines.append('      [%s] = { %s },' % (json.dumps(name), ', '.join('{ %d, %d }' % (i, lv) for lv, i in ranks)))
            lf = long_fight(E[ranks[-1][1]]) if ranks[-1][1] in E else None
            if not lf and name in TRIGGERED.get(cls, {}) and TRIGGERED[cls][name] in E:
                lf = long_fight(E[TRIGGERED[cls][name]])
            if lf: longs.append((name, lf))
        lines.append('    },')
        # D-038: races and how each spell is learned, from the Forever ability pages (label guide). WoWSims' own
        # race table (D-037) missed the Gnome and Human Priest spells, so it is only compared (wowsims_races).
        races, how, how_race = {}, {}, {}
        for name, entries in WK[cls].items():
            if name not in seen: continue
            plain = [e for e in entries if not e[2]]
            if not plain:
                races[name] = sorted({e[2] for e in entries}); how[name] = entries[0][1]
            else:
                how[name] = plain[0][1]
                for lv, h, rc in entries:
                    if rc and h != how[name]: how_race.setdefault(name, {})[rc] = h
            # D-043 fix 1 (0.3.28): a spell's learn level is the game's own spell row (SpellLevel), never a page level:
            # the pages said 32 for Ferocious Bite, which a Druid 27 has (row: 24). Disagreements are only printed.
            lv = min(e[0] for e in entries)
            game = min((l for l, _ in ranks_of[name] if l), default=0)
            if game and lv != game: DIFFER.append('%s %s: pages %d, game %d (game kept)' % (cls, name, lv, game))
        for tag, tab in (('races', races),):
            lines.append('    %s = {' % tag)
            for name in sorted(tab): lines.append('      [%s] = { %s },' % (json.dumps(name), ', '.join(json.dumps(r) for r in tab[name])))
            lines.append('    },')
        lines.append('    how = {')
        for name in sorted(how): lines.append('      [%s] = %s,' % (json.dumps(name), json.dumps(how[name])))
        lines.append('    },')
        lines.append('    howRace = {')
        for name in sorted(how_race):
            lines.append('      [%s] = { %s },' % (json.dumps(name), ', '.join('%s = %s' % (r, json.dumps(h)) for r, h in sorted(how_race[name].items()))))
        lines.append('    },')
        # D-045: a demon's own spells (the page's minion tables), and each demon's summon spells. A demon spell the
        # spell rows do not have is reported and left out (fail loud: printed by main).
        dm = wiki.demon.get(cls, {})
        if dm or wiki.demons.get(cls):
            lines.append('    demon = {')
            for name in sorted(dm):
                if name in seen: lines.append('      [%s] = %s,' % (json.dumps(name), json.dumps(dm[name])))
                else: DEMON_MISSING.append('%s %s (%s)' % (cls, name, dm[name]))
            lines.append('    },')
            lines.append('    demons = {')
            for key, summons in wiki.demons.get(cls, []):
                for sm in summons: assert sm in seen, (cls, sm)
                lines.append('      { key = %s, summon = { %s } },' % (json.dumps(key), ', '.join(json.dumps(x) for x in summons)))
            lines.append('    },')
        lines.append('    long = {')
        have = {n for n, _ in longs}
        for name in sorted(FL.get(cls, {})):          # D-021: every candidate gets its verdicts, long or not
            if name not in have and FL[cls][name] and name in lastid:
                longs.append((name, ('dot', E[lastid[name]][0] // 1000 if lastid[name] in E else 0)))
        for name, (why, n) in longs:
            pays = FL.get(cls, {}).get(name)
            extra = ', pays = { %s }' % ', '.join('[%d] = %s' % (b, 'true' if v['pays'] else 'false') for b, v in sorted(pays.items())) if pays else ''
            lines.append('      [%s] = { %s, %d%s },' % (json.dumps(name), json.dumps(why), n, extra))
        lines.append('    },')
        lines.append('  },')
        counts[cls] = (nt, ns)
    lines += ['}', '']
    return '\n'.join(lines), counts


def main(argv):
    if len(argv) < 2:
        print(__doc__); return 2
    root = argv[1]
    try:
        head = subprocess.run(['git', '-C', root, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    except OSError:
        head = ''
    if head and head != COMMIT:
        print('warning: the checkout is at %s, the pin is %s' % (head, COMMIT))
    text, counts = build(root)
    for cls, (nt, ns) in counts.items():
        print('%-8s talents %3d  spells %3d' % (cls, nt, ns))
    print('left out (another game version, not on the Forever pages): %s' % ', '.join('%s %s' % x for x in build.dropped))
    for d in DIFFER: print('level differs:', d)
    for d in DEMON_MISSING: print('demon spell not in the spell rows (left out):', d)
    if '--check' in argv:
        cur = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
        if cur != text:
            print('check: Data/Learn.lua differs from the pinned files'); return 1
        print('check: Data/Learn.lua matches the pinned files'); return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print('wrote', os.path.relpath(OUT))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
