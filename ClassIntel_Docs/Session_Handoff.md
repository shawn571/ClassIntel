# Session handoff

Last updated: 2026-12-19.

- **Phase:** M2. 0.2.3-m2 sent (D-011: Home page, one row per ability, wrapping and fill, probe groupIDs by index, mob log, stats by loadout). **M3 not started. Talent plan queued, not started.** 0.2.3-alpha1 waits for the test and the A-8(f) review.
- **Approved:** D-001 .. D-011. 0.2.2-alpha1 cut for private testers (D-010; A-8(f) skipped for it only); not merged to main.
- **Pending the user:** M2 fix 3 test (Reports/M2_Fix3_Report.md); A-8(f) screenshots; then 0.2.3-alpha1; decide on merging the M2 PR; approve M3.
- **Branches / PRs:** PR #1 and #2 merged. `claude/eloquent-pasteur-ijq1le` = M2 (restarted from main `ef01ee4`), PR open, not merged.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.2.3-m2 sent; ClassIntelCheck stays installed.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (166 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py` (test package); `--release` for a release (refuses a -mN version).
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
