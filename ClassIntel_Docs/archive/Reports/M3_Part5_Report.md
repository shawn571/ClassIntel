# M3 part 5 report: 0.3.6-m3, Mage (D-015, D-019)

On PR #4 with parts 1 to 4 and D-019, not merged. No alpha until a part is tested. Nothing in part 5 has been tried in the game, and none of the Mage lines are checked against the tooltips yet. Parts 1 to 4 and 0.3.4-m3 are still in your test.

## Built
- **My kit** (`Data/Mage.lua`): about 65 Mage abilities, each with a role and our own line, and 5 glossary words (Mana, Frozen, Arcane Charge, Proc, Kite). Arcane Blast, Arcane Wrath, Ice Lance and Frostfire Bolt are Forever-only (sim, from `sim/mage/*.go`). Polymorph says Humanoid or Beast.
- **How to play** (`Data/MagePlay.lua`). WoWSims has one list per build and no talent checks; each spec takes its preset's list (Arcane `arcane`, Fire `deepFire`, Frost `frost`). The two-tree level 60 builds (`ffb`, `arcaneFireFill`) are not used. The lists wait for talent procs, so those talents pick our variants:
  - **Arcane:** Evocation when mana is nearly gone; Arcane Missiles when Missile Barrage lights up; Arcane Wrath when ready (Presence of Mind first); Fire Blast; Arcane Blast as filler, or Frostbolt until you have Arcane Blast (Warcraft Tavern).
  - **Fire:** Pyroblast at 3 stacks of Heating Up; Fire Blast; Scorch to 5 stacks of Fire Vulnerability with Improved Scorch; Fireball as filler. The list's Arcane Blast and Arcane Missiles come from Arcane talents the level 60 build borrows; skipped with a reason.
  - **Frost:** with one enemy, Cone of Cold at 5 stacks of Winter's Chill and Ice Lance with Fingers of Frost; with several, Cone of Cold or Ice Lance with Fingers of Frost and Blizzard at three or more; Ice Barrier kept up; Frostbolt as filler. Cold Snap and Blink are skipped with reasons.
  - **Below level 10:** Frostbolt (Fireball until 4), Fire Blast, Frost Nova, Polymorph one of two, wand when mana is low.
- **D-019:** the gold note and "Show the ideal rotation" cover all three specs (Arcane Blast, Heating Up, Fingers of Frost at 15 say "comes at level N").
- **Probe:** E-18 and E-20 also cover the six Mage talents.
- **Importer:** reads channelled spells (`channelSpell`, the lists' Evocation); the Skyborne racial is skipped. Earlier classes' lists are unchanged.
- **Tests:** the "class with no data" tests now use Warlock.

## Checks
- 290 Lua tests pass on Lua 5.1 and 5.3. `test_import.py` (4, one new for channelled spells) and `test_levelsim.py` (35) pass; both importers' `--check` pass.
- All 10 deliberate breaks were caught: Missile Barrage step in every variant, the full variant dropped, Fire's Arcane Blast skip, Polymorph's targets, Blizzard for one enemy, E-18 without Mage, a wrong E-20 tier, Winter's Chill step for several enemies, the Frostbolt filler with Arcane Blast, the Skyborne reason. The new importer test fails without the channelled-spell reading.
- Build `--check` gives the same sha256 twice; a fresh clone of the branch gives the same sha256.

## Audit
- Frost had 8 single-enemy steps, so the 7-step cap cut Frostbolt. Cold Snap is now skipped (the guides keep it for Ice Block or Frost Nova), and the pre-pull Ice Barrier step folds into "keep Ice Barrier up".
- Felfire was removed from My kit: its source gives no way to learn it.
- The guides disagree on Cold Snap's level (30 or 34); no step names it.
- The Ret level 60 sim gap and the Deflection recheck (D-018) still wait for your word.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. This zip has parts 1 to 4 too.
2. On a Mage, type `/classintel`. Check Home says your spec, then open My kit. Hover 3 abilities and compare our line with the game's tooltip (Polymorph, Ice Lance, and Arcane Blast or Arcane Wrath if you have them). Note any ability under Other that belongs elsewhere.
3. Open How to play. Check the steps for your spec and level, then click Several enemies. Check the gold note, then click "Show the ideal rotation".
4. Below level 10, or on a new Mage, check the starter steps.
5. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`.

## Reply to send
> 0.3.6-m3 tested on Mage <level/spec>. File attached. My kit lines vs tooltips: <ok / list>. Under Other: <list>. How to play: <ok / ..>. Several enemies: <ok / ..>. Gold note: <ok / ..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.6-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.5-m3 (commit `388cb78`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.6-m3.zip`, sha256 `6a074621fd5cbcfa9eae93a137f7ec073ae1bf7629dde8a87572fa3ccf1fc9c8`
