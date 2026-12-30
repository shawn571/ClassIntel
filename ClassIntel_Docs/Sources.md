# Sources (reference, not must-read)
| Fact | Source | Label | Refresh |
|---|---|---|---|
| Class, race, level, spellbook, talents, spec | client API (probe E-01..E-06, E-16) | game | login, level up, spell and talent events (re-read and compare) |
| Trainer spells and levels | class trainer window (`GetTrainerServiceInfo`, `...LevelReq`) | game | each class trainer visit |
| Spells due before a visit; talent tiers | WoWSims Forever spell rows and talent trees → `Data/Learn.lua` (`tools/import_learn.py`) | sim | re-pin, `--check` |
| Race-only and how-learned (trainer, quest, book) | warcraft.wiki.gg WoW Forever ability pages → `tools/data/forever_abilities.txt` | guide | when the pages change |
| Warlock demon spells: which demon, Default or Grimoire (D-045) | warcraft.wiki.gg Warlock abilities (Forever), minion tables → `tools/data/forever_abilities.txt` (4th field, `@demon` lines) | guide | when the page changes |
| Level 60 lists and variants | WoWSims Forever `ui/specs/*/apls`, `builds` → `Data/Rotations.lua` (`tools/import_wowsims.py`), pin in THIRD_PARTY.md | sim | re-pin, `--check` |
| Leveling steps, role advice | Method and Warcraft Tavern Forever leveling guides (named on each step); Icy Veins and Mobalytics refuse automated reads | guide | per class part |
| Ability line and role tag | our words in `Data/<Class>.lua`, checked against the game tooltip | guide | per class part |
| Spell tooltips | `GameTooltip:SetSpellByID`, shown live, never stored | game | live |
| Fight lengths, wand DPS | `tools/levelsim/fightlen.py` from WoWSims data | sim | re-pin |
| Health, mana, armor | Forever formula fitted from the owner's records (`tools/levelsim/fit_stats.py`); CMaNGOS levelstats read locally, never committed | game | new records |
| Enemy stats | WoWSims `CreatureStatsByLevel` | sim | until E-19 calibration |
| Level 60 stat priority, gear | BiSIntel at run time only (GPL, never copied) | sim | live |
| Guide history per class (URLs, dates read) | archive/Sources_v1.md | - | - |
