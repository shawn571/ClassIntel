# D-049 report: 1.0.4 test package (probe E-28 macros, Subtlety builder fix)
- **Contents:** 1.0.3 (already installed, E-27) + the items below. Your 1.0.3 E-27 tests stay valid: E-27 is unchanged in 1.0.4.
- **Subtlety fix (a, b):** with Hemorrhage (30), Subtlety's Sinister Strike and Backstab builder steps end; Hemorrhage is its only builder. Under 30 a first line says "Subtlety plays like Combat until Hemorrhage (30)." (labelled your rule).
- **Audit (c):** the dump of every class and spec at levels 30, 40 and 60 found one more case: Assassination with Mutilate still showed "Sinister Strike to build". Mutilate needs a dagger in each hand, so that step now reads "Without a dagger in each hand: Sinister Strike to build combo points." No other class has a talent builder next to a base builder (Druid Claw and Shred depend on where you stand).
- **Probe E-28** (ClassIntelCheck only):
  - every run, read only: which macro calls exist, how many account and character macros you have, the limits, free slots. No macro text is read.
  - `/cicheck macro`, out of combat: makes one character macro named CICHECK (`#showtooltip` only), reads it back, picks it up and clears the cursor, deletes it, and checks it's gone. It does nothing if a macro named CICHECK exists or your character list is full, and says so. If the delete fails it tells you to delete CICHECK in /macro. A call the game blocks shows as "blocked".
  - Saved: `runs[n].macros` and `macroTest` (each step's result).
- **Spec picker:** plan in `D049_SpecPicker_Plan.md`, no code (2 questions).
- **Checks:** Lua 523/523 on 5.1 and 5.3; Python suites; check_docs; release check. 10 of 10 deliberate breaks caught. Two builds give the same sha256.

## Test steps (live, one character for the macro test)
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
2. Replace both folders in `_forever_\Interface\AddOns\` (and `_classic_beta_`), then type `/reload`.
3. On one character, out of combat: `/cicheck macro`. Read the chat line (pass, not run, blocked or fail). Open /macro and check no CICHECK is left.
4. On a Subtlety Rogue (under 30 and, if you have one, 30+), open How to play.
5. Log out, and say "logged out, check".

## Reply to send
> 1.0.4: macro test on <class level>: <chat line>. CICHECK left in /macro: <no / yes>. Subtlety: <ok / problems>. Errors: <none / text>. Logged out, check.

## Package block
- **Version:** 1.0.4 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `20739d1` (1.0.0); this is PR #5 (1.0.1 to 1.0.4)
- **Reload or restart:** `/reload`
- **Install:** replace both folders, then `/reload`
- **Rollback:** 1.0.3 (`ClassIntel_pkg_v1.0.3.zip`, `86678286…`), then `/reload`
- **File:** `ClassIntel_pkg_v1.0.4.zip`, sha256 `c14d307690a71b75055f947ff05b3ff082c79ccff87223a8df6c23a1e7f95371`
