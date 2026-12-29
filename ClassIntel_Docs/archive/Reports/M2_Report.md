# M2: My kit and the first-run welcome (Paladin), 0.2.0-m2

**Done:** M1 merged (`ef01ee4`); your 0.1.3-m1 results and approval recorded as D-007.
- **My kit:** class abilities from the spellbook (proven calls, E-01), passives and General left out, grouped by role (spec's role first), one plain line each with its source; hover shows the game tooltip, our line, the source and glossary words; role filter; at most 7 rows, mouse wheel for more; NEW since last session.
- **Spec:** points per talent group (E-05 path), group names from `GetGroupDisplayInfoByTreeID` [inherited]; states: below 10, no points, found, split, unreadable.
- **Coming soon:** from your class trainer (game). Every read of a visit is combined by service type and spell ID (your finding 2) and saved on close; known spells and "used" rows (level 0, finding 1) are left out; profession trainers ignored.
- **Welcome:** at login (not after `/reload`), never in combat; class, level, spec, My kit lit; "Don't show this again"; `/classintel welcome`.
- **Checks:** 111 tests pass on Lua 5.1 and 5.3 (40 new); 15 of 15 mutations caught (one survived at first: a passive in the class line; test added); two builds give the same sha256.

**Changed within scope (D-007):** "Coming soon" has no class-table fallback yet: our table has no proven Forever levels, so the page says "visit your class trainer once". Your finding 3 kept both choices of the template, so it is open; ClassIntel works either way.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Log out and in on a Paladin. About 3 seconds later the welcome should show your class, level and spec. Type `/reload`: it should not show again.
3. Click **My kit**. Check: the footer names your spec and level; abilities are under the right headings; hover 3 of them; scroll with the mouse wheel; click a role button.
4. Visit your class trainer, tick **Unavailable** in its filter, close it. My kit should now show "Ready to learn" and "Coming soon".
5. Note any ability under **Other** that should be elsewhere, and any line that disagrees with the game's tooltip.
6. Tick "Don't show this again", log out and in: no welcome. `/classintel welcome` shows it.
7. If you can: a Paladin below level 10, and fight a mob with the welcome open (it hides, then comes back).

## Reply to send
> 0.2.0-m2 tested on <level/spec>. Welcome: <ok / problems>. My kit: <ok / problems>. Under Other: <list>. Coming soon: <ok / problems>. Filters (D-007 finding 3): <I unticked them / the game did>. Errors: <none / text>.

## Package block
- **Version:** 0.2.0-m2 (ClassIntel; ClassIntelCheck unchanged apart from its version)
- **Matches main?** No: main is `ef01ee4` (M1); this is the M2 PR
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.1.3-m1 (main `ef01ee4`), then `/reload`
- **File:** `ClassIntel_M2_v0.2.0-m2.zip`, sha256 `c0b6d61583ca61003f0a7a2da185b71f24584197f8eac182c8b02f43281e3c4e`
