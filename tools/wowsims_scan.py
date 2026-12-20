#!/usr/bin/env python3
"""ClassIntel / tools / wowsims_scan.py (M3 part 1, D-014; ours, MIT)

Lists, for every rotation list in a WoWSims Forever checkout, what it branches on: talents, spells known, auras
known, the target's mob type, and gear (items, item swaps). Read-only; prints Markdown.

  python3 tools/wowsims_scan.py WOWSIMS_DIR > ClassIntel_Docs/WoWSims_Branches.md
"""
import json, os, re, sys

def siml(text):
    body = '\n'.join(l for l in text.splitlines() if not l.lstrip().startswith('//'))
    return {
        'talent': sorted(set(re.findall(r'talent_(?:is_known|rank)\((\w+)\)', body))),   # talent_rank: Enhancement Shaman
        'spell': sorted(set(s for s in re.findall(r'spell\(([\w.]+)\)\.is_known', body) if not s.startswith('item.'))),
        'aura': sorted(set(re.findall(r'aura\((\w+)\)\.is_known', body))),
        'mob': sorted(set(re.findall(r'target_is_mob_type\((\w+)\)', body))),
        'gear': sorted(set(re.findall(r'item\.(\w+)', body)) | ({'item_swap'} if 'item_swap' in body else set())),
    }

def walk(o, out):
    if isinstance(o, dict):
        for k, v in o.items():
            if k == 'talentIsKnown':
                t = v.get('talentId', {}); out['talent'].add('%s%s' % (t.get('spellId'), ' r%s' % t['rank'] if 'rank' in t else ''))
            elif k == 'spellIsKnown':
                out['spell'].add(str(v.get('spellId', {}).get('spellId')))
            elif k == 'auraIsKnown':
                out['aura'].add(str(v.get('auraId', {}).get('spellId')))
            elif k in ('targetIsMobType',):
                out['mob'].add(str(v.get('mobType', v)))
            elif k == 'itemId' and isinstance(v, int):
                out['gear'].add('item %d' % v)
            elif k == 'itemSwap':
                out['gear'].add('item_swap')
            walk(v, out)
    elif isinstance(o, list):
        for x in o:
            walk(x, out)

def js(text):
    d = json.loads(text)
    rot = d.get('player', {}).get('rotation', d) if 'player' in d else d
    out = {k: set() for k in ('talent', 'spell', 'aura', 'mob', 'gear')}
    walk(rot, out)
    return {k: sorted(v) for k, v in out.items()}

def lists(root):
    base = os.path.join(root, 'ui', 'specs')
    for dirpath, _, files in os.walk(base):
        for f in sorted(files):
            p = os.path.join(dirpath, f)
            rel = os.path.relpath(p, base)
            if '/apls/' in '/' + rel or '/rotations/' in '/' + rel:
                yield rel, p
            elif rel.endswith('.build.json'):
                yield rel, p

def main(argv):
    root = argv[1]
    print('| File | Talents | Spells known | Auras known | Mob type | Gear |')
    print('|---|---|---|---|---|---|')
    for rel, p in sorted(lists(root)):
        text = open(p, encoding='utf-8').read()
        r = siml(text) if p.endswith('.siml') else js(text)
        cell = lambda k: ', '.join(r[k]) or '-'
        print('| %s | %s | %s | %s | %s | %s |' % (rel, cell('talent'), cell('spell'), cell('aura'), cell('mob'), cell('gear')))

if __name__ == '__main__':
    sys.exit(main(sys.argv))
