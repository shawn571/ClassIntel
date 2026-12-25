# D-028 fix 1: run_band and old results (tools only, no new add-on package)

## The bug (your PC, 0.3.17-m3)
The results folder held band 1 results from 0.3.14. Step 4 refused to run without `--resume`. Steps 5 and 6 then read the old-format files and crashed with `KeyError: 'hs|weak|1|low'`.

## Fixed
- **Version stamp:** results are saved under `ClassIntel_levelsim\model_d028-1\band_01\`, with `model.json` naming the model version (`MODEL_VERSION` in bandsim.py, raised whenever a change alters what a result file holds or means).
- **A version mismatch starts fresh:** a run next to older results (the old `band_01\` folder, or another `model_*` folder) leaves them where they are, says so, and starts a new subfolder. `--resume` only ever goes on from the same version.
- **No traceback:** `verdict` and `export` stop with a plain message ("no band 1 results of model d028-1 ... run the band first (step 4)"), naming any older results they found and kept.
- **Skipped steps:** in `run_band.ps1` and `run_band.sh`, when step 4 doesn't run, steps 5 and 6 are skipped, and the results file says so.

## Checks
- New tests: an old-format folder (the verdict and export stop plainly, and the export writes nothing); a run next to it (starts fresh, keeps the old files, then the verdict reads only the new ones); a refused run (plain message, non-zero exit); `--resume` beside another version (runs all 81); and the skip line in both scripts.
- All bandsim checks pass.
- The sh script was run here with stand-in programs and a refused step 4: it wrote "5. skipped". PowerShell isn't installed here, so the ps1 is checked by reading it, against the same rules.
- Deliberate breaks: 3 of 3 caught (no stamp check, no version subfolder, no stamp written).
- Add-on files are unchanged, so 0.3.17-m3 stays the installed package.

## Your steps
1. Update your local copy:
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull
```
2. Run band 1. Your renamed folder can stay where it is; the old one can stay too, because it is no longer read.
```bash
powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -Band 1
```
3. Send `ClassIntel_band_results.txt` and `ClassIntel_levelsim\BandSim.lua`.

**Reply to send:**
> run_band fix: band 1 <ok / errors>, export <empty / steps>.

## Package block
- **Version:** none new; ClassIntel and ClassIntelCheck stay 0.3.17-m3 (only `tools/levelsim` and tests changed)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** none needed
- **Install:** nothing to install; update your local copy of the repo (step 1)
- **Rollback:** go back to commit `0d7e1ac`
- **File:** none
