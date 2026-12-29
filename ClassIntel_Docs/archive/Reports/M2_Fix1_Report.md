# M2 fix 1: 0.2.1-m2 (D-008)

**Fixed (each with a regression test that fails on 0.2.0-m2; 9 new + 3 probe tests):**
1. **Spec:** only talent groups named like one of the class's three specs count (Data/Specs.lua, all 9 classes). A node counts for a spec when any of its groupIDs is that spec's group, once per node. No "group N" is ever shown; with no group named like a spec it says it cannot read your talents. Your Warrior's case (28 groups, a node with groupIDs {24, Protection}) now gives "Arms 0, Fury 0, Protection 4": Protection (tanking).
2. **Welcome window:** cause: it never ran the fill check that the main window runs, so opened first it had no background. Now it uses the main window's chrome (border, background, header with title and close, header line), drag, Escape, and a footer with the tick box and a Close button. GoldIntel and EmpireIntel have no What's new window; VendorIntel's is GPL-3.0 with a Blizzard scroll template, so only its layout is followed, no code.
3. **Layout:** every line wraps at the window's width and is measured; each sits below the one before; the window grows to fit (200 to 640 px).
- **Probe E-16:** every group (ID, name, order, raw), every node's full groupIDs, points per group counted by any group and by the first group, and GetGroupCurrencyInfo raw.

**Audit:** TalentGroups is read only by the spec reader; the footer, the My kit order, the welcome and the change check use it (tested). The role filter and NEW marks don't use talents. Also found: Coming soon lines didn't wrap; they do now. Ability lines in My kit rows stay one line (full text in the tooltip).

**Checks:** 122 tests pass on Lua 5.1 and 5.3; 14 mutations caught (one got through at first: the frame height; test fixed); two builds give the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the level 13 Warrior: type `/classintel welcome`. Check that it shows "Protection (tanking)", has a background and title bar, its text wraps, the Close button works, and Escape closes it. Drag it.
3. Type `/cicheck`, wait 5 seconds, then `/reload`.
4. On a Paladin with talent points: `/classintel welcome`, check the spec, then `/cicheck` and `/reload`.
5. Send `ClassIntelCheck.lua` (it holds E-16 for both characters) and your talent points per tree for each.

## Reply to send
> 0.2.1-m2 tested. File attached. Warrior: <points per tree>, welcome says <..>. Paladin: <points per tree>, welcome says <..>. Window: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.2.1-m2 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `ef01ee4` (M1); this is PR #3
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.2.0-m2 (commit `8dc7ffb`), then `/reload`
- **File:** `ClassIntel_M2_v0.2.1-m2.zip`, sha256 `c6cb8c8193c81b1fa881b9f82c4f361088b585ac207e478e45f0313b166f18fa`
