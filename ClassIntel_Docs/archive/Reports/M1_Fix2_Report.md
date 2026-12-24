# M1 fix 2 report - test 2 results (2026-12-19), package 0.1.2-m1

**Recorded (D-004):** E-01, E-02, E-04, E-05, E-08, E-09, E-11, E-13 pass on the Paladin (60) and the Druid (1-2); E-14 pass (Druid, 8 fights); E-10 direct on the Druid. Forever lists **no future spells** in the spellbook.

**Already fixed in 0.1.1-m1 (D-003, commit 860dc7e), not changed again:** (5) E-10 retry on GET_ITEM_INFO_RECEIVED, (6) reproducible zip, (7) `/reload` in Part A item 6 with your words. Each run saves the version that made it (`v`). If your runs say `0.1.0-m1`, they came before those fixes.

**Fixed now, each with a regression test (12 fail on the 0.1.1-m1 code, all 61 pass now on Lua 5.1 and 5.3; 6 mutations caught):**
1. **E-07 at 60 is n/a:** the cap is now Forever's 60. 0.1.1 used the client's `GetMaxPlayerLevel`, which may report a different cap; that value is now only saved, as `clientMaxLevel`.
2. **E-07 below 60:** `fallback`, source `guide` (our class table, M2). **New E-15** reads the trainer window 1.5 s after it opens, once per visit: each spell's name, rank, category (available / unavailable / used) and level required, plus the spell ID if the client offers it. The "unavailable" filter is read, never changed. Nothing is bought: `BuyTrainerService` and `SetTrainerServiceTypeFilter` fail the static test if used.
3. **Run reasons:** the most important reason wins (level up beats talents, whatever order the events come in). Each run lists every event that triggered it (`triggers`). Talent events in the 10 s after a level-up run make no run of their own.
4. **E-12 per event:** pass (seen), fail (its cause happened but it wasn't seen), n/a (no cause yet). Causes: login (SPELLS_CHANGED), level rose, spell count rose, main-hand item changed, talent points changed. For the three talent events, one seen is enough for the other two. Overall E-12 is fail if any event fails.

**Audit:** E-12 would have reported events you haven't triggered yet as failures, so they are n/a now. Everything else was checked: the E-03/E-05/E-04 fixes from 0.1.1 still hold; E-06, E-08..E-11, E-13..E-15 have no case where a correct answer counts as a failure.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. Wait for `run N saved`.
2. **Trainer:** on the Druid, open the class trainer's window. In its filter menu make sure **Unavailable** is ticked, so later spells show (ClassIntelCheck only reads that setting). Wait 2 s: chat says `run N saved`. Close the window.
3. **Level 10 talent point:** when the character reaches level 10, wait 3 s (a `level up` run). Spend 1 talent point and wait 3 s (a `talents` run). Note which tree the point went in.
4. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`.
5. Expected: E-15 `pass` with a level per spell; E-12 `PLAYER_LEVEL_UP` pass and at least one talent event pass; E-05 shows the point in its tree; E-07 `fallback` (guide) below 60.

## Reply to send
> 0.1.2-m1 tested. File attached. Trainer: <ok / problems>. Talent point in <tree>. Errors: <none / text>.

## Package block
- version: 0.1.2-m1 (ClassIntel and ClassIntelCheck)
- matches main? no: main is efeea4a; this is PR #2
- reload or restart: `/reload`
- install steps: replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- rollback: put back 0.1.1-m1 (commit 860dc7e), then `/reload`
- file: `ClassIntel_M1_v0.1.2-m1.zip`, sha256 in the chat reply
