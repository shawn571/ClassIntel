local ADDON, CI = ...
-- ClassIntel / Core / Play.lua                                                             (M3)
--
-- PURPOSE
--   "How to play right now" (FR-NOW): the steps for the character's spec at its level. The spec's steps
--   (Data/<Class>Play.lua) are trimmed to the spells the player knows (FR-NOW-2), then the situation (D-020,
--   Core/Situation.lua: Questing, Tough enemy, Several enemies, Dungeon: trash, Dungeon: boss) picks the steps
--   tagged for it. Below 10 or without a
--   spec: the class's starter steps (FR-NOW-5). At level 60 with BiSIntel loaded: only a button to open it
--   (FR-NOW-7, D-002 Q-03). A class with no play data: a plain line.
--     Pl.Build(model, mode) -> { state = 'list' | 'bis' | 'unsupported', kind = 'spec' | 'starter' | 'nospec',
--       specName, level, test, sit, sitReason, sitAuto, sitOver (D-020), dropped = { spells the short
--       fight left out }, toggle = 'form' | nil (Feral's Cat / Bear), mode, lines = { { text, source, guide } },
--       missing = number of level 60 list spells not known yet,
--       variant = 'base' | a variant key, variantLabel, change = { verb = 'gained' | 'lost', talent } | nil,
--       ideal = the best variant at this level, items = what the steps lack (Core/Ideal.lua, D-019),
--       showIdeal = true when the lines are the ideal steps (a line then has missing = true when not learned) }
--   The variant (D-014): the spec's `variants` (Data/<Class>Play.lua) in order, the first whose talents are all
--   bought (Core/Kit.lua spec.bought); else 'base'. A step with `vs` shows only in those variants. The variant is
--   saved per character (Store); when it differs from the saved one, `change` names the talent that made it.
--   Nothing here acts for the player (NFR-01): opening BiSIntel is the player's own click.

CI = CI or {}
local P = CI.Platform
assert(P and P.Game and CI.Data and CI.Kit, 'load order: Platform/Game, Data/*, Core/Kit, Core/Play')
local G = P.Game

local Pl = {}
CI.Play = Pl
Pl.MAX = 7
Pl.MAX_TAC = 3   -- D-041: at most 3 steps for one situation (Data/SituationSteps.lua), not counted in MAX
Pl.mode = nil                 -- 'cat' | 'bear' (Feral's form buttons); nil = the first. Situations: Core/Situation.lua
Pl.BIS_LEVEL = 60

local MODES = { form = { 'cat', 'bear' } }      -- D-020: the situations replace One enemy / Several and Alone / In a group
Pl.MODES = MODES
local MODE_SPELL = { cat = 'Cat Form', bear = 'Bear Form' }   -- D-046 fix 1: the form a mode needs

local function knownNames(m)
  local out, ranks = {}, {}
  for _, a in ipairs(m.abilities or {}) do out[a.name] = true; ranks[a.name] = a.rank end
  return out, ranks
end

--- D-041 fix 1: the spell and talent names a step's text says (Data/Learn.lua names), longest first, whole words
--- only, so "Lesser Heal" is not also read as "Heal". Cached per class.
--- D-043 fix 2: a spell named in another form counts as that spell: what a Create, Conjure or Summon spell makes
--- ("Soulstone", "Healthstones", "Voidwalker" name Create Soulstone, Create Healthstone, Summon Voidwalker).
local namesCache, aliasCache = {}, {}
Pl.MAKES = { 'Create ', 'Conjure ', 'Summon ' }
local function classNames(class)
  if namesCache[class] then return namesCache[class], aliasCache[class] end
  local L = CI.Data.LEARN and CI.Data.LEARN[class]
  local list, alias, real = {}, {}, {}
  for n in pairs(L and L.spells or {}) do list[#list + 1] = n; real[n] = true end
  for n in pairs(L and L.talents or {}) do if not (L.spells and L.spells[n]) then list[#list + 1] = n; real[n] = true end end
  -- D-043 fix 3: a proc or effect named in a step stands for the spell or talent that gives it (Data/StepTexts.lua)
  for form, n in pairs(CI.Data.NAME_FORMS and CI.Data.NAME_FORMS[class] or {}) do
    if not real[form] then alias[form] = n; list[#list + 1] = form end
  end
  for n in pairs(L and L.spells or {}) do
    for _, pre in ipairs(Pl.MAKES) do
      if n:sub(1, #pre) == pre then
        local thing = n:sub(#pre + 1)
        for _, form in ipairs({ thing, thing .. 's' }) do
          if not real[form] and not alias[form] then alias[form] = n; list[#list + 1] = form end
        end
      end
    end
  end
  table.sort(list, function(a, b) if #a ~= #b then return #a > #b end return a < b end)
  namesCache[class], aliasCache[class] = list, alias
  return list, alias
end
-- D-043: an apostrophe is not part of a word at a name's edge, so "Fire Nova's" names Fire Nova
local function isWordChar(c) return c ~= '' and c:find('%w') ~= nil end
function Pl.Named(class, text, extra)
  local out, work, got = {}, text or '', {}
  local list, alias = classNames(class)
  if extra and #extra > 0 then           -- the step's own spells count as names (Binding Heal is not in Data/Learn.lua)
    local have, merged = {}, {}
    for _, n in ipairs(list) do have[n] = true; merged[#merged + 1] = n end
    for _, n in ipairs(extra) do if not have[n] then merged[#merged + 1] = n end end
    table.sort(merged, function(a, b) if #a ~= #b then return #a > #b end return a < b end)
    list = merged
  end
  for _, n in ipairs(list) do
    local from, seen = 1, false
    while true do
      local a, b = work:find(n, from, true)
      if not a then break end
      if not isWordChar(work:sub(a - 1, a - 1)) and not isWordChar(work:sub(b + 1, b + 1)) then
        local name = alias[n] or n
        if not seen and not got[name] then out[#out + 1] = name; got[name] = true end
        seen = true
        work = work:sub(1, a - 1) .. string.rep('#', b - a + 1) .. work:sub(b + 1)   -- every use, so no shorter name matches inside it
      end
      from = b + 1
    end
  end
  return out
end
function Pl.ResetNames() namesCache, aliasCache = {}, {} end

--- A step shows only when one of its spells can be used now (D-019 point 1): known by name in the spellbook or by
--- IsPlayerSpell on a rank (Core/Ideal.lua), a talent's spell only with the point bought, and a step with minRank
--- only from that rank of its first spell.
local function fits(step, known, sit, variant, ctx)
  local Si = CI.Situation
  if Si then
    if not Si.Of(step, ctx and ctx.class)[sit] then return false end
  elseif step.when and step.when ~= sit then return false end
  if step.vs and not step.vs[variant] then return false end
  local ex = ctx and ctx.extras or {}
  if step.with and not ex[step.with] then return false end           -- D-022: a step for a talent on top of the build
  if step.without and ex[step.without] then return false end
  local Id = CI.Ideal
  -- D-046: a step only until the player has another spell (Searing Totem for several enemies until Magma Totem)
  if step.notKnown then
    local has = known[step.notKnown] == true
    if Id and ctx then has = Id.Known(ctx.class, step.notKnown, known, ctx.bought) end
    if has then return false end
  end
  if not step.spells then return true end
  for i, n in ipairs(step.spells) do
    local ok = known[n] == true
    if Id and ctx then ok = Id.Known(ctx.class, n, known, ctx.bought) end
    if ok and i == 1 and step.minRank then
      local r = ctx and ctx.ranks[n] or nil
      if Id and ctx then r = math.max(r or 0, Id.KnownRank(ctx.class, n) or 0) end
      ok = (r or 0) >= step.minRank
    end
    if ok then return true end
  end
  return false
end
Pl.Fits = fits

local usable
usable = function(n, known, ctx)
  -- a talent with no spell of its own (Improved Slam, Eclipse): bought, as the variants read it
  local L = ctx and CI.Data.LEARN and CI.Data.LEARN[ctx.class]
  -- D-046 ruling: a demon's spell (Data/Learn.lua `demon`, D-045) is usable once that demon's summon is known; the
  -- player can't read the demon's own book from here, so the step says what the demon does once it is out
  if L and L.demon and L.demon[n] then
    for _, dm in ipairs(L.demons or {}) do
      if dm.key == L.demon[n] then
        for _, sm in ipairs(dm.summon) do if usable(sm, known, ctx) then return true end end
      end
    end
    return false
  end
  if L and L.talents and L.talents[n] then
    if known[n] == true or (ctx.bought ~= nil and ctx.bought[n] == true) then return true end
    if not (L.spells and L.spells[n]) then return false end
  end
  local Id = CI.Ideal
  if Id and ctx then return Id.Known(ctx.class, n, known, ctx.bought) end
  return known[n] == true
end

--- D-041 fix 1: the text a fitting step shows. Every spell its text names (Pl.Named, the step's own spells counted
--- as names too) must be usable, except the step's opt names; else the first of its alts (a text, or { text, opt })
--- whose named spells all are; else nil (the step is hidden).
local function textOf(step, known, ctx)
  local class = ctx and ctx.class
  local function ok(text, opt)
    local skip = {}
    for _, n in ipairs(step.opt or {}) do skip[n] = true end
    for _, n in ipairs(opt or {}) do skip[n] = true end
    for _, n in ipairs(Pl.Named(class, text, step.spells)) do
      if not skip[n] and not usable(n, known, ctx) then return false end
    end
    return true
  end
  if ok(step.text) then return step.text end
  for _, a in ipairs(step.alts or {}) do
    local t, o = a, nil
    if type(a) == 'table' then t, o = a.text, a.opt end
    if ok(t, o) then return t end
  end
  return nil
end
Pl.TextOf = textOf
Pl.Usable = usable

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

--- The variant of a spec definition for the bought talents: key, the variant (nil for 'base').
function Pl.Variant(def, bought)
  bought = bought or {}
  for _, v in ipairs(def and def.variants or {}) do
    local all = true
    for _, n in ipairs(v.needs) do if not bought[n] then all = false; break end end
    if all then return v.key, v end
  end
  return 'base', nil
end

--- D-022: the talents on top of the build that change a step (Wand Specialization), bought: { key = true }, labels.
function Pl.Extras(def, bought)
  bought = bought or {}
  local on, labels = {}, {}
  for _, e in ipairs(def and def.extras or {}) do
    local all = true
    for _, n in ipairs(e.needs) do if not bought[n] then all = false; break end end
    if all then on[e.key] = true; labels[#labels + 1] = e.label end
  end
  return on, labels
end

-- a saved build key is the variant, then '+' and each extra on top (base+wandspec)
local function needsOf(def, key)
  local out = {}
  for part in string.gmatch(key or '', '[^+]+') do
    for _, v in ipairs(def.variants or {}) do if v.key == part then for _, n in ipairs(v.needs) do out[#out + 1] = n end end end
    for _, v in ipairs(def.extras or {}) do if v.key == part then for _, n in ipairs(v.needs) do out[#out + 1] = n end end end
  end
  return out
end

--- What changed between the saved variant and this one: the first talent the new one needs that the old did
--- not (gained), else the first the old one needed that the new one does not (lost).
local function changeOf(def, old, new)
  local o, n = needsOf(def, old), needsOf(def, new)
  local inO, inN = {}, {}
  for _, t in ipairs(o) do inO[t] = true end
  for _, t in ipairs(n) do inN[t] = true end
  for _, t in ipairs(n) do if not inO[t] then return { verb = 'gained', talent = t } end end
  for _, t in ipairs(o) do if not inN[t] then return { verb = 'lost', talent = t } end end
  return nil
end

Pl.change = nil    -- { spec, verb, talent }: kept for the session once seen, until the variant changes again

local function noteVariant(specKey, def, key)
  local S = CI.Store
  local saved = S and S.Variant and S.Variant(specKey)
  if saved ~= nil and saved ~= key then
    local c = changeOf(def, saved, key)
    Pl.change = c and { spec = specKey, verb = c.verb, talent = c.talent } or nil
  end
  if saved ~= key and S and S.SetVariant then S.SetVariant(specKey, key) end
  if Pl.change and Pl.change.spec ~= specKey then Pl.change = nil end
  return Pl.change
end

function Pl.Build(m, mode)
  local p = m.player or {}
  local level = tonumber(p.level) or 0
  local data = CI.Data.PLAY and CI.Data.PLAY[p.class]
  local out = { level = level, lines = {}, missing = 0, dropped = {} }
  if not data then out.state = 'unsupported'; return out end
  local known, ranks = knownNames(m)
  local sp = m.spec or {}
  local ctx = { class = p.class, bought = sp.state == 'found' and sp.bought or nil, ranks = ranks }
  local def = sp.state == 'found' and data.specs[sp.key] or nil
  -- D-020: the situation (picked for the player out of combat, or their own pick)
  local Si = CI.Situation
  local sit, reason, auto, over = 'quest', 'quest', 'quest', false
  if Si then sit, reason, auto, over = Si.Current(); Si.level = level end
  out.sit, out.sitReason, out.sitAuto, out.sitOver = sit, reason, auto, over
  -- the form buttons: a spec may swap its steps by them (Feral: Cat Form or Bear Form, def.modeSpecs)
  out.toggle = def and def.toggle == 'form' and 'form' or nil
  local modes = out.toggle and MODES[out.toggle] or {}
  -- D-041 ruling: talents that point to tanking open the dungeon situations in Bear Form steps. A form the player
  -- picks holds, except that moving into a dungeon situation with a tanking build opens it in Bear Form again.
  local tankOpen = sp.setup == 'tanking' and (sit == 'trash' or sit == 'boss')
  if not mode and Pl.mode and (Pl.modeSit == sit or not tankOpen) then mode = Pl.mode end
  if out.toggle and mode ~= modes[1] and mode ~= modes[2] then
    mode = tankOpen and 'bear' or modes[1]
    -- D-046 fix 1: open the first form the player has (Bear Form comes at 10, Cat Form at 20 on Forever)
    local Id = CI.Ideal
    local function has(k)
      local n = MODE_SPELL[k]
      if not n then return true end
      if Id then return Id.Known(p.class, n, known, ctx.bought) end
      return known[n] == true
    end
    if not has(mode) then for _, k in ipairs(modes) do if has(k) then mode = k; break end end end
  end
  if not out.toggle then mode = nil end
  out.mode = mode
  local defKey = sp.key
  if def and def.modeSpecs and def.modeSpecs[mode] and data.specs[def.modeSpecs[mode]] then
    defKey = def.modeSpecs[mode]; def = data.specs[defKey]
  end
  if def then
    out.kind, out.specName = 'spec', sp.name
    if level >= Pl.BIS_LEVEL and G.AddonLoaded('BiSIntel') then out.state = 'bis'; return out end
    local rot = CI.Data.ROTATIONS and CI.Data.ROTATIONS[p.class] and CI.Data.ROTATIONS[p.class][defKey]
    out.test = rot and rot.test == true or false
    out.guideOnly = def.noList == true                             -- no WoWSims list: guide steps only
    out.missing = missing(rot, def.skip, known)
    local v
    out.variant, v = Pl.Variant(def, sp.bought)
    out.variantLabel = v and v.label or nil
    local labels
    ctx.extras, labels = Pl.Extras(def, sp.bought)
    local buildKey = out.variant
    for _, e in ipairs(def.extras or {}) do if ctx.extras[e.key] then buildKey = buildKey .. '+' .. e.key end end
    if #labels > 0 then
      local L = CI.L
      local all = table.concat(labels, ', ')
      out.variantLabel = out.variantLabel and string.format(L.PLAY_WITH, out.variantLabel, all) or string.format(L.PLAY_WITH_ONLY, all)
    end
    out.extras = ctx.extras
    local c = noteVariant(defKey, def, buildKey)
    out.change = c and { verb = c.verb, talent = c.talent } or nil
  else
    out.kind = (sp.state == 'below10' or level < 10) and 'starter' or 'nospec'
  end
  local stepMode = sit
  local steps = Pl.WithBand(def and def.steps or data.starter, p.class, level)
  local Id = CI.Ideal
  if def and Id then                                               -- D-019: the ideal for the level
    local r = Id.Compute(m, def, p.class, sp.key, stepMode, out.variant, ctx.extras)
    out.ideal, out.items, out.idealExtras = r.ideal, r.items, r.extras
  end
  if def and Id and Pl.showIdeal then
    out.showIdeal = true
    local free, tacs = 0, 0
    for _, e in ipairs(Id.Steps(m, def, p.class, sp.key, stepMode, out.ideal, out.idealExtras)) do
      local st = e.step
      -- D-046: past the 7 steps, only tactics and free steps still come in (they don't count), wherever they stand
      if #out.lines - free < Pl.MAX or st.tac or st.free then
        if st.tac then tacs = tacs + 1 end
        if st.free or st.tac then free = free + 1 end
        if not (st.tac and tacs > Pl.MAX_TAC) then out.lines[#out.lines + 1] = { tac = st.tac, text = st.text, source = st.source, guide = st.guide and data.GUIDES[st.guide], missing = e.missing, note = st.noteKey and CI.L and CI.L[st.noteKey], wand = st.wand } end
      end
    end
  else
    local free, tacs = 0, 0
    local wandless = Pl.WAND_CLASSES[p.class] and G.HasWand() == false
    for _, st in ipairs(steps) do
      -- D-046: past the 7 steps, only tactics and free steps still come in (they don't count), wherever they stand
      local full = #out.lines - free >= Pl.MAX
      local text = (not full or st.tac or st.free) and fits(st, known, stepMode, out.variant or 'base', ctx) and textOf(st, known, ctx) or nil
      if full and text == nil then text = false end   -- a counted step past the limit: neither shown nor "left out"
      -- D-041 fix 5: no wand in the ranged slot (E-22 says so for sure): a step that uses one is left out; the
      -- note above the steps says to get one
      if text and st.wand and wandless then text = st.noWand; out.noWand = true end   -- noWand: Data/StepTexts.lua
      if text and st.tac then tacs = tacs + 1; if tacs > Pl.MAX_TAC then text = false end end
      if text then
        if st.free or st.tac then free = free + 1 end
        out.lines[#out.lines + 1] = { tac = st.tac, spells = st.spells, text = text, source = st.source, guide = st.guide and data.GUIDES[st.guide], note = st.noteKey and CI.L and CI.L[st.noteKey], wand = st.wand and not wandless or nil }
      elseif text == nil and not full and Si and Si.SHORT[sit] and Si.Dropped(st, p.class) and Si.Of(st, p.class, true)[sit] then
        -- D-020: a step the short fight leaves out (sim); named under the steps when the player could use it
        local alt = { spells = st.spells, vs = st.vs, minRank = st.minRank }
        if fits(alt, known, 'boss', out.variant or 'base', ctx) then out.dropped[#out.dropped + 1] = st.spells[1] end
      end
    end
  end
  -- D-041 fix 3: a spell another shown step uses is not "left out"
  if #out.dropped > 0 then
    local shown = {}
    for _, l in ipairs(out.lines) do
      for _, n in ipairs(l.spells or {}) do shown[n] = true end
      for _, n in ipairs(Pl.Named(p.class, l.text, l.spells)) do shown[n] = true end
    end
    local keep = {}
    for _, n in ipairs(out.dropped) do if not shown[n] then keep[#keep + 1] = n end end
    out.dropped = keep
  end
  -- D-022: a class that can use a wand, steps that use one, and no wand in the ranged slot (E-22): say so
  if Pl.WAND_CLASSES[p.class] then
    local uses = false
    for _, l in ipairs(out.lines) do if l.wand then uses = true; break end end
    if uses and G.HasWand() == false then out.noWand = true end
  end
  out.state = 'list'
  return out
end

--- D-028: the leveling model's winner (Data/BandSim.lua, made by tools/levelsim/bandsim.py export) goes first, as a
--- sim step for its situations, only for the level band it was run for. bandsim exports only a winner that held
--- at every gear level, travel distance and pull size, and that the guides agree with; the rest stays guide steps.
function Pl.WithBand(steps, class, level)
  local B = CI.Data.BANDSIM
  if type(B) ~= 'table' or not level then return steps end
  local L = CI.L
  local out
  for _, b in pairs(B) do
    if type(b) == 'table' and level >= (b.lo or 99) and level <= (b.hi or 0) then
      for _, st in ipairs(b.steps or {}) do
        if st.class == class then
          out = out or {}
          out[#out + 1] = { sits = st.sits, spells = st.spells, text = string.format(L.PLAY_BAND_SIM, st.way), source = 'sim', band = true }
        end
      end
    end
  end
  if not out then return steps end
  for _, st in ipairs(steps or {}) do out[#out + 1] = st end
  return out
end

Pl.WAND_CLASSES = { MAGE = true, WARLOCK = true, PRIEST = true }   -- D-022: the classes that can use a wand
Pl.showIdeal = false        -- D-019 point 4: the page's "Show the ideal rotation" toggle

function Pl.Reset() Pl.mode = nil; Pl.modeSit = nil; Pl.change = nil; Pl.showIdeal = false end
