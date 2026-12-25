# M3 part 4 report: 0.3.5-m3, Druid (D-015, D-019)

On PR #4 with parts 1 to 3 and D-019, not merged. No alpha until a part is tested. Nothing in part 4 has been tried in the game, and none of the Druid lines are checked against the tooltips yet. Parts 1 to 3 and 0.3.4-m3 are still in your test.

## Built
- **My kit** (`Data/Druid.lua`): about 60 Druid abilities, each with a role and our own line, and 5 glossary words (Form, Energy, Rage, Combo points, Eclipse). Shifting Power, Lacerate and Primal Bite are Forever-only (sim, from their spell rows). Hibernate says Beasts or Dragonkin. Entangling Roots makes no claim about indoors (the guides disagree).
- **How to play** (`Data/DruidPlay.lua`):
  - **Balance** (`balance/defaults.siml`, not under ui/specs): Moonfire and Insect Swarm, then Wrath; with Eclipse, Starfire while Eclipse is up. Hurricane only with several enemies.
  - **Feral:** Cat Form and Bear Form buttons in place of One / Several enemies. Cat steps from the cat list; with Shredding Attacks, Shred builds and Claw is for when you can't get behind. Bear steps from the bear list (Primal Bite, Lacerate, Swipe with two or more).
  - **Restoration:** WoWSims has no list, so guide steps only (Method, Warcraft Tavern), and the page says so; Alone and In a group.
  - **Below level 10:** Wrath to pull, Moonfire, Wrath, then melee; heal when low.
- **D-019:** the gold note and "Show the ideal rotation" work for Balance (Eclipse) and Feral (Shredding Attacks), with level text from Learn.lua.
- **Probe:** E-18 and E-20 also cover Eclipse and Shredding Attacks.
- **Importer:** reads `multidot(...)` casts; skips racials, potions and `item.` / `other.` names, each with a reason; the coverage test covers every Druid branch.

## Checks
- 275 Lua tests pass on Lua 5.1 and 5.3; without the Druid files the add-on fails to load and 155 tests fail.
- Importer `--check` and `import_learn --check` pass; `test_import.py` (3) and `test_levelsim.py` (35) pass.
- Deliberate breaks: 6 of 7 caught (no Bear swap, no guide-only flag, wrong based line, dropped talent map, dropped spell-known, Hurricane shown for one enemy, the last after a new test). The 7th, forcing Feral's step mode to the button's mode, changes nothing today because no Feral step is tagged one or several enemies.
- Build `--check` gives the same sha256 twice; a fresh clone of the branch gives the same sha256.

## Audit
- The Cat Form step was cut by the 7-step cap and pushed Claw out; it is now skipped with a reason, and My kit explains Cat Form.
- The guides don't cover Tiger's Fury; no step uses it.
- The Ret level 60 sim gap and the Deflection recheck (D-018) wait for your word.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. This zip has parts 1 to 3 and 0.3.4-m3 too.
2. On a Druid, type `/classintel`. Check Home says your spec, then open My kit. Hover 3 abilities and compare our line with the game's tooltip (Hibernate, Entangling Roots, and Shifting Power or Lacerate if you have them). Note any ability under Other that belongs elsewhere.
3. Open How to play. Check the steps for your spec and level. On Feral, click Bear Form and back. On Balance, click Several enemies. Check the gold note, then click "Show the ideal rotation".
4. Below level 10, or on a new Druid, check the starter steps.
5. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`.

## Reply to send
> 0.3.5-m3 tested on Druid <level/spec>. File attached. My kit lines vs tooltips: <ok / list>. Under Other: <list>. How to play: <ok / ..>. Cat / Bear: <ok / ..>. Gold note: <ok / ..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.5-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.4-m3 (commit `03d1342`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.5-m3.zip`, sha256 `0d0a024ec6ff37f54c91fe00bcee92504e830d930514c74b641237b2b272fad5`
