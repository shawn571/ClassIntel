# Session handoff

Last updated: 2026-12-20.

- **Phase:** M3. D-016 leveling sim fixes done (model v2, pause and resume, levelstats builder, check60, estimate; Reports/LevelSim_Fix1_Report.md); run on the user's PC, all steps ok (D-017); no full run until check60 is within 10% and E-19 has calibrated mob damage. Part 3 (Rogue, 0.3.3-m3) sent (D-018). D-019 (ideal rotation, E-19, E-20) sent as 0.3.4-m3; part 4 (Druid) sent as 0.3.5-m3; part 5 (Mage) sent as 0.3.6-m3; D-020 situations sent as 0.3.7-m3 (Core/Situation.lua, probe E-21); Druid and Mage situation review and part 6 (Warlock) sent as 0.3.8-m3; next part 7 (Hunter), then Hunter, Priest, Shaman (D-019). The Ret level 60 gap waits for the user's word. D-014 part 2 (0.3.2-m3: Warrior My kit and How to play) sent; part 1 (0.3.1-m3: Paladin talent variants, Exorcism, E-18) in the user's test; Leveling sim Phase 0 docs and prototype written (Leveling_Sim_Phase0.md), waiting for the user's PC run. Before that: M3. M2 merged (PR #3, `345b552`, D-013). 0.3.0-m3 sent: How to play (WoWSims pin `784897e`, Method and Warcraft Tavern guide steps). **M4 not started. Talent plan queued, not started.** No alpha until M3 is tested.
- **Approved:** D-001 .. D-017 (class order; grow our own leveling model; sim fixes before a full run). 0.2.2-alpha1 cut for private testers (D-010; A-8(f) skipped for it only); not merged to main.
- **Pending the user:** M3 test (Reports/M3_Report.md); decide on merging the M2 PR; approve M3.
- **Branches / PRs:** PR #1 and #2 merged. PR #3 merged. `claude/eloquent-pasteur-ijq1le` = M3 (from main `345b552`), PR to open.
- **Installed versions:** the user's test 2 file (version per run in `v`); 0.3.0-m3 sent; ClassIntelCheck stays installed.
- **Checks:** `lua5.1 Tests/run.lua` and `lua5.3 Tests/run.lua` (227 pass); `python3 -I Tests/test_import.py`; `python3 -I tools/levelsim/levelsim.py selftest`; `python3 -I Tests/test_levelsim.py` (35 checks); `python3 tools/import_wowsims.py <checkout> --check`; `python3 tools/build_package.py --check`; `python3 tools/build_package.py` (test package); `--release` for a release (refuses a -mN version).
- **Open:** BiSIntel API (Q-02b) is a BiSIntel milestone, not started. WoWSims pin is chosen at M3 (newest commit).
- **User's next step:** install, test, send the file.
