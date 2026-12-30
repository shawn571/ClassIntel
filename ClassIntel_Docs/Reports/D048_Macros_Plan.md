# D-048 plan: a Macros tab (design only, no code)
Sources, read 2026-12-30: [M] Method Forever class guides (Druid's macro section only through a summary: re-read before building); [WT-R] Warcraft Tavern Forever "Rogue Addons & Macros" and [WT-M] "Mage Addons & Macros" (the only two WT macro pages; several of their macros are broken as written, noted below); [IV] Icy Veins Forever Subtlety and [MOB] Mobalytics Forever Hunter, your reading (both 403 here). Levels: Data/Learn.lua (WoWSims Forever `fd91935`). Macro text below is ours, written from each guide's idea, not copied.

## 1. Macro list (first version: only ideas a guide gives, plus the two you named)
| Class / spec | Macro (what it does) | Our text (sketch) | Needs | From level | Source |
|---|---|---|---|---|---|
| Rogue (dagger + slow weapon) | Ambush: dagger to main hand, then Ambush | `#showtooltip Ambush` / `/equipslot 16 <dagger>` / `/equipslot 17 <slow weapon>` / `/cast Ambush` | Ambush, Dual Wield, two weapons | 18 | [IV] idea (their text is garbled: not used) |
| Rogue (pair of the above) | Sinister Strike: slow weapon back to main hand, then Sinister Strike | `#showtooltip Sinister Strike` / `/equipslot 16 <slow weapon>` / `/equipslot 17 <dagger>` / `/startattack` / `/cast Sinister Strike` | as above | 18 | [IV] |
| Rogue (all) | One-button attack | `#showtooltip Sinister Strike` / `/startattack` / `/cast Sinister Strike` | Sinister Strike | 1 | [WT-R] |
| Rogue (all) | Stealth that never cancels itself | `#showtooltip Stealth` / `/cast !Stealth` | Stealth | 1 | [WT-R] |
| Rogue (all) | Pick Pocket, then open | `#showtooltip Ambush` / `/cast Pick Pocket` / `/cast Ambush` | Pick Pocket, Ambush | 18 (Pick Pocket 4) | [M] |
| Rogue (all) | Distract at the cursor | `/cast [@cursor] Distract` | Distract | 22 | [WT-R] |
| Rogue (all) | Blind the enemy under your mouse | `/cast [@mouseover,harm,nodead][] Blind` | Blind | 34 | [WT-R] |
| Hunter (Survival) | One-button melee | `#showtooltip` / `/startattack` / `/cast Mongoose Bite` / `/cast Raptor Strike` | Raptor Strike (1), Mongoose Bite (16) | 1 (16 for both) | [MOB] |
| Mage | Blizzard / Flamestrike at the cursor | `#showtooltip Blizzard` / `/cast [@cursor] Blizzard` | Blizzard (20) / Flamestrike (16) | 16 / 20 | [WT-M] |
| Mage | Fire Blast under the mouse | `/cast [@mouseover,harm,nodead][] Fire Blast` | Fire Blast | 6 | [WT-M] |
| Mage | Remove Lesser Curse under the mouse | `/cast [@mouseover,help,nodead][] Remove Lesser Curse` | Remove Lesser Curse | 18 | [WT-M] |
| Druid | One key for travel: water, outdoors, else Cat Form | `#showtooltip` / `/cast [swimming] Aquatic Form; [outdoors] Travel Form; Cat Form` | Aquatic 16, Travel 30, Cat 20 | 30 (the fallback lines from 16/20) | [M] (summary) |
| Druid | Regrowth on the friend under the mouse, else target, else yourself | `/cast [@mouseover,help,nodead][help,nodead][@player] Regrowth` | Regrowth | 12 | [M] (summary) |
| Druid | Entangling Roots on the enemy under the mouse | `/cast [@mouseover,harm,nodead][] Entangling Roots` | Entangling Roots | 8 | [M] (summary) |
Not listed (broken in the guide or no source): WT Riposte "or", "Gouge/Blind", "Arcane Power/Combustion", the Ice Block toggle (cancels and recasts), the PvP poison swap (missing quote); Warrior, Warlock, Priest, Paladin, Shaman (no guide macros; the Warlock pet-attack keybind idea is a keybind, not a macro).
Weapon names: the swap pair needs the player's own items. ClassIntel fills them from E-27 (the main-hand dagger and the other weapon in the bags or hands) only if the item name is readable; otherwise the copy box shows `<your dagger>` for the player to fill in. Open Q2.

## 2. Forever's macro system: what to verify (probe E-28, ClassIntelCheck only)
- **Calls:** `GetNumMacros` (account and character counts), `MAX_ACCOUNT_MACROS` / `MAX_CHARACTER_MACROS`, `CreateMacro`, `PickupMacro`, `GetMacroInfo`, `EditMacro`; whether each exists and whether a call from an add-on is blocked (ADDON_ACTION_BLOCKED / FORBIDDEN, already counted by the probe).
- **Write test:** only when you type `/cicheck macro`, out of combat: create one test macro on the character list (named `CICHECK`), read it back, then delete it (`DeleteMacro`), and record each step's result. Never touches an existing macro; refuses when the list is full.
- **Commands:** whether `/castsequence`, `/startattack`, `/equipslot`, `[@cursor]`, `[@mouseover]`, `!Spell`, `[swimming]`, `[outdoors]` work can't be proven by an add-on call: you test the macros themselves in game (section 5), one run per class.

## 3. Display (display only)
- New tab "Macros" after How to play (hidden in release until its ready flag is on).
- Per macro: name, one line on what it does, the level it becomes usable, its source label (guide named), and a "needs" line (spells and items you don't have yet are dimmed: "Ambush at 18").
- **Copy box (always):** the text in a selectable box: "Click, then press Ctrl+C", then "Type /macro, click New, give it a name, paste, pick an icon, drag it to your bar."
- **"Create macro" button** (only if E-28 proves it works): out of combat, only on the player's click; never overwrites (a macro with that name exists: says so and does nothing); checks the free slots first ("Your macro list is full: delete one first"); then picks it up so the player drags it to a bar. It never places it on a bar itself.
- Unsupported class or spec with no macros: "No macros for <spec> yet."

## 4. Tests
- Each macro shows only its approved specs; levels match Learn.lua (Ambush pair from 18; Mongoose Bite line from 16).
- Every macro text is 255 characters or fewer, uses only spell names that exist in Learn.lua for that class, and has no unfilled `<…>` unless the item can't be read.
- The button: hidden when E-28 says no; refuses in combat, on a full list and on a name that exists; never calls `EditMacro` or `DeleteMacro`; calls `PickupMacro` only after a successful create.
- Copy box text equals the macro text; text in Text.lua, banned words, source labels.
- Deliberate breaks for each rule.

## 5. Effort
- Part 1: probe E-28 (half a session), with the in-game macro check on Rogue, Hunter, Mage and Druid.
- Part 2: the Macros tab with the copy box (one session).
- Part 3: the "Create macro" button, only if E-28 passes (half a session).

## Open questions
1. Is the list above enough for a first version (guide ideas only), or do you want our own macros for classes with no guide macros (e.g. Warrior Charge + /startattack, Hunter pet attack), labelled as ClassIntel's?
2. Weapon names in the Rogue swap pair: fill from the player's items (E-27) or always leave `<your dagger>` for the player?
3. The E-28 write test (create, read back, delete one macro named CICHECK): OK to run on your character?
4. Druid travel macro: show it from 16 with the forms you have, or only from 30 when it is complete?
