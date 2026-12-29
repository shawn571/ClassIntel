#!/usr/bin/env python3
"""ClassIntel / tools / import_wowsims.py (M3, D-002 Q-12; our own reader, written fresh, MIT)

Reads the pinned WoWSims Forever rotation files (Paladin, and Warrior from D-014 part 2) from a local checkout and writes
ClassIntel/Data/Rotations.lua: for each spec, the spells of the level 60 priority list in order (first use kept),
plus the opener (prepull) spells, the file's path and sha256 and the commit.

  python3 tools/import_wowsims.py WOWSIMS_DIR            write Data/Rotations.lua
  python3 tools/import_wowsims.py WOWSIMS_DIR --check    exit 1 when a file's sha256 or the output differs

The order of spell names is taken, and what the list branches on (D-014): the talents and spells known its
conditions test, the target's mob type and gear (items, item swaps), as lists per spec. The conditions themselves
are not translated: Data/<Class>Play.lua holds one variant per talent combination the list tests, and
Tests/test_play.lua fails when a list tests something the data does not cover. Items, movement, item swaps,
sequences and comment lines are skipped in the order. Holy has no .siml list at the pinned commit: its list is the priorityList
of builds/holy_testing.build.json ("test build", D-002 Q-12), read by spell ID.
Warrior lists are .apl.json: castSpell spell IDs in order, groups and sequences expanded; entries the file hides
("hide": true) and entries whose condition is the constant false are not used by the sim and are skipped, as are
items, potions and racials (RACIALS). Spell IDs are named from the checkout's sim/core/spelldata/spells_auto_gen.go,
or EXTRA_IDS where the sim reports a spell under another ID.
"""
import hashlib, json, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wowsims_scan

COMMIT = 'fd919354c16973308ebd32ae94fc11916dead020'
FILES = {
  'PALADIN': {
    'retribution': ('ui/specs/paladin/retribution/apls/default.apl.siml', 'siml', False),
    'protection': ('ui/specs/paladin/protection/apls/default.apl.siml', 'siml', False),
    'holy': ('ui/specs/paladin/holy/builds/holy_testing.build.json', 'build', True),
  },
  'WARRIOR': {
    'arms': ('ui/specs/warrior/dps/apls/arms.apl.json', 'apl', False),
    'fury': ('ui/specs/warrior/dps/apls/fury.apl.json', 'apl', False),
    'protection': ('ui/specs/warrior/protection/apls/default.apl.json', 'apl', False),
  },
  # one list for every Rogue spec at the pin: its talent checks pick the spec's spells (D-014 part 3)
  'ROGUE': {
    'assassination': ('ui/specs/rogue/dps/apls/default.apl.json', 'apl', False),
    'combat': ('ui/specs/rogue/dps/apls/default.apl.json', 'apl', False),
    'subtlety': ('ui/specs/rogue/dps/apls/default.apl.json', 'apl', False),
  },
  # Druid (part 4): Balance's list sits in its defaults file; Feral has a Cat and a Bear list (feral_bear is the
  # Feral page's Bear Form steps, not a spec of its own); Restoration has no list (guide steps only)
  'DRUID': {
    'balance': ('ui/specs/druid/balance/defaults.siml', 'siml', False),
    'feral': ('ui/specs/druid/feralcat/apls/adaptive.apl.siml', 'siml', False),
    'feral_bear': ('ui/specs/druid/feralbear/apls/adaptive.apl.siml', 'siml', False),
  },
  # Mage (part 5): one list per build and no talent checks in them; each spec takes the list of the preset
  # whose points sit in its tree (presets.ts: Arcane, Fire -> deepFire, Frost). ffb and arcaneFireFill are
  # two-tree level 60 builds (Fire+Frost, Arcane+Fire): not a leveling spec's list (Talent_Branches.md)
  'MAGE': {
    'arcane': ('ui/specs/mage/dps/apls/arcane.apl.json', 'apl', False),
    'fire': ('ui/specs/mage/dps/apls/deepFire.apl.json', 'apl', False),
    'frost': ('ui/specs/mage/dps/apls/frost.apl.json', 'apl', False),
  },
  # Warlock (part 6): the lists sit in build files (player.rotation, read as an .apl.json). Each spec takes the
  # build whose points sit in its tree (talentsString): Affliction -> aff_wrack, Demonology -> demo_shadow_brand
  # (Shadow Bolt; demo_fire_brand is the Imp and Searing Pain variant), Destruction -> destro. sm_ruin is a
  # two-tree build (Affliction + Destruction), not used (Talent_Branches.md)
  'WARLOCK': {
    'affliction': ('ui/specs/warlock/dps/builds/aff_wrack.build.json', 'buildapl', False),
    'demonology': ('ui/specs/warlock/dps/builds/demo_shadow_brand.build.json', 'buildapl', False),
    'destruction': ('ui/specs/warlock/dps/builds/destro.build.json', 'buildapl', False),
  },
  # Hunter (part 7): one ranged list for every spec. The MM and SV builds use turret.apl.siml; the BM build uses
  # turret_hawk.apl.siml, which is turret.apl.siml with its Summon Hawk toggle on (a variable, not a talent check).
  # The weave and melee lists are for level 60 melee builds and a two-hander, not leveling (Talent_Branches.md)
  'HUNTER': {
    'beastmastery': ('ui/specs/hunter/dps/apls/turret.apl.siml', 'siml', False),
    'marksmanship': ('ui/specs/hunter/dps/apls/turret.apl.siml', 'siml', False),
    'survival': ('ui/specs/hunter/dps/apls/turret.apl.siml', 'siml', False),
  },
  # Priest (part 8): Shadow's list sits in its defaults file; Discipline and Holy have healer "testing" builds
  # only (label: test build, as Holy Paladin), read from their player.rotation
  'PRIEST': {
    'shadow': ('ui/specs/priest/dps/defaults.siml', 'siml', False),
    'discipline': ('ui/specs/priest/healer/builds/disc_testing.build.json', 'buildapl', True),
    'holy': ('ui/specs/priest/healer/builds/holy_testing.build.json', 'buildapl', True),
  },
  'SHAMAN': {                          # the UI's default lists (presets.ts): Chain Heal for Restoration
    'elemental': ('ui/specs/shaman/elemental/defaults.siml', 'siml', False),
    'enhancement': ('ui/specs/shaman/enhancement/defaults.siml', 'siml', False),
    'restoration': ('ui/specs/shaman/restoration/rotations/chain_heal.apl.json', 'apl', False),
  },
}
CLASSES = ('PALADIN', 'WARRIOR', 'ROGUE', 'DRUID', 'MAGE', 'WARLOCK', 'HUNTER', 'PRIEST', 'SHAMAN')
# siml casts that are not class steps: racials (sim/core/racials.go) and Forever's race spells
SIML_SKIP = {'elunes_light', 'read_leyline', 'blood_fury', 'berserking', 'stoneform', 'eureka', 'war_stomp',
             'shadowmeld', 'perception', 'will_of_the_forsaken', 'cannibalize', 'escape_artist'}
# siml names that differ from the game's (one spell in two forms)
SIML_NAMES = {'feral_charge_bear': 'Feral Charge', 'feral_charge_cat': 'Feral Charge', 'hunters_mark': "Hunter's Mark",
              'multi_shot': 'Multi-Shot', 'shadow_word_pain': 'Shadow Word: Pain',
              'shadow_word_death': 'Shadow Word: Death',
              'elemental_mastery': 'Lightning Mastery'}   # the siml name of Forever's Lightning Mastery (16166, sim/siml/names.json)
# the sim reports Sweeping Strikes under its hit's ID (sim/warrior/talents_arms.go sweepingStrikesHitID)
EXTRA_IDS = {12723: 'Sweeping Strikes', 1240772: 'Binding Heal'}   # Binding Heal rank 4: not in the spell rows; named in sim/siml/names.json
# racial cooldowns in the lists (sim/core/racials.go): not class steps
RACIALS = {20554, 20572, 20594, 1259705, 1259799, 1259812, 1259813, 1259817, 1259821, 1259823, 1299026}
# trinket and item uses in the lists: gear, not class steps (29602 Jom Gabbar)
ITEM_SPELLS = {29602}
# spell IDs in the Holy build -> the game's English name (sim/paladin/holy/holy_test.go names the Forever ones)
HOLY_IDS = {1328548: 'Oath of Light', 1311595: "Light's Vigil", 25903: 'Holy Shock', 20216: 'Divine Favor',
            10329: 'Holy Light', 19943: 'Flash of Light'}
SMALL = {'of', 'the'}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ClassIntel', 'Data', 'Rotations.lua')


def title(snake):
    words = snake.split('_')
    return ' '.join(w if (i > 0 and w in SMALL) else w.capitalize() for i, w in enumerate(words))


def parse_siml(text):
    """-> (prepull spell names, priority spell names), first use kept, groups expanded in place."""
    blocks, cur = {}, None
    for raw in text.splitlines():
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith('//'):
            continue
        m = re.match(r'^(prepull|priority):\s*$', line) or re.match(r'^group "([^"]+)":\s*$', line)
        if m:
            cur = m.group(1) if m.re.pattern.startswith('^(') else 'group:' + m.group(1)
            blocks[cur] = []
            continue
        if not line.startswith(' '):
            cur = None
            continue
        if cur is None or not re.match(r'^ {2}\S', line):
            continue                                   # a condition's continuation line
        blocks[cur].append(line.strip())

    def casts(block, seen_groups=()):
        out = []
        for item in blocks.get(block, []):
            item = re.sub(r'^-?[\d.]+s\s+', '', item)  # prepull time
            m = re.match(r'^(?:cast|channel|multidot\() *([a-z_.0-9]+)', item)
            if m:
                n = re.sub(r'_rank\d+$', '', m.group(1))     # serpent_sting_rank4: a cheaper rank of the same spell
                if '.' in n or n in SIML_SKIP:
                    continue                           # item., other. (potions, trinkets) and racials: not steps
                out.append(SIML_NAMES.get(n) or title(n))
                continue
            g = re.match(r'^group "([^"]+)"', item)
            if g and g.group(1) not in seen_groups:
                out += casts('group:' + g.group(1), seen_groups + (g.group(1),))
        return out

    def first(lst):
        seen, out = set(), []
        for x in lst:
            if x not in seen:
                seen.add(x); out.append(x)
        return out
    return first(casts('prepull')), first(casts('priority'))


def parse_build(text):
    d = json.loads(text)
    rot = d['player']['rotation']
    def ids(action, out):
        if not isinstance(action, dict):
            return
        cs = action.get('castSpell')
        if cs and 'spellId' in cs.get('spellId', {}):
            out.append(cs['spellId']['spellId'])
        for seq in ('strictSequence', 'sequence'):
            for a in action.get(seq, {}).get('actions', []):
                ids(a, out)
    pre, pri = [], []
    for a in rot.get('prepullActions', []):
        ids(a.get('action'), pre)
    for a in rot.get('priorityList', []):
        ids(a.get('action'), pri)
    def names(lst):
        out = []
        for i in lst:
            n = HOLY_IDS.get(i)
            if n is None:
                raise SystemExit('unknown Holy spell ID %s: add it to HOLY_IDS from the sim source' % i)
            if n not in out:
                out.append(n)
        return out
    return names(pre), names(pri)


_NAMES = {}
def spell_names(root):
    if root not in _NAMES:
        src = open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), encoding='utf-8').read()
        _NAMES[root] = {int(m.group(1)): m.group(2) for m in re.finditer(r'\{ID: (\d+), Name: "([^"]+)"', src)}
    return _NAMES[root]


def parse_apl(text, root):
    d = json.loads(text)
    groups = {g['name']: g.get('actions', []) for g in d.get('groups', [])}
    names = spell_names(root)
    def off(entry):
        return entry.get('hide') is True
    def ids(action, out, seen):
        if not isinstance(action, dict):
            return
        cond = action.get('condition')
        if cond == {'const': {'val': 'false'}}:
            return
        for kind in ('castSpell', 'channelSpell', 'castFriendlySpell'):   # Evocation is a channel (Mage); a heal on an ally (Restoration Shaman)
            cs = action.get(kind)
            if cs and 'spellId' in cs.get('spellId', {}):
                out.append(cs['spellId']['spellId'])
        md = action.get('strictMultidot') or action.get('multidot')           # Warlock dots on several enemies
        if md and 'spellId' in md.get('spellId', {}):
            out.append(md['spellId']['spellId'])
        g = action.get('groupReference', {}).get('groupName')
        if g and g not in seen:
            for e in groups.get(g, []):
                if not off(e):
                    ids(e.get('action'), out, seen | {g})
        for seq in ('strictSequence', 'sequence'):
            for a in action.get(seq, {}).get('actions', []):
                ids(a, out, seen)
        ids(action.get('schedule', {}).get('innerAction'), out, seen)
    def named(lst):
        out = []
        for i in lst:
            if i in RACIALS or i in ITEM_SPELLS:
                continue
            n = EXTRA_IDS.get(i) or names.get(i)
            if n is None:
                raise SystemExit('unknown spell ID %s: name it in EXTRA_IDS from the sim source' % i)
            if n not in out:
                out.append(n)
        return out
    pre, pri = [], []
    for e in d.get('prepullActions', []):
        if not off(e): ids(e.get('action'), pre, frozenset())
    for e in d.get('priorityList', []):
        if not off(e): ids(e.get('action'), pri, frozenset())
    return named(pre), named(pri)


def lua_list(names):
    return '{ ' + ', '.join(json.dumps(n) for n in names) + ' }'


def build(root):
    specs = []
    for cls in CLASSES:
        for key in sorted(FILES[cls]):
            path, kind, test = FILES[cls][key]
            data = open(os.path.join(root, path), 'rb').read()
            sha = hashlib.sha256(data).hexdigest()
            text = data.decode('utf-8')
            if kind == 'siml': pre, pri = parse_siml(text)
            elif kind == 'build': pre, pri = parse_build(text)
            elif kind == 'buildapl': pre, pri = parse_apl(json.dumps(json.loads(text)['player']['rotation']), root)
            else: pre, pri = parse_apl(text, root)
            br = (wowsims_scan.siml if kind == 'siml' else wowsims_scan.js)(text)
            specs.append((cls, key, path, sha, test, pre, pri, br))
    lines = [
        'local ADDON, CI = ...',
        '-- ClassIntel / Data / Rotations.lua: GENERATED by tools/import_wowsims.py, do not edit by hand.',
        '-- From WoWSims Forever (github.com/wowsims/forever, MIT; THIRD_PARTY.md) at commit ' + COMMIT + '.',
        '-- The level 60 priority list of each spec: spell names in order (first use kept), and what its',
        '-- conditions branch on (talents, spells known, auras known, mob types, gear); the conditions are not taken.',
        '-- WoWSims sims level 60 only (sim/core/constants.go CharacterLevel = 60). holy: a "test build" list.',
        'CI = CI or {}',
        'CI.Data = CI.Data or {}',
        'CI.Data.ROTATIONS = {',
        '  commit = %s,' % json.dumps(COMMIT),
    ]
    last = None
    for cls, key, path, sha, test, pre, pri, br in specs:
        if cls != last:
            if last: lines.append('  },')
            lines.append('  %s = {' % cls); last = cls
        lines.append('    %s = { file = %s, sha256 = %s, test = %s,' % (key, json.dumps(path), json.dumps(sha), 'true' if test else 'false'))
        lines.append('      opener = %s,' % lua_list(pre))
        lines.append('      priority = %s,' % lua_list(pri))
        lines.append('      talents = %s, spellsKnown = %s, aurasKnown = %s, mobTypes = %s,' % (lua_list(br['talent']), lua_list(br['spell']), lua_list(br['aura']), lua_list(br['mob'])))
        lines.append('      gear = %s },' % lua_list(br['gear']))
    lines += ['  },', '}', '']
    return '\n'.join(lines), specs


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
    text, specs = build(root)
    for cls, key, path, sha, test, pre, pri, br in specs:
        print('%-8s %-12s %s %s  opener %d, priority %d%s' % (cls, key, sha[:16], path, len(pre), len(pri), '  (test build)' if test else ''))
    if '--check' in argv:
        cur = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
        if cur != text:
            print('check: Data/Rotations.lua differs from the pinned files'); return 1
        print('check: Data/Rotations.lua matches the pinned files'); return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print('wrote', os.path.relpath(OUT))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
