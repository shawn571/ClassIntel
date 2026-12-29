# D-020 report: How to play by situation (0.3.7-m3)

## What changed
- New `Core/Situation.lua`: five situations (Questing, Tough enemy, Several enemies, Dungeon: trash, Dungeon: boss) replace One enemy / Several enemies and Alone / In a group. The How to play page shows them as chips, with a line saying why one was picked.
- **How the pick is made (out of combat only):**
  - In a party or raid instance and in a group: Dungeon: boss when the target is a world boss, a rare or a skull; otherwise Dungeon: trash.
  - Otherwise: Tough enemy when the target is elite, rare, a world boss, a skull or 3+ levels above you; otherwise Questing.
  - Another player as the target is ignored. Several enemies is never picked for you, because nothing out of combat says how many enemies will come.
  - Health is never read (it is secret on Forever).
- **Your own pick** holds until the game's pick changes (its situation or its reason). Clicking the chip that was picked for you clears your own pick. In combat, the last pick is kept.
- **Steps tagged by situation:**
  - The old tags map over: one enemy = Questing, Tough and Boss; several = Several and Trash; alone = the three solo ones; group = the two dungeon ones. A step can also name its situations itself.
  - Druid and Mage use the mapping; a review of their dungeon steps is next.
- **Left out of short fights (sim):** in Questing and Dungeon: trash, a damage step whose first spell pays off only in a long fight is left out. Its name goes in a line under the steps.
  - A long-fight spell has damage over time on the enemy past 22 s, a debuff that stacks 3+, or a cooldown of 2 min or more.
  - The `long` table comes from WoWSims spell rows, written by `tools/import_learn.py`.
  - Examples: Death Wish, Recklessness, Adrenaline Rush, Cold Blood, Blade Flurry. Sunder Armor and Shield Wall stay, because they are not damage spells.
- **New guide steps (our words, guide named):**
  - Paladin: Righteous Fury when you tank a dungeon; Divine Protection and Hammer of Justice against a tough enemy; Holy's Lay on Hands and Blessing of Wisdom in a group.
  - Warrior: Retaliation against a tough enemy; Prot's Thunder Clap and Demoralizing Shout on trash.
  - Rogue: Kick and Feint in a dungeon; Gouge or Cheap Shot against a tough enemy; Expose Armor on a boss.
- **Holy and Resto:** their Alone / In a group toggle is gone. Situations do that job now.
- **Probe E-21:** IsInInstance, IsInGroup, UnitExists, UnitLevel, UnitClassification and UnitIsPlayer.
  - It checks that each call exists and gives plain values, at each run and each target change.
  - It keeps one record per kind of place and target, with the level difference ("skull" for −1). It never saves names, GUIDs or health.

## Not done, and why
- **The real 25 s / 180 s fight-length run:** Go is installed here, but the WoWSims checkout has no go.mod and no generated protos. Your PC run failed earlier for the same reason. The `long` rule from the spell rows (sim) stands in until protos can be generated.
- **Group advice:** the guides read (Method, Warcraft Tavern) say nothing on waiting for the tank, healer mana or pulling, so no steps on these were written. A named guide that covers them is needed.
- **D-018 items still waiting for your word:** the Ret level 60 gap and the Deflection recheck.

## Checks
- 312 Lua tests pass on 5.1 and 5.3 (22 new: 18 in `Tests/test_situation.lua`, 4 for E-21).
  - They cover each auto-pick, the override holding and resetting, combat, a damage-over-time step in Boss but not Questing, and every step having a situation.
  - They also check that no situation is empty for any spec at levels 10, 30 and 60.
- Both importers' `--check` pass; `test_import` 4/4; `test_levelsim` 35/35.
- 15 deliberate breaks, all caught.
- Two builds give the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Open How to play while questing: Questing should be lit, with "Picked for you". Target an elite or a mob 3+ levels above you: it should switch to Tough enemy.
3. Click Several enemies. Target another normal mob: your pick should stay. Target an elite: it should go back to the game's pick.
4. In a dungeon group: check Dungeon: trash, then target the boss and check Dungeon: boss. On a Prot Paladin or Warrior, check the tank step.
5. On a Fury Warrior or Combat Rogue with Death Wish or Adrenaline Rush: Questing should name it under the steps as left out, and Dungeon: boss should list it.
6. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`. E-21 should be pass after one target.

## Reply to send
> 0.3.7-m3 tested on <class/spec/level>. File attached. Auto-pick: <ok / ..>. Override: <ok / ..>. Dungeon: <ok / not tried>. Left out line: <ok / ..>. E-21: <..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.7-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.6-m3 (commit `4396cce`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.7-m3.zip`, sha256 `d32d2c7677223bee0fce6f2680f6d34ec6038ddb8699b7bc8d55a21b0967212f`
