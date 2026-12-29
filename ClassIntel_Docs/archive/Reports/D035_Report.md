# D-035 report: the tied Warrior ways, 0.3.21-m3, BiSIntel's lessons

Commit: see PR #4 (branch `claude/eloquent-pasteur-ijq1le`). Sim model `d035-1`. Package 0.3.21-m3.

## 1. The 22.9 s Warrior
- **Correction:** the ways were not exactly equal. At level 15 they were 22.88 s (Rend, Thunder Clap) to 22.93 s (Heroic Strike, Sunder 1-3), 0-0.2% apart, and I rounded them all to 22.9. I also left the finding out of the D-034 report; it is logged as miss 16 in LESSONS.md.
- **Cause:** the model had no weapon damage range. Every white hit dealt the same amount, so a kill took a whole number of swings, and most of what Heroic Strike or Rend added never changed the kill time.
- **Fix:** each weapon hit (white swing, bow shot, Stormstrike) lands anywhere in 1 -/+ 0.30 of its average. 0.30 is the median half-range of the 455 weapons up to required level 30 in WoWSims' item database (label sim).
- **Level 15 Warrior now:** Heroic Strike 23.6 s, Rend 22.6 s, Sunder 1 22.7 s, Sunder 5 24.8 s.

## 2. Every class (one enemy, 20 fights a way, real data, fd91935 + your levelstats)
No class has all its ways tied at levels 5, 9, 10, 15 or 19, and the sense checks pass for bands 1 and 2. Remaining pairs that match are expected: Thunder Clap = Rend against one enemy (Thunder Clap is only used on 2+), and ways whose extra spell isn't learned yet at that level.

The scan found two more model bugs. Both are fixed with known-answer tests:
- **Lightning Shield** hit for Rank 7's 178 damage at every level, because the first row of WoWSims' rank list was used. A Shaman 9 killed in under 2 s. Now the rank is the one learned by that level (Rank 1, 13 damage, at 9). Shaman kills now take 8-25 s.
- **The Shaman "Lightning Bolt to pull" way** never cast Lightning Bolt, so it was the Earth Shock way under another name. It now casts one Bolt a fight.
- **Every Shaman sim result before D-035 is wrong**, including the D-029 imbue sweep and its Windfury finding. They need a new run.

## 3. BiSIntel's lessons: covered before, and what each cost

| # | Lesson | Before D-035 | Added | Cost |
|---|---|---|---|---|
| 1 | Input fingerprint | partly: a model-version stamp only | sha256 of the WoWSims commit, levelstats, calib, the sim's source and the whole setup; `--resume` refuses other inputs and names them; old results without a print are never resumed | about 60 lines, 7 tests, no run time |
| 2 | Noise margin | partly: a flat 3% tie margin; band 2 rescored its finalists at 16 iterations | noise measured per class level (5 repeats); a win must be twice the noise (3% at least); narrow wins are scored again at 4x before counting | about 50 lines, 4 tests; band 1 on the tiny data takes 25% longer (131 s to 164 s) |
| 3 | Sense checks | no | all-ways-tied check (different spells, exactly the same time, fight at least 3 swings); Thunder Clap must not change a one-enemy fight; no way may cast a spell limited by creature type (11 listed) | about 70 lines, 6 tests |
| 4 | Known-answer tests | yes, a regression test per fix | each D-035 bug has one. The band 2 d028 golden leaves out the two Shaman Bolt values, which were the bug's; that is written in the test. The Stormstrike exact-damage test now runs with no weapon range, and a new test checks the range | 3 tests changed, reasons in comments |
| 5 | Proof for "unchanged" | partly: `--check` proved two builds match | `Release/shipped.json` lists the 28 zips sent; the build refuses a different zip under a sent name. `--diff OLD.zip` names the changed files. 0.3.21 against 0.3.20: both TOCs, Learn.lua, Rotations.lua (pin text and the Arms Cleave change), Platform.lua and Util.lua (version) | about 35 lines, 4 tests |
| 6 | Pilot before -All | no | `bandsim.py pilot`: counts the band, runs about 5% of the class levels, checks the results are sane, runs the sense checks, estimates the full time. run_band runs it before each band and skips the band if it fails | about 50 lines, 2 script tests; adds about 6 min a band on one worker |
| 7 | No copying between races | partly: racials were per race | the levelstats file says what proves each racial (only Tauren health is proven in game; Human Spirit and Gnome mana are guide). fit_stats borrows only basehp and basemana, which have no race column in CMaNGOS and fit your Undead Paladin exactly | 9 lines |
| 8 | LESSONS.md | no | 8 rules and 20 misses since M1, each with its cause and what now prevents it. Part A of the standing orders, item 9, points to it | docs |

Pilot, band 1 on real data (here, one worker): 5 class levels in 371 s. Noise 0.9-2.9% at 8 iterations, so tie margins 3.0-5.7%. The full band 1 is estimated at about 100 min on one worker, about 10-12 min on your 10 workers.

## 4. Checks
- Lua 5.1 and 5.3: 430 passed.
- Python suites all pass: d030, d034, d035 (new), bandsim, band2, import, levelsim, fightlen, fitstats, build.
- 18 deliberate breaks in the new code; 2 slipped through at first (the Thunder Clap check and the ledger refusal), and both now have tests and are caught.

## 5. What you do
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
Live and PTR:
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, and the same in `_classic_beta_\Interface\AddOns\`. Type `/reload`.
2. On the Priest 19 (cloth), Rogue 19 and Druid 11 (leather), type `/cicheck` out of combat, wait 5 seconds.
3. PTR: the steps in `D033_Report.md` section "PTR test".
4. Level your 10-19 characters as normal, then log out and send `ClassIntelCheck.lua` from live.
5. Don't run `-All` yet: no band is calibrated, and the Shaman results must be re-run.

Reply to send:
> 0.3.21-m3 installed on live and PTR. File attached. /cicheck on Priest 19, Rogue 19, Druid 11: <done>. PTR: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.3.21-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\` and in `_classic_beta_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.19-m3 (sha256 `99600eca…`), the version now installed, then `/reload`
- **File:** `ClassIntel_M3_v0.3.21-m3.zip`, sha256 `4c25392082124b6b1fc887a96eda87ba023e022a97c5dfca8ec5cd5fe1cafae9`
