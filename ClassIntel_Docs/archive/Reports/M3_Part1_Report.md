# M3 part 1 report: 0.3.1-m3, Paladin talents pick the steps (D-014)

On PR #4, not merged. No alpha until this part is tested.

## Built
- **Table:** `ClassIntel_Docs/Talent_Branches.md` covers every class and spec: the files, what each list branches on, what picks the variant, how ClassIntel reads it, what is unproven, guide-only specs, and the spells limited by target type. `tools/wowsims_scan.py` makes section 1.
- **Importer:** `Data/Rotations.lua` lists per spec the talents, spells known, mob types and gear its list tests.
  - Retribution: talents `seal_of_command_rank1` and `unsealed_wrath`; gear `item_swap` and `manual_crowd_pummeler`.
  - Protection: talent `consecrated_ground`.
  - Holy: three mana items.
  - A test fails if a list tests anything that `Data/PaladinPlay.lua` doesn't cover, either as a variant or as gear left out with a reason.
- **Variants** (first match wins):
  - Retribution, "Unsealed Wrath build" (Unsealed Wrath and Seal of Command): swap Seals by Echoes.
  - Retribution, "Seal of Command build": keep Seal of Command on.
  - Retribution, otherwise: keep Seal of Righteousness on.
  - Protection, "Consecrated Ground build": Holy Shock while your Consecration is on the enemy.
  - Protection, otherwise: Holy Shock whenever it's ready.
  - Holy has no variants.
- **Page:** a gold line, "These steps are for your Unsealed Wrath build (your talents)." When a talent changes, it adds "You picked up Unsealed Wrath: your steps changed." or "You no longer have …". The variant is saved per character, and the steps are re-chosen on every talent or spec event.
- **Exorcism (Ret and Prot):** "Exorcism when the enemy is Undead or a Demon and it is ready." A test also fails when a step's spell is Undead-only in My kit and the step doesn't say so.
- **Glossary:** a new tooltip term, Echo.
- **Probe E-18:** for Unsealed Wrath, Seal of Command and Consecrated Ground, it saves whether each name is in the talent tree, with node, spell ID and ranks bought, and whether IsPlayerSpell agrees.
  - pass: all found and IsPlayerSpell agrees.
  - fallback: some are missing, or IsPlayerSpell disagrees.
  - fail: none found.
  - n/a: another class, or no talents yet.

## Checks
- 213 tests pass on Lua 5.1 and 5.3. 12 fail on the 0.3.0-m3 code.
- 16 deliberate breaks were all caught. One survived at first (the change line carried over a spec switch) and now has a test.
- The importer's `--check` passes. The build `--check` gives the same sha256 twice.
- Nothing has been tried in the game.

## Audit
- Variants read the talent's English name, as My kit's key talents already do. On a non-English client the steps fall back to the base variant. E-18 will show the names Forever gives.
- The twist step is our reading of the sim's conditions. Check it against the Unsealed Wrath tooltip.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the Ret Paladin with Unsealed Wrath, open How to play. Check the gold line ("Unsealed Wrath build") and the Swap Seals step. Read the Unsealed Wrath tooltip and tell me if our step disagrees.
3. Check the Exorcism step's wording.
4. If you can, swap to a loadout without Unsealed Wrath and open the page again. It should say "You no longer have Unsealed Wrath: your steps changed." and "Keep Seal of Command on." On a Prot loadout, check Holy Shock with and without Consecrated Ground.
5. Carried over from 0.3.0 and D-013:
   - Several enemies.
   - Step tooltips.
   - A dual-spec switch with the page open.
   - A Paladin trainer visit: Ready now should show no Holy Shield or Holy Shock, and each spell once.
   - The row count ("more below: 1").
   - At 60 with BiSIntel on: only the Open BiSIntel button.
6. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`; E-18 is in the newest run.

## Reply to send
> 0.3.1-m3 tested. File attached. UW build line: <ok / problems>. Twist vs tooltip: <ok / differs: ..>. Exorcism: <ok>. Variant change line: <ok / not tried>. Carried checks: <..>. E-18: <status>. Errors: <none / text>.

## Package block
- **Version:** 0.3.1-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.0-m3 (commit `0e1d06d`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.1-m3.zip`, sha256 `cddb42f9a387dc07f6001d805fd56de63bfe09727bde31f7ee47432aa032eef7`
