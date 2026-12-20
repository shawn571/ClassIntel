# TODO

## After the 0.3.1-m3 test (D-014 part 1)
- Part 2 (Warrior, 0.3.2-m3) and part 3 (Rogue, 0.3.3-m3) sent. Next parts, order approved (D-015): Druid, then Mage, Warlock, Hunter, then Priest, Shaman; each part is its class's My kit data and How to play together. A bug from a part's test is fixed before the next part. Target-type spells per Talent_Branches.md section 3, checked against tooltips.
- Part 4 (Druid, 0.3.5-m3) and part 5 (Mage, 0.3.6-m3) sent; Druid and Mage lines not yet checked against tooltips.
- D-020 situations sent as 0.3.7-m3 (Paladin, Warrior, Rogue tagged; Druid and Mage through the old tags). Druid and Mage situation review and part 6 (Warlock) sent as 0.3.8-m3; Warlock lines not yet checked against tooltips. Next: part 7 (Hunter), then Priest, Shaman.
- D-021 and D-022 sent as 0.3.9-m3 (fight length by class and level; Warlock dungeon step and its gaps; wands, Wand Specialization, E-22). Pending: Priest's wand steps and the "Priest at 10 gets the wand step" test come with the Priest part; the real kill and rest times (E-19) replace the model when the user sends them. Part 7 (Hunter) sent as 0.3.10-m3 (D-023: no wait for tests); Hunter lines not yet checked against tooltips; Aspect of the Viper, Aspect of the Falcon and Trickster's Dance say only "hover for the game's text" (no source explains them). Part 8 (Priest) sent as 0.3.11-m3, with its wand steps (D-022); Priest lines not yet checked against tooltips; Shadowfiend and Divine Grace say only "hover for the game's text"; no guide covers dungeon healing in detail, so the Shadow "you can also heal" step names no spells order. Part 9 (Shaman) sent as 0.3.12-m3: every class now has My kit and How to play; Shaman lines not yet checked against tooltips; Totemic Call and the three Call of the ... spells say only "hover for the game's text". Flame Shock settled by D-024 (0.3.13-m3). Next: the user's in-game results; M3 merge on the user's word.
- D-020 gaps: the real 25 s / 180 s sim run (needs WoWSims protos generated); the guides read give no advice on waiting for the tank, healer mana or pulling, so those steps are not written yet; E-21 not proven.
- D-019 (0.3.4-m3) sent with probe E-19 and E-20. Next: part 4 (Druid), then Mage, Warlock, Hunter, Priest, Shaman, each with D-019 tests; fix the user's 0.3.1-0.3.3 results before the next part when they come.
- Waiting on the user's word (D-018 items not in D-019): close the Ret level 60 gap, then recheck Deflection first.
- Leveling sim (D-016): next, close the level 60 gap (check60: 41.5% low; missing parts listed in Reports/LevelSim_Fix1_Report.md); calibrate mob damage from E-19; then models for the other classes. Gate (D-017): no full run until check60 is within 10% and E-19 has calibrated mob damage; then recheck Deflection x5 first (likely a survival artifact). No fork code.

## After the M3 test (0.3.0-m3)
- How to play at several levels (below 10, 10-20, 40+, 60) and on all three specs; Several enemies; Holy Alone / In a group; 60 with and without BiSIntel.
- Carried from D-013: Paladin trainer visit (no Holy Shield / Holy Shock in Ready now, each spell once); dual-spec switch with My kit open; the row-count fix.
- Each guide step against the game tooltip (Plan R-2); report any that disagree.
- No CurseForge alpha until M3 is tested (D-013). The user decides on merging the M3 PR. M4 not started.

## Queued after M2 is approved (D-009 point 8)
- Talent plan Phase 0, docs only, no code until approved: sources (game / sim / guide), clean-room process in two sessions (principles from guides; orders from principles plus game data), scope (Solo and Dungeon plan per spec, next point with a reason, "off plan" note; no auto-learn, no clicking, no stat weights), feasibility of a WoWSims fork against our own small model (effort, accuracy, upkeep, sessions; a recommendation), a Paladin Ret example. Never read Sharpie's builds or code. Base stats evidence: D-009 point 7.

## Later
- A class-table fallback for "Coming soon" (guide) needs a named source for Forever's levels (D-007).

- D-029 (band 2, tools only, no package): band 2 (10-19) model, talent search, guide comparison, Shaman imbue sweep and guide thresholds built (tools/levelsim/band2.py, Tests/test_band2.py; Reports/Band2_D029_Report.md). Next: the user's overnight `run_band.ps1 -All` results; then the in-game check list in the report (A/B tests). Placeholders waiting on E-19: pets, one-hand and shield, Furor, mob damage.
- D-028 (0.3.17-m3): band 1 sim-first done (no clear winner). Next: band 2 talent search on one seconds-per-mob score, movement talents included, report per band where a movement talent was picked and by how much. Then fit food, mob damage and travel from E-19/E-23 when the files come.
- D-025 (0.3.14-m3): band 1 built (every class, 1-9) and E-19 schema 2. Next: the user's 1-9 leveling file -> `bandsim.py fit`, report each class's error; band 1 sim steps only once calibrated. Then band 2 (10-19): talents in the band, Warrior Sunder stacks, Hunter pet, Shaman Rockbiter vs Flametongue at three weapon speeds (Frostbrand at 20, Windfury at 30), the three Enhancement Flame Shock options. Add-on: a "when an enemy reaches you" step per ranged class (Mage, Warlock, Priest, Hunter, caster Druid), guide or sim sourced, gaps flagged.
