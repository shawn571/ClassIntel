# D-049 plan v2: spec picker and leveling talent plan (design only, no code)
Sources read 2026-12-31: [M] Method Forever leveling guides (all 9 classes), [WT] Warcraft Tavern Forever leveling guides (all 9; the end of each page came only as a summary, marked (end) and re-read before building). Icy Veins and Mobalytics Forever return 403 here: your reading only.

## 1. The picker
- **Shown at every level** (1-9 too), when talents don't decide (`below10`, `none`, `split`), as a row of spec buttons above How to play and on Home. A small "Change spec" link is always visible next to the spec name, also on `found`.
- **"Spec"** has a tooltip: "Your spec is the talent tree you put most points in. It decides which steps ClassIntel shows. Picking one here changes only what ClassIntel shows."
- **Each button:** the spec name, one plain line (role, weapons, playstyle), and "Recommended for leveling" where a Forever guide says so, with the source.

| Class | Recommended for leveling (source) | Line per spec (ours, sketch) |
|---|---|---|
| Warrior | none single: [M] Arms for groups, Protection for solo; [WT] all viable, Protection (end) | Arms: two-hander, big hits. Fury: two weapons, fast rage. Protection: shield, tank, survives most |
| Paladin | Retribution ([M]; [WT] for the first 20-30) | Ret: melee with a big weapon. Holy: healer. Prot: shield, tank |
| Rogue | Combat solo, Subtlety in a group ([M]) | Assassination: daggers, poisons. Combat: any weapon, steady damage. Subtlety: stealth openers, daggers |
| Hunter | Beast Mastery ([M], [WT]) | BM: your pet does the work. MM: big shots. SV: traps and melee |
| Mage | Frost ([M], [WT]) | Arcane: big mana spells. Fire: burning damage. Frost: slows and freezes, safest |
| Warlock | Affliction ([M], [WT]) | Affliction: damage over time. Demonology: a stronger demon. Destruction: big direct spells |
| Druid | Feral ([M], [WT]) | Balance: ranged spells. Feral: cat (damage) or bear (tank). Restoration: healer |
| Priest | Shadow from 40 ([M]); [WT] no single pick | Discipline: shields, wand. Holy: healer. Shadow: damage over time, solo |
| Shaman | Enhancement ([M], [WT]) | Elemental: ranged spells. Enhancement: two-hander melee. Restoration: healer |
Warrior and Priest get no tag where the guides disagree or name none (open Q1).

## 2. When talents disagree (never silent)
- A pick stays until the player changes it. When talents read `found` for another tree: a gold line on How to play and Home, "Your talents point to Combat. Keep Subtlety or switch?", with buttons "Keep Subtlety" and "Switch to Combat". "Keep" is remembered until the talents change again (re-read and compared, never on the event alone).
- Saved per character (spec key only); `/classintel reset` clears it.

## 3. Leveling talent plan (Talents section, display only)
- "Next point: <talent> (rank n/m)" with a one-line why, the next 3 points, and "Show the whole plan" (the full list by level).
- A point spent elsewhere: a calm line, "You put a point in X; the plan goes on from where you are." The plan then skips ranks already taken and never says the build is wrong.
- **What the guides give** (decides how exact each plan can be):

| Class | Point-by-point order in a Forever guide? |
|---|---|
| Hunter | yes, by level range (10-24, 25-40, 41-60) [M] |
| Mage | yes, by level range (10-25, 26-42, 43-60) [M] |
| Warlock | yes, by level range, plus calculator links [WT] |
| Paladin | ordered list with some level marks [M] |
| Rogue, Warrior, Druid, Shaman | key talents or final builds only ([M], [WT]) |
| Priest | [M] by level range but the picks are images (not readable here) |
- Where a guide gives only key talents or a final build, the plan shows "Key talents" (in the guide's order, tier by tier), not a made-up point order, and says so. Icy Veins and Mobalytics orders, if you read them, fill the gaps (open Q2).
- Each plan line links its guide page (Forever pages only). Tier gates and points by level from the game data (D-019, Learn.lua).
- **Sims:** none now. Later the levelsim may test a guide build against 1-2 alternatives, only after E-19 calibration and your approval (S-6).

## 4. Macro sources (D-048 note)
- Method and Warcraft Tavern macros only from their Forever pages; each macro links its source URL.

## 5. Tests
- Picker on every state and level, and the Change spec link on `found`; tooltips; recommended tags match the table, each with a source.
- Disagreement: the two-button question; "Keep" holds until talents change; "Switch" switches; no silent clear.
- Talent plan: next point and next 3 at levels 10, 20, 30, 40, 60; a point elsewhere gives the calm line; ranks taken are skipped; tier gates respected; key-talent mode for classes without an order.
- Text in Text.lua under the banned-words test; deliberate breaks per rule.

## 6. Effort
- Picker and disagreement question: half a session. Talent plan: one session for the data (per spec, from the guides) plus half for the page.

## Open questions
1. Warrior and Priest have no single recommended leveling spec in the guides I read: no tag, or your Icy Veins / Mobalytics pick?
2. The point-by-point orders from Icy Veins and Mobalytics Forever (I can't read them here): will you send them for Rogue, Warrior, Druid, Shaman and Priest, or show key talents only for those?
3. Talent plan per spec only, or also Dungeon (tank or healer) plans where a guide gives one (e.g. Paladin Protection at 40 [M])?
