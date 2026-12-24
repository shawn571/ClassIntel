#!/usr/bin/env python3
"""D-040: tools/check_docs.py on made-up repos (known answers), then on this repo."""
import json
import os
import shutil
import sys
import tempfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import check_docs as cd  # noqa: E402

fails = 0


def check(what, ok, extra=''):
    global fails
    print(('ok   ' if ok else 'FAIL ') + what + ('' if ok else ' ' + str(extra)))
    if not ok: fails += 1


def repo(spec='| R-1 | x | `Tests/t.lua#hello` |\n', handoff='now\n', so='orders\n', prompt=None, big=0, rulings=None):
    d = tempfile.mkdtemp()
    os.makedirs(os.path.join(d, 'ClassIntel_Docs')); os.makedirs(os.path.join(d, 'Tests'))
    open(os.path.join(d, 'Tests', 't.lua'), 'w').write("T.describe('hello world')\n")
    w = lambda n, s: open(os.path.join(d, 'ClassIntel_Docs', n), 'w').write(s)
    w('SPEC.md', spec); w('Session_Handoff.md', handoff); w('CODE_STANDING_ORDERS.md', so); w('LESSONS.md', 'x' * big)
    w('NEXT_SESSION_PROMPT.md', prompt if prompt is not None else ' '.join(cd.MUST_READ))
    if rulings is not None: w('rulings.json', json.dumps({'rulings': rulings}))
    return d


d = repo(); check('a good repo passes', cd.check(d) == [], cd.check(d)); shutil.rmtree(d)
d = repo(big=31 * 1024); e = cd.check(d); check('a must-read set over 30 KB fails', any('must-read set' in x for x in e), e); shutil.rmtree(d)
d = repo(handoff='x' * 3100); e = cd.check(d); check('Session_Handoff over 3 KB fails', any('Session_Handoff' in x for x in e), e); shutil.rmtree(d)
d = repo(spec='| R-1 | x | `Tests/t.lua#nope` |\n'); e = cd.check(d); check('a SPEC test id with no match fails', any('not found' in x for x in e), e); shutil.rmtree(d)
d = repo(spec='| R-1 | x | `Tests/gone.lua#hello` |\n'); e = cd.check(d); check('a SPEC test id naming a missing file fails', any('not found' in x for x in e), e); shutil.rmtree(d)
d = repo(spec='no ids\n'); e = cd.check(d); check('a SPEC with no test ids fails', any('no acceptance' in x for x in e), e); shutil.rmtree(d)
w_l = None
d = repo(); open(os.path.join(d, 'ClassIntel_Docs', 'LESSONS.md'), 'w').write('| x | y | `Tests/t.lua#absent` |\n'); e = cd.check(d)
check('a LESSONS test id not found fails', any('LESSONS.md' in x for x in e), e); shutil.rmtree(d)
d = repo(so='Read EmpireIntel as ClassIntel\n'); e = cd.check(d); check('EmpireIntel text in the standing orders fails', any('EmpireIntel' in x for x in e), e); shutil.rmtree(d)
d = repo(prompt='Read SPEC.md and Decisions.md'); e = cd.check(d)
check('a prompt naming a file outside the set, or missing one, fails', any('outside' in x for x in e) and any('does not name' in x for x in e), e); shutil.rmtree(d)
d = repo(rulings=[{'id': 'D-1', 'test': 'manual'}, {'id': 'D-2', 'test': 'Tests/t.lua#hello'}]); check('rulings: manual and a found test pass', cd.check(d) == [], cd.check(d)); shutil.rmtree(d)
d = repo(rulings=[{'id': 'D-3', 'test': 'Tests/t.lua#absent'}]); e = cd.check(d); check('rulings: a test id not found fails', any('D-3' in x for x in e), e); shutil.rmtree(d)
check('this repo passes', cd.check() == [], cd.check())
print('%d failed' % fails)
sys.exit(1 if fails else 0)
