# Leveling sim fix 1 (D-016)

Tools only; the add-on is unchanged (still 0.3.2-m3), so there is no add-on package. No full run until you approve.

## What changed
- **run_phase0.ps1, bug 1:** `Continue`, and each step fails on `$LASTEXITCODE`, never on stderr. The window waits for Enter.
- **run_phase0.ps1, bug 2:** each step collects its output, times it with a Stopwatch and writes once with `Add-Content`. No `Measure-Command`, no `Out-File`.
- **Step 4 (`go test`) dropped:** we grow our own model.
- **Pause and resume:**
  - a checkpoint after every level (`--out` folder; beam, scores, sims, seed, settings);
  - `--resume` goes on from it;
  - a `PAUSE` file makes the run save and wait;
  - low priority by default, cores − 2 workers, `--workers` to choose.
- **levelstats:** `make_levelstats.py` builds the CSV on your PC from CMaNGOS's tables at a pinned commit (GPL-2.0, so never committed), with the Forever racials model.
- **Model v2:** real rank numbers from the WoWSims spell rows; self-heals, bubbles, Lay on Hands, mob miss and travel. 15 of 17 Retribution talents are modelled.
- **New commands:** `check60` (against WoWSims at 60) and `estimate` (full-run time).

## Checks (this container)
- `Tests/test_levelsim.py`: 35 of 35 pass.
  - On the old `run_phase0.ps1`, 7 of them fail.
  - 4 deliberate breaks (resume from the wrong level, a skipped checkpoint, PAUSE ignored, normal priority) are each caught.
- **Crash mid-level, then `--resume`:** same order and score as an unbroken run with the same seed. Same after a kill while paused, and with 1 or 2 workers.
- **`run_phase0.sh` end to end here (2 workers):** 0 steps failed.
  - Beam 10–30: 1 enemy 48,060 sims in 54.7 s (1.14 ms/sim); 3 enemies 53,160 sims in 234.9 s (4.42 ms/sim).
- **`make_levelstats.py`:** 2,400 CMaNGOS rows read and used as they are. The offset model alone reproduces 2,179 of them (the rest are off by 1), so it only fills Skyborne and race-and-class pairs Classic didn't allow. Paladin 60's base mana (1,512) matches WoWSims.
- The Lua tests and the add-on zip are untouched.

## Results (placeholders still: leveling gear, drink, mob damage scale)
- **Level 60 check (not met):**
  - WoWSims: 355.1 DPS (default gear, Unsealed Wrath talents, Human, no buffs, 180 s).
  - Ours: 207.8 DPS, **41.5% low**.
  - Ours by source: Judgement 65.8, white hits 57.2, Seal of Command 21.2, Seal of Righteousness 20.9, Holy Strike 19.4, Echo of Command 18.6, Echo of Righteousness 4.6.
  - Not modelled yet: weapon and enchant procs (Destiny, Crusader); Seal of Fury and Seal of the Crusader; the Libram; Judgement of Command halved on a target that isn't stunned; Echoes used on the next landed hit; mana regeneration in the fight; WoWSims's exact list timings.
- **Three enemies:** survived most of the time at 10, 30 and 40. At 20, 50 and 60 they still end in death most of the time, with WoWSims's mob damage unscaled. Not calibrated: there's no real data until E-19.
- **Talents that score zero:**
  - Unyielding Faith: no mob that fears is modelled.
  - Turn Evil: no WoWSims Retribution list casts Turn Undead.
- **Full-run estimate, levels 10–60, at your measured 1.33 and 3.88 ms per sim:**
  - about 0.16 h per spec;
  - **about 4.2 h for 27 specs**, one tree searched each;
  - **about 8–13 h** if all three trees are searched.
  - Only Retribution has a model.

## Next
Close the 60 gap (the missing parts above), then calibrate against E-19, then the other classes. Part 3 (Rogue) goes on now.

## What you do
1. Pull the branch. In the ClassIntel folder, run `powershell -ExecutionPolicy Bypass -File tools\levelsim\run_phase0.ps1`.
2. To test pause: while step 5 runs, create an empty file `ClassIntel_levelsim\PAUSE`; wait for "paused"; close the window; delete the file; run the command again with `-Resume`.
3. Send `ClassIntel_levelsim_results.txt`.

**Reply to send:**
> Levelsim fix 1 run. File attached. Steps failed: <0 / which>. Pause and resume: <ok / problems>. check60 gap: <..>. Estimate: <..>.
