# M1 fix 3: 0.1.3-m1 (D-006)

**Fixed (each with a regression test that fails on 0.1.2-m1):**
1. Only 80 trainer rows stored: the probe's own guard (`MAX_SERVICES = 80`). Now 1000; every row stored, headers flagged `header`; `complete` / `truncated` say whether the list was whole.
2. Filters read only at TRAINER_SHOW: now read at every read, with `read.trigger` and `read.at`. TRAINER_UPDATE while open reads E-15 again after 0.5 s; earlier reads kept in `reads` (up to 20).
3. Fields (queued from D-005): `name`, `type`, `icon` (icon file ID), `level`, `spell`, `rank` (or `no rank`), `raw` (first 6 returns). A static test bans the word "category" in the probe.

**Audit of E-15:** an empty list at the first read (window slow to fill) now still gets the re-read; a row whose call raises is stored with its error; filter value 1 counts as on, nil as off, the raw value kept; E-01 also flags a cut list.

**Checks:** 71 tests pass on Lua 5.1 and 5.3; 10 new tests fail on 0.1.2-m1; 5 of 5 mutations caught; two builds give the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Open a class trainer. In its filter menu tick **Available**, **Unavailable** and **Already known**. Wait 2 seconds.
3. While it is open, untick and tick **Already known** once, and wait 2 seconds. Close the window.
4. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`.

## Reply to send
> 0.1.3-m1 tested. File attached. Trainer count / stored: <..>. Already known read as on: <yes / no>. Errors: <none / text>.

## Package block
- **Version:** 0.1.3-m1 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `efeea4a`; this is PR #2
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.1.2-m1 (commit `bb3aab5`), then `/reload`
- **File:** `ClassIntel_M1_v0.1.3-m1.zip`, sha256 `66e54fb680fae36509ed69717e2353dcecfd11fcead19f4d6c0a630fbad7f966`
