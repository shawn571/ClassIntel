-- ClassIntel / Tests / test_situation.lua: D-020, How to play by situation
local T, F, root = ...
local FU = require('fakeui')

local function session(opts)
  local W = F.new(opts)
  local ui = FU.install(W, opts)
  local CI = F.load(W, 'ClassIntel', root)
  W:fire('ADDON_LOADED', 'ClassIntel')
  W:fire('PLAYER_LOGIN')
  return W, CI, ui
end
local function steps(CI)
  local out = {}
  for _, r in ipairs(CI.PlayPage.steps) do if r.button.shown then out[#out + 1] = r.text.text end end
  return out
end
local function has(list, s) for _, x in ipairs(list) do if x:find(s, 1, true) then return true end end return false end
local DUNGEON = { true, 'party' }
-- a target as the fake client takes it: { level, classification, maxHealth, player, creatureType }
local function mob(level, class) return { level, class or 'normal', 100, false, 'Beast' } end

local _, BASE = session()
local Si, PLAY, LEARN = BASE.Situation, BASE.Data.PLAY, BASE.Data.LEARN

T.describe('D-020: the situation is picked for you, out of combat', function()
  local function pick(w) return Si.Auto(w) end
  T.it('no target, alone: Questing', function()
    local k, r = pick({ playerLevel = 20 }); T.eq(k, 'quest'); T.eq(r, 'quest')
  end)
  T.it('alone: elite, rare, rare elite, world boss, a skull and 3+ levels above are a Tough enemy; 2 above is not', function()
    for _, c in ipairs({ { 'elite', 'elite' }, { 'rare', 'rare' }, { 'rareelite', 'rare' }, { 'worldboss', 'skull' } }) do
      local k, r = pick({ playerLevel = 20, target = { level = 20, classification = c[1] } })
      T.eq(k, 'tough'); T.eq(r, c[2])
    end
    local k, r = pick({ playerLevel = 20, target = { level = -1, classification = 'normal' } }); T.eq(k, 'tough'); T.eq(r, 'skull')
    k, r = pick({ playerLevel = 20, target = { level = 23, classification = 'normal' } }); T.eq(k, 'tough'); T.eq(r, 'higher')
    k = pick({ playerLevel = 20, target = { level = 22, classification = 'normal' } }); T.eq(k, 'quest')
  end)
  T.it('another player as the target is ignored', function()
    T.eq((pick({ playerLevel = 20, target = { level = 60, classification = 'elite', player = true } })), 'quest')
  end)
  T.it('in a dungeon with a group: trash, or boss for a world boss, a rare or a skull', function()
    local w = { inInstance = true, instanceType = 'party', inGroup = true, playerLevel = 30 }
    local k, r = pick(w); T.eq(k, 'trash'); T.eq(r, 'dungeon')
    w.target = { level = 31, classification = 'elite' }
    T.eq((pick(w)), 'trash')                      -- every dungeon mob is elite: that alone is not a boss
    for _, t in ipairs({ { 32, 'worldboss' }, { 32, 'rare' }, { 32, 'rareelite' }, { -1, 'elite' } }) do
      w.target = { level = t[1], classification = t[2] }
      k, r = pick(w); T.eq(k, 'boss'); T.eq(r, 'dungeon_boss')
    end
  end)
  T.it('in an instance without a group, or in a group outside one: the solo rules', function()
    T.eq((pick({ inInstance = true, instanceType = 'party', inGroup = false, playerLevel = 30 })), 'quest')
    T.eq((pick({ inInstance = false, instanceType = 'none', inGroup = true, playerLevel = 30,
      target = { level = 30, classification = 'elite' } })), 'tough')
    T.eq((pick({ inInstance = true, instanceType = 'pvp', inGroup = true, playerLevel = 30 })), 'quest')
  end)
  T.it('never reads health: a secret max health changes nothing', function()
    local W, CI = session({ target = mob(20, 'elite') })
    W.env.UnitHealthMax = function() error('health read') end
    W.env.UnitHealth = function() error('health read') end
    CI.Situation.Reset()
    T.eq((CI.Situation.Current()), 'tough')
  end)
end)

T.describe('D-020: the page follows the game, and your own pick holds until the situation changes', function()
  T.it('a dungeon group picks Dungeon: trash and says why; a boss target picks Dungeon: boss', function()
    local W, CI = session({ instance = DUNGEON, group = true })
    W:slash('/classintel', 'play')
    local PP = CI.PlayPage
    T.truthy(PP.sits.trash.on); T.eq(PP.sitWhy.text, CI.L.SIT_WHY.dungeon)
    W:setTarget(mob(26, 'worldboss'))
    T.truthy(PP.sits.boss.on); T.falsy(PP.sits.trash.on)
  end)
  T.it('an elite target alone picks Tough enemy; clearing it goes back to Questing', function()
    local W, CI = session()
    W:slash('/classintel', 'play')
    W:setTarget(mob(24, 'elite'))
    T.truthy(CI.PlayPage.sits.tough.on)
    W:setTarget(nil)
    T.truthy(CI.PlayPage.sits.quest.on)
  end)
  T.it('your pick holds through a redraw, says so, and resets when the situation changes', function()
    local W, CI = session()
    W:slash('/classintel', 'play')
    local PP = CI.PlayPage
    PP.sits.multi.button.scripts.OnClick()
    T.truthy(PP.sits.multi.on)
    T.eq(PP.sitWhy.text, CI.L.SIT_OVER:format(CI.L.SIT.multi))
    W:setTarget(mob(24, 'normal'))                -- still Questing underneath: the pick holds
    T.truthy(PP.sits.multi.on)
    W:setTarget(mob(24, 'elite'))                 -- the situation changed: back to the game's pick
    T.truthy(PP.sits.tough.on); T.falsy(PP.sits.multi.on)
    T.eq(PP.sitWhy.text, CI.L.SIT_WHY.elite)
  end)
  T.it('clicking the picked chip is the same as no pick of your own', function()
    local W, CI = session()
    W:slash('/classintel', 'play')
    CI.PlayPage.sits.quest.button.scripts.OnClick()
    T.eq(CI.PlayPage.sitWhy.text, CI.L.SIT_WHY.quest)
    T.falsy(CI.Situation.override)
  end)
  T.it('in combat the last pick is kept, and the page waits for the fight to end', function()
    local W, CI = session()
    W:slash('/classintel', 'play')
    W:fire('PLAYER_REGEN_DISABLED'); W.combat = true
    W:setTarget(mob(24, 'elite'))
    T.eq((CI.Situation.Current()), 'quest')
    W.combat = false; W:fire('PLAYER_REGEN_ENABLED')
    T.eq((CI.Situation.Current()), 'tough')
  end)
end)

T.describe('D-020: which steps each situation shows', function()
  T.it('every step of every class has at least one situation, and only known ones', function()
    local KEY = {}; for _, k in ipairs(Si.KEYS) do KEY[k] = true end
    for class, data in pairs(PLAY) do
      local lists = { starter = data.starter }
      for key, def in pairs(data.specs) do lists[key] = def.steps end
      for key, list in pairs(lists) do
        for i, st in ipairs(list or {}) do
          local n = 0
          for k in pairs(Si.Of(st, class, true)) do T.truthy(KEY[k], class .. ' ' .. key .. ' ' .. i .. ' ' .. k); n = n + 1 end
          T.truthy(n > 0, class .. ' ' .. key .. ' step ' .. i .. ' has no situation')
          for _, k in ipairs(st.sits or {}) do T.truthy(KEY[k], class .. ' ' .. key .. ' ' .. k) end
        end
      end
    end
  end)
  T.it('a long-fight damage step is in Dungeon: boss but not Questing or Dungeon: trash (sim)', function()
    -- a damage over time that outlasts the short fight, as import_learn.py writes it
    local step = { spells = { 'Death Wish' }, text = 'x', source = 'sim' }
    T.eq(Si.Long('WARRIOR', 'Death Wish')[1], 'cooldown')
    local s = Si.Of(step, 'WARRIOR')
    T.truthy(s.boss); T.truthy(s.tough); T.truthy(s.multi); T.falsy(s.quest); T.falsy(s.trash)
    LEARN.WARRIOR.long['Test Rot'] = { 'dot', 30 }
    BASE.Data.WARRIOR.abilities['Test Rot'] = { 'damage', 'x' }
    s = Si.Of({ spells = { 'Test Rot' } }, 'WARRIOR')
    T.truthy(s.boss); T.falsy(s.quest)
    LEARN.WARRIOR.long['Test Rot'] = nil; BASE.Data.WARRIOR.abilities['Test Rot'] = nil
  end)
  T.it('a long cooldown that is not damage (Shield Wall, Sunder Armor) stays in the short fights', function()
    T.truthy(Si.Of({ spells = { 'Shield Wall' } }, 'WARRIOR').quest)
    T.truthy(Si.Of({ spells = { 'Sunder Armor' } }, 'WARRIOR').trash)
  end)
  T.it('Fury in Questing leaves Death Wish out and names it, labelled sim; Dungeon: boss lists it', function()
    local W, CI = session({ class = 'WARRIOR', classLoc = 'Warrior', level = 60 })
    local view = CI.Play.Build({ player = { class = 'WARRIOR', level = 60 },
      spec = { state = 'found', key = 'fury', name = 'Fury', bought = {} },
      abilities = { { name = 'Bloodthirst' }, { name = 'Whirlwind' }, { name = 'Death Wish' }, { name = 'Heroic Strike' },
        { name = 'Execute' }, { name = 'Battle Shout' }, { name = 'Berserker Rage' } } })
    T.eq(view.sit, 'quest')
    T.truthy(has(view.dropped, 'Death Wish'))
    for _, l in ipairs(view.lines) do T.falsy(l.text:find('Death Wish', 1, true)) end
    CI.Situation.Choose('boss')
    view = CI.Play.Build({ player = { class = 'WARRIOR', level = 60 },
      spec = { state = 'found', key = 'fury', name = 'Fury', bought = {} },
      abilities = { { name = 'Bloodthirst' }, { name = 'Death Wish' } } })
    T.eq(view.sit, 'boss'); T.eq(#view.dropped, 0)
    local any = false
    for _, l in ipairs(view.lines) do if l.text:find('Death Wish', 1, true) then any = true end end
    T.truthy(any)
    T.truthy(CI.L.SIT_DROPPED:find('(sim)', 1, true))
  end)
  T.it('no situation is empty for any spec at level 10, 30 or 60 (trainer spells of that level known)', function()
    local Pl = BASE.Play
    for class, data in pairs(PLAY) do
      local L = LEARN[class]
      for key, def in pairs(data.specs) do
        for _, level in ipairs({ 10, 30, 60 }) do
          local known = {}
          for n, ranks in pairs(L.spells) do if ranks[1][2] <= level then known[n] = true end end
          local variant = (def.variants and def.variants[#def.variants] and 'base') or 'base'
          for _, sit in ipairs(Si.KEYS) do
            local n = 0
            for _, st in ipairs(def.steps) do
              if Pl.Fits(st, known, sit, variant, { class = class, ranks = {} }) then n = n + 1 end
            end
            T.truthy(n > 0, class .. ' ' .. key .. ' at ' .. level .. ': ' .. sit .. ' is empty')
          end
        end
      end
    end
  end)
  T.it('Prot Paladin and Prot Warrior get a tank step in the dungeon only; Holy gets its group steps there', function()
    local function texts(class, key, sit)
      local out = {}
      for _, st in ipairs(PLAY[class].specs[key].steps) do if Si.Of(st, class)[sit] then out[#out + 1] = st.text end end
      return out
    end
    local q, d = texts('PALADIN', 'protection', 'quest'), texts('PALADIN', 'protection', 'trash')
    T.truthy(#d > 0)
    T.truthy(has(d, 'In a dungeon you tank')); T.falsy(has(q, 'In a dungeon you tank'))
    T.truthy(has(texts('WARRIOR', 'protection', 'trash'), 'Thunder Clap'))
    T.falsy(has(texts('WARRIOR', 'protection', 'quest'), 'Thunder Clap and Demoralizing'))
    T.truthy(has(texts('PALADIN', 'holy', 'boss'), 'Lay on Hands'))
    T.falsy(has(texts('PALADIN', 'holy', 'quest'), 'Lay on Hands'))
  end)
  T.it('every guide step names its guide', function()
    for class, data in pairs(PLAY) do
      for key, def in pairs(data.specs) do
        for i, st in ipairs(def.steps) do
          if st.source == 'guide' then T.truthy(st.guide and data.GUIDES[st.guide], class .. ' ' .. key .. ' ' .. i) end
        end
      end
    end
  end)
end)

T.describe('D-020: Druid and Mage by situation', function()
  local function texts(class, key, sit)
    local out = {}
    for _, st in ipairs(PLAY[class].specs[key].steps) do if Si.Of(st, class)[sit] then out[#out + 1] = st.text end end
    return out
  end
  T.it('Fire: Scorch (it builds 5 stacks of Fire Vulnerability, sim) is left out of Questing and trash, kept for a boss', function()
    T.eq(Si.Long('MAGE', 'Scorch')[1], 'stack'); T.eq(Si.Long('MAGE', 'Scorch')[2], 5)
    T.falsy(has(texts('MAGE', 'fire', 'quest'), 'Scorch until'))
    T.falsy(has(texts('MAGE', 'fire', 'trash'), 'Scorch until'))
    T.truthy(has(texts('MAGE', 'fire', 'boss'), 'Scorch until'))
    T.truthy(has(texts('MAGE', 'fire', 'tough'), 'Scorch until'))
  end)
  T.it('Bear: Swipe for several enemies and trash, not a boss; Frost and Balance: Blizzard and Hurricane the same', function()
    T.truthy(has(texts('DRUID', 'feral_bear', 'trash'), 'Swipe')); T.falsy(has(texts('DRUID', 'feral_bear', 'boss'), 'Swipe'))
    T.truthy(has(texts('MAGE', 'frost', 'multi'), 'Blizzard')); T.falsy(has(texts('MAGE', 'frost', 'quest'), 'Blizzard'))
    T.truthy(has(texts('DRUID', 'balance', 'trash'), 'Hurricane')); T.falsy(has(texts('DRUID', 'balance', 'boss'), 'Hurricane'))
  end)
  T.it('Restoration: the alone step only alone; the heals in every situation; no Alone / In a group toggle', function()
    T.truthy(has(texts('DRUID', 'restoration', 'quest'), 'Alone:')); T.falsy(has(texts('DRUID', 'restoration', 'trash'), 'Alone:'))
    T.truthy(has(texts('DRUID', 'restoration', 'boss'), 'Rejuvenation'))
    T.falsy(PLAY.DRUID.specs.restoration.toggle)
  end)
  T.it('the Mage starter: Polymorph for a second enemy only alone', function()
    local function st(sit) local o = {} for _, s in ipairs(PLAY.MAGE.starter) do if Si.Of(s, 'MAGE')[sit] then o[#o + 1] = s.text end end return o end
    T.truthy(has(st('quest'), 'Polymorph')); T.falsy(has(st('trash'), 'Polymorph'))
  end)
end)

T.describe('D-021: the long-fight rule by class fight length, with the guides winning when two agree', function()
  local function step(spell, extra) local s = { spells = { spell } }; for k, v in pairs(extra or {}) do s[k] = v end return s end
  T.it('level bands: below 10 counts as 10, 37 as 30, above 60 as 60', function()
    T.eq(Si.Band(5), 10); T.eq(Si.Band(37), 30); T.eq(Si.Band(60), 60); T.eq(Si.Band(70), 60); T.eq(Si.Band(nil), nil)
  end)
  T.it('Learn.lua: every caster candidate has a verdict per band (sim); Corruption pays in every band', function()
    for _, c in ipairs({ { 'WARLOCK', 'Corruption' }, { 'WARLOCK', 'Bane of Agony' }, { 'WARLOCK', 'Immolate' }, { 'DRUID', 'Moonfire' } }) do
      local p = LEARN[c[1]].long[c[2]].pays
      T.truthy(p, c[2]); T.truthy(p[10] ~= nil, c[2] .. ' at 10')
    end
    for _, b in ipairs({ 10, 20, 30, 40, 50, 60 }) do T.eq(LEARN.WARLOCK.long['Corruption'].pays[b], true) end
  end)
  T.it('Bane of Agony and Siphon Life pay in the Warlock fight, so Questing keeps them; Bane of Doom does not pay at 60', function()
    T.falsy(Si.Dropped(step('Bane of Agony'), 'WARLOCK', 12)); T.falsy(Si.Dropped(step('Siphon Life'), 'WARLOCK', 35))
    T.truthy(Si.Dropped(step('Bane of Doom'), 'WARLOCK', 60))
    T.truthy(Si.Of(step('Siphon Life'), 'WARLOCK', false, 35).quest); T.truthy(Si.Of(step('Bane of Doom'), 'WARLOCK', false, 60).boss)
  end)
  T.it('a band with no verdict keeps the D-020 rule: Scorch at 25 is dropped from Questing, at 35 it pays and stays', function()
    T.truthy(Si.Dropped(step('Scorch'), 'MAGE', 25)); T.falsy(Si.Dropped(step('Scorch'), 'MAGE', 35))
  end)
  T.it('Moonfire costs more mana than Wrath below 30 (sim), but Method and Warcraft Tavern both keep it: the guides win', function()
    T.truthy(Si.Dropped(step('Moonfire'), 'DRUID', 15)); T.falsy(Si.Dropped(step('Moonfire'), 'DRUID', 35))
    T.falsy(Si.Dropped(step('Moonfire', { keep = { 'method', 'tavern' } }), 'DRUID', 15))
    local bal = PLAY.DRUID.specs.balance.steps
    local found
    for _, st in ipairs(bal) do if st.spells and st.spells[1] == 'Moonfire' then found = st end end
    T.truthy(found and found.keep); T.falsy(Si.Dropped(found, 'DRUID', 15))
  end)
  T.it('two guides must be two different ones that exist: one guide twice, or an unknown one, does not override', function()
    T.truthy(Si.Dropped(step('Moonfire', { keep = { 'method', 'method' } }), 'DRUID', 15))
    T.truthy(Si.Dropped(step('Moonfire', { keep = { 'method', 'nosuchguide' } }), 'DRUID', 15))
    T.truthy(Si.Dropped(step('Moonfire', { keep = { 'method' } }), 'DRUID', 15))
  end)
  T.it('without a level the page falls back to the D-020 rule (so the page must pass it: test_play, Affliction at 30)', function()
    T.truthy(Si.Dropped(step('Bane of Agony'), 'WARLOCK', nil) == (Si.level == nil))
  end)
end)

T.describe('D-021: Warlock in a dungeon: group advice from a named guide, and the gaps said plainly', function()
  T.it('the dungeon step is Warcraft Tavern threat advice, in trash and boss only, with the Fear and Soulstone gap in its tooltip', function()
    local W = PLAY.WARLOCK
    T.truthy(W.GUIDES.threat and W.GUIDES.threat.group)
    local g
    for _, st in ipairs(W.specs.affliction.steps) do if st.guide == 'threat' then g = st end end
    T.truthy(g); T.eq(g.noteKey, 'PLAY_GAP_WARLOCK'); T.truthy(g.free)
    local of = Si.Of(g, 'WARLOCK')
    T.truthy(of.trash and of.boss); T.falsy(of.quest or of.tough or of.multi)
    T.truthy(BASE.L.PLAY_GAP_WARLOCK:find('Fear', 1, true)); T.falsy(BASE.L.PLAY_GAP_WARLOCK:find('Soulstone', 1, true))
    -- D-041 ruling: Soulstone now has a Warcraft Tavern step; Fear in a group stays out (a gap, said plainly)
    T.eq(W.gaps[1], 'Fear'); T.eq(W.gaps[2], nil)
    for _, spec in pairs(W.specs) do
      for _, st in ipairs(spec.steps) do
        T.falsy(st.spells and st.spells[1] == 'Fear' and st.sits and (st.sits[1] == 'trash' or st.sits[1] == 'boss'))
      end
    end
  end)
end)
