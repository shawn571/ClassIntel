local ADDON, CI = ...
-- ClassIntel / UI / Theme.lua   (M1)
-- COPIED from EmpireIntel EmpireIntel/UI/Theme.lua at commit cfaa3eb (shawn571/EmpireIntel, MIT, same author;
-- THIRD_PARTY.md). Changes: the namespace (EI -> CI) and the media path only. EI-E-nn tags are EmpireIntel's evidence.
--
-- PURPOSE
--   The window's look as data (the approved mockup, D-060): colours, sizes, the game's built-in fonts (none
--   shipped, D-060), our icon sheet's cells, the race-to-atlas map (EI-E-30), the window's default and limits
--   (Q-P2-4b-4). Pure: no game call.

CI = CI or {}

local T = {}
CI.Theme = T

local function hex(h, a)
  return { tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255,
    tonumber(string.sub(h, 5, 6), 16) / 255, a or 1 }
end
T.hex = hex

T.C = {
  bg = hex('16171b'), surface = hex('1d1e24'), border = hex('2b2d34'), line = hex('24262c'), rowLine = hex('1f2026'),
  rowHover = hex('22232a'), rowDrag = hex('26283a'), switchBg = hex('1f2026'), switchOn = hex('34364a'),
  text = hex('e6e6e9'), strong = hex('ffffff'), muted = hex('9a9ca5'), dim = hex('8a8c95'), soft = hex('b8bac2'),
  accent = hex('a5a8ff'), accentLine = hex('7b7ff0'), green = hex('a5d6a7'), doneFill = hex('5b8f6a'),
  amber = hex('e0a83a'), gold = hex('ffd24a'), gateText = hex('d9b36a'), menuBg = hex('202128'), menuBorder = hex('34363e'),
  menuHover = hex('2c2e3a'), danger = hex('f0a8a8'), editBg = hex('22232b'),
  hordeText = hex('f1b8b8'), hordeBg = hex('3a1f22'), allianceText = hex('b9cdf4'), allianceBg = hex('1f2840'),
  normalText = hex('c9d1c9'), normalBg = hex('23302a'), hardText = hex('ffd0c2'), hardBg = hex('45231a'),
  unknownText = hex('c4c6cd'), unknownBg = hex('26272d'), pvpText = hex('f1b8b8'), pvpBg = hex('3a1f22'),
}

-- the game's built-in fonts (EI-E-29: SetFont with FRIZQT__ returned true); ARIALN for the dense rows, with a
-- fallback to FRIZQT inside Platform/UI.lua if the client refuses it
T.FONTS = { title = 'Fonts\\FRIZQT__.TTF', rows = 'Fonts\\ARIALN.TTF' }
T.SIZE = { title = 13, text = 12, small = 11, tiny = 10, card = 13, cardName = 14 }

T.WINDOW = { w = 640, h = 440, minW = 520, minH = 320, maxW = 960, maxH = 820 }   -- Q-P2-4b-4; M2: wider for the header (D-083)
T.HEADER_H, T.FOOTER_H, T.ROW_H, T.CARD_H, T.PAD = 36, 30, 22, 92, 12
-- M10 (D-112): the tab bar of the Intel family (GoldIntel UI/Window.lua: TAB_W 92, TAB_H 20), the Plan tab's bar
T.TAB_W, T.TAB_H, T.SUBBAR_H = 92, 20, 30
T.TABLE_HEAD_H, T.BAR_H = 20, 4
-- profession icons for characters without a saved icon (DataStore's): the game's classic icon paths [inferred]
T.PROF_ICON = { Alchemy = 'Interface\\Icons\\Trade_Alchemy', Blacksmithing = 'Interface\\Icons\\Trade_BlackSmithing',
  Enchanting = 'Interface\\Icons\\Trade_Engraving', Engineering = 'Interface\\Icons\\Trade_Engineering',
  Leatherworking = 'Interface\\Icons\\INV_Misc_ArmorKit_17', Tailoring = 'Interface\\Icons\\Trade_Tailoring',
  Mining = 'Interface\\Icons\\Trade_Mining', Herbalism = 'Interface\\Icons\\Spell_Nature_NatureTouchGrow',
  Skinning = 'Interface\\Icons\\INV_Misc_Pelt_Wolf_01' }
T.TARGET_W = 170                                        -- M2: "Plan to: Next reward (15)" and its arrow
T.COLUMNS = { status = 22, char = 120, now = 46, pts = 28, time = 50, handle = 14 }

-- icon sheet cells (Media/Icons.tga, 128 x 64): left, right, top, bottom
local function cell(x, y, s) s = s or 16; return { x / 128, (x + s) / 128, y / 64, (y + s) / 64 } end
T.ICON = {
  route = cell(0, 0), open = cell(16, 0), progress = cell(32, 0), done = cell(48, 0), gate = cell(64, 0),
  unknown = cell(80, 0), dot = cell(96, 0), close = cell(112, 0),
  grip = cell(0, 16), handle = cell(16, 16), chevron = cell(32, 16), check = cell(48, 16),
  ring = cell(0, 32, 32), disc = cell(32, 32, 32), thinRing = cell(64, 32, 32),
}
T.ICON.gear = cell(64, 16)                              -- M10: the Options button (drawn in the shared icon style)
T.ICON.ignored = T.ICON.unknown                         -- D-063 item 4: a step of an ignored character
T.ICON.covered = T.ICON.check                           -- D-065 finding 10: reached by an earlier step
T.C.selected = hex('2a2c40')                               -- D-066: the selected row
T.STATUS_COLOR = { open = 'muted', progress = 'amber', done = 'doneFill', gate = 'muted', unknown = 'muted', ignored = 'dim', covered = 'dim' }

-- race file (UnitRace's second value) -> the atlas token (EI-E-30: Scourge is "undead"); others lower case
T.RACE_ATLAS = { Scourge = 'undead', NightElf = 'nightelf' }

--- The race icon atlas for a race file and sex (2 male, 3 female), or nil.
-- M1 (EI-E-38), M2 (EI-E-41): the client has raceicon-skyborne-male/female and no raceicon-highorder-*; Skyborne
-- use the Skyborne icon whatever their faction (the labels Windshaper / High Order stay, PlanView.RaceLabel).
T.FACTION_RACE_ATLAS = {}
T.RACE_ATLAS.Skyborne = 'skyborne'

function T.RaceAtlas(race, sex, faction)
  if type(race) ~= 'string' or race == '' then return nil end
  local byFaction = T.FACTION_RACE_ATLAS[race]
  local token
  if byFaction then token = byFaction[faction]; if not token then return nil end
  else token = T.RACE_ATLAS[race] or string.lower(race) end
  local g = (sex == 3) and 'female' or ((sex == 2) and 'male' or nil)
  if not g then return nil end
  return 'raceicon-' .. token .. '-' .. g
end

function T.ClassAtlas(class)
  if type(class) ~= 'string' or class == '' then return nil end
  return 'classicon-' .. string.lower(class)
end

T.EMBLEM = { Horde = 'HordeEmblem', Alliance = 'AllianceEmblem' }      -- EI-E-30 (D-060: the game's own)
-- D-063 item 7: the emblem is the game's faction icon file (EI-E-30: Interface\TargetingFrame\UI-PVP-<faction> loads,
-- file ids 136998 and 137000); its icon sits in the top-left of the file, so it is cropped [inferred from the
-- classic target frame]. The atlas above is the fallback only: at 20 px it drew as a red shield (the user's 0.7.0
-- screenshot).
T.EMBLEM_FILE = 'Interface\\TargetingFrame\\UI-PVP-'
T.EMBLEM_CROP = { 0, 0.625, 0, 0.625 }
-- D-066, D-070: the badge is a fixed 22 px pill. The emblem's disc is about the portrait's size (52 px): the
-- file's disc fills about 0.77 of the cropped texture (measured on the user's 0.7.2 screenshot [inferred]), so
-- the texture is 66 px for a disc of about 51 px.
T.PORTRAIT = 52
T.BADGE_H, T.BADGE_W = 22, 64
T.EMBLEM_DISC = 52
T.EMBLEM_SIZE = 66
