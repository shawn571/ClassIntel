# ClassIntel - Evidence plan

DOC VERSION: 1.0.0-draft  |  DATE: 2026-12-18. Which client calls must be proven on WoW Forever 1.60.1 before ClassIntel uses them. Nothing here is run until M1 is approved.

**How:** a separate probe add-on, `ClassIntelCheck/` (the EmpireIntelCheck pattern). It runs every check in `pcall`, writes results to `ClassIntelCheckDB` (class, level and spell IDs only: no names, GUIDs or realm), and prints one summary line. The user plays normally, `/reload`s, and sends `WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua`. Install or update: `/reload` is enough, a first install of a new add-on folder too (D-003).

**Test characters:** a Paladin at level 1-9 (no talents), one at 10+ with points spent, and one at 60 if the user has one. A non-Paladin is a bonus (shows the class-agnostic parts work).

## Already known (not re-proven, but re-checked by the probe)

| Fact | Status | From |
|---|---|---|
| `C_SpellBook.IsSpellKnown(id)` works with one argument and returns true / false | observed on 1.60.1 | EmpireIntel EI-E-44 [inherited] |
| Forever: one spec per class; talents are one trait tree split into groups (Holy / Protection / Retribution) | reported by the user to BiSIntel | BiSIntel Core.lua comment [inherited] |
| Points per group via `C_Traits.GetGroupDisplayInfoByTreeID` + `C_Traits.GetGroupCurrencyInfo` (what Forever's own talent frame does) | used by BiSIntel | BiSIntel Core.lua [inherited] |
| `C_SpecializationInfo.GetTalentInfo` errors on 1.60.1 and taints: **never call** | reported | BiSIntel Core.lua [inherited] |
| Events listed above in Sources.md exist on 1.60.1 | file | BiSIntel tools/wow_events_1.60.1.txt [file] |

## Checks

| ID | Question | Calls tried (in order; first that works wins) | Pass when | If it fails |
|---|---|---|---|---|
| E-01 | Can we list the spellbook? | `C_SpellBook.GetNumSpellBookSkillLines` + `GetSpellBookSkillLineInfo` + `GetSpellBookItemInfo(i, Enum.SpellBookSpellBank.Player)`; old `GetNumSpellTabs` / `GetSpellTabInfo` / `GetSpellBookItemInfo(i, "spell")` | Every class ability on the character's action bars appears with a spell ID | Fall back to `IsSpellKnown` over our class table only |
| E-02 | Ranks: does the book show every rank or only the highest? Which ID does `IsSpellKnown` want (rank 1 or current)? | E-01 list + `C_Spell.GetSpellSubtext`, `IsSpellKnown(rank1ID)`, `IsPlayerSpell` | We can map a WoWSims spell ID to "known" correctly for a rank-2+ spell | Match by spell name from `C_Spell.GetSpellInfo` |
| E-03 | `IsSpellKnown` vs `IsPlayerSpell` for talent-granted spells (for example Holy Shock, Consecration) | both, on a talent spell | Both true when learned; false when not | Use the trait read (E-05) for talent spells |
| E-04 | Do talents exist below level 10? What does the tree say with 0 points? | `C_ClassTalents.GetActiveConfigID`, `C_Traits.GetConfigInfo` | Below 10: no points, no error; 10+: a config ID | Show "no spec yet" |
| E-05 | Points per group (spec detection) | `C_Traits.GetGroupDisplayInfoByTreeID`, `GetGroupCurrencyInfo`; else the sum of purchased ranks per group via `GetTreeNodes` / `GetNodeInfo` | The three group totals match the talent frame | Spec unknown; the player picks one on the welcome (stored, display only) |
| E-06 | Which talents are bought, and their spell IDs (for role cards "you have / lacks") | `C_Traits.GetNodeInfo` -> `GetEntryInfo` -> `GetDefinitionInfo` (`spellID`) | Every bought talent gives a spell ID and rank | Role cards list spells only, not talents |
| E-07 | Can the game tell us future spells (level learned)? | `C_SpellBook` future-spell flags in E-01 list (`isFuture` / item type "FUTURESPELL"), `C_Spell.GetSpellLevelLearned` | A level-5 Paladin's list holds spells for later levels with their level | "Coming soon" uses our class table (guide) |
| E-08 | Tooltip for a spell ID | `GameTooltip:SetSpellByID(id)` | Tooltip shows on hover, no taint warning | Show our plain line only |
| E-09 | Spell icon and name | `C_Spell.GetSpellInfo(id)` (table) / `GetSpellInfo` (old) / `C_Spell.GetSpellTexture` | Name and icon for every kit spell | Name only |
| E-10 | Equipped weapon damage per second | `GetInventoryItemLink("player", 16/17/18)` + `C_Item.GetItemStats` / `GetItemStats` (`ITEM_MOD_DAMAGE_PER_SECOND_SHORT`); `UnitDamage` + `UnitAttackSpeed` as a cross-check | Matches the item tooltip's "damage per second" | Show `UnitDamage`-based figure, labelled estimate |
| E-11 | Main stats | `UnitStat("player", 1..5)` | Matches the character pane | Hide the stat line |
| E-12 | Events fire as expected (per event: pass = seen; fail = its cause happened but not seen; n/a = no cause yet; D-004) | `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE`, `PLAYER_LEVEL_UP`, `TRAIT_CONFIG_UPDATED`, `PLAYER_TALENT_UPDATE`, `CHARACTER_POINTS_CHANGED` (counted while the user levels / respecs) | Each fires once or more on its action | Re-read on window open |
| E-13 | BiSIntel present and readable at run time | `C_AddOns.IsAddOnLoaded("BiSIntel")`, `type(_G.BiSIntel)`; record which functions exist (no call) | Recorded; nothing called until Q-02 is decided | Text-only handoff |
| E-15 | **Observed (D-006, Rogue 18-19):** "unavailable" = level too low (74 then 80, all above the player's level; 6 available at or below). Bugs: only 80 of 95 / 89 rows stored (probe guard), filters read only at show. Fixed in 0.1.3-m1. |  |  |  |
| E-15 | **Observed pass (D-005):** 6 services at 60, each with spell ID, name and level. Fields as seen: 1st name, 2nd service type, 3rd icon file ID; no rank text. "Unavailable" at 60 may mean "can't learn here", not "later" [reported, the user's reading]. | | | |
| E-15 | Spell levels from the trainer (Forever lists no future spells in the spellbook, D-004) | `GetNumTrainerServices`, `GetTrainerServiceInfo`, `GetTrainerServiceLevelReq`, `GetTrainerServiceTypeFilter` (read, never set), `C_TooltipInfo.GetTrainerService` (spell ID) when present; read 1.5 s after `TRAINER_SHOW`, once per visit | Each service has its level required | "Coming soon" from our class table (guide) |
| E-14 | Combat and taint | Open/close the probe's frame in and out of combat; `InCombatLockdown()` | No `ADDON_ACTION_BLOCKED` / `FORBIDDEN` | Keep the window closed in combat (Intel default) |

Output per check: `pass` / `fail` / `fallback used`, the call that worked, and a short value sample (spell IDs, counts). The M1 report lists each with tags [reported] (from the user's file).

## M2: checked in the M2 live test (0.2.0-m2)

| ID | Question | Call | Pass when |
|---|---|---|---|
| M2-1 | Talent group names | `C_Traits.GetGroupDisplayInfoByTreeID(treeID)` entries `{ groupID, displayName, orderIndex }` [inherited: BiSIntel] | The welcome and the footer name your spec; the points match the talent frame |
| M2-2 | The class line of the spellbook | skill line named like `UnitClass`'s first value | My kit lists your class abilities and not General (Attack, professions) |
| M2-3 | The welcome after a /reload | `PLAYER_ENTERING_WORLD` (isInitialLogin, isReloadingUi) | Shown at login, not after `/reload` (if it shows after a reload, the client gives no arguments) |
| M2-4 | Profession trainers | `IsTradeskillTrainer()` | A profession trainer's window does not change "Coming soon" |
| M2-5 | Level after a level up | `UnitLevel` 1 s after `PLAYER_LEVEL_UP` | The footer shows the new level |
| M2-6 | Trainer filters (D-007 finding 3) | the trainer's own filter menu | Note whether Available / Unavailable / Already known stay ticked between visits |
| E-16 | Which talent group is which spec (D-008) | `GetGroupDisplayInfoByTreeID` (every group: id, name, order, raw), every node's full `groupIDs`, points per group counted by any group and by the first group, `GetGroupCurrencyInfo(config, ids)` raw | The three spec groups can be named from the file, and "by any group" matches the talent frame |
| E-17 | Base stats by class, race, level and form (D-009) | `UnitStat` 1-5 (base, stat, posBuff, negBuff), `UnitHealthMax`, `UnitPowerMax(0)`, `GetCritChance`, `GetSpellCritChance` 1-7, `GetDodgeChance`, `GetShapeshiftForm`; D-031: `UnitArmor` (base, effective, buffs) and Stamina, Intellect and armor summed over worn items (`GetInventoryItemLink` 1-19, `GetItemStats`), items worn, none worn; `UnitRace` file name and ID per run; a target that is not a player: `UnitLevel`, `UnitClassification`, `UnitHealthMax`, `UnitCreatureType` | One stats record per class:race:level:form, matching the D-009 point 7 model; a form record shows whether forms change UnitStat. D-012: the target's max health is a secret value on Forever, saved as "secret"; `issecretvalue` / `canaccessvalue`: **proven present on Forever** (D-013) |
| E-18 | The talents that pick How to play's steps (D-014): Unsealed Wrath, Seal of Command, Consecrated Ground | `C_Traits.GetTreeNodes` + `GetNodeInfo` (`entryIDs`, `ranksPurchased`, `maxRanks`) + `GetEntryInfo` + `GetDefinitionInfo` (spell ID, name); `IsPlayerSpell` as a second path | Each name found in the tree with node, spell ID and ranks; IsPlayerSpell agrees with the ranks bought. Not proven yet (0.3.1-m3) |
| E-19 | The leveling log (D-018): fight length, the experience it gave, the rest until health and mana are full, deaths, per level | `PLAYER_REGEN_DISABLED` / `ENABLED`, `GetTime`, `UnitXP` / `UnitXPMax`, `UnitHealth` / `UnitPower` (player only; a secret is never used), `PLAYER_DEAD`, `UNIT_HEALTH` / `UNIT_POWER_UPDATE` | At least one fight that gave experience, with its rest. Not proven yet (0.3.4-m3) |
| E-19 (schema 2, D-025) | The same log kept per class and across probe versions, with travel time, tough fights and the spells cast per level | as above, plus `UNIT_SPELLCAST_SUCCEEDED` (player; spell ID only, the cast GUID is never saved) | Levels 1-9 on a new character of each class; not proven yet (0.3.14-m3) |
| E-19 health and mana (D-025 follow-up) | Health lost and mana used per fight, in % of max (`hpLost`, `manaUsed`); sets enemy damage apart from food speed | `UnitHealth` / `UnitHealthMax`, `UnitPower` / `UnitPowerMax` (player only) | Any fight; not proven yet (0.3.15-m3) |
| E-19 build (D-027) | The talent build each fight was fought with (node ID and rank, per level; at most 8 builds per class and band) | `C_ClassTalents.GetActiveConfigID`, `C_Traits.GetConfigInfo` / `GetTreeNodes` / `GetNodeInfo` (read out of combat only) | A fight at level 10+ after spending a point; not proven yet (0.3.16-m3) |
| E-20 | D-019's data against the game: the tier and max ranks of the talents E-18 checks, and the trainer's learn level of some spells, against Data/Learn.lua (WoWSims) | `C_Traits.GetNodeInfo` `posY` (row = order of posY in the node's group) and `maxRanks`; the saved E-15 trainer visit | Every tier, max rank and trainer level agrees. Not proven yet (0.3.4-m3): that posY order is the row is a guess |
| E-21 | The calls the situation pick reads (D-020) | `IsInInstance`, `IsInGroup`, `UnitExists`, `UnitLevel` (player and target), `UnitClassification`, `UnitIsPlayer` (target), at each run and each target change; never health | Every call exists and gives plain (not secret) values, and at least one target is seen. Not proven yet (0.3.7-m3) |
| E-22 | The ranged slot, for "you don't have a wand yet" (D-022) | `GetInventoryItemID("player", 18)`, then `C_Item.GetItemInfoInstant` (else the global) for its item class and subclass, at each run | The call exists; an empty slot reads as no item; a wand gives class 2, subclass 19 (both paths saved). Not proven yet (0.3.9-m3) |
| E-23 | Movement out of combat, to calibrate the yards between pulls (D-028) | Once a second out of combat: `GetUnitSpeed("player")` (current and run speed), `IsMounted()`, and speed buffs by spell ID (`C_UnitAuras.GetPlayerAuraBySpellID`, else `UnitBuff`); trips from one fight's end to the next pull; the riding trainer's level from an E-15 row with "Riding" | The calls exist; run speed is 7 yards a second at 100%; trips and yards per level saved, capped; the first level on a mount and the riding level seen. Not proven yet (0.3.17-m3) |
| E-24 | When stats come back secret (D-032) | Every E-17 read: which fields were secret (a secret value, or the saved `"secret"`), `InCombatLockdown()` at the read, the run's reason (login, form, level up, trainer, command), form and level; kept in `statsSecretLog` (last 20) and on the record (`statsSecret`, `secretFields`, `inCombat`) | Seen once: a 0.3.1-m3 no-form Paladin record, reason "form", held "secret" for every UnitStat field, melee crit and dodge. Is it combat only, or a form change? Not proven yet (0.3.19-m3) |
| E-19 | Leveling kill, rest and death times, to calibrate the leveling sim (D-014; next probe package) | `PLAYER_REGEN_DISABLED/ENABLED`, combat log `PARTY_KILL` (count only), Drink / Food buffs, `PLAYER_DEAD`, `PLAYER_XP_UPDATE` | Planned; see Leveling_Sim_Phase0.md section 5 |
