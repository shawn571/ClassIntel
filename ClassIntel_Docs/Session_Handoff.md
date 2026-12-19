# Session handoff

Last updated: 2026-12-19.

- **Phase:** M3. M2 merged (PR #3, `345b552`, D-013). 0.3.0-m3 sent: How to play (WoWSims pin `784897e`, Method and Warcraft Tavern guide steps). **M4 not started. Talent plan queued, not started.** No alpha until M3 is tested.
- **Approved:** D-001 .. D-013. 0.2.2-alpha1 cut for private testers (D-010; A-8(f) skipped for it only); not merged to main.
- **Pending the user:** M3 test (Reports/M3_Report.md); decide on merging the M2 PR; approve M3.
- **Branches / PRs:** PR #1 and #2 merged. PR #3 merged. `claude/eloquent-pasteur-ijq1le` = M3 (from main `345b552`), PR to open.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.3.0-m3 sent; ClassIntelCheck stays installed.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (203 pass); `python3 tools/import_wowsims.py <checkout> --check`; `python3 tools/build_package.py --check`; `python3 tools/build_package.py` (test package); `--release` for a release (refuses a -mN version).
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
