local ADDON, CI = ...
-- ClassIntel / Platform / Platform.lua                                                     (M1, M2)
--
-- PURPOSE
--   The core of the Platform layer, the only layer that touches the game (with Platform/UI.lua):
--     * P.env: the environment (the game's globals; tests pass a fake), read at call time
--     * P.Call / P.CallIn: every game call under pcall
--     * P.Print, P.Unexpected (one UNEXPECTED line per kind, standing orders section 7)
--     * P.On / P.Fire: one event frame, handlers per event
--     * P.Player(): class, level, race read from the game
--   Written for ClassIntel; the layering idea follows EmpireIntel's Platform/Platform.lua (MIT, same author).
--
-- RULES
--   * Display only (NFR-01): nothing here casts, targets, buys, clicks or uses a secure template.
--   * Lua 5.1: no goto, no table.unpack, no integer division.

CI = CI or {}
local P = CI.Platform or {}
CI.Platform = P

P.VERSION = '0.3.21-m3'
P.env = P.env or _G
P.handlers = P.handlers or {}
P.unexpected = P.unexpected or {}

local unpack = unpack or table.unpack
local function packN(...) return { n = select('#', ...), ... } end   -- table.maxn is gone in Lua 5.3

--- Calls the global function `name` under pcall. Returns its results, or nil when it is missing or raised.
function P.Call(name, ...)
  local f = P.env[name]
  if type(f) ~= 'function' then return nil end
  local r = packN(pcall(f, ...))
  if not r[1] then return nil end
  return unpack(r, 2, r.n)
end

--- A plain number from the game, or nil (D-032): a secret value never reaches ClassIntel's arithmetic.
function P.Num(v)
  if v == nil then return nil end
  local e = P.env
  if type(e.issecretvalue) == 'function' then
    local ok, r = pcall(e.issecretvalue, v)
    if ok and r then return nil end
  end
  if type(e.canaccessvalue) == 'function' then
    local ok, r = pcall(e.canaccessvalue, v)
    if ok and r == false then return nil end
  end
  return tonumber(v)
end

--- Calls P.env[tableName][fnName] under pcall.
function P.CallIn(tableName, fnName, ...)
  local t = P.env[tableName]
  local f = type(t) == 'table' and t[fnName] or nil
  if type(f) ~= 'function' then return nil end
  local r = packN(pcall(f, ...))
  if not r[1] then return nil end
  return unpack(r, 2, r.n)
end

function P.Print(msg)
  local cf = P.env.DEFAULT_CHAT_FRAME
  local s = '|cffa5a8ffClassIntel|r: ' .. tostring(msg)
  if type(cf) == 'table' and type(cf.AddMessage) == 'function' then
    pcall(cf.AddMessage, cf, s)
  elseif type(P.env.print) == 'function' then
    pcall(P.env.print, s)
  end
end

--- One UNEXPECTED line per kind; the add-on keeps working.
function P.Unexpected(kind, detail)
  if P.unexpected[kind] then return end
  P.unexpected[kind] = tostring(detail)
  P.Print('UNEXPECTED: ' .. tostring(kind) .. ': ' .. tostring(detail))
end

---------------------------------------------------------------------------
-- events
---------------------------------------------------------------------------

local eventFrame

local function dispatch(_, event, ...)
  for _, fn in ipairs(P.handlers[event] or {}) do
    local ok, err = pcall(fn, event, ...)
    if not ok then P.Unexpected('event ' .. tostring(event), err) end
  end
end

--- Registers fn(event, ...) for a game event. Returns false when the client gives no frame.
function P.On(event, fn)
  if not eventFrame then
    local create = P.env.CreateFrame
    if type(create) ~= 'function' then return false end
    local ok, f = pcall(create, 'Frame')
    if not ok or not f then P.Unexpected('events', 'CreateFrame failed'); return false end
    eventFrame = f
    pcall(f.SetScript, f, 'OnEvent', dispatch)
  end
  if not P.handlers[event] then
    P.handlers[event] = {}
    local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
    if not ok then P.Unexpected('event ' .. event, 'the client refused RegisterEvent') end
  end
  table.insert(P.handlers[event], fn)
  return true
end

--- Runs the handlers of an event directly (tests, and our own internal events).
function P.Fire(event, ...) dispatch(nil, event, ...) end

--- The frame the events come through (tests).
function P.EventFrame() return eventFrame end

---------------------------------------------------------------------------
-- the player
---------------------------------------------------------------------------

--- { classLoc, class (token), level, race } from the game; fields are nil when the client gives nothing.
function P.Player()
  local classLoc, class = P.Call('UnitClass', 'player')
  local level = P.Call('UnitLevel', 'player')
  local _, race = P.Call('UnitRace', 'player')
  return { classLoc = classLoc, class = class, level = P.Num(level), race = race }
end

--- Runs fn after sec seconds (C_Timer.After). Returns false when the client has no timer (the caller runs it now).
function P.After(sec, fn)
  local t = P.env.C_Timer
  if type(t) ~= 'table' or type(t.After) ~= 'function' then return false end
  return (pcall(t.After, sec, function()
    local ok, err = pcall(fn)
    if not ok then P.Unexpected('timer', err) end
  end))
end

function P.InCombat()
  return P.Call('InCombatLockdown') == true
end

--- Resets the layer (tests).
function P.Reset()
  P.handlers, P.unexpected, eventFrame = {}, {}, nil
end
