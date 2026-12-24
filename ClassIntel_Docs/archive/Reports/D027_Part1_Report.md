# D-027 part 1 (0.3.16-m3): talent build per fight, bounded and measured

## Built
- E-19 counts each fight, rest and death under the talent build it was fought with: `byBuild[level][id]`, with `builds[id] = { s = "nodeID:rank,...", band }`. Node IDs and ranks only, no names.
- The build is read on login, on a talent event and on level up, out of combat. A fight's start and end make **no** talent calls (tested).
- Below level 10 the build is `none`. The level bands match `bandsim.py` (1–9, 10–19, … 50–60).
- **Bounded:** at most 8 builds per class and band; a new build drops the one used longest ago, with its rows (tested). Fixed counters per level; the recent-fights log is capped at 30, and spells cast at 60 IDs per level (tested).
- **Cost** (a test client, not the game): about **0.05 ms a fight**. 3,000 more fights at one level and build add **nothing** to the saved data. A test fails above 2 ms, or if the data grows.
- Policy: the Talent_Validation_Phase0.md line now holds your checked summary of Blizzard's 8 rules and the link. WoW Forever's own terms and Blizzard's privacy terms stay open before any public opt-in. The community upload stays design only.

## Checks
- Lua 393 pass on 5.1 and 5.3. Python suites pass; two builds give the same sha256.
- Deliberate breaks: 8 in the new code, all caught. One (a rest cut short by the next pull) slipped through at first and now has its own test.

## Next
- Part 2: the band 2 model (10–19) and the comparison steps, without waiting for your test.

## What you do
1. Update your copy of the branch:
   - `git fetch origin claude/eloquent-pasteur-ijq1le`
   - `git checkout claude/eloquent-pasteur-ijq1le`
   - `git pull`
2. Replace both folders in `_forever_\Interface\AddOns\` with the zip's, then type `/reload`.
3. On a character of level 10+, fight 3 mobs, spend or reset one talent point, then fight 3 more.
4. Log out and send `ClassIntelCheck.lua`. Expect two builds under that level in `byBuild`.

Reply to send:
> 0.3.16-m3 tested. Builds seen: <n>. File attached. Errors: <none / text>.

## Package block
- **Version:** 0.3.16-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.15-m3 (commit `e369f90`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.16-m3.zip`, sha256 `7266b0da1c20ebf901e22d0459087af2ecee65a72f074278d2c423e546c9e5d1`
