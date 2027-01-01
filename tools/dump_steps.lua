-- ClassIntel / tools / dump_steps.lua                                                       (D-046)
--
-- PURPOSE
--   Prints every class, spec and situation's How to play steps at one level, as a character of that level would see
--   them, from the fake client (Tests/helpers). One line: CLASS|spec|situation|1. text [source] 2. ...
--   With `talents`, the character has every talent of its spec's tree whose tier its level opens (the D-046 talent
--   dump; without it, one first-tier talent only, as the D-046 audit's copies). Feral also prints its Bear Form steps
--   (spec `feral_bear`). Run from the repository root:  lua5.1 tools/dump_steps.lua <level> [talents]
--   Tests/test_dump.lua holds its known answers, and the D-046 check that each situation has a step of its own.
local root = rawget(_G, 'CI_DUMP_ROOT') or '.'   -- Tests/test_dump.lua sets it
package.path = root .. '/Tests/helpers/?.lua;' .. package.path
local F = require('fakeclient'); F.root = root
local FU = require('fakeui')

local M = {}
local function session(opts)
  local W = F.new(opts); FU.install(W, opts)
  local CI = F.load(W, 'ClassIntel', root)
  W:fire('ADDON_LOADED', 'ClassIntel'); W:fire('PLAYER_LOGIN')
  return W, CI
end
local LOC = { PALADIN = 'Paladin', WARRIOR = 'Warrior', ROGUE = 'Rogue', DRUID = 'Druid', MAGE = 'Mage', WARLOCK = 'Warlock', HUNTER = 'Hunter', PRIEST = 'Priest', SHAMAN = 'Shaman' }

--- The lines for one level: a list of { class, spec, sit, lines = { { text, source } } }, sorted by class and tree.
function M.Run(LV, withTalents, drop)   -- drop: { [spell name] = true } left out of the spellbook
  local _, BASE = session({})
  local out = {}
  local classes = {}
  for c in pairs(BASE.Data.PLAY) do classes[#classes + 1] = c end
  table.sort(classes)
  for _, class in ipairs(classes) do
    local L = BASE.Data.LEARN[class]
    for ti, key in ipairs(L.trees) do
      if BASE.Data.PLAY[class].specs[key] then
        local groups = {}
        for i, s in ipairs(BASE.Data.SPECS[class]) do groups[i] = { groupID = 900 + i, displayName = s.name, orderIndex = i - 1, skillLineID = s.skill } end
        local names, tal = {}, {}
        local fill; for n, t in pairs(L.talents) do if t.tree == ti and t.tier == 1 and (not fill or n < fill) then fill = n end end
        names[L.talents[fill].id] = fill
        tal[1] = { 1, 900 + ti, math.max(1, math.min(LV - 9, 20)), L.talents[fill].id }
        local bought = {}
        if withTalents then
          local tn = {}
          for n, t in pairs(L.talents) do if t.tree == ti and n ~= fill and BASE.Ideal.TierLevel(t.tier) <= LV then tn[#tn + 1] = n end end
          table.sort(tn)
          for _, n in ipairs(tn) do
            local t = L.talents[n]
            names[t.id] = n; tal[#tal + 1] = { #tal + 1, 900 + ti, t.max or 1, t.id }; bought[n] = true
          end
        end
        local book = {}
        for n, ranks in pairs(L.spells) do
          local from = L.from and L.from[n] or 0
          local races = L.races and L.races[n]
          local isTalent = L.talents[n] ~= nil
          local ok = ranks[1] and math.max(ranks[1][2], from) <= LV and not races
          if ok and isTalent then ok = bought[n] == true end
          if ok and not isTalent then ok = L.how[n] ~= nil end
          if ok and drop and drop[n] then ok = false end
          if ok then book[#book + 1] = { 70000 + #book, n, 1, false, '', LOC[class] } end
        end
        table.sort(book, function(a, b) return a[2] < b[2] end)
        for i, b in ipairs(book) do b[1] = 70000 + i end
        local W, CI = session({ class = class, classLoc = LOC[class], level = LV, groups = groups, talents = tal, names = names, book = book, ranged = { 2, 19 } })
        local m = CI.Kit.Current()
        -- the spec as it opens (Feral: Bear Form until Cat Form is known), then each form's own steps
        local modes = { { key, nil } }
        for mode, spec in pairs(BASE.Data.PLAY[class].specs[key].modeSpecs or {}) do modes[#modes + 1] = { spec, mode } end
        for _, md in ipairs(modes) do
          for _, sit in ipairs(CI.Situation.KEYS) do
            CI.Situation.Choose(sit)
            local o = CI.Play.Build(m, md[2])
            local lines = {}
            for _, l in ipairs(o.lines or {}) do lines[#lines + 1] = { text = l.text, source = l.source or '?' } end
            out[#out + 1] = { class = class, spec = md[1], sit = sit, lines = lines }
            CI.Situation.override = nil
          end
        end
      end
    end
  end
  return out
end

function M.Line(r)
  local t = {}
  for i, l in ipairs(r.lines) do t[#t + 1] = i .. '. ' .. l.text .. ' [' .. l.source .. ']' end
  return r.class .. '|' .. r.spec .. '|' .. r.sit .. '|' .. table.concat(t, ' ')
end

if arg and arg[0] and arg[0]:find('dump_steps%.lua$') then
  local LV = tonumber(arg[1]) or 30
  for _, r in ipairs(M.Run(LV, arg[2] == 'talents')) do print(M.Line(r)) end
end
return M
