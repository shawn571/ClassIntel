# D-042 Hunter pet skills: plan (design only; after 1.0.0; no code until approved)

## 1. How pet skills are learned on Forever
| Fact | Source | Forever-specific? |
|---|---|---|
| Beast Training is kept. Tame a wild beast that knows a rank and fight with it until you learn the ability. Then teach it to your pet at Beast Training for training points (TP). Pets don't learn skills by level. Up to 4 active abilities per pet. | warcrafttavern.com/forever/guides/hunter-pet-abilities; github-wiki-see.page/m/classic-hunter/forever-hunter/wiki/Pet-Families-and-Abilities; eu.forums.blizzard.com/en/wow/t/634929/1 | yes (fan sites; beta era) |
| Growl, Great Stamina, Natural Armor and the resistances come from the Pet Trainer. | Warcraft Tavern (above) | yes (fan) |
| Every family learns Bite or Claw (some both) and Dive or Dash. Each family has one unique ability (Wolf Furious Howl, Cat Prowl, Bear Swipe, Boar Charge, Raptor Savage Rend, Crab Pinch, Turtle Shell Shield). New Fox family (Trickster's Dance). No pet talent trees. | worldofwarcraft.blizzard.com/news/24301515 | **yes (Blizzard, primary)** |
| Loyalty has 6 ranks; TP depend on loyalty (300 at 60, Best Friend); a pet tamed at a high level can start with negative TP. | Warcraft Tavern | fan only; no Blizzard change found |
| Family and rank ladders, with each rank's spell ID (e.g. Bite 8 ranks, Furious Howl 4) | wowsims/forever `sim/hunter/pet_families_auto_gen.go`, `spell_data_auto_gen.go` (MIT) | yes, generated from client data |

## 2. What the API can read (Blizzard Forever UI source, Gethe/wow-ui-source `forever` branch, 1.60.1)
| Need | Call | Status |
|---|---|---|
| Pet family | `UnitCreatureFamily("pet")` → name, id | in the docs; needs a probe check |
| Known pet skills and ranks | `C_SpellBook` (`Enum.SpellBookSpellBank.Pet`, `HasPetSpells`, `GetSpellBookItemInfo`); `GetPetActionInfo`; `C_PetInfo.GetSpellForPetAction` | in the docs; rank = spell ID matched to the wowsims ladder |
| Training points | `C_PetInfo.GetPetTrainingPoints()` → total, used; event UNIT_PET_TRAINING_POINTS | in the docs (namespaced on Forever) |
| What the pet can be taught, and the cost | The Trainer UI, not the Craft API (Forever has no `GetNumCrafts`/`GetCraftInfo`). `C_Trainer.GetTrainerType() == Enum.TrainerType.Pet`; `GetTrainerServiceInfo(i)`; `GetTrainerServiceCost(i)` (TP in the money field); TRAINER_SHOW, TRAINER_UPDATE | in the docs; **must be proven** |
| Which beasts teach what, and where | no API | needs a data file |
| A targeted beast's abilities | Beast Lore tooltip | unknown whether the add-on can read it |

**Probe E-26** (ClassIntelCheck only; reads and saves, never clicks):
- at login and on UNIT_PET: the pet's family, its spellbook spell IDs, pet action slots 1–10 with their spell IDs, and its TP;
- on TRAINER_SHOW with trainer type Pet: every row (name, type, level, TP cost, requirements);
- on a Beast Lore tooltip: its lines, if they can be read.

Tests use a fake client stub for each call.

## 3. Data source for teachers (MIT-compatible)
| Source | Licence | Use |
|---|---|---|
| Questie | "all rights reserved" when in doubt; GPLv3 only in part | **no** |
| CMaNGOS classic-db | GPLv3 plus some copyrighted material; Classic 1.12, not Forever | **no** |
| wowsims/forever | MIT | families, abilities and rank spell IDs only (credit in THIRD_PARTY.md). Its NPC placement comes from QuestieDB, so **don't take NPC data from it** |
| warcraft.wiki.gg | CC BY-SA 4.0 (share-alike) | no teacher lists anyway; don't copy |
| Wowhead Forever, Petopia Forever | proprietary | to look facts up only; copy no table or text |
| Game at run time | - | family, known skills, TP, trainer rows |

**Plan:**
- Read everything the game gives at run time.
- Ship a small table of our own, `Data/PetTeachers.lua`, with one row per (ability, rank, faction side): beast name, npc ID, zone, continent, level range, and rare, elite and quest flags.
- Fill each row by hand from facts looked up, then check it in game. Each row records the date and how it was checked.
- Start with the lowest-level non-rare, non-elite teacher per rank per side.

## 4. Rules the code enforces (each with a test)
- Never suggest a rare, elite or quest beast.
- The beast's level is at or below the player's.
- Zones: the player's own faction zones and contested zones only, never the other faction's (D-042 ruling). Order: the current zone; then zones on the same continent in level range. No true distance.
- Show only abilities the pet's family can learn, and only ranks the pet doesn't have.
- Display only. Our own words; labels: game for run-time reads, ClassIntel for the table.

## 5. Screen (in My kit, Hunter only, with a pet out)
- "Your pet: <family>. Training points: N free."
- "Can learn next" rows: ability, rank, "tame a <beast> (level x–y) in <zone>", and the TP cost if the trainer showed it.

## 6. Effort and test plan
- **Probe E-26 and its stubs:** 1 session. Then your in-game run at a pet trainer and with Beast Lore.
- **Data table:** about 9 families × 3–5 abilities × ranks, filled by hand.
  - Hours of lookup per side. I fill it; you spot-check 10 rows in game.
  - 1–2 sessions.
- **Code, UI and tests:** 1 session.
  - Tests: each rule above, family filter, rank filter, the order of zones, no rare/elite/quest, a pet with no TP, and no pet out.
- **Total:** about 3–4 sessions, after 1.0.0.

## 7. Open questions
1. Do the new family abilities cost 0 TP, and is their rank 1 given automatically? (Only one blocked fan source says so.)
2. Do Classic's TP-per-loyalty numbers hold on Forever?
3. Does the pet trainer list ranks the hunter hasn't learned yet? Answered by E-26.
4. Can Beast Lore's tooltip be read? Answered by E-26.
5. Is attack speed still listed as an ability (it was in the beta)?
6. Answered (D-042 ruling): the player's own faction zones plus contested zones; never the other faction's zones.

## 8. Warlock demons on the same page? (D-045, owner's question)
- **Yes for the page, no for the teacher search.** One "Your pet" section in My kit can serve both: which pet or demon you have, its own spells, and where each comes from. 1.0.1 already has the demon half: `Tr.Demons` lists each summoned demon's spells with its source (from the start, or a Grimoire), labelled guide.
- **What differs:**

  | | Hunter pet | Warlock demon |
  |---|---|---|
  | Source of a skill | taming a beast that knows it (zone, beast level) | the demon has it, or a Grimoire book from a demon trainer |
  | Data needed | beasts by skill rank and zone (section 3) | none beyond the Forever page (done in 1.0.1) |
  | Training points | yes | no |
  | Later ranks | per beast | not confirmed on Forever; probe E-26 records the pet's spellbook |

- **Plan:** build D-042 as a shared "Your pet" section, with a Hunter part (teachers, training points) and a Warlock part that moves the 1.0.1 demon rows into it. The beast teacher search stays Hunter-only. Effort for the Warlock part on top of D-042: small (the rows exist; it moves them and adds "your demon knows this", read from E-26 once proven).
- **Open:** whether E-26's pet spellbook works on Forever (pet out at `/cicheck`). If it does, both halves can show what the pet already knows.
