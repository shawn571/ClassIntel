local ADDON, CI = ...
-- ClassIntel / Core / Ideal.lua                                                      (D-019)
--
-- PURPOSE
--   "Your rotation now, and the ideal one": the best steps the character could have at its level, and what is
--   missing from them.
--     Id.Known(class, name, known, bought) -> true when the spell is known: its name is in the spellbook (which
--       lists a talent's spell only once bought), or IsPlayerSpell knows one of its ranks (Data/Learn.lua); on that
--       path a spell a talent teaches also needs the talent bought, when talents were read. Id.KnownRank(class, name) -> the highest rank IsPlayerSpell knows, or nil.
--     Id.Compute(m, def, class, specKey, mode, current) -> { ideal = variant key, items = { up to Id.MAX } }
--       item = { kind = 'talent' | 'spell', name, now = true | false, level, tier, treeName, source = 'game' | 'sim' }
--   The ideal for the level: in the spec's variants (in order, best first), the first whose talents are all in the
--   player's main tree (D-019 point 6: never another tree) and are bought or reachable now: a talent of tier t
--   needs 5 * (t - 1) points in its tree first, and points come one a level from 10 (level = 10 + 5 * (t - 1)).
--   Items, most important first (point 3): the talents of the ideal variant not bought (now); the talents of the
--   next better variant (comes at level N); then the steps of the ideal variant whose spells are not known: a
--   trainer spell learnable now, or a talent spell of the main tree; last, the soonest spell to come. At most
--   Id.MAX. Learn levels: the trainer's own (saved visit, game) win over Data/Learn.lua (sim).

CI = CI or {}
local P = CI.Platform
assert(P and P.Game and CI.Data, 'load order: Platform/Game, Data/*, Core/Ideal')
local G = P.Game

local Id = {}
CI.Ideal = Id
Id.MAX = 2
Id.FIRST_TALENT_LEVEL = 10
Id.PER_TIER = 5

local function learn(class) return CI.Data.LEARN and CI.Data.LEARN[class] end

--- The level a talent of this tier first opens (one point a level from 10; 5 points per tier).
function Id.TierLevel(tier) return Id.FIRST_TALENT_LEVEL + Id.PER_TIER * ((tonumber(tier) or 1) - 1) end

local function mainTree(L, specKey)
  for i, k in ipairs(L.trees or {}) do if k == specKey then return i end end
  return nil
end

--- The trainer's level for a spell (rank 1 = the lowest), from the saved visit (game), or nil.
local function trainerLevel(name)
  local S = CI.Store
  local saved = S and S.Trainer and S.Trainer()
  local best
  for _, r in ipairs(saved and saved.rows or {}) do
    local lvl = tonumber(r.l)
    if r.n == name and lvl and lvl > 0 and (not best or lvl < best) then best = lvl end
  end
  return best
end

--- The level a spell is first learned, and its source: 'game' (trainer) or 'list' (ClassIntel's list, Data/Learn.lua).
function Id.LearnLevel(class, name)
  local t = trainerLevel(name)
  if t then return t, 'game' end
  local L = learn(class)
  local ranks = L and L.spells and L.spells[name]
  -- D-041 fix 2: the Forever pages' first level (Data/Learn.lua from) wins over an earlier WoWSims rank row, the
  -- same rule Core/Trainer.lua's Due uses (Ferocious Bite: a rank row at 24, learned at 32)
  if ranks and ranks[1] then return math.max(ranks[1][2], L.from and L.from[name] or 0), 'list' end
  return nil
end

--- D-038: how the player learns a spell ('trainer', 'quest', 'book', 'other', 'start' or nil when the Forever
--- pages don't list it), and whether their race can have it at all (Data/Learn.lua races, howRace).
function Id.How(class, name)
  local L = learn(class)
  if not L then return nil, true end
  local race = CI.Platform and CI.Platform.Player and CI.Platform.Player().race
  local races = L.races and L.races[name]
  local ok = not races
  if races then for _, r in ipairs(races) do if r == race then ok = true end end end
  local how = L.how and L.how[name]
  local hr = L.howRace and L.howRace[name]
  if hr and race and hr[race] then how = hr[race] end
  return how, ok
end

function Id.KnownRank(class, name)
  local L = learn(class)
  local ranks = L and L.spells and L.spells[name]
  local best
  for i, r in ipairs(ranks or {}) do if G.Known(r[1]) == true then best = i end end
  return best
end

function Id.Known(class, name, known, bought)
  local L = learn(class)
  local tal = L and L.talents and L.talents[name]
  -- the spellbook lists a talent's spell only once its point is bought (E-03, E-06), so a name there is enough;
  -- IsPlayerSpell is asked only for a spell not in the book, and for a talent's spell only with the point bought
  if known and known[name] then return true end
  if tal and bought and next(bought) ~= nil and not bought[name] then return false end
  return Id.KnownRank(class, name) ~= nil
end

local function stepFits(step, mode, variant, class, extras)
  local Si = CI.Situation                                      -- D-020: mode is the situation
  if Si then
    if not Si.Of(step, class)[mode] then return false end
  elseif step.when and step.when ~= mode then return false end
  if step.vs and not step.vs[variant] then return false end
  extras = extras or {}
  if step.with and not extras[step.with] then return false end       -- D-022: a talent on top of the build
  if step.without and extras[step.without] then return false end
  return true
end

--- Can the player have this talent now (in the main tree, tier open at this level)?
local function reachable(tal, main, level) return tal and tal.tree == main and Id.TierLevel(tal.tier) <= level end

function Id.Compute(m, def, class, specKey, mode, current, extras)
  local L = learn(class)
  local out = { items = {} }
  if not (L and def) then return out end
  local main = mainTree(L, specKey)
  if not main then return out end
  local level = tonumber(m.player and m.player.level) or 0
  local bought = m.spec and m.spec.bought or {}
  local known = {}
  for _, a in ipairs(m.abilities or {}) do known[a.name] = true end
  local treeName = m.spec and m.spec.name or specKey
  local variants = def.variants or {}
  -- the in-tree variants, best first; each with the level its last missing talent opens
  local inTree, curIdx = {}, #variants + 1
  for i, v in ipairs(variants) do
    if v.key == current then curIdx = i end
    local ok, opens = true, 0
    for _, n in ipairs(v.needs) do
      local tal = L.talents[n]
      if not (tal and tal.tree == main) then ok = false; break end
      if not bought[n] then opens = math.max(opens, Id.TierLevel(tal.tier)) end
    end
    if ok then inTree[#inTree + 1] = { idx = i, v = v, opens = opens } end
  end
  local ideal, idealIdx = 'base', #variants + 1
  for _, e in ipairs(inTree) do
    if e.opens <= level then ideal, idealIdx = e.v.key, e.idx; break end
  end
  if curIdx < idealIdx then ideal, idealIdx = current, curIdx end     -- the build already beats it: say nothing
  out.ideal = ideal
  local items, named = {}, {}
  local function add(it) if not named[it.name] then named[it.name] = true; items[#items + 1] = it end end
  local function talentItem(n, now)
    local tal = L.talents[n]
    add({ kind = 'talent', name = n, now = now, tier = tal.tier, treeName = treeName, level = Id.TierLevel(tal.tier), source = 'sim' })
  end
  -- 1. the ideal variant's talents not bought yet
  for _, e in ipairs(inTree) do
    if e.idx == idealIdx then for _, n in ipairs(e.v.needs) do if not bought[n] then talentItem(n, true) end end end
  end
  -- 2. the next better variant, the soonest to open
  local nextB
  for _, e in ipairs(inTree) do
    if e.idx < idealIdx and e.opens > level and (not nextB or e.opens < nextB.opens) then nextB = e end
  end
  if nextB then for _, n in ipairs(nextB.v.needs) do if not bought[n] then talentItem(n, false) end end end
  -- D-022: a talent on top of the build (Wand Specialization) the player can take now in the main tree
  out.extras = {}
  for k, v in pairs(extras or {}) do out.extras[k] = v end
  for _, e in ipairs(def.extras or {}) do
    local ok, missing = true, {}
    for _, n in ipairs(e.needs) do
      if not bought[n] then
        if reachable(L.talents[n], main, level) then missing[#missing + 1] = n else ok = false; break end
      end
    end
    if ok then
      out.extras[e.key] = true
      for _, n in ipairs(missing) do talentItem(n, true) end
    end
  end
  -- 3. the ideal variant's steps whose spells are not known: learnable now first, then the soonest to come
  local soon
  for _, st in ipairs(def.steps or {}) do
    if st.spells and stepFits(st, mode, ideal, class, out.extras) then
      local any = false
      for _, s in ipairs(st.spells) do if Id.Known(class, s, known, bought) then any = true; break end end
      if not any then
        local s = st.spells[1]
        local tal = L.talents[s]
        if tal then
          if reachable(tal, main, level) then talentItem(s, true) end      -- another tree: never recommended
        else
          local lvl, src = Id.LearnLevel(class, s)
          local how, raceOk = Id.How(class, s)                            -- D-038: never another race's spell
          if how and how ~= 'trainer' and how ~= 'start' then src = 'list' else how = nil end
          if not raceOk then lvl = nil end
          if lvl and lvl <= level then add({ kind = 'spell', name = s, now = true, level = lvl, source = src, how = how })
          elseif lvl and (not soon or lvl < soon.level) then soon = { kind = 'spell', name = s, now = false, level = lvl, source = src, how = how } end
        end
      end
    end
  end
  if soon then add(soon) end
  for i = 1, math.min(Id.MAX, #items) do out.items[i] = items[i] end
  return out
end

--- The ideal steps (point 4): the ideal variant's steps for this mode whose spells the player has, or could have
--- at this level; each with missing = true when none of its spells is known.
function Id.Steps(m, def, class, specKey, mode, ideal, extras)
  local L = learn(class)
  local out = {}
  if not def then return out end
  local main = L and mainTree(L, specKey)
  local level = tonumber(m.player and m.player.level) or 0
  local bought = m.spec and m.spec.bought or {}
  local known = {}
  for _, a in ipairs(m.abilities or {}) do known[a.name] = true end
  for _, st in ipairs(def.steps or {}) do
    if stepFits(st, mode, ideal or 'base', class, extras) then
      local has, could = not st.spells, false
      for _, s in ipairs(st.spells or {}) do
        if Id.Known(class, s, known, bought) then has = true; break end
        local tal = L and L.talents[s]
        if tal then could = could or reachable(tal, main, level)
        else local lvl = Id.LearnLevel(class, s); could = could or (lvl ~= nil and lvl <= level) end
      end
      if has or could then out[#out + 1] = { step = st, missing = not has } end
    end
  end
  return out
end

--- The note above the steps (D-019 point 3), from Compute's items; nil when nothing is missing.
function Id.Text(items, noWand)
  local L = CI.L
  local parts = {}
  if noWand then parts[1] = L.IDEAL_NO_WAND end              -- D-022 point 3
  for _, it in ipairs(items or {}) do
    if it.kind == 'talent' and it.now then
      parts[#parts + 1] = string.format(L.IDEAL_TALENT_NOW, it.name, it.treeName, it.tier, it.name)
    elseif it.kind == 'talent' then
      parts[#parts + 1] = string.format(L.IDEAL_TALENT_LATER, it.name, it.treeName, it.tier, it.level)
    elseif it.now and it.how then parts[#parts + 1] = string.format(L.IDEAL_SPELL_FROM[it.how], it.name)   -- D-038
    elseif it.now then parts[#parts + 1] = string.format(L.IDEAL_SPELL_NOW, it.name)
    else parts[#parts + 1] = string.format(L.IDEAL_SPELL_LATER, it.name, it.level) end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, ' ')
end

--- The note's tooltip: for each item, what it does, how to get it, and the source.
function Id.Tip(items, class, noWand)
  local L = CI.L
  local D = CI.Data[class]
  local tip = {}
  if noWand then
    tip[#tip + 1] = { text = L.IDEAL_TIP_WAND_WHAT }
    tip[#tip + 1] = { text = L.IDEAL_TIP_SRC_WAND, r = 0.6, g = 0.61, b = 0.65 }
  end
  for _, it in ipairs(items or {}) do
    tip[#tip + 1] = { text = it.name }
    local a = D and D.abilities and D.abilities[it.name]
    if a then tip[#tip + 1] = { text = a[2] }
    elseif it.kind == 'talent' then tip[#tip + 1] = { text = string.format(L.IDEAL_TIP_TALENT_WHAT, it.treeName, it.tier) } end
    if it.kind == 'talent' then
      tip[#tip + 1] = { text = string.format(L.IDEAL_TIP_TALENT_HOW, it.treeName, it.tier, Id.PER_TIER * (it.tier - 1), it.level) }
    elseif it.how then tip[#tip + 1] = { text = string.format(L.TRAINER_TIP_FROM[it.how], it.level) }   -- D-038
    else tip[#tip + 1] = { text = string.format(L.IDEAL_TIP_TRAINER_HOW, it.level) } end
    tip[#tip + 1] = { text = L.IDEAL_TIP_SRC[it.source] or L.IDEAL_TIP_SRC.sim, r = 0.6, g = 0.61, b = 0.65 }
  end
  return tip
end

return Id
