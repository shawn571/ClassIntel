# D-030 report: the three-enemy deaths, and Windfury against Rockbiter

Tools only: no add-on file changed, so 0.3.17-m3 stays installed and there is no new package. Model version `d030-1`. Older results are kept but never read or resumed (D-028 fix 1).

## 1. What the fight model was missing (point 1)

| Item | Before (d029) | Now (d030) | Source |
|---|---|---|---|
| Your armor against enemy melee | Yes, armor per level is a PLACEHOLDER (cloth 10, leather 20, mail 30 × level) | Unchanged | game rule; per-level armor waits on M5 |
| Enemy misses | A flat 90% of hits landed, with dodge folded in | 5% miss | game (classic rule) |
| Your dodge | Only from talents | 5% base (PLACEHOLDER until E-17 has your real dodge) plus talents | E-17 |
| Your parry | Only from talents | 5% once the class has the skill (Warrior 6, Paladin and Hunter 8, Rogue 12: PLACEHOLDER levels) | game rule; levels to prove |
| Your block | Only from talents | 5% with a shield (Warrior, Paladin, Shaman), half of a blocked hit stopped (PLACEHOLDER) | game rule |
| Enemy crits | None | 5% for double damage | game (classic rule) |
| Self-heals | Instant, no cast time, 4 heals | Cast heals with their cast time (busy while casting), the biggest you have the mana for: Holy Light, Flash of Light, Healing Wave, Lesser Healing Wave, Lesser Heal, Heal, Flash Heal, Healing Touch, Regrowth | sim rows |
| Crowd control | None | Frost Nova (holds all near you, 5 s cap, your damage does not free them), Fear (one other enemy, damage ends it), Psychic Scream (all, damage ends it), Hammer of Justice (one other, 3 s), Gouge (one other, damage ends it) | sim rows |
| Enemy debuffs | None | Thunder Clap (−20% attack speed), Demoralizing Shout and Roar (−attack power, as its share of the enemy's damage) | sim rows |
| Enemies arriving apart | All at once | 3 s apart by default (PLACEHOLDER; the sanity check runs 0, 3 and 6 s) | E-19 to fit |
| Potions | None | An option, off by default: healing potion under 35% health, mana potion under 20% mana, one shared 2 minute cooldown carried between pulls, each potion from its item level | WoWSims item and spell rows |
| Hamstring, Earthbind, Wing Clip, Entangling Roots | None | Still not modelled: the model's enemies stand and fight, so a movement slow changes nothing (Wing Clip is in the Hunter's kite way) | listed with reasons |
| Renew, Rejuvenation, Lay on Hands | None | Still not modelled: heals over time, and a 20 minute cooldown | listed with reasons |

**Answer:** the hit table, cast heals, crowd control, debuffs, staggered arrival and potions were missing. Armor was there, but with placeholder values.

## 2. Sanity check: level 15 against 2 and 3 same-level enemies

40 fights a case, from full health. These runs used the built-in stat curve, so every class has 445 health, which overstates the Mage. Your run with `--levelstats` gives the real numbers. The enemy has 385 health and does 15.4 damage a second (CreatureStatsByLevel, multiplier 1.0).

| Class | 2 enemies (d029 / d030, 3 s apart / with a potion) | 3 enemies (d030, 3 s apart / with a potion) | Enemy damage at which half the 2-enemy fights are survived |
|---|---|---|---|
| Warrior | 100% / 92% / 0% died | 100% / 100% | ×0.86 |
| Paladin | 0% / 0% / 0% died (2 heals, Hammer of Justice) | 100% / 95% | ×1.24 |
| Mage | 100% / 100% / 2% died (Frost Nova holds 10 s) | 100% / 100% | ×0.71 |

- **What kills them:** enemy melee, two or three at once. Each enemy does about 11 damage a second after armor against 445 health, and the first enemy takes about 20 s to kill.
- **Health over the fight (median, Warrior, 2 enemies, 3 s apart):** 100% at 0 s, 81% at 6 s, 58% at 12 s, 33% at 20 s, with the first enemy dead at about 25 s and death at 34 s. Every case, with health every 2 s, is in the output of the `sanity` command.
- **Reading:** a Paladin handles 2 enemies, as the guides say. A Warrior needs a potion or enemies about 15% weaker. A Mage is held up by Frost Nova but still loses the melee. What's left is the size of the enemy's damage and your own damage, which is placeholder gear (no gear stats yet), so it can't be told apart from calibration until E-19 data comes in.

## 3. Windfury against Rockbiter (point 2)

**WoWSims' Forever Windfury, checked line by line:**

| Part | WoWSims (`sim/shaman/weapon_imbues.go`) | Our model before | Now |
|---|---|---|---|
| Proc chance | 20%, once every 1.5 s | Same | Same |
| Extra attacks | 2 | Same | Same |
| Attack power per extra attack | The rank's attack power, plus your own | Same, read from the learned rank (WoWSims reads the top rank for every rank) | Same |
| Elemental Weapons | +13/27/40% to Windfury's attack power (effect 3) | Same (reads 40.0) | Same |
| Procs from melee abilities | Yes (proc flags 0x14: white swings and abilities) | **White swings only** | Sinister Strike, Raptor Strike, Holy Strike and Stormstrike run the on-hit hooks |
| Stormstrike | Yes, tier 4 | **Not modelled** (score 0) | A normalized strike (3.3 s on a two-hander, 2.4 on a one-hander), which can proc Windfury |
| Flurry | Yes, tier 4 | **Not modelled** (score 0) | 6–30% attack speed for 3 swings after any melee crit, for 15 s |
| The sweep's talent build | — | Tier 1–2 talents plus Elemental Weapons only | Our own order (MODEL, not a guide): Thundering Strikes, Ancestral Knowledge, Elemental Weapons, Stormstrike, Flurry, then the rest by tier |
| Strength from gear | — | **None:** 398 attack power at 60 | Swept at +0, +2, +5 and +8 Strength a level (PLACEHOLDER until M5) |

Left out: the 0.5 s cooldown on using a Flurry charge, Windfury hits spending a charge, and Stormstrike's +20% to the next Shock (the ways don't hold a Shock for it).

**Result** (seconds a mob, one enemy, two-hander at 3.6 s, Elemental Weapons 3; lower is better):

| Level | +0 Str (WF / RB) | +2 | +5 | +8 |
|---|---|---|---|---|
| 30 | 50.4 / 49.9 | 43.6 / 44.2 | — | — |
| 40 | 44.9 / 42.5 | 38.5 / 37.7 | — | — |
| 50 | 52.0 / 45.8 | 44.5 / 42.7 | 39.7 / 39.5 | **34.2 / 36.9** |
| 60 | 63.3 / 54.0 | 51.4 / 48.3 | 44.8 / 43.2 | **39.9 / 41.4** |

Windfury overtakes Rockbiter at about 900–1,300 attack power at 50–60. Forever's Rockbiter is a flat attack power buff (784 at 60 with Elemental Weapons), so it's worth the same at any Strength, while Windfury's extra hits grow with your attack power. **There was no bug in the imbue math.** What was missing was gear Strength and the tier 4 talents.

The guide claim "Rockbiter before 30, Windfury after" is now judged at every gear point, and reads "depends on gear" with the verdict at each Strength. It goes on your in-game list as **"check your attack power on the character sheet: below about 1,000 at 50–60, Rockbiter; above, Windfury"**, after your overnight run confirms it.

## 4. Kept for your leveling

The three in-game A/B tests from the band 2 report are unchanged: Hunter pet, Druid Bear Form, and Warrior Deflection first.

## 5. Checks

- **New `Tests/test_d030.py` (54 checks):** hit table, parry and block gates, crits, dodge, cast heals and their cast time, Frost Nova, Fear, Hammer of Justice, Demoralizing Shout, Thunder Clap, staggered arrival, potion level, cooldown and mana, on-hit hooks, ON_HIT and SWING_SPEED wiring, gear Strength, Flurry, Stormstrike, the sweep build, the gear points, and "depends on gear".
- **Deliberate breaks:** 22 of 22 are caught. Three slipped at first: two were real (new wiring tests added), and one came from stale cached bytecode (the harness now runs with `-B`).
- **Band 1 unchanged:** with the d030 options off, band 1 scores match the d028 values exactly.
- **All Python tests pass:** test_bandsim, test_band2, test_import, test_levelsim, test_fightlen. The Lua tests weren't rerun, because no add-on file changed.
- **Code audit:**
  - A Flurry haste would have shortened a swing's damage as well as its wait. It was fixed before the first run: the damage uses weapon speed, the wait uses the hasted gap.
  - The old early-skip quirk (a wasted cast after the last kill) is kept for the band 1 golden match and noted for its own fix.
- **Run time on your PC (`estimate`):** the gear points rise from 3 to 4 from level 30, so the imbue sweep is about 1.0 h. With band 2 scores (0.4 h), the search (1.6 h) and the finalist rescore (1.7 h), `-All` is about 4.7 h, still under 5 h.

## 6. Your steps

1. Update your local copy of the branch.
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull origin claude/eloquent-pasteur-ijq1le
```
2. Run the sanity check with your real base stats. It takes about 3 minutes.
```bash
python -I tools/levelsim/bandsim.py sanity --wowsims <your WoWSims checkout> --levelstats <your levelstats CSV> --levels 15
```
3. Optional: rerun the imbue sweep overnight, with pause and resume as before.
```bash
powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -All
```
4. Send the sanity output and `ClassIntel_band_results.txt`.

**Proposed probe additions (not built):** GetParryChance and GetBlockChance, and dodge by level in E-17, to replace the PLACEHOLDER parry levels and the 5% base dodge.
