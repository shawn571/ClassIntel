# Session handoff

Last updated: 2026-12-19.

- **Phase:** M2. 0.2.4-m2 sent (D-012: Trainer section on My kit and Home, Ready now = available only, row-count fix, secret-safe mob log, E-16 line after every run). **M3 not started. Talent plan queued, not started.** 0.2.3-alpha1 not cut (D-012).
- **Approved:** D-001 .. D-012. 0.2.2-alpha1 cut for private testers (D-010; A-8(f) skipped for it only); not merged to main.
- **Pending the user:** M2 fix 4 test (Reports/M2_Fix4_Report.md); decide on merging the M2 PR; approve M3.
- **Branches / PRs:** PR #1 and #2 merged. `claude/eloquent-pasteur-ijq1le` = M2 (restarted from main `ef01ee4`), PR open, not merged.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.2.4-m2 sent; ClassIntelCheck stays installed.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (180 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py` (test package); `--release` for a release (refuses a -mN version).
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
