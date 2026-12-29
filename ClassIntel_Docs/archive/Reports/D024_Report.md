# D-024 report: Flame Shock and Earth Shock (0.3.13-m3)

**Status:** built and tested here; not tried in game.

## What changed
- **Flame Shock stays** in every Shaman situation, and the Shaman stays out of the fight-length model (your answer, D-024, recorded with your words).
- **Flame Shock steps** (Enhancement and Elemental) now end: "not on an enemy that casts spells (keep Earth Shock ready)".
- **Earth Shock steps** say to save it to stop each spell, because your Shocks share one wait. Elemental gets the same wording, since the shared wait is the same for every spec.
- ClassIntel can't tell in advance whether an enemy casts spells, so the steps say it in words, and nothing is picked automatically.

## Checks
- Lua tests: 386 pass on 5.1 and 5.3 (2 new). Both deliberate breaks were tried: dropping the Flame Shock caveat is caught. Dropping "keep Earth Shock ready" from the interrupt step is not, because its "Shocks share one wait" line still carries the rule.
- Two builds give the same sha256, and so does a fresh clone.

## Test steps (in game)
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On a Shaman, type `/classintel` and open How to play. The Flame Shock step should say not to use it on a caster, and the Earth Shock step should say to save it for each spell.

**Reply to send:**
> 0.3.13-m3 tested on a level <N> <spec> Shaman. Shock steps: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.3.13-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.12-m3 (commit `f9d6951`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.13-m3.zip`, sha256 `cc9eca2ce9cf6d488e498acb70d5f2260f128c72f539b6e43fcbabf9273dbe9d`
