# ClassIntel - Requirements v1

DOC VERSION: 1.0.0-draft  |  DATE: 2026-12-18  |  STATUS: **Approved (D-002, 2026-12-18).**
Scope source: the user's kickoff message, 2026-12-18 (D-001). Tags: [user] the user's words, [file] seen in a repo file, [inherited] taken from a sister add-on's docs, [inferred], [assumed].

## 1. Product

- ClassIntel: a class helper for **WoW Forever**, client 1.60.1, `## Interface: 16001`, Lua 5.1 [user]. Same family and look as GoldIntel, EmpireIntel, BiSIntel.
- Addon folder `ClassIntel/`, global table `ClassIntel`, frames `ClassIntel*`, SavedVariables `ClassIntelDB` (per account) [proposed].
- Slash: `/classintel` always; `/ci` only if no other add-on has it (BiSIntel's `/bis` rule) [proposed].
- Licence MIT (repo LICENSE) [file].

## 2. Who it is for

- **A player on a class for the first time** [user]. Nothing is assumed.
- **10-second rule** [user]: every screen must make sense to a brand-new player in under 10 seconds; "that outranks feature count".
  - Each screen opens with one plain sentence that says what it is for.
  - At most 7 rows visible before scrolling on the main view of a page.
  - Every game word (DPS, aggro, CC, Seal, proc, mana, downtime, hit...) has a tooltip in plain words (a shared glossary, NFR-04).
  - No numbers without a unit or a label ("weapon damage per second", not "DPS 14.2").

## 3. Functional requirements

### FR-KIT - "My kit"
- FR-KIT-1: Read the character's spellbook, talents and level from the game; list each learned ability.
- FR-KIT-2: Each ability shows: icon, name, **what it is for** in one plain line, and a role tag: **Damage, Survival, Crowd control, Healing, Tanking** [user], plus **Helps the group** (blessings, auras) and **Other** (travel, utility) [Claude, within D-001: a Paladin's blessings and auras fit none of the five].
- FR-KIT-3: Group the list by role tag; the player can filter by tag.
- FR-KIT-4: Hover shows the game's own spell tooltip, and our plain line with its source label.
- FR-KIT-5: "New since last time": abilities learned since the last open are marked (needs a list of known spell IDs per character in saved data; see section 6).
- FR-KIT-6: "Coming soon": the next 1-3 abilities the class learns by level, with the level. Forever's spellbook lists no future spells [reported, D-004], so the levels come from the trainer window when the player has opened one (source **game**, E-15), until then the page says "visit your class trainer once" (D-007: no class-table levels until a source for Forever's levels is named). A trainer service of type "unavailable" means the player's level is too low [reported, D-006]; its level comes from `GetTrainerServiceLevelReq` (source **game**). Known spells have level 0 at the trainer [reported, D-007], so My kit shows no learn level. Every read of one visit is combined, keyed by service type and spell ID, and saved when the window closes (D-007). D-012: shown as the Trainer section at the top of My kit ("Ready now": spells marked available, one per spell at its highest rank; "Coming soon": the next 5 by level) and a line on Home; an "unavailable" spell at or below the visit's level is a talent spell and never ready; a spec switch since the visit asks for a new visit. Unit health is a secret value on Forever and is never used (D-012).

### FR-NOW - "How to play right now"
- FR-NOW-1: A short priority list (3-7 lines) for the character's spec **at its current level**.
- FR-NOW-2: Built from the WoWSims Forever level 60 rotation for the spec [user]; every action whose spell is not learned yet is dropped.
- FR-NOW-3: Then leveling adjustments (mana and downtime, several mobs, no raid buffs), written by us from the leveling guides [user]. Each line carries its label: **sim** (from the WoWSims list, still learned), **guide** (a leveling change), or "guide-based" when no sim exists for this case.
- FR-NOW-4: A "Several enemies" toggle switches to the multi-mob list (guide-based).
- FR-NOW-5: Below level 10 (no talents, no spec yet) the page shows a class-level starter list and says so [inferred: Forever talents start at 10; Evidence E-04].
- FR-NOW-6: Header line: "Based on: WoWSims level 60 list for <spec>, trimmed to what you know at level N, adjusted for leveling (guide)".
- FR-NOW-7 (D-002 Q-03): at level 60 with BiSIntel installed, the page shows only an "Open BiSIntel" button; our own short list only when BiSIntel is missing. M3: the button runs BiSIntel's own `/bisintel` handler (no documented interface yet, Q-02b); if it is missing the page says to type /bisintel.
- FR-NOW-8 (M3): a healing spec's toggle is "Alone / In a group" (Holy fights in melee alone, heals in a group); "One enemy / Several enemies" for the others. Below 10 or with no main spec: the starter steps (guide). Every step's spells come from the imported list or a named guide; tests tie the steps to the list.

### FR-ROLE - Role cards
- FR-ROLE-1: "Tanking as <class/spec>" and "Healing as <class/spec>", also for off-specs [user] (a Ret paladin tanking, a Feral druid healing).
- FR-ROLE-2: Each card has three blocks [user]:
  1. **You have** - abilities from this character's own spellbook that help that role.
  2. **The real <spec> also has** - what the main spec for that role gets that this character lacks (talents, or spells learned later), with the level or talent.
  3. **Tips** - 2-3 short tips, each with a source label.
- FR-ROLE-3: A card for a role the class can't do says so in one line (for example a Rogue healing) [inferred].
- FR-ROLE-4: A one-line honest verdict on top: "Fine for normal dungeons while leveling" / "Hard; tell your group" (guide-based).

### FR-GEAR - Leveling gear hint
- FR-GEAR-1: A simple, labelled estimate [user]: **weapon damage per second and your main stat first; Stamina and Spirit for less downtime**.
- FR-GEAR-2: Hit counts a little: about 5% miss against same-level mobs [user]; shown as a short note, never as a cap to reach.
- FR-GEAR-3: Shows the equipped weapon's damage per second and the spec's main stat; hovering an item in bags or a quest reward is **out of v1** (Q-06) to keep it lean.
- FR-GEAR-4: At level 60 the page hands over to BiSIntel: if BiSIntel is loaded, a button opens BiSIntel's window for this spec through its interface (Q-02); if not, one line says BiSIntel does this. ClassIntel never shows its own level 60 gear list.
- FR-GEAR-5: The page says "estimate, guide-based" in its header.

### FR-WELCOME - First run
- FR-WELCOME-1: On the first login with ClassIntel (per character), a small welcome shows: class, level, spec found (or "no spec yet, you get talents at level 10"), and one button per page; the right page is pre-selected [user]. M2: My kit is lit at every level (How to play comes in M3, D-007). It shows itself at login (not after a /reload) until "Don't show this again" is ticked.
  - Below 10: My kit. 10 and up with a spec: How to play. 60: How to play, with the BiSIntel link.
- FR-WELCOME-2: It never opens in combat; if login happens in combat it waits for combat end [inherited: Intel windows hide in combat].
- FR-WELCOME-3: "Don't show again" (per character) and `/classintel welcome` to see it again.

## 4. Non-functional requirements

- NFR-01 **Display only** [user]: no casting, targeting, buying, clicking, keybinding or macro writing; no secure templates; no protected calls.
- NFR-02 **Sources on every tip** [user]: label game / sim / guide; guide links shown as text the player can copy (the game can't open a browser).
- NFR-03 **No guide text copied** [user]: our own words, a link to the guide.
- NFR-04 Glossary: one table of plain-word tooltips shared by all pages.
- NFR-05 Look: EmpireIntel Theme / Window / Table reused (MIT), credited [user].
- NFR-06 Performance: nothing scanned in combat; the spellbook and talents are read on login, level up, spells changed and talent change events, then cached. No OnUpdate work while the window is closed.
- NFR-07 Robust: every client call in `pcall`; a missing API shows "can't read this on your client" instead of an error, plus an `UNEXPECTED` line (standing orders section 7).
- NFR-08 Privacy: no names, GUIDs, account names in the repo [user]; saved data holds only class, level, spec and spell IDs per character key.
- NFR-09 English only in v1 [assumed, as BiSIntel].
- NFR-11 Events are hints, never proof (D-005): PLAYER_TALENT_UPDATE fired 3 times with no talent change [reported]. On a talent or spell event ClassIntel re-reads the spellbook and talents and compares with what it has; only a difference changes the pages.
- NFR-10 Tests: headless tests on Lua 5.1 and 5.3 with a mock client (Plan M1).
- NFR-12 Release rules (D-009, standing orders A-8): all player text in Core/Text.lua; a test fails on banned words (test package, probe, milestone names, TODO, reload, restart, debug, "group N", a class name in text shown to every class); a ready flag per page, unfinished pages hidden; the welcome tested on a class with no data; the release zip holds ClassIntel only; the user reviews one screenshot per screen on a supported and an unsupported class before any release.
- NFR-14 Home and layout (D-011): Home is the first tab and where /classintel opens; the welcome is Home's first-run version. Every text wraps at a set width or fits one line; My kit shows one row per ability at its highest rank, rows grow to fit their line, and the list fills the window's height; tooltips open below buttons; the footer names only the sources shown.
- NFR-13 Spec (D-009): read from points per display group (exactly 3, matched by skill line, then order); every other group ID is ignored; key-talent tags (Data/Specs.lua) say what the spec is set up for.

## 5. Out of scope for v1

- Classes other than Paladin until the Paladin milestone passes its live gate (Plan.md).
- Level 60 gear lists, enchants, consumables, sims (BiSIntel does these).
- Talent build advice beyond naming the spec (Q-05).
- PvP.
- Any action on the player's behalf (NFR-01).

## 6. Saved data (approved, D-002 Q-08)

`## SavedVariablesPerCharacter: ClassIntelCharDB` (no account-wide file, no character keys):

```
ClassIntelCharDB = {
  version = 1,
  window  = { x, y, w, h },   -- top-left corner against the screen's top-left
  page    = 'kit',            -- the last page shown
  welcomeSeen = true,         -- M2
  lastLevel = 23, knownSpells = { [id] = true }, multiMob = false,   -- M2/M3
}
```

## 7. Acceptance for v1 (Paladin)

- A new Paladin at level 1, 10, 20, 40 and 60 (Holy, Protection, Retribution where talents allow) sees the right page on first run, a kit with every learned ability tagged, a priority list with only learned spells, two role cards and the gear hint, with no Lua error and no action taken for the player.
- A tester new to Paladin answers "what is this page for?" in under 10 seconds on each page (the user's check in the live gate).
