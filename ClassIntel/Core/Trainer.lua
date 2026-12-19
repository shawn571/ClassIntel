local ADDON, CI = ...
-- ClassIntel / Core / Trainer.lua                                                          (M2)
--
-- PURPOSE
--   "Coming soon" from the class trainer (FR-KIT-6, source game). While a trainer window is open, every read is
--   combined into one list for the visit, keyed by service type and spell ID (D-007: the user's reviewer found the
--   probe kept only the last read, so a filter change lost rows). The visit's list is saved when the window closes.
--     Tr.Visit()          the rows of the open visit (tests)
--     Tr.Lists(player)    -> { ready = { row }, soon = { row }, has = bool }   rows the player does not know yet:
--                          ready: level <= the player's level; soon: the next ones above it, by level
--   Facts used (D-006, D-007, observed on 1.60.1): service type 'unavailable' means the player's level is too low;
--   known spells ('used') have level 0 at the trainer, so they are never used for a level. A profession trainer
--   (IsTradeskillTrainer) is ignored. Read only: no filter is set and nothing is bought.

CI = CI or {}
local P, S = CI.Platform, CI.Store
assert(P and P.Game and S, 'load order: Platform, Platform/Game, Core/Store, Core/Trainer')
local G = P.Game

local Tr = {}
CI.Trainer = Tr
Tr.DELAY = 0.5
Tr.SOON = 3
Tr.MAX_SAVED = 300

local visit, pending = nil, false

local function key(r) return tostring(r.type) .. ':' .. tostring(r.spell or r.name) end

--- Reads the open trainer into the visit. Returns the number of rows added or changed.
function Tr.Read()
  if not visit then return 0 end
  local t = G.Trainer()
  if not t then return 0 end
  if t.tradeskill then visit.tradeskill = true; return 0 end
  local n = 0
  for _, r in ipairs(t.rows) do
    if r.type == 'available' or r.type == 'unavailable' then   -- 'used' rows say level 0 (D-007): not kept
      local k = key(r)
      if not visit.rows[k] then visit.order[#visit.order + 1] = k end
      visit.rows[k] = { s = r.spell, n = r.name, l = r.level, t = r.type }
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
  local rows = {}
  for _, k in ipairs(v.order) do
    if #rows >= Tr.MAX_SAVED then break end
    rows[#rows + 1] = v.rows[k]
  end
  S.SetTrainer({ level = P.Player().level, rows = rows })
  for _, fn in ipairs(Tr.listeners) do pcall(fn) end
  return true
end

function Tr.Visit() return visit end

Tr.listeners = {}
function Tr.OnChange(fn) Tr.listeners[#Tr.listeners + 1] = fn end

--- What the player can learn now and soon, without the spells they already know.
function Tr.Lists(player)
  player = player or P.Player()
  local level = tonumber(player.level) or 0
  local saved = S.Trainer()
  local out = { ready = {}, soon = {}, has = saved ~= nil and type(saved.rows) == 'table' and #saved.rows > 0 }
  if not out.has then return out end
  local seen = {}
  for _, r in ipairs(saved.rows) do
    local id = r.s or r.n
    local lvl = tonumber(r.l)
    if id and not seen[id] and lvl and lvl > 0 and G.Known(r.s) ~= true then
      seen[id] = true
      local row = { spell = r.s, name = r.n, level = lvl, rank = G.Subtext(r.s) }
      if lvl <= level then out.ready[#out.ready + 1] = row else out.soon[#out.soon + 1] = row end
    end
  end
  local function byLevel(a, b) if a.level ~= b.level then return a.level < b.level end; return tostring(a.name) < tostring(b.name) end
  table.sort(out.ready, byLevel)
  table.sort(out.soon, byLevel)
  while #out.soon > Tr.SOON do table.remove(out.soon) end
  return out
end

function Tr.Reset() visit, pending, Tr.listeners = nil, false, {} end

function Tr.Start()
  P.On('TRAINER_SHOW', function() Tr.Show() end)
  P.On('TRAINER_UPDATE', function() Tr.Update() end)
  P.On('TRAINER_CLOSED', function() Tr.Close() end)
end
