# M3 part 3 report: 0.3.3-m3, Rogue (D-014, D-015, D-018)

On PR #4 with parts 1 and 2, not merged. No alpha until a part is tested. Parts 1 and 2 are still in your test. Nothing in part 3 has been tried in the game, and none of the Rogue lines are checked against the tooltips yet.

## Built
- **My kit** (`Data/Rogue.lua`): 40 Rogue abilities, each with a role and our own line, and 5 glossary words (Energy, Combo points, Finisher, Stealth, Poison).
  - Lines are labelled guide, except Shank, Mutilate and Death Mark (sim): those are Forever-only, and their lines come from WoWSims' spell rows.
  - Sap's line says Humanoids only, out of combat. Shank's says it needs an off-hand weapon; Mutilate's, daggers.
- **How to play** (`Data/RoguePlay.lua`): WoWSims has one Rogue list for all three specs. Each spec keeps its order and picks a variant from the talents the list tests:
  - **Assassination:** Mutilate lowers Cold Blood to 4 combo points; Blood Splatter brings Rupture at 3+ points; both together have their own variant.
  - **Combat:** with Flawless Execution, Eviscerate is your only finisher (the list skips Rupture). Blade Flurry with several enemies.
  - **Subtlety:** Hemorrhage brings Rupture (4+ points once you have Death Mark); Boot Knife changes Shank to "at 3 combo points or fewer"; Death Mark replaces Eviscerate when ready.
  - **All specs:** Stealth and Ambush (or Garrote) to open, Shank for energy, Slice and Dice before other finishers, Backstab from behind with a dagger, Evasion then Vanish when in trouble, food or bandages and poison between fights.
  - **Below level 10:** Sinister Strike, Eviscerate, Backstab from behind, Evasion or Gouge in trouble.
- **The list's own settings** switch off Slice and Dice, Backstab, the Ambush opener and Expose Armor (raid choices at 60). The guides use them, so those come back as guide steps. Expose Armor, Vanish for damage and Preparation are skipped, each with a reason.
- **Coverage test:** a talent the list tests is covered if it picks a variant, teaches a step's spell, or has a reason; a spell known, if it has a step or a reason. Any other talent or spell still fails the test.
- **Probe:** E-18 also looks for Mutilate, Blood Splatter, Flawless Execution, Boot Knife and Hemorrhage. A new test fails if any talent a variant needs is missing from E-18's list.
- **Text:** "ClassIntel supports Paladin, Warrior and Rogue for now".

## Checks
- 238 Lua tests pass on Lua 5.1 and 5.3; 14 fail without the Rogue files.
- `test_import.py` (3) and `test_levelsim.py` (35) pass; the importer's `--check` passes.
- All 9 deliberate breaks were caught: dropped talent reason, steps out of order, wrong variant talent, dropped spell-known map, uncovered list spell, Shank without "off hand", Sap without "Humanoid", a variant with no step, a talent missing from E-18.
- Build `--check` gives the same sha256 twice; a fresh clone of the branch gives the same sha256.

## Audit
- Two lines had numbers no source gives (Slice and Dice "at 1 or 2 points", Assassination Eviscerate "at 4 or 5"). Fixed: Slice and Dice "before your other finishers", Eviscerate at 5 points, as the list says.
- The Ghostly Strike step's "from any side with Dirty Deeds" is the list's own condition (it uses Ghostly Strike to open Garrote, which needs to be behind without Dirty Deeds; `sim/rogue/garrote.go`).
- Talents from another tree are covered by reasons. A hybrid build (for example Hemorrhage in Assassination) sees no Hemorrhage step there.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. This zip also has parts 1 and 2.
2. On a Rogue, type `/classintel`. Check that Home says your spec, then open My kit. Hover 3 abilities and compare our line with the game's tooltip (Shank, Sap and Death Mark if you have them). Note any ability under Other that belongs elsewhere.
3. Open How to play. Check the steps for your spec and level, then click Several enemies. If you have Mutilate, Blood Splatter, Flawless Execution, Hemorrhage or Boot Knife, check the gold build line.
4. Below level 10, or on a new Rogue, check the starter steps.
5. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`. E-18 should show the Rogue talents.

## Reply to send
> 0.3.3-m3 tested on Rogue <level/spec>. File attached. Home: <ok / ..>. My kit lines vs tooltips: <ok / list>. Under Other: <list>. How to play: <ok / ..>. Several enemies: <ok / ..>. Build line: <ok / not tried>. E-18: <status>. Errors: <none / text>.

## Package block
- **Version:** 0.3.3-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.2-m3 (commit `1fb1b7c`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.3-m3.zip`, sha256 `8694e6f54323d083460a93fd3512550d71e51e8285521655b20a7c69a3feb907`
