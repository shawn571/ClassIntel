local ADDON, CI = ...
-- ClassIntel / Core / Kit.lua                                                              (M2)
--
-- PURPOSE
--   The model behind "My kit" and the welcome: who you are, your spec, and your abilities with a role and a line.
--     K.Spec(player) -> { state, key, name, role, points = { { name, points } }, text }
--        state: 'below10'   level 1-9, no talents yet
--               'none'      level 10+ and no point spent yet
--               'found'     one group has the most points
--               'split'     two groups share the most points
--               'unreadable' the client gives no talent data (the page says so; NFR-07)
--     K.Read() -> model     { player, spec, abilities = { { id, name, sub, icon, role, line, source, new } }, path, why }
--     K.Current()           the last model read (read on first use)
--     K.Changed(event)      an event that may change the kit (NFR-11: a hint only); re-reads after 1 s, out of combat,
--                           and tells the window only when something really changed
--   "New since last time" (FR-KIT-5): the spell IDs seen at the first read of this session are compared with the IDs
--   saved last session; IDs not there before are new. The first session ever marks nothing new.

CI = CI or {}
local P, S = CI.Platform, CI.Store
assert(P and P.Game and S and CI.Glossary, 'load order: Platform, Platform/Game, Core/Store, Core/Glossary, Core/Kit')
local G, Gl = P.Game, CI.Glossary

local K = {}
CI.Kit = K
K.DELAY = 1

local function data(class) return CI.Data and CI.Data[class or ''] or nil end
K.Data = data

---------------------------------------------------------------------------
-- spec
---------------------------------------------------------------------------

local function specsOf(class) return CI.Data and CI.Data.SPECS and CI.Data.SPECS[class or ''] or nil end
K.SpecsOf = specsOf

-- the spec a group name is (its name starts with the spec's name, any case), or nil
local function specOfName(specs, name)
  local low = string.lower(tostring(name or ''))
  if low == '' then return nil end
  for _, sp in ipairs(specs) do
    if low:find(string.lower(sp.name), 1, true) == 1 then return sp end
  end
  return nil
end

--- The spec from the talent points (D-008). Only groups named like one of the class's three specs count, and a
--- node counts for a spec when ANY of its groupIDs is that spec's group (once per node). Every other group is
--- ignored and never shown. points: always the class's three specs, in order.
function K.Spec(player)
  player = player or P.Player()
  local specs = specsOf(player.class)
  local level = tonumber(player.level) or 0
  local t = G.TalentGroups()
  local out = { state = 'unreadable', points = {} }
  if t.state == 'unreadable' or not specs then
    out.state = level < 10 and 'below10' or 'unreadable'
    out.why = t.why or ('no spec names for class ' .. tostring(player.class))
    return out
  end
  if t.state == 'none' then out.state = level < 10 and 'below10' or 'none'; return out end
  local groupSpec, matched = {}, 0
  for _, g in ipairs(t.groups) do
    local sp = specOfName(specs, g.name)
    if sp then groupSpec[g.id] = sp; matched = matched + 1 end
  end
  local pts = {}
  for _, sp in ipairs(specs) do pts[sp.key] = 0 end
  for _, n in ipairs(t.nodes) do
    local done = {}
    for _, gid in ipairs(n.groups) do
      local sp = groupSpec[gid]
      if sp and not done[sp.key] then done[sp.key] = true; pts[sp.key] = pts[sp.key] + n.rp end
    end
  end
  for _, sp in ipairs(specs) do out.points[#out.points + 1] = { name = sp.name, points = pts[sp.key] } end
  if matched == 0 then
    if (t.total or 0) == 0 then out.state = level < 10 and 'below10' or 'none'; return out end
    out.state, out.why, out.points = 'unreadable', 'no talent group is named like a spec', {}
    return out
  end
  local best, bestPts, tie = nil, 0, false
  for _, sp in ipairs(specs) do
    local v = pts[sp.key]
    if v > bestPts then best, bestPts, tie = sp, v, false
    elseif v == bestPts and v > 0 then tie = true end
  end
  if bestPts == 0 then out.state = level < 10 and 'below10' or 'none'; return out end
  if tie then out.state = 'split'; return out end
  out.state, out.key, out.name, out.role, out.roleText = 'found', best.key, best.name, best.role, best.roleText
  return out
end

--- The points as "Holy 5, Protection 0, Retribution 26".
function K.PointsText(spec)
  local parts = {}
  for _, p in ipairs(spec.points or {}) do parts[#parts + 1] = tostring(p.name) .. ' ' .. tostring(p.points) end
  return table.concat(parts, ', ')
end

---------------------------------------------------------------------------
-- abilities
---------------------------------------------------------------------------

K.sessionBase = nil   -- the IDs saved before this session's first read (nil = first session ever)
K.baseTaken = false

local function newSet(ids)
  if not K.baseTaken then
    K.baseTaken = true
    local saved = S.KnownSpells()
    if saved then
      K.sessionBase = {}
      for id in pairs(saved) do K.sessionBase[id] = true end
    end
  end
  S.SetKnownSpells(ids)
  return K.sessionBase
end

function K.Read()
  local player = P.Player()
  local d = data(player.class)
  local m = { player = player, spec = K.Spec(player), abilities = {}, supported = d ~= nil }
  local book, path = G.Book(player.classLoc)
  m.path = path
  if not book then m.why = path; return m end
  local ids, seen = {}, {}
  for _, e in ipairs(book) do
    if not e.passive and not seen[e.id] then
      seen[e.id] = true
      ids[e.id] = true
      local info = G.SpellInfo(e.id) or {}
      local name = e.name or info.name
      local a = d and name and d.abilities[name]
      m.abilities[#m.abilities + 1] = {
        id = e.id, name = name or ('spell ' .. e.id), sub = e.sub, icon = e.icon or info.icon,
        role = a and a[1] or 'other', line = a and a[2] or 'Hover to read what the game says it does.',
        source = a and 'guide' or 'game', listed = a ~= nil,
      }
    end
  end
  local base = newSet(ids)
  for _, a in ipairs(m.abilities) do a.new = base ~= nil and not base[a.id] or nil end
  -- order: the spec's role first, then the glossary's role order; by name inside a role
  local first = m.spec.role
  table.sort(m.abilities, function(x, y)
    local ox = x.role == first and 0 or Gl.ROLE[x.role].order
    local oy = y.role == first and 0 or Gl.ROLE[y.role].order
    if ox ~= oy then return ox < oy end
    return x.name < y.name
  end)
  return m
end

local current
function K.Current()
  if not current then current = K.Read() end
  return current
end

-- what the pages show; two reads with the same signature need no redraw
local function signature(m)
  local t = { tostring(m.player.level), m.spec.state, tostring(m.spec.key), K.PointsText(m.spec) }
  for _, a in ipairs(m.abilities) do t[#t + 1] = a.id .. (a.new and '+' or '') end
  return table.concat(t, ',')
end
K.Signature = signature

K.listeners = {}
function K.OnChange(fn) K.listeners[#K.listeners + 1] = fn end

K.pending = false
function K.Changed(event)
  if K.pending then return false end
  K.pending = true
  local function go()
    K.pending = false
    if P.InCombat() then K.afterCombat = true; return end
    local before = current and signature(current)
    current = K.Read()
    if signature(current) ~= before then
      for _, fn in ipairs(K.listeners) do pcall(fn, current) end
    end
  end
  if not P.After(K.DELAY, go) then go() end
  return true
end

function K.Reset() current, K.sessionBase, K.baseTaken, K.pending, K.afterCombat, K.listeners = nil, nil, false, false, nil, {} end

function K.Start()
  for _, ev in ipairs({ 'SPELLS_CHANGED', 'LEARNED_SPELL_IN_SKILL_LINE', 'PLAYER_LEVEL_UP', 'TRAIT_CONFIG_UPDATED',
    'PLAYER_TALENT_UPDATE', 'CHARACTER_POINTS_CHANGED' }) do
    P.On(ev, function(e) if S.IsOpen() then K.Changed(e) end end)
  end
  P.On('PLAYER_REGEN_ENABLED', function() if K.afterCombat then K.afterCombat = nil; K.Changed('combat end') end end)
end
