#!/usr/bin/env python3
"""ClassIntel / Tests / test_import.py: the WoWSims .apl.json reader (tools/import_wowsims.py parse_apl), on a tiny
made-up list. Run: python3 -I Tests/test_import.py"""
import json, os, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
import import_wowsims as w

root = tempfile.mkdtemp()
os.makedirs(os.path.join(root, 'sim/core/spelldata'))
with open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), 'w') as f:
    for i, n in [(1, 'Alpha'), (2, 'Beta'), (3, 'Gamma'), (4, 'Delta'), (5, 'Hidden'), (6, 'Never')]:
        f.write('\t{ID: %d, Name: "%s", School: 1},\n' % (i, n))
apl = {
    'prepullActions': [{'action': {'castSpell': {'spellId': {'spellId': 1}}}}],
    'priorityList': [
        {'hide': True, 'action': {'castSpell': {'spellId': {'spellId': 5}}}},
        {'action': {'condition': {'const': {'val': 'false'}}, 'castSpell': {'spellId': {'spellId': 6}}}},
        {'action': {'groupReference': {'groupName': 'G'}}},
        {'action': {'castSpell': {'spellId': {'spellId': 20572}}}},              # a racial
        {'action': {'castSpell': {'spellId': {'itemId': 13442}}}},               # an item
        {'action': {'strictSequence': {'actions': [{'castSpell': {'spellId': {'spellId': 3}}}, {'castSpell': {'spellId': {'spellId': 12723}}}]}}},
        {'action': {'schedule': {'innerAction': {'castSpell': {'spellId': {'spellId': 4}}}}}},
        {'action': {'castSpell': {'spellId': {'spellId': 2}}}},
    ],
    'groups': [{'name': 'G', 'actions': [{'action': {'castSpell': {'spellId': {'spellId': 2}}}}, {'hide': True, 'action': {'castSpell': {'spellId': {'spellId': 5}}}}]}],
}
pre, pri = w.parse_apl(json.dumps(apl), root)
fails = 0
def eq(a, b, what):
    global fails
    if a != b: fails += 1; print('FAIL', what, a, '!=', b)
eq(pre, ['Alpha'], 'opener')
eq(pri, ['Beta', 'Gamma', 'Sweeping Strikes', 'Delta'], 'priority: hidden, constant-false, racial and item skipped; groups, sequences, schedules expanded; first use kept')
# a channelled spell (the Mage lists' Evocation) counts as a step, inside a group's sequence too
ch = {'priorityList': [{'action': {'groupReference': {'groupName': 'E'}}}, {'action': {'castSpell': {'spellId': {'spellId': 2}}}}],
      'groups': [{'name': 'E', 'actions': [{'action': {'strictSequence': {'actions': [{'castSpell': {'spellId': {'spellId': 1259705}}},
        {'channelSpell': {'spellId': {'spellId': 4}}}]}}}]}]}
eq(w.parse_apl(json.dumps(ch), root)[1], ['Delta', 'Beta'], 'channelSpell read; the Skyborne racial skipped')
try:
    w.parse_apl(json.dumps({'priorityList': [{'action': {'castSpell': {'spellId': {'spellId': 99}}}}]}), root)
    fails += 1; print('FAIL an unknown ID must stop the import')
except SystemExit:
    pass
# a siml list (D-023 Hunter): `channel` is a step, a cheaper `_rankN` is the same spell, the game's names win
siml = 'siml 1\npriority:\n  cast hunters_mark if x\n  channel volley if n >= 4\n  cast serpent_sting_rank4 if not y\n  multidot(serpent_sting, max_dots=3)\n  cast multi_shot\n'
eq(w.parse_siml(siml)[1], ["Hunter's Mark", 'Volley', 'Serpent Sting', 'Multi-Shot'], 'channel read, _rank4 folded, Hunter names')
print('%d passed, %d failed' % (5 - fails, fails))
sys.exit(1 if fails else 0)
