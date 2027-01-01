-- ClassIntel / Tests / test_picker.lua: D-049, the spec picker and the leveling talent plan
local T, F, root = ...
local FU = require('fakeui')

local function session(opts)
  local W = F.new(opts)
  FU.install(W, opts)
  local CI = F.load(W, 'ClassIntel', root)
  W:fire('ADDON_LOADED', 'ClassIntel')
  W:fire('PLAYER_LOGIN')
  return W, CI
end
-- talents by name, as Data/Learn.lua has them: { { name, ranks }, ... } in the class's tree groups 1-3
local function talents(CI0, class, list)
  local L = CI0.Data.LEARN[class].talents
  local out, names, node = {}, {}, 500
  for _, t in ipairs(list) do
    local d = assert(L[t[1]], t[1])
    node = node + 1
    out[#out + 1] = { node, d.tree, t[2], d.id }
    names[d.id] = t[1]
  end
  return out, names
end
local base
local function learnData()
  if not base then local _, CI = session(); base = CI end
  return base
end
local function rogue(level, list)
  local tl, names = false, nil
  if list then tl, names = talents(learnData(), 'ROGUE', list) end
  return session({ class = 'ROGUE', classLoc = 'Rogue', level = level, talents = tl, names = names,
    groups = { { groupID = 1, displayName = 'Assassination', orderIndex = 0, skillLineID = 253 },
      { groupID = 2, displayName = 'Combat', orderIndex = 1, skillLineID = 38 },
      { groupID = 3, displayName = 'Subtlety', orderIndex = 2, skillLineID = 39 } } })
end
local function has(list, s) for _, x in ipairs(list or {}) do if x:find(s, 1, true) then return true end end return false end

T.describe('D-049: the spec picker', function()
  T.it('shows by itself below 10, with no points and on a split; not when the talents decide', function()
    local W, CI = rogue(5)
    local m = CI.Kit.Current()
    T.eq(m.talentSpec.state, 'below10')
    T.truthy(CI.SpecPick.Shows(m, true).picker)
    local _, CI2 = session()                                        -- the default Paladin: Retribution found
    local s = CI2.SpecPick.Shows(CI2.Kit.Current(), true)
    T.falsy(s.picker); T.truthy(s.change, 'the Change spec link instead')
    local _, CI3 = rogue(12, { { 'Lightning Reflexes', 1 }, { 'Remorseless Attacks', 1 } })
    T.eq(CI3.Kit.Current().talentSpec.state, 'split')
    T.truthy(CI3.SpecPick.Shows(CI3.Kit.Current(), true).picker)
  end)
  T.it('each spec has its plain line; the tag and its guide only where a Forever guide says so', function()
    local _, CI = rogue(5)
    T.eq(CI.SpecPick.Tag('ROGUE', 'combat'), 'Recommended for leveling alone (Method).')
    T.eq(CI.SpecPick.Tag('ROGUE', 'subtlety'), 'Recommended for leveling in a group (Method).')
    T.isnil(CI.SpecPick.Tag('ROGUE', 'assassination'))
    for _, class in ipairs({ 'WARRIOR', 'PRIEST' }) do
      for _, sp in ipairs(CI.Kit.SpecsOf(class)) do T.isnil(CI.SpecPick.Tag(class, sp.key), class .. ' no tag') end
      T.truthy(CI.SpecPick.GuideSays(class):find('^Method suggests: '), class)
    end
    for class, specs in pairs(CI.Data.SPEC_LINES) do
      for _, sp in ipairs(CI.Kit.SpecsOf(class)) do
        T.truthy(specs[sp.key] and #specs[sp.key].line > 10, class .. ' ' .. sp.key .. ' has a line')
        for _, g in ipairs(specs[sp.key].rec or {}) do T.truthy(CI.Data.PLAY[class].GUIDES[g], class .. ' guide ' .. g) end
      end
    end
  end)
  T.it('a pick at level 5 shows that spec\'s steps, with nothing the player does not have; Home and the page say it is picked', function()
    local W, CI = rogue(5)
    W:slash('/classintel', 'home')
    CI.Kit.SetPick('subtlety')
    local m = CI.Kit.Current()
    T.eq(m.spec.key, 'subtlety'); T.truthy(m.spec.picked)
    local v = CI.Play.Build(m)
    T.eq(v.kind, 'spec')
    for _, l in ipairs(v.lines) do T.falsy(l.text:find('Hemorrhage to build', 1, true), l.text) end
    local pages = CI.Review.Pages().pages
    T.truthy(has(pages.home, 'Your spec: Subtlety (picked by you).'), table.concat(pages.home, ' / '))
    T.truthy(has(pages.play, '(Spec picked by you.)'), table.concat(pages.play, ' / '))
    T.truthy(has(pages.play, 'Link: Change spec'))
    T.eq(W.env.ClassIntelCharDB.pickedSpec.key, 'subtlety')
  end)
  T.it('talents that point elsewhere ask, never switch silently; Keep holds until the talents change; Switch follows them', function()
    local W, CI = session()                                         -- Retribution by the talents
    CI.Kit.SetPick('holy')
    local m = CI.Kit.Current()
    T.eq(m.spec.key, 'holy', 'the pick stays')
    T.eq(m.ask.found, 'retribution'); T.eq(m.ask.pick, 'holy')
    W:slash('/classintel', 'home')
    T.truthy(has(CI.Review.Pages().pages.home, 'Your talents point to Retribution. Keep Holy or switch?'))
    CI.Kit.KeepPick('retribution')
    m = CI.Kit.Current()
    T.isnil(m.ask); T.eq(m.spec.key, 'holy')
    m.talentSpec = { state = 'found', key = 'protection', name = 'Protection', points = {} }  -- the talents change again
    CI.Kit.Refresh(); m = CI.Kit.Current()
    T.eq(m.ask.found, 'protection', 'asked again for the new tree')
    CI.Kit.SwitchToTalents(); m = CI.Kit.Current()
    T.isnil(m.ask); T.falsy(m.spec.picked); T.eq(m.spec.key, 'protection')
    T.isnil(W.env.ClassIntelCharDB.pickedSpec)
  end)
  T.it('a pick the talents agree with asks nothing; /classintel reset clears a pick', function()
    local W, CI = session()
    CI.Kit.SetPick('retribution')
    local m = CI.Kit.Current()
    T.isnil(m.ask); T.falsy(m.spec.picked)
    CI.Kit.SetPick('holy')
    W:slash('/classintel', 'reset')
    T.isnil(W.env.ClassIntelCharDB.pickedSpec)
    T.eq(CI.Kit.Current().spec.key, 'retribution')
  end)
  T.it('the picker\'s text is in Text.lua and wraps on Home', function()
    local W, CI = rogue(5)
    W:slash('/classintel', 'home')
    local home = CI.Review.Pages().pages.home
    T.truthy(has(home, 'Pick the spec you mean to play:'))
    T.truthy(has(home, 'Button Combat: Any melee weapon'))
  end)
end)

T.describe('D-049: the leveling talent plan', function()
  T.it('every plan talent is a Forever talent of that class, in the tree of that spec, within its ranks; guides exist', function()
    local CI = learnData()
    for class, specs in pairs(CI.Data.TALENT_PLANS) do
      local L = CI.Data.LEARN[class]
      for key, plan in pairs(specs) do
        local tree
        for i, k in ipairs(L.trees) do if k == key then tree = i end end
        T.truthy(tree, class .. ' ' .. key)
        T.truthy(CI.Data.PLAY[class].GUIDES[plan.guide], class .. ' ' .. key .. ' guide')
        T.truthy(plan.mode == 'order' or plan.mode == 'key')
        local cross = plan.mode == 'order'                           -- a guide order may finish in another tree
        for _, e in ipairs(plan.points) do
          local t = L.talents[e.talent]
          T.truthy(t, class .. ': no talent ' .. e.talent)
          if t then
            T.truthy(not e.rank or (e.rank >= 1 and e.rank <= t.max), class .. ' ' .. e.talent .. ' rank')
            if not cross then T.eq(t.tree, tree, class .. ' ' .. e.talent .. ' in the ' .. key .. ' tree') end
          end
        end
      end
    end
    -- owner D-049 answer 2: these classes get key talents only, never a made-up order
    for _, class in ipairs({ 'ROGUE', 'WARRIOR', 'DRUID', 'SHAMAN', 'PRIEST' }) do
      for key, plan in pairs(CI.Data.TALENT_PLANS[class]) do T.eq(plan.mode, 'key', class .. ' ' .. key) end
    end
  end)
  T.it('Retribution at 10, nothing spent: next point Benediction 1/5, then three more points', function()
    local _, CI = session({ level = 10, talents = { { 301, 3, 0, 20925 } } })
    CI.Kit.SetPick('retribution')
    local tp = CI.TalentPlan.Build(CI.Kit.Current())
    T.eq(tp.mode, 'order'); T.eq(tp.next.talent, 'Benediction'); T.eq(tp.next.rank, 1); T.eq(tp.next.max, 5)
    T.eq(#tp.after, 3); T.eq(tp.after[1].talent, 'Benediction'); T.eq(tp.after[1].rank, 2)
    T.eq(tp.free, 1)
    local tt = CI.TalentPlan.Texts(tp, 'PALADIN')
    T.eq(tt.next, 'Next point: Benediction (rank 1/5).')
    T.eq(tt.head, 'Talents, from the Method leveling guide:')
  end)
  T.it('ranks taken are skipped; a point elsewhere gets the calm line; no free point says when the next comes', function()
    local CI0 = learnData()
    local tl, names = talents(CI0, 'PALADIN', { { 'Benediction', 5 }, { 'Healing Light', 1 } })
    local _, CI = session({ level = 15, talents = tl, names = names })
    local m = CI.Kit.Current()
    T.eq(m.spec.key, 'retribution')
    local tp = CI.TalentPlan.Build(m)
    T.eq(tp.next.talent, 'Sanctified Judgement')
    T.eq(tp.free, 0); T.eq(tp.nextLevel, 16)
    local tt = CI.TalentPlan.Texts(tp, 'PALADIN')
    T.eq(tt.off, 'You put points in Healing Light. That is fine: the plan goes on from where you are.')
    T.eq(tt.opens, 'Your next talent point comes at level 16.')
    T.falsy((tt.off or ''):find('wrong', 1, true))
  end)
  T.it('key mode: the next key talent whose tier is open; the tier level when none is; says it is key talents only', function()
    local _, CI = rogue(20, { { 'Remorseless Attacks', 2 }, { 'Lightning Reflexes', 3 }, { 'Endurance', 1 } })
    CI.Kit.SetPick('subtlety')
    local tp = CI.TalentPlan.Build(CI.Kit.Current())
    T.eq(tp.mode, 'key'); T.eq(tp.next.talent, 'Ghostly Strike'); T.falsy(tp.next.open)
    local tt = CI.TalentPlan.Texts(tp, 'ROGUE')
    T.eq(tt.next, 'Key talent to aim for: Ghostly Strike (rank 1/1).')
    T.eq(tt.opens, 'It opens at level 25.')
    T.eq(tt.note, 'The guide names key talents, not a point-by-point order.')
    T.eq(tt.after, 'Then: Preparation (1/1), Hemorrhage (1/1).')
  end)
  T.it('key mode skips a key talent whose tier is still closed for a later one that is open (Marksmanship at 20)', function()
    local tl, names = talents(learnData(), 'HUNTER', { { 'Improved Concussive Shot', 5 }, { 'Lethal Attacks', 5 } })
    local _, CI = session({ class = 'HUNTER', classLoc = 'Hunter', level = 20, talents = tl, names = names,
      groups = { { groupID = 1, displayName = 'Beast Mastery', orderIndex = 0, skillLineID = 50 },
        { groupID = 2, displayName = 'Marksmanship', orderIndex = 1, skillLineID = 163 },
        { groupID = 3, displayName = 'Survival', orderIndex = 2, skillLineID = 51 } } })
    local tp = CI.TalentPlan.Build(CI.Kit.Current())
    T.eq(tp.mode, 'key'); T.eq(tp.next.talent, 'Efficiency', 'Trueshot Aura (tier 4) opens at 25')
    T.truthy(tp.next.open)
  end)
  T.it('Home shows the plan and, on a click, the whole plan', function()
    local W, CI = session({ level = 10, talents = { { 301, 3, 0, 20925 } } })
    CI.Kit.SetPick('retribution')
    W:slash('/classintel', 'home')
    local home = CI.Review.Pages().pages.home
    T.truthy(has(home, 'Next point: Benediction (rank 1/5).'), table.concat(home, ' / '))
    T.falsy(has(home, '1. Benediction, rank 1/5'))
    CI.Home.tpOpen = true
    home = CI.Review.Pages().pages.home
    T.truthy(has(home, '1. Benediction, rank 1/5'))
  end)
end)

T.describe('D-042: Choose a pet (Hunters)', function()
  local function hunter() return session({ class = 'HUNTER', classLoc = 'Hunter', level = 12 }) end
  T.it('a Hunter\'s My kit has the section: picks by use, each family with its own ability and food, the guide linked', function()
    local W, CI = hunter()
    local lines = CI.KitPage.PetLines(CI.Kit.Current().player)
    T.eq(lines[1].label, 'CHOOSE A PET')
    local texts = {}
    for _, x in ipairs(lines) do texts[#texts + 1] = x.text or '' end
    T.truthy(has(texts, 'For leveling (Warcraft Tavern (best pets)): Cat, Boar.')); T.truthy(has(texts, 'For dungeons (Warcraft Tavern (best pets)): Cat, Wolf.'))
    T.truthy(has(texts, 'For leveling (Icy Veins (pets)): Cat, Raptor, Bear.'))
    T.truthy(has(texts, 'Icy Veins (pets) advises against it: it has only one main attack (Bite).'), 'the guides differ on Boar: both shown')
    T.truthy(has(texts, 'Wolf: Furious Howl makes your group hit harder. Its own ability: Furious Howl. Eats meat.'))
    W:slash('/classintel', 'kit')
    T.truthy(has(CI.Review.Pages().pages.kit, 'CHOOSE A PET'))
    T.truthy(CI.Window.footRight.text:find('guide', 1, true))
  end)
  T.it('no section for another class', function()
    local _, CI = session()
    T.eq(#CI.KitPage.PetLines(CI.Kit.Current().player), 0)
  end)
  T.it('each pick\'s family and own abilities are a WoWSims Forever family and ability; guides named', function()
    local _, CI = hunter()
    local FAM = { Cat = { 'Prowl' }, Boar = { 'Charge' }, Wolf = { 'Furious Howl' }, Raptor = { 'Savage Rend' }, Bear = { 'Swipe' } }   -- pet_families_auto_gen.go
    local picked = {}
    for _, f in ipairs(CI.Data.PETS.FOR) do
      T.truthy(CI.Data.PETS.GUIDES[f.guide], f.guide)
      for _, n in ipairs(f.families) do picked[n] = true end
    end
    for _, p in ipairs(CI.Data.PETS.PICKS) do
      T.truthy(picked[p.family], p.family .. ' is some guide\'s pick')
      T.truthy(FAM[p.family], p.family)
      for i, a in ipairs(p.own) do T.eq(a, FAM[p.family][i]) end
      T.truthy(#p.eats > 0)
    end
  end)
end)

T.describe('D-042: pet teacher table', function()
  T.it('ladders match WoWSims Forever; every row has the required fields and a known ability rank; npc optional', function()
    local _, CI = session({ class = 'HUNTER', classLoc = 'Hunter', level = 12 })
    local PT = CI.Data.PET_TEACH
    T.eq(table.concat(PT.ABILITIES.Cower.ranks, ','), '5,15,25,35,45,55')
    for name, a in pairs(PT.ABILITIES) do T.eq(#a.ranks, #a.ids, name) end
    local SIDE = { Alliance = true, Horde = true, both = true }
    local function valid(r)
      local a = PT.ABILITIES[r.ability]
      return a and type(r.rank) == 'number' and a.ranks[r.rank] ~= nil and SIDE[r.side] and type(r.beast) == 'string'
        and type(r.level) == 'table' and r.level[1] and r.level[1] <= (r.level[2] or r.level[1]) and type(r.zone) == 'string'
        and type(r.rare) == 'boolean' and type(r.elite) == 'boolean' and type(r.quest) == 'boolean'
        and tostring(r.checked):match('^%d%d%d%d%-%d%d%-%d%d$') ~= nil and type(r.how) == 'string'
        and (r.npc == nil or type(r.npc) == 'number')
    end
    for i, r in ipairs(PT.ROWS) do T.truthy(valid(r), 'row ' .. i) end
    -- the check itself, on known answers
    local good = { ability = 'Bite', rank = 2, side = 'Horde', beast = 'x', level = { 8, 9 }, zone = 'z', rare = false,
      elite = false, quest = false, checked = '2027-01-01', how = 'page' }
    T.truthy(valid(good), 'a row with no npc is valid')
    good.rank = 9; T.falsy(valid(good), 'Bite has 8 ranks'); good.rank = 2
    good.checked = nil; T.falsy(valid(good), 'a row must say when it was checked')
  end)
end)
