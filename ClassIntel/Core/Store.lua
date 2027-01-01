local ADDON, CI = ...
-- ClassIntel / Core / Store.lua                                                            (M1, M2)
--
-- PURPOSE
--   The saved data: ClassIntelCharDB, one file per character (## SavedVariablesPerCharacter, D-002 Q-08). No
--   character keys, no names, no GUIDs. Format 1 (Requirements_v1.md section 6):
--     { version = 1, window = { x, y, w, h }, page = 'kit',
--       welcomeSeen = true,                       -- M2: "Don't show this again" was ticked
--       knownSpells = { [spellID] = true },       -- M2: for "New since last time"
--       trainer = { level, rows = { { s = spellID, n = name, l = level, t = type } } } }   -- M2: the last trainer visit
--   Only class, level and spell IDs and names: no character names, no GUIDs (NFR-08).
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
    P.Print(string.format(CI.L.SAVED_NEWER, tostring(v)))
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
  if not S.IsWritable() then return false, CI.L.SAVED_READONLY end
  db.window = { x = g.x, y = g.y, w = g.w, h = g.h }
  return true
end

function S.ResetWindow()
  if not S.IsWritable() then return false, CI.L.SAVED_READONLY end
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

function S.WelcomeSeen() return db ~= nil and db.welcomeSeen == true end
function S.SetWelcomeSeen(v)
  if not S.IsWritable() then return false end
  db.welcomeSeen = v and true or nil
  return true
end

--- The spell IDs saved last time ({ [id] = true }), or nil when none were ever saved.
function S.KnownSpells()
  local k = db and db.knownSpells
  if type(k) ~= 'table' then return nil end
  return k
end
function S.SetKnownSpells(ids)
  if not S.IsWritable() then return false end
  local t = {}
  for id in pairs(ids) do if type(id) == 'number' then t[id] = true end end
  db.knownSpells = t
  return true
end

function S.Trainer()
  local t = db and db.trainer
  if type(t) ~= 'table' then return nil end
  return t
end
function S.SetTrainer(t)
  if not S.IsWritable() then return false end
  db.trainer = t
  return true
end

--- The steps' talent variant last shown for a spec key (Core/Play.lua), or nil.
function S.Variant(spec)
  local v = db and type(db.variants) == 'table' and db.variants[spec]
  return type(v) == 'string' and v or nil
end
function S.SetVariant(spec, key)
  if not S.IsWritable() then return false end
  if type(db.variants) ~= 'table' then db.variants = {} end
  db.variants[spec] = key
  return true
end

--- D-049: the spec the player picked ({ key, kept }: kept = the tree the talents pointed to when they chose to keep
--- the pick), or nil. Only the spec key and that tree key are saved.
function S.Pick()
  local v = db and db.pickedSpec
  if type(v) ~= 'table' or type(v.key) ~= 'string' then return nil end
  return { key = v.key, kept = type(v.kept) == 'string' and v.kept or nil }
end
function S.SetPick(key, kept)
  if not S.IsWritable() then return false end
  db.pickedSpec = key and { key = key, kept = kept } or nil
  return true
end

function S.Reset() db, writable = nil, false end
