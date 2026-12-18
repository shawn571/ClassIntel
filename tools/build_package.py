#!/usr/bin/env python3
"""Builds and VERIFIES the ClassIntel test package: one zip holding the add-on folders named below.

Pattern from EmpireIntel tools/build_package.py (MIT, same author). Checks that every file a TOC names exists, every
shipped text file is ASCII with LF endings, Media/ holds only .tga files of at most 64 KB, both TOCs carry the same
version, and the zip holds exactly the listed files, byte for byte. Fixed timestamps, so the same tree gives the
same sha256.
Usage (from the repository root):  python3 tools/build_package.py  -> dist/ClassIntel_M1_v<version>.zip
"""
import hashlib, os, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDONS = ['ClassIntel', 'ClassIntelCheck']

def fail(msg):
    print('PACKAGE ERROR:', msg)
    sys.exit(1)

def files_of(addon):
    folder = os.path.join(ROOT, addon)
    toc = os.path.join(folder, addon + '.toc')
    listed, version = [], None
    for line in open(toc, encoding='ascii').read().splitlines():
        s = line.strip()
        if s.startswith('## Version:'):
            version = s.split(':', 1)[1].strip()
        if s and not s.startswith('#'):
            if '\\' in s:
                fail('backslash in TOC path: ' + s)
            listed.append(s)
    shipped = [addon + '.toc', 'README.txt'] + listed
    for rel in shipped:
        path = os.path.join(folder, rel)
        if not os.path.isfile(path):
            fail('missing file named by the TOC: ' + addon + '/' + rel)
        data = open(path, 'rb').read()
        if any(b > 127 for b in data):
            fail('non-ASCII byte in ' + addon + '/' + rel)
        if b'\r' in data:
            fail('CR line ending in ' + addon + '/' + rel)
    mdir = os.path.join(folder, 'Media')
    if os.path.isdir(mdir):
        for n in sorted(os.listdir(mdir)):
            if not n.lower().endswith('.tga'):
                fail('only .tga files may be in Media/: ' + n)
            if os.path.getsize(os.path.join(mdir, n)) > 65536:
                fail('texture larger than 64 KB: ' + n)
            shipped.append('Media/' + n)
    return [(addon, rel) for rel in shipped], version

def main():
    allfiles, versions = [], set()
    for a in ADDONS:
        f, v = files_of(a)
        allfiles += f
        versions.add(v)
    if len(versions) != 1:
        fail('the TOC versions differ: ' + ', '.join(sorted(str(v) for v in versions)))
    version = versions.pop()
    os.makedirs(os.path.join(ROOT, 'dist'), exist_ok=True)
    out = os.path.join(ROOT, 'dist', 'ClassIntel_M1_v' + version + '.zip')
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for addon, rel in allfiles:
            info = zipfile.ZipInfo(addon + '/' + rel, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, open(os.path.join(ROOT, addon, rel), 'rb').read())
    with zipfile.ZipFile(out) as z:
        names = z.namelist()
        if sorted(names) != sorted(a + '/' + r for a, r in allfiles):
            fail('zip content differs from the file list')
        for n in names:
            if z.read(n) != open(os.path.join(ROOT, n), 'rb').read():
                fail('zip copy differs for ' + n)
    digest = hashlib.sha256(open(out, 'rb').read()).hexdigest()
    print('built', os.path.relpath(out, ROOT), 'version', version, len(names), 'files, sha256', digest)
    for n in sorted(names):
        print('  ', n)

if __name__ == '__main__':
    main()
