# Session handoff

Last updated: 2026-12-24.

## Now
- **Phase:** M3 (How to play, every class built; sim work alongside). 0.3.24-m3 (D-038: Forever-page race and quest spells, trainer list wins, real row sources) sent; waiting for the user's in-game results. **Start nothing new until they arrive** (D-037, D-038).
- **Installed (the user, 2026-12-24):** 0.3.23-m3 (`f5d047a`, sha256 `86ae00e5…201f98`) on live (`_forever_`) and the PTR (`_classic_beta_`, 1.60.2), checked file by file; the user rebuilt the same sha256 and ran 437 Lua tests. ClassIntelCheck stays installed.
- **Tests underway (the user):** spells due before a trainer visit, weapon master window, class trainer, buying a spell, `/cicheck` on Priest 19 (cloth), Rogue 19 and Druid 11 (leather), fights (E-19), PTR load and pages. Steps: Reports/D037_Report.md; the D-038 checks in Reports/D038_Report.md.
- **When the results come:** fix what fails (regression test, audit, a new version), then fit what the readings allow: leather armor (Rogue, Druid), the Priest +10 health / -60 mana offset (Priest 19, `fit_stats.py`).

## Branches and PRs
- main `345b552` (M2). PR #1, #2, #3 merged.
- `claude/eloquent-pasteur-ijq1le` = M3, open as **PR #4**, not merged; merges only on the user's word.

## Versions
- Every zip sent is in `ClassIntel_Docs/Release/shipped.json`; `tools/build_package.py` refuses a changed zip under a sent name (`--record` when a zip is sent, `--diff OLD.zip` for proof of what changed).
- Last three: 0.3.22-m3 (D-036), 0.3.23-m3 (D-037, includes D-036), 0.3.24-m3 (D-038).
- Releases: 0.2.2-alpha1 (D-010), 0.3.25 (D-039). Screenshots are replaced by the text review (`/cicheck` saves the pages' text); releases no longer wait for 1.60.2 (D-039).

## Decisions
D-001 .. D-039 in Decisions.md, with the user's words. Rules learned from misses: LESSONS.md (standing orders Part A item 9).

## Open, not started
- M4 (Role cards), M5 (gear), Talent plan Phase 0: queued.
- The "when an enemy reaches you" step per ranged class (D-025).
- Sim: the band fit's way of playing should come from E-19's recorded casts (TODO, D-036). No full band run until the pilot passes and E-19 calibrates enemy damage. The Ret level 60 gap waits for the user's word.
- BiSIntel API (Q-02b): a BiSIntel milestone.

## Checks
- Lua: `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (446 pass).
- Python, each with `python3 -I -B`: `Tests/test_d030.py`, `test_d034.py`, `test_d035.py`, `test_d036.py`, `test_bandsim.py` (about 20 min), `test_band2.py` (about 10 min), `test_import.py`, `test_levelsim.py`, `test_fightlen.py`, `test_fitstats.py`, `test_build.py`, `test_learn_wiki.py`.
- Build: `python3 tools/build_package.py --check` (test package, both folders); `--release` for a release (refuses a `-mN` version).

## History
Per decision in Decisions.md, per package in Changelog.md, per part in Reports/. The previous long-form handoff is in git history (before this commit).
