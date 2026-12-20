# ClassIntel - Sources

DOC VERSION: 1.0.0-draft  |  DATE: 2026-12-18. What each fact comes from, the label the player sees, and how it is refreshed.

| Fact | Source | Label shown | Licence / use | Refresh |
|---|---|---|---|---|
| Class, race, level | Game: `UnitClass`, `UnitRace`, `UnitLevel` | game | client API | On login and `PLAYER_LEVEL_UP` |
| Learned abilities | Game: spellbook (Evidence E-01..E-03) | game | client API | On login, `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE` |
| Talents, spec | Game: trait tree groups (E-04..E-06) | game | client API | `TRAIT_CONFIG_UPDATED`, `PLAYER_TALENT_UPDATE`, `CHARACTER_POINTS_CHANGED` |
| Spell tooltip text | Game: `GameTooltip:SetSpellByID` | game | shown, never stored | live |
| Equipped weapon damage per second, main stats | Game: item stats, `UnitStat`, `UnitDamage`/`UnitAttackSpeed` (E-10, E-11) | game | client API | `PLAYER_EQUIPMENT_CHANGED`, `UNIT_INVENTORY_CHANGED` |
| Level 60 priority lists per spec | WoWSims Forever, github.com/wowsims/forever, `ui/specs/<class>/<spec>/apls/` (and Holy's `builds/`) | sim | MIT; data imported by our tool; credit in THIRD_PARTY.md with the commit | Pinned commit; re-import on request; tool flags a changed file by sha256 |
| "Sims level 60 only" | WoWSims `sim/core/constants.go` `CharacterLevel = 60` [user] | (header note) | MIT | Checked at each import |
| Stat priority at 60 | WoWSims via BiSIntel (run time only) | sim | read from BiSIntel while the game runs, never copied (GPL-3.0) | live |
| Leveling adjustments, role tips, gear hint | Leveling guides: Mobalytics, Method, Warcraft Tavern, Icy Veins [user] | guide (with the guide's name and link) | Facts only; **our own words; no text copied** [user] | Reviewed per class milestone; date of check stored per tip |
| Ability role tag and plain line | Our table per class (`ClassIntel/Data/<Class>.lua`), keyed by English name, written in our words from what the guides say; the game tooltip is shown above it | guide (abilities not in the table: game) | ours (MIT) | Per class milestone; checked against tooltips in the live gate |
| Forever-specific class changes | Blizzard's Forever notes, as BiSIntel records them [inherited] | guide | facts only | Per milestone (Q-04) |
| Event and API names on 1.60.1 | Gethe/wow-ui-source branch `forever` (Blizzard_APIDocumentationGenerated), as BiSIntel's `tools/wow_events_1.60.1.txt` lists them [file] | - | reference only | When the client updates |
| UI look | EmpireIntel `UI/Theme.lua`, `UI/Window.lua`, `UI/Table.lua`, `Platform/UI.lua` [user] | - | MIT, same author; copied and credited | Re-synced when EmpireIntel's look changes |

## Rules

- A tip without a source is not shipped.
- "guide-based" is shown wherever no sim covers the case (all levels below 60, multi-mob, off-spec roles).
- Guide links are shown as copyable text (the game cannot open a browser).
- Each guide tip stores: guide name, URL, date read, our wording. No guide text is stored in the repo.
- M3 (D-013): How to play's guide steps come from method.gg/wow-forever/wow-forever-paladin-leveling-guide-and-talents (read in full, page updated 14 Nov 2026) and warcrafttavern.com/forever/guides/paladin-leveling (read in part), both on 2026-12-19; the facts used are listed at the top of Data/PaladinPlay.lua. Icy Veins (wow-forever/protection-paladin-leveling) and Mobalytics (wow-forever/classes/paladin-leveling-guide) answered HTTP 403 to an automated read: not used. Neither used guide gives a drink-at threshold, so ClassIntel gives none.
- Part 6 (Warlock, 0.3.8-m3): method.gg/wow-forever/wow-forever-warlock-leveling-guide-and-talents (updated 10 Dec 2026) and warcrafttavern.com/forever/guides/warlock-leveling (the old wow-forever/guides address answers 404), read 2026-12-20; the facts used are listed at the top of Data/WarlockPlay.lua. Neither gives dungeon or tough-enemy advice we could use, so no such Warlock steps are written.
- Learn levels and talent tiers (D-019): `python3 tools/import_learn.py <checkout>` rewrites Data/Learn.lua from `ui/sim/talents/trees/<class>.json` (tier, column, max points) and the spell rows' SpellLevel by rank (`sim/<class>/spell_data_auto_gen.go`, `spells_auto_gen.go`), labelled sim; `--check` fails when it changed. In game the trainer's own levels (saved visit, game) win. E-20 checks both against the game. The same tool writes each class's `long` table (D-020, label sim): a spell row whose damage over time on the enemy lasts past 22 s (the 25 s short fight less a 3 s pull), whose debuff stacks 3 or more, or whose cooldown is 2 min or more. A damage step led by such a spell is left out of Questing and Dungeon: trash. This stands in for running the level 60 lists at 25 s and 180 s, which needs the Go sim with generated protos (not available here or yet on the user's PC).
- WoWSims refresh: `python3 tools/import_wowsims.py <checkout>` rewrites Data/Rotations.lua; `--check` fails when a pinned file's sha256 or the output changed; Tests/test_play.lua fails when a new spell in a list has no step and no reason.

| "Coming soon" levels | The class trainer window (`GetTrainerServiceLevelReq`), saved when it closes | game | the game | Each trainer visit (D-007) |
- D-021 (0.3.9-m3): Warcraft Tavern Classic threat guide, warcrafttavern.com/wow-classic/guides/threat-guide-reference-table (Taladril, no date; DPS keep their threat below the tank's and slow down if needed) and its Classic dungeon and raid healing guide, warcrafttavern.com/wow-classic/guides/wow-classic-dungeon-raid-healing-guide (the tank pulls), read 2026-12-20: the Warlock dungeon step. No source found on Fear in a group or Soulstone: said in the step's tooltip. Method's Warlock guide (re-read 2026-12-20): Affliction puts its damage over time spells on "and then" finishes with a wand; the Warlock wand step says so.
- D-021 fight lengths: our own model, tools/levelsim/fightlen.py (sim data: CreatureStatsByLevel, spell rows, Bane of Agony's ramp in sim/warlock/agony.go). Refreshed with `python3 -I tools/import_learn.py <checkout>`; E-19's real fight lengths replace it when given (`--e19`).
- D-022 wands: wand DPS by item level fitted from WoWSims' green wands (assets/database/db.json, label sim); Wand Specialization +13% / +25% from the sim spell curves (Mage 6057, Priest 14524).
- Part 9 (Shaman, 0.3.12-m3): method.gg/wow-forever/wow-forever-shaman-leveling-guide-and-talents (updated 24 Nov 2026) and warcrafttavern.com/forever/guides/shaman-leveling (no date), read 2026-12-20; the facts used are listed at the top of Data/ShamanPlay.lua. WoWSims sim/shaman/*.go and sim/siml/names.json (MIT, pin 784897e) for the sim-labelled lines and Lightning Mastery's siml name.
- Part 8 (Priest, 0.3.11-m3): method.gg/wow-forever/wow-forever-priest-leveling-guide-and-talents (updated 5 Dec 2026) and warcrafttavern.com/forever/guides/priest-leveling (no date), read 2026-12-20; the facts used are listed at the top of Data/PriestPlay.lua. WoWSims sim/priest/*.go (MIT, pin 784897e) for the sim-labelled lines. Fight-length verdicts for Shadow Word: Pain and Devouring Plague (tools/levelsim/fightlen.py, D-021).
- Part 7 (Hunter, 0.3.10-m3): method.gg/wow-forever/wow-forever-hunter-leveling-guide-and-talents (updated 28 Nov 2026) and warcrafttavern.com/forever/guides/hunter-leveling (no date; only its first part was read word for word), read 2026-12-20; the facts used are listed at the top of Data/HunterPlay.lua. The dungeon step uses Warcraft Tavern's threat guide (D-021).
