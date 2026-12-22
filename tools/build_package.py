#!/usr/bin/env python3
"""Builds and VERIFIES the ClassIntel test package: one zip holding the add-on folders named below.

Pattern from EmpireIntel tools/build_package.py (MIT, same author). Checks that every file a TOC names exists, every
shipped text file is ASCII with LF endings, Media/ holds only .tga files of at most 64 KB, both TOCs carry the same
version, and the zip holds exactly the listed files, byte for byte.

Reproducible (the user's M1 report: a rebuild on another machine gave another sha256): the same files give the same
zip on any OS and Python. Entries are sorted, STORED (no compression: deflate bytes depend on the zlib version),
with a fixed date, create_system 3, create_version / extract_version 20 and mode 0644 (Python records the host OS
and its own defaults otherwise). The build fails if a file has CR line endings (a Windows checkout without
.gitattributes). It also prints a manifest (sha256 per file) to compare content when zips differ.
Usage (from the repository root):
  python3 tools/build_package.py           -> dist/ClassIntel_<milestone>_v<version>.zip (milestone from the version: 0.2.0-m2 -> M2)
  python3 tools/build_package.py --check   builds twice and fails unless both sha256 match
  --diff OLD.zip   lists each file added, removed or changed against OLD.zip (byte proof)
  --record         adds the built zip to ClassIntel_Docs/Release/shipped.json once it is sent; a listed name
                   never builds to a different sha256 (D-035)
  python3 tools/build_package.py --release [--check]   the release zip (standing orders A-8, D-009):
      ClassIntel only (never ClassIntelCheck); fails if the version carries a milestone (-mN), if any shipped file
      names ClassIntelCheck or /cicheck, or if the release tests fail (Tests/run.lua test_release: banned words,
      every visible page ready, the welcome on a class with no data). Output: dist/ClassIntel_v<version>.zip.
      Before any release the user sends one screenshot per screen on a supported and an unsupported class (A-8f).
"""
import re
import hashlib, json, os, shutil, subprocess, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDONS = ['ClassIntel', 'ClassIntelCheck']
RELEASE_ADDONS = ['ClassIntel']

def fail(msg):
    print('PACKAGE ERROR:', msg)
    sys.exit(1)

# D-033: one TOC loads on live (1.60.1, 16001) and the 1.60.2 PTR (16002): "## Interface: 16001, 16002"
NEEDED_INTERFACES = ('16001', '16002')

def check_interface(addon, value):
    """The Interface line is a comma-separated list of 5-digit numbers, with no repeats, holding every NEEDED one."""
    parts = [p.strip() for p in value.split(',')]
    if not parts or any(not (p.isdigit() and len(p) == 5) for p in parts):
        fail('%s.toc: Interface must be 5-digit numbers separated by commas, not %r' % (addon, value.strip()))
    if len(set(parts)) != len(parts):
        fail('%s.toc: Interface lists a number twice: %r' % (addon, value.strip()))
    missing = [n for n in NEEDED_INTERFACES if n not in parts]
    if missing:
        fail('%s.toc: Interface lacks %s' % (addon, ', '.join(missing)))
    return parts

def files_of(addon):
    folder = os.path.join(ROOT, addon)
    toc = os.path.join(folder, addon + '.toc')
    listed, version, interface = [], None, None
    for line in open(toc, encoding='ascii').read().splitlines():
        s = line.strip()
        if s.startswith('## Version:'):
            version = s.split(':', 1)[1].strip()
        if s.startswith('## Interface:'):
            interface = check_interface(addon, s.split(':', 1)[1])
        if s and not s.startswith('#'):
            if '\\' in s:
                fail('backslash in TOC path: ' + s)
            listed.append(s)
    if interface is None:
        fail(addon + '.toc has no ## Interface line')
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

def release_checks(allfiles, version):
    if re.search(r'-m\d+$', version):
        fail('a release version may not carry a milestone (-mN): ' + version)
    for a, rel in allfiles:
        if a != 'ClassIntel':
            fail('the release zip holds only ClassIntel, not ' + a)
        if rel.endswith(('.lua', '.toc', '.txt')):
            low = open(os.path.join(ROOT, a, rel), 'rb').read().decode('ascii').lower()
            for word in ('classintelcheck', 'cicheck'):
                if word in low:
                    fail(a + '/' + rel + ' names ' + word)
    lua = shutil.which('lua5.1') or shutil.which('lua')
    if not lua:
        fail('no lua5.1 to run the release tests')
    r = subprocess.run([lua, 'Tests/run.lua', 'test_release'], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-3000:])
        fail('the release tests failed')
    print('release: ClassIntel only, no probe names, release tests pass')

def main():
    release = '--release' in sys.argv
    allfiles, versions = [], set()
    for a in (RELEASE_ADDONS if release else ADDONS):
        f, v = files_of(a)
        allfiles += f
        versions.add(v)
    if len(versions) != 1:
        fail('the TOC versions differ: ' + ', '.join(sorted(str(v) for v in versions)))
    version = versions.pop()
    if release:
        release_checks(allfiles, version)
    os.makedirs(os.path.join(ROOT, 'dist'), exist_ok=True)
    ms = re.search(r'-m(\d+)$', version)
    if release:
        out = os.path.join(ROOT, 'dist', 'ClassIntel_v' + version + '.zip')
    else:
        out = os.path.join(ROOT, 'dist', 'ClassIntel_' + ('M' + ms.group(1) if ms else 'pkg') + '_v' + version + '.zip')
    entries = sorted((a + '/' + r, os.path.join(ROOT, a, r)) for a, r in allfiles)
    # D-035 (BiSIntel lesson 5): a version that was sent never changes. Build beside the old zip first, then refuse a
    # different zip under a name in the shipped ledger, keeping the zip that was sent.
    tmp = out + '.new'
    digest = build(tmp, entries)
    ledger = json.load(open(LEDGER)) if os.path.exists(LEDGER) else {'shipped': {}}
    sent = ledger['shipped'].get(os.path.basename(out))
    if sent and sent != digest:
        os.remove(tmp)
        fail('%s was sent as sha256 %s; these files give %s. A changed shipped file needs a new version in both TOCs '
             '(see --diff for what changed).' % (os.path.basename(out), sent, digest))
    os.replace(tmp, out)
    if '--diff' in sys.argv:
        old_zip = sys.argv[sys.argv.index('--diff') + 1]
        for line in diff_zip(old_zip, out): print('diff:', line)
    if '--record' in sys.argv:
        ledger['shipped'][os.path.basename(out)] = digest
        ledger['shipped'] = dict(sorted(ledger['shipped'].items()))
        with open(LEDGER, 'w') as f: json.dump(ledger, f, indent=1); f.write('\n')
        print('recorded as shipped:', os.path.basename(out), digest)
    if '--check' in sys.argv:
        again = build(out + '.check', entries)
        os.remove(out + '.check')
        if again != digest:
            fail('two builds differ: ' + digest + ' vs ' + again)
        print('check: two builds give the same sha256')
    print('built', os.path.relpath(out, ROOT), 'version', version, len(entries), 'files, sha256', digest)
    for name, path in entries:
        print('  ', hashlib.sha256(open(path, 'rb').read()).hexdigest()[:16], name)

LEDGER = os.path.join(ROOT, 'ClassIntel_Docs', 'Release', 'shipped.json')

def diff_zip(old_path, new_path):
    """Byte proof of what changed between two zips: each file added, removed or different (sha256), or 'no change'."""
    def files(p):
        with zipfile.ZipFile(p) as z:
            return {n: hashlib.sha256(z.read(n)).hexdigest() for n in z.namelist()}
    a, b = files(old_path), files(new_path)
    out = ['added ' + n for n in sorted(set(b) - set(a))] + ['removed ' + n for n in sorted(set(a) - set(b))]
    out += ['changed ' + n for n in sorted(set(a) & set(b)) if a[n] != b[n]]
    return out or ['no change: every file is byte for byte the same']

def build(out, entries):
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_STORED) as z:
        for name, path in entries:
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_STORED
            info.create_system = 3
            info.create_version = 20
            info.extract_version = 20
            info.external_attr = 0o644 << 16
            z.writestr(info, open(path, 'rb').read())
    with zipfile.ZipFile(out) as z:
        names = z.namelist()
        if names != [n for n, _ in entries]:
            fail('zip content differs from the file list')
        for (n, path) in entries:
            if z.read(n) != open(path, 'rb').read():
                fail('zip copy differs for ' + n)
    return hashlib.sha256(open(out, 'rb').read()).hexdigest()

if __name__ == '__main__':
    main()
