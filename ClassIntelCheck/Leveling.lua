local ADDON, NS = ...
-- ClassIntelCheck / Leveling.lua                                         (E-19 D-018; E-20 D-019)
--
-- PURPOSE
--   E-19, the leveling log, to calibrate the leveling sim's mob damage (D-017, D-018): each fight's length (combat
--   start to end), the experience it gave (a kill that gave experience), the rest after it (until health and
--   mana are full, or cut short by the next fight) and deaths, per level, plus the last LOG_MAX fights. Only the
--   player's own values; a secret value is saved as 'secret' and never used (D-012). No names, no GUIDs.
--   E-20, D-019's data against the game: for the talents that pick a step variant, the game's tier (its row:
--   the order of the node's posY among the nodes of its group) and max ranks against Data/Learn.lua's; and the
--   trainer's level (the saved E-15 visit) against Data/Learn.lua's learn level for the spells in LEARN_LEVELS.
--   The expected values are copied here (the probe loads no ClassIntel file); Tests/test_check.lua fails when
--   they differ from Data/Learn.lua.

NS = NS or {}
local Lv = {}
NS.Leveling = Lv
Lv.LOG_MAX = 30

local function now() return NS.plain(NS.val('GetTime')) end
local function num(v) v = NS.plain(v); return type(v) == 'number' and v or nil end

local function db()
  local d = NS.env.ClassIntelCheckDB
  if type(d) ~= 'table' then return nil end
  if type(d.leveling) ~= 'table' or d.leveling.version ~= NS.VERSION then
    d.leveling = { version = NS.VERSION, byLevel = {}, recent = {}, secret = {} }
  end
  return d.leveling
end

local function lvRow(L, level)
  local k = tostring(level or '?')
  local r = L.byLevel[k]
  if not r then r = { fights = 0, xpFights = 0, fightSec = 0, rests = 0, restSec = 0, restsCut = 0, deaths = 0 }; L.byLevel[k] = r end
  return r
end

local function full()
  local h, hm = num(NS.val('UnitHealth', 'player')), num(NS.val('UnitHealthMax', 'player'))
  local p, pm = num(NS.val('UnitPower', 'player', 0)), num(NS.val('UnitPowerMax', 'player', 0))
  if not (h and hm) then return nil end
  local _, class = NS.val('UnitClass', 'player')
  local usesMana = class ~= 'WARRIOR' and class ~= 'ROGUE'
  return h >= hm and (not usesMana or not (p and pm) or pm == 0 or p >= pm), h, hm
end

Lv.fight, Lv.rest = nil, nil

function Lv.FightStart()
  local L = db(); if not L then return end
  local t = now()
  if Lv.rest and t then                                -- the next fight came before health and mana were full
    local r = lvRow(L, Lv.rest.level)
    r.rests = r.rests + 1; r.restsCut = r.restsCut + 1; r.restSec = r.restSec + (t - Lv.rest.t)
    if Lv.rest.entry then Lv.rest.entry.rest = t - Lv.rest.t; Lv.rest.entry.cut = true end
    Lv.rest = nil
  end
  local _, h, hm = full()
  Lv.fight = { t = t, level = num(NS.val('UnitLevel', 'player')), xp = num(NS.val('UnitXP', 'player')),
    xpMax = num(NS.val('UnitXPMax', 'player')), hp0 = (h and hm and hm > 0) and math.floor(100 * h / hm + 0.5) or nil }
end

function Lv.FightEnd()
  local L, f = db(), Lv.fight
  Lv.fight = nil
  if not (L and f and f.t) then return end
  local t = now()
  if not t then return end
  local level = num(NS.val('UnitLevel', 'player'))
  local xp = num(NS.val('UnitXP', 'player'))
  local gained
  if xp and f.xp then
    if level and f.level and level > f.level and f.xpMax then gained = (f.xpMax - f.xp) + xp else gained = xp - f.xp end
  end
  local r = lvRow(L, f.level)
  local sec = t - f.t
  r.fights = r.fights + 1; r.fightSec = r.fightSec + sec
  if gained and gained > 0 then r.xpFights = r.xpFights + 1 end
  local e = { lv = f.level, sec = math.floor(sec * 10 + 0.5) / 10, xp = gained, hp0 = f.hp0, died = f.died or nil }
  table.insert(L.recent, e)
  while #L.recent > Lv.LOG_MAX do table.remove(L.recent, 1) end
  local isFull, h = full()
  if h == nil then L.secret.health = true end
  if isFull == false and not f.died then Lv.rest = { t = t, level = f.level, entry = e } end
end

--- Health or mana changed: the rest ends when both are full.
function Lv.Changed()
  if not Lv.rest then return end
  local L = db(); if not L then return end
  if full() ~= true then return end
  local t = now()
  if not t then return end
  local r = lvRow(L, Lv.rest.level)
  r.rests = r.rests + 1; r.restSec = r.restSec + (t - Lv.rest.t)
  if Lv.rest.entry then Lv.rest.entry.rest = math.floor((t - Lv.rest.t) * 10 + 0.5) / 10 end
  Lv.rest = nil
end

function Lv.Died()
  local L = db(); if not L then return end
  local r = lvRow(L, num(NS.val('UnitLevel', 'player')))
  r.deaths = r.deaths + 1
  if Lv.fight then Lv.fight.died = true end
  Lv.rest = nil
end

--- E-19's result in a run: the log so far.
function Lv.E19()
  local L = db()
  if not L then return { status = 'n/a', why = 'no saved table yet' } end
  local fights, xp, deaths = 0, 0, 0
  for _, r in pairs(L.byLevel) do fights = fights + r.fights; xp = xp + r.xpFights; deaths = deaths + r.deaths end
  local out = { fights = fights, xpFights = xp, deaths = deaths, levels = 0, secretHealth = L.secret.health or nil }
  for _ in pairs(L.byLevel) do out.levels = out.levels + 1 end
  if xp > 0 then out.status = 'pass' elseif fights > 0 then out.status = 'not yet (no fight that gave experience)'
  else out.status = 'not yet (no fight seen)' end
  return out
end

---------------------------------------------------------------------------
-- E-20: Data/Learn.lua against the game (D-019 point 5)
---------------------------------------------------------------------------
-- tier and max ranks of each talent a step variant needs (Data/Learn.lua; Tests/test_check.lua keeps them equal)
Lv.TIERS = {
  PALADIN = { ['Unsealed Wrath'] = { 7, 1 }, ['Seal of Command'] = { 3, 1 }, ['Consecrated Ground'] = { 5, 2 } },
  WARRIOR = { ['Improved Slam'] = { 6, 2 }, ['Improved Berserker Rage'] = { 5, 2 }, ['Spearing Strike'] = { 4, 1 } },
  ROGUE = { ['Mutilate'] = { 7, 1 }, ['Blood Splatter'] = { 3, 1 }, ['Flawless Execution'] = { 4, 1 },
    ['Boot Knife'] = { 6, 5 }, ['Hemorrhage'] = { 5, 1 } },
  DRUID = { ['Eclipse'] = { 5, 3 }, ['Shredding Attacks'] = { 3, 3 } },
  MAGE = { ['Arcane Blast'] = { 3, 1 }, ['Missile Barrage'] = { 2, 2 }, ['Heating Up'] = { 4, 1 }, ['Improved Scorch'] = { 4, 3 },
    ['Fingers of Frost'] = { 5, 2 }, ['Winter\'s Chill'] = { 6, 5 } },
}
-- rank 1 learn levels of some trainer spells (Data/Learn.lua, sim), to compare with the trainer's (game)
Lv.LEARN_LEVELS = {
  PALADIN = { ['Exorcism'] = 20, ['Hammer of Wrath'] = 44, ['Seal of Fury'] = 10, ['Holy Strike'] = 6 },
  WARRIOR = { ['Slam'] = 20, ['Whirlwind'] = 36, ['Execute'] = 24, ['Overpower'] = 12 },
  ROGUE = { ['Shank'] = 24, ['Slice and Dice'] = 10, ['Rupture'] = 20, ['Garrote'] = 14 },
  DRUID = { ['Moonfire'] = 4, ['Starfire'] = 20, ['Cat Form'] = 20, ['Rake'] = 24 },
  MAGE = { ['Frostbolt'] = 4, ['Fire Blast'] = 6, ['Polymorph'] = 8, ['Evocation'] = 20 },
}

local function treeNodes()
  local okC, configID = NS.callIn('C_ClassTalents', 'GetActiveConfigID')
  if not (okC and configID) then return nil, 'no talent config (below level 10?)' end
  local okI, info = NS.callIn('C_Traits', 'GetConfigInfo', configID)
  local treeID = okI and type(info) == 'table' and type(info.treeIDs) == 'table' and info.treeIDs[1] or nil
  if not treeID then return nil, 'no talent tree in the config' end
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  local out = {}
  for i, nodeID in ipairs(okN and type(nodes) == 'table' and nodes or {}) do
    if i > 500 then break end
    local okG, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    if okG and type(n) == 'table' then
      local name
      for _, entryID in ipairs(type(n.entryIDs) == 'table' and n.entryIDs or {}) do
        local okE, entry = NS.callIn('C_Traits', 'GetEntryInfo', configID, entryID)
        if okE and type(entry) == 'table' and entry.definitionID then
          local okD, def = NS.callIn('C_Traits', 'GetDefinitionInfo', entry.definitionID)
          if okD and type(def) == 'table' then name = name or (def.spellID and NS.spellName(def.spellID)) or def.overrideName end
        end
      end
      local g = type(n.groupIDs) == 'table' and n.groupIDs or {}
      out[#out + 1] = { name = name, y = num(n.posY), mx = num(n.maxRanks), groups = g }
    end
  end
  return out
end

--- The row of each named node: the order of its posY among the distinct posY of the nodes sharing a group with it.
function Lv.Tiers(nodes)
  local rows = {}
  for _, n in ipairs(nodes) do
    if n.name and n.y then
      local ys = {}
      for _, o in ipairs(nodes) do
        local share = false
        for _, a in ipairs(n.groups) do for _, b in ipairs(o.groups) do if a == b then share = true end end end
        if share and o.y then ys[o.y] = true end
      end
      local below = 0
      for y in pairs(ys) do if y < n.y then below = below + 1 end end
      rows[n.name] = { tier = below + 1, mx = n.mx }
    end
  end
  return rows
end

function Lv.E20(class, trainerRows)
  local want, levels = Lv.TIERS[class], Lv.LEARN_LEVELS[class]
  if not want then return { status = 'n/a', why = 'ClassIntel has no ideal-rotation data for this class yet' } end
  local r = { talents = {}, spells = {}, path = 'C_Traits node posY order per group; maxRanks; the saved trainer visit' }
  local nodes, why = treeNodes()
  local agreeT, foundT, nT = 0, 0, 0
  if nodes then
    local rows = Lv.Tiers(nodes)
    for name, exp in pairs(want) do
      nT = nT + 1
      local g = rows[name]
      local t = { expTier = exp[1], expMax = exp[2], tier = g and g.tier, max = g and g.mx }
      if g then foundT = foundT + 1; if g.tier == exp[1] and g.mx == exp[2] then agreeT = agreeT + 1 end end
      r.talents[name] = t
    end
  else r.talentsWhy = why end
  local agreeS, foundS = 0, 0
  for name, exp in pairs(levels or {}) do
    local best
    for _, row in ipairs(trainerRows or {}) do
      local l = tonumber(row.l)
      if row.n == name and l and l > 0 and (not best or l < best) then best = l end
    end
    r.spells[name] = { exp = exp, trainer = best }
    if best then foundS = foundS + 1; if best == exp then agreeS = agreeS + 1 end end
  end
  r.talentsFound, r.talentsAgree, r.spellsFound, r.spellsAgree = foundT, agreeT, foundS, agreeS
  if not nodes and foundS == 0 then r.status = 'n/a'; r.why = why .. '; no trainer visit saved'
  elseif (nodes and foundT == nT and agreeT == foundT) and agreeS == foundS then
    r.status = foundS > 0 and 'pass' or 'pass (talents; visit a trainer for the spell levels)'
  elseif foundT + foundS == 0 then r.status = 'fail'; r.why = 'none of the names found in the tree or the trainer'
  else r.status = 'fallback'; r.why = 'a tier, max rank or trainer level differs from Data/Learn.lua (see talents, spells)' end
  return r
end

return Lv
