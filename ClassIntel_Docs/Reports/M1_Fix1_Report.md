# M1 fix 1 report - live-test bugs (2026-12-19), package 0.1.1-m1

**Your M1 result recorded (D-003):** E-01..E-06, E-08, E-09, E-11, E-13 pass on a level 60 Ret Paladin [reported].

**Fixed on the M1 branch (PR #2), each with a regression test that fails on the PR #2 code (shown: 8 fail there, all pass now):**
1. **E-07 at the cap is n/a:** level >= `GetMaxPlayerLevel()` (else 60) with no future spells = "n/a, nothing left to learn". Below the cap it stays a fail.
2. **E-10 waits for the weapon:** an empty stats table means "not loaded". The probe asks the client to load the item, saves the estimate as a fallback, then reads again on `GET_ITEM_INFO_RECEIVED` for that item. It saves `path` (which call worked: `C_Item.GetItemStats`, `GetItemStats` or the UnitDamage estimate), `first` (the first result) and `retry` (the trigger). Chat says when the second read happens.
3. **Reproducible zip:** cause [inferred]: Python writes the host OS into each zip entry, and compressed bytes depend on the zlib version, so another machine gives another sha256 from the same files. Now: sorted, uncompressed entries with fixed headers. `python3 tools/build_package.py --check` builds twice and compares. The same sha256 on Python 3.11, 3.12 and 3.13, with the platform faked as Windows, and from a fresh clone of the branch. The build prints a sha256 per file, so content can be compared too. `.gitattributes` keeps LF line endings on Windows.
4. **/reload is enough:** standing orders Part A item 6 (your words); READMEs, Evidence_Plan and this package say `/reload`; a static test fails if a shipped file says "restart".

**Audit (correct answers reported as failures):** E-05 below level 10 with no talents was "fail", now n/a. E-03 was "fail" if Forever knows none of the classic IDs, but that is the answer: now pass with the counts. One the other way round: E-04 at level 10+ with no talents said "pass-no-config"; now fail. Nothing else found: E-06/E-10 n/a cases, E-08, E-14 checked.

**Checks:** 50 tests on Lua 5.1 and 5.3 pass; 4 mutations of the new code caught.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the level 60 Paladin: wait for `run N saved`. If chat also says `weapon check read again after the item loaded`, that is the fix for bug 2 at work.
3. Type `/reload`, wait 5 s, and type `/cicheck`.
4. Then do your combat and low-level runs as planned; send `ClassIntelCheck.lua` (expected: E-07 `n/a` at 60; E-10 `pass` with `path`, or `fallback` and then `retry` in the file).
5. Your reviewer can rebuild with `python3 tools/build_package.py --check` and compare the sha256 below.

## Reply to send
> 0.1.1-m1 tested. File attached. E-07: <..>. E-10: <path / retry>. Combat: <..>. Low level: <..>. Errors: <none / text>.

## Package block
- version: 0.1.1-m1 (ClassIntel and ClassIntelCheck)
- matches main? no: main is efeea4a; this is PR #2
- reload or restart: `/reload`
- install steps: replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- rollback: put back the 0.1.0-m1 folders (commit 1613416), or delete both folders, then `/reload`
- file: `ClassIntel_M1_v0.1.1-m1.zip`, sha256 in the chat reply
