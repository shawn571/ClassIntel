# ClassIntel - UI mockups (in words)

DOC VERSION: 1.0.0-draft  |  DATE: 2026-12-18. Look: EmpireIntel Theme / Window / Table (dark surface, 36 px header, mode-button tabs, 22 px rows, footer line). Example character: a level 24 Retribution Paladin. Every underlined word = tooltip from the glossary.

## Window frame (all pages)

```
+--------------------------------------------------------------------------+
| [mark] ClassIntel   [My kit] [How to play] [Roles] [Gear]          [?] [x] |
|--------------------------------------------------------------------------|
| <one plain sentence: what this page is for>                               |
| <page body>                                                               |
|--------------------------------------------------------------------------|
| Paladin - Retribution - level 24     Sources: game / sim / guide   (grip) |
+--------------------------------------------------------------------------+
```
- `[?]` opens a short "How to read this" page and the glossary.
- Footer: who you are, and the source label key. The window hides in combat and comes back after.

## 0. Home (D-011, 0.2.3-m2): replaces the welcome pop-up below

```
| ClassIntel   [Home] [My kit]                                     [x] |
| (first run only) Welcome to ClassIntel. It explains your class ...   |
| You are a level 24 Paladin.                                          |
| Your talents point to: Retribution, set up for damage.               |
| What's here:                                                         |
| [ My kit ]  Start here: what each of your abilities is for.          |
| Open ClassIntel any time with /classintel.                           |
| (first run only) [ ] Don't show this again                           |
| Paladin - Retribution - level 24                     Sources: game   |
```
The first tab; /classintel always opens here; one button per ready page with its plain line.

## 1. First-run welcome (small, centred, 360 x 220) (replaced by Home, D-011)

```
+-----------------------------------------------+
| Welcome to ClassIntel                     [x] |
|                                               |
| You are a level 24 Paladin.                   |
| Your talents say: Retribution (damage).       |
|                                               |
| Start here:  [ How to play right now ]  <- lit|
| Also:        [ My kit ]  [ Roles ]  [ Gear ]  |
|                                               |
| [ ] Don't show this again      /classintel    |
+-----------------------------------------------+
```
- Below 10: "You get talents at level 10. Until then, here is what your abilities do." -> [My kit] lit.
- At 60: [How to play] lit, plus "For gear at 60, see BiSIntel."

## 2. My kit

```
What each of your abilities is for.          Show: [All] Damage Survival CC Healing Tanking Group
---------------------------------------------------------------------------------------------
TRAINER  (gold; hover: where the list comes from)
  Ready now
 [icon] Seal of Fury (Rank 5)          level 58                                  game
 [icon] Greater Blessing of Might      level 60                                  game
  Coming soon
 [icon] Exorcism (Rank 2)              level 26                                  game
DAMAGE
 [icon] Seal of Command      Makes your weapon hits deal extra Holy damage.      game   NEW
 [icon] Judgement            Spends your Seal for a burst of damage.             game
SURVIVAL
 [icon] Divine Protection    A few seconds where enemies can't hurt you.         guide
HEALING
 [icon] Holy Light           A slow, big heal. Use between fights.               game
                                                              more below: 4 (scroll)
```
- Hover a row: the game's spell tooltip, then our line and its source.
- NEW = learned since you last played this character with ClassIntel.
- TRAINER (D-012) is the top of the list under "All": Ready now = spells the trainer marked available (one row per spell, highest rank); Coming soon = the next 5 by level (next rank). Before a visit: one line, "Visit your class trainer once...". After a spec switch: Ready now says to visit again.
- Home shows one gold line under the spec, e.g. "2 new spells waiting at your trainer"; a click opens My kit at TRAINER.
- The list fills the window; the mouse wheel scrolls; the role buttons filter (only roles you have are shown).
- (Spell names above are placeholders for the layout; the real list comes from the spellbook, E-01.)

## 3. How to play right now (M3, D-013)

```
Do the first thing on this list you can. Then start again from the top.
Based on: the WoWSims level 60 list for Retribution, trimmed to what you know at level 24, changed for leveling (guide).
[ One enemy ] [ Several enemies ]
 1. Before you pull: Blessing of Might on yourself (and Retribution Aura, once you have it).       guide
 2. Keep a Seal on: Seal of Command if you have it, else Seal of Righteousness.                     sim
 3. Judgement whenever it is ready. Your Seal stays on.                                             sim
 4. Carry water. Between fights, sit and drink when your mana runs low.                             guide
5 spells of the level 60 list come later. See My kit, Trainer.
```
- At most 7 steps. "Several enemies" adds the area steps (Consecration). Holy: [ Alone ] [ In a group ].
- Holy adds "WoWSims has only a test list for Holy, so this one may be weaker." Below 10 / no main spec: starter steps.
- Level 60 with BiSIntel: only [ Open BiSIntel ] and one line. Hover a step: its source, the guide (name and address), glossary words.
- Home: from 10 with a spec, How to play is the lit start page ("Start here: what to do, in order, at your level.").

## 4. Roles (two cards side by side; a third tab-button picks the spec card when more than one spec fits)

```
Can you tank or heal with this character?

+------------------------------------+ +------------------------------------+
| TANKING as Retribution Paladin     | | HEALING as Retribution Paladin     |
| OK for easy dungeons while leveling| | OK for easy dungeons; you'll run   |
| (guide)                            | | out of mana fast (guide)           |
|                                    | |                                    |
| You have                           | | You have                           |
|  [i] Righteous Fury  more threat   | |  [i] Holy Light   big slow heal     |
|  [i] Seal of Fury    taunt + guard | |  [i] Flash of Light quick heal     |
| A Protection Paladin also has      | | A Holy Paladin also has            |
|  [i] Holy Shield (talent)          | |  [i] Holy Shock (talent)           |
| Tips                               | | Tips                               |
|  - Pull one group at a time. guide | |  - Ask the group to wait for mana. |
|  - ...                             | |  - ...                             |
+------------------------------------+ +------------------------------------+
```
- Spell names are layout examples; real content from the spellbook and our Paladin table, checked against the game (R-2).

## 5. Gear

```
What to look for in new gear while leveling. (Estimate, guide-based.)
---------------------------------------------------------------------------------------------
 1. A better weapon first: higher "damage per second".  Yours now: 18.4                game
 2. Then Strength (your main stat).                      Yours now: 61                  game
 3. Stamina and Spirit: less time sitting between fights.                               guide
 Note: hit chance helps a little (you miss about 5% against same-level enemies).        guide
---------------------------------------------------------------------------------------------
At 60: BiSIntel lists the best gear for your spec.   [ Open BiSIntel ]  (or: "Install BiSIntel")
```

## 10-second check per page (for the live gate)

| Page | The question a new player should answer in 10 s |
|---|---|
| Welcome | "What should I open first?" |
| My kit | "What does this button do?" |
| How to play | "What do I press next?" |
| Roles | "Can I tank or heal this dungeon?" |
| Gear | "Is this new weapon better?" |
