# D-028: sim first, play data later; movement (0.3.17-m3)

## Built
- **Food and water (point 1, sim):** WoWSims's six Drink and Food rows, restoring their base points every 5 s: 10.6 / 4.2 a second at the first tier up to 122.2 / 89.6 at the last. They replace the placeholders. Mob damage stays CreatureStatsByLevel × 1.0.
- **Sensitivity (point 2):** every way is run at 42 / 84 / 168 yards between pulls and at 1-4 enemies, at each gear level. A winner must win everywhere by 3%, else "no clear winner".
- **Guide check, export, compare (points 3-4):** `bandsim.py export` checks each winner against our reading of Method and Warcraft Tavern and writes `Data/BandSim.lua`, with only the agreed steps. Disagreements are listed. `verdict --compare OLD.json` lists what moved.
- **How to play:** a step from `Data/BandSim.lua` goes first, labelled sim, in its situation and band only, and only when one of its spells is known.
- **Movement (points 6-7):** travel = yards ÷ speed, at 7 yards a second.
  - Sprint (10/34/58: 50/60/70%) and Dash (26/46): 15 s each, then a 5-minute cooldown. Dash needs Cat Form and costs its mana.
  - Blink (20): leaps 20 yards each 15 s, for 35% of base mana.
  - Aspect of the Cheetah (20): +30%, off near enemies (daze, 30% of the way, PLACEHOLDER), with its mana and the combat aspect's.
  - Ghost Wolf (20): +40% after a 3 s cast; Improved Ghost Wolf cuts the cast by 1 or 3 s.
  - Travel Form (30): +40% (game tooltip).
  - Pursuit of Justice: 8/15% walking and mounted, once its tier opens.
  - Mount: from level 40 at +60% (PLACEHOLDER until E-23).
  - Each effect counts only from its learn level, rank by rank. A talent build is refused when its points or tiers don't fit the level.
- **Move verdict:** a way to travel wins only against walking and every other move, at every distance. A move that flips with distance says "depends on how far you travel between pulls".
- **E-23 probe:** once a second out of combat, it saves time moving, yards, trips between fights (capped at 400 yards), time mounted, run speed in %, speed spells by ID, the first level on a mount, and the riding trainer's level. It runs only where `GetUnitSpeed` exists; a secret value is never used.

## Band 1 run here (4 workers, 133.6 s): no clear winner anywhere
- Nothing passed, so `Data/BandSim.lua` is empty and the guide steps stand. Compared with the run before movement, nothing moved.
- One enemy: every class is within 3% at one or more distances.
- Several enemies: Paladin (Holy Strike) and Mage (Frostbolt) win only with a typical weapon. Several-enemy pulls mostly end in deaths, because mob damage isn't calibrated yet.
- No movement effect exists below 10, and no talents either, so there's no movement-talent report for band 1.
- **Caveat:** a food tier's level comes from its spell row, which may run behind the item's level. E-23 and your leveling data will show it.

## Checks
- Lua 5.1 and 5.3: 403 pass.
- bandsim: all pass. levelsim, fightlen and import: all pass. Both importers match their pinned files (`--check`).
- Deliberate breaks: 13 of 13 in bandsim and 10 of 10 in Lua were caught. One break slipped through at first (another class's sim step); its test now uses a spell the character knows.
- Two builds give the same sha256.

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
2. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
3. Run band 1 (about 2-3 minutes on 10 workers):
```bash
powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -Band 1
```
4. Play as usual. Walk or ride between fights, and visit a riding trainer if you pass one. Then log out.
5. Send `ClassIntel_band_results.txt`, `ClassIntel_levelsim\BandSim.lua` and `ClassIntelCheck.lua`.

**Reply to send:**
> 0.3.17-m3: band 1 run <ok / errors>, export <empty / steps>. E-23: <trips N, first mounted level, riding level>. Errors: <none / text>.

## Package block
- **Version:** 0.3.17-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.16-m3 (commit `878ccf2`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.17-m3.zip`, sha256 `a146ab5067f1dbddcb9c4a40181e7a8794da00ecc4314fe9e60e53075a0ede8d`

## Next
Band 2 (10-19): the talent search on one seconds-per-mob score, with movement talents included. Also the Warrior's Sunder stacks, the Hunter pet, and the Shaman's Rockbiter against Flametongue at three weapon speeds. Then the guide comparison for each spec.
