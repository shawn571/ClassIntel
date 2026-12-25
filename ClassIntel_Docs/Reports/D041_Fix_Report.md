# D-041 fix report: 0.3.26 (test package)
- **Commits:** `b66434e` (fixes), `6d19996` (reports). PR #4, not merged.
- **Fixes**, each with its test in Tests/test_ideal.lua or test_kit.lua:
  1. Step text names only spells the player has. Every spell or talent name in a step's text is checked. A short form from Data/StepTexts.lua is used if one fits; otherwise the step is hidden. The audit ran every class and spec at 60 with each spell taken away: no step names a missing spell, apart from a step's optional names (debuffs and stances).
  2. Ferocious Bite: not the ID filter. Its Forever first level is 32 (Forever pages); WoWSims has a rank row at 24. The ideal note read the rank row, while Ready now used the pages. Both now use one level function.
  3. A spell a shown step uses is never "left out".
  4. Coming soon: ClassIntel's list fills it before a visit, and after one when the trainer showed nothing to come (Psychic Scream at 14).
  5. No wand: wand steps are left out. The Warlock's step reads "Once your damage over time spells are on: Shadow Bolt to finish the enemy."
  6. Rows from ClassIntel's list are labelled ClassIntel. Audit: the My kit footer missed trainer row sources; fixed.
- **Ruling:** a Druid with tanking talents opens Dungeon trash and Dungeon boss in Bear Form, and a pick on the toggle holds.
- **Audit find:** the test loop over situations used the wrong call, so it only checked Questing. It's fixed, and a test now asserts the situation.
- **Checks:**
  - Lua 464/464 on 5.1 and 5.3; every Python suite; check_docs; both importer --check runs; release --check.
  - 9 of 9 deliberate breaks caught.
  - Two builds give the same sha256.
- **Diff vs 0.3.25:** +Data/StepTexts.lua. Changed: both TOCs, Core/Ideal, Play, Text, Trainer, Platform, UI/KitPage, PlayPage, Window, ClassIntelCheck/Util (version only).

## Test steps (live and PTR)
1. Install: replace both folders in `_forever_\Interface\AddOns\` (and in `_classic_beta_\Interface\AddOns\` for the PTR), then `/reload`.
2. On Druid, Rogue, Mage and Priest, type `/cicheck review`, then log out.
3. Check, in the review text:
   - **Druid 24:** no Dash or Ravage in the Prowl step. Ferocious Bite: no "available now" note before 32.
   - **Rogue 21:** "Gouge" without Cheap Shot; no Vanish step.
   - **Mage 13:** no Ice Lance. With no wand: the note, and no "wand" in Questing.
   - **Priest 13:** Dungeon trash does not list Shadow Word: Pain as left out. Coming soon shows Psychic Scream at 14.
   - **Rows from ClassIntel's list:** labelled ClassIntel.
4. A Druid with Thick Hide, in Dungeon trash: the page opens in Bear Form.

## Reply to send
> 0.3.26 tested on live and PTR. Review text attached. Druid: <..>. Rogue: <..>. Mage: <..>. Priest: <..>. Bear open: <..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.26 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders on live and the PTR, then `/reload`
- **Rollback:** the 0.3.25 test package (`cffaf511…`), then `/reload`
- **File:** `ClassIntel_pkg_v0.3.26.zip`, sha256 `aa981dd17ab0e696b94b2442793afe7a48b6faff82e0522b6cafac858e6e197b`

## Also written
- `D041_Situations.md`: audit and proposed steps. **Your approval** is needed.
- `D042_PetSkills_Plan.md`: design only.
