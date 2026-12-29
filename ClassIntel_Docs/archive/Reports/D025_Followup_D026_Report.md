# D-025 follow-up (0.3.15-m3) and D-026 Phase 0

## Verdict wording (fixed)
- A winner shared by every gear level is said once: "<way> at every gear level".
- When only one gear level differs: "<way>, except with a good weapon: <other>" (or "no clear winner").
- When all three differ, each gear level is named, as before.
- 4 new tests.

## Shared calibration (built)
| Setting | Shared / per class | From | Needs per band |
|---|---|---|---|
| Enemy damage by level | shared | health lost per fight, every class | 40 fights |
| Drink rate | shared | rests of classes with mana | 20 rests |
| Food rate | shared | rests of Warrior or Rogue (tied to drink until then, and said so) | 20 rests |
| Travel | shared | trips, every class | 30 trips |
| Spell and weapon math | per class | that class's kill time | 30 fights |

- An unplayed class runs with the band's shared settings and is listed as short of data.
- `fit` prints each setting's have / need, and "still short:" with the classes and their fight counts.
- **Why the probe changed:** rest time alone can't tell enemy damage from food speed, so E-19 now saves health lost and mana used per fight (`hpLost`, `manaUsed`).

## D-026 (docs only)
- `ClassIntel_Docs/Talent_Validation_Phase0.md` covers the four points:
  - the calibration/talent split, and what can't be checked;
  - the per-band search, guide comparison table and A/B tests;
  - the community-data design;
  - effort and order.
- **Recommended:** a web upload page that strips the file in the browser, with a Discord channel as a stopgap.
- **Band 2 needs:** the talent loadout in E-19, the talent kit, Sunder, the pet, Shaman imbues and the in-band beam. About 2–3 Code sessions and 1–2 h on your PC.
- **Not checked:** the Blizzard and WoW Forever policy notes; read the current texts before a public opt-in.

## Checks
- Lua 389 pass on 5.1 and 5.3. Python suites and bandsim pass; two builds give the same sha256.
- Deliberate breaks: 16 new (11 calibration and wording, 5 rechecked). All caught; 5 slipped through at first, and each now has its own test.

## What you do
1. On your PC, update your copy of the branch:
   - `git fetch origin claude/eloquent-pasteur-ijq1le`
   - `git checkout claude/eloquent-pasteur-ijq1le`
   - `git pull`
2. Replace both folders in `_forever_\Interface\AddOns\` with the zip's, then type `/reload`.
3. Level your characters 1–9 (any classes you like), log out, then run:
   `powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -Band 1 -E19 <path>\ClassIntelCheck.lua`
4. Send `ClassIntel_band_results.txt` and `ClassIntelCheck.lua`.

Reply to send:
> 0.3.15-m3 tested. Leveled 1-9: <classes>. Files attached. D-026: <approved / changes>.

## Package block
- **Version:** 0.3.15-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.14-m3 (commit `6ef8363`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.15-m3.zip`, sha256 `78fa8afad26192b6e809da8398f00773a6f8f8cd6a0f6e018bd8fa7869ad17b0`
