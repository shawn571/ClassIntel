# M2 fix 4 report: 0.2.4-m2 (D-012)

Test package. Not merged; M3 not started; 0.2.3-alpha1 not cut (D-012).

## Fixed
1. **Mob probe (secret values).** Every target value goes through `NS.plain`: `issecretvalue`, then `canaccessvalue`, then "can it become a string". A secret is saved as `"secret"`, and `mobs[n].secret` names the field and how it was found. The whole record runs under one pcall, so `errors` and `lastError` always agree. `NS.raw`, `NS.orNA` and E-17 never save a secret. Whether the two calls exist on Forever is recorded in `discover.globals` and `mobLog.secretAPI` (not proven yet). API fact: enemy health is secret, and ClassIntel never uses unit health.
2. **E-16 line.** Likely cause: at login the talent config isn't ready, E-16 stopped early, and the line printed only on a pass. Now a line prints after every run, after "run N saved", with the count or the reason. If the groups weren't read, E-16 is read again into the same run every 5 s, at most 3 times.
3. **Ready now.** Only spells the trainer marked *available* show, plus an *unavailable* one whose level was above the visit's level and is now reached. A talent spell at or below the visit's level is never shown. One row per spell: the highest rank for Ready now, the next rank for Coming soon (the next 5). Each visit saves the spec; after a spec switch, Ready now says to visit again. My kit and Home redraw by themselves.
4. **Row count.** When the rest fits in the list plus the 16 px kept for "more below", every row shows. The list now runs down to the footer.

## UX
- **My kit:** a gold TRAINER section at the top (under All), with "Ready now" and "Coming soon" rows: icon, name (rank), level, source game. Hover shows the game tooltip.
- **Home:** a gold line under the spec ("2 new spells waiting at your trainer", the next spell, or "visit your trainer"). Clicking it opens My kit at TRAINER. All strings are in Text.lua, under the banned-word tests.

## Checks
- 180 tests pass on Lua 5.1 and 5.3; 19 fail on the 0.2.3-m2 code.
- All 18 deliberate breaks were caught.
- `--check` gives the same sha256, and so does a fresh clone.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Watch chat after `run N saved`. Note the E-16 line: a count, or "not read" followed by a count about 5 s later.
3. Target 3 mobs. Chat should say `mob 1 saved ... secret: maxHealth` (or with no secret part).
4. Paladin 60: `/classintel`. Home should show a gold trainer line. Click it: My kit opens at TRAINER. Visit the trainer with **Available** and **Unavailable** ticked, then close it. Ready now should show no Holy Shield or Holy Shock, and each spell once.
5. Dual spec: switch spec with the window open on My kit. Ready now should say to visit your trainer again, and the Home line should change too. Visit the trainer, then switch back.
6. Warrior 13: open My kit. There should be no "more below: 1" with room for that row. Resize the window a few times.
7. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`, any errors, and a screenshot of My kit's TRAINER and of Home.

## Reply to send
> 0.2.4-m2 tested. File attached. E-16 chat: <count / not read then count>. Mob lines: <..>. Trainer section: <ok / problems>. Spec switch: <ok / problems>. Row count: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.2.4-m2 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `ef01ee4` (M1); this is PR #3
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.2.3-m2 (commit `6c51635`), then `/reload`
- **File:** `ClassIntel_M2_v0.2.4-m2.zip`, sha256 `d6b2c6509e333b89bf7adb9294da563a72dee1a01ca30bf9cd6022daae5ef4ac`
