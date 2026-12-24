# D-039 report: text review, release 0.3.25

PR #4, not merged.

## Rules
- A-8(f) is replaced by a text review, recorded in the standing orders and Decisions.md with your words.
  - `/cicheck` (or `/cicheck review`) saves every ready page's text for the character's class to `ClassIntelCheckDB.review[CLASS]`: Home, every line of My kit with each line's source, How to play once per situation, and the footer.
  - The window is put back as it was. It only runs out of combat, and saves no names or GUIDs.
  - The reader is `ClassIntel/UI/Review.lua`, called by the probe. The release zip holds the reader but not the probe, so nothing in a release calls it.
- The D-033 "1.60.2 goes live" condition is dropped.

## Release
- **Version 0.3.25:** the tested 0.3.24-m3 plus the review reader.
- **What changed from 0.3.24-m3 (byte diff):**
  - added `ClassIntel/UI/Review.lua`;
  - version lines in both TOCs, `Platform.lua` and `Util.lua`;
  - `ClassIntelCheck/Run.lua`, test package only.
- **Release zip:** `dist/ClassIntel_v0.3.25.zip`, sha256 `aa696a9d25011538b0d7db86cd2bd3907bf28b1ca313de4b078b5983e075edb7`.
  - It holds ClassIntel only. `--release --check` passes: no probe names, the release tests pass, every shown page is ready, and two builds give the same sha256.
- **Test package:** `dist/ClassIntel_pkg_v0.3.25.zip`, sha256 `cffaf51126abaccadbdc2d752890bbf377a4a68506df0d0587374744a6b1044b`.
- **Release texts in `ClassIntel_Docs/Release/`:**
  - `CHANGELOG_0.3.25.md`
  - `CURSEFORGE_DESCRIPTION.md`, with the Discord link and no version history
  - `DISCORD_0.3.25.md`

  None of them mentions reload or restart.
- Nothing important is missing. Roles and Gear stay hidden and are listed under known issues.

## Checks
- Lua 5.1 and 5.3: 453 passed, including 7 new review tests.
- Python: every suite passes (import, build, fightlen, levelsim, learn_wiki, d030, d034, d035, d036, fitstats, bandsim, band2). Both generators match the pin.
- `test_d035` assumed every test package is named `_M3_`; it now names the zip the way the build does, so a version without `-mN` gets `_pkg_`.
