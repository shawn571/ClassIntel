# D-036 report: first 0.3.21 results, cloth armor, the Priest's missing fights

Package 0.3.22-m3, sim model `d036-1`, PR #4 (branch `claude/eloquent-pasteur-ijq1le`).

## 1. PTR
0.3.21-m3 loads on 1.60.2 and its Paladin 60 record matches live (4761 health, 3602 mana). Proven, game.

## 2. Cloth armor (Dwarf Priest 11 record)
- **The record:** 110 armor = 74 from items + 2 x Agility 18. So the 2 x Agility part holds for cloth too.
- **The old rule was wrong:** a third of mail (14.7 a level) gave 161 at 11, 2.2x the record. Cloth is now 74 / 11 = 6.7 a level (game, one record). Leather stays a placeholder until the Rogue or Druid reading.
- **Effect, level 11, two enemies 6 s apart:** cloth wearers now die more often in the model, not less. Priest deaths go from 57% to 98%, and the Mage from 87% to 90%.
- **Health in the sim:** it has 212 for a Priest 11; your Priest has 342. That's 45 from the sim using Human base Stamina (24) rather than Dwarf (27), 75 from your 5 Stamina on items (the sim has no gear Stamina yet), and 10 unexplained. Gear Stamina is a placeholder until M5; it matters as much as armor here.

## 3. The record against the health and mana formula
| Record | Health: real / formula | Mana: real / formula |
|---|---|---|
| Dwarf Priest 11 (Sta 32, Int 33) | 342 / 332 (+10) | 430 / 490 (-60) |
| Undead Priest 19 (0.3.1, no buff list) | +310, of which Might of Stormwind is likely +300, leaving +10 | -60 |

Two Priest levels give the same +10 health and -60 mana. That points to a Forever Priest base change, but it isn't fitted from two records, one of them without a buff list. Your Priest 19 reading will test it (`fit_stats.py` prints it).

## 4. The Priest's missing fights
- **Pushed out, likely:** `leveling.recent` was one list of 30 shared by every class on the account. Any 30 Paladin 60 fights after the Priest's would push them all out. The list is now per class (`byClass.<CLASS>.recent`), and each fight names the probe version. A test plays 40 level 60 fights after a Priest's one and keeps the Priest's.
- **Or never recorded:** the fight log ran each handler in a bare pcall, so an error left no trace. Errors are now counted, with the last one and the version (`leveling.errors`). E-19 says "fail" when there are errors and no fights.
- **To tell which, in your 0.3.19 file:** `byClass.PRIEST.byLevel` was always per class. If it shows fights at 10-11, they were recorded and only pushed out of the list. If PRIEST is missing, they were never recorded, and 0.3.22 will show the error.

## 5. A fitter bug the cloth change exposed
The band fit picked a Warrior's way of playing from kill time alone. Heroic Strike at x1.3 kills as fast as Thunder Clap at x1.19, so it picked the wrong way. On 0.3.21 it still passed, by luck (14% rest error against a 15% limit); with the cloth change the error was 28%. Now a second pass re-picks the way from kill time, health lost and rest time, with the fitted shared settings, then fits those again. The test passes (Warrior rest error 12%).

The way is still not identified: it picks Rend at x1.49 where the truth was Heroic Strike at x1.3, because on the test data these ways look the same in every number E-19 saves. **Next step (queued):** take the way from the spells E-19 already records per level, not from the fit.

## 6. Tests changed, with the reason
- **test_d034:** the cloth check now uses the record rule. The old expected value was the placeholder.
- **test_d030:** "enemy crits raise the damage taken" now compares damage taken a second. With the real cloth armor the Mage dies in both cases, so total damage is capped at its health. Crits still show: death at 33 s against 60 s.
- **test_check.lua:** 4 E-19 tests read the fight list at its new per-class place.

## 7. Checks
- Lua 5.1 and 5.3: 432 passed (2 new, both fail on 0.3.21).
- Python suites all pass: d030, d034, d035, d036 (new), bandsim, band2, import, levelsim, fightlen, fitstats, build.
- 6 deliberate breaks, all caught. The fit change's break is the test_bandsim calibration test, which failed before the fix.

## 8. What you do
Update your local copy:
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull
```
1. Replace both folders in `_forever_\Interface\AddOns\` (and in `_classic_beta_\Interface\AddOns\` for the PTR) with the ones in the zip, then type `/reload` on each client. 0.3.21 isn't running on live until you do.
2. In your current live file, look at `ClassIntelCheckDB.leveling.byClass.PRIEST.byLevel` and tell me whether it has fights at 10-11.
3. On the Priest 19, Rogue 19 and Druid 11, type `/cicheck` out of combat and wait 5 seconds.
4. Play any 10-19 character for a few fights, then log out and send `ClassIntelCheck.lua`. Expect `byClass.<CLASS>.recent` with your fights and `leveling.errors` absent (no errors).

Reply to send:
> 0.3.22-m3 installed and /reload done on live and PTR. File attached. byClass.PRIEST.byLevel: <has fights at 10-11 / missing>. /cicheck on Priest 19, Rogue 19, Druid 11: <done>. leveling.errors: <none / text>.

## Package block
- **Version:** 0.3.22-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\` and `_classic_beta_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.21-m3 (sha256 `4c253920…`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.22-m3.zip`, sha256 `bbe7703fd092fdf96c45eed7ecb0366ffe877a0200a81d2dd752d6402548961e`
