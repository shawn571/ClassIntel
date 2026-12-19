local ADDON, CI = ...
-- ClassIntel / Core / Play.lua                                                             (M3)
--
-- PURPOSE
--   "How to play right now" (FR-NOW): the steps for the character's spec at its level. The spec's steps
--   (Data/<Class>Play.lua) are trimmed to the spells the player knows (FR-NOW-2), then the page's toggle picks the
--   one-enemy or several-enemies steps (Alone / In a group for a healing spec, FR-NOW-4). Below 10 or without a
--   spec: the class's starter steps (FR-NOW-5). At level 60 with BiSIntel loaded: only a button to open it
--   (FR-NOW-7, D-002 Q-03). A class with no play data: a plain line.
--     Pl.Build(model, mode) -> { state = 'list' | 'bis' | 'unsupported', kind = 'spec' | 'starter' | 'nospec',
--       specName, level, test, toggle = 'enemies' | 'party', mode, lines = { { text, source, guide } },
--       missing = number of level 60 list spells not known yet }
--   Nothing here acts for the player (NFR-01): opening BiSIntel is the player's own click.

CI = CI or {}
local P = CI.Platform
assert(P and P.Game and CI.Data and CI.Kit, 'load order: Platform/Game, Data/*, Core/Kit, Core/Play')
local G = P.Game

local Pl = {}
CI.Play = Pl
Pl.MAX = 7
Pl.mode = nil                 -- 'single' | 'multi' | 'solo' | 'group'; nil = the first of the spec's toggle
Pl.BIS_LEVEL = 60

local MODES = { enemies = { 'single', 'multi' }, party = { 'solo', 'group' } }
Pl.MODES = MODES

local function knownNames(m)
  local out = {}
  for _, a in ipairs(m.abilities or {}) do out[a.name] = true end
  return out
end

local function fits(step, known, mode)
  if step.when and step.when ~= mode then return false end
  if not step.spells then return true end
  for _, n in ipairs(step.spells) do if known[n] then return true end end
  return false
end

--- The level 60 list's spells the player does not know yet (skipped ones not counted).
local function missing(rot, skip, known)
  if not rot then return 0 end
  local n, seen = 0, {}
  for _, list in ipairs({ rot.opener or {}, rot.priority or {} }) do
    for _, s in ipairs(list) do
      if not seen[s] and not (skip and skip[s]) then
        seen[s] = true
        if not known[s] then n = n + 1 end
      end
    end
  end
  return n
end

function Pl.Build(m, mode)
  local p = m.player or {}
  local level = tonumber(p.level) or 0
  local data = CI.Data.PLAY and CI.Data.PLAY[p.class]
  local out = { level = level, lines = {}, missing = 0 }
  if not data then out.state = 'unsupported'; return out end
  local known = knownNames(m)
  local sp = m.spec or {}
  local def = sp.state == 'found' and data.specs[sp.key] or nil
  if def then
    out.kind, out.specName = 'spec', sp.name
    if level >= Pl.BIS_LEVEL and G.AddonLoaded('BiSIntel') then out.state = 'bis'; return out end
    local rot = CI.Data.ROTATIONS and CI.Data.ROTATIONS[p.class] and CI.Data.ROTATIONS[p.class][sp.key]
    out.test = rot and rot.test == true or false
    out.missing = missing(rot, def.skip, known)
  else
    out.kind = (sp.state == 'below10' or level < 10) and 'starter' or 'nospec'
  end
  out.toggle = def and def.toggle or 'enemies'
  local modes = MODES[out.toggle]
  mode = mode or Pl.mode
  if mode ~= modes[1] and mode ~= modes[2] then mode = modes[1] end
  out.mode = mode
  local steps = def and def.steps or data.starter
  for _, st in ipairs(steps) do
    if #out.lines >= Pl.MAX then break end
    if fits(st, known, mode) then
      out.lines[#out.lines + 1] = { text = st.text, source = st.source, guide = st.guide and data.GUIDES[st.guide] }
    end
  end
  out.state = 'list'
  return out
end

function Pl.Reset() Pl.mode = nil end
