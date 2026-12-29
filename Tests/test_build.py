"""D-033: the build tool accepts a multi-version Interface line and refuses a bad one."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools'))
import build_package as BP  # noqa: E402

fails = 0
def check(name, ok, got=None):
    global fails
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else '  got: %r' % (got,)))
    if not ok: fails += 1

def refused(value):
    try:
        BP.check_interface('X', value)
    except SystemExit:
        return True
    return False

check('"16001, 16002" is accepted', BP.check_interface('X', ' 16001, 16002') == ['16001', '16002'])
check('"16002,16001,11507" is accepted (any order, more numbers)', BP.check_interface('X', '16002,16001,11507') == ['16002', '16001', '11507'])
check('"16001" alone is refused (the PTR would not load it)', refused(' 16001'))
check('a number twice is refused', refused('16001, 16001, 16002'))
check('a 4- or 6-digit number is refused', refused('1600, 16002') and refused('160010, 16002'))
check('words are refused', refused('16001, ptr'))
check('both shipped TOCs pass', all(BP.files_of(a) for a in ('ClassIntel', 'ClassIntelCheck')))
print('all build checks pass' if not fails else '%d FAILED' % fails)
sys.exit(1 if fails else 0)
