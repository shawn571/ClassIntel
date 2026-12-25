local ADDON, NS = ...
-- ClassIntelCheck / Leveling.lua                         (E-19 D-018; E-20 D-019; E-21 D-020; E-23 D-028)
--
-- PURPOSE
--   E-19, the leveling log, to calibrate the leveling sim's mob damage (D-017, D-018): each fight's length (combat
--   start to end), the experience it gave (a kill that gave experience), the rest after it (until health and
--   mana are full, or cut short by the next fight) and deaths, per level, plus the last LOG_MAX fights. Only the
--   player's own values; a secret value is saved as 'secret' and never used (D-012). No names, no GUIDs.
--   Schema 2 (D-025): kept per class (byClass[CLASS]), because ClassIntelCheckDB is account-wide and the user
--   levels one character of each class; kept across probe versions (only a new SCHEMA starts it again, and the
--   schema 1 rows are kept under legacy). Each level also has the travel time (from full health and mana to the
--   next fight, capped at TRAVEL_CAP so a break is not counted), the fights against a tough target (elite, rare,
--   boss or 3+ levels above), and the spells cast in fights (casts[level][spellID]), so the sim is fitted to the
--   way the character was played.
--   Talent build per level (D-026): each fight is also counted under the talent build it was fought with
--   (byBuild[level][id], with builds[id] = the build: "nodeID:rank" for each node with ranks, sorted). The build
--   is read on login and on a talent event, never at combat start or end. Bounded: at most BUILDS_MAX builds per
--   class and level band; a new one drops the build used longest ago, with its rows.
--   E-20, D-019's data against the game: for the talents that pick a step variant, the game's tier (its row:
--   the order of the node's posY among the nodes of its group) and max ranks against Data/Learn.lua's; and the
--   trainer's level (the saved E-15 visit) against Data/Learn.lua's learn level for the spells in LEARN_LEVELS.
--   The expected values are copied here (the probe loads no ClassIntel file); Tests/test_check.lua fails when
--   they differ from Data/Learn.lua.

NS = NS or {}
local Lv = {}
NS.Leveling = Lv
Lv.LOG_MAX = 30
Lv.SCHEMA, Lv.TRAVEL_CAP, Lv.CAST_IDS_MAX = 2, 120, 60
Lv.BUILDS_MAX = 8
Lv.build = 'none'                     -- the build the next fight counts under; read by Lv.ReadBuild

--- The level band of a level, as tools/levelsim/bandsim.py's BANDS: 1-9, 10-19, ... 50-60.
function Lv.Band(level)
  level = NS.num(level) or 0
  if level < 10 then return 1 end
  return math.min(6, math.floor(level / 10) + 1)
end

local function now() return NS.num(NS.val('GetTime')) end   -- D-032: never a secret or a string
local function num(v) v = NS.plain(v); return type(v) == 'number' and v or nil end

local function db()
  local d = NS.env.ClassIntelCheckDB
  if type(d) ~= 'table' then return nil end
  if type(d.leveling) ~= 'table' or d.leveling.schema ~= Lv.SCHEMA then
    local old = type(d.leveling) == 'table' and d.leveling.byLevel or nil
    d.leveling = { schema = Lv.SCHEMA, byClass = {}, recent = {}, secret = {}, legacy = old }
  end
  d.leveling.version = NS.VERSION
  return d.leveling
end

local function myClass()
  local _, c = NS.val('UnitClass', 'player')
  return type(c) == 'string' and c or '?'
end

local function classDB(L)
  local c = myClass()
  local t = L.byClass[c]
  if not t then t = { byLevel = {}, casts = {} }; L.byClass[c] = t end
  return t
end

local BUILD_ROW = { 'fights', 'fightSec', 'rests', 'restSec', 'deaths', 'hpFights', 'hpLost', 'manaFights', 'manaUsed', 'toughFights' }

--- The id of a build in a class's table, made if new; at most BUILDS_MAX per band (the oldest used is dropped).
local function buildID(C, str, level)
  C.builds = C.builds or {}; C.byBuild = C.byBuild or {}; C.buildSeq = (C.buildSeq or 0) + 1
  local b = Lv.Band(level)
  local n, oldest = 0, nil
  for id, x in pairs(C.builds) do
    if x.band == b then
      if x.s == str then x.last = C.buildSeq; return id end
      n = n + 1
      if not oldest or x.last < C.builds[oldest].last then oldest = id end
    end
  end
  if n >= Lv.BUILDS_MAX and oldest then
    C.builds[oldest] = nil
    for _, rows in pairs(C.byBuild) do rows[oldest] = nil end
  end
  C.nextBuild = (C.nextBuild or 0) + 1
  local id = C.nextBuild
  C.builds[id] = { s = str, band = b, last = C.buildSeq }
  return id
end

local function buildRow(L, level, str)
  local C = classDB(L)
  local id = buildID(C, str or 'none', level)
  local k = tostring(level or '?')
  C.byBuild[k] = C.byBuild[k] or {}
  local r = C.byBuild[k][id]
  if not r then
    r = {}
    for _, f in ipairs(BUILD_ROW) do r[f] = 0 end
    C.byBuild[k][id] = r
  end
  return r
end

--- Read the talent build now (login, talent event): "nodeID:rank,..." sorted by node ID; 'none' below 10.
function Lv.ReadBuild()
  local okC, configID = NS.callIn('C_ClassTalents', 'GetActiveConfigID')
  if not (okC and configID) then Lv.build = 'none'; return Lv.build end
  local okI, info = NS.callIn('C_Traits', 'GetConfigInfo', configID)
  local treeID = okI and type(info) == 'table' and type(info.treeIDs) == 'table' and info.treeIDs[1] or nil
  if not treeID then Lv.build = 'none'; return Lv.build end
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  local parts = {}
  for i, nodeID in ipairs(okN and type(nodes) == 'table' and nodes or {}) do
    if i > 500 then break end
    local okG, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    local rp = okG and type(n) == 'table' and num(n.ranksPurchased) or 0
    local id = num(nodeID)
    if rp and rp > 0 and id then parts[#parts + 1] = id * 100 + rp end
  end
  table.sort(parts)
  for i, v in ipairs(parts) do parts[i] = string.format('%d:%d', math.floor(v / 100), v % 100) end
  Lv.build = #parts > 0 and table.concat(parts, ',') or 'none'
  return Lv.build
end

local function lvRow(L, level)
  local C = classDB(L)
  local k = tostring(level or '?')
  local r = C.byLevel[k]
  if not r then
    r = { fights = 0, xpFights = 0, fightSec = 0, rests = 0, restSec = 0, restsCut = 0, deaths = 0, travels = 0, travelSec = 0, toughFights = 0,
      hpFights = 0, hpLost = 0, manaFights = 0, manaUsed = 0 }
    C.byLevel[k] = r
  end
  return r
end

local function full()
  local h, hm = num(NS.val('UnitHealth', 'player')), num(NS.val('UnitHealthMax', 'player'))
  local p, pm = num(NS.val('UnitPower', 'player', 0)), num(NS.val('UnitPowerMax', 'player', 0))
  if not (h and hm) then return nil end
  local _, class = NS.val('UnitClass', 'player')
  local usesMana = class ~= 'WARRIOR' and class ~= 'ROGUE'
  local mp = (usesMana and p and pm and pm > 0) and math.floor(100 * p / pm + 0.5) or nil
  return h >= hm and (not usesMana or not (p and pm) or pm == 0 or p >= pm), h, hm, mp
end

local function pct(h, hm) return (h and hm and hm > 0) and math.floor(100 * h / hm + 0.5) or nil end

Lv.fight, Lv.rest, Lv.idle = nil, nil, nil

local function tough()
  local lv, me = num(NS.val('UnitLevel', 'target')), num(NS.val('UnitLevel', 'player'))
  local cl = NS.plain(NS.val('UnitClassification', 'target'))
  if cl == 'elite' or cl == 'rareelite' or cl == 'rare' or cl == 'worldboss' then return true end
  return lv ~= nil and me ~= nil and (lv == -1 or lv - me >= 3)
end

function Lv.FightStart()
  local L = db(); if not L then return end
  local t = now()
  if Lv.rest and t then                                -- the next fight came before health and mana were full
    local r = lvRow(L, Lv.rest.level)
    r.rests = r.rests + 1; r.restsCut = r.restsCut + 1; r.restSec = r.restSec + (t - Lv.rest.t)
    local br = buildRow(L, Lv.rest.level, Lv.rest.build); br.rests = br.rests + 1; br.restSec = br.restSec + (t - Lv.rest.t)
    if Lv.rest.entry then Lv.rest.entry.rest = t - Lv.rest.t; Lv.rest.entry.cut = true end
    Lv.rest = nil
  end
  local level0 = num(NS.val('UnitLevel', 'player'))
  if Lv.idle and t and Lv.idle.level == level0 then        -- travel: from full health and mana to this pull
    local r = lvRow(L, level0)
    r.travels = r.travels + 1; r.travelSec = r.travelSec + math.min(Lv.TRAVEL_CAP, t - Lv.idle.t)
  end
  Lv.idle = nil
  pcall(Lv.TripEnd)                                    -- E-23: the trip since the last fight
  local _, h, hm, mp = full()
  local ok, isTough = pcall(tough)
  Lv.fight = { tough = ok and isTough or nil, t = t, level = num(NS.val('UnitLevel', 'player')), xp = num(NS.val('UnitXP', 'player')),
    xpMax = num(NS.val('UnitXPMax', 'player')), hp0 = pct(h, hm), mp0 = mp, build = Lv.build }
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
  local br = buildRow(L, f.level, f.build)
  local sec = t - f.t
  br.fights = br.fights + 1; br.fightSec = br.fightSec + sec
  if f.tough then br.toughFights = br.toughFights + 1 end
  r.fights = r.fights + 1; r.fightSec = r.fightSec + sec
  if gained and gained > 0 then r.xpFights = r.xpFights + 1 end
  if f.tough then r.toughFights = r.toughFights + 1 end
  local e = { lv = f.level, sec = math.floor(sec * 10 + 0.5) / 10, xp = gained, hp0 = f.hp0, died = f.died or nil,
    class = myClass(), tough = f.tough, v = NS.VERSION }
  -- D-036: the last LOG_MAX fights are kept per class, so a level 60's fights never push out a new character's.
  -- L.recent (shared, from before D-036) is left as it was and no longer written.
  local C = classDB(L)
  C.recent = C.recent or {}
  table.insert(C.recent, e)
  while #C.recent > Lv.LOG_MAX do table.remove(C.recent, 1) end
  local isFull, h, hm, mp = full()
  if h == nil then L.secret.health = true end
  -- health and mana used in the fight, in % of max (D-025): health lost sets enemy damage apart from food speed
  local hp1 = f.died and 0 or pct(h, hm)
  if f.hp0 and hp1 then
    local d = math.max(0, f.hp0 - hp1)
    r.hpFights = r.hpFights + 1; r.hpLost = r.hpLost + d; e.hpLost = d
    br.hpFights = br.hpFights + 1; br.hpLost = br.hpLost + d
  end
  if f.mp0 and mp then
    local d = math.max(0, f.mp0 - mp)
    r.manaFights = r.manaFights + 1; r.manaUsed = r.manaUsed + d
    br.manaFights = br.manaFights + 1; br.manaUsed = br.manaUsed + d
  end
  pcall(Lv.TripStart)                                  -- E-23: rest and walking to the next pull both count
  if isFull == false and not f.died then Lv.rest = { t = t, level = f.level, entry = e, build = f.build }
  elseif isFull and not f.died then Lv.idle = { t = t, level = f.level } end
end

--- A spell the player cast (UNIT_SPELLCAST_SUCCEEDED, unit player) during a fight: counted per level and spell ID.
function Lv.Cast(spellID)
  local L, f = db(), Lv.fight
  spellID = num(spellID)
  if not (L and f and spellID) then return end
  local C = classDB(L)
  local k = tostring(f.level or '?')
  local t = C.casts[k]
  if not t then t = {}; C.casts[k] = t end
  if t[spellID] == nil then
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    if n >= Lv.CAST_IDS_MAX then return end
  end
  t[spellID] = (t[spellID] or 0) + 1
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
  local br = buildRow(L, Lv.rest.level, Lv.rest.build); br.rests = br.rests + 1; br.restSec = br.restSec + (t - Lv.rest.t)
  if Lv.rest.entry then Lv.rest.entry.rest = math.floor((t - Lv.rest.t) * 10 + 0.5) / 10 end
  Lv.idle = { t = t, level = Lv.rest.level }
  Lv.rest = nil
end

function Lv.Died()
  local L = db(); if not L then return end
  local lvl = num(NS.val('UnitLevel', 'player'))
  local r = lvRow(L, lvl)
  r.deaths = r.deaths + 1
  local br = buildRow(L, lvl, Lv.fight and Lv.fight.build or Lv.build); br.deaths = br.deaths + 1
  if Lv.fight then Lv.fight.died = true end
  Lv.rest, Lv.idle = nil, nil
end

--- D-036: the fight log's handlers run inside pcall, so an error used to vanish. Lv.Safe runs one and counts any
--- error, keeping the last one with the probe version, so a log that stays empty says why.
function Lv.Safe(name, ...)
  local ok, err = pcall(Lv[name], ...)
  if not ok then
    local L = db()
    if L then
      L.errors = L.errors or { count = 0 }
      L.errors.count = (L.errors.count or 0) + 1
      L.errors.last = string.format('%s %s: %s', tostring(NS.VERSION), name, tostring(err))
    end
  end
  return ok
end

--- E-19's result in a run: the log so far.
function Lv.E19()
  local L = db()
  if not L then return { status = 'n/a', why = 'no saved table yet' } end
  local fights, xp, deaths, levels = 0, 0, 0, 0
  local classes = {}
  for c, C in pairs(L.byClass) do
    classes[#classes + 1] = c
    for _, r in pairs(C.byLevel) do fights = fights + r.fights; xp = xp + r.xpFights; deaths = deaths + r.deaths; levels = levels + 1 end
  end
  table.sort(classes)
  local out = { fights = fights, xpFights = xp, deaths = deaths, levels = levels, classes = table.concat(classes, ','),
    schema = L.schema, secretHealth = L.secret.health or nil,
    errors = L.errors and L.errors.count or 0, lastError = L.errors and L.errors.last or nil }
  if out.errors > 0 and xp == 0 then out.status = 'fail (the fight log raised an error: see lastError)'
  elseif xp > 0 then out.status = 'pass' elseif fights > 0 then out.status = 'not yet (no fight that gave experience)'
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
  WARLOCK = { ['Nightfall'] = { 4, 2 }, ['Demonic Brand'] = { 4, 3 } },
  HUNTER = { ['Summon Hawk'] = { 4, 1 }, ['Bestial Wrath'] = { 7, 1 }, ['Sniper Shot'] = { 7, 1 } },
  PRIEST = { ['Wand Specialization'] = { 1, 2 }, ['Mind Flay'] = { 3, 1 }, ['Shadowform'] = { 7, 1 }, ['Penance'] = { 5, 1 } },
  SHAMAN = { ['Maelstrom Weapon'] = { 6, 5 }, ['Stormstrike'] = { 4, 1 }, ['Water Shield'] = { 3, 1 }, ['Riptide'] = { 7, 1 } },
}
-- rank 1 learn levels of some trainer spells (Data/Learn.lua, sim), to compare with the trainer's (game)
Lv.LEARN_LEVELS = {
  PALADIN = { ['Exorcism'] = 20, ['Hammer of Wrath'] = 44, ['Seal of Fury'] = 10, ['Holy Strike'] = 6 },
  WARRIOR = { ['Slam'] = 20, ['Whirlwind'] = 36, ['Execute'] = 24, ['Overpower'] = 12 },
  ROGUE = { ['Shank'] = 24, ['Slice and Dice'] = 10, ['Rupture'] = 20, ['Garrote'] = 14 },
  DRUID = { ['Moonfire'] = 4, ['Starfire'] = 20, ['Cat Form'] = 20, ['Rake'] = 24 },
  MAGE = { ['Frostbolt'] = 4, ['Fire Blast'] = 6, ['Polymorph'] = 8, ['Evocation'] = 20 },
  WARLOCK = { ['Corruption'] = 4, ['Bane of Agony'] = 8, ['Fear'] = 8, ['Summon Voidwalker'] = 10 },
  HUNTER = { ['Aspect of the Monkey'] = 4, ['Concussive Shot'] = 8, ['Call Pet'] = 10, ['Multi-Shot'] = 18 },
  PRIEST = { ['Shadow Word: Pain'] = 4, ['Power Word: Shield'] = 6, ['Mind Blast'] = 10, ['Inner Fire'] = 12 },
  SHAMAN = { ['Earth Shock'] = 4, ['Earthbind Totem'] = 6, ['Lightning Shield'] = 8, ['Searing Totem'] = 10 },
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
      local l = NS.num(row.l)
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


-- E-21: the calls ClassIntel's situation pick reads (D-020), proven on Forever before it relies on them
-- IsInInstance, IsInGroup, UnitExists, UnitLevel, UnitClassification and UnitIsPlayer: does each exist, and is
-- each value plain (not secret)? Each run and each target change keeps one record of what the calls gave (at most
-- Lv.SIT_MAX, one per kind), so the pick can be checked against where the player was. No names, no GUIDs, no health.
Lv.SIT_CALLS = { 'IsInInstance', 'IsInGroup', 'UnitExists', 'UnitLevel', 'UnitClassification', 'UnitIsPlayer' }
Lv.SIT_MAX = 20

local function sitDB()
  -- the file as Run.lua makes it, when no run has made it yet (the first run reads E-21 before it saves)
  if type(NS.env.ClassIntelCheckDB) ~= 'table' then NS.env.ClassIntelCheckDB = { version = 1, runs = {} } end
  local d = NS.env.ClassIntelCheckDB
  if type(d.situation) ~= 'table' or d.situation.version ~= NS.VERSION then
    d.situation = { version = NS.VERSION, seen = {}, secret = {} }
  end
  return d.situation
end

-- one value as saved: the plain value, or 'secret' (and the field noted as secret)
local function read(out, secret, field, v)
  local p = NS.plain(v)
  if p == 'secret' then secret[field] = true end
  out[field] = p
end

--- What the calls give now: { inInstance, instanceType, inGroup, playerLevel, target = { level, classification,
--- player } or 'none' }, and the fields that were secret.
function Lv.Whereabouts()
  local w, secret = {}, {}
  local inst, kind = NS.val('IsInInstance')
  read(w, secret, 'inInstance', inst); read(w, secret, 'instanceType', kind)
  read(w, secret, 'inGroup', NS.val('IsInGroup'))
  read(w, secret, 'playerLevel', NS.val('UnitLevel', 'player'))
  local exists = NS.plain(NS.val('UnitExists', 'target'))
  if exists == 'secret' then secret.targetExists = true end
  if exists == true or exists == 1 then
    local t = {}
    read(t, secret, 'level', NS.val('UnitLevel', 'target'))
    read(t, secret, 'classification', NS.val('UnitClassification', 'target'))
    read(t, secret, 'player', NS.val('UnitIsPlayer', 'target'))
    w.target = t
  else w.target = 'none' end
  return w, secret
end

--- Keeps one record per kind of place and target (reason: 'run' or 'target').
function Lv.RecordSituation(reason)
  local d = sitDB()
  if not d then return nil end
  local w, secret = Lv.Whereabouts()
  for k in pairs(secret) do d.secret[k] = true end
  local t = type(w.target) == 'table' and w.target or {}
  local parts = {}
  for i, v in ipairs({ w.inInstance, w.instanceType, w.inGroup, t.classification or w.target, t.player }) do parts[i] = tostring(v) end
  local key = table.concat(parts, ':')
  for _, r in ipairs(d.seen) do if r.key == key then r.count = (r.count or 1) + 1; return r end end
  if #d.seen >= Lv.SIT_MAX then d.full = (d.full or 0) + 1; return nil end
  w.key, w.reason, w.count = key, reason, 1
  if type(w.target) == 'table' and type(w.target.level) == 'number' and type(w.playerLevel) == 'number' then
    w.levelDiff = w.target.level == -1 and 'skull' or (w.target.level - w.playerLevel)
  end
  table.insert(d.seen, w)
  return w
end

function Lv.E21()
  local missing = {}
  for _, f in ipairs(Lv.SIT_CALLS) do if type(NS.env[f]) ~= 'function' then missing[#missing + 1] = f end end
  local rec = Lv.RecordSituation('run')
  local d = sitDB() or { seen = {}, secret = {} }
  local sec = {}
  for k in pairs(d.secret) do sec[#sec + 1] = k end
  table.sort(sec)
  local out = { missing = missing, secret = sec, kinds = #d.seen, now = rec, secretAPI = NS.secretAPI() }
  local targets = 0
  for _, r in ipairs(d.seen) do if type(r.target) == 'table' then targets = targets + 1 end end
  out.targets = targets
  if #missing > 0 then out.status = 'fail'; out.why = 'missing: ' .. table.concat(missing, ', ')
  elseif #sec > 0 then out.status = 'fail'; out.why = 'secret: ' .. table.concat(sec, ', ')
  elseif targets == 0 then out.status = 'not yet (no target seen)'
  else out.status = 'pass' end
  return out
end

-- E-22 (D-022): the ranged slot, as ClassIntel reads it to say "you don't have a wand yet". The item's class and
-- subclass from GetItemInfoInstant (C_Item first, then the global); a wand is class 2 (weapon), subclass 19.
Lv.WAND_CLASS, Lv.WAND_SUBCLASS, Lv.RANGED_SLOT = 2, 19, 18

function Lv.E22()
  if type(NS.env.GetInventoryItemID) ~= 'function' then return { status = 'fail', why = 'missing: GetInventoryItemID' } end
  local okI, id = NS.call('GetInventoryItemID', 'player', Lv.RANGED_SLOT)
  local out = { slot = Lv.RANGED_SLOT, item = okI and NS.plain(id) or nil }
  if not okI then out.status = 'fail'; out.why = 'GetInventoryItemID errors'; return out end
  if id == nil then out.status = 'pass'; out.empty = true; out.isWand = false; return out end
  local paths = {}
  local ok1, r1 = pcall(function() local t = { NS.callIn('C_Item', 'GetItemInfoInstant', id) }; return t end)
  if ok1 and r1[1] and r1[2] ~= nil then paths['C_Item.GetItemInfoInstant'] = { classID = NS.plain(r1[7]), subclassID = NS.plain(r1[8]), subType = NS.plain(r1[4]) } end
  local ok2, r2 = pcall(function() local t = { NS.call('GetItemInfoInstant', id) }; return t end)
  if ok2 and r2[1] and r2[2] ~= nil then paths['GetItemInfoInstant'] = { classID = NS.plain(r2[7]), subclassID = NS.plain(r2[8]), subType = NS.plain(r2[4]) } end
  out.paths = paths
  local p = paths['C_Item.GetItemInfoInstant'] or paths['GetItemInfoInstant']
  if not p or type(p.classID) ~= 'number' then out.status = 'fail'; out.why = 'no item class from GetItemInfoInstant'; return out end
  out.path = paths['C_Item.GetItemInfoInstant'] and 'C_Item.GetItemInfoInstant' or 'GetItemInfoInstant'
  out.isWand = p.classID == Lv.WAND_CLASS and p.subclassID == Lv.WAND_SUBCLASS
  out.status = 'pass'
  return out
end

---------------------------------------------------------------------------
-- E-23: movement out of combat (D-028 point 6), to calibrate the leveling sim's yards between pulls
---------------------------------------------------------------------------
-- Once a second out of combat: GetUnitSpeed's current speed (yards a second; 0 = standing). Per class and level:
-- seconds out of combat, seconds moving, yards moved, seconds mounted (IsMounted), and each trip from the end of a
-- fight to the next pull (yards and seconds, capped at TRIP_CAP_YD so a break is not counted). The speed buffs:
-- seconds moving at each run speed in % of 7 yards a second (GetUnitSpeed's second value, so Pursuit of Justice,
-- Travel Form and mounts show as their real %), and seconds moving with each speed spell of SPEED_SPELLS on.
-- firstMounted: the first level seen on a mount. riding: the riding trainer's level, when a trainer row says
-- "Riding" (E-15). Bounded: at most SPEED_KEYS_MAX speeds. No names, no GUIDs; a secret value is never used.
Lv.MOVE_TICK, Lv.SPEED_KEYS_MAX, Lv.TRIP_CAP_YD, Lv.BASE_YPS = 1, 20, 400, 7
Lv.SPEED_SPELLS = { [2983] = 'Sprint', [8696] = 'Sprint', [11305] = 'Sprint', [1850] = 'Dash', [9821] = 'Dash',
  [5118] = 'Aspect of the Cheetah', [2645] = 'Ghost Wolf', [783] = 'Travel Form', [1953] = 'Blink' }
Lv.gap = nil                                  -- the trip so far: { level, yd, sec } since the last fight ended

local function moveDB(L)
  local C = classDB(L)
  C.move = C.move or { byLevel = {}, speeds = {}, buffs = {} }
  return C.move
end

local function mvRow(M, level)
  local k = tostring(level or '?')
  local r = M.byLevel[k]
  if not r then r = { sec = 0, movingSec = 0, yards = 0, mountedSec = 0, trips = 0, tripYd = 0, tripSec = 0 }; M.byLevel[k] = r end
  return r
end

--- A speed spell on the player now (C_UnitAuras.GetPlayerAuraBySpellID, else UnitBuff's spell ID), or nil.
local function speedBuff()
  for id, name in pairs(Lv.SPEED_SPELLS) do
    local ok, a = NS.callIn('C_UnitAuras', 'GetPlayerAuraBySpellID', id)
    if ok and a ~= nil and not NS.isSecret(a) then return name end
  end
  if type(NS.env.UnitBuff) ~= 'function' then return nil end
  for i = 1, 40 do
    local r = { NS.call('UnitBuff', 'player', i) }
    if not r[1] or r[2] == nil then break end
    local id = NS.plain(r[11])
    if type(id) == 'number' and Lv.SPEED_SPELLS[id] then return Lv.SPEED_SPELLS[id] end
  end
  return nil
end

--- One sample. dt: seconds since the last (MOVE_TICK). Returns why nothing was counted, else 'ok'.
function Lv.MoveTick(dt)
  dt = dt or Lv.MOVE_TICK
  if Lv.fight then return 'fight' end
  if NS.plain(NS.val('InCombatLockdown')) or NS.plain(NS.val('UnitAffectingCombat', 'player')) then return 'combat' end
  if type(NS.env.GetUnitSpeed) ~= 'function' then Lv.moveMissing = 'GetUnitSpeed'; return 'missing' end
  local L = db(); if not L then return 'no table' end
  local M = moveDB(L)
  local cur, run = NS.val('GetUnitSpeed', 'player')
  cur, run = num(cur), num(run)
  if cur == nil then M.secret = true; return 'secret' end
  local level = num(NS.val('UnitLevel', 'player'))
  local r = mvRow(M, level)
  r.sec = r.sec + dt
  local mounted = NS.plain(NS.val('IsMounted')) and true or false
  if mounted then
    r.mountedSec = r.mountedSec + dt
    if level and (not M.firstMounted or level < M.firstMounted) then M.firstMounted = level end
  end
  if cur > 0 then
    r.movingSec = r.movingSec + dt; r.yards = r.yards + cur * dt
    local key = tostring(math.floor(100 * (run or cur) / Lv.BASE_YPS + 0.5)) .. (mounted and 'm' or '')
    local n = 0; for _ in pairs(M.speeds) do n = n + 1 end
    if M.speeds[key] or n < Lv.SPEED_KEYS_MAX then M.speeds[key] = (M.speeds[key] or 0) + dt end
    local okB, b = pcall(speedBuff)
    if okB and b then M.buffs[b] = (M.buffs[b] or 0) + dt end
    if Lv.gap and Lv.gap.level == level then Lv.gap.yd = Lv.gap.yd + cur * dt end
  end
  if Lv.gap then Lv.gap.sec = Lv.gap.sec + dt end
  return 'ok'
end

--- A fight began: the trip since the last fight ended is counted (same level only).
function Lv.TripEnd()
  local g = Lv.gap; Lv.gap = nil
  local L = db()
  if not (L and g) then return end
  if g.level ~= num(NS.val('UnitLevel', 'player')) then return end
  local r = mvRow(moveDB(L), g.level)
  r.trips = r.trips + 1; r.tripYd = r.tripYd + math.min(Lv.TRIP_CAP_YD, g.yd); r.tripSec = r.tripSec + g.sec
end

function Lv.TripStart() Lv.gap = { level = num(NS.val('UnitLevel', 'player')), yd = 0, sec = 0 } end

--- The ticker: C_Timer.After every MOVE_TICK s (never two at once).
function Lv.StartMoveTicker()
  if Lv.ticking or type(NS.env.GetUnitSpeed) ~= 'function' then return false end   -- no speed call: no ticker
  local function go()
    Lv.ticking = nil
    pcall(Lv.MoveTick, Lv.MOVE_TICK)
    Lv.StartMoveTicker()
  end
  local ok = NS.callIn('C_Timer', 'After', Lv.MOVE_TICK, go)
  Lv.ticking = ok or nil
  return ok
end

--- E-23's result. trainerRows: { {n = name, l = level} } from E-15, for the riding trainer's level.
function Lv.E23(trainerRows)
  local out = { api = { GetUnitSpeed = type(NS.env.GetUnitSpeed) == 'function', IsMounted = type(NS.env.IsMounted) == 'function',
    GetPlayerAuraBySpellID = NS.has('C_UnitAuras', 'GetPlayerAuraBySpellID'), UnitBuff = type(NS.env.UnitBuff) == 'function' } }
  for _, row in ipairs(trainerRows or {}) do
    if type(row.n) == 'string' and row.n:find('Riding', 1, true) and type(row.l) == 'number' then
      if not out.riding or row.l < out.riding then out.riding = row.l end
    end
  end
  if not out.api.GetUnitSpeed then out.status, out.why = 'fail', 'missing: GetUnitSpeed'; return out end
  local L = db()
  local moving, trips = 0, 0
  if L then
    for _, C in pairs(L.byClass) do
      local M = C.move
      if M then
        for _, r in pairs(M.byLevel) do moving = moving + r.movingSec; trips = trips + r.trips end
        if M.firstMounted and (not out.firstMounted or M.firstMounted < out.firstMounted) then out.firstMounted = M.firstMounted end
        if M.secret then out.secretSpeed = true end
      end
    end
  end
  out.movingSec, out.trips = moving, trips
  if trips > 0 then out.status = 'pass' elseif moving > 0 then out.status = 'not yet (moved, but no trip between two fights)'
  else out.status = 'not yet (no movement seen out of combat)' end
  return out
end

return Lv
