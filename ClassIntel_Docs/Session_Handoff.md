# Session handoff

Last updated: 2026-12-19.

- **Phase:** M1. 0.1.3-m1 sent (D-006: trainer rows, filters, fields). Waiting for the user's retest, then their decision on merging PR #2. **M2 not started.**
- **Approved:** D-001 .. D-006.
- **Pending the user:** retest 0.1.3-m1 (Reports/M1_Fix3_Report.md); decide on merging PR #2; approve M2.
- **Branches / PRs:** PR #1 merged (efeea4a). `claude/eloquent-pasteur-ijq1le` = M1, PR #2 open, not merged, does not match main.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.1.3-m1 sent.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (71 pass); `python3 tools/build_package.py --check`; `python3 tools/build_package.py`.
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
