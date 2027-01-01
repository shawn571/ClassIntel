local ADDON, CI = ...
-- ClassIntel / Data / PetTeachers.lua                                                      (D-042)
--
-- PURPOSE
--   Which wild beasts teach each pet ability rank, per side. Our own rows: facts looked up on Forever pages
--   (Petopia, Wowhead, ConquestCapped), never copied; each row says when and how it was checked.
--   ABILITIES: the rank ladders, pet level per rank and spell ID (WoWSims Forever sim/hunter at the pin, MIT;
--   Cower: spelldata 1742..16697, ConquestCapped Forever says every family learns it from wild beasts).
--   Rows come in batches from the owner's reviewer (Reports/D042_Teacher_Rows_Needed.md). Empty until then:
--   nothing in the add-on reads this table yet (no display until the rows are in and checked).
--
-- ROW  { ability, rank, side = 'Alliance'|'Horde'|'both', beast, level = { lo, hi }, zone,
--        rare = bool, elite = bool, quest = bool, checked = 'YYYY-MM-DD', how = '<page or in game>', npc = id or nil }
--   npc is optional (E-26 or in game fills it later). Rows with rare, elite or quest true are kept as facts but never
--   suggested (D-042 rule).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.PET_TEACH = {
  ABILITIES = {
    Bite = { ranks = { 1, 8, 16, 24, 32, 40, 48, 56 }, ids = { 17253, 17255, 17256, 17257, 17258, 17259, 17260, 17261 } },
    Claw = { ranks = { 1, 8, 16, 24, 32, 40, 48, 56 }, ids = { 16827, 16828, 16829, 16830, 16831, 16832, 3010, 3009 } },
    Cower = { ranks = { 5, 15, 25, 35, 45, 55 }, ids = { 1742, 1753, 1754, 1755, 1756, 16697 } },
    Dash = { ranks = { 30, 40, 50 }, ids = { 23099, 23109, 23110 } },
    Dive = { ranks = { 30, 40, 50 }, ids = { 23145, 23147, 23148 } },
    Swipe = { ranks = { 12, 24, 36, 48, 60 }, ids = { 1264494, 1264497, 1264498, 1264501, 1264502 } },
    Prowl = { ranks = { 30, 40, 50 }, ids = { 24450, 24452, 24453 } },
    ['Savage Rend'] = { ranks = { 12, 24, 36, 48, 60 }, ids = { 1265065, 1265066, 1265067, 1265068, 1265069 } },
  },
  ROWS = {},
}
