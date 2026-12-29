#!/usr/bin/env python3
"""Docs gates (D-040). Exit 1 on the first broken rule, with every failure listed.

  python3 tools/check_docs.py            the must-read set and its rules
  python3 tools/check_docs.py --commits  also: commits on the branch since main carry the trailer, no model ID

Rules:
  - must-read set (MUST_READ) <= 30 KB; Session_Handoff.md <= 3 KB; SPEC.md <= 15 KB
  - NEXT_SESSION_PROMPT.md names every must-read file and no other ClassIntel_Docs file
  - CODE_STANDING_ORDERS.md names no sister add-on's docs as its own ("EmpireIntel" never appears)
  - every test id in SPEC.md, LESSONS.md (`Tests/<file>#<text>`) and rulings.json points to a test file that holds <text>
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, 'ClassIntel_Docs')
MUST_READ = ['CODE_STANDING_ORDERS.md', 'SPEC.md', 'LESSONS.md', 'Session_Handoff.md']
LIMITS = {'_must_read': 30 * 1024, 'Session_Handoff.md': 3 * 1024, 'SPEC.md': 15 * 1024}
TEST_ID = re.compile(r'`?(Tests/[\w.]+)#([^`|]+?)`?(?=\s*(?:\||$|,|;))', re.M)


def size(root, name):
    return os.path.getsize(os.path.join(root, 'ClassIntel_Docs', name))


def test_ref_ok(root, ref):
    """'Tests/x.lua#some text' -> True when the file exists and holds the text."""
    if '#' not in ref:
        return False
    path, text = ref.split('#', 1)
    full = os.path.join(root, path)
    if not os.path.isfile(full):
        return False
    return text.strip() in open(full, encoding='utf-8').read()


def check(root=ROOT):
    errs = []
    docs = os.path.join(root, 'ClassIntel_Docs')
    for n in MUST_READ:
        if not os.path.isfile(os.path.join(docs, n)):
            errs.append('missing must-read file ' + n)
    if errs:
        return errs
    total = sum(size(root, n) for n in MUST_READ)
    if total > LIMITS['_must_read']:
        errs.append('must-read set is %d bytes, over %d' % (total, LIMITS['_must_read']))
    for n in ('Session_Handoff.md', 'SPEC.md'):
        if size(root, n) > LIMITS[n]:
            errs.append('%s is %d bytes, over %d' % (n, size(root, n), LIMITS[n]))
    prompt = os.path.join(docs, 'NEXT_SESSION_PROMPT.md')
    if not os.path.isfile(prompt):
        errs.append('missing NEXT_SESSION_PROMPT.md')
    else:
        p = open(prompt, encoding='utf-8').read()
        for n in MUST_READ:
            if n not in p:
                errs.append('NEXT_SESSION_PROMPT.md does not name ' + n)
        for n in re.findall(r'([\w-]+\.md)', p):
            if n not in MUST_READ and n != 'NEXT_SESSION_PROMPT.md':
                errs.append('NEXT_SESSION_PROMPT.md names a file outside the must-read set: ' + n)
    so = open(os.path.join(docs, 'CODE_STANDING_ORDERS.md'), encoding='utf-8').read()
    if 'EmpireIntel' in so:
        errs.append('CODE_STANDING_ORDERS.md still holds EmpireIntel text')
    for n in ('SPEC.md', 'LESSONS.md'):
        text = open(os.path.join(docs, n), encoding='utf-8').read()
        refs = [m.group(1) + '#' + m.group(2) for m in TEST_ID.finditer(text)]
        if n == 'SPEC.md' and not refs:
            errs.append('SPEC.md has no acceptance test ids')
        for r in refs:
            if not test_ref_ok(root, r):
                errs.append('%s test id not found: %s' % (n, r))
    rp = os.path.join(docs, 'rulings.json')
    if os.path.isfile(rp):
        for r in json.load(open(rp, encoding='utf-8'))['rulings']:
            t = r.get('test')
            if t != 'manual' and not test_ref_ok(root, t or ''):
                errs.append('ruling %s test not found: %s' % (r.get('id'), t))
    return errs


def check_commits(root=ROOT):
    errs = []
    out = subprocess.run(['git', '-C', root, 'log', '--format=%H%x00%B%x01', 'origin/main..HEAD'],
                         capture_output=True, text=True)
    if out.returncode != 0:
        return ['git log failed: ' + out.stderr.strip()]
    for entry in out.stdout.split('\x01'):
        if not entry.strip():
            continue
        sha, body = entry.strip().split('\x00', 1)
        if 'Co-Authored-By:' not in body:
            errs.append('commit %s has no Co-Authored-By trailer' % sha[:7])
        if re.search(r'claude-(opus|sonnet|haiku|fable)-\d', body):
            errs.append('commit %s names a model ID' % sha[:7])
    return errs


def main(argv):
    errs = check()
    if '--commits' in argv:
        errs += check_commits()
    for e in errs:
        print('FAIL', e)
    if not errs:
        total = sum(size(ROOT, n) for n in MUST_READ)
        print('docs: must-read set %d bytes (limit %d); every test id found' % (total, LIMITS['_must_read']))
    return 1 if errs else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
