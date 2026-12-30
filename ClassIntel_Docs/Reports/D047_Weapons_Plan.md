# D-047 plan: weapons and what to put on them (design only, no code)
Sources: [M] Method Forever, [WT] Warcraft Tavern Forever (read 2026-12-30; parts of the WT pages were cut off, so facts marked (part) came from a summary of the rest and are re-read before building), [sim] WoWSims Forever `fd91935` (MIT), [game] the client API. Icy Veins and Mobalytics return 403 here; your owner-read facts are used where you gave them (D-046), marked [IV]/[MOB]. Nothing below is built.

## 1. Which abilities care about weapon speed (Forever spell code, [sim])
"Normalized" means the game uses a fixed speed, so only the weapon's DPS matters; otherwise a slower weapon hits harder per swing.

| Class | Speed matters (slow is better) | Normalized (DPS only) | Weapon-type rule |
|---|---|---|---|
| Warrior | Heroic Strike, Cleave, Slam, white hits (and rage per hit) | Mortal Strike, Overpower, Whirlwind, Spearing Strike | none |
| Rogue | Shank (Forever-only; off-hand, so a slow off hand) | Sinister Strike, Backstab, Ambush | Backstab and Ambush need a main-hand dagger; Hack and Slash (Combat talent, 30) gives every type a bonus: maces armor, swords and axes extra hits, fists and daggers crit |
| Shaman | Flametongue (damage x swing speed), Windfury, Rockbiter threat | Stormstrike | none; no dual wield on Forever (no spell or talent in `sim/shaman`) |
| Paladin | Seal of Command (7 hits a minute, full weapon damage), Seal of Righteousness (one-handers below 2.0 speed lose damage; two-handers get a fixed x1.2) | Holy Strike | none |
| Hunter | Raptor Strike (melee) | Mongoose Bite (melee), Aimed Shot, Multi-Shot (ranged) | none |
| Druid | Feral forms use the weapon's damage ([M], [sim] feral.go) | | none |
Classic difference: Shank, Hack and Slash, Seal of Fury, Spearing Strike and Holy Strike are Forever-only. Seal of Righteousness's speed rule is Forever's ([sim] comment: "measured").

## 2. Proposed weapon advice per spec and level band
| Class / spec | Levels | Advice (short) | Sources |
|---|---|---|---|
| Warrior Arms | 1-60 | slow two-hander; the weapon is almost all your damage | [M] 95-100%, [WT], [sim] Slam/HS |
| Warrior Fury | 20-60 | two one-handers (Dual Wield at 20), slow main hand | [WT] (part), [sim] HS unnormalized |
| Warrior Fury | 1-19 | slow two-hander until Dual Wield | inference (labelled) |
| Warrior Prot | 10-60 | one-hander and shield | [M] |
| Rogue Assassination, Subtlety | 10-60 | dagger in the main hand (Backstab, Ambush); Dual Wield at 10 | [M], [WT] (part), [sim] dagger check |
| Rogue Combat | 10-60 | not a dagger in the main hand (Sinister Strike); any type from 30 (Hack and Slash); slow off hand once you have Shank | [M], [WT] (part), [sim] |
| Rogue (swap) | any | dagger for Ambush/Backstab vs slow main hand for Sinister Strike | your [IV] Subtlety page: not read here; open Q1 |
| Shaman Enhancement | 1-29 | two-hander, or one-hander and shield, with Rockbiter | [M], [WT] |
| Shaman Enhancement | 30-60 | slow two-hander with Windfury | [M]; D-030 sim: Windfury wins only from about 900-1,300 attack power at 50-60 |
| Shaman tanking | any | one-hander and shield, Rockbiter | [M] |
| Shaman Elemental, Resto | any | spell power weapon; no imbue advice in the guides | [WT] (part) |
| Paladin Retribution | 1-60 | slow, hard-hitting weapon (Seal of Command, Righteousness); two-hander or one-hander both fine; spell power helps | [M], [WT] (part), [sim] |
| Paladin Protection | any | one-hander and shield; faster weapon for Seal of Fury (a flat bonus per hit) | [WT] (part), [M] tanking |
| Paladin Holy | any | one-hander with spell power; slower is better for Seal of Righteousness | [WT] (part), [sim] |
| Hunter (all) | any | best ranged weapon first (Auto Shot's base damage) | [M] |
| Hunter Survival | any | two-hander or staff for melee weaving (Raptor Strike, Mongoose Bite) | [WT] (part), your [MOB] |
| Druid Feral | 10-60 | two-hand mace, staff or polearm (20) with the highest DPS | [M] |
| Druid Balance, Resto | any | spell power staff | [M] |
Not advised: item names (guides list them, but item drops and quests change; open Q3).

## 3. Imbues, poisons, stones
- **Shaman:** Rockbiter 1, Flametongue 10, Frostbrand 20, Windfury 30 ([game]/Learn.lua levels, [WT] agrees). One weapon only. Advice as section 2; D-029/D-030 sim: Rockbiter and Flametongue mostly tie below 40, so no Flametongue step unless a guide says so.
- **Rogue:** poisons from 20 (a quest on Forever, [M] [WT]); Instant 20, Crippling 20, Mind-numbing 24, Deadly 30, Wound 32 (Learn.lua). [M]: Instant and Deadly together around 30. Which hand: no Forever source says; open Q2.
- **Stones:** [M] [WT] say sharpening stones stack with poisons. Rule from the game: sharpening stones for blades, weightstones for blunt weapons. Their levels by rank need item data; open Q4.
- **Paladin seals:** speed rules as in section 1; already covered by How to play's Seal steps, so only a one-line link from Weapons.

## 4. What ClassIntel can read ([game])
| Need | Call | Proven on Forever? |
|---|---|---|
| Item in main hand, off hand, ranged (slots 16/17/18) | `GetInventoryItemID` | yes (E-22 wand check) |
| Weapon type (subclass) and one-hand/two-hand (equip location) | `C_Item.GetItemInfoInstant` / `GetItemInfoInstant` | type yes (E-22); equip location not checked |
| Weapon DPS | `GetItemStats` (E-10) | yes, direct or after the item loads |
| Speed per hand | `UnitAttackSpeed('player')` | read by E-10's fallback; not checked per hand |
| Weapon skills known, and skill level | `GetSkillLineInfo` (Classic) or a newer call | no: probe E-27 |
| Poison or imbue on each hand | `GetWeaponEnchantInfo` | no: probe E-27 |
| Dual Wield known | `IsPlayerSpell` / spellbook | ID on Forever unknown: probe E-27 |
| Where to train a weapon skill | weapon master trainer window (seen in D-037: "Daggers", "Staves") | the window yes; the trainers' places need a guide |
**Probe E-27** (ClassIntelCheck only): at login and on `UNIT_INVENTORY_CHANGED`: each weapon slot's type, equip location, speed, DPS, enchant state; the skill list (name, rank, max). No names or GUIDs.

## 5. Display (My kit, display only)
- Section "Weapons" under Trainer, gold heading.
  - **What to look for:** one line for your spec and level (section 2), with its source label and a tooltip giving the reason (which abilities like it).
  - **What you have:** main hand, off hand, ranged: type, one-hand/two-hand, speed, DPS (game).
  - **Mismatch note** (only when sure): e.g. "Backstab needs a dagger in your main hand", "Fury: you can carry a second weapon from 20", "no poison on your weapons" (from 20).
  - **Weapon skills:** a weapon type your class can use but you haven't learned: "Learn it from a weapon master" (game list by class; places by guide).
  - **Imbue or poison line** (Shaman, Rogue) from section 3.
- Never picks, equips, applies or buys anything. Off for classes it doesn't fit (casters show only the spell power line).

## 6. Tests
- Known answers per row of section 2 at levels 10, 20, 30, 40, 60 (fake client weapons).
- Mismatch notes: Subtlety with a sword: note; with a dagger: none; Shaman 1H+shield below 30: none.
- Unknown values (secret, item not loaded, API missing) show nothing, never a wrong note (fail loud in the probe).
- Banned words, text in Text.lua, every line labelled; casters get no melee advice.
- Deliberate breaks for each rule.

## 7. Effort
- Part 1: probe E-27 package (half a session) and your test on Rogue, Warrior, Shaman, Hunter.
- Part 2: Weapons section (one session), after the probe proves the calls.

## Open questions
1. Rogue dagger swap: your Icy Veins Subtlety facts (when to swap, which weapons), since I can't read the page.
2. Poison per hand: no Forever source says which goes where. Show both without a hand, or do you have a source?
3. Item names (the guides' weapon tables): leave out (my recommendation), or show as "for example" with the guide named?
4. Stones: show the type rule only (blade vs blunt), without levels?
5. Fury below 20: show "two-hander until Dual Wield" as a labelled inference, or nothing?
