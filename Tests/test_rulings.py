#!/usr/bin/env python3
"""D-040: every owner ruling in ClassIntel_Docs/rulings.json has a test, or is marked manual (kind and test both).
No decision of the archive is without a ruling."""
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import check_docs as cd  # noqa: E402

fails = 0


def check(what, ok, extra=''):
    global fails
    print(('ok   ' if ok else 'FAIL ') + what + ('' if ok else ' ' + str(extra)))
    if not ok: fails += 1


def problems(rulings, root=ROOT):
    bad = []
    for r in rulings:
        t, k = r.get('test'), r.get('kind')
        if not r.get('id') or not r.get('ruling'): bad.append('%s: no id or text' % r.get('id'))
        elif t == 'manual' and k != 'manual': bad.append('%s: test "manual" but not marked manual' % r['id'])
        elif k == 'manual' and t != 'manual': bad.append('%s: marked manual but names a test' % r['id'])
        elif t != 'manual' and not cd.test_ref_ok(root, t or ''): bad.append('%s: test not found: %s' % (r['id'], t))
    return bad


# known answers
check('a found test passes', problems([{'id': 'X', 'ruling': 'r', 'kind': 'test', 'test': 'Tests/test_rulings.py#known answers'}]) == [])
check('"manual" without kind manual fails', len(problems([{'id': 'X', 'ruling': 'r', 'kind': 'test', 'test': 'manual'}])) == 1)
check('kind manual with a test fails', len(problems([{'id': 'X', 'ruling': 'r', 'kind': 'manual', 'test': 'Tests/x#y'}])) == 1)
check('a test that does not exist fails', len(problems([{'id': 'X', 'ruling': 'r', 'kind': 'test', 'test': 'Tests/test_rulings.py#' + 'no such ' + 'words'}])) == 1)
# this repo
data = json.load(open(os.path.join(ROOT, 'ClassIntel_Docs', 'rulings.json'), encoding='utf-8'))['rulings']
p = problems(data)
check('every ruling has a test or is manual', p == [], p)
arch = os.path.join(ROOT, 'ClassIntel_Docs', 'archive', 'Decisions.md')
ids = sorted(set(re.findall(r'^## (D-\d{3})', open(arch, encoding='utf-8').read(), re.M))) if os.path.isfile(arch) else []
have = {r['id'] for r in data}
check('every archived decision has at least one ruling', ids and not [i for i in ids if i not in have], [i for i in ids if i not in have])
print('%d failed' % fails)
sys.exit(1 if fails else 0)
