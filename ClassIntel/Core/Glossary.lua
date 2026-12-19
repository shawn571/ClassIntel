local ADDON, CI = ...
-- ClassIntel / Core / Glossary.lua                                                         (M2, M2 fix 2)
--
-- PURPOSE
--   Plain-word explanations shared by every page (NFR-04). The words are in Core/Text.lua (every class) and in
--   Data/<Class>.lua `terms` (that class only, so no class's words are shown to another class, D-009).
--     Gl.Get(term, class) -> text | nil
--     Gl.Line(term, class) -> 'term: text' | nil
--     Gl.Find(s, class)   -> { { term, text } } for every glossary word found in s (whole words, any case)
--     Gl.ROLES / Gl.ROLE[key] / Gl.SOURCES   the role tags and source labels

CI = CI or {}
local L = CI.L
assert(L, 'load order: Core/Text.lua before Core/Glossary.lua')
local Gl = {}
CI.Glossary = Gl

Gl.ROLES = L.ROLES
Gl.ROLE = {}
for i, r in ipairs(Gl.ROLES) do r.order = i; Gl.ROLE[r.key] = r end
Gl.SOURCES = L.SOURCES

local function terms(class)
  local out = {}
  local d = CI.Data and class and CI.Data[class]
  for _, t in ipairs(d and d.terms or {}) do out[#out + 1] = t end
  for _, t in ipairs(L.TERMS) do out[#out + 1] = t end
  return out
end

function Gl.Get(term, class)
  if not term then return nil end
  local low = string.lower(term)
  for _, t in ipairs(terms(class)) do if string.lower(t[1]) == low then return t[2] end end
  return nil
end

local function hasWord(s, w)
  s, w = ' ' .. string.lower(s) .. ' ', string.lower(w)
  local i = 1
  while true do
    local a, b = s:find(w, i, true)
    if not a then return false end
    local before, after = s:sub(a - 1, a - 1), s:sub(b + 1, b + 1)
    if not before:match('[%w]') and not after:match('[%w]') then return true end
    i = b + 1
  end
end

--- "term: plain words" for a tooltip line, or nil.
function Gl.Line(term, class)
  local t = Gl.Get(term, class)
  return t and string.format(L.TERM_LINE, term, t) or nil
end

function Gl.Find(s, class)
  local out, seen = {}, {}
  if type(s) ~= 'string' then return out end
  for _, t in ipairs(terms(class)) do
    local low = string.lower(t[1])
    if not seen[low] and hasWord(s, t[1]) then seen[low] = true; out[#out + 1] = { term = t[1], text = t[2] } end
  end
  return out
end
