# M3 report: 0.3.0-m3 (D-013)

M2 merged (PR #3, `345b552`). M3 is a test package on its own PR, not merged. M4 is not started, and there is no alpha until M3 is tested.

## Built
- **Importer** `tools/import_wowsims.py` (ours, MIT). Pinned at WoWSims Forever `784897e` (the newest commit on 2026-12-19). It writes `Data/Rotations.lua` with the spell order (opener and priority) and the sha256 of each file. `--check` fails if a file changed.
  - Retribution: `apls/default.apl.siml`.
  - Protection: `apls/default.apl.siml`.
  - Holy: `builds/holy_testing.build.json`, shown as a "test build".
- **How to play** (`Core/Play.lua`, `UI/PlayPage.lua`, steps in `Data/PaladinPlay.lua`):
  - Up to 7 steps for your spec, kept to the spells you know. Each step is labelled sim (it keeps the WoWSims order) or guide (it names Method or Warcraft Tavern).
  - Toggle: One enemy / Several enemies. Holy has Alone / In a group instead.
  - Below 10, or with no main spec, it shows starter steps.
  - At 60 with BiSIntel loaded, it shows only an "Open BiSIntel" button, which runs BiSIntel's own `/bisintel` handler.
  - A class with no data sees one plain line.
  - A line says how many spells of the level 60 list come later.
- **Home:** How to play is the lit start page from level 10 with a spec.
- **Nits:**
  1. The mob log starts again on a new probe version, and each error is stamped with its version.
  2. TRAINER with nothing to show is now one line.
  3. Home has the How to play button and line.
- **Guides:** Method's guide was read in full and Warcraft Tavern's in part, both WoW Forever Paladin guides. Icy Veins and Mobalytics returned 403 and are not used. Neither guide gives a mana number to drink at, so ClassIntel gives none.
- **Data link:** tests check that every sim step is in the imported list, in its order, and that every spell in the list is either a step or skipped with a reason. A changed list therefore fails a test.

## Checks
- 203 tests pass on Lua 5.1 and 5.3. 22 of them fail on the 0.2.4-m2 code.
- All 18 deliberate breaks were caught, after 3 new tests were added for the first survivors.
- The importer's `--check` passes.
- The build `--check` gives the same sha256 twice, and a fresh clone gives the same sha256.
- Nothing has been tried in the game.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. **Paladin 60 Ret, with BiSIntel enabled:** type `/classintel` and click How to play. You should see only "Open BiSIntel". Click it: BiSIntel should open. Disable BiSIntel, `/reload`, and open How to play again: you should see up to 7 steps, with no Seal of Fury step.
3. Click Several enemies: a Consecration step should appear. Hover 3 steps: each tooltip should show its source and the guide's name and address.
4. **Dual spec:** switch to Protection with How to play open. The page should change to the Protection steps. Then open My kit: you should see the "talents changed, visit again" line, and the same line on Home.
5. **Trainer:** visit your trainer with Available and Unavailable ticked, then close it. Ready now should show no Holy Shield or Holy Shock, and each spell only once. If there is nothing to learn, TRAINER should be one line.
6. **Row count:** resize My kit a few times. You should never see "more below: 1" when there is room for that row.
7. **If you can:** a Paladin below 10 should get the starter steps and My kit lit on Home. A Paladin at 10-20 should get How to play lit. Note any step that disagrees with the game's tooltip.
8. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua` and a screenshot of How to play (Ret, and Holy or Prot if you have them).

## Reply to send
> 0.3.0-m3 tested on <levels/specs>. File attached. How to play: <ok / problems>. BiSIntel button: <ok / problems>. Spec switch: <ok / problems>. Trainer: <ok / problems>. Row count: <ok / problems>. Steps vs tooltips: <ok / list>. Errors: <none / text>.

## Package block
- **Version:** 0.3.0-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2). This is the M3 PR.
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.2.4-m2 (main `345b552`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.0-m3.zip`, sha256 `5f8326129633240e49cd28c2aff0926b366309eb5b4576a7b8e29de134c84ed1`
