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

--- The spec from the talent points (D-009). The display groups are the three spec trees: each is matched to a
--- spec by its skillLineID (Data/Specs.lua `skill`), else by its place in the talent frame (orderIndex). A node
--- counts for the spec whose group is among its groupIDs; every other group ID is ignored. Names are never used,
--- and no group is ever shown by number. setup: the role a bought key talent of that spec points to (or nil).
function K.Spec(player)
  player = player or P.Player()
  local specs = specsOf(player.class)
  local level = tonumber(player.level) or 0
  local t = G.TalentGroups()
  local out = { state = 'unreadable', points = {} }
  if t.state == 'unreadable' or not specs then
    out.state = level < 10 and 'below10' or 'unreadable'
    out.why = t.why or ('no specs for class ' .. tostring(player.class))
    return out
  end
  if t.state == 'none' then out.state = level < 10 and 'below10' or 'none'; return out end
  if #t.groups ~= #specs then
    if (t.total or 0) == 0 then out.state = level < 10 and 'below10' or 'none'; return out end
    out.why = 'the client lists ' .. #t.groups .. ' talent trees, not ' .. #specs
    return out
  end
  local bySkill = {}
  for _, sp in ipairs(specs) do if sp.skill then bySkill[sp.skill] = sp end end
  local groupSpec, used = {}, {}
  for i, g in ipairs(t.groups) do
    local sp = g.skill and bySkill[g.skill] or nil
    if sp and not used[sp.key] then groupSpec[g.id] = sp; used[sp.key] = true end
  end
  for i, g in ipairs(t.groups) do
    if not groupSpec[g.id] then
      local sp = specs[i]
      if used[sp.key] then out.why = 'the talent trees could not be matched to specs'; return out end
      groupSpec[g.id] = sp; used[sp.key] = true
    end
  end
  local shown = {}                                -- the game's own tree name when it gives one (localized)
  for _, g in ipairs(t.groups) do shown[groupSpec[g.id].key] = g.name end
  local pts, talents = {}, {}
  for _, sp in ipairs(specs) do pts[sp.key] = 0; talents[sp.key] = {} end
  -- every bought talent's name, in any tree: what picks the steps' variant (Core/Play.lua, D-014)
  out.bought = {}
  for _, n in ipairs(t.nodes) do if n.talent then out.bought[n.talent] = true end end
  for _, n in ipairs(t.nodes) do
    for _, gid in ipairs(n.groups) do
      local sp = groupSpec[gid]
      if sp then
        pts[sp.key] = pts[sp.key] + n.rp
        if n.talent then table.insert(talents[sp.key], n.talent) end
        break                                    -- a node is in one spec tree
      end
    end
  end
  for _, sp in ipairs(specs) do out.points[#out.points + 1] = { name = shown[sp.key] or sp.name, points = pts[sp.key] } end
  local best, bestPts, tie = nil, 0, false
  for _, sp in ipairs(specs) do
    local v = pts[sp.key]
    if v > bestPts then best, bestPts, tie = sp, v, false
    elseif v == bestPts and v > 0 then tie = true end
  end
  if bestPts == 0 then out.state = level < 10 and 'below10' or 'none'; return out end
  if tie then out.state = 'split'; return out end
  out.state, out.key, out.name, out.role, out.roleText = 'found', best.key, shown[best.key] or best.name, best.role, best.roleText
  -- the key talents bought in that tree (Data/Specs.lua keys): the role most of them point to
  local votes, top, topN = {}, nil, 0
  for _, name in ipairs(talents[best.key]) do
    local r = best.keys[name]
    if r then votes[r] = (votes[r] or 0) + 1; if votes[r] > topN then top, topN = r, votes[r] end end
  end
  out.setup, out.keyTalents = top, talents[best.key]
  return out
end

---------------------------------------------------------------------------
-- D-049: the spec picker (display only: it changes which steps ClassIntel shows, never the talents)
---------------------------------------------------------------------------

K.PICK_STATES = { below10 = true, none = true, split = true }   -- the talents don't decide: the picker shows

local function specByKey(class, key)
  for _, sp in ipairs(specsOf(class) or {}) do if sp.key == key then return sp end end
end
K.SpecByKey = specByKey

--- The spec ClassIntel uses: the talents' own when there is no pick, else the pick (never switched silently).
--- Returns the spec and, when the talents point to another tree than the pick and the player has not chosen to
--- keep it against that tree, the question { found = key, foundName, pick = key, pickName }.
function K.Apply(sp, class)
  local pick = S.Pick and S.Pick()
  if not pick or sp.state == 'unreadable' then return sp, nil end
  local def = specByKey(class, pick.key)
  if not def then return sp, nil end
  if sp.state == 'found' and sp.key == pick.key then return sp, nil end
  local out = {}
  for k, v in pairs(sp) do out[k] = v end
  out.state, out.key, out.name, out.role, out.roleText, out.setup = 'found', def.key, def.name, def.role, def.roleText, nil
  out.picked, out.talentState, out.talentKey = true, sp.state, sp.key
  local ask
  if sp.state == 'found' and pick.kept ~= sp.key then
    ask = { found = sp.key, foundName = sp.name, pick = def.key, pickName = def.name }
  end
  return out, ask
end

--- The player's choices (from the picker and the question).
function K.SetPick(key) S.SetPick(key, nil); K.Refresh() end
function K.KeepPick(found) local p = S.Pick(); if p then S.SetPick(p.key, found) end; K.Refresh() end
function K.SwitchToTalents() S.SetPick(nil); K.Refresh() end
function K.Refresh()
  local m = K.Current()
  m.spec, m.ask = K.Apply(m.talentSpec or m.spec, m.player.class)
  if CI.Window and CI.Window.Redraw then CI.Window.Redraw() end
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
  local raw = K.Spec(player)
  local m = { player = player, talentSpec = raw, abilities = {}, supported = d ~= nil }
  m.spec, m.ask = K.Apply(raw, player.class)          -- D-049: the pick, when the player made one
  local book, path = G.Book(player.classLoc)
  m.path = path
  if not book then m.why = path; return m end
  -- one row per ability (D-011 bug 1): the book lists every rank as its own spell; keep the highest known rank
  local ids, byName, order = {}, {}, {}
  for _, e in ipairs(book) do
    if not e.passive and not ids[e.id] then
      ids[e.id] = true
      local info = G.SpellInfo(e.id) or {}
      local name = e.name or info.name or ('spell ' .. e.id)
      local rank = K.RankOf(e.sub)
      local g = byName[name]
      if not g then g = { name = name, ranks = {} }; byName[name] = g; order[#order + 1] = g end
      g.ranks[#g.ranks + 1] = { id = e.id, rank = rank, sub = e.sub, icon = e.icon or info.icon }
    end
  end
  local base = newSet(ids)
  for _, g in ipairs(order) do
    table.sort(g.ranks, function(x, y)
      if (x.rank or 0) ~= (y.rank or 0) then return (x.rank or 0) < (y.rank or 0) end
      return x.id < y.id
    end)
    local top = g.ranks[#g.ranks]
    local a = d and d.abilities[g.name]
    local item = {
      id = top.id, name = g.name, sub = top.sub, icon = top.icon, rank = top.rank, rankCount = #g.ranks,
      role = a and a[1] or 'other', source = a and (a[3] or 'guide') or 'game', listed = a ~= nil,
      -- a class with no data: the line is empty and the page says once what hovering does (D-011 bug 6)
      line = a and a[2] or (d and CI.L.KIT_UNKNOWN_LINE or ''),
    }
    if base then
      local anyOld = false
      for _, r in ipairs(g.ranks) do if base[r.id] then anyOld = true end end
      if not anyOld then item.new = 'ability' elseif not base[top.id] then item.new = 'rank' end
    end
    m.abilities[#m.abilities + 1] = item
  end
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

--- The rank number in a spell's subtext ("Rank 3" -> 3), or nil.
function K.RankOf(sub)
  if type(sub) ~= 'string' then return nil end
  return tonumber(sub:match('(%d+)'))
end

local current
function K.Current()
  if not current then current = K.Read() end
  return current
end

-- what the pages show; two reads with the same signature need no redraw
local function signature(m)
  local t = { tostring(m.player.level), m.spec.state, tostring(m.spec.key), K.PointsText(m.spec), tostring(m.spec.picked), tostring(m.ask and m.ask.found) }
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
