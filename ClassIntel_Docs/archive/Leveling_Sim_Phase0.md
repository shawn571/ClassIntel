# Leveling sim: Phase 0 (D-014)

This phase is docs and a prototype only. There is no fork code, and no code is written until you approve. The prototype is `tools/levelsim/levelsim.py`. It's our own MIT code, uses only Python's standard library, and runs on your PC. It reads WoWSims data from your own checkout and copies none of it into this repo.

## 1. Fork feasibility

WoWSims Forever pins the character to level 60 (`sim/core/constants.go`, `CharacterLevel = 60`). There are 28 uses at `784897e`, 24 of them outside tests:

| Where | Uses | What it pins |
|---|---|---|
| `core/character.go`, `pet.go`, `target_dummy.go` | 3 | the player, pets and the dummy are level 60 |
| `core/target.go` | 2 | the boss is 60+3; crit suppression is counted from 60 |
| `core/spelldata/effect.go` (5), `parse_effects.go` (2), `buff.go` (1) | 8 | every spell and buff value is priced at 60 (`AverageAt(60)`) |
| `core/buffs/amounts.go` | 1 | raid buff amounts at 60 |
| `hunter/pets.go` (2), `summon_hawk.go`, `warlock/pets.go` (3), `common/shared/item_guardians.go` | 7 | pet damage from the level 60 creature row |
| `warrior/intercept.go` | 1 | a level check against 60+3 |
| tests and `constants.go` | 6 | |

Much of the engine already works by level: `CreatureStatsByLevel` (levels 1 to 63), `AverageAt(level)`, `HealCoefficientShare`, the level-difference combat tables, and each spell rank's `SpellLevel`/`BaseLevel`/`MaxLevel`. So the fork's main job is to turn the constant into a per-sim level and feed in the tables below.

| What a level 10–59 fork needs | Source | Status |
|---|---|---|
| Base stats per level, class and race | our CMaNGOS table plus Forever racials (D-009 point 7) | model fits 7 characters; the table isn't in the repo yet (GPL-2 source, so it needs its own decision) |
| Crit and dodge per Agility, and crit per Intellect, by level | `PlayerExpectedStat` (every level is in the game files) | WoWSims keeps level 60 only (`tools/base_stats_parser.py` queries `Level = ?`). Its generator (`tools/database`) reads a local Forever install (`generator-settings.json`, Product `wowf`), so you can rebuild the database on your PC and read every level |
| Spell ranks by level | spell data (`SpellLevel`, cost, points per level) | already in WoWSims; the prototype reads it |
| Creature stats by level | `CreatureStatsByLevel` | already in WoWSims; the prototype reads it |
| Talent points by level | one point per level from 10 (game) | simple; the tree's row rule (5 points per row) and prerequisites come from `ui/sim/talents/trees/<class>.json` |
| Leveling gear | the M5 estimate (weapon DPS, main stat) | not built; the prototype uses a placeholder |
| Fight model | short kills, drinking, 1 or 3 enemies, a survival check | not in WoWSims (it sims a raid boss); the prototype has a first one |

## 2. The leveling-speed score

**Seconds per mob** = (time spent killing + time resting to the rest threshold + 120 s for each death) ÷ mobs killed, over a string of 12 pulls. Lower is better.

A build that kills faster but has to drink more scores worse. A death costs as much as running back. The survival check is health at or below 0 during a pull. All of these weights are placeholders until the E-19 calibration below.

## 3. Rotation prototype (Retribution)

`levelsim.py rotation` runs levels 10, 20, 30, 40, 50 and 60, with 1 and 3 enemies, and with and without Unsealed Wrath (from 40; it sits on row 7). It prints seconds per mob, kill and rest time, deaths, and **ms per sim** (one sim is 12 pulls).

**Smoke run, in the Code container, not on your PC; placeholder stats; 3 iterations:**
- 1.1 to 2.8 ms per sim.
- One enemy: 3 s per mob at 10, 39 s at 60.
- Unsealed Wrath is 35% faster at 60.
- Three enemies: the character dies every pull from level 30. That comes from the placeholder mob damage, not the rotation; it shows the survival check works and that calibration matters.

Your PC run, with your level-stats file, gives the real timings.

## 4. Talent-order beam search prototype

`levelsim.py beam` spends one point per level from 10 to 30, in the Retribution tree only. It keeps the best 50 paths by cumulative seconds per mob and checks the row and prerequisite rules from the tree file.

**Smoke run in the container (2 workers, 3 iterations):** one enemy took 8,355 sims in 4.1 s; three enemies took 8,340 sims in 12.4 s.

**Estimate for your 8-core PC** (iterations 20 for less noise): levels 10–60 are 51 levels of about 400 candidates, so about 400,000 sims per spec per setting. At about 2 ms per sim on one core, that's about 100 s on 8 cores. For 27 specs × 2 settings, that's **about 1.5 hours** for our model. A WoWSims fork costs whatever its benchmark says per sim (step 4 of the run script measures it at 60); expect it to be much slower per sim than this small model.

**Results that disagree with the guides** (smoke run, placeholder numbers, so they aren't findings yet):
1. Seal of Command is never picked from 10 to 30. Warcraft Tavern's Retribution build takes it at 20. Likely cause: the prototype's SoC proc (7 PPM, 70% weapon) against its SoR value are both placeholders. The parser also reads SoC's base points as the ID of its triggered spell, so the real value needs the trigger's row.
2. Deflection (parry) comes first with 3 enemies, before damage talents. That's what a survival-heavy score would do. Neither guide says it.
3. Vengeance is never picked, because its prerequisite is Seal of Command (point 1).

**Talents the model does not model, so they score zero:** Vindication, Unyielding Faith, Pursuit of Justice (travel time isn't modelled), Eye for an Eye, Sacred Arbiter, Turn Evil, Repentance, Champion of the Light. Holy and Protection points aren't searched yet.

**Other limits:**
- Judgement has one rank in the data (its damage comes from the seal); a placeholder factor is used.
- Exorcism is left out, because the mobs aren't Undead or Demons.
- Hammer of Wrath only fires below 20% health.

## 5. Probe check E-19, to calibrate the sim

This is for the next probe package, not 0.3.1-m3. While leveling, it would save, per character and level:
- fights, and seconds in combat (PLAYER_REGEN_DISABLED to ENABLED);
- kills (the combat log's PARTY_KILL with the player as source, counted only; no GUID or name is saved);
- seconds out of combat with a Drink or Food buff, and seconds out of combat before the next fight;
- deaths (PLAYER_DEAD);
- XP gained (PLAYER_XP_UPDATE).

To prove first:
- that the combat-log call works on Forever;
- that the Drink and Food names read in English;
- whether the kill count matches what you see.

## 6. Fork or our own model

| | WoWSims fork (level as an input) | Our own small model (this prototype, grown) |
|---|---|---|
| Effort | 4–6 Code sessions: thread level through 24 sites, rebuild `PlayerExpectedStat` for all levels, add base stats, a leveling encounter (short kills, drink), and a multi-mob pull | 3–4 sessions: real spell values per rank from the spell rows, M5 gear, calibrated mob damage and drink, all classes' key abilities |
| Accuracy | high for damage (the same engine as at 60, procs and talents modelled); the drinking and pull model is still ours | rough: each class's damage is our simplification; good enough to rank talent orders only if calibrated (E-19) and checked against WoWSims at 60 |
| Upkeep | follows WoWSims' fast-moving main; each pin bump may break the fork | small; only our tables move |
| Speed | unknown per sim; step 4 of the run script measures it | about 1–3 ms per sim; the full run is about 1.5 h on 8 cores |
| Licence | MIT, fine with credit | ours |

**Recommendation:** grow our own model for Retribution first. Check it against WoWSims at 60 (same gear, so the damage per second should match within about 10%) and against your E-19 leveling data. Fork only if it can't match at 60 after that.

The deciding numbers come from your run: step 4 (WoWSims ns per iteration) and the model's error at 60.

## 7. Model v2 and the fixes before a full run (D-016)

Sections 3 and 4 describe the first prototype; their numbers and the 1.5 h estimate are superseded here.

- **Spell numbers:** each rank's own base points, points per level, spell power coefficient, cost, cast time and cooldown, read from your WoWSims checkout, used the way `sim/paladin/*.go` uses them: Seal of Righteousness per swing, both Judgements, Seal of Command's 7-a-minute proc, Holy Strike, Consecration ticks, Hammer of Wrath.
- **Staying alive:** Holy Light or Flash of Light under 35% health, Divine Protection (you can't attack while it's on) or Divine Shield, Lay on Hands, a 5% mob miss, travel between pulls.
- **Base stats:** the levelstats CSV from `make_levelstats.py` (CMaNGOS rows on your PC, Forever racials as multipliers).
- **Talents:** 15 of the 17 Retribution talents are modelled. Unyielding Faith and Turn Evil score zero, each with a reason printed.
- **Mob damage:** WoWSims's numbers, not calibrated yet; `--mob-dps-mult` scales them. Three enemies are survived most of the time at 10, 30 and 40, not at 20, 50 or 60. Calibration waits for E-19.
- **Level 60 check (`check60`):** WoWSims's default Retribution gear and Unsealed Wrath talents against its own test result (355.1 DPS, Human, no buffs, 180 s): ours is 207.8 DPS, 41.5% low. It prints our damage by source and what isn't modelled yet. The goal is within 10%.
- **Estimate (`estimate`):** about 0.16 h per spec for levels 10 to 60 at your 1.33 and 3.88 ms per sim: about 4.2 h for 27 specs with one tree each, about 8 to 13 h with all three trees. Only Retribution has a model so far.

## Running it (on your PC)

You need Python 3.9 or newer (python.org) and Git. Windows PowerShell 5.1 is enough. Go isn't needed any more.

**Start it.** In the ClassIntel folder, run:
```
powershell -ExecutionPolicy Bypass -File tools\levelsim\run_phase0.ps1
```
It runs at low priority with cores − 2 workers. Add `-Workers 10` to choose the number. Add `-Full` for levels 10 to 60 (no full run until you approve). On Linux or macOS: `sh tools/levelsim/run_phase0.sh`.

**What it does.**
1. It clones WoWSims Forever at `784897e` into your temp folder.
2. It makes `ClassIntel_levelsim\levelstats.csv` once, from CMaNGOS's tables, which it downloads.
3. It runs the selftest, the rotation table, the level 60 check, the beam search (levels 10 to 30) and the estimate.
4. Each step writes its output and its time to `ClassIntel_levelsim_results.txt`. The window stays open until you press Enter.

**Pause and resume.**
- **Pause:** create an empty file named `PAUSE` in the `ClassIntel_levelsim` folder. The search finishes its level, saves and waits. Delete the file and it goes on.
- **Stop:** close the window or press Ctrl+C. A crash or a restart is the same.
- **Resume:** run the start command again with `-Resume` added. It goes on from the last saved level; at most the level in progress is lost. Without `-Resume` it refuses to overwrite the saved run, and it also refuses a run saved with other settings.

Send `ClassIntel_levelsim_results.txt`. It holds no names and no account details.
