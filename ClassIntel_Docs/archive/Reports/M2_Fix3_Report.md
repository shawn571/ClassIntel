# M2 fix 3 report: 0.2.3-m2 (D-011)

**Status:** built, tested offline, not tried in the game. PR #3, not merged. M3 not started. 0.2.3-alpha1 not cut (waits for your test and the A-8(f) review; a dry run with --release passes).

## Fixed (each with regression tests)
1. **Ranks:** one row per ability, at the highest known rank; the tooltip title says "Name (Rank N)". "NEW" for a new ability, "NEW RANK" for a new rank of one.
2. **Overflow:** every page line wraps at the page width. A test checks every visible text on Home and My kit, for a Paladin and a Warrior, at 640x440 and 520x320.
3. **Cut lines:** the full line shows in the row, which grows to fit it.
4. **List height:** the list fills the space between the role buttons and Coming soon, and grows with the window. On a narrow window the role buttons wrap onto a second row.
5. **Tooltips:** role, All, Coming soon and spec tooltips open below the button.
6. **Unsupported class:** the hover line is said once at the top and row lines are empty. The footer lists only the sources the page shows (Home: "game").
- **Home:** the first tab, and where `/classintel` always opens. It shows class, level, what your talents point to, "What's here:" and a button with a plain line for each ready page. The welcome is now Home's first-run version: a welcome line plus "Don't show this again", shown at a session's first login until ticked. `/classintel welcome` opens it.
- **Probe (b):** E-05 reads `groupIDs[1]` by index and gets values, and ClassIntel's spec reads the groups in game, so the field is right but the probe's copy loop wasn't. It now reads by index and saves the list under `groupIDs`. It also saves every field name of the first 3 nodes with points (`nodeFields`), and after each run chat says "E-16: N of M talent nodes have groupIDs saved".
- **Probe (a):** I couldn't find the cause in the code. Now every target event goes into `mobLog`, and the first 3 saves print "mob N saved (level L, ...)" in chat.
- **Probe (c):** stats records are keyed class:race:level:spec <name>:cfg<config>:form<n>. Each record also saves the aura or stance by spell ID and name.
- **Audit:** a failed game call stored its error text as a value (for example, a mob's classification). Now it stores nothing; this was found by a new test. D-007 finding 3 is recorded, with nothing to change.

## Checks
- 166 tests pass on Lua 5.1 and 5.3. 42 of them fail on the 0.2.2-alpha1 code. All 17 deliberate breaks I made in the code were caught.
- Two builds and a fresh clone of the branch give the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Check that chat says `E-16: N of M talent nodes have groupIDs saved` (N should equal M).
3. Target 3 mobs. Chat should say `mob 1 saved ...` up to `mob 3 saved ...`.
4. Paladin: type `/classintel`; it should open on Home. Click My kit: one Consecration row, no "…", and the list reaches down to Coming soon. Hover a role button: the tooltip appears below it. Resize the window smaller and larger.
5. Paladin with dual spec: switch spec, then type `/cicheck`.
6. Warrior: type `/classintel`, then My kit. The intro line should wrap, rows have no line, and the footer says "Sources: game".
7. Log out and back in on a character without the tick: Home should open with the welcome line. `/classintel welcome` opens it too.
8. A-8(f): one screenshot each of Home and My kit, on the Paladin and on the Warrior.
9. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua` and the screenshots.

## Reply to send
> 0.2.3-m2 tested. File and 4 screenshots attached. E-16 chat: <N of M>. Mob lines: <ok / none>. Home: <ok / problems>. My kit: <ok / problems>. Errors: <none / text>. A-8(f): <approved / changes>.

## Package block
- **Version:** 0.2.3-m2 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `ef01ee4` (M1); this is PR #3
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.2.2-m2 (commit `9f83c04`) or the 0.2.2-alpha1 zip, then `/reload`
- **File:** `ClassIntel_M2_v0.2.3-m2.zip`, sha256 `346e28e4f7e512b81f5e78a3d3096de83a0de6cac6025d330c01f7e27cfe0179`
