# M2 fix 2 report: 0.2.2-m2 (D-009)

**Status:** built, tested offline, not tried in the game. PR #3, not merged. M3 and the Talent plan not started.

## Fixed (each with regression tests)
- **Spec (point 2, 5):** only the 3 display groups count, matched by skillLineID (then order); a node counts once, under its first display group; every other group ID (12835 ...) is ignored. Not exactly 3 groups: "cannot read your talents". The game's own tree names are shown. The name-prefix stopgap is gone. Key-talent tags (Data/Specs.lua): "Your talents point to: Protection, set up for tanking."
- **Probe groups:** cause not found in code. Each node now also saves `gs` ("12835,503"), `gn` and `graw`; the list is read with pairs (a 0-based list is kept); a SavedVariables round-trip test. Each group saves `skill`.
- **3a-3e:** no "later test packages" hint; unsupported class: "ClassIntel supports Paladin for now...", nothing lit; How to play / Roles / Gear have no tab, button or command until ready; "Your talents point to:"; Holy Strike, Swift Judgement, Templar's Bulwark, Light's Vigil, Oath of Light, Seal of Fury added and 10 lines corrected (source sim: WoWSims Forever's tooltip quotes, e31b083).
- **Release rules A-8 (built):** Core/Text.lua holds all UI text; Tests/test_release.lua (banned words in Text, Data and everything a Paladin and a Warrior session show; ready flags; unsupported welcome; no probe names); `build_package.py --release` (ClassIntel only; refuses a -mN version, probe names or failing release tests). Tried on a copy at version 0.2.2: passes, 21 files, ClassIntel only; a `/cicheck` line added makes it fail.
- **Probe (point 6):** race file name and ID per run; E-17 (stats base/stat/pos/neg, max health, max mana, melee crit, spell crit per school, dodge, form); a stats record per class:race:level:form outside the 12 runs; a shapeshift record with its difference from no form; target mob level, classification, max health, kind (never a player, once per kind, max 50).
- **Recorded only:** point 7 (base stats model), point 8 (Talent plan, queued in TODO.md).

## Audit
- Only K.Spec uses G.TalentGroups; the footer, My kit order and welcome use the spec and are tested.
- The release test found two hard-coded tooltip prefixes ("trainer:", "talents:"); now from Text.lua.
- Not moved: the `UNEXPECTED: ...` chat line from Platform/UI.lua (shown only when a game call fails); it passes the banned-word test.

## Checks
- 153 tests pass on Lua 5.1 and 5.3. 33 new tests fail on the 0.2.1-m2 code. 22 mutations all caught (one survivor led to a new test).
- Two builds give the same sha256; a fresh clone of the branch gives the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the Warrior: `/classintel welcome`. Expect "Your talents point to: Protection, set up for tanking." (or "(tanking)" with no key talent), "ClassIntel supports Paladin for now...", no button lit, no How to play / Roles / Gear buttons. Type `/classintel`: one tab, My kit.
3. Target 3 different mobs. If you have a Druid, shift into a form and back.
4. On a Paladin: `/classintel welcome` (My kit lit), then hover Judgement and any of Holy Strike, Seal of Fury, Templar's Bulwark, Light's Vigil, Oath of Light, Swift Judgement you have: does our line agree with the game's tooltip?
5. Type `/cicheck` on each character, then `/reload`, and send `ClassIntelCheck.lua` plus screenshots of the welcome and My kit.
6. Tell me which E-16 field was empty in 0.2.1-m2: `groups` on every node, or only on nodes with 0 points?

## Reply to send
> 0.2.2-m2 tested. File attached. Warrior welcome: <..>. Paladin welcome: <..>. Paladin lines vs tooltips: <ok / list>. E-16 empty field was: <..>. Errors: <none / text>.

## Package block
- **Version:** 0.2.2-m2 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `ef01ee4` (M1); this is PR #3
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.2.1-m2 (commit `f3113d8`), then `/reload`
- **File:** `ClassIntel_M2_v0.2.2-m2.zip`, sha256 `c998b742c9338711f9529e3436f076acba15cc468acc03425689b404471fec08`
