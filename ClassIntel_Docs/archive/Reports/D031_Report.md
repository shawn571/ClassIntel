# D-031 report: enemy damage source, the Mage's casts, player health

Package 0.3.18-m3: the probe has new E-17 fields; in ClassIntel only the version number changed. The sim tools changed too. No mob-damage source was switched.

## 1. Is CreatureStatsByLevel a guardian base?

**No.** In WoWSims it is the game's per-level creature base (ExpectedStat), and each creature class takes a mod from the ExpectedStatMod table (`sim/core/target_ai.go`, EV-0303):

| Creature class | Melee damage mod | Armor mod |
|---|---|---|
| Warrior | 1.0 (row 4) | 1.0 |
| Paladin | 0.93 (row 2) | 0.81 |
| Others | row 1 (0.73 damage, 0.51 armor) is the only other row seen, on the Dragon's Call whelp | |

Hunter pets, item guardians and Onyxia reuse the same base with their own shares. So the model's use of the table at mod 1.0 is right for Warrior-class creatures.

**CMaNGOS classic-db (z2815, read locally, never committed):** normal (rank 0), spawned, attackable mobs at levels 10–20 that are not vendors or critters. 84% of their spawns are Warrior-class (7,374 of 8,734), 10% Paladin-class and 5% Mage-class. Every median damage multiplier is 1.00.

| Level | CMaNGOS health | Armor | Swing = BaseDamage + AP/14 | ExpectedStat health | Armor | Damage a second |
|---|---|---|---|---|---|---|
| 10 | 198 | 512 | 6.5 | 208 | 518 | 9.1 |
| 15 | 328 | 677 | 11.1 | 385 | 685 | 15.4 |
| 20 | 484 | 852 | 14.7 | 629 | 861 | 20.5 |

- **Armor:** matches within 1%.
- **Health:** CMaNGOS is 0.77–0.95 of ExpectedStat.
- **Damage:** CMaNGOS's code gives a swing of BaseDamage + AP/14, with no attack-time factor (`StatSystem.cpp` UpdateDamagePhysical). At a 2.0 s swing that's 0.36 of ExpectedStat; read as damage a second, it's 0.72. Neither reading is proven, and CMaNGOS is 1.12 data while Forever uses its own tables.

**Decision:** I kept ExpectedStat at 1.0 for now, because it isn't a guardian base. E-19's health lost per fight decides the real factor.

**Sanity check at level 15, both ways (your levelstats, 60 fights a case, 2 enemies 3 s apart):**

| | Warrior | Paladin | Mage |
|---|---|---|---|
| ExpectedStat (now) | 100% died, survives up to ×0.58 | 38%, ×0.97 | 100%, ×0.40 |
| CMaNGOS, damage a second reading | 30%, ×1.04 | 0%, ×1.49 | 98%, ×0.72 |
| CMaNGOS, per swing reading | 0% | 0% | 0% |

With 3 enemies, everyone still dies in the first two rows.

## 2. The Mage at 15: casts against the spell rows

| Spell | Row | Damage at 15 | Cast | Mana |
|---|---|---|---|---|
| Frostbolt rank 3 | 837 | 46 + 0.5 a level over 14 = 46.5 | 2.2 s | 50 |
| Fireball rank 2 | 145 | 52.8 | 2.5 s | 65 |
| Fire Blast rank 2 | 2137 | 59.0 | instant | 75 |
| Frost Nova | 122 | 22.5 | instant | 55 |

**One fight, 2 enemies:**
- **Casts:** Frostbolt at 2.2, 4.4, 8.3, 10.6, 12.9, 15.2 and 17.4 s, Frost Nova at 4.4 s.
- **Damage:** every hit is the row's 46.5, with one crit of 69.8. The first enemy reaches 36 of 385 health by 17.4 s.
- **Death:** at 18.0 s, from 252 damage taken.

The casts match the rows; nothing is lost. The 0 kills come from three things together:
- The enemy has 385 health against 46.5 damage a cast, so it takes 8 casts, about 18 s.
- The Mage has 252 health, about a third of what your records suggest.
- Two enemies deal about 28 damage a second once they reach melee.

What the model leaves out: Spell Power and Intellect from gear, and kiting (only Frostbolt's slow and Frost Nova's hold are modelled).

## 3. Player health (your second message)

**Your records against the model, with Classic base health plus Stamina (first 20 = 1 each, then 10 each), no gear:**

| Character | Recorded | Model | Ratio |
|---|---|---|---|
| Warrior 13 (Tauren) | 586 | 288 | 2.03 |
| Warrior 13 (Human, Prot) | 783 | 288 | 2.72 |
| Priest 19 (Undead) | 882 | 312 | 2.83 |

**Probe (0.3.18-m3), new in E-17 and saved with each stats record:**
- **Armor:** UnitArmor, base, effective and buffs.
- **Gear:** Stamina, Intellect and armor summed over the worn items (slots 1–19), how many items are worn, how many weren't loaded yet (left out of the sums), and `noGear` when nothing is worn.
- **Base stats:** UnitStat's base counts gear, so base Stamina = UnitStat base − gear Stamina.

Health and mana with no gear come from any record with `noGear = true`. A character who takes everything off and types `/cicheck` gives one.

**Fit:** health = A(class, level) + B × Stamina, with A and B fitted once there are records with and without gear. Until then, the model takes your recorded health where it has one, and otherwise scales its health by your records' ratio (2.03 to 2.83). The new settings `hp_at`, `hp_mult` and `armor_mult` are PLACEHOLDERs, and `sanity --grid` runs the check.

**Sanity grid (your levelstats, 60 fights a case, enemies 3 s apart, no potions; % died with 2 / 3 enemies):**

| | Model health | Recorded or ×2.03 | ×2.83 or 783 | ×2.03, armor −50% | ×2.03, armor +50% |
|---|---|---|---|---|---|
| Warrior 13 | 100 / 100 | 12 / 100 (586) | 0 / 97 (783) | 37 / 100 | 2 / 100 |
| Warrior 15 | 100 / 100 | 5 / 100 | 0 / 100 | 23 / 100 | 0 / 100 |
| Warrior 19 | 100 / 100 | 63 / 100 | 3 / 100 | 98 / 100 | 33 / 100 |
| Paladin 13 | 47 / 100 | 0 / 100 | 0 / 55 | 0 / 100 | 0 / 98 |
| Paladin 15 | 38 / 100 | 2 / 100 | 0 / 88 | 3 / 100 | 0 / 100 |
| Paladin 19 | 100 / 100 | 12 / 100 | 0 / 100 | 55 / 100 | 2 / 100 |
| Mage 13 | 100 / 100 | 65 / 100 | 0 / 100 | 75 / 100 | 48 / 100 |
| Mage 15 | 100 / 100 | 95 / 100 | 2 / 100 | 100 / 100 | 95 / 100 |
| Mage 19 | 100 / 100 | 100 / 100 | 100 / 100 | 100 / 100 | 100 / 100 |

**What health explains:**
- **2 enemies:** almost all of the Warrior and Paladin deaths at 13–15, and most at 19. The Mage only at the high ratio, and not at 19.
- **3 enemies:** almost none of the deaths. Even at 2.8× health they still die, except the Paladin at 13–15 (55–88%).
- **Armor:** sensitive. At ±50%, the Warrior's 2-enemy deaths at 19 go from 33% to 98%, and the Mage's at 13 from 48% to 75%.

What's left after health is mainly your own damage (no gear stats, no spell power) and, for 3 enemies, the enemy damage factor.

**Mob damage left alone, as you asked.** Next is the E-17 fit from your new records.

## 4. Checks

- **Lua tests:** 406 pass on Lua 5.1 and 5.3, including 3 new probe tests (armor and gear sums, no gear, an item not loaded).
- **Python tests:** the d030 file has 6 new checks (hp_at, hp_mult, armor_mult, the recorded ratios, health against deaths), and every test file passes.
- **Deliberate breaks:** 8 of 8 are caught.
- **Code audit:** the grid only reads the settings, and band 1 and band 2 scores are unchanged at the defaults (`hp_mult` and `armor_mult` 1.0, no `hp_at`).

## 5. Your steps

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
2. Replace both folders in `_forever_\Interface\AddOns\` with the ones in `ClassIntel_M3_v0.3.18-m3.zip`, then type `/reload`.
3. On each test character, type `/cicheck` once at the level you're on.
4. If one character can, take off every item, type `/cicheck`, then put the items back on.
5. Log out and send `ClassIntelCheck.lua`, and say which character took its gear off.
6. Optional: rerun the grid with your levelstats file.
```bash
python -I tools/levelsim/bandsim.py sanity --grid --wowsims <your WoWSims checkout> --levelstats <your levelstats CSV> --levels 13 15 19
```

**Package block:**
- **Version:** 0.3.18-m3 (ClassIntelCheck: new E-17 fields; ClassIntel: only the version number changed)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.17-m3, then `/reload`
- **File:** `ClassIntel_M3_v0.3.18-m3.zip`, sha256 `5f3beb16de72fe872353851e71042914db64831f2834f1202d0dea8953abaa51`
