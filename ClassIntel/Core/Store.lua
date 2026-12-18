local ADDON, CI = ...
-- ClassIntel / Core / Store.lua                                                            (M1)
--
-- PURPOSE
--   The saved data: ClassIntelCharDB, one file per character (## SavedVariablesPerCharacter, D-002 Q-08). No
--   character keys, no names, no GUIDs. Format 1 (Requirements_v1.md section 6):
--     { version = 1, window = { x, y, w, h }, page = 'kit' }        (welcomeSeen, knownSpells... come in M2/M3)
--   A file of a newer format than this version knows is left untouched (read-only) and said once.

CI = CI or {}
local P = CI.Platform
assert(P, 'load order: Platform/Platform.lua before Core/Store.lua')

local S = {}
CI.Store = S
S.FORMAT = 1
S.PAGES = { kit = true, play = true, roles = true, gear = true }

local db, writable = nil, false

--- Opens the saved table (after ADDON_LOADED). Returns true when it can be written.
function S.Open()
  local env = P.env
  local t = env.ClassIntelCharDB
  if type(t) ~= 'table' then
    t = { version = S.FORMAT }
    env.ClassIntelCharDB = t
  end
  db = t
  local v = tonumber(t.version)
  if v == nil then t.version = S.FORMAT; v = S.FORMAT end
  writable = v <= S.FORMAT
  if not writable then
    P.Print('saved data is from a newer ClassIntel (format ' .. tostring(v) .. '); it is kept as it is and not changed.')
  end
  return writable
end

function S.IsOpen() return db ~= nil end
function S.IsWritable() return db ~= nil and writable end

--- The saved window geometry, or nil.
function S.Window()
  local w = db and db.window
  if type(w) ~= 'table' then return nil end
  return w
end

function S.SetWindow(g)
  if not S.IsWritable() then return false, 'saved data is read-only' end
  db.window = { x = g.x, y = g.y, w = g.w, h = g.h }
  return true
end

function S.ResetWindow()
  if not S.IsWritable() then return false, 'saved data is read-only' end
  db.window = nil
  return true
end

function S.Page()
  local p = db and db.page
  if S.PAGES[p] then return p end
  return nil
end

function S.SetPage(p)
  if not S.PAGES[p] or not S.IsWritable() then return false end
  db.page = p
  return true
end

function S.Reset() db, writable = nil, false end
