-- ClassIntel / Tests / test_kit.lua: M2 (My kit, spec, trainer "Coming soon", the welcome)
local T, F, root = ...
local FU = require('fakeui')

local function session(opts, saved)
  local W = F.new(opts)
  local ui = FU.install(W, opts)
  W.env.ClassIntelCharDB = saved
  local CI = F.load(W, 'ClassIntel', root)
  -- D-037: the Trainer section also lists spells Data/Learn.lua says are due and the test character doesn't know.
  -- The test character knows only a few spells, so the tests written before D-037 (about the trainer's own rows and
  -- the page) turn that part off; the D-037 tests pass { due = true } and get it.
  if not (opts and opts.due) and CI.Trainer then CI.Trainer.Due = function() return {} end end
  W:fire('ADDON_LOADED', 'ClassIntel')
  W:fire('PLAYER_LOGIN')
  return W, CI, ui
end

local function byName(m)
  local out = {}
  for _, a in ipairs(m.abilities) do out[a.name] = a end
  return out
end

-- trainer rows: { name, type, level, spellID }
local function trainer(W, list)
  W.trainer = list
  W.env.GetNumTrainerServices = function() return W.trainerOpen and #W.trainer or 0 end
  W.env.GetTrainerServiceInfo = function(i) local s = W.trainer[i]; if s then return s[1], s[2], 135000 + i, s[2] == 'header' end end
  W.env.GetTrainerServiceLevelReq = function(i) return W.trainer[i] and W.trainer[i][3] end
  W.env.C_TooltipInfo = { GetTrainerService = function(i) local s = W.trainer[i]; if s and s[4] then return { id = s[4] } end end }
  W.env.SetTrainerServiceTypeFilter = function() W.calls.setFilter = true end
  W.env.BuyTrainerService = function() W.calls.bought = true end
end
local function openTrainer(W) W.trainerOpen = true; W:fire('TRAINER_SHOW'); W:flush() end
local function closeTrainer(W) W:fire('TRAINER_CLOSED'); W.trainerOpen = false end

T.describe('ClassIntel M2: reading the kit', function()
  T.it('the class line only: no General line, no passives, no spells not learned yet', function()
    local W, CI = session()
    local m = CI.Kit.Read()
    local n = byName(m)
    T.truthy(n['Holy Light']); T.truthy(n['Judgement']); T.truthy(n['Seal of Command'])
    T.isnil(n['Attack']); T.isnil(n['Dodge'])                       -- General line
    T.isnil(n['Consecration']); T.isnil(n['Holy Shock'])            -- item type 2: not a learned spell
    T.eq(#m.abilities, 7)
    T.eq(m.path, 'C_SpellBook skill lines')
  end)
  T.it('a passive in the class line is left out (it is not a button)', function()
    local book = { { 635, 'Holy Light', 1 }, { 20101, 'Benediction', 1, true } }
    local W, CI = session({ book = book })
    local m = CI.Kit.Read()
    T.eq(#m.abilities, 1); T.eq(m.abilities[1].name, 'Holy Light')
  end)
  T.it('each ability has a role, our plain line and its source; one not in the table is Other, source game', function()
    local book = { { 635, 'Holy Light', 1 }, { 853, 'Hammer of Justice', 1 }, { 99001, 'Mystery Spell', 1 } }
    local W, CI = session({ book = book })
    local n = byName(CI.Kit.Read())
    T.eq(n['Holy Light'].role, 'healing'); T.eq(n['Holy Light'].source, 'guide'); T.truthy(n['Holy Light'].line:find('heal', 1, true))
    T.eq(n['Hammer of Justice'].role, 'cc')
    T.eq(n['Mystery Spell'].role, 'other'); T.eq(n['Mystery Spell'].source, 'game')
    T.truthy(n['Mystery Spell'].line:find('Hover', 1, true))
  end)
  T.it('your spec\'s role comes first, then the glossary order', function()
    local W, CI = session()
    local m = CI.Kit.Read()
    T.eq(m.spec.key, 'retribution'); T.eq(m.abilities[1].role, 'damage')
    local W2, CI2 = session({ talents = { { 101, 1, 9, 1 }, { 102, 3, 2, 2 } } })
    local m2 = CI2.Kit.Read()
    T.eq(m2.spec.key, 'holy'); T.eq(m2.abilities[1].role, 'healing')
  end)
  T.it('the old spell-tab book works too', function()
    local W, CI = session({ noModernBook = true })
    local m = CI.Kit.Read()
    T.eq(#m.abilities, 7); T.eq(m.path, 'GetNumSpellTabs')
  end)
  T.it('no line named like the class: every line but the first (General)', function()
    local book = { { 6603, 'Attack', 1, false, '', 'General' }, { 635, 'Holy Light', 1 }, { 853, 'Hammer of Justice', 1 } }
    local W, CI = session({ classLoc = 'Paladin (Forever)', book = book })   -- General first, as in the game
    local m = CI.Kit.Read()
    T.eq(#m.abilities, 2); T.isnil(byName(m)['Attack']); T.truthy(m.path:find('all but the first', 1, true))
  end)
  T.it('a client without spellbook calls: says so, no error', function()
    local W, CI = session({ noApis = true })
    local m = CI.Kit.Read()
    T.eq(#m.abilities, 0); T.truthy(m.why)
    T.eq(m.spec.state, 'unreadable')
    W:slash('/classintel', 'kit')
    T.truthy(CI.KitPage.note.text:find('cannot read your spellbook', 1, true))
  end)
  T.it('another class: every ability under Other, and the page says plainly which classes ClassIntel supports', function()
    local book = { { 2973, 'Raptor Strike', 1, false, '', 'Hunter' }, { 3044, 'Arcane Shot', 1, false, '', 'Hunter' } }
    local W, CI = session({ class = 'HUNTER', classLoc = 'Hunter', noData = 'HUNTER', book = book, talents = false, level = 5 })
    local m = CI.Kit.Read()
    T.falsy(m.supported); T.eq(#m.abilities, 2); T.eq(m.abilities[1].role, 'other')
    W:slash('/classintel', 'kit')
    T.truthy(CI.KitPage.head.text:find('ClassIntel supports Paladin, Warrior, Rogue, Druid, Mage, Warlock, Priest and Shaman for now', 1, true))
  end)
end)

T.describe('ClassIntel M2 fix 2: Forever-only Paladin spells (D-009 3e)', function()
  T.it('Holy Strike, Seal of Fury, Light\'s Vigil, Oath of Light, Swift Judgement and Templar\'s Bulwark are in the table, source sim', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    local want = { ['Holy Strike'] = 'damage', ['Swift Judgement'] = 'damage', ["Templar's Bulwark"] = 'survival',
      ["Light's Vigil"] = 'healing', ['Oath of Light'] = 'healing', ['Seal of Fury'] = 'tanking' }
    for name, role in pairs(want) do
      local a = CI.Data.PALADIN.abilities[name]
      T.truthy(a, name .. ' missing'); T.eq(a[1], role, name); T.eq(a[3], 'sim', name); T.truthy(#a[2] > 20, name)
    end
  end)
  T.it('every spell in the WoWSims Ret default rotation has a line (judgement, holy strike, seals, exorcism...)', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    for _, name in ipairs({ 'Judgement', 'Holy Strike', 'Seal of Righteousness', 'Seal of Command', 'Holy Shock',
      'Hammer of Wrath', 'Consecration', 'Seal of Fury', 'Exorcism' }) do T.truthy(CI.Data.PALADIN.abilities[name], name) end
  end)
  T.it('Judgement says the Seal stays on (Forever, not Classic)', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    T.truthy(CI.Data.PALADIN.abilities.Judgement[2]:find('Seal stays on', 1, true))
  end)
  T.it('Paladin words (Seal, Forbearance) are shown to a Paladin only, never to another class', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    T.truthy(CI.Glossary.Get('Forbearance', 'PALADIN'))
    T.isnil(CI.Glossary.Get('Forbearance', 'WARRIOR')); T.isnil(CI.Glossary.Get('Seal', 'WARRIOR'))
    T.truthy(CI.Glossary.Get('cooldown', 'WARRIOR'))
  end)
end)

T.describe('ClassIntel M2: spec from talent points (E-04 / E-05)', function()
  T.it('most points: that spec, with the points per group', function()
    local W, CI = session()
    local s = CI.Kit.Spec()
    T.eq(s.state, 'found'); T.eq(s.name, 'Retribution'); T.eq(s.role, 'damage')
    T.eq(CI.Kit.PointsText(s), 'Holy 2, Protection 0, Retribution 12')
  end)
  T.it('below level 10 with no talent config: below10', function()
    local W, CI = session({ level = 5, talents = false })
    T.eq(CI.Kit.Spec().state, 'below10')
  end)
  T.it('level 10+ with no point spent: none (not an error)', function()
    local W, CI = session({ level = 12, talents = { { 101, 1, 0, 1 }, { 102, 3, 0, 2 } } })
    T.eq(CI.Kit.Spec().state, 'none')
    local W2, CI2 = session({ level = 12, talents = false })
    T.eq(CI2.Kit.Spec().state, 'none')
  end)
  T.it('two groups with the same most points: split', function()
    local W, CI = session({ talents = { { 101, 1, 5, 1 }, { 102, 3, 5, 2 } } })
    local s = CI.Kit.Spec()
    T.eq(s.state, 'split'); T.isnil(s.key)
  end)
  -- E-16 (D-009): GetGroupDisplayInfoByTreeID gives exactly 3 groups (displayName, orderIndex, skillLineID); a
  -- node's groupIDs can hold other group IDs too (12835 on the Warrior), which are not specs and are ignored.
  local function warriorGroups(skills)
    skills = skills or { 26, 256, 257 }
    return { { groupID = 501, displayName = 'Arms', orderIndex = 0, skillLineID = skills[1] },
      { groupID = 502, displayName = 'Fury', orderIndex = 1, skillLineID = skills[2] },
      { groupID = 503, displayName = 'Protection', orderIndex = 2, skillLineID = skills[3] } }
  end
  local WARRIOR_BOOK = { { 6673, 'Battle Shout', 1, false, '', 'Warrior' }, { 78, 'Heroic Strike', 1, false, '', 'Warrior' } }
  local function warrior(o)
    local opts = { class = 'WARRIOR', classLoc = 'Warrior', level = 13, book = WARRIOR_BOOK, groups = warriorGroups() }
    for k, v in pairs(o or {}) do opts[k] = v end
    return session(opts)
  end
  T.it('the Warrior of D-008 / D-009: Protection 4, even with a non-spec group first in a node', function()
    local W, CI = warrior({ talents = { { 101, { 503 }, 2, 1 }, { 102, { 12835, 503 }, 2, 2 }, { 103, { 501 }, 0, 3 } } })
    local s = CI.Kit.Spec()
    T.eq(s.state, 'found'); T.eq(s.name, 'Protection'); T.eq(s.role, 'tanking')
    T.eq(CI.Kit.PointsText(s), 'Arms 0, Fury 0, Protection 4')
    W:slash('/classintel')
    T.eq(CI.Window.footLeft.text, 'Warrior - Protection - level 13')
  end)
  T.it('a group ID that is not one of the 3 display groups never counts and never shows', function()
    local W, CI = warrior({ talents = { { 101, { 12835 }, 5, 1 }, { 102, { 501, 12835 }, 3, 2 } } })
    local s = CI.Kit.Spec()
    T.eq(CI.Kit.PointsText(s), 'Arms 3, Fury 0, Protection 0'); T.eq(s.key, 'arms')
    T.eq(#s.points, 3)
  end)
  T.it('a node listed in two spec groups counts once, in the first', function()
    local W, CI = warrior({ talents = { { 101, { 12835, 501, 503 }, 2, 1 } } })
    T.eq(CI.Kit.PointsText(CI.Kit.Spec()), 'Arms 2, Fury 0, Protection 0')
  end)
  T.it('specs are matched by skill line, not by name or list order', function()
    local g = warriorGroups()
    g[1].displayName, g[3].displayName = 'Xyz', 'Abc'                -- names mean nothing
    g[1].orderIndex, g[3].orderIndex = 2, 0                          -- Protection listed first
    local W, CI = warrior({ groups = g, talents = { { 101, { 503 }, 4, 1 } } })
    local s = CI.Kit.Spec()
    T.eq(s.key, 'protection'); T.eq(s.role, 'tanking')
    T.eq(CI.Kit.PointsText(s), 'Xyz 0, Fury 0, Abc 4')               -- the game's own names are shown
  end)
  T.it('skill lines the table does not know: matched by order (Arms, Fury, Protection)', function()
    local W, CI = warrior({ groups = warriorGroups({ 9001, 9002, 9003 }), talents = { { 101, { 502 }, 2, 1 } } })
    T.eq(CI.Kit.Spec().key, 'fury')
  end)
  T.it('not exactly 3 display groups: talents unreadable, and no "group N" anywhere', function()
    local g = warriorGroups(); g[4] = { groupID = 504, displayName = '', orderIndex = 3, skillLineID = 0 }
    local W, CI = warrior({ groups = g, talents = { { 101, { 503 }, 4, 1 } } })
    local s = CI.Kit.Spec()
    T.eq(s.state, 'unreadable'); T.eq(#s.points, 0)
    W:fire('PLAYER_ENTERING_WORLD', true, false); W:flush()
    T.falsy(CI.Home.spec.text:find('group', 1, true))
    T.truthy(CI.Home.spec.text:find('cannot read your talents', 1, true))
  end)
  T.it('a real split is only between spec trees', function()
    local W, CI = warrior({ talents = { { 101, { 501 }, 3, 1 }, { 102, { 12835, 503 }, 3, 2 } } })
    local s = CI.Kit.Spec()
    T.eq(s.state, 'split'); T.eq(CI.Kit.PointsText(s), 'Arms 3, Fury 0, Protection 3')
  end)
  T.it('key talents bought: "Protection, set up for tanking" (D-009 point 5)', function()
    local W, CI = warrior({ names = { [12298] = 'Shield Specialization' }, talents = { { 101, { 503 }, 2, 12298 } } })
    local s = CI.Kit.Spec()
    T.eq(s.setup, 'tanking')
    W:fire('PLAYER_ENTERING_WORLD', true, false); W:flush()
    T.eq(CI.Home.spec.text, 'Your talents point to: Protection, set up for tanking.')
  end)
  T.it('a Druid in Feral says "damage or tanking"; Feral with a tank key talent says set up for tanking', function()
    local groups = { { groupID = 1, displayName = 'Balance', orderIndex = 0 }, { groupID = 2, displayName = 'Feral Combat', orderIndex = 1 },
      { groupID = 3, displayName = 'Restoration', orderIndex = 2 } }
    local book = { { 5176, 'Wrath', 1, false, '', 'Druid' } }
    local W, CI = session({ class = 'DRUID', classLoc = 'Druid', book = book, groups = groups, talents = { { 101, 2, 1, 1 } } })
    W:fire('PLAYER_ENTERING_WORLD', true, false); W:flush()
    T.truthy(CI.Home.spec.text:find('Feral Combat (damage or tanking)', 1, true))
    local W2, CI2 = session({ class = 'DRUID', classLoc = 'Druid', book = book, groups = groups,
      names = { [16929] = 'Thick Hide' }, talents = { { 101, 2, 3, 16929 } } })
    T.eq(CI2.Kit.Spec().setup, 'tanking')
  end)
  T.it('never calls C_SpecializationInfo.GetTalentInfo', function()
    local W, CI = session()
    CI.Kit.Read(); W:slash('/classintel')
    T.isnil(W.calls.badTalentInfo)
  end)
end)

T.describe('ClassIntel M2: New since last time (FR-KIT-5)', function()
  T.it('the first session ever marks nothing new, and saves the spell IDs', function()
    local W, CI = session()
    local m = CI.Kit.Read()
    for _, a in ipairs(m.abilities) do T.isnil(a.new) end
    T.truthy(W.env.ClassIntelCharDB.knownSpells[635])
  end)
  T.it('a spell not there last session is NEW, and stays NEW for this session', function()
    local saved = { version = 1, knownSpells = { [635] = true, [21084] = true, [20271] = true, [19740] = true, [465] = true, [20375] = true } }
    local W, CI = session(nil, saved)
    local n = byName(CI.Kit.Read())
    T.truthy(n['Hammer of Justice'].new); T.isnil(n['Holy Light'].new)
    T.truthy(W.env.ClassIntelCharDB.knownSpells[853])
    T.truthy(byName(CI.Kit.Read())['Hammer of Justice'].new)           -- a second read in the same session
  end)
end)

T.describe('ClassIntel M2: events are hints (NFR-11)', function()
  T.it('an event re-reads after 1 s; the window is told only when something changed', function()
    local W, CI = session()
    CI.Kit.Current()
    local told = 0
    CI.Kit.OnChange(function() told = told + 1 end)
    W:fire('PLAYER_TALENT_UPDATE'); W:fire('PLAYER_TALENT_UPDATE'); W:fire('SPELLS_CHANGED'); W:flush()
    T.eq(told, 0)                                         -- three events, nothing changed
    W:setLevel(25); W:fire('PLAYER_LEVEL_UP', 25); W:flush()
    T.eq(told, 1); T.eq(CI.Kit.Current().player.level, 25)
  end)
  T.it('in combat the re-read waits for combat to end', function()
    local W, CI = session()
    CI.Kit.Current()
    local told = 0
    CI.Kit.OnChange(function() told = told + 1 end)
    W:fire('PLAYER_REGEN_DISABLED'); W:setLevel(26); W:fire('PLAYER_LEVEL_UP', 26); W:flush()
    T.eq(told, 0)
    W:fire('PLAYER_REGEN_ENABLED'); W:flush()
    T.eq(told, 1)
  end)
end)

T.describe('ClassIntel M2: Coming soon from the trainer (FR-KIT-6, D-006, D-007)', function()
  local LIST = { { 'Holy', 'header' }, { 'Flash of Light', 'available', 20, 19750 }, { 'Exorcism', 'unavailable', 26, 879 },
    { 'Holy Light', 'used', 0, 635 }, { 'Seal of Light', 'unavailable', 30, 20165 }, { 'Turn Undead', 'unavailable', 28, 2878 },
    { 'Divine Shield', 'unavailable', 34, 642 } }
  -- the shown rows of the Trainer section, as text: 'H' heading, 'S:<sub>', 'N:<note>', 'R:<name> | <level>'
  local function section(CI)
    local out = {}
    for _, r in ipairs(CI.KitPage.rows) do
      if r.button.shown and r.item then
        local k = r.item.kind
        if k == 'trainerHead' then out[#out + 1] = 'H:' .. r.head.text .. (r.note.shown and r.note.text ~= '' and (' ' .. r.note.text) or '')
        elseif k == 'trainerSub' then out[#out + 1] = 'S:' .. r.head.text
        elseif k == 'trainerNote' then out[#out + 1] = 'N:' .. r.note.text
        elseif k == 'train' then out[#out + 1] = 'R:' .. r.name.text .. ' | ' .. r.line.text end
      end
    end
    return table.concat(out, '\n')
  end
  T.it('before any visit: tells you to visit your trainer, under the gold TRAINER heading at the top', function()
    local W, CI = session()
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    T.eq(KP.lines[1].kind, 'trainerHead'); T.eq(KP.rows[1].head.text, 'TRAINER')
    T.eq(KP.rows[1].head.textColor[1], CI.Theme.C.gold[1]); T.eq(KP.rows[1].head.textColor[3], CI.Theme.C.gold[3])
    T.truthy(section(CI):find('N:Visit your class trainer once', 1, true))
  end)
  T.it('a visit is saved on close: ready now and the next 3 by level; used and header rows not kept', function()
    local W, CI = session(); trainer(W, LIST)
    openTrainer(W); closeTrainer(W)
    local rows = W.env.ClassIntelCharDB.trainer.rows
    T.eq(#rows, 5)
    for _, r in ipairs(rows) do T.truthy(r.t == 'available' or r.t == 'unavailable'); T.truthy(r.l > 0) end
    local l = CI.Trainer.Lists()
    T.eq(#l.ready, 1); T.eq(l.ready[1].name, 'Flash of Light')
    T.eq(#l.soon, 4); T.eq(l.soon[1].name, 'Exorcism'); T.eq(l.soon[2].name, 'Turn Undead'); T.eq(l.soon[3].level, 30)
    W:slash('/classintel', 'kit')
    T.eq(section(CI), 'H:TRAINER\nS:Ready now\nR:Flash of Light | level 20\nS:Coming soon\nR:Exorcism | level 26\n'
      .. 'R:Turn Undead | level 28\nR:Seal of Light | level 30\nR:Divine Shield | level 34')
    T.isnil(W.calls.setFilter); T.isnil(W.calls.bought)
  end)
  T.it('every read of a visit is combined: a filter change never loses rows (D-007 finding 2)', function()
    local W, CI = session(); trainer(W, { { 'Exorcism', 'unavailable', 26, 879 }, { 'Turn Undead', 'unavailable', 28, 2878 } })
    openTrainer(W)
    W.trainer = { { 'Flash of Light', 'available', 20, 19750 } }       -- the player unticked Unavailable
    W:fire('TRAINER_UPDATE'); W:flush()
    T.eq(CI.Trainer.Visit().reads, 2)
    closeTrainer(W)
    T.eq(#W.env.ClassIntelCharDB.trainer.rows, 3)
    local l = CI.Trainer.Lists()
    T.eq(#l.ready, 1); T.eq(#l.soon, 2)
  end)
  T.it('the same spell as available then learned: known spells are left out', function()
    local W, CI = session(); trainer(W, { { 'Flash of Light', 'available', 20, 19750 } })
    openTrainer(W); closeTrainer(W)
    T.eq(#CI.Trainer.Lists().ready, 1)
    W.env.C_SpellBook.IsSpellKnown = function(id) return id == 19750 end
    T.eq(#CI.Trainer.Lists().ready, 0)
    -- D-041 fix 4 (the owner's ruling): the trainer showed nothing to come, so ClassIntel's list fills Coming soon;
    -- the one-line "nothing" (D-013 nit 2) is tested below with an empty list
    T.truthy(CI.Trainer.Lists().soonFromList)
    CI.Data.LEARN.PALADIN.how = {}                     -- no spell to come on the list either
    W:slash('/classintel', 'kit')
    T.eq(section(CI), 'H:TRAINER Nothing new to learn now, and nothing more on the list.')    -- D-013 nit 2: one line
    T.eq(CI.KitPage.lines[2].kind, 'role')
  end)
  T.it('a level up moves a "coming soon" spell to "ready now"', function()
    local W, CI = session(); trainer(W, { { 'Exorcism', 'unavailable', 26, 879 } })
    openTrainer(W); closeTrainer(W)
    T.eq(#CI.Trainer.Lists().soon, 1)
    W:setLevel(26)
    local l = CI.Trainer.Lists()
    T.eq(l.ready[1].name, 'Exorcism')
    for _, r in ipairs(l.soon) do T.truthy(r.level > 26, r.name); T.eq(r.src, 'list') end   -- D-041 fix 4: the list fills
  end)
  T.it('the rank text is shown for a rank of a spell you know', function()
    local W, CI = session(); trainer(W, { { 'Holy Light', 'unavailable', 30, 1026 } })
    local sub = W.env.C_Spell.GetSpellSubtext
    W.env.C_Spell.GetSpellSubtext = function(id) if id == 1026 then return 'Rank 4' end; return sub(id) end
    openTrainer(W); closeTrainer(W)
    W:slash('/classintel', 'kit')
    T.truthy(section(CI):find('R:Holy Light (Rank 4) | level 30', 1, true))
  end)
  T.it('a profession trainer is ignored; an empty visit keeps the saved list', function()
    local W, CI = session(); trainer(W, { { 'Exorcism', 'unavailable', 26, 879 } })
    openTrainer(W); closeTrainer(W)
    W.trainer = { { 'Linen Bandage', 'available', 1, 3275 } }
    W.env.IsTradeskillTrainer = function() return true end
    openTrainer(W); closeTrainer(W)
    T.eq(W.env.ClassIntelCharDB.trainer.rows[1].n, 'Exorcism')
    W.env.IsTradeskillTrainer = nil
    W.trainer = {}
    openTrainer(W); closeTrainer(W)
    T.eq(W.env.ClassIntelCharDB.trainer.rows[1].n, 'Exorcism')
  end)
  T.it('closing before the first read still reads once', function()
    local W, CI = session(); trainer(W, { { 'Exorcism', 'unavailable', 26, 879 } })
    W.trainerOpen = true; W:fire('TRAINER_SHOW'); closeTrainer(W)
    T.eq(#W.env.ClassIntelCharDB.trainer.rows, 0 + 1)
  end)
end)

T.describe('ClassIntel M2 fix 4: Ready now and Coming soon (D-012 bug 3, UX change)', function()
  -- Paladin 60 Ret at the trainer: talent spells of other trees are 'unavailable' at or below 60, and ranks repeat
  local P60 = { { 'Holy Shield', 'unavailable', 50, 20927 }, { 'Holy Shield', 'unavailable', 60, 20928 },
    { 'Holy Shock', 'unavailable', 56, 20930 }, { 'Seal of Fury', 'available', 50, 40001 },
    { 'Seal of Fury', 'available', 58, 40002 }, { 'Greater Blessing of Might', 'available', 60, 25916 } }
  local function sub(W, ranks)
    local base = W.env.C_Spell.GetSpellSubtext
    W.env.C_Spell.GetSpellSubtext = function(id) if ranks[id] then return ranks[id] end; return base(id) end
  end
  local function lines(CI)
    local out = {}
    for _, x in ipairs((CI.KitPage.TrainerLines())) do
      out[#out + 1] = x.kind == 'train' and (x.r.name .. (x.r.rank and (' ' .. x.r.rank) or '') .. '@' .. x.r.level)
        or (x.text or x.kind)
    end
    return table.concat(out, ' / ')
  end
  T.it('only spells marked available are ready, one per spell at its highest rank', function()
    local W, CI = session({ level = 60 })
    sub(W, { [40001] = 'Rank 4', [40002] = 'Rank 5', [20927] = 'Rank 2', [20928] = 'Rank 3' })
    trainer(W, P60); openTrainer(W); closeTrainer(W)
    local l = CI.Trainer.Lists()
    T.eq(#l.ready, 2); T.eq(l.ready[1].name, 'Seal of Fury'); T.eq(l.ready[1].rank, 'Rank 5'); T.eq(l.ready[1].level, 58)
    T.eq(l.ready[2].name, 'Greater Blessing of Might'); T.eq(#l.soon, 0)
    for _, r in ipairs(l.ready) do T.truthy(r.name ~= 'Holy Shield' and r.name ~= 'Holy Shock', r.name) end
    T.eq(lines(CI), 'trainerHead / Ready now / Seal of Fury Rank 5@58 / Greater Blessing of Might@60 / Coming soon / '
      .. "Nothing more on your trainer's list.")
  end)
  T.it('the trainer icon is kept for each row', function()
    local W, CI = session({ level = 60 })
    trainer(W, P60); openTrainer(W); closeTrainer(W)
    T.eq(CI.Trainer.Lists().ready[2].icon, 135006)
    W:slash('/classintel', 'kit')
    local found
    for _, r in ipairs(CI.KitPage.rows) do if r.button.shown and r.item and r.item.kind == 'train' then found = r end end
    T.truthy(found and found.icon.shown, 'a trainer row shows its icon')
  end)
  T.it('Coming soon: one row per spell, its next rank, by level', function()
    local W, CI = session({ level = 20 })
    trainer(W, { { 'Exorcism', 'unavailable', 30, 5614 }, { 'Exorcism', 'unavailable', 26, 879 },
      { 'Exorcism', 'unavailable', 38, 5615 } })
    openTrainer(W); closeTrainer(W)
    local l = CI.Trainer.Lists()
    T.eq(#l.soon, 1); T.eq(l.soon[1].level, 26)
  end)
  T.it('a spec switch since the visit: Ready now asks for a new visit, and the page and Home update by themselves', function()
    local tal = { { 101, 3, 12, 1 }, { 102, 2, 0, 2 } }
    local W, CI = session({ level = 60, talents = tal })
    trainer(W, P60); openTrainer(W); closeTrainer(W)
    T.eq(W.env.ClassIntelCharDB.trainer.spec, 'retribution')
    W:slash('/classintel', 'kit')
    T.truthy(lines(CI):find('Seal of Fury', 1, true))
    tal[1][3], tal[2][3] = 0, 14                                    -- the dual-spec switch to Protection
    W:fire('TRAIT_CONFIG_UPDATED'); W:flush()
    local l = CI.Trainer.Lists()
    T.truthy(l.changed); T.eq(#l.ready, 0)
    local shown = {}
    for _, r in ipairs(CI.KitPage.rows) do if r.button.shown and r.item and r.item.kind == 'trainerNote' then shown[#shown + 1] = r.note.text end end
    T.eq(shown[1], CI.L.TRAINER_CHANGED, 'the open page redrew')
    T.eq(CI.Home.TrainerText(), CI.L.HOME_TRAINER_CHANGED)
    tal[1][3], tal[2][3] = 12, 0                                    -- and back
    W:fire('TRAIT_CONFIG_UPDATED'); W:flush()
    T.falsy(CI.Trainer.Lists().changed); T.eq(#CI.Trainer.Lists().ready, 2)
  end)
  T.it('a level reached since the visit makes an "unavailable" spell ready; one below the visit\'s level stays out', function()
    local W, CI = session({ level = 24 })
    trainer(W, { { 'Exorcism', 'unavailable', 26, 879 }, { 'Holy Shock', 'unavailable', 20, 20473 } })
    openTrainer(W); closeTrainer(W)
    W:setLevel(26)
    local l = CI.Trainer.Lists()
    T.eq(#l.ready, 1); T.eq(l.ready[1].name, 'Exorcism')
  end)
  T.it('Home says how many spells wait at the trainer; a click opens My kit at the Trainer section', function()
    local W, CI, ui = session({ level = 60 })
    trainer(W, P60); openTrainer(W); closeTrainer(W)
    W:slash('/classintel', 'kit')
    CI.KitPage.filters.healing.button.scripts.OnClick()
    CI.Window.Show('home')
    local H = CI.Home
    T.eq(CI.Window.Tab(), 'home'); T.eq(H.trainerText.text, '2 new spells waiting at your trainer')
    T.eq(H.trainerText.textColor[1], CI.Theme.C.gold[1])
    H.trainer.scripts.OnEnter(H.trainer)
    T.truthy(table.concat(ui.tooltip, '\n'):find(CI.L.HOME_TRAINER_TIP, 1, true)); T.eq(ui.tooltipAnchor, 'ANCHOR_BOTTOM')
    H.trainer.scripts.OnClick(H.trainer)
    T.eq(CI.Window.Tab(), 'kit'); T.eq(CI.KitPage.filter, 'all'); T.eq(CI.KitPage.offset, 0)
    T.eq(CI.KitPage.rows[1].head.text, 'TRAINER')
  end)
  T.it('Home: one spell, the next one, nothing, or a visit first', function()
    local W, CI = session({ level = 20 })
    T.eq(CI.Home.TrainerText(), CI.L.HOME_TRAINER_VISIT)
    trainer(W, { { 'Flash of Light', 'available', 20, 19750 } }); openTrainer(W); closeTrainer(W)
    T.eq(CI.Home.TrainerText(), '1 new spell waiting at your trainer')
    trainer(W, { { 'Exorcism', 'unavailable', 26, 879 } }); openTrainer(W); closeTrainer(W)
    T.eq(CI.Home.TrainerText(), 'Next at your trainer: Exorcism at level 26')
    W.env.C_SpellBook.IsSpellKnown = function() return true end
    T.truthy(CI.Home.TrainerText():find('Next at your trainer', 1, true))   -- D-041 fix 4: the list's next spell
    CI.Data.LEARN.PALADIN.how = {}
    T.eq(CI.Home.TrainerText(), CI.L.HOME_TRAINER_NOTHING)
  end)
end)

T.describe('ClassIntel D-037 and D-038: the class trainer\'s list, spells due, and where each is learned', function()
  -- the user's Dwarf Priest 12 (D-038 screenshot): knows its spells but the 7 below; like any character it doesn't
  -- know other races' spells (Gnome Confounding Flash, Human Divine Grace, Troll Hex of Weakness, Undead Touch of
  -- Weakness, Night Elf Starshards) or Shadowfiend 401977, which is not on Forever
  local MISSING = { [586] = true, [2053] = true, [2006] = true, [13908] = true, [588] = true, [1244] = true, [592] = true,
    [8102] = true,   -- 8102: Mind Blast rank 2 (16), on the test trainer's list
    [1277455] = true, [1277370] = true, [9035] = true, [2652] = true, [10797] = true, [401977] = true }
  local function priest(level, race)
    return session({ class = 'PRIEST', classLoc = 'Priest', level = level or 12, race = { race or 'Dwarf', race or 'Dwarf', 3 },
      due = true, isPlayerSpell = function(id) return not MISSING[id] end })
  end
  local WEAPONS = { { 'Daggers', 'available', 1, 1180 }, { 'Staves', 'available', 1, 227 } }
  -- what the user's Priest trainer offered at 12 (D-038)
  local OFFER = { { 'Fade', 'available', 8, 586 }, { 'Lesser Heal', 'available', 10, 2053 }, { 'Resurrection', 'available', 10, 2006 },
    { 'Inner Fire', 'available', 12, 588 }, { 'Power Word: Fortitude', 'available', 12, 1244 },
    { 'Power Word: Shield', 'available', 12, 592 }, { 'Mind Blast', 'unavailable', 16, 8102 } }
  local SIX = 'Fade, Inner Fire, Lesser Heal, Power Word: Fortitude, Power Word: Shield, Resurrection'
  local function names(list) local o = {}; for _, r in ipairs(list or {}) do o[#o + 1] = r.name end; table.sort(o); return table.concat(o, ', ') end
  local function page(CI)
    local txt = {}
    for _, x in ipairs((CI.KitPage.TrainerLines())) do txt[#txt + 1] = x.text or (x.r and x.r.name) or x.note or x.kind end
    return table.concat(txt, ' / ')
  end
  -- D-038 changed what D-037 expected (the user's decision): quest spells left Ready now, and after a class
  -- trainer visit Ready now is exactly the trainer's list
  T.it('before any visit: the 6 trainer spells under Ready now (list), Desperate Prayer under From a quest (list)', function()
    local W, CI = priest()
    local l = CI.Trainer.Lists()
    T.eq(names(l.ready), SIX)
    for _, r in ipairs(l.ready) do T.eq(r.src, 'list') end      -- D-041 fix 6 (the owner's ruling): was 'sim'
    T.eq(names(l.elsewhere), 'Desperate Prayer')
    T.eq(l.elsewhere[1].src, 'list'); T.eq(l.elsewhere[1].how, 'quest')   -- D-041 fix 6: was 'guide'
    T.eq(CI.Home.TrainerText(), '6 new spells waiting at your trainer')
    local all = page(CI)
    T.falsy(all:find('Nothing', 1, true), all)
    T.truthy(all:find(CI.L.TRAINER_VISIT_CHECK, 1, true), all)
    T.truthy(all:find('From a quest / Desperate Prayer', 1, true), all)
  end)
  T.it('the user\'s exact case: after the class trainer visit, Ready now is the 6 it offers, Desperate Prayer from a quest', function()
    local W, CI = priest()
    trainer(W, OFFER); openTrainer(W); closeTrainer(W)
    local l = CI.Trainer.Lists()
    T.eq(names(l.ready), SIX)
    for _, r in ipairs(l.ready) do T.falsy(r.src, 'a trainer row: label game') end
    T.eq(names(l.elsewhere), 'Desperate Prayer')
    T.eq(names(l.soon), 'Mind Blast')
    local all = page(CI)
    for _, n in ipairs({ 'Shadowfiend', 'Confounding Flash', 'Divine Grace', 'Feedback', 'Contingency Plan' }) do
      T.falsy(all:find(n, 1, true), n .. ' in: ' .. all)
    end
    local ready = all:match('Ready now / (.-) / From a quest')
    T.eq(ready, 'Fade / Lesser Heal / Resurrection / Inner Fire / Power Word: Fortitude / Power Word: Shield')
  end)
  T.it('after a class trainer visit, a spell-list row the trainer didn\'t show never stays under Ready now', function()
    local W, CI = priest()
    trainer(W, { { 'Inner Fire', 'available', 12, 588 } }); openTrainer(W); closeTrainer(W)
    T.eq(names(CI.Trainer.Lists().ready), 'Inner Fire')
  end)
  T.it('a weapon master\'s window never replaces the saved class trainer list', function()
    local W, CI = priest()
    trainer(W, { { 'Inner Fire', 'available', 12, 588 }, { 'Mind Blast', 'unavailable', 16, 8102 } }); openTrainer(W); closeTrainer(W)
    T.eq(#W.env.ClassIntelCharDB.trainer.rows, 2)
    trainer(W, WEAPONS); openTrainer(W); closeTrainer(W)
    local rows = W.env.ClassIntelCharDB.trainer.rows
    T.eq(#rows, 2); T.eq(rows[1].n, 'Inner Fire')
    T.eq(CI.Trainer.Lists().soon[1].name, 'Mind Blast')
  end)
  T.it('a weapon master\'s list saved before D-037 counts as no visit, and the spells due still show', function()
    local W, CI = priest()
    W.env.ClassIntelCharDB.trainer = { level = 12, rows = { { s = 1180, n = 'Daggers', l = 1, t = 'available' },
      { s = 227, n = 'Staves', l = 1, t = 'available' } } }
    local l = CI.Trainer.Lists()
    T.falsy(l.has); T.eq(names(l.ready), SIX)
  end)
  T.it('race spells only for their race, from the Forever pages (Gnome, Human too); talent spells never; never above the level', function()
    local function due(level, race) local W, CI = priest(level, race); local l = CI.Trainer.Lists(); return l, CI end
    T.eq(names(due(12, 'Troll').elsewhere), 'Hex of Weakness')
    T.eq(names(due(12, 'Gnome').elsewhere), 'Confounding Flash')
    T.eq(names(due(12, 'Human').elsewhere), 'Divine Grace')
    T.eq(names(due(12, 'Scourge').elsewhere), 'Touch of Weakness')
    T.eq(names(due(12, 'NightElf').elsewhere), 'Starshards')
    local l60, CI60 = due(60, 'Dwarf')
    for _, r in ipairs(l60.ready) do
      T.falsy(CI60.Data.LEARN.PRIEST.talents[r.name], 'talent ' .. r.name)
      T.eq(r.how, 'trainer'); T.truthy(r.level <= 60)
    end
    T.eq(names(due(9, 'Dwarf').ready), 'Fade')
    T.eq(names(due(9, 'Dwarf').elsewhere), '')
  end)
  T.it('Data/Learn.lua has no other game version\'s spells (Shadowfiend 401977 and the rest), and every race spell is a Forever one', function()
    local W, CI = priest()
    local LEARN = CI.Data.LEARN
    T.falsy(LEARN.PRIEST.spells['Shadowfiend'])
    for cls, d in pairs(LEARN) do
      if type(d) == 'table' and d.spells then
        for name, ranks in pairs(d.spells) do
          local old = false
          for _, rk in ipairs(ranks) do if rk[1] >= 40000 and rk[1] < 1000000 then old = true end end
          if old then T.truthy(d.how[name] or d.talents[name], cls .. ' ' .. name .. ': another version\'s ID, not on the Forever pages') end
        end
        for name in pairs(d.races) do T.truthy(d.how[name], cls .. ' ' .. name) end
      end
    end
  end)
  T.it('each row shows its real source: game for the trainer\'s rows, ClassIntel\'s list for the rest (D-041 fix 6)', function()
    local W, CI = priest()
    local function sources()
      local o = {}
      for _, x in ipairs((CI.KitPage.TrainerLines())) do if x.kind == 'train' then o[#o + 1] = x.r.name .. '=' .. (x.r.src or 'game') end end
      return table.concat(o, ', ')
    end
    T.truthy(sources():find('Fade=list', 1, true)); T.truthy(sources():find('Desperate Prayer=list', 1, true))
    trainer(W, OFFER); openTrainer(W); closeTrainer(W)
    T.truthy(sources():find('Fade=game', 1, true)); T.truthy(sources():find('Desperate Prayer=list', 1, true))
  end)
  T.it('on the page, the source column shows each trainer row\'s real source', function()
    local W, CI = priest()
    W:slash('/classintel', 'kit')
    local seen = {}
    for _, r in ipairs(CI.KitPage.rows) do
      if r.button.shown and r.item and r.item.kind == 'train' then seen[r.item.r.name] = r.source.text end
    end
    T.eq(seen['Fade'], 'ClassIntel'); T.eq(seen['Desperate Prayer'], 'ClassIntel')   -- D-041 fix 6: was sim / guide
    T.truthy(CI.Window.footRight.text:find('ClassIntel', 1, true), CI.Window.footRight.text)
  end)
  -- D-043 fix 1: the page-level override (from) is gone; no class's data has one
  T.it('learn levels come from the game\'s spell rows only: no page-level override in any class', function()
    local W, CI = priest()
    for class, d in pairs(CI.Data.LEARN) do T.eq(d.from, nil, class) end
  end)
end)

T.describe('ClassIntel M2 fix 4: the row count (D-012 bug 4)', function()
  local function book(n)
    local b = {}
    for i = 1, n do b[#b + 1] = { 7000 + i, 'Ability ' .. i, 1, false, '', 'Warrior' } end
    return b
  end
  T.it('at every window height: never "more below" when the rest fits, and no hidden row that would fit', function()
    local W, CI = session({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, book = book(14) })
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    local checked, allShown = 0, 0
    for h = 300, 760, 3 do
      CI.Window.frame:SetSize(640, h); CI.Window.Redraw()
      local used = 0
      for _, r in ipairs(KP.rows) do if r.button.shown then used = used + r.button.h end end
      local hidden = #KP.lines - KP.offset - KP.shown
      if hidden > 0 then
        local nextH = KP.RowHeight(KP.lines[KP.offset + KP.shown + 1])
        T.truthy(KP.listH - used < nextH, 'height ' .. h .. ': a row that fits is hidden')
        T.truthy(used + nextH * hidden > KP.listH + KP.MORE_H, 'height ' .. h .. ': the rest fits, but "more below: ' .. hidden .. '"')
        T.truthy(KP.more.text:find('more below: ' .. hidden, 1, true))
      else
        allShown = allShown + 1
        T.eq(KP.more.text, '', 'height ' .. h)
        T.truthy(used <= KP.listH + KP.MORE_H, 'height ' .. h .. ': rows run past the list')
      end
      checked = checked + 1
    end
    T.truthy(allShown > 0 and allShown < checked, 'both cases seen')
  end)
end)

T.describe('ClassIntel M2: the My kit page', function()
  -- a book at 60: many abilities, several ranks each (D-011 bug 1: Consecration x5 ...)
  local function bigBook()
    local b, id = {}, 30000
    local names = { 'Holy Light', 'Flash of Light', 'Consecration', 'Holy Shield', 'Seal of Fury', 'Judgement', 'Hammer of Justice',
      'Seal of Righteousness', 'Seal of Command', 'Blessing of Might', 'Devotion Aura', 'Exorcism', 'Hammer of Wrath',
      'Holy Strike', 'Divine Shield', 'Lay on Hands', 'Cleanse', 'Righteous Fury', 'Blessing of Wisdom', 'Retribution Aura' }
    for _, n in ipairs(names) do
      for r = 1, 5 do id = id + 1; b[#b + 1] = { id, n, 1, false, 'Rank ' .. r, 'Paladin' } end
    end
    return b
  end
  T.it('one row per ability at its highest known rank, not one per rank (D-011 bug 1)', function()
    local W, CI = session({ book = bigBook() })
    local m = CI.Kit.Read()
    T.eq(#m.abilities, 20)
    local n = byName(m)
    T.eq(n['Consecration'].rank, 5); T.eq(n['Consecration'].rankCount, 5)
    T.eq(n['Consecration'].id, 30015)                             -- the Rank 5 spell
  end)
  T.it('NEW for a new ability or a new rank of one, never for old ranks', function()
    local book = { { 101, 'Consecration', 1, false, 'Rank 1', 'Paladin' }, { 102, 'Consecration', 1, false, 'Rank 2', 'Paladin' },
      { 201, 'Holy Light', 1, false, 'Rank 1', 'Paladin' }, { 301, 'Exorcism', 1, false, 'Rank 1', 'Paladin' } }
    local W, CI = session({ book = book }, { version = 1, knownSpells = { [101] = true, [201] = true } })
    local n = byName(CI.Kit.Read())
    T.eq(n['Consecration'].new, 'rank'); T.isnil(n['Holy Light'].new); T.eq(n['Exorcism'].new, 'ability')
    W:slash('/classintel', 'kit')
    local seen = {}
    for _, r in ipairs(CI.KitPage.rows) do if r.button.shown and r.item.kind == 'spell' then seen[r.item.a.name] = r.new.text end end
    T.eq(seen['Consecration'], 'NEW RANK'); T.eq(seen['Exorcism'], 'NEW'); T.eq(seen['Holy Light'], '')
  end)
  T.it('the list fills the height between the role buttons and Coming soon (D-011 bug 4); the wheel shows the rest', function()
    local W, CI = session({ book = bigBook() })
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    local used = 0
    for _, r in ipairs(KP.rows) do if r.button.shown then used = used + r.button.h end end
    T.truthy(KP.listH > 200, 'list height ' .. KP.listH)
    T.truthy(used <= KP.listH and used > KP.listH - 60, 'rows use ' .. used .. ' of ' .. KP.listH)
    T.truthy(KP.shown >= 7, "rows shown " .. KP.shown)
    T.truthy(KP.more.text:find('more below', 1, true))
    KP.list.scripts.OnMouseWheel(KP.list, -1)
    T.eq(KP.offset, 1)
    for i = 1, 60 do KP.list.scripts.OnMouseWheel(KP.list, -1) end
    T.eq(KP.offset + KP.shown, #KP.lines)                          -- the last line is on view
    T.eq(KP.more.text, 'top: scroll up')
    local short = KP.listH
    CI.Window.frame:SetSize(640, 800); CI.Window.Redraw()
    T.truthy(KP.listH > short + 300, 'a taller window, a taller list')
  end)
  T.it('a long line wraps and its row grows; nothing is cut (D-011 bug 3)', function()
    local W, CI = session()
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    local long
    for _, r in ipairs(KP.rows) do
      if r.button.shown and r.item.kind == 'spell' then
        T.truthy(r.line.wrap); T.eq(r.line.w, KP.lineW); T.eq(r.line.text, r.item.a.line)
        if #r.item.a.line * 11 * 0.55 > KP.lineW then long = r end
      end
    end
    T.truthy(long, 'a line longer than the column')
    T.truthy(long.button.h > 22, 'its row is taller')
    T.truthy(long.line.h >= long.line:GetStringHeight())
  end)
  T.it('group headers, then rows with name, line, source; the filter shows one role', function()
    local W, CI = session()
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    local first = 1
    while KP.lines[first].kind ~= 'role' do first = first + 1 end
    T.eq(first, 3, 'the Trainer section (heading and visit line) comes first')
    T.eq(KP.rows[first].head.text, 'DAMAGE')
    local src = KP.rows[first + 1].source.text
    T.eq(src, KP.rows[first + 1].item.a.source); T.truthy(src == 'guide' or src == 'sim')
    T.falsy(KP.filters.tanking.button.shown)                          -- no tanking ability in this book
    KP.filters.healing.button.scripts.OnClick()
    T.eq(#KP.lines, 2); T.eq(KP.rows[2].name.text, 'Holy Light'); T.falsy(KP.rows[3].button.shown)
  end)
  T.it('hover: the game\'s spell tooltip, then our line, its source and the glossary words', function()
    local W, CI, ui = session()
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    local r = KP.rows[4]
    r.button.scripts.OnEnter(r.button)
    T.eq(ui.tooltipSpell, r.item.a.id)
    local all = table.concat(ui.tooltip, '\n')
    T.truthy(all:find('ClassIntel: ', 1, true)); T.truthy(all:find('Source: ', 1, true))
    T.truthy(all:find('Seal: ', 1, true))
    KP.rows[3].button.scripts.OnEnter(KP.rows[3].button)
    T.truthy(table.concat(ui.tooltip, '\n'):find('Hurting enemies', 1, true))
  end)
  T.it('NEW is shown on the row', function()
    local saved = { version = 1, knownSpells = { [635] = true } }
    local W, CI = session(nil, saved)
    W:slash('/classintel', 'kit')
    local found = false
    for _, r in ipairs(CI.KitPage.rows) do if r.item and r.item.kind == 'spell' and r.new.text == 'NEW' then found = true end end
    T.truthy(found)
  end)
  T.it('a learned spell redraws the open page (and only a real change does)', function()
    local W, CI = session()
    W:slash('/classintel', 'kit')
    local before = #CI.KitPage.lines
    W.env.C_SpellBook.GetNumSpellBookSkillLines = function() return 0 end   -- the book "changes" to empty
    W:fire('SPELLS_CHANGED'); W:flush()
    T.truthy(#CI.KitPage.lines ~= before)
  end)
end)

local WARRIOR_BOOK_W = { { 6673, 'Battle Shout', 1, false, '', 'Warrior' }, { 78, 'Heroic Strike', 1, false, '', 'Warrior' } }
T.describe('ClassIntel M2 fix 3: Home and its first-run welcome (D-011)', function()
  local function enter(W, initial, reload) W:fire('PLAYER_ENTERING_WORLD', initial, reload); W:flush() end
  T.it('at the first login the window opens on Home 3 s later: welcome line, class, level, spec, My kit lit', function()
    local W, CI = session()
    enter(W, true, false)
    local H = CI.Home
    T.truthy(CI.Welcome.IsShown()); T.eq(CI.Window.Tab(), 'home')
    T.eq(H.head.text, CI.L.HOME_FIRST)
    T.eq(H.who.text, 'You are a level 24 Paladin.')
    T.eq(H.spec.text, 'Your talents point to: Retribution (damage).')
    T.truthy(H.startButton.on); T.truthy(H.tick.shown)
    T.eq(CI.Window.footRight.text, 'Sources: game / guide')   -- D-049: Home's talent plan (guide)
  end)
  T.it('not after a /reload, and only once per session', function()
    local W, CI = session()
    enter(W, false, true)
    T.falsy(CI.Window.IsShown())
  end)
  T.it('/classintel always opens on Home, without the welcome line and tick box', function()
    local W, CI = session(nil, { version = 1, page = 'kit', welcomeSeen = true })
    W:slash('/classintel')
    T.eq(CI.Window.Tab(), 'home'); T.eq(CI.Home.head.text, CI.L.PAGES.home.line); T.falsy(CI.Home.tick.shown)
    CI.Window.tabs.kit.button.scripts.OnClick(); T.eq(CI.Window.Tab(), 'kit')
    T.truthy(CI.Window.tabs.home.button.shown)                     -- Home stays one click away
    CI.Window.tabs.home.button.scripts.OnClick(); T.eq(CI.Window.Tab(), 'home')
    W:slash('/classintel'); W:slash('/classintel'); T.eq(CI.Window.Tab(), 'home')
  end)
  T.it('the texts for each spec state', function()
    local W, CI = session({ level = 5, talents = false }); enter(W, true, false)
    T.truthy(CI.Home.spec.text:find('You get talents at level 10', 1, true))
    W, CI = session({ level = 12, talents = false }); enter(W, true, false)
    T.truthy(CI.Home.spec.text:find('talent points to spend', 1, true))
    W, CI = session({ talents = { { 101, 1, 5, 1 }, { 102, 3, 5, 2 } } }); enter(W, true, false)
    T.truthy(CI.Home.spec.text:find('split evenly (Holy 5, Protection 0, Retribution 5)', 1, true))
  end)
  T.it('"Don\'t show this again" is saved per character and stops it; /classintel welcome still opens it', function()
    local W, CI = session()
    enter(W, true, false)
    CI.Home.tick.scripts.OnClick()
    T.eq(W.env.ClassIntelCharDB.welcomeSeen, true)
    local W2, CI2 = session(nil, { version = 1, welcomeSeen = true })
    enter(W2, true, false)
    T.falsy(CI2.Window.IsShown())
    W2:slash('/classintel', 'welcome')
    T.truthy(CI2.Welcome.IsShown()); T.truthy(CI2.Home.ticked); T.truthy(CI2.Home.tick.shown)
    CI2.Home.tick.scripts.OnClick()
    T.isnil(W2.env.ClassIntelCharDB.welcomeSeen)
  end)
  T.it('a page button opens that page; Home lists only ready pages', function()
    local W, CI = session()
    enter(W, true, false)
    for _, k in ipairs({ 'roles', 'gear' }) do T.falsy(CI.Home.pageButtons[k].button.shown, k) end
    T.truthy(CI.Home.pageButtons.kit.button.shown); T.truthy(CI.Home.pageButtons.play.button.shown)
    T.eq(CI.Home.pageLines.play.text, CI.L.WELCOME_START_PLAY)           -- level 24 Retribution: start on How to play
    T.eq(CI.Home.pageLines.kit.text, CI.L.PAGES.kit.line)
    T.truthy(CI.Home.pageButtons.play.on); T.falsy(CI.Home.pageButtons.kit.on)
    CI.Home.startButton.button.scripts.OnClick()
    T.eq(CI.Window.Tab(), 'play'); T.falsy(CI.Welcome.IsShown())
    for _, t in ipairs(CI.Window.TABS) do t.ready = true end          -- as a later version will
    CI.Window.Show('home')
    T.truthy(CI.Home.pageButtons.roles.button.shown)
    CI.Home.pageButtons.roles.button.scripts.OnClick()
    T.eq(CI.Window.Tab(), 'roles')
    T.eq(CI.Home.hint.text, 'Open ClassIntel any time with /classintel.')
  end)
  T.it('a class with no data: says plainly which classes it supports, and lights nothing (D-009 3b, A-8d)', function()
    local W, CI = session({ class = 'HUNTER', classLoc = 'Hunter', noData = 'HUNTER', level = 13, book = { { 2973, 'Raptor Strike', 1, false, '', 'Hunter' }, { 3044, 'Arcane Shot', 1, false, '', 'Hunter' } },
      groups = { { groupID = 501, displayName = 'Beast Mastery', orderIndex = 0 }, { groupID = 502, displayName = 'Marksmanship', orderIndex = 1 }, { groupID = 503, displayName = 'Survival', orderIndex = 2 } }, talents = { { 101, { 503 }, 4, 1 } } })
    enter(W, true, false)
    local H = CI.Home
    T.truthy(CI.Welcome.IsShown())
    T.eq(H.spec.text, 'Your talents point to: Survival (damage).')
    T.truthy(H.pageLines.kit.text:find('ClassIntel supports Paladin, Warrior, Rogue, Druid, Mage, Warlock, Priest and Shaman for now.', 1, true))
    T.falsy(H.pageLines.kit.text:find('Start here', 1, true))
    for _, o in pairs(H.pageButtons) do T.falsy(o.on) end
  end)
  T.it('never in combat: it waits for combat to end, and hides when combat starts', function()
    local W, CI = session()
    W:fire('PLAYER_REGEN_DISABLED')
    enter(W, true, false)
    T.falsy(CI.Window.IsShown())
    W:fire('PLAYER_REGEN_ENABLED')
    T.truthy(CI.Welcome.IsShown())
    W:fire('PLAYER_REGEN_DISABLED'); T.falsy(CI.Window.IsShown())
    W:fire('PLAYER_REGEN_ENABLED'); T.truthy(CI.Welcome.IsShown())
  end)
  T.it('/classintel welcome in combat says it waits', function()
    local W, CI = session()
    W:fire('PLAYER_REGEN_DISABLED')
    W:slash('/classintel', 'welcome')
    T.truthy(W.chat[#W.chat]:find('when combat ends', 1, true))
  end)
  local function top(fs) return -fs.points[1][5] end
  T.it('every Home line wraps at the page width and sits below the one before', function()
    local W, CI = session({ class = 'WARRIOR', classLoc = 'Warrior', book = WARRIOR_BOOK_W,
      talents = { { 101, 1, 5, 1 }, { 102, 3, 5, 2 } }, groups = { { groupID = 1, displayName = 'Arms' }, { groupID = 2, displayName = 'Fury' },
      { groupID = 3, displayName = 'Protection' } } })
    enter(W, true, false)
    local H = CI.Home
    local inner = 638 - 2 * 12
    local prev
    for _, fs in ipairs({ H.head, H.who, H.spec, H.whatsHere }) do
      T.eq(fs.w, inner); T.truthy(fs.wrap)
      if prev then T.truthy(top(fs) >= top(prev) + prev.h, 'no overlap') end
      prev = fs
    end
    T.truthy(H.pageLines.kit.wrap); T.truthy(H.pageLines.kit.w < inner)
    T.truthy(-H.startButton.button.points[1][5] >= top(H.whatsHere) + H.whatsHere.h)
    T.truthy(top(H.hint) >= top(H.pageLines.kit) + H.pageLines.kit.h)
  end)
end)

T.describe('ClassIntel M2: privacy (NFR-08)', function()
  T.it('saved data holds no name, realm or GUID after a full session', function()
    local W, CI = session(); trainer(W, { { 'Exorcism', 'unavailable', 26, 879 } })
    W:fire('PLAYER_ENTERING_WORLD', true, false); W:flush()
    CI.Home.tick.scripts.OnClick()
    openTrainer(W); closeTrainer(W)
    W:slash('/classintel', 'kit')
    for _, s in ipairs(F.strings(W.env.ClassIntelCharDB)) do
      T.falsy(s:find(F.NAME, 1, true)); T.falsy(s:find(F.REALM, 1, true)); T.falsy(s:find(F.GUID, 1, true))
    end
  end)
end)

T.describe('ClassIntel M2 fix 3: every text fits its page (D-011 bugs 2, 5, 6)', function()
  local WAR = { class = 'WARRIOR', classLoc = 'Warrior', level = 13,
    book = { { 6673, 'Battle Shout', 1, false, '', 'Warrior' }, { 78, 'Heroic Strike', 1, false, '', 'Warrior' },
      { 772, 'Rend', 1, false, 'Rank 1', 'Warrior' }, { 6546, 'Rend', 1, false, 'Rank 2', 'Warrior' } },
    groups = { { groupID = 501, displayName = 'Arms', orderIndex = 0 }, { groupID = 502, displayName = 'Fury', orderIndex = 1 },
      { groupID = 503, displayName = 'Protection', orderIndex = 2 } }, talents = { { 101, { 503 }, 4, 1 } } }
  -- a class with no data (D-014 part 6: Warlock is supported now)
  local LOCK = { class = 'HUNTER', classLoc = 'Hunter', noData = 'HUNTER', level = 13,
    book = { { 2973, 'Raptor Strike', 1, false, '', 'Hunter' }, { 3044, 'Arcane Shot', 1, false, '', 'Hunter' },
      { 1978, 'Serpent Sting', 1, false, 'Rank 1', 'Hunter' }, { 13549, 'Serpent Sting', 1, false, 'Rank 2', 'Hunter' } },
    groups = { { groupID = 501, displayName = 'Beast Mastery', orderIndex = 0 }, { groupID = 502, displayName = 'Marksmanship', orderIndex = 1 },
      { groupID = 503, displayName = 'Survival', orderIndex = 2 } }, talents = { { 101, { 503 }, 4, 1 } } }
  local function visible(o)
    while o do
      if o.shown == false then return false end
      o = o.owner or o.parent
    end
    return true
  end
  -- a text that does not wrap must fit in one line; a text that wraps must have a width to wrap at
  local function checkFonts(ui, what)
    local n = 0
    for _, fs in ipairs(ui.fonts) do
      if visible(fs) and type(fs.text) == 'string' and fs.text ~= '' then
        n = n + 1
        local w = fs:GetStringWidth()
        if fs.wrap then T.truthy(fs.w and fs.w > 0, what .. ': wraps with no width: "' .. fs.text .. '"')
        elseif fs.w then T.truthy(w <= fs.w + 1, what .. ': cut: "' .. fs.text .. '"')
        else T.truthy(w <= 200, what .. ': runs on with no width: "' .. fs.text .. '"') end
      end
    end
    T.truthy(n > 5, what .. ': texts checked')
  end
  for _, size in ipairs({ { 640, 440 }, { 520, 320 } }) do
    for _, who in ipairs({ { 'Paladin', nil }, { 'Warrior', WAR }, { 'Hunter', LOCK } }) do
      T.it(who[1] .. ' at ' .. size[1] .. 'x' .. size[2] .. ': Home, My kit and How to play, every text wraps or fits', function()
        local W, CI, ui = session(who[2], { version = 1, window = { x = 0, y = 0, w = size[1], h = size[2] } })
        W:slash('/classintel'); checkFonts(ui, who[1] .. ' Home')
        W:slash('/classintel', 'kit'); checkFonts(ui, who[1] .. ' My kit')
        W:slash('/classintel', 'play'); checkFonts(ui, who[1] .. ' How to play')
      end)
    end
  end
  T.it('the unsupported intro line wraps inside the page (the bug: it ran off the right edge)', function()
    local W, CI = session(LOCK)
    W:slash('/classintel', 'kit')
    local head = CI.KitPage.head
    T.truthy(head.text:find('supports Paladin, Warrior, Rogue, Druid, Mage, Warlock, Priest and Shaman for now', 1, true))
    T.truthy(head.wrap); T.eq(head.w, 638 - 24)
  end)
  T.it('role and All tooltips open below the button, not over the title bar (bug 5)', function()
    local W, CI, ui = session()
    W:slash('/classintel', 'kit')
    for _, key in ipairs({ 'all', 'damage', 'healing' }) do
      local o = CI.KitPage.filters[key]
      o.button.scripts.OnEnter(o.button)
      T.eq(ui.tooltipAnchor, 'ANCHOR_BOTTOM', key)
    end
  end)
  T.it('a class with no data: the hover line once at the top, empty row lines, footer "Sources: game" (bug 6)', function()
    local W, CI, ui = session(LOCK)
    W:slash('/classintel', 'kit')
    local KP = CI.KitPage
    T.truthy(KP.head.text:find('hover one to read what the game says it does', 1, true))
    local rows = 0
    for _, r in ipairs(KP.rows) do
      if r.button.shown and r.item.kind == 'spell' then rows = rows + 1; T.eq(r.line.text, ''); T.eq(r.source.text, 'game') end
    end
    T.eq(rows, 3)                                                  -- Corruption once, at Rank 2
    T.eq(CI.Window.footRight.text, 'Sources: game')
    local r = KP.rows[2]
    r.button.scripts.OnEnter(r.button)
    T.falsy(table.concat(ui.tooltip, '\n'):find('ClassIntel: ', 1, true), 'no empty "ClassIntel:" line')
  end)
end)

T.describe('ClassIntel D-045: a Warlock\'s demon spells, apart from the Warlock\'s own', function()
  -- the Forever page's minion tables (D-045): Default = the demon has it; a Grimoire book otherwise
  local DEMON = { 'Firebolt', 'Blood Pact', 'Phase Shift', 'Fire Shield', 'Torment', 'Sacrifice', 'Consume Shadows',
    'Suffering', 'Lash of Pain', 'Soothing Kiss', 'Seduction', 'Lesser Invisibility', 'Devour Magic', 'Tainted Blood',
    'Spell Lock', 'Paranoia' }
  local function setup(level)
    return session({ class = 'WARLOCK', classLoc = 'Warlock', level = level, race = { 'Human', 'Human', 1 }, due = true,
      isPlayerSpell = function(id) return _G.W_known and _G.W_known[id] == true end })
  end
  local function start(level, summons)
    local known = {}
    _G.W_known = known
    local W, CI = setup(level)
    local d = CI.Data.LEARN.WARLOCK
    for _, sm in ipairs(summons) do known[d.spells[sm][1][1]] = true end
    return W, CI, d
  end
  local function names(list) local o = {}; for _, r in ipairs(list or {}) do o[#o + 1] = r.name end; return o end
  local function page(CI)
    local txt = {}
    for _, x in ipairs((CI.KitPage.TrainerLines())) do txt[#txt + 1] = x.text or (x.r and x.r.name) or x.note or x.kind end
    return table.concat(txt, ' / ')
  end
  local function noDemon(list, what)
    for _, n in ipairs(names(list)) do for _, dn in ipairs(DEMON) do T.falsy(n == dn, what .. ': ' .. n) end end
  end
  T.it('the data: all 16 demon spells tagged, four demons with their summon spells', function()
    local W, CI, d = start(1, {})
    for _, n in ipairs(DEMON) do T.truthy(d.demon[n], n); T.truthy(d.spells[n], n) end
    local keys = {}
    for _, dm in ipairs(d.demons) do keys[#keys + 1] = dm.key .. '=' .. table.concat(dm.summon, '+') end
    T.eq(table.concat(keys, ' '), 'Imp=Summon Imp Voidwalker=Summon Voidwalker Sayaad=Summon Succubus+Summon Incubus Felhunter=Summon Felhunter')
    T.eq(d.demon['Firebolt'], 'Imp'); T.eq(d.demon['Sacrifice'], 'Voidwalker'); T.eq(d.demon['Seduction'], 'Sayaad')
  end)
  T.it('the owner\'s case, Warlock 28 with the Imp and Voidwalker: no demon spell in Ready now, Coming soon, books or the Home count', function()
    local W, CI = start(28, { 'Summon Imp', 'Summon Voidwalker' })
    local l = CI.Trainer.Lists()
    noDemon(l.ready, 'Ready now'); noDemon(l.soon, 'Coming soon'); noDemon(l.elsewhere, 'From a book')
    local due = CI.Trainer.Due()
    noDemon(due, 'Due'); noDemon(CI.Trainer.Upcoming(), 'Upcoming')
    T.eq(CI.Home.TrainerText(), string.format(CI.L.HOME_TRAINER_MANY, #l.ready))
    local all = page(CI)
    T.truthy(all:find('Imp spells / Firebolt / Blood Pact / Phase Shift / Fire Shield', 1, true), all)
    T.truthy(all:find('Voidwalker spells / Torment / Sacrifice / Consume Shadows / Suffering', 1, true), all)
    T.falsy(all:find('Succubus or Incubus spells', 1, true), all); T.falsy(all:find('Felhunter spells', 1, true), all)
    T.truthy(all:find(CI.L.DEMON_NOTE, 1, true), all)
    -- the demon section comes after the Warlock's own lists
    T.truthy(all:find(CI.L.DEMON_NOTE, 1, true) > (all:find('Coming soon', 1, true) or 0), all)
  end)
  T.it('after a class trainer visit too: a demon spell in the saved rows never shows under Ready now or Coming soon', function()
    local W, CI = start(20, { 'Summon Imp' })
    trainer(W, { { 'Demon Armor', 'available', 20, 706 }, { 'Firebolt', 'available', 18, 7800 }, { 'Fire Shield', 'unavailable', 24, 8316 } })
    openTrainer(W); closeTrainer(W)
    local l = CI.Trainer.Lists()
    T.eq(table.concat(names(l.ready), ','), 'Demon Armor')
    noDemon(l.soon, 'Coming soon')
    local all = page(CI)
    T.truthy(all:find('Imp spells / Firebolt / Blood Pact / Phase Shift / Fire Shield', 1, true), all)
    T.truthy(all:find('Coming soon', 1, true) < all:find(CI.L.DEMON_NOTE, 1, true), all)
  end)
  T.it('rows say where to get each spell: the demon has it, or a Grimoire; later ranks not confirmed', function()
    local W, CI = start(16, { 'Summon Imp', 'Summon Voidwalker' })
    local rows = {}
    for _, dm in ipairs(CI.Trainer.Demons()) do for _, r in ipairs(dm.spells) do rows[r.name] = r end end
    T.eq(rows['Firebolt'].how, 'start'); T.eq(rows['Fire Shield'].how, 'book'); T.eq(rows['Sacrifice'].how, 'book')
    T.eq(rows['Firebolt'].src, 'guide'); T.eq(rows['Firebolt'].level, 1)
    T.truthy(rows['Sacrifice'].ready); T.falsy(rows['Suffering'].ready)          -- 16 and 24
    local L = CI.L
    T.truthy(L.DEMON_TIP_BOOK:find('Grimoire', 1, true)); T.truthy(L.DEMON_TIP_BOOK:find('Demon trainers', 1, true))
  end)
  T.it('no demon section without a summon spell, and none for another class', function()
    local W, CI = start(5, {})
    T.eq(#CI.Trainer.Demons(), 0)
    T.falsy(page(CI):find('spells /', 1, true))
    T.falsy(CI.Trainer.IsDemonSpell('PRIEST', 'Firebolt'))
  end)
end)
