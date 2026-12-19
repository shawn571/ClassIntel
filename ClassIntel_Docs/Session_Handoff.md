# Session handoff

Last updated: 2026-12-19.

- **Phase:** M1. Test 2 done (D-004); fix 2 shipped as 0.1.2-m1 (Reports/M1_Fix2_Report.md). Waiting for the trainer check (E-15) and a level 10 talent point. **M2 not started** (the user: "Don't start M2.").
- **Approved:** D-001, D-002, D-003 (M1 fix 1; /reload is enough), D-004 (M1 fix 2).
- **Pending the user:** run the M1 test (Reports/M1_Report.md), send `ClassIntelCheck.lua` and talent points; approve merging PR #2; approve M2.
- **Branches / PRs:** PR #1 merged (efeea4a). `claude/eloquent-pasteur-ijq1le` = M1, PR #2 open, not merged, does not match main.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.1.2-m1 sent.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (61 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py`.
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
