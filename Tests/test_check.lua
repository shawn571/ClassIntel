-- ClassIntel / Tests / test_check.lua: the ClassIntelCheck probe on the fake client
local T, F, root = ...

local function session(opts)
  local W = F.new(opts)
  local NS = F.load(W, 'ClassIntelCheck', root)
  W:fire('PLAYER_LOGIN')
  W:flush()
  return W, NS, W.env.ClassIntelCheckDB
end

local function noPrivate(db)
  for _, s in ipairs(F.strings(db)) do
    T.falsy(s:find(F.NAME, 1, true), 'name saved: ' .. s)
    T.falsy(s:find(F.REALM, 1, true), 'realm saved: ' .. s)
    T.falsy(s:find(F.GUID, 1, true), 'GUID saved: ' .. s)
    T.falsy(s:find('loadout typed by the player', 1, true), 'loadout name saved: ' .. s)
  end
end

T.describe('ClassIntelCheck', function()
  T.it('runs 5 s after login and saves one run with every check', function()
    local W, NS, db = session()
    T.eq(#db.runs, 1)
    local r = db.runs[1]
    T.eq(r.reason, 'login'); T.eq(r.class, 'PALADIN'); T.eq(r.level, 24)
    for _, k in ipairs({ 'E01', 'E02', 'E03', 'E04', 'E05', 'E06', 'E07', 'E08', 'E09', 'E10', 'E11', 'E12', 'E13', 'E14' }) do
      T.truthy(r.results[k], k .. ' missing')
    end
    T.eq(r.results.E01.status, 'pass'); T.eq(#r.results.E01.entries, 11)
    T.eq(r.results.E04.status, 'pass'); T.eq(r.results.E05.status, 'pass')
    T.eq(r.results.E05.perGroup[3], 12); T.eq(r.results.E05.perGroup[1], 2)
    T.eq(r.results.E06.status, 'pass'); T.eq(r.results.E06.withSpell, 4)
    T.eq(r.results.E07.status, 'pass'); T.eq(r.results.E07.futureCount, 2)
    T.eq(r.results.E08.status, 'pass'); T.eq(r.results.E08.firstLine, 'Holy Light')
    T.eq(r.results.E09.status, 'pass')
    T.eq(r.results.E10.status, 'pass'); T.eq(r.results.E10.slots[1].dps, 18.4)
    T.eq(r.results.E11.status, 'pass')
    T.truthy(W.chat[#W.chat]:find('run 1 saved', 1, true))
  end)
  T.it('E-03 reports which classic Paladin IDs the client and the player have', function()
    local _, _, db = session()
    local e = db.runs[1].results.E03
    T.eq(e.status, 'pass')
    T.truthy(e.idsThePlayerHas >= 6)
    local hs
    for _, x in ipairs(e.ids) do if x.id == 20473 then hs = x end end
    T.eq(hs.ik, false)        -- Holy Shock: in the book as a future spell, not known
  end)
  T.it('E-03 is n/a on other classes', function()
    local _, _, db = session({ class = 'WARRIOR', classLoc = 'Warrior' })
    T.eq(db.runs[1].results.E03.status, 'n/a')
  end)
  T.it('saves no character name, realm, GUID or loadout name', function()
    local W, _, db = session()
    W:slash('/cicheck')
    noPrivate(db)
  end)
  T.it('never calls C_SpecializationInfo.GetTalentInfo', function()
    local W = session()
    T.isnil(W.calls.badTalentInfo)
  end)
  T.it('below level 10 (no trait config): no error, E-04 says no config, E-05 is n/a with a reason', function()
    local _, _, db = session({ level = 5, talents = false })
    local r = db.runs[1].results
    T.eq(r.E04.status, 'pass-no-config')
    T.eq(r.E05.status, 'n/a'); T.truthy(r.E05.why)
    T.eq(r.E06.status, 'n/a')
  end)
  T.it('the old spell-tab API is used when the modern one is missing (fallback)', function()
    local _, _, db = session({ noModernBook = true })
    local e = db.runs[1].results.E01
    T.eq(e.status, 'fallback'); T.eq(#e.entries, 11)
    T.eq(db.runs[1].results.E07.futureCount, 2)
  end)
  T.it('a client with none of the APIs: every check still saves, no Lua error', function()
    local _, _, db = session({ noApis = true })
    local r = db.runs[1].results
    T.eq(r.E01.status, 'fail'); T.eq(r.E05.status, 'fail'); T.eq(r.E11.status, 'fail')
    for k, v in pairs(r) do T.truthy(v.status, k) ; T.falsy(tostring(v.why or ''):find('check raised', 1, true), k .. ' raised') end
  end)
  T.it('without C_Timer the run happens at once', function()
    local _, _, db = session({ timer = 'none' })
    T.eq(#db.runs, 1)
  end)
  T.it('one run per burst: a level up and talent events give one run; later talent events give their own', function()
    local W, _, db = session()
    W:fire('PLAYER_LEVEL_UP', 25); W:fire('TRAIT_CONFIG_UPDATED'); W:fire('PLAYER_TALENT_UPDATE')
    W:flush()
    T.eq(#db.runs, 2); T.eq(db.runs[2].reason, 'level up')
    T.eq(db.runs[2].triggers[1], 'PLAYER_LEVEL_UP'); T.eq(#db.runs[2].triggers, 3)
    W:fire('CHARACTER_POINTS_CHANGED')        -- within 10 s of the level-up run: no run of its own
    T.eq(#W.timers, 1)                        -- only the 10 s quiet timer
    W:flush()                                 -- 10 s pass
    W:fire('CHARACTER_POINTS_CHANGED'); W:flush()
    T.eq(#db.runs, 3); T.eq(db.runs[3].reason, 'talents')
    T.eq(db.runs[3].results.E12.events.PLAYER_LEVEL_UP.count, 1)
    T.eq(db.runs[3].results.E12.events.TRAIT_CONFIG_UPDATED.count, 1)
  end)
  T.it('keeps at most 12 runs, newest last', function()
    local W, NS, db = session()
    for i = 1, 15 do W:slash('/cicheck') end
    T.eq(#db.runs, 12); T.eq(db.runs[12].reason, 'command')
  end)
  T.it('E-14: counts combat and blocked actions that name ours only', function()
    local W, _, db = session()
    W:fire('PLAYER_REGEN_DISABLED'); W:fire('ADDON_ACTION_BLOCKED', 'SomeOtherAddon', 'X'); W:fire('PLAYER_REGEN_ENABLED')
    W:slash('/cicheck')
    local e = db.runs[2].results.E14
    T.eq(e.starts, 1); T.eq(e.ends, 1); T.eq(e.blocked, 0); T.eq(e.status, 'pass')
    T.eq(e.lockdownAtStart, true); T.eq(e.showInCombat, 'ok')
    W:fire('ADDON_ACTION_FORBIDDEN', 'ClassIntel', 'X'); W:slash('/cicheck')
    T.eq(db.runs[3].results.E14.status, 'fail')
  end)
  T.it('E-13: BiSIntel present: function names recorded, nothing called', function()
    local W = F.new()
    W.env.BiSIntel = { DetectSpec = function() error('must not be called') end, RenderList = function() error('no') end }
    F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    local e = W.env.ClassIntelCheckDB.runs[1].results.E13
    T.eq(e.loaded, true); T.eq(e.globalType, 'table'); T.eq(e.hasAPI, false)
    T.eq(e.functionNames[1], 'DetectSpec')
  end)
  T.it('a saved file from an earlier session is kept and added to', function()
    local W = F.new()
    W.env.ClassIntelCheckDB = { version = 1, runs = { { reason = 'old' } } }
    F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(#W.env.ClassIntelCheckDB.runs, 2); T.eq(W.env.ClassIntelCheckDB.runs[1].reason, 'old')
  end)
end)

T.describe('ClassIntelCheck: false answers stay false (regression, M1)', function()
  T.it('IsSpellKnown false is saved as false, not n/a; BiSIntel not loaded is false', function()
    local W = F.new()
    local NS = F.load(W, 'ClassIntelCheck', root)
    T.eq(NS.known(20473).ik, false)
    W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E13.loaded, false)
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E04.unspent, false)
  end)
end)

-- M1 live-test fixes (the user's M1 report, 2026-12-19) and the audit for correct answers reported as failures
local BOOK60 = { { 635, 'Holy Light', 1 }, { 20271, 'Judgement', 1 }, { 6603, 'Attack', 1, false, '', 'General' } }

T.describe('ClassIntelCheck: correct answers are not failures (M1 fixes)', function()
  T.it('E-07 at level 60 with nothing left to learn is n/a, not fail (bug 1)', function()
    local _, _, db = session({ level = 60, book = BOOK60 })
    local e = db.runs[1].results.E07
    T.eq(e.status, 'n/a'); T.eq(e.maxLevel, 60); T.truthy(e.why:find('cap', 1, true))
  end)
  T.it('E-07: the cap is Forever\'s 60 even when the client reports another (M1 fix 2: it still said fail at 60)', function()
    local _, _, db = session({ level = 60, book = BOOK60, maxLevel = 80 })
    local e = db.runs[1].results.E07
    T.eq(e.status, 'n/a'); T.eq(e.maxLevel, 60); T.eq(e.clientMaxLevel, 80)
  end)
  T.it('E-07 below the cap with no future spells: fallback to the class table, labelled guide (M1 fix 2)', function()
    local _, _, db = session({ level = 2, book = BOOK60 })
    local e = db.runs[1].results.E07
    T.eq(e.status, 'fallback'); T.eq(e.source, 'guide'); T.eq(e.futureCount, 0)
    T.eq(e.path, 'class table (guide), trainer levels (E-15)')
  end)
  T.it('E-07 with no spellbook read is a fail', function()
    local _, _, db = session({ noApis = true })
    T.eq(db.runs[1].results.E07.status, 'fail')
  end)
  T.it('E-05 below level 10 with no talents is n/a, not fail (audit)', function()
    local _, _, db = session({ level = 5, talents = false })
    T.eq(db.runs[1].results.E05.status, 'n/a')
    local _, _, db2 = session({ level = 30, talents = false })
    T.eq(db2.runs[1].results.E05.status, 'fail')
  end)
  T.it('E-03 is pass when the client knows none of the classic IDs (that is the answer) (audit)', function()
    local W = F.new({ book = { { 999001, 'Forever Spell', 1 } } })
    W.env.C_Spell.GetSpellInfo = function(id) if id == 999001 then return { name = 'Forever Spell' } end end
    F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    local e = W.env.ClassIntelCheckDB.runs[1].results.E03
    T.eq(e.status, 'pass'); T.eq(e.idsTheClientKnows, 0); T.eq(e.idsThePlayerHas, 0)
  end)
end)

T.describe('ClassIntelCheck: E-10 before the item loads (bug 2)', function()
  T.it('empty stats are "not loaded": it waits, then reads again on GET_ITEM_INFO_RECEIVED', function()
    local W, _, db = session({ itemLate = true })
    local e = db.runs[1].results.E10
    T.eq(e.status, 'fallback'); T.eq(e.path, 'UnitDamage / UnitAttackSpeed (estimate)')
    T.eq(e.waitingFor[1], 1); T.eq(W.calls.requested, 1); T.truthy(e.slots[1].notLoaded)
    W:loadItem()
    local e2 = db.runs[1].results.E10
    T.eq(e2.status, 'pass'); T.eq(e2.path, 'C_Item.GetItemStats ITEM_MOD_DAMAGE_PER_SECOND_SHORT')
    T.eq(e2.first.status, 'fallback'); T.eq(e2.retry.trigger, 'GET_ITEM_INFO_RECEIVED'); T.eq(e2.retry.success, true)
    T.eq(db.runs[1].summary.pass >= 1, true)
  end)
  T.it('records the global GetItemStats path when C_Item has none', function()
    local _, _, db = session({ oldItemStats = true })
    T.eq(db.runs[1].results.E10.path, 'GetItemStats ITEM_MOD_DAMAGE_PER_SECOND_SHORT')
  end)
  T.it('an item event for another item changes nothing; a second event after the retry changes nothing', function()
    local W, NS, db = session({ itemLate = true })
    W:fire('GET_ITEM_INFO_RECEIVED', 555, true)
    T.eq(db.runs[1].results.E10.status, 'fallback')
    W:loadItem()
    T.falsy(NS.Run.RetryWeapon(1, true))
  end)
  T.it('loaded at once: no wait, no retry', function()
    local W, _, db = session()
    T.isnil(db.runs[1].results.E10.waitingFor); T.isnil(W.calls.requested)
  end)
end)

T.describe('ClassIntelCheck: a real failure is not reported as a pass (audit)', function()
  T.it('E-04 with no trait config at level 10+ is fail, below 10 pass-no-config', function()
    local _, _, db = session({ level = 30, talents = false })
    T.eq(db.runs[1].results.E04.status, 'fail'); T.truthy(db.runs[1].results.E04.why)
    local _, _, db2 = session({ level = 9, talents = false })
    T.eq(db2.runs[1].results.E04.status, 'pass-no-config')
  end)
end)

T.describe('ClassIntelCheck: run reasons (M1 fix 2, bug 3)', function()
  T.it('a talent event before the level up: the run is still "level up"', function()
    local W, _, db = session()
    W:fire('PLAYER_TALENT_UPDATE'); W:fire('PLAYER_LEVEL_UP', 25); W:fire('CHARACTER_POINTS_CHANGED'); W:flush()
    T.eq(#db.runs, 2); T.eq(db.runs[2].reason, 'level up')
    T.eq(table.concat(db.runs[2].triggers, ','), 'PLAYER_TALENT_UPDATE,PLAYER_LEVEL_UP,CHARACTER_POINTS_CHANGED')
  end)
  T.it('talent events alone: "talents"', function()
    local W, _, db = session()
    W:fire('TRAIT_CONFIG_UPDATED'); W:flush()
    T.eq(db.runs[2].reason, 'talents')
  end)
end)

T.describe('ClassIntelCheck: E-12 per event (M1 fix 2, bug 4)', function()
  T.it('at login: SPELLS_CHANGED pass, the rest n/a; overall pass', function()
    local W = F.new()
    F.load(W, 'ClassIntelCheck', root)
    W:fire('SPELLS_CHANGED'); W:fire('PLAYER_LOGIN'); W:flush()
    local e = W.env.ClassIntelCheckDB.runs[1].results.E12
    T.eq(e.status, 'pass'); T.eq(e.events.SPELLS_CHANGED.status, 'pass')
    T.eq(e.events.PLAYER_LEVEL_UP.status, 'n/a'); T.eq(e.events.TRAIT_CONFIG_UPDATED.status, 'n/a')
  end)
  T.it('no SPELLS_CHANGED at login is a fail', function()
    local _, _, db = session()
    local e = db.runs[1].results.E12
    T.eq(e.events.SPELLS_CHANGED.status, 'fail'); T.eq(e.status, 'fail')
  end)
  T.it('the level rose but PLAYER_LEVEL_UP was not seen: fail', function()
    local W, _, db = session()
    W:setLevel(25); W:slash('/cicheck')
    T.eq(db.runs[2].results.E12.events.PLAYER_LEVEL_UP.status, 'fail')
  end)
  T.it('talent points changed: one of the three talent events is enough', function()
    local W, _, db = session()
    W.env.C_Traits.GetNodeInfo = (function(orig) return function(c, n) local r = orig(c, n); if r and n == 301 then r.ranksPurchased = 1 end; return r end end)(W.env.C_Traits.GetNodeInfo)
    W:slash('/cicheck')
    local e = db.runs[2].results.E12.events
    T.eq(e.TRAIT_CONFIG_UPDATED.status, 'fail'); T.eq(e.CHARACTER_POINTS_CHANGED.status, 'fail')
    W:fire('CHARACTER_POINTS_CHANGED'); W:flush()
    local e2 = db.runs[3].results.E12.events
    T.eq(e2.CHARACTER_POINTS_CHANGED.status, 'pass'); T.eq(e2.TRAIT_CONFIG_UPDATED.status, 'n/a')
  end)
  T.it('the weapon changed without PLAYER_EQUIPMENT_CHANGED: fail; with it: pass', function()
    local W, _, db = session()
    W.env.GetInventoryItemID = function(u, slot) if slot == 16 then return 2 end end
    W:slash('/cicheck')
    T.eq(db.runs[2].results.E12.events.PLAYER_EQUIPMENT_CHANGED.status, 'fail')
    W:fire('PLAYER_EQUIPMENT_CHANGED', 16); W:slash('/cicheck')
    T.eq(db.runs[3].results.E12.events.PLAYER_EQUIPMENT_CHANGED.status, 'pass')
  end)
end)

local function trainer(W, list, opts)
  opts = opts or {}
  W.env.GetNumTrainerServices = function() return W.trainerOpen and #list or 0 end
  W.env.GetTrainerServiceInfo = function(i) local s = list[i]; if s then return s[1], s[2], s[3] end end
  if not opts.noLevel then W.env.GetTrainerServiceLevelReq = function(i) return list[i] and list[i][4] end end
  W.env.GetTrainerServiceTypeFilter = function(f) return f ~= 'used' end
  W.env.SetTrainerServiceTypeFilter = function() W.calls.setFilter = true end
  W.env.BuyTrainerService = function() W.calls.bought = true end
end
local SERVICES = { { 'Druid', nil, 'header' }, { 'Moonfire', 'Rank 2', 'available', 10 }, { 'Rejuvenation', 'Rank 1', 'unavailable', 4 },
  { 'Wrath', 'Rank 2', 'used', 6 } }

T.describe('ClassIntelCheck: E-15 the trainer window (M1 fix 2)', function()
  T.it('no trainer open: n/a in every run', function()
    local W = F.new(); trainer(W, SERVICES)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E15.status, 'n/a')
  end)
  T.it('the trainer opens: one run 1.5 s later with each service, category and level; filter read, never set; nothing bought', function()
    local W = F.new(); trainer(W, SERVICES)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    W.trainerOpen = true
    W:fire('TRAINER_SHOW'); W:fire('TRAINER_SHOW'); W:flush()
    local db = W.env.ClassIntelCheckDB
    T.eq(#db.runs, 2); T.eq(db.runs[2].reason, 'trainer')
    local e = db.runs[2].results.E15
    T.eq(e.status, 'pass'); T.eq(#e.services, 3); T.eq(e.withLevel, 3)
    T.eq(e.services[2].n, 'Rejuvenation'); T.eq(e.services[2].level, 4); T.eq(e.services[2].cat, 'unavailable')
    T.eq(e.filter.unavailable, true); T.eq(e.filter.used, false)
    T.isnil(W.calls.setFilter); T.isnil(W.calls.bought)
    W:fire('TRAINER_SHOW'); W:flush(); T.eq(#db.runs, 2)            -- once per visit
    W:fire('TRAINER_CLOSED'); W:fire('TRAINER_SHOW'); W:flush(); T.eq(#db.runs, 3)
  end)
  T.it('no GetTrainerServiceLevelReq: fallback; no GetNumTrainerServices: fail', function()
    local W = F.new(); trainer(W, SERVICES, { noLevel = true }); W.trainerOpen = true
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E15.status, 'fallback')
    local _, _, db = session()
    T.eq(db.runs[1].results.E15.status, 'fail')
  end)
end)
