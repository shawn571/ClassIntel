# D-043 report: 0.3.28 (test package; the 0.3.27 text review fixes)
- **PR #4**, not merged. Main `345b552`.
- **Fixes**, each with a regression test (Tests/test_ideal.lua, test_kit.lua):
  1. **Ferocious Bite:** its level is 24, from the game's own spell row (1328618), not the Forever page's 32. This was the only page override in all nine classes.
     - Root cause, fixed in the generator: `tools/import_learn.py` no longer writes page levels. It only prints a page-and-game disagreement ("DRUID Ferocious Bite: pages 32, game 24 (game kept)").
     - The trainer lists and the ideal note read one level. Test: Druid 24 and 27 have it in Ready now at 24, and the note, if it names it, says "available now"; a Druid 23 doesn't.
  2. **Soulstone:** the name check now reads what a Create, Conjure or Summon spell makes, plural included ("Soulstone", "Healthstones", "Voidwalker"), as naming that spell.
     - A Warlock 16 gets "Before a dungeon: Healthstones for the group." and no Soulstone line; at 18 the Soulstone line shows.
     - The audit also found possessives ("Fire Nova's" wasn't matched), now fixed, and the Imp-only Warlock's demon step, which now has a short form without the Voidwalker.
  3. **Clearcasting:** a proc named in a step now needs the spell that gives it: Clearcasting → Omen of Clarity, and Shadow Trance → Nightfall (`CI.Data.NAME_FORMS`).
  4. **Mend Pet twice:** the old Hunter step is gone, so one step remains. A new test finds a spell leading two shown steps in any class, spec and situation at 20, 40 and 60. It found five more repeats, now removed:
     - Protection Warrior Thunder Clap in trash;
     - Frost Mage Blizzard (its risk moved into the Blizzard step);
     - Priest Shield and Pain on a tough enemy;
     - Shaman Searing Totem and Earthbind (only Frost Shock kept);
     - Shaman Fire Nova.

     Steps before the pull, to open, or between fights don't count as repeats.
  5. **"own":** the screen already showed ClassIntel, but the review text printed the raw key. The review now prints the on-screen label, for kit rows too.
     - The footer bug was real: clicking a situation redrew the steps but not the Sources footer. Each page now updates its footer at the end of its own drawing (`W.RefreshSources`).
  6. **"Clears slows":** dropped. No Forever data has the effect: leaving a form has no spell row, and WoWSims Forever has none. The form-heal step is no longer offered to Restoration, where it repeated Healing Touch.
- **Also from the D-041 checks:** a new test checks that situation steps never push rotation steps out (the 7-step rule had lost its guard).
- **Checks:**
  - Lua 480/480 on 5.1 and 5.3; every Python suite; check_docs; both importer --check runs; release --check. Two builds give the same sha256.
  - 28 of 28 deliberate breaks caught (10 new and 18 earlier). One new break slipped through at first (the old Mend Pet step hides at 60 behind the 7-step limit); the repeat check now runs at 20 and 40 too.
- **Expected values changed:** the D-041 "Ferocious Bite at 32" test is now "at 24" (your ruling); the old page-level test is replaced by "no page-level override in any class"; known-answer situations for Priest and Shaman (repeats removed).

## Test steps (live: Druid and Warlock)
1. Update your local copy of the branch, in your ClassIntel folder:
   ```bash
   git fetch origin claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git checkout claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git pull
   ```
2. Replace both folders in `_forever_\Interface\AddOns\` (and `_classic_beta_` if you want), then type `/reload`.
3. On the Druid and the Warlock, type `/cicheck review`, then log out.
4. Check:
   - **Druid:** Ferocious Bite is at 24 (Ready now or known); no Clearcasting step without Omen of Clarity; no "clears slows".
   - **Warlock 16:** no Soulstone in Dungeon trash or boss; "Healthstones for the group" shows.
   - **Hunter, if handy:** one Mend Pet in Tough enemy.
   - **Priest, if handy:** Renew reads ClassIntel, and the footer lists ClassIntel.

## Reply to send
> 0.3.28 tested on live. Review text attached. Druid: <..>. Warlock: <..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.28 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders, then `/reload`
- **Rollback:** the 0.3.27 test package (`f76b2366…`), then `/reload`
- **File:** `ClassIntel_pkg_v0.3.28.zip`, sha256 `5182a7c7f8dc4e62ff5b8a57a36135fad8ddc07f6f8f552cdec6f226c1e035b9`
