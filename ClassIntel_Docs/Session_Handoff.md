# Session handoff

Last updated: 2026-12-19.

- **Phase:** M1. Live test 1 done (D-003); fix 1 shipped as 0.1.1-m1 (Reports/M1_Fix1_Report.md). Waiting for the user's combat and low-level runs. M2 waits for approval.
- **Approved:** D-001 (kickoff), D-002 (Phase 0, Q-01..Q-12 answers, M1 start), D-003 (M1 fixes; /reload is enough). Docs-only standing approval granted (Q-10).
- **Pending the user:** run the M1 test (Reports/M1_Report.md), send `ClassIntelCheck.lua` and talent points; approve merging PR #2; approve M2.
- **Branches / PRs:** PR #1 merged (efeea4a). `claude/eloquent-pasteur-ijq1le` = M1, PR #2 open, not merged, does not match main.
- **Installed versions:** 0.1.0-m1 (the user's test); 0.1.1-m1 sent.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (50 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py`.
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
