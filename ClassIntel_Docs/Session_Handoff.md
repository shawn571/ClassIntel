# Session handoff

Last updated: 2026-12-19.

- **Phase:** M1. 0.1.2-m1 passed on the level 60 Paladin (D-005: E-07, E-10, E-12, E-15). Waiting for the Druid: a low-level trainer visit, the level-up run label, a talent point at 10. No new package until then (TODO.md lists the queued probe fixes). **M2 not started.**
- **Approved:** D-001 .. D-005.
- **Pending the user:** run the M1 test (Reports/M1_Report.md), send `ClassIntelCheck.lua` and talent points; approve merging PR #2; approve M2.
- **Branches / PRs:** PR #1 merged (efeea4a). `claude/eloquent-pasteur-ijq1le` = M1, PR #2 open, not merged, does not match main.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.1.2-m1 sent.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (61 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py`.
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
