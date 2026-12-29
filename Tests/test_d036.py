#!/usr/bin/env python3
"""ClassIntel / Tests / test_d036.py: the cloth armor rule against the user's record (D-036).
Run: python3 -I Tests/test_d036.py
"""
import os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levelsim'))
import bandsim as B   # noqa: E402

FAILS = []
def check(name, ok, detail=''):
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + str(detail)))
    if not ok: FAILS.append(name)

# known answer: a Dwarf Priest 11 in the user's E-17 record, 110 armor = 74 from items + 2 x Agility 18
got = B.CLOTH * 11 + 2 * 18
check('cloth gear armor at 11 matches the Priest record (110)', abs(got - 110) < 1e-9, got)
check('every cloth class uses it', all(B.PH['armor'][c] == B.CLOTH for c in ('MAGE', 'WARLOCK', 'PRIEST')))
got = B.MAIL * 13 + 2 * 29
check('mail still matches the Warrior record (630)', abs(got - 630) < 1e-9, got)
check('the model version moved with the cloth change', B.MODEL_VERSION == 'd036-1', B.MODEL_VERSION)
print('%d failed' % len(FAILS) if FAILS else 'all d036 checks pass')
sys.exit(1 if FAILS else 0)
