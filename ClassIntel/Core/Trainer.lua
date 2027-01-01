local ADDON, CI = ...
-- ClassIntel / Core / Trainer.lua                                                          (M2)
--
-- PURPOSE
--   "Coming soon" from the class trainer (FR-KIT-6, source game). While a trainer window is open, every read is
--   combined into one list for the visit, keyed by service type and spell ID (D-007: the user's reviewer found the
--   probe kept only the last read, so a filter change lost rows). The visit's list is saved when the window closes.
--     Tr.Visit()          the rows of the open visit (tests)
--     Tr.Lists(player)    -> { ready = { row }, soon = { row }, has = bool, changed = bool }  spells not known yet,
--                          one row per spell (its highest rank for ready, its next rank for soon), by level:
--                          ready: marked 'available' at the visit, or 'unavailable' then only for level (a level
--                          above the visit's, now reached); soon: 'unavailable' with a level above the player's
--                          changed: the talents point to another spec than at the visit; ready is then empty (the
--                          trainer's 'available' list depends on talents, D-012 bug 3)
--   Facts used (D-006, D-007, D-012, observed on 1.60.1): service type 'unavailable' means the player's level is too
--   low, or (at or below the player's level) a spell of a talent the player has not got, such as Holy Shield in Ret;
--   known spells ('used') have level 0 at the trainer, so they are never used for a level. A profession trainer
--   (IsTradeskillTrainer) is ignored. Read only: no filter is set and nothing is bought.
--   D-037: only a class trainer's window replaces the saved list: one with at least one spell of the player's class
--   (any rank, in Data/Learn.lua), so a weapon master's (Daggers, Staves) never does. And Lists also counts the
--   spells Data/Learn.lua says are due by the player's level (not a talent, and for the player's race) and that the
--   player doesn't know (label sim): "nothing to learn" never shows while one is due. The trainer's own rows win.

CI = CI or {}
local P, S = CI.Platform, CI.Store
assert(P and P.Game and S, 'load order: Platform, Platform/Game, Core/Store, Core/Trainer')
local G = P.Game

local Tr = {}
CI.Trainer = Tr
Tr.DELAY = 0.5
Tr.SOON = 5
Tr.MAX_SAVED = 300

local visit, pending = nil, false

local function key(r) return tostring(r.type) .. ':' .. tostring(r.spell or r.name) end

local function learnData(class)
  local D = CI.Data and CI.Data.LEARN
  return D and class and D[class]
end

--- True when the row is a spell of the class (D-037): its spell ID is one of a rank's, or its name is a spell's.
function Tr.ClassSpell(class, r)
  local d = learnData(class)
  if not (d and d.spells and r) then return false end
  if r.name and d.spells[r.name] then return true end
  if type(r.spell) == 'number' then
    for _, ranks in pairs(d.spells) do
      for _, rk in ipairs(ranks) do if rk[1] == r.spell then return true end end
    end
  end
  return false
end

--- Reads the open trainer into the visit. Returns the number of rows added or changed.
function Tr.Read()
  if not visit then return 0 end
  local t = G.Trainer()
  if not t then return 0 end
  if t.tradeskill then visit.tradeskill = true; return 0 end
  local n = 0
  local class = P.Player().class
  for _, r in ipairs(t.rows) do
    if not visit.classTrainer and Tr.ClassSpell(class, r) then visit.classTrainer = true end
    if r.type == 'available' or r.type == 'unavailable' then   -- 'used' rows say level 0 (D-007): not kept
      local k = key(r)
      if not visit.rows[k] then visit.order[#visit.order + 1] = k end
      visit.rows[k] = { s = r.spell, n = r.name, l = r.level, t = r.type, i = r.icon }
      n = n + 1
    end
  end
  visit.reads = visit.reads + 1
  return n
end

local function later()
  if pending then return end
  pending = true
  local function go() pending = false; Tr.Read() end
  if not P.After(Tr.DELAY, go) then go() end
end

function Tr.Show() visit = { rows = {}, order = {}, reads = 0 }; later() end
function Tr.Update() if visit then later() end end

--- The window closed: the visit's rows (if any, and not a profession trainer) replace the saved list.
function Tr.Close()
  if not visit then return false end
  if pending then pending = false; Tr.Read() end
  local v = visit
  visit = nil
  if v.tradeskill or #v.order == 0 then return false end
  if not v.classTrainer then return false end           -- D-037: a weapon master's or another trainer's window
  local rows = {}
  for _, k in ipairs(v.order) do
    if #rows >= Tr.MAX_SAVED then break end
    rows[#rows + 1] = v.rows[k]
  end
  S.SetTrainer({ level = P.Player().level, rows = rows, spec = Tr.SpecKey() })
  for _, fn in ipairs(Tr.listeners) do pcall(fn) end
  return true
end

function Tr.Visit() return visit end

Tr.listeners = {}
function Tr.OnChange(fn) Tr.listeners[#Tr.listeners + 1] = fn end

--- What the talents point to, as saved with a visit: the spec's key, or the state (below10, none, split, ...).
function Tr.SpecKey()
  local K = CI.Kit
  if not (K and K.Spec) then return nil end
  local ok, sp = pcall(K.Spec)
  if not ok or type(sp) ~= 'table' then return nil end
  return sp.key or sp.state
end

local function rankNo(id)
  local sub = G.Subtext(id)
  return sub, type(sub) == 'string' and tonumber(sub:match('(%d+)')) or nil
end

--- D-045: a Warlock demon's own spell (Data/Learn.lua demon, from the Forever page's minion tables): the demon
--- learns it, not the Warlock, so it is never in the Warlock's Ready now, Coming soon, books or Home count.
function Tr.IsDemonSpell(class, name)
  local d = learnData(class)
  return name ~= nil and d ~= nil and d.demon ~= nil and d.demon[name] ~= nil
end

--- D-045: each demon the player can summon (a summon spell known), with its own spells by first level:
--- { { key, spells = { { name, spell, level, how = 'start' | 'book', ranks, ready, icon, src = 'guide' } } } }.
function Tr.Demons(player)
  player = player or P.Player()
  local d = learnData(player.class)
  local level = tonumber(player.level) or 0
  local out = {}
  if not (d and d.demons and d.demon and d.spells) then return out end
  for _, dm in ipairs(d.demons) do
    local have = false
    for _, sm in ipairs(dm.summon) do
      local rk = d.spells[sm]
      if rk and rk[1] and G.Known(rk[1][1]) == true then have = true end
    end
    if have then
      local list = {}
      for name, key in pairs(d.demon) do
        local rk = d.spells[name]
        if key == dm.key and rk and rk[1] then
          list[#list + 1] = { name = name, spell = rk[1][1], level = rk[1][2], how = d.how and d.how[name] or 'book',
            ranks = #rk, ready = rk[1][2] <= level, icon = G.SpellIcon(rk[1][1]), src = 'guide', demon = dm.key }
        end
      end
      table.sort(list, function(a, b) if a.level ~= b.level then return a.level < b.level end; return a.name < b.name end)
      out[#out + 1] = { key = dm.key, spells = list }
    end
  end
  return out
end

--- D-037: the spells Data/Learn.lua says are due by the player's level and that they don't know: one row per spell,
--- its highest rank due. Talent spells and other races' spells are left out. Label sim.
function Tr.Due(player)
  -- D-038: only spells the Forever ability pages list (Data/Learn.lua how), for the player's race. Trainer spells
  -- (label sim: the IDs and levels are WoWSims') go to the first list; quest, book and other spells (label guide:
  -- the pages say how) to the second, never under Ready now.
  player = player or P.Player()
  local d = learnData(player.class)
  local level = tonumber(player.level) or 0
  local train, elsewhere = {}, {}
  if not (d and d.spells and d.how) then return train, elsewhere end
  for name, ranks in pairs(d.spells) do
    local races = d.races and d.races[name]
    local raceOk = not races
    if races then for _, rc in ipairs(races) do if rc == player.race then raceOk = true end end end
    local how = d.how[name]
    local hr = d.howRace and d.howRace[name]
    if hr and player.race and hr[player.race] then how = hr[player.race] end
    if raceOk and how and not (d.talents and d.talents[name]) and not Tr.IsDemonSpell(player.class, name) then
      local best, no
      for i, rk in ipairs(ranks) do if rk[2] and rk[2] > 0 and rk[2] <= level then best, no = rk, i end end
      if how == 'start' and no and no > 1 then how = 'trainer' end   -- known from the start; later ranks: the trainer
      if best and how ~= 'start' and G.Known(best[1]) == false then
        local row = { spell = best[1], name = name, level = best[2], rank = #ranks > 1 and rankNo(best[1]) or nil,
          rankNo = no, icon = G.SpellIcon(best[1]), how = how, src = 'list' }   -- D-041 fix 6: ClassIntel's list
        if how == 'trainer' then train[#train + 1] = row else elsewhere[#elsewhere + 1] = row end
      end
    end
  end
  local function byLevel(a, b) if a.level ~= b.level then return a.level < b.level end; return a.name < b.name end
  table.sort(train, byLevel); table.sort(elsewhere, byLevel)
  return train, elsewhere
end

--- D-041 fix 4: the trainer spells Data/Learn.lua says come after the player's level (the next rank of each, not a
--- talent, for the player's race, at the game's spell row level). Label 'list'. Coming soon uses them for every
--- spell to come when the trainer's window showed none (its Unavailable filter was off), and before any visit, so it
--- never says "nothing more" while How to play names a spell to come.
function Tr.Upcoming(player)
  player = player or P.Player()
  local d = learnData(player.class)
  local level = tonumber(player.level) or 0
  local out = {}
  if not (d and d.spells and d.how) then return out end
  for name, ranks in pairs(d.spells) do
    local races = d.races and d.races[name]
    local raceOk = not races
    if races then for _, rc in ipairs(races) do if rc == player.race then raceOk = true end end end
    local how = d.how[name]
    local hr = d.howRace and d.howRace[name]
    if hr and player.race and hr[player.race] then how = hr[player.race] end
    if raceOk and (how == 'trainer' or how == 'start') and not (d.talents and d.talents[name])
      and not Tr.IsDemonSpell(player.class, name) then
      for i, rk in ipairs(ranks) do
        local lvl = rk[2]
        if lvl and lvl > level and not (how == 'start' and i == 1) then
          out[#out + 1] = { spell = rk[1], name = name, level = lvl, rank = #ranks > 1 and rankNo(rk[1]) or nil, rankNo = i,
            icon = G.SpellIcon(rk[1]), src = 'list' }
          break
        end
      end
    end
  end
  return out
end

--- What the player can learn now and soon, without the spells they already know (D-012 bug 3).
function Tr.Lists(player)
  player = player or P.Player()
  local level = tonumber(player.level) or 0
  local saved = S.Trainer()
  local out = { ready = {}, soon = {}, has = saved ~= nil and type(saved.rows) == 'table' and #saved.rows > 0 }
  if out.has then                     -- D-037: a list saved from a weapon master's window (before D-037) is no visit
    local any = false
    for _, r in ipairs(saved.rows) do if Tr.ClassSpell(player.class, { spell = r.s, name = r.n }) then any = true; break end end
    out.has = any
  end
  local due, elsewhere = Tr.Due(player)
  out.elsewhere = elsewhere                     -- D-038: quest, book and other spells, never under Ready now
  local function addUpcoming(soon)
    for _, r in ipairs(Tr.Upcoming(player)) do if not soon[r.name] then soon[r.name] = r end end
  end
  local function finish(soon)
    for _, r in pairs(soon) do out.soon[#out.soon + 1] = r end
    table.sort(out.soon, function(a, b) if a.level ~= b.level then return a.level < b.level end; return tostring(a.name) < tostring(b.name) end)
    while #out.soon > Tr.SOON do table.remove(out.soon) end
  end
  if not out.has then
    out.ready, out.fromData = due, #due > 0 or nil
    local soon = {}; addUpcoming(soon); finish(soon)
    return out
  end
  local visitLevel = tonumber(saved.level) or 0
  local cur = Tr.SpecKey()
  out.changed = saved.spec ~= nil and cur ~= nil and saved.spec ~= cur
  local ready, soon = {}, {}
  for _, r in ipairs(saved.rows) do
    local lvl = tonumber(r.l)
    local name = r.n or r.s
    if name and lvl and lvl > 0 and G.Known(r.s) ~= true and not Tr.IsDemonSpell(player.class, r.n) then
      local rank, no = rankNo(r.s)
      local row = { spell = r.s, name = r.n, level = lvl, rank = rank, rankNo = no, icon = r.i or G.SpellIcon(r.s) }
      local isReady = lvl <= level and (r.t == 'available' or (r.t == 'unavailable' and lvl > visitLevel))
      if isReady and not out.changed then
        local o = ready[name]                                   -- the highest rank (the highest level) wins
        if not o or lvl > o.level or (lvl == o.level and (no or 0) > (o.rankNo or 0)) then ready[name] = row end
      elseif r.t == 'unavailable' and lvl > level then
        local o = soon[name]                                    -- the next rank (the lowest level) wins
        if not o or lvl < o.level then soon[name] = row end
      end
    end
  end
  -- D-038: after a class trainer visit, Ready now is exactly what that trainer offers (the spell list adds nothing)
  for _, r in pairs(ready) do out.ready[#out.ready + 1] = r end
  local function byLevel(a, b) if a.level ~= b.level then return a.level < b.level end; return tostring(a.name) < tostring(b.name) end
  table.sort(out.ready, byLevel)
  -- the trainer showed nothing to come (its Unavailable filter was off): ClassIntel's list fills Coming soon
  if next(soon) == nil then
    for _, r in pairs(out.ready) do soon[r.name] = false end                -- a spell ready now is not also "soon"
    addUpcoming(soon)
    for k, v in pairs(soon) do if v == false then soon[k] = nil end end
    out.soonFromList = next(soon) ~= nil or nil
  end
  finish(soon)
  return out
end

function Tr.Reset() visit, pending, Tr.listeners = nil, false, {} end

function Tr.Start()
  P.On('TRAINER_SHOW', function() Tr.Show() end)
  P.On('TRAINER_UPDATE', function() Tr.Update() end)
  P.On('TRAINER_CLOSED', function() Tr.Close() end)
end
