# M3 part 9 report: Shaman (0.3.12-m3)

**Status:** built and tested here. Nothing has been tried in game, and no Shaman line is checked against the tooltips yet. Built without waiting for your tests (D-023). Every class now has My kit and How to play.

## What's in it
- **My kit** (`Data/Shaman.lua`): 56 Shaman abilities and totems, each with a role and our own line, plus five terms: Totem, Shock, Weapon imbue, Fire totem, Maelstrom Weapon.
  - Labelled sim, from WoWSims' Shaman code: Fire Nova (hits the enemies near your Fire totem), Water Shield, Riptide, Rage of the Farseer and Lightning Mastery.
  - Totemic Call, Call of the Elements, Call of the Ancestors and Call of the Spirits are Forever spells no source explains: their line says to hover for the game's text (label game).
- **How to play** (`Data/ShamanPlay.lua`):
  - **WoWSims does have lists for every Shaman spec** (Talent_Branches said none): Elemental and Enhancement in their `defaults.siml`, and Restoration in `chain_heal.apl.json`, the UI's default.
  - **Enhancement:** Windfury Weapon (Rockbiter until 30, Method), Lightning Shield (Tavern), Water Shield if you have it, Searing Totem as you pull (Method), Flame Shock to pull, Stormstrike, then Earth Shock. Several enemies: Magma Totem and Fire Nova. Tough or boss: Rage of the Farseer (Method).
    - **Maelstrom Weapon build:** the talent picks a variant that adds "When Maelstrom Weapon has 5 stacks: Lightning Bolt".
    - **Left out:** the list's Chain Lightning needs 3 points in Elemental Alacrity (an Elemental talent), so it is left out with a reason.
  - **Elemental:** Searing Totem, Lightning Mastery, Chain Lightning, Flame Shock, then Lightning Bolt. Mana Tide Totem in a long fight. Mana Spring Totem if you stay in one place (Tavern).
  - **Restoration:** alone, the guides' Lightning Bolt pull. Healing a group: Mana Tide Totem when mana is low, Riptide on the tank, Chain Heal (stronger on a friend with Riptide), and Healing Wave for one badly hurt friend.
  - **Every spec:**
    - Earth Shock stops a spell (Method) and Earthbind Totem helps you get away (Method); heal yourself with Healing Wave (Tavern).
    - Before a long fight (tough, trash, boss): Strength of Earth, Windfury and Mana Spring Totems (sim).
    - In a dungeon: let the tank pull (Tavern threat guide).
  - **Starter (below 10):** Rockbiter Weapon, Lightning Shield (8), Lightning Bolt pull, Earth Shock (4), another Bolt then melee, Healing Wave.
  - No wand step anywhere (D-022).
- **Importer:**
  - It now reads heals cast on an ally (`castFriendlySpell`) and talent-rank checks (`talent_rank`).
  - The siml's `elemental_mastery` is named Lightning Mastery, Forever's name for spell 16166.
  - The other classes' lists are unchanged (`--check` passes).
- **Probe:** E-18 and E-20 now cover Maelstrom Weapon, Stormstrike, Water Shield and Riptide, and the learn levels of Earth Shock 4, Earthbind Totem 6, Lightning Shield 8 and Searing Totem 10.

## For your decision
- **Flame Shock:** the fight-length model (D-021) says Flame Shock never pays in a quest fight at any level: its damage per mana is below Lightning Bolt's.
  - That comparison fits an Elemental Shaman, but not Enhancement, whose filler is a free melee hit.
  - Only Method uses Flame Shock to pull, so the two-guide rule can't keep it.
  - I left the Shaman out of the model. Flame Shock (12 s) stays in every situation under the D-020 rule. I recommend keeping that until E-19 gives real kill times.
- **Restoration's other list:** `mana_first` (rank 1 Riptide) is left out. Only the default is used.

## Checks
- Lua tests: 384 pass on 5.1 and 5.3 (9 new). test_import 5/5, test_fightlen 21/21, test_levelsim 35/35, and both importer `--check`s pass.
- **Deliberate breaks:** 13 of 13 are caught. Three slipped through at first, and each now has its own test: Riptide shown when alone, Fire Nova shown with one enemy, and Earthbind Totem's role.
- **Audit:** with every class supported, the "no other class named" check in the release test had nothing left to check, so I removed it.
- Two builds give the same sha256, and so does a fresh clone.

## Test steps (in game)
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. **Shaman at 10+:** type `/classintel`, then open My kit. Hover 5 abilities, totems included, and check our line against the game's tooltip.
3. **How to play, Questing (Enhancement):** the imbue, Lightning Shield, Searing Totem, Flame Shock pull, Stormstrike and Earth Shock should show. Click **Several enemies**: Magma Totem and Fire Nova. Click **Dungeon: trash**: "let the tank pull" and the group totems.
4. **With Maelstrom Weapon:** the label should say "Maelstrom Weapon build", with the 5-stacks Lightning Bolt step.
5. **Restoration, Dungeon: boss:** Riptide, then Chain Heal.
6. **Shaman below 10:** the starter steps should show.
7. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`.

**Reply to send:**
> 0.3.12-m3 tested on a level <N> <spec> Shaman. File attached. My kit: <ok / lines wrong>. Steps: <ok / problems>. Flame Shock: <keep / follow the model>. Errors: <none / text>.

## Package block
- **Version:** 0.3.12-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.11-m3 (commit `0978cf6`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.12-m3.zip`, sha256 `2d6804755920e42a2a8ce4345464f68980a1cfb7740170511620b53464129913`
