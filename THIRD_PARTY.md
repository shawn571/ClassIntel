# Third-party code and data

ClassIntel is MIT. Policy: ClassIntel_Docs/CODE_STANDING_ORDERS.md (Part B section 8).

## Copied (MIT)

| Source | Commit | Licence (file read) | What was copied | Where in ClassIntel |
|---|---|---|---|---|
| EmpireIntel (shawn571/EmpireIntel), same author | cfaa3eb | MIT (LICENSE) | Platform/UI.lua, UI/Theme.lua, UI/Table.lua (namespace and media path changed); Media/Icons.tga, Mark.tga, White8.tga; Tests/helpers/testlib.lua and fakeui.lua (fakeui: GameTooltip:SetSpellByID and a GetStringHeight estimate added) | ClassIntel/Platform/UI.lua, ClassIntel/UI/Theme.lua, ClassIntel/UI/Table.lua, ClassIntel/Media/, Tests/helpers/ |
| EmpireIntel, same author | cfaa3eb | MIT (LICENSE) | UI/Window.lua adapted: frame, header, tab bar, close button, footer, grip, saved geometry | ClassIntel/UI/Window.lua |
| GoldIntel (shawn571/GoldIntel), same author | b2d11ee | MIT (LICENSE) | the combat hide rule of UI/Window.lua (idea, rewritten) | ClassIntel/UI/Window.lua |

## Planned

| Source | Licence | What | Where |
|---|---|---|---|
| WoWSims Forever (github.com/wowsims/forever) | MIT | Level 60 rotation data (spell IDs and order) per spec, imported by our own tool | ClassIntel data files (M3) |

## Read at run time only (optional; nothing copied)

| Add-on | Licence | Use | Without it |
|---|---|---|---|
| BiSIntel | GPL-3.0 | level 60 gear and rotation handoff (Q-02) | a text line naming BiSIntel |

## Guides (facts only, our own words, linked)

Mobalytics, Method, Warcraft Tavern, Icy Veins: no text copied.

**Not copied:** VendorIntel (shawn571/VendorIntel, same author) is GPL-3.0. Only its What's new note's layout idea is followed by the welcome (a header, a footer with Close, the height fitted to the text); no code, text or data is taken (D-008).
