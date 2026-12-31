# D-050 plan: gear upgrade advice, levels 1-59 (design only, no code; folds in G-1)
Sources read 2026-12-31: [M] Method Forever and [WT] Warcraft Tavern Forever leveling guides (stat lists; WT page ends only as a summary, marked (end)); [wiki] warcraft.wiki.gg "<Class> abilities (Forever)" (D-038, `tools/data/forever_abilities.txt`); [game] the client API.

## 1. Stat priorities per spec (guide first)
| Spec | Leveling priority (source) |
|---|---|
| Warrior Arms (and early) | weapon DPS, Strength/attack power, Stamina, Agility, armor [WT]; weapon is 95-100% of damage [M] |
| Paladin early / Ret | Strength/attack power, Stamina, spell power, (Ret: Intellect), armor [WT]; weapon with spell power and high damage [M] |
| Rogue | Agility, attack power, Strength, Stamina, armor [WT]; Agility or attack power first [M] |
| Hunter BM/MM | Agility, attack power, (crit), Intellect, Spirit, Stamina [WT] (end for BM/MM); SV: Strength above Intellect (end) |
| Mage | Intellect/spell damage, Stamina/Spirit, armor [WT]; spell power best [M] |
| Warlock | wand DPS (to 30), spell power/Intellect, Stamina/Spirit [WT] |
| Druid Feral | Strength/Agility/attack power, then Stamina/Intellect/Spirit [WT]; Balance spell damage, Intellect (end); Resto healing (end) |
| Priest | Intellect/spell damage (Shadow: shadow power), Stamina/Spirit [WT] |
| Shaman Enh | Agility > Strength > Stamina > Intellect [M]; WT (end) differs: hit, Strength, Intellect, crit |
| Shaman Ele | spell damage, crit, Intellect, Spirit, Stamina [WT] |
Missing in the guides I read: Warrior Fury and Protection, Paladin Protection and Holy (in WT's unread end). Where the two guides disagree (Shaman Enhancement) the plan shows the order both share and asks you (open Q2).
- **Weights:** a simple ranked list turned into weights (first 1.0, then 0.7, 0.5, 0.3; weapon DPS separately for melee and wand users). Not a sim; labelled guide. Levelsim band weights replace them only once calibrated and approved (S-6).
- **Gear-aware re-weighting below 60** (hit caps, stat caps): adds nothing useful while leveling: no caps are reached, and the guides give none. That is BiSIntel's job at 60. Not planned.

## 2. Item tooltip (display only)
- On an item the player can equip: compare it with what they wear in that slot (both rings or trinkets: the weaker one), using the weights: "Upgrade for Subtlety" or "Not an upgrade for Subtlety", plus one plain reason ("more Agility"). No roll instructions.
- Weapons: weapon DPS first for melee (D-047), wand DPS for Warlock and Priest until 30 [WT], and the D-047 type rules (a dagger for Backstab).
- Only below 60. At 60: if BiSIntel is loaded, ClassIntel writes nothing on item tooltips (never two add-ons' upgrade lines); without BiSIntel, nothing either (G-1 hands over at 60).

## 3. "Made for someone else" note
- **When:** the item is only a small upgrade for the player (threshold: under 5% of the slot's weighted score, and under 3 points of the main stat; tested), and at least one of:
  - wrong armor type for the class at this level (cloth for a Rogue, leather for a Paladin under 40 is fine: see the armor table);
  - its main stats are another role's (Intellect/Spirit on a Rogue or Warrior; Strength on a Mage);
  - a weapon type the spec doesn't use (D-047).
- **Who:** party members whose class wears that type or uses those stats (`UnitClass('party1'..'party4')`, display only), named by class, e.g. "Made for cloth wearers (the Mage in your group). A small upgrade for you, but most groups expect you to pass."
- **No note** when it's a big upgrade and nobody in the group can use it better. Never "you can't", never a scold.
- **Armor types on Forever:** [wiki]: Warrior and Paladin learn Plate Mail at 40, Hunter learns Mail at 40 (trainer). Shaman's Mail isn't on its Forever page: probe check (the skill list from E-27) before relying on it. [M] Paladin: mail through the early levels, plate at 40. Below the level, the higher type isn't counted as "theirs".

## 4. Gear page (G-1)
- "What to look for": the spec's stat list (section 1) with its source; weapon line from D-047; Stamina and Spirit for less downtime; hit a little (about 5% miss against same-level enemies).
- "What you wear": per slot, its weighted score; the weakest slot first ("Your weakest piece: boots").
- At 60: one line and an "Open BiSIntel" button (as How to play), or the short list when BiSIntel is missing (D-002 Q-03).

## 5. API ([game]) and probe
- Item stats: `GetItemStats` (E-10, proven); armor and weapon type: `GetItemInfoInstant` (E-22, E-27); party classes: `UnitClass('partyN')`; tooltip hook: `TooltipDataProcessor` or `GameTooltip:HookScript('OnTooltipSetItem')`, not proven: probe E-29 (which hook fires on Forever, and whether BiSIntel already writes on item tooltips below 60).

## 6. Tests
- Weights from each spec's list; "Upgrade" / "Not an upgrade" on fake items for each spec at 15, 35, 55.
- Small-upgrade threshold at its edge (just under and just over); each "made for someone else" reason; the party names; no note on a big upgrade with nobody who can use it.
- Armor types by level (Paladin plate at 39 vs 40); nothing at 60; nothing when BiSIntel writes (fake BiSIntel loaded).
- Text in Text.lua, banned words, no "can't"; deliberate breaks per rule.

## 7. Effort
- Probe E-29: half a session. Weights and tooltip: one session. Note and party check: half. Gear page: half.

## Open questions
1. The small-upgrade threshold: is 5% of the slot score (and under 3 points of the main stat) right, or another number?
2. Shaman Enhancement: Method (Agility first) and Warcraft Tavern (hit, Strength first) disagree. Which one, or the shared part only?
3. Which party members to name: only classes that wear the type, or also those who use the stats (e.g. a Druid for leather with Intellect)?
4. Should the tooltip also say who it's "made for" when the player is alone (no group), or only in a group?
