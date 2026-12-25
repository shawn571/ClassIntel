# D-034 report: WoWSims re-pin and the damage side at level 15

Commit on `claude/eloquent-pasteur-ijq1le` (PR #4). No add-on package: 0.3.20-m3 stays installed. Checks: 430 Lua tests on 5.1 and 5.3, every Python suite, new `Tests/test_d034.py`; 9 of 9 deliberate breaks caught (1 after a test was added).

## 1. Re-pin `784897e` -> `fd91935` (WoWSims master, 2026-12-21)

| What | Change |
|---|---|
| Rotation files we import (28) | 1 changed: `warrior/dps/apls/arms.apl.json`, Cleave with 2+ enemies at 30 rage (was 40). Spell order the same. |
| Talent-branch scan | identical table |
| Learn.lua (talent trees, learn levels) | no change but the pin text |
| Other spec files | Mage and Protection Warrior preset talents, Hunter presets, a Mage gear set: none read by us |
| Sim code | Arcane and Frost talent proc timing, item procs, one new spell row (Summon Ravenlock): none in our data |
| How to play steps that move | none: our Cleave step says "when two enemies are near you", with no rage figure |

Correction: D-033's report listed Fury Whirlwind before Execute and the Paladin judgement swap as post-pin changes. They are commits merged after the pin, but their content was already in `784897e`; the file diff shows only the Arms change.

Recorded in THIRD_PARTY.md, Talent_Branches.md, both generated data files and the run scripts (step 0 now checks out `fd91935`). Update your WoWSims checkout with the run script as usual; it fetches the new commit.

## 2. Damage side, level 15, 2 enemies 3 s apart (your levelstats, 40 fights a case)

Armor now comes from your record: gear armor 572 at 13 (44 a level for mail) + 2 x Agility. Warrior 15: 720 armor (was 450), 30% of a hit stopped. All cases use +4 Stamina from gear (474 health), as in D-033.

Run it yourself: `python tools\levelsim\bandsim.py sanity --damage-side --wowsims <checkout> --levelstats ClassIntel_levelsim\levelstats.csv`

| Case (one input changed) | Warrior died | Mage died |
|---|---|---|
| now (armor from your record, ExpectedStat enemies) | 50% (90% with the old armor, same health) | 100% (100%) |
| enemy health x0.85 (CMaNGOS median) | 20% | 100% |
| enemy damage x0.72 (CMaNGOS, read as a second) | 0% | 100% |
| both CMaNGOS readings | 0% | 28% |
| weapon damage x1.25 | 22% | 100% |
| your damage x1.25 | 10% | 82% |
| gear Strength +1 a level | 25% | 100% |
| Might of Stormwind +300 health | 0% | 12% |
| 6 s before enemies reach you (kiting) | 50% | 0% |

One enemy now: Warrior 22.6 s and 218 of 474 health; Mage 20.3 s and 209 of 332. Two enemies are survivable when one costs under a third of your health.

**Why they die:**
- **Warrior:** the armor placeholder was most of it. What's left is a near-even race between kill time and enemy damage, so any one of enemy health, enemy damage or its own damage moves it.
- **Mage:** a cloth wearer takes the same damage a second as the Warrior from each enemy, with 70% of its health. Only kiting, or both CMaNGOS readings together, saves it. The model's kiting is all or nothing (6 s of reach: no hit taken at all), so that row is not a finding.

## 3. What's still a placeholder on the damage side

| Input | Now | Comes from |
|---|---|---|
| Enemy damage | ExpectedStat AutoAttackDps x1.0 | E-19 health lost per fight (CMaNGOS reads 0.72 or 0.36 of it) |
| Enemy health | ExpectedStat (CMaNGOS median is 0.77–0.95 of it) | E-19 kill times |
| Weapon DPS | 2.5 + 0.75 x level, 3.0 s | M5 gear estimate, or E-10 weapon records |
| Gear Strength, Agility, Stamina, Intellect | 0, 0, +4, 0 | E-17's gear fields (M5) |
| Cloth and leather armor | thirds of the mail fit | an E-17 record of a cloth and a leather wearer |
| Shield armor and block share | 20 x level, half | a shield wearer's E-17 record |
| Player dodge | 5% | E-17 dodge by level (recorded, not fitted yet) |
| Kiting, reach time, Frost Nova and Fear hold times | 3 s, 5 s, 8 s | E-19 per class |
| Enemy arrival gap | 3 s | E-19 |
| World buffs (Might of Stormwind's 15% haste) | not modelled | its spell row, once confirmed in game |

**Next:** a cloth and a leather wearer's `/cicheck` (armor and Agility), and E-19 fights from any class at 10–19, would fit enemy damage and health and settle most of the table.
