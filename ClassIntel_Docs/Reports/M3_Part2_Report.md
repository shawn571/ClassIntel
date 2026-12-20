# M3 part 2 report: 0.3.2-m3, Warrior (D-014, D-015)

On PR #4 with part 1, not merged. No alpha until a part is tested. Part 1 (0.3.1-m3) is still in your test. Nothing in part 2 has been tried in the game.

## Built
- **My kit** (`Data/Warrior.lua`): 45 Warrior abilities, each with a role and our own line, and 5 glossary words (Rage, Stance, Execute, Sunder, Giant).
  - Lines are labelled guide, except Spearing Strike and Reckless Swings (sim). Those two are Forever-only, and their lines come from WoWSims' Warrior code.
  - The game's tooltip still wins. Please report any line that disagrees.
- **How to play** (`Data/WarriorPlay.lua`), up to 7 steps, with One enemy / Several enemies:
  - **Arms:**
    - Overpower, Mortal Strike, Slam, Execute and Rend.
    - Several enemies: Sweeping Strikes, Whirlwind and Cleave.
    - The "Improved Slam build" says to Slam whenever you have the rage. Otherwise: Slam right after your weapon swings.
  - **Fury:**
    - Whirlwind, Overpower, Bloodthirst and Execute.
    - The "Improved Berserker Rage build" adds Berserker Rage for rage.
  - **Protection:**
    - Defensive Stance for a group, Last Stand then Shield Wall when your health is low, Shield Block, Revenge, Shield Slam and Sunder Armor.
    - Several enemies: Thunder Clap, Demoralizing Shout and Cleave.
  - **All specs:** Spearing Strike "when the enemy is a Giant or Dragonkin", Reckless Swings for rage, and eat or bandage between fights.
  - **Below level 10:** Battle Shout, then Charge, Rend, Thunder Clap with several enemies, and Heroic Strike with spare rage.
- **Importer:** now reads WoWSims' `.apl.json` lists.
  - It expands groups, sequences and schedules, names spell IDs from the checkout, and skips hidden entries, always-off entries, racials and trinkets.
  - `fury_2h.apl.json` gives the same spell order as `fury.apl.json`, so one Fury list covers both weapons.
- **Coverage:** every talent, spell known, aura known, mob type and item a list tests must have a variant, a step or a reason, for both classes. Every step whose spell works on one kind of enemy (Undead, Giants) must say so.
- **Text:** "ClassIntel supports Paladin and Warrior for now". The probe's E-18 also looks for Improved Slam, Improved Berserker Rage and Spearing Strike.

## Checks
- 227 Lua tests pass on Lua 5.1 and 5.3. 16 fail on the 0.3.1-m3 code.
- `Tests/test_import.py` passes (3 checks). 10 of the 11 deliberate breaks were caught by the Lua tests. The one that wasn't, skipping hidden entries, changes no output at this pin; the new importer test catches it.
- The importer's `--check` passes. The build `--check` gives the same sha256 twice.

## Audit
- The Warrior lines are ours, written from the guides and general class knowledge. None has been checked against Forever's tooltips yet, so please check the ones you see.
- The Warrior key-talent tags in `Specs.lua` (Mortal Strike, Bloodthirst, Shield Specialization and others) are unchanged. If Forever renamed a talent, its tag simply doesn't show.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. If your part 1 test isn't finished, this package includes part 1 too.
2. On a Warrior, type `/classintel`. Check that Home says your spec, then open My kit. Hover 3 abilities and compare our line with the game's tooltip. Note any ability under Other that should be elsewhere.
3. Open How to play. Check the steps for your spec and level, then click Several enemies. If you have Improved Slam or Improved Berserker Rage, check the gold build line.
4. Below level 10, or on a new Warrior, check the starter steps.
5. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`. E-18 should show the Warrior talents.

## Reply to send
> 0.3.2-m3 tested on Warrior <level/spec>. File attached. Home: <ok / ..>. My kit lines vs tooltips: <ok / list>. Under Other: <list>. How to play: <ok / ..>. Several enemies: <ok / ..>. Build line: <ok / not tried>. E-18: <status>. Errors: <none / text>.

## Package block
- **Version:** 0.3.2-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.1-m3 (commit `5c7cff2`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.2-m3.zip`, sha256 `10415f13d4fed0c4c302f9da53370b2571b269fedacf723282c9d6a5bb70940b`
