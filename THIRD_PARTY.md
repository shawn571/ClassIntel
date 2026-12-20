# Third-party code and data

ClassIntel is MIT. Policy: ClassIntel_Docs/CODE_STANDING_ORDERS.md (Part B section 8).

## Copied (MIT)

| Source | Commit | Licence (file read) | What was copied | Where in ClassIntel |
|---|---|---|---|---|
| EmpireIntel (shawn571/EmpireIntel), same author | cfaa3eb | MIT (LICENSE) | Platform/UI.lua, UI/Theme.lua, UI/Table.lua (namespace and media path changed); Media/Icons.tga, Mark.tga, White8.tga; Tests/helpers/testlib.lua and fakeui.lua (fakeui: GameTooltip:SetSpellByID and a GetStringHeight estimate added) | ClassIntel/Platform/UI.lua, ClassIntel/UI/Theme.lua, ClassIntel/UI/Table.lua, ClassIntel/Media/, Tests/helpers/ |
| EmpireIntel, same author | cfaa3eb | MIT (LICENSE) | UI/Window.lua adapted: frame, header, tab bar, close button, footer, grip, saved geometry | ClassIntel/UI/Window.lua |
| GoldIntel (shawn571/GoldIntel), same author | b2d11ee | MIT (LICENSE) | the combat hide rule of UI/Window.lua (idea, rewritten) | ClassIntel/UI/Window.lua |

## Imported data (MIT)

| Source | Commit | Licence (file read) | What | Where |
|---|---|---|---|---|
| WoWSims Forever (github.com/wowsims/forever) | 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6 | MIT (LICENSE: "Copyright (c) 2022 wowsims team") | the order of spell names in the level 60 priority lists of the three Paladin specs (Retribution and Protection `default.apl.siml`, Holy `holy_testing.build.json`) and the three Warrior specs (`dps/apls/arms.apl.json`, `dps/apls/fury.apl.json`, `protection/apls/default.apl.json`) and the Rogue list (`rogue/dps/apls/default.apl.json`, all three specs), spell IDs named from `sim/core/spelldata/spells_auto_gen.go`; what Spearing Strike and Reckless Swings do, from `sim/warrior/talents_*.go`; what Shank, Mutilate and Death Mark do, from their spell rows, read by our own tool `tools/import_wowsims.py`; the names of two Forever spell IDs from `sim/paladin/holy/holy_test.go`. No code, no conditions; also the names of the talents, spells known, mob types and items each list tests (D-014). `tools/wowsims_scan.py` and the leveling sim prototype `tools/levelsim/levelsim.py` read the user's own checkout at run time (creature stats by level, spell rank rows, the talent tree file) and store none of it | ClassIntel/Data/Rotations.lua (generated); ClassIntel_Docs/Talent_Branches.md section 1 (generated) |

WoWSims Forever's licence notice: MIT License, Copyright (c) 2022 wowsims team. Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files, to deal in the Software without restriction, subject to including this notice; the software is provided "as is", without warranty of any kind.

## Read at run time only (optional; nothing copied)

| Add-on | Licence | Use | Without it |
|---|---|---|---|
| BiSIntel | GPL-3.0 | level 60 gear and rotation handoff (Q-02) | a text line naming BiSIntel |

## Guides (facts only, our own words, linked)

Mobalytics, Method, Warcraft Tavern, Icy Veins: no text copied. M3 (2026-12-19) uses Method's and Warcraft Tavern's WoW Forever Paladin leveling guides (Data/PaladinPlay.lua names each); Icy Veins and Mobalytics refused automated reads (HTTP 403), so nothing comes from them yet.

**Not copied:** VendorIntel (shawn571/VendorIntel, same author) is GPL-3.0. Only its What's new note's layout idea is followed by the welcome (a header, a footer with Close, the height fitted to the text); no code, text or data is taken (D-008).
