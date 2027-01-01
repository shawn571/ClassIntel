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
    T.truthy(table.concat(W.chat, '\n'):find('run 1 saved', 1, true))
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

-- the trainer as observed on 1.60.1 (D-005): GetTrainerServiceInfo -> name, service type, icon file ID
local function trainer(W, list, opts)
  opts = opts or {}
  W.filters = opts.filters or { available = true, unavailable = true, used = false }
  W.env.GetNumTrainerServices = function() return W.trainerOpen and #list or 0 end
  W.env.GetTrainerServiceInfo = function(i) local s = list[i]; if s then return s[1], s[2], s[3], s[2] == 'header' end end
  if not opts.noLevel then W.env.GetTrainerServiceLevelReq = function(i) return list[i] and list[i][4] end end
  W.env.GetTrainerServiceTypeFilter = function(f) return W.filters[f] end
  W.env.SetTrainerServiceTypeFilter = function() W.calls.setFilter = true end
  W.env.BuyTrainerService = function() W.calls.bought = true end
  W.env.C_TooltipInfo = { GetTrainerService = function(i) local s = list[i]; if s and s[5] then return { id = s[5], type = 1 } end end }
  local sub = W.env.C_Spell.GetSpellSubtext
  W.env.C_Spell.GetSpellSubtext = function(id) if id == 8936 then return 'Rank 2' end; if id == 774 then return '' end; return sub(id) end
end
local SERVICES = { { 'Balance', 'header', 'nil' }, { 'Moonfire', 'available', 136096, 10, 8921 }, { 'Rejuvenation', 'unavailable', 136081, 4, 774 },
  { 'Regrowth', 'used', 136085, 12, 8936 } }

local function visit(opts, list)
  local W = F.new(); trainer(W, list or SERVICES, opts)
  F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
  W.trainerOpen = true
  W:fire('TRAINER_SHOW'); W:flush()
  return W, W.env.ClassIntelCheckDB
end

T.describe('ClassIntelCheck: E-15 the trainer window', function()
  T.it('no trainer open: n/a in every run', function()
    local W = F.new(); trainer(W, SERVICES)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E15.status, 'n/a')
  end)
  T.it('one run 1.5 s after the window opens, once per visit; filter read, never set; nothing bought', function()
    local W, db = visit()
    T.eq(#db.runs, 2); T.eq(db.runs[2].reason, 'trainer')
    local e = db.runs[2].results.E15
    T.eq(e.status, 'pass'); T.eq(e.read.trigger, 'trainer')
    T.isnil(W.calls.setFilter); T.isnil(W.calls.bought)
    W:fire('TRAINER_SHOW'); W:flush(); T.eq(#db.runs, 2)
    W:fire('TRAINER_CLOSED'); W:fire('TRAINER_SHOW'); W:flush(); T.eq(#db.runs, 3)
  end)
  T.it('fields as observed: name, service type, icon ID, raw values, spell ID, level, rank text (0.1.3-m1)', function()
    local _, db = visit()
    local sv = db.runs[2].results.E15.services
    T.eq(sv[2].name, 'Moonfire'); T.eq(sv[2].type, 'available'); T.eq(sv[2].icon, 136096); T.eq(sv[2].level, 10); T.eq(sv[2].id, 8921)
    T.eq(sv[2].raw[1], 'Moonfire'); T.eq(sv[2].raw[2], 'available'); T.eq(sv[2].raw[3], 136096); T.eq(sv[2].raw[4], false)
    T.eq(sv[4].rank, 'Rank 2'); T.eq(sv[3].rank, 'no rank')
    T.isnil(sv[2].cat); T.isnil(sv[2].sub)
    T.eq(db.runs[2].results.E15.types.unavailable, 1)
  end)
  T.it('header rows are stored, flagged, and not counted as spells', function()
    local _, db = visit()
    local e = db.runs[2].results.E15
    T.eq(e.services[1].header, true); T.eq(e.services[1].name, 'Balance'); T.isnil(e.services[1].level)
    T.eq(e.headers, 1); T.eq(e.withLevel, 3)
  end)
  T.it('every row is stored: 95 rows give 95, complete (D-006 bug 1: 0.1.2-m1 stopped at 80)', function()
    local list = {}
    for i = 1, 95 do list[i] = (i % 10 == 1) and { 'Tree ' .. i, 'header', 'nil' } or { 'Spell ' .. i, 'unavailable', 100 + i, 20 + i, 1000 + i } end
    local _, db = visit(nil, list)
    local e = db.runs[2].results.E15
    T.eq(e.count, 95); T.eq(e.stored, 95); T.eq(#e.services, 95); T.eq(e.complete, true); T.eq(e.headers, 10)
    T.isnil(e.truncated)
  end)
  T.it('a broken count above the guard is cut and says so', function()
    local list = {}
    for i = 1, 1005 do list[i] = { 'S' .. i, 'unavailable', 1, 30 } end
    local _, db = visit(nil, list)
    local e = db.runs[2].results.E15
    T.eq(e.stored, 1000); T.eq(e.truncated, 5); T.eq(e.complete, false)
  end)
  T.it('a filter ticked during the visit is read again on TRAINER_UPDATE (D-006 bug 2)', function()
    local W, db = visit()
    T.eq(db.runs[2].results.E15.filter.used.on, false)
    W.filters.used = true
    W:fire('TRAINER_UPDATE'); W:fire('TRAINER_UPDATE'); W:flush()       -- one re-read per burst
    local e = db.runs[2].results.E15
    T.eq(#db.runs, 2)
    T.eq(e.filter.used.on, true); T.eq(e.read.trigger, 'TRAINER_UPDATE')
    T.eq(#e.reads, 1); T.eq(e.reads[1].filter.used.on, false); T.eq(e.reads[1].trigger, 'trainer')
  end)
  T.it('filter values 1 / nil read as on / off, raw kept', function()
    local _, db = visit({ filters = { available = 1, unavailable = 1 } })
    local f = db.runs[2].results.E15.filter
    T.eq(f.available.on, true); T.eq(f.available.raw, 1); T.eq(f.used.on, false); T.eq(f.used.raw, 'nil')
  end)
  T.it('TRAINER_UPDATE with no visit, or after the window closed, changes nothing', function()
    local W = F.new(); trainer(W, SERVICES)
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    T.falsy(NS.Run.TrainerChanged())
    local W2, db = visit()
    W2:fire('TRAINER_UPDATE'); W2.trainerOpen = false; W2:flush()     -- closed before the re-read
    T.eq(db.runs[2].results.E15.status, 'pass'); T.isnil(db.runs[2].results.E15.reads)
    W2:fire('TRAINER_CLOSED'); W2:fire('TRAINER_UPDATE'); W2:flush()
    T.isnil(db.runs[2].results.E15.reads)
  end)
  T.it('a row whose call raises is stored with the error', function()
    local W = F.new(); trainer(W, SERVICES)
    local info = W.env.GetTrainerServiceInfo
    W.env.GetTrainerServiceInfo = function(i) if i == 3 then error('boom') end; return info(i) end
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    W.trainerOpen = true; W:fire('TRAINER_SHOW'); W:flush()
    local e = W.env.ClassIntelCheckDB.runs[2].results.E15
    T.eq(e.stored, 4); T.eq(e.errors, 1); T.truthy(e.services[3].error:find('boom', 1, true))
  end)
  T.it('no GetTrainerServiceLevelReq: fallback; no GetNumTrainerServices: fail', function()
    local W = F.new(); trainer(W, SERVICES, { noLevel = true }); W.trainerOpen = true
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(W.env.ClassIntelCheckDB.runs[1].results.E15.status, 'fallback')
    local _, _, db = session()
    T.eq(db.runs[1].results.E15.status, 'fail')
  end)
end)

T.describe('ClassIntelCheck: E-15 audit', function()
  T.it('the list was empty at the first read: TRAINER_UPDATE fills the visit run', function()
    local W = F.new(); trainer(W, SERVICES)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    W:fire('TRAINER_SHOW'); W:flush()                    -- trainerOpen still false: 0 services
    local db = W.env.ClassIntelCheckDB
    T.eq(db.runs[2].results.E15.status, 'n/a')
    W.trainerOpen = true; W:fire('TRAINER_UPDATE'); W:flush()
    T.eq(db.runs[2].results.E15.status, 'pass'); T.eq(db.runs[2].results.E15.stored, 4)
  end)
end)

T.describe('ClassIntelCheck: E-16 talent groups (D-008)', function()
  local function probe(opts)
    local W = F.new(opts)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W.env.ClassIntelCheckDB.runs[1].results.E16
  end
  T.it('saves every group (id, name, order) and every node with all its groupIDs', function()
    local groups = { { groupID = 1, displayName = 'Arms', orderIndex = 0 }, { groupID = 2, displayName = 'Fury', orderIndex = 1 },
      { groupID = 3, displayName = 'Protection', orderIndex = 2 } }
    for i = 4, 28 do groups[#groups + 1] = { groupID = i, displayName = 'g' .. i, orderIndex = i - 1 } end
    local e = probe({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = groups,
      talents = { { 101, { 3 }, 2, 1 }, { 102, { 24, 3 }, 2, 2 }, { 103, { 5 }, 0, 3 } } })
    T.eq(e.status, 'pass'); T.eq(#e.groups, 28)
    T.eq(e.groups[3].id, 3); T.eq(e.groups[3].name, 'Protection'); T.eq(e.groups[3].order, 2)
    T.eq(#e.nodes, 3); T.eq(e.nodes[2].groupIDs[1], 24); T.eq(e.nodes[2].groupIDs[2], 3); T.eq(e.nodes[3].rp, 0)
    T.eq(e.pointsByAnyGroup['3'], 4); T.eq(e.pointsByFirstGroup['3'], 2); T.eq(e.pointsByFirstGroup['24'], 2)
    T.truthy(e.currencyList)
  end)
  -- D-009: 0.2.1-m2 files showed every node's groupIDs empty. Each node now keeps them three ways.
  local WAR3 = { { groupID = 501, displayName = 'Arms', orderIndex = 0, skillLineID = 26 },
    { groupID = 502, displayName = 'Fury', orderIndex = 1, skillLineID = 256 },
    { groupID = 503, displayName = 'Protection', orderIndex = 2, skillLineID = 257 } }
  T.it('each node keeps its groups as a list, a string (gs) and a count (gn); each group its skill line', function()
    local e = probe({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3,
      talents = { { 101, { 503 }, 2, 1 }, { 102, { 12835, 503 }, 2, 2 } } })
    T.eq(#e.groups, 3); T.eq(e.groups[3].skill, 257)
    T.eq(e.nodes[2].gs, '12835,503'); T.eq(e.nodes[2].gn, 2); T.eq(e.nodes[2].groupIDs[1], 12835)
    T.eq(e.nodes[1].gs, '503'); T.truthy(e.nodes[2].graw)
  end)
  T.it('the groups survive being written out the way SavedVariables are (a serializer round trip)', function()
    local e = probe({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3,
      talents = { { 101, { 12835, 503 }, 2, 1 } } })
    local function ser(v)
      if type(v) == 'table' then
        local parts = {}
        for k, x in pairs(v) do parts[#parts + 1] = '[' .. (type(k) == 'string' and string.format('%q', k) or tostring(k)) .. ']=' .. ser(x) end
        return '{' .. table.concat(parts, ',') .. '}'
      elseif type(v) == 'string' then return string.format('%q', v) end
      return tostring(v)
    end
    local back = (loadstring or load)('return ' .. ser(e.nodes))()
    T.eq(back[1].groupIDs[1], 12835); T.eq(back[1].groupIDs[2], 503); T.eq(back[1].gs, '12835,503'); T.eq(back[1].gn, 2)
  end)
  T.it('a groupIDs list that starts at 0 or has holes is still saved whole', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, 503, 2, 1 } } })
    local real = W.env.C_Traits.GetNodeInfo
    W.env.C_Traits.GetNodeInfo = function(c, n) local i = real(c, n); if i then i.groupIDs = { [0] = 12835, [1] = 503 } end; return i end
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    local node = W.env.ClassIntelCheckDB.runs[1].results.E16.nodes[1]
    T.eq(node.gn, 2); T.eq(node.gs, '503,0=12835')
  end)
  T.it('below level 10 with no talents: n/a', function()
    T.eq(probe({ level = 5, talents = false }).status, 'n/a')
  end)
  T.it('a client without the group call: the groups are empty and it says fail, no error', function()
    local W = F.new()
    W.env.C_Traits.GetGroupDisplayInfoByTreeID = nil
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    local e = W.env.ClassIntelCheckDB.runs[1].results.E16
    T.eq(e.status, 'fail'); T.eq(e.why, 'no groups')
  end)
end)

T.describe('ClassIntelCheck: race, stats records and mobs (E-17, D-009)', function()
  local function boot(opts)
    local W = F.new(opts)
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  T.it('each run saves the race file name and race ID, never the localized name', function()
    local W, NS, db = boot({ race = { 'Tauren (localized)', 'Tauren', 6 } })
    T.eq(db.runs[1].race, 'Tauren'); T.eq(db.runs[1].raceID, 6)
    for _, s in ipairs(F.strings(db)) do T.falsy(s:find('localized', 1, true)) end
  end)
  T.it('E-17: base, stat, plus and minus per stat; health, mana, melee and spell crit, dodge, form', function()
    local W, NS, db = boot({ stats = { { 20, 22, 2, 0 }, { 18, 18, 0, 0 }, { 21, 21, 0, 0 }, { 19, 20, 1, 0 }, { 20, 22, 2, 0 } } })
    local e = db.runs[1].results.E17
    T.eq(e.status, 'pass'); T.eq(e.stats.str.base, 20); T.eq(e.stats.str.pos, 2); T.eq(e.stats.spi.stat, 22)
    T.eq(e.maxHealth, 500); T.eq(e.maxMana, 400); T.eq(e.meleeCrit, 5.5); T.eq(e.dodge, 4.25)
    T.eq(e.spellCrit.holy, 3.2); T.eq(e.form, 0)
  end)
  T.it('E-17 (D-031): armor from UnitArmor, and Stamina, Intellect and armor summed from the worn items', function()
    local W, NS, db = boot({ worn = { [5] = 'item:5', [16] = 'item:1' } })
    local e = db.runs[1].results.E17
    T.eq(e.armor.base, 300); T.eq(e.armor.effective, 330); T.eq(e.armor.pos, 30)
    T.eq(e.gear.worn, 2); T.eq(e.gear.sta, 16); T.eq(e.gear.int, 3); T.eq(e.gear.armor, 90); T.eq(e.gear.notLoaded, 0)
    T.eq(e.gear.noGear, false)
    local rec
    for _, r in pairs(db.stats) do rec = r end
    T.eq(rec.gear.sta, 16); T.eq(rec.armor.effective, 330)
  end)
  T.it('E-17 (D-031): a character wearing nothing is marked noGear, with zero gear stats', function()
    local W, NS, db = boot({ naked = true })
    local e = db.runs[1].results.E17
    T.eq(e.gear.worn, 0); T.eq(e.gear.noGear, true); T.eq(e.gear.sta, 0)
  end)
  T.it('E-17 (D-031): an item not loaded yet is counted, and its stats are left out of the sums', function()
    local W, NS, db = boot({ itemLate = true, worn = { [5] = 'item:5', [16] = 'item:1' } })
    local e = db.runs[1].results.E17
    T.eq(e.gear.worn, 2); T.eq(e.gear.notLoaded, 1); T.eq(e.gear.sta, 12)
  end)
  local K24, K25 = 'PALADIN:Human:24:spec Retribution:cfg77:form0:gearworn', 'PALADIN:Human:25:spec Retribution:cfg77:form0:gearworn'
  T.it('one stats record per class, race, level and form, kept apart from the 12-run cap', function()
    local W, NS, db = boot()
    T.truthy(db.stats[K24])
    for i = 1, 20 do NS.Run.RunAll('command') end
    T.eq(#db.runs, 12)
    W:setLevel(25); NS.Run.RunAll('level up')
    for i = 1, 20 do NS.Run.RunAll('command') end
    T.truthy(db.stats[K24]); T.truthy(db.stats[K25])
    T.eq(db.stats[K25].level, 25)
  end)
  T.it('a shapeshift saves a record in that form and how it differs from no form', function()
    local W, NS, db = boot({ class = 'DRUID', classLoc = 'Druid', race = { 'Tauren', 'Tauren', 6 }, talents = false, level = 11 })
    W.env.UnitStat = function(u, i) if W.form == 1 then return 30 + i, 30 + i, 0, 0 end; return 20 + i, 20 + i, 0, 0 end
    W:setForm(0); W:setForm(1)
    local rec = db.stats['DRUID:Tauren:11:spec none:cfgnone:form1:gearworn']
    T.truthy(rec); T.eq(rec.vsNoForm.str.base, 10); T.eq(rec.vsNoForm.str.stat, 10)
  end)
  T.it('a target mob: level, classification, max health, kind; once per kind; never a player', function()
    local W, NS, db = boot()
    W:setTarget({ 23, 'normal', 980, false, 'Beast' })
    W:setTarget({ 23, 'normal', 980, false, 'Beast' })
    W:setTarget({ 25, 'elite', 3100, false, 'Humanoid' })
    W:setTarget({ 24, 'normal', 700, true, 'Humanoid' })            -- a player: never saved
    T.eq(#db.mobs, 2); T.eq(db.mobs[1].level, 23); T.eq(db.mobs[1].seen, 2); T.eq(db.mobs[2].classification, 'elite')
    T.eq(db.mobs[1].playerLevel, 24)
    for i = 1, 80 do W:setTarget({ i, 'normal', i * 10, false, 'Beast' }) end
    T.eq(#db.mobs, NS.Run.MAX_MOBS)
    noPrivate(db)
  end)
  T.it('a client without the stat calls: E-17 fails, no error, no record', function()
    local W, NS, db = boot({ noApis = true })
    T.eq(db.runs[1].results.E17.status, 'fail'); T.isnil(db.stats)
  end)
end)

T.describe('ClassIntelCheck: M2 fix 3 probe bugs (D-011)', function()
  local WAR3 = { { groupID = 501, displayName = 'Arms', orderIndex = 0, skillLineID = 26 },
    { groupID = 502, displayName = 'Fury', orderIndex = 1, skillLineID = 256 },
    { groupID = 503, displayName = 'Protection', orderIndex = 2, skillLineID = 257 } }
  local function boot(W)
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return NS, W.env.ClassIntelCheckDB
  end
  T.it('(b) a groupIDs list that only answers by index (pairs and # see nothing) is still saved, as groupIDs', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3,
      talents = { { 101, { 12835, 503 }, 2, 1 }, { 102, { 503 }, 2, 2 } } })
    local real = W.env.C_Traits.GetNodeInfo
    W.env.C_Traits.GetNodeInfo = function(c, n)
      local i = real(c, n)
      if i then local list = i.groupIDs; i.groupIDs = setmetatable({}, { __index = function(_, k) return list[k] end }) end
      return i
    end
    local NS, db = boot(W)
    local e = db.runs[1].results.E16
    T.eq(e.nodes[1].groupIDs[1], 12835); T.eq(e.nodes[1].groupIDs[2], 503); T.eq(e.nodes[1].gs, '12835,503')
    T.eq(e.groupCheck.nodes, 2); T.eq(e.groupCheck.withGroups, 2)
    T.eq(e.pointsByAnyGroup['503'], 4)
    local said = false
    for _, l in ipairs(W.chat) do if l:find('E-16: 2 of 2 talent nodes have groupIDs saved', 1, true) then said = true end end
    T.truthy(said, 'a chat line says how many nodes have groups')
  end)
  T.it('(b) the first 3 nodes with points save every field name and type the API gives', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    local NS, db = boot(W)
    local nf = db.runs[1].results.E16.nodeFields
    T.eq(#nf, 1); T.truthy(nf[1].fields:find('groupIDs:table', 1, true)); T.truthy(nf[1].fields:find('ranksPurchased:number', 1, true))
  end)
  T.it('(a) targeting 3 mobs saves 3 records, says so in chat, and keeps a log of every target event', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    W.env.UnitIsPlayer = function(u) if u == 'player' then return true end end      -- the game gives nil for a mob
    local NS, db = boot(W)
    W:setTarget({ 13, 'normal', 300, false, 'Beast' }); W:setTarget(nil)
    W:setTarget({ 14, 'normal', 340, false, 'Humanoid' }); W:setTarget({ 12, 'elite', 900, false, 'Undead' })
    T.eq(#db.mobs, 3)
    T.eq(db.mobLog.events, 4); T.eq(db.mobLog.saved, 3); T.eq(db.mobLog.noTarget, 1)
    T.truthy(W.chat[#W.chat]:find('mob 3 saved (level 12, elite)', 1, true))
  end)
  T.it('(a) an error while reading a target is saved in the log, never lost', function()
    local W = F.new()
    local NS, db = boot(W)
    W.env.UnitClassification = function() error('boom') end
    W:setTarget({ 13, 'normal', 300, false, 'Beast' })
    T.eq(#(db.mobs or {}), 1)                                      -- NS.call keeps going: the field is just missing
    T.isnil(db.mobs[1].classification)
  end)
  T.it('(c) stats are keyed by talent loadout too: a dual-spec switch is a new record, not a "form"', function()
    local W = F.new()
    local NS, db = boot(W)
    T.truthy(db.stats['PALADIN:Human:24:spec Retribution:cfg77:form0:gearworn'])
    -- the switch: another config, points in Protection
    W.env.C_ClassTalents.GetActiveConfigID = function() return 78 end
    local cfg = W.env.C_Traits.GetConfigInfo
    W.env.C_Traits.GetConfigInfo = function(id) return cfg(77) end
    local node = W.env.C_Traits.GetNodeInfo
    W.env.C_Traits.GetNodeInfo = function(c, n) local i = node(77, n); if i then i.groupIDs = { 2 } end; return i end
    NS.Run.RunAll('talents')
    local rec = db.stats['PALADIN:Human:24:spec Protection:cfg78:form0:gearworn']
    T.truthy(rec); T.eq(rec.spec, 'Protection'); T.eq(rec.configID, 78)
    T.truthy(db.stats['PALADIN:Human:24:spec Retribution:cfg77:form0:gearworn'], 'the first spec kept')
  end)
  T.it('(c) the aura or stance on is saved by name with each record', function()
    local W = F.new({ names = { [465] = 'Devotion Aura' }, form = 1 })
    W.env.GetShapeshiftFormInfo = function(i) if i == 1 then return 135893, true, true, 465 end end
    local NS, db = boot(W)
    local rec = db.stats['PALADIN:Human:24:spec Retribution:cfg77:form1:gearworn']
    T.truthy(rec); T.eq(rec.formSpell, 465); T.eq(rec.formName, 'Devotion Aura')
  end)

  -- D-012 bug 1: on Forever the target's max health is a secret value (0.2.3-m2: "invalid value (secret) at index 3
  -- in table for 'concat'", events 12, saved 0, errors 0). The stub: a value tostring cannot make a string of.
  local SECRET = setmetatable({}, { __tostring = function(t) return t end })
  local function secretWorld(withAPI)
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    W.env.UnitIsPlayer = function(u) if u == 'player' then return true end end
    local hm = W.env.UnitHealthMax
    W.env.UnitHealthMax = function(u) if u == 'target' then return SECRET end; return hm(u) end
    if withAPI then
      W.env.issecretvalue = function(v) return v == SECRET end
      W.env.canaccessvalue = function(v) return v ~= SECRET end
    end
    return W
  end
  T.it('D-012 (1) a secret max health is saved as "secret": 3 mobs saved, 0 errors, and the API is recorded', function()
    local W = secretWorld(true)
    local NS, db = boot(W)
    W:setTarget({ 13, 'normal', 300, false, 'Beast' }); W:setTarget({ 14, 'normal', 340, false, 'Humanoid' })
    W:setTarget({ 12, 'elite', 900, false, 'Undead' })
    T.eq(#db.mobs, 3); T.eq(db.mobLog.saved, 3); T.eq(db.mobLog.errors, 0); T.isnil(db.mobLog.lastError)
    T.eq(db.mobs[1].maxHealth, 'secret'); T.eq(db.mobs[1].secret.maxHealth, 'issecretvalue'); T.eq(db.mobs[1].level, 13)
    T.eq(db.mobLog.secretAPI.issecretvalue, 'function'); T.eq(db.mobLog.secretAPI.canaccessvalue, 'function')
    T.eq(db.runs[1].discover.globals.issecretvalue, 'function')
    T.truthy(W.chat[#W.chat]:find('mob 3 saved (level 12, elite, secret: maxHealth)', 1, true))
    for _, m in ipairs(db.mobs) do for k, v in pairs(m) do T.truthy(v ~= SECRET, 'no secret saved in ' .. k) end end
  end)
  T.it('D-012 (1) without issecretvalue / canaccessvalue, a value that cannot become a string is still "secret"', function()
    local W = secretWorld(false)
    local NS, db = boot(W)
    W:setTarget({ 13, 'normal', 300, false, 'Beast' })
    T.eq(#db.mobs, 1); T.eq(db.mobs[1].maxHealth, 'secret'); T.eq(db.mobs[1].secret.maxHealth, 'no string')
    T.eq(db.mobLog.secretAPI.issecretvalue, 'nil'); T.eq(db.mobLog.errors, 0)
  end)
  T.it('D-012 (1) a failure while recording counts as an error and sets lastError together', function()
    local W = secretWorld(true)
    local NS, db = boot(W)
    NS.Checks.Target = function() error('boom') end
    W:setTarget({ 13, 'normal', 300, false, 'Beast' })
    T.eq(db.mobLog.events, 1); T.eq(db.mobLog.errors, 1); T.truthy(db.mobLog.lastError:find('boom', 1, true))
    T.eq(db.mobLog.saved, 0)
    -- a failure after the target was read (0.2.3-m2: the key and the chat line were outside the pcall)
    NS.Checks.Target = function() return { level = 13, classification = 'normal' } end
    local print = NS.print
    NS.print = function() error('chat broke') end
    W:setTarget({ 13, 'normal', 300, false, 'Beast' })
    NS.print = print
    T.eq(db.mobLog.events, 2); T.eq(db.mobLog.errors, 2); T.truthy(db.mobLog.lastError:find('chat broke', 1, true))
  end)
  T.it('D-012 (1) NS.plain and NS.raw never return a secret', function()
    local W = secretWorld(true)
    local NS = boot(W)
    T.eq(NS.plain(SECRET), 'secret'); T.eq(NS.raw(SECRET), 'secret'); T.eq(NS.plain(5), 5); T.eq(NS.plain('a'), 'a')
    T.isnil(NS.plain(nil)); T.eq(NS.orNA(true, SECRET), 'secret')
  end)
  -- D-012 bug 2: the E-16 line is printed after every run, also when talents are not ready yet; then E-16 is read again
  T.it('D-012 (2) talents not ready at login: the E-16 line says so, and a retry reads them and prints the count', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    local get = W.env.C_ClassTalents.GetActiveConfigID
    local ready = false
    W.env.C_ClassTalents.GetActiveConfigID = function() if ready then return get() end end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    local db = W.env.ClassIntelCheckDB
    local all = table.concat(W.chat, '\n')
    T.truthy(all:find('run 1 saved', 1, true)); T.truthy(all:find('E-16: talent groups not read (fail: no config or tree)', 1, true))
    T.eq(db.runs[1].results.E16.status, 'fail')
    ready = true
    W:flush()                                                         -- the retry, 5 s later
    T.truthy(W.chat[#W.chat]:find('E-16: 1 of 1 talent nodes have groupIDs saved', 1, true))
    T.eq(db.runs[1].results.E16.groupCheck.withGroups, 1); T.eq(db.runs[1].results.E16.tries, 1)
    T.eq(db.runs[1].results.E04.status, 'pass')
    T.eq(#db.runs, 1, 'the retry fills the same run')
  end)
  T.it('D-012 (2) the retry stops after 3 tries', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    W.env.C_ClassTalents.GetActiveConfigID = function() return nil end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN')
    for _ = 1, 8 do W:flush() end
    local n = 0
    for _, l in ipairs(W.chat) do if l:find('E-16: talent groups not read', 1, true) then n = n + 1 end end
    T.eq(n, 4); T.eq(#W.timers, 0)
  end)
  T.it('D-013 nit 1: a mob log from another version starts again (no old lastError beside errors 0)', function()
    local W = F.new({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, groups = WAR3, talents = { { 101, { 503 }, 2, 1 } } })
    W.env.UnitIsPlayer = function(u) if u == 'player' then return true end end
    W.env.ClassIntelCheckDB = { version = 1, runs = {}, mobLog = { version = '0.2.3-m2', events = 12, saved = 0, errors = 0,
      lastError = "Run.lua:197: invalid value (secret) at index 3 in table for 'concat'" } }
    local NS, db = boot(W)
    W:setTarget({ 13, 'normal', 300, false, 'Beast' })
    T.eq(db.mobLog.version, NS.VERSION); T.isnil(db.mobLog.lastError); T.eq(db.mobLog.events, 1); T.eq(db.mobLog.errors, 0)
    NS.Checks.Target = function() error('boom') end
    W:setTarget({ 14, 'normal', 300, false, 'Beast' })
    T.eq(db.mobLog.lastErrorVersion, NS.VERSION); T.eq(db.mobLog.errors, 1)
  end)
end)

T.describe('ClassIntelCheck: E-18 the talents that pick the steps (D-014)', function()
  local NAMES = { [7001] = 'Unsealed Wrath', [7002] = 'Seal of Command', [7003] = 'Consecrated Ground' }
  local function probe(opts)
    local W = F.new(opts)
    F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W.env.ClassIntelCheckDB.runs[1].results.E18
  end
  T.it('finds each name in the tree with its spell ID and ranks, bought or not; IsPlayerSpell agrees: pass', function()
    local bought = { [7002] = true }
    local e = probe({ level = 40, names = NAMES, isPlayerSpell = function(id) return bought[id] == true end,
      talents = { { 1, 3, 0, 7001 }, { 2, 3, 1, 7002 }, { 3, 1, 0, 7003 }, { 4, 3, 5, 20117 } } })
    T.eq(e.status, 'pass'); T.eq(e.found, 3); T.eq(e.agree, 3)
    T.eq(e.talents['Unsealed Wrath'].spell, 7001); T.eq(e.talents['Unsealed Wrath'].bought, false)
    T.eq(e.talents['Seal of Command'].rank, 1); T.eq(e.talents['Seal of Command'].known.ip, true)
  end)
  T.it('IsPlayerSpell disagreeing with the ranks bought: fallback, not pass', function()
    local e = probe({ level = 40, names = NAMES, isPlayerSpell = function() return false end,
      talents = { { 1, 3, 1, 7001 }, { 2, 3, 1, 7002 }, { 3, 1, 0, 7003 } } })
    T.eq(e.status, 'fallback'); T.eq(e.agree, 1)
  end)
  T.it('a name missing from the tree: fallback; none: fail; another class or no talents: n/a', function()
    T.eq(probe({ level = 40, names = NAMES, talents = { { 1, 3, 1, 7001 } } }).status, 'fallback')
    T.eq(probe({ level = 40, names = NAMES, talents = { { 4, 3, 5, 20117 } } }).status, 'fail')
    T.eq(probe({ class = 'NOCLASS', classLoc = 'Noclass', level = 40 }).status, 'n/a')
    T.eq(probe({ class = 'WARRIOR', classLoc = 'Warrior', level = 40, names = { [12862] = 'Improved Slam', [20500] = 'Improved Berserker Rage', [1310222] = 'Spearing Strike' },
      talents = { { 1, 1, 1, 12862 }, { 2, 2, 0, 20500 }, { 3, 1, 1, 1310222 } } }).found, 3)
    T.eq(probe({ level = 5, talents = false }).status, 'n/a')
  end)
end)

T.describe('E-18: the probe checks every talent that picks a step variant (D-014)', function()
  T.it('for each class with steps, BRANCH_TALENTS names every talent a variant needs', function()
    local W = F.new()
    local NS = F.load(W, 'ClassIntelCheck', root)
    local CI = F.load(F.new(), 'ClassIntel', root)
    local n = 0
    for cls, P in pairs(CI.Data.PLAY) do
      local want = {}
      for _, name in ipairs(NS.Checks.BRANCH_TALENTS[cls] or {}) do want[name] = true end
      for _, def in pairs(P.specs) do
        for _, v in ipairs(def.variants or {}) do
          for _, name in ipairs(v.needs) do n = n + 1; T.truthy(want[name], cls .. ': the probe does not check ' .. name) end
        end
      end
    end
    T.truthy(n >= 10)
  end)
end)

T.describe('E-19: the leveling log (D-018)', function()
  local function lvl(opts)
    local W = F.new(opts)
    local t, xp, hp = 100, 50, 300
    W.env.GetTime = function() return t end
    W.env.UnitXP = function() return xp end
    W.env.UnitXPMax = function() return 400 end
    W.env.UnitHealth = function() return hp end
    W.env.UnitHealthMax = function() return 300 end
    W.env.UnitPower = function() return 400 end
    local NS = F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, function(a, b, c) t = a or t; xp = b or xp; hp = c or hp end
  end
  T.it('a fight: its length, the experience it gave, and the rest until health is full', function()
    local W, NS, set = lvl({ level = 12 })
    W:fire('PLAYER_REGEN_DISABLED')
    set(112, 80, 150)
    W:fire('PLAYER_REGEN_ENABLED')
    set(130, nil, 300)
    W:fire('UNIT_HEALTH', 'player')
    local L = W.env.ClassIntelCheckDB.leveling
    local r = L.byClass.PALADIN.byLevel['12']
    T.eq(r.fights, 1); T.eq(r.xpFights, 1); T.eq(r.fightSec, 12); T.eq(r.rests, 1); T.eq(r.restSec, 18)
    T.eq(L.byClass.PALADIN.recent[1].xp, 30); T.eq(L.byClass.PALADIN.recent[1].rest, 18)
    T.eq(NS.Leveling.E19().status, 'pass')
  end)
  T.it('a rest cut short by the next fight, and a death', function()
    local W, NS, set = lvl({ level = 12 })
    W:fire('PLAYER_REGEN_DISABLED'); set(110, 60, 100); W:fire('PLAYER_REGEN_ENABLED')
    set(115); W:fire('PLAYER_REGEN_DISABLED')
    set(120, nil, 0); W:fire('PLAYER_DEAD'); W:fire('PLAYER_REGEN_ENABLED')
    local r = W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.byLevel['12']
    T.eq(r.restsCut, 1); T.eq(r.restSec, 5); T.eq(r.deaths, 1); T.eq(r.fights, 2)
    T.truthy(W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.recent[2].died)
  end)
  T.it('schema 2 (D-025): per class, kept across probe versions; schema 1 rows kept under legacy', function()
    local W = F.new({ level = 5, class = 'MAGE', classLoc = 'Mage' })
    W.env.ClassIntelCheckDB = { leveling = { version = '0.3.0-m3', byLevel = { ['4'] = { fights = 3 } }, recent = {}, secret = {} } }
    local t, hp = 100, 300
    W.env.GetTime = function() return t end
    W.env.UnitHealth = function() return hp end
    W.env.UnitHealthMax = function() return 300 end
    W.env.UnitPower = function() return 400 end
    W.env.UnitPowerMax = function() return 400 end
    local NS = F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    W:fire('PLAYER_REGEN_DISABLED'); t = 110; hp = 200; W:fire('PLAYER_REGEN_ENABLED')
    local L = W.env.ClassIntelCheckDB.leveling
    T.eq(L.schema, 2); T.eq(L.legacy['4'].fights, 3)
    T.eq(L.byClass.MAGE.byLevel['5'].fights, 1); T.isnil(L.byClass.PALADIN)
    L.version = 'an older probe'                       -- a new probe version keeps the log
    W:fire('PLAYER_REGEN_DISABLED'); t = 120; W:fire('PLAYER_REGEN_ENABLED')
    T.eq(W.env.ClassIntelCheckDB.leveling.byClass.MAGE.byLevel['5'].fights, 2)
    T.eq(NS.Leveling.E19().classes, 'MAGE')
  end)
  T.it('travel from full health and mana to the next pull (capped), tough fights and the spells cast', function()
    local W, NS, set = lvl({ level = 12 })
    W:fire('PLAYER_REGEN_DISABLED'); set(110, 60, 300); W:fire('PLAYER_REGEN_ENABLED')   -- ends full: travel starts
    set(130); W:setTarget({ 16, 'normal', 500 }); W:fire('PLAYER_REGEN_DISABLED')
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-guid-1', 20271)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-guid-2', 20271)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'target', 'Cast-guid-3', 9999)        -- not the player's: not counted
    set(140, 90, 300); W:fire('PLAYER_REGEN_ENABLED')
    set(1000); W:fire('PLAYER_REGEN_DISABLED')                                 -- a long break: capped
    local C = W.env.ClassIntelCheckDB.leveling.byClass.PALADIN
    local r = C.byLevel['12']
    T.eq(r.travels, 2); T.eq(r.travelSec, 20 + NS.Leveling.TRAVEL_CAP); T.eq(r.toughFights, 1)
    T.eq(C.casts['12'][20271], 2); T.isnil(C.casts['12'][9999])
    for k in pairs(C.casts['12']) do T.eq(type(k), 'number') end
  end)
  T.it('health lost and mana used in each fight, in % of max (D-025: sets enemy damage apart from food speed)', function()
    local W, NS, set = lvl({ level = 12 })
    local mana = 400
    W.env.UnitPowerMax = function() return 400 end
    W.env.UnitPower = function() return mana end
    W:fire('PLAYER_REGEN_DISABLED'); set(110, 60, 150); mana = 100; W:fire('PLAYER_REGEN_ENABLED')
    local r = W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.byLevel['12']
    T.eq(r.hpFights, 1); T.eq(r.hpLost, 50); T.eq(r.manaFights, 1); T.eq(r.manaUsed, 75)
    set(200, nil, 300); mana = 400; W:fire('UNIT_HEALTH', 'player')
    W:fire('PLAYER_REGEN_DISABLED'); set(210, nil, 270); W:fire('PLAYER_REGEN_ENABLED')
    T.eq(r.hpLost, 60); T.eq(r.manaUsed, 75)
    T.eq(W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.recent[2].hpLost, 10)
  end)
  T.it('the talent build of each fight (D-026): read on login and on a talent event, never in a fight', function()
    local W, NS, set = lvl({ level = 12, talents = { { 301, 1, 2, 1001 }, { 205, 1, 1, 1002 }, { 400, 2, 0, 1003 } } })
    local C = function() return W.env.ClassIntelCheckDB.leveling.byClass.PALADIN end
    T.eq(NS.Leveling.build, '205:1,301:2')
    local calls, real = 0, W.env.C_Traits.GetNodeInfo
    W.env.C_Traits.GetNodeInfo = function(...) calls = calls + 1; return real(...) end
    W:fire('PLAYER_REGEN_DISABLED'); set(110, 60, 150); W:fire('PLAYER_REGEN_ENABLED')
    T.eq(calls, 0, 'no talent read at a fight\'s start or end')
    local id = next(C().byBuild['12'])
    T.eq(C().builds[id].s, '205:1,301:2'); T.eq(C().builds[id].band, 2); T.eq(C().byBuild['12'][id].fights, 1)
    T.eq(C().byBuild['12'][id].hpLost, 50)
    set(200, nil, 300); W:fire('UNIT_HEALTH', 'player')
    T.eq(C().byBuild['12'][id].rests, 1)
    W.env.C_Traits.GetNodeInfo = function(c, n) local r = real(c, n); if r and n == 400 then r.ranksPurchased = 1 end; return r end
    W:fire('TRAIT_CONFIG_UPDATED')
    T.eq(NS.Leveling.build, '205:1,301:2,400:1')
    W:fire('PLAYER_REGEN_DISABLED'); set(210, nil, 150); W:fire('PLAYER_REGEN_ENABLED')
    local n = 0; for _ in pairs(C().byBuild['12']) do n = n + 1 end
    T.eq(n, 2, 'the new build has its own row'); T.eq(C().byLevel['12'].fights, 2)
    W:fire('PLAYER_REGEN_DISABLED')            -- the rest after it is cut short by the next pull: still counted
    local new; for i, b in pairs(C().builds) do if b.s == '205:1,301:2,400:1' then new = i end end
    T.eq(C().byBuild['12'][new].rests, 1)
  end)
  T.it('below level 10 the build is none; level bands match bandsim.py', function()
    local _, NS = lvl({ level = 5, talents = false })
    T.eq(NS.Leveling.build, 'none')
    T.eq(NS.Leveling.Band(1), 1); T.eq(NS.Leveling.Band(9), 1); T.eq(NS.Leveling.Band(10), 2); T.eq(NS.Leveling.Band(19), 2)
    T.eq(NS.Leveling.Band(50), 6); T.eq(NS.Leveling.Band(60), 6)
  end)
  T.it('bounded: at most BUILDS_MAX builds per class and band, the oldest used dropped with its rows', function()
    local W, NS, set = lvl({ level = 12 })
    local Lv, t = NS.Leveling, 1000
    for i = 1, Lv.BUILDS_MAX + 4 do
      Lv.build = 'b' .. i
      t = t + 20; set(t); W:fire('PLAYER_REGEN_DISABLED'); t = t + 10; set(t); W:fire('PLAYER_REGEN_ENABLED')
    end
    local C = W.env.ClassIntelCheckDB.leveling.byClass.PALADIN
    local n, names = 0, {}
    for id, b in pairs(C.builds) do n = n + 1; names[b.s] = id end
    T.eq(n, Lv.BUILDS_MAX)
    T.isnil(names.b1); T.isnil(names.b4); T.truthy(names.b5); T.truthy(names['b' .. (Lv.BUILDS_MAX + 4)])
    local rows = 0; for _ in pairs(C.byBuild['12']) do rows = rows + 1 end
    T.eq(rows, Lv.BUILDS_MAX, 'a dropped build\'s rows go too')
    -- a build used again is kept over older ones
    Lv.build = 'b5'; t = t + 20; set(t); W:fire('PLAYER_REGEN_DISABLED'); t = t + 10; set(t); W:fire('PLAYER_REGEN_ENABLED')
    Lv.build = 'new'; t = t + 20; set(t); W:fire('PLAYER_REGEN_DISABLED'); t = t + 10; set(t); W:fire('PLAYER_REGEN_ENABLED')
    names = {}; for id, b in pairs(C.builds) do names[b.s] = id end
    T.truthy(names.b5, 'used recently: kept'); T.isnil(names.b6, 'the oldest used went instead')
  end)
  T.it('cost per fight (D-026): a fight\'s start and end stay small in time and saved size', function()
    local W, NS, set = lvl({ level = 12 })
    local t = 1000
    collectgarbage('collect')
    local t0 = os.clock()
    for i = 1, 3000 do
      t = t + 20; set(t, nil, 300); W:fire('PLAYER_REGEN_DISABLED')
      W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'g', 20000 + (i % 100))
      t = t + 10; set(t, nil, 200); W:fire('PLAYER_REGEN_ENABLED')
    end
    local per = (os.clock() - t0) / 3000
    T.truthy(per < 0.002, string.format('%.3f ms a fight in the test client', per * 1000))
    if os.getenv('CI_COST') then print(string.format('E-19 cost: %.4f ms a fight', per * 1000)) end
    local L = W.env.ClassIntelCheckDB.leveling
    T.eq(#L.byClass.PALADIN.recent, NS.Leveling.LOG_MAX)   -- D-036: per class
    local ids = 0; for _ in pairs(L.byClass.PALADIN.casts['12']) do ids = ids + 1 end
    T.eq(ids, NS.Leveling.CAST_IDS_MAX, 'spells cast per level are capped')
    local function size(x, seen)
      if type(x) ~= 'table' then return 1 end
      local n = 1
      for k, v in pairs(x) do n = n + size(k) + size(v) end
      return n
    end
    local s1 = size(L)
    for i = 1, 3000 do
      t = t + 20; set(t, nil, 300); W:fire('PLAYER_REGEN_DISABLED'); t = t + 10; set(t, nil, 200); W:fire('PLAYER_REGEN_ENABLED')
    end
    T.eq(size(L), s1, 'the saved data does not grow with more fights at one level and build')
  end)
  T.it('no fight yet: not yet; a secret health is never used', function()
    local W, NS = lvl({ level = 12 })
    T.truthy(NS.Leveling.E19().status:find('not yet', 1, true))
    W.env.issecretvalue = function(v) return v == 300 end
    W:fire('PLAYER_REGEN_DISABLED'); W:fire('PLAYER_REGEN_ENABLED')
    T.truthy(W.env.ClassIntelCheckDB.leveling.secret.health)
  end)
  -- D-036: a Priest 11's fights were missing from the shared list of 30, which a level 60's fights filled
  T.it('D-036: a level 60\'s fights never push out another class\'s, and each fight names the probe version', function()
    local W, NS, set = lvl({ level = 11, class = 'PRIEST' })
    W:fire('PLAYER_REGEN_DISABLED'); set(115, 90, 200); W:fire('PLAYER_REGEN_ENABLED')
    local L = W.env.ClassIntelCheckDB.leveling
    W.env.UnitClass = function() return 'Paladin', 'PALADIN' end
    W.env.UnitLevel = function() return 60 end
    for i = 1, 40 do set(200 + 20 * i); W:fire('PLAYER_REGEN_DISABLED'); set(210 + 20 * i); W:fire('PLAYER_REGEN_ENABLED') end
    T.eq(#L.byClass.PRIEST.recent, 1); T.eq(L.byClass.PRIEST.recent[1].lv, 11)
    T.eq(#L.byClass.PALADIN.recent, NS.Leveling.LOG_MAX)
    T.eq(L.byClass.PRIEST.recent[1].v, NS.VERSION)
    T.eq(L.byClass.PRIEST.byLevel['11'].fights, 1)
  end)
  T.it('D-036: an error in the fight log is counted and kept with the version, not lost', function()
    local W, NS = lvl({ level = 11, class = 'PRIEST' })
    local real = NS.Leveling.FightEnd
    NS.Leveling.FightEnd = function() error('boom') end
    W:fire('PLAYER_REGEN_DISABLED'); W:fire('PLAYER_REGEN_ENABLED')
    NS.Leveling.FightEnd = real
    local E = W.env.ClassIntelCheckDB.leveling.errors
    T.eq(E.count, 1); T.truthy(E.last:find('FightEnd', 1, true)); T.truthy(E.last:find(NS.VERSION, 1, true))
    T.truthy(NS.Leveling.E19().status:find('fail', 1, true))
  end)
end)

T.describe('E-20: Data/Learn.lua against the game (D-019)', function()
  local function learn()
    local W = F.new()
    return F.load(W, 'ClassIntel', root).Data.LEARN
  end
  T.it('the probe\'s expected tiers, max ranks and learn levels equal Data/Learn.lua, for every talent E-18 checks', function()
    local W = F.new()
    local NS = F.load(W, 'ClassIntelCheck', root)
    local L, Lv = learn(), NS.Leveling
    for cls, names in pairs(NS.Checks.BRANCH_TALENTS) do
      for _, n in ipairs(names) do
        local exp, t = Lv.TIERS[cls] and Lv.TIERS[cls][n], L[cls].talents[n]
        T.truthy(exp, cls .. ': E-20 has no tier for ' .. n)
        T.eq(exp[1], t.tier, cls .. ' ' .. n .. ' tier'); T.eq(exp[2], t.max, cls .. ' ' .. n .. ' max')
      end
    end
    for cls, list in pairs(Lv.LEARN_LEVELS) do
      for n, lv in pairs(list) do T.eq(lv, L[cls].spells[n][1][2], cls .. ' ' .. n) end
    end
  end)
  T.it('tiers from posY per group, max ranks and the trainer: pass; a wrong tier: fallback; below 10: n/a', function()
    local names = { [1311001] = 'Unsealed Wrath', [20375] = 'Seal of Command', [1311002] = 'Consecrated Ground' }
    -- tree 3 rows by posY 0..3600 (7 rows): Seal of Command on row 3, Unsealed Wrath on row 7; tree 1: Consecrated Ground on row 5
    local tal = { { 1, 3, 1, 7, 0, 5 }, { 2, 3, 0, 9, 600, 5 }, { 3, 3, 0, 20375, 1200, 1 }, { 4, 3, 0, 10, 1800, 5 }, { 5, 3, 0, 11, 2400, 5 },
      { 6, 3, 0, 12, 3000, 5 }, { 7, 3, 0, 1311001, 3600, 1 }, { 8, 1, 0, 13, 0, 5 }, { 9, 1, 0, 14, 600, 5 }, { 10, 1, 0, 15, 1200, 5 },
      { 11, 1, 0, 16, 1800, 5 }, { 12, 1, 0, 1311002, 2400, 2 } }
    local W = F.new({ level = 40, talents = tal, names = names })
    local NS = F.load(W, 'ClassIntelCheck', root)
    local rows = { { n = 'Exorcism', l = 20 }, { n = 'Hammer of Wrath', l = 44 }, { n = 'Seal of Fury', l = 10 }, { n = 'Holy Strike', l = 6 } }
    local e = NS.Leveling.E20('PALADIN', rows)
    T.eq(e.talents['Seal of Command'].tier, 3); T.eq(e.talents['Unsealed Wrath'].tier, 7); T.eq(e.talents['Consecrated Ground'].tier, 5)
    T.eq(e.status, 'pass', e.why)
    rows[2].l = 40
    T.eq(NS.Leveling.E20('PALADIN', rows).status, 'fallback')
    rows[2].l = 44
    tal[7][6] = 2                                                    -- a max rank that differs
    T.eq(NS.Leveling.E20('PALADIN', rows).status, 'fallback')
    local W2 = F.new({ level = 5, talents = false })
    local NS2 = F.load(W2, 'ClassIntelCheck', root)
    T.eq(NS2.Leveling.E20('PALADIN', {}).status, 'n/a')
    T.eq(NS2.Leveling.E20('NOCLASS', {}).status, 'n/a')
  end)
end)

T.describe('E-21: the calls the situation pick reads (D-020)', function()
  local function probe(opts)
    local W = F.new(opts)
    local NS = F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS
  end
  T.it('a run with no target: every call there and plain, not yet (no target seen)', function()
    local W, NS = probe({ level = 20 })
    local e = W.env.ClassIntelCheckDB.runs[#W.env.ClassIntelCheckDB.runs].results.E21
    T.eq(#e.missing, 0); T.eq(#e.secret, 0)
    T.truthy(e.status:find('not yet', 1, true))
    T.eq(e.now.target, 'none'); T.eq(e.now.inInstance, false); T.eq(e.now.instanceType, 'none')
  end)
  T.it('a target change in a dungeon group is kept, with the level difference; then the check passes', function()
    local W, NS = probe({ level = 30, instance = { true, 'party' }, group = true })
    W:setTarget({ 33, 'elite', 5000, false, 'Humanoid' })
    W:setTarget({ -1, 'worldboss', 9, false, 'Dragonkin' })
    local d = W.env.ClassIntelCheckDB.situation
    local elite, boss
    for _, r in ipairs(d.seen) do
      if type(r.target) == 'table' and r.target.classification == 'elite' then elite = r end
      if type(r.target) == 'table' and r.target.classification == 'worldboss' then boss = r end
    end
    T.eq(elite.levelDiff, 3); T.eq(elite.inGroup, true); T.eq(elite.instanceType, 'party'); T.eq(elite.reason, 'target')
    T.eq(boss.levelDiff, 'skull')
    T.eq(NS.Leveling.E21().status, 'pass')
    for _, r in ipairs(d.seen) do T.falsy(r.maxHealth); T.falsy(type(r.target) == 'table' and r.target.maxHealth) end
  end)
  T.it('the same kind twice is counted, not saved again; the record is capped', function()
    local W, NS = probe({ level = 30 })
    W:setTarget({ 30, 'normal', 1, false, 'Beast' }); W:setTarget({ 31, 'normal', 1, false, 'Beast' })
    local d = W.env.ClassIntelCheckDB.situation
    local n = 0
    for _, r in ipairs(d.seen) do if type(r.target) == 'table' then n = n + 1; T.eq(r.count, 2) end end
    T.eq(n, 1)
    NS.Leveling.SIT_MAX = #d.seen
    W:setTarget({ 30, 'rare', 1, false, 'Beast' })
    T.eq(d.full, 1)
  end)
  T.it('a secret value fails the check and is saved as secret; a missing call fails it', function()
    local W, NS = probe({ level = 30 })
    W.env.issecretvalue = function(v) return v == 'elite' end
    W:setTarget({ 30, 'elite', 1, false, 'Beast' })
    local e = NS.Leveling.E21()
    T.eq(e.status, 'fail'); T.eq(e.secret[1], 'classification')
    local W2, NS2 = probe({ level = 30 })
    W2.env.IsInGroup = nil
    T.eq(NS2.Leveling.E21().status, 'fail'); T.truthy(NS2.Leveling.E21().why:find('IsInGroup', 1, true))
  end)
end)

T.describe('E-22: the ranged slot, for "you don\'t have a wand yet" (D-022)', function()
  local function probe(opts)
    local W = F.new(opts)
    local NS = F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS
  end
  T.it('an empty ranged slot: pass, empty, no wand; saved with the run', function()
    local W, NS = probe({ level = 20 })
    local e = W.env.ClassIntelCheckDB.runs[#W.env.ClassIntelCheckDB.runs].results.E22
    T.eq(e.status, 'pass'); T.eq(e.empty, true); T.eq(e.isWand, false)
  end)
  T.it('a wand: pass, with its item class and subclass and the path that gave them', function()
    local W, NS = probe({ level = 20, ranged = { 2, 19 } })
    local e = NS.Leveling.E22()
    T.eq(e.status, 'pass'); T.eq(e.isWand, true); T.eq(e.path, 'C_Item.GetItemInfoInstant')
    T.eq(e.paths['C_Item.GetItemInfoInstant'].classID, 2); T.eq(e.paths['C_Item.GetItemInfoInstant'].subclassID, 19)
  end)
  T.it('a bow is not a wand; an item with no class from either call fails, saying why', function()
    local W, NS = probe({ level = 20, ranged = { 2, 2 } })
    T.eq(NS.Leveling.E22().isWand, false)
    W, NS = probe({ level = 20, ranged = 'unloaded' })
    local e = NS.Leveling.E22()
    T.eq(e.status, 'fail'); T.truthy(e.why:find('GetItemInfoInstant', 1, true))
  end)
  T.it('no GetInventoryItemID at all: fail, named', function()
    local W = F.new({ level = 20 })
    W.env.GetInventoryItemID = nil
    local NS = F.load(W, 'ClassIntelCheck', root)
    local e = NS.Leveling.E22()
    T.eq(e.status, 'fail'); T.truthy(e.why:find('GetInventoryItemID', 1, true))
  end)
end)

T.describe('E-23: movement out of combat (D-028)', function()
  local function probe(opts)
    local W = F.new(opts or { level = 20 })
    local t, speed, run, mounted, buff = 100, 0, 7, false, nil
    W.env.GetTime = function() return t end
    W.env.GetUnitSpeed = function() return speed, run end
    W.env.IsMounted = function() return mounted end
    W.env.UnitHealth = function() return 300 end
    W.env.UnitHealthMax = function() return 300 end
    W.env.UnitPower = function() return 400 end
    W.env.UnitPowerMax = function() return 400 end
    W.env.C_UnitAuras = { GetPlayerAuraBySpellID = function(id) if id == buff then return { spellId = id } end return nil end }
    local NS = F.load(W, 'ClassIntelCheck', root)
    W:fire('PLAYER_LOGIN'); W:flush()                       -- the login run makes the saved table
    W.env.ClassIntelCheckDB.leveling.byClass.PALADIN = nil   -- forget the ticks the flush ran
    return W, NS, function(o) speed = o.speed or speed; run = o.run or run; if o.mounted ~= nil then mounted = o.mounted end
      if o.buff ~= nil then buff = o.buff or nil end; t = o.t or t end
  end
  local function row(W, lv) return W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.move.byLevel[tostring(lv or 20)] end
  T.it('a ticker starts at login only when GetUnitSpeed exists, and never twice', function()
    local W, NS = probe()
    T.truthy(NS.Leveling.ticking); T.eq(NS.Leveling.StartMoveTicker(), false)
    local W2 = F.new({ level = 20 }); local NS2 = F.load(W2, 'ClassIntelCheck', root); W2:fire('PLAYER_LOGIN')
    T.isnil(NS2.Leveling.ticking); T.eq(NS2.Leveling.E23().status, 'fail'); T.truthy(NS2.Leveling.E23().why:find('GetUnitSpeed', 1, true))
  end)
  T.it('out of combat: seconds, seconds moving and yards; standing still adds no yards', function()
    local W, NS, set = probe()
    set({ speed = 7 }); NS.Leveling.MoveTick(1); NS.Leveling.MoveTick(1)
    set({ speed = 0 }); NS.Leveling.MoveTick(1)
    local r = row(W)
    T.eq(r.sec, 3); T.eq(r.movingSec, 2); T.eq(r.yards, 14)
  end)
  T.it('nothing is counted in a fight', function()
    local W, NS, set = probe()
    set({ speed = 7 }); W:fire('PLAYER_REGEN_DISABLED')
    T.eq(NS.Leveling.MoveTick(1), 'fight')
    W.env.UnitAffectingCombat = function() return true end
    W:fire('PLAYER_REGEN_ENABLED')
    T.eq(NS.Leveling.MoveTick(1), 'combat')
  end)
  T.it('a trip: yards and seconds from one fight\'s end to the next pull, capped', function()
    local W, NS, set = probe()
    W:fire('PLAYER_REGEN_DISABLED'); W:fire('PLAYER_REGEN_ENABLED')
    set({ speed = 7 }); for _ = 1, 12 do NS.Leveling.MoveTick(1) end
    set({ speed = 0 }); for _ = 1, 3 do NS.Leveling.MoveTick(1) end
    W:fire('PLAYER_REGEN_DISABLED')
    local r = row(W)
    T.eq(r.trips, 1); T.eq(r.tripYd, 84); T.eq(r.tripSec, 15)
    W:fire('PLAYER_REGEN_ENABLED')
    set({ speed = 7 }); for _ = 1, 100 do NS.Leveling.MoveTick(1) end
    W:fire('PLAYER_REGEN_DISABLED')
    T.eq(r.trips, 2); T.eq(r.tripYd, 84 + NS.Leveling.TRIP_CAP_YD, 'a long break is capped')
    T.eq(NS.Leveling.E23().status, 'pass')
  end)
  T.it('speed buffs: the run speed in %, Sprint by its spell ID, and the first level on a mount', function()
    local W, NS, set = probe()
    set({ speed = 10.5, run = 10.5, buff = 2983 }); NS.Leveling.MoveTick(1)
    set({ speed = 11.2, run = 11.2, mounted = true, buff = false }); NS.Leveling.MoveTick(1)
    local M = W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.move
    T.eq(M.speeds['150'], 1); T.eq(M.speeds['160m'], 1); T.eq(M.buffs.Sprint, 1); T.eq(M.firstMounted, 20)
    T.eq(row(W).mountedSec, 1)
    T.eq(NS.Leveling.E23().firstMounted, 20)
  end)
  T.it('bounded: at most SPEED_KEYS_MAX run speeds', function()
    local W, NS, set = probe()
    for i = 1, NS.Leveling.SPEED_KEYS_MAX + 10 do set({ speed = 7 + i / 10, run = 7 + i / 10 }); NS.Leveling.MoveTick(1) end
    local n = 0; for _ in pairs(W.env.ClassIntelCheckDB.leveling.byClass.PALADIN.move.speeds) do n = n + 1 end
    T.eq(n, NS.Leveling.SPEED_KEYS_MAX)
  end)
  T.it('a secret speed is never used', function()
    local W, NS, set = probe()
    W.env.issecretvalue = function(v) return v == 9 end
    set({ speed = 9 }); T.eq(NS.Leveling.MoveTick(1), 'secret')
    T.eq(NS.Leveling.E23().secretSpeed, true)
  end)
  T.it('the riding trainer\'s level from a trainer row, the lowest one', function()
    local _, NS = probe()
    local e = NS.Leveling.E23({ { n = 'Apprentice Riding', l = 40 }, { n = 'Journeyman Riding', l = 60 }, { n = 'Sprint', l = 10 } })
    T.eq(e.riding, 40)
  end)
  T.it('cost: a tick stays small in the test client', function()
    local _, NS, set = probe()
    set({ speed = 7 })
    local t0 = os.clock()
    for _ = 1, 5000 do NS.Leveling.MoveTick(1) end
    local per = (os.clock() - t0) / 5000
    T.truthy(per < 0.001, string.format('%.4f ms a tick', per * 1000))
  end)
end)

T.describe('ClassIntelCheck: secret stats never crash a run (D-032)', function()
  local OLD = 'PALADIN:Scourge:60:spec Retribution:cfg812827:form0'
  -- the record shape the user's 0.3.1-m3 file held: every UnitStat field, meleeCrit and dodge "secret"
  local function oldRecord()
    local st = {}
    for _, k in ipairs({ 'str', 'agi', 'sta', 'int', 'spi' }) do st[k] = { base = 'secret', stat = 'secret', pos = 'secret', neg = 'secret' } end
    return { class = 'PALADIN', race = 'Scourge', raceID = 5, level = 60, form = 0, spec = 'Retribution', configID = 812827,
      stats = st, meleeCrit = 'secret', dodge = 'secret', maxHealth = 4100, maxMana = 3200, reason = 'form', v = '0.3.1-m3' }
  end
  local function paladin(form)
    local W = F.new({ class = 'PALADIN', classLoc = 'Paladin', level = 60, race = { 'Undead', 'Scourge', 5 } })
    W.env.C_ClassTalents.GetActiveConfigID = function() return 812827 end
    W.form = form
    return W
  end
  local function boot(W, preDB)
    W.env.ClassIntelCheckDB = preDB
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return NS, W.env.ClassIntelCheckDB
  end
  local function formKey(db, form)
    for k in pairs(db.stats) do if k:find('form' .. form, 1, true) and k:find(':60:', 1, true) then return k end end
  end
  T.it('the old 0.3.1 record: a form-2 login run saves, with vsNoForm "secret", and no error', function()
    local W = paladin(2)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    local NS = F.load(W, 'ClassIntelCheck', root)
    local db = W.env.ClassIntelCheckDB
    local spec = NS.Checks.E17().loadout.spec
    local key0 = 'PALADIN:Scourge:60:spec ' .. tostring(spec) .. ':cfg812827:form0'
    db.stats = { [key0] = oldRecord() }
    W:fire('PLAYER_LOGIN'); W:flush()
    T.eq(#db.runs, 1)
    T.falsy(db.runs[1].results.E17.recordError)
    local rec = db.stats[formKey(db, 2)]
    T.truthy(rec); T.truthy(tostring(rec.vsNoForm):find('secret', 1, true))
  end)
  T.it('the user\'s exact key and shape: RecordStats never subtracts a string', function()
    local W = paladin(2)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    local NS = F.load(W, 'ClassIntelCheck', root)
    local db = W.env.ClassIntelCheckDB
    db.stats = { [OLD] = oldRecord() }
    local e17 = NS.Checks.E17(); e17.loadout = { spec = 'Retribution', configID = 812827 }; e17.form = 2
    local ok, key, rec = pcall(NS.Run.RecordStats, e17, 'PALADIN', 'Scourge', 5, 60, 'login')
    T.truthy(ok, tostring(key)); T.truthy(tostring(rec.vsNoForm):find('secret', 1, true))
  end)
  T.it('a plain read replaces the old secret record; a secret read never replaces a plain one', function()
    local W = paladin(0)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    local NS = F.load(W, 'ClassIntelCheck', root)
    local db = W.env.ClassIntelCheckDB
    local e17 = NS.Checks.E17(); e17.loadout = { spec = 'Retribution', configID = 812827 }; e17.form = 0
    db.stats = { [OLD] = oldRecord() }
    NS.Run.RecordStats(e17, 'PALADIN', 'Scourge', 5, 60, 'login')
    local NEW = OLD .. ':gearworn'                        -- D-033: the new key; the old secret record is gone
    T.isnil(db.stats[OLD])
    T.eq(type(db.stats[NEW].stats.str.base), 'number'); T.falsy(db.stats[NEW].statsSecret)
    local plain = db.stats[NEW]
    local sec = NS.Checks.E17(); sec.loadout = e17.loadout; sec.form = 0
    sec.stats.str = { base = 'secret', stat = 'secret', pos = 'secret', neg = 'secret' }
    NS.Run.RecordStats(sec, 'PALADIN', 'Scourge', 5, 60, 'form')
    T.eq(db.stats[NEW], plain)
    T.eq(#db.statsSecretLog, 1); T.eq(db.statsSecretLog[1].reason, 'form')
  end)
  T.it('a live secret value (a number the client flags secret) is saved as "secret", marked, logged with combat state', function()
    local W = paladin(0)
    W.env.issecretvalue = function(v) return v == 4.25 end            -- the fake dodge
    W.env.canaccessvalue = function(v) return v ~= 4.25 end
    W.combat = true
    local NS, db = boot(W, nil)
    local rec = db.stats[formKey(db, 0)]
    T.eq(rec.dodge, 'secret'); T.truthy(rec.statsSecret); T.eq(rec.secretFields[1], 'dodge')
    T.eq(rec.inCombat, true); T.eq(db.statsSecretLog[1].inCombat, true)
    T.falsy(db.runs[1].results.E17.recordError)
  end)
  T.it('a secret no-form record is never the base: the form record says so, and no number is made up', function()
    local W = paladin(0)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    local NS = F.load(W, 'ClassIntelCheck', root)
    local db = W.env.ClassIntelCheckDB
    local e = NS.Checks.E17(); e.loadout = { spec = 'Retribution', configID = 812827 }
    e.form = 0; e.dodge = 'secret'
    NS.Run.RecordStats(e, 'PALADIN', 'Scourge', 5, 60, 'form')
    local f = NS.Checks.E17(); f.loadout = e.loadout; f.form = 2
    local _, rec = NS.Run.RecordStats(f, 'PALADIN', 'Scourge', 5, 60, 'form')
    T.eq(type(rec.vsNoForm), 'string'); T.truthy(rec.vsNoForm:find('secret', 1, true))
  end)
  T.it('a plain no-form base and a form read with a secret stat: that stat\'s difference is "secret", the rest are numbers', function()
    local W = paladin(0)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    local NS = F.load(W, 'ClassIntelCheck', root)
    local lo = { spec = 'Retribution', configID = 812827 }
    local e = NS.Checks.E17(); e.loadout = lo; e.form = 0
    NS.Run.RecordStats(e, 'PALADIN', 'Scourge', 5, 60, 'login')
    local f = NS.Checks.E17(); f.loadout = lo; f.form = 2
    f.stats.str = { base = 'secret', stat = 'secret', pos = 0, neg = 0 }
    local ok, _, rec = pcall(NS.Run.RecordStats, f, 'PALADIN', 'Scourge', 5, 60, 'form')
    T.truthy(ok, tostring(_))
    T.eq(rec.vsNoForm.str.base, 'secret'); T.eq(rec.vsNoForm.agi.base, 0)
  end)
  T.it('a raw secret value handed to the record (not yet turned into "secret") is still found and marked', function()
    local W = paladin(0)
    W.env.ClassIntelCheckDB = { version = 1, runs = {} }
    W.env.issecretvalue = function(v) return v == 99.5 end
    local NS = F.load(W, 'ClassIntelCheck', root)
    local e = NS.Checks.E17(); e.loadout = { spec = 'Retribution', configID = 812827 }; e.form = 0; e.dodge = 99.5
    local _, rec = NS.Run.RecordStats(e, 'PALADIN', 'Scourge', 5, 60, 'login')
    T.truthy(rec.statsSecret); T.eq(rec.secretFields[1], 'dodge')
  end)
  T.it('if the stats record itself fails, the run is still saved, with the error beside E-17', function()
    local W = paladin(0)
    local NS = F.load(W, 'ClassIntelCheck', root)
    NS.Run.RecordStats = function() error('boom in RecordStats') end
    W:fire('PLAYER_LOGIN'); W:flush()
    local db = W.env.ClassIntelCheckDB
    T.eq(#db.runs, 1); T.truthy(tostring(db.runs[1].results.E17.recordError):find('boom', 1, true))
  end)
  T.it('a secret game clock: a fight starts and ends without an error, and no time is made up', function()
    local W = paladin(0)
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    W.env.issecretvalue = function(v) return v == 1234.5 end
    W.env.GetTime = function() return 1234.5 end
    local ok1, e1 = pcall(NS.Leveling.FightStart); T.truthy(ok1, tostring(e1))
    local ok2, e2 = pcall(NS.Leveling.FightEnd); T.truthy(ok2, tostring(e2))
    T.falsy(NS.Leveling.fight)
  end)
  T.it('NS.num and NS.diff: numbers only; "secret", "n/a", nil and flagged values never reach arithmetic', function()
    local W = paladin(0)
    W.env.issecretvalue = function(v) return v == 7 end
    local NS = F.load(W, 'ClassIntelCheck', root)
    T.eq(NS.num(5), 5); T.eq(NS.num('12'), 12); T.eq(NS.num('secret'), nil); T.eq(NS.num('n/a'), nil); T.eq(NS.num(nil), nil)
    T.eq(NS.num(7), nil)
    T.eq(NS.diff(9, 4), 5); T.eq(NS.diff('secret', 4), 'secret'); T.eq(NS.diff(9, 'secret'), 'secret'); T.eq(NS.diff(7, 1), 'secret')
    T.eq(NS.diff(nil, 4), 'n/a'); T.eq(NS.diff('n/a', 4), 'n/a')
  end)
  -- a stand-in for Forever's secret value: flagged by issecretvalue, and any arithmetic or comparison on it errors
  local function boom() error('attempt to perform arithmetic on a secret value') end
  local HOSTILE = setmetatable({}, { __add = boom, __sub = boom, __mul = boom, __div = boom, __unm = boom, __lt = boom,
    __le = boom, __concat = boom, __tostring = function() return 'secret' end })
  for _, SECRET in ipairs({ 13.25, HOSTILE }) do
  T.it('every probe check survives secret values from every unit, stat and time call (' .. type(SECRET) .. ' stub)', function()
    local W = paladin(2)
    W.env.issecretvalue = function(v) return v == SECRET end
    W.env.canaccessvalue = function(v) return v ~= SECRET end
    for _, name in ipairs({ 'UnitStat', 'UnitArmor', 'UnitHealthMax', 'UnitPowerMax', 'UnitHealth', 'UnitPower', 'GetCritChance',
      'GetSpellCritChance', 'GetDodgeChance', 'UnitDamage', 'UnitAttackSpeed', 'UnitLevel', 'UnitXP', 'UnitXPMax', 'GetTime' }) do
      W.env[name] = function() return SECRET, SECRET, SECRET, SECRET, SECRET, SECRET end
    end
    local NS, db = boot(W, nil)
    T.eq(#db.runs, 1)
    for k, r in pairs(db.runs[1].results) do
      local why = type(r) == 'table' and tostring(r.why or '') or ''
      T.falsy(why:find('check raised', 1, true), k .. ': ' .. why)
    end
    T.falsy(db.runs[1].results.E17.recordError)
    for _ = 1, 2 do
      W.combat = true; W:fire('PLAYER_REGEN_DISABLED'); W.combat = false; W:fire('PLAYER_REGEN_ENABLED'); W:flush()
      W:fire('UNIT_HEALTH', 'player'); W:fire('UNIT_POWER_UPDATE', 'player'); W:flush()
    end
    NS.Leveling.MoveTick(1)
    W:setForm(0); W:setForm(2); W:fire('PLAYER_LEVEL_UP', 60); W:flush()
  end)
  end
end)

T.describe('ClassIntel: secret game values never reach arithmetic (D-032)', function()
  T.it('P.Num rejects flagged values; the player level, trainer levels and talent ranks stay numbers or nil', function()
    local SECRET = 41.5
    local W = F.new({ class = 'PALADIN', classLoc = 'Paladin', level = 60 })
    W.env.issecretvalue = function(v) return v == SECRET end
    W.env.UnitLevel = function() return SECRET end
    local CI = F.load(W, 'ClassIntel', root); W:fire('PLAYER_LOGIN'); W:flush()
    local P = CI.Platform
    T.eq(P.Num(SECRET), nil); T.eq(P.Num(3), 3); T.eq(P.Num('secret'), nil)
    T.eq(P.Player().level, nil)
    W.target = { SECRET, 'elite', 900, false, 'Beast' }
    local ok, wh = pcall(P.Game.Whereabouts)
    T.truthy(ok, tostring(wh)); T.eq(wh.playerLevel, nil)
    W.env.GetNumTrainerServices = function() return 1 end
    W.env.GetTrainerServiceInfo = function() return 'Seal of Fury', 'available', 135972 end
    W.env.GetTrainerServiceLevelReq = function() return SECRET end
    local t = P.Game.Trainer()
    T.eq(#t.rows, 1); T.eq(t.rows[1].level, nil)
    local ok2, err2 = pcall(CI.UI and CI.UI.Open or function() end)
    T.truthy(ok2, tostring(err2))
  end)
end)

T.describe('ClassIntelCheck: buffs with each stats record, and a no-gear key (D-033)', function()
  local function boot(opts, setup)
    local W = F.new(opts)
    if setup then setup(W) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  local function oneRec(db, tag)
    for k, r in pairs(db.stats) do if not tag or k:find(tag, 1, true) then return r, k end end
  end
  local AURAS = { { name = 'Might of Stormwind', spellId = 460001 }, { name = 'Power Word: Fortitude', spellId = 1243 },
    { name = 'Seal of Righteousness', spellId = 20154 } }
  T.it('the helpful auras are saved by name and spell ID, world and health buffs flagged, and the record marked', function()
    local W, NS, db = boot(nil, function(W)
      W.env.C_UnitAuras = { GetAuraDataByIndex = function(u, i, f) if u == 'player' and f == 'HELPFUL' then return AURAS[i] end end }
    end)
    local e = db.runs[1].results.E17.buffs
    T.eq(e.path, 'C_UnitAuras.GetAuraDataByIndex'); T.eq(e.count, 3); T.eq(e.world, 1); T.eq(e.health, 2)
    T.eq(e.list[1].name, 'Might of Stormwind'); T.eq(e.list[1].id, 460001); T.truthy(e.list[1].world); T.truthy(e.list[1].health)
    T.truthy(e.list[2].health); T.falsy(e.list[2].world); T.falsy(e.list[3].health)
    local rec = oneRec(db)
    T.eq(rec.buffed, true); T.eq(rec.buffs.count, 3)
  end)
  T.it('without C_UnitAuras, UnitBuff gives the same list (spell ID is its 10th value)', function()
    local W, NS, db = boot(nil, function(W)
      W.env.C_UnitAuras = nil
      W.env.UnitBuff = function(u, i) local a = AURAS[i]; if a then return a.name, 1, 0, nil, 0, 0, 'player', false, false, a.spellId end end
    end)
    local e = db.runs[1].results.E17.buffs
    T.eq(e.path, 'UnitBuff'); T.eq(e.count, 3); T.eq(e.list[2].id, 1243); T.eq(e.health, 2)
  end)
  T.it('a Stamina buff alone (no world buff), under a non-English name, is matched by its spell ID and marks the record', function()
    local W, NS, db = boot(nil, function(W)
      W.env.C_UnitAuras = { GetAuraDataByIndex = function(u, i, f) if i == 1 then return { name = 'Machtwort: Seelenstärke', spellId = 1243 } end end }
    end)
    local e = db.runs[1].results.E17.buffs
    T.eq(e.health, 1); T.eq(e.world, 0); T.truthy(e.list[1].health)
    T.eq(oneRec(db).buffed, true)
  end)
  T.it('no buffs: the record is not marked buffed', function()
    local W, NS, db = boot(nil, function(W) W.env.C_UnitAuras = { GetAuraDataByIndex = function() return nil end } end)
    T.eq(db.runs[1].results.E17.buffs.count, 0); T.eq(oneRec(db).buffed, false)
  end)
  T.it('a secret aura name or ID is kept as "secret" or left out, with no error', function()
    local SECRET = 77.5
    local W, NS, db = boot(nil, function(W)
      W.env.issecretvalue = function(v) return v == SECRET end
      W.env.C_UnitAuras = { GetAuraDataByIndex = function(u, i) if i == 1 then return { name = 'Blood Pact', spellId = SECRET } end end }
    end)
    local e = db.runs[1].results.E17.buffs
    T.eq(e.count, 1); T.isnil(e.list[1].id); T.truthy(e.list[1].health)
  end)
  T.it('a reading with no gear gets its own record: a geared reading never overwrites it, and the reverse', function()
    local W, NS, db = boot({ naked = true })
    local naked, k1 = oneRec(db, ':gearnone')
    T.truthy(naked); T.eq(naked.gear.noGear, true)
    W.worn = { [5] = 'item:5' }
    W.env.GetInventoryItemLink = function(u, s) return W.worn[s] end
    NS.Run.RunAll('command')
    local worn = oneRec(db, ':gearworn')
    T.truthy(worn, 'the geared record'); T.eq(db.stats[k1], naked)
  end)
end)

T.describe('ClassIntelCheck: E-25, the client build and the debuff Sunder or Expose Armor puts on a target (D-033)', function()
  local function boot(setup)
    local W = F.new()
    if setup then setup(W) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  T.it('each run saves GetBuildInfo; interface 16002 is marked as the PTR', function()
    local W, NS, db = boot(function(W) W.env.GetBuildInfo = function() return '1.60.2', '71567', 'Dec 19 2026', 16002 end end)
    local b = db.runs[1].build
    T.eq(b.status, 'pass'); T.eq(b.version, '1.60.2'); T.eq(b.build, '71567'); T.eq(b.interface, 16002); T.eq(b.ptr, true)
  end)
  T.it('on live (16001) the run is not marked PTR; without GetBuildInfo it says n/a', function()
    local _, _, db = boot(function(W) W.env.GetBuildInfo = function() return '1.60.1', '71542', 'Dec 1 2026', 16001 end end)
    T.eq(db.runs[1].build.ptr, false)
    local _, _, db2 = boot(function(W) W.env.GetBuildInfo = nil end)
    T.eq(db2.runs[1].build.status, 'n/a')
  end)
  local function auras(list) return { GetAuraDataByIndex = function(u, i, f) if u == 'target' and f == 'HARMFUL|PLAYER' then return list[i] end end } end
  T.it('a Sunder Armor cast saves the debuff it put on the target, its ID and the most stacks seen', function()
    local W, NS, db = boot(function(W) W.env.C_UnitAuras = auras({ { name = 'Sundered Armor', spellId = 1400001, applications = 3 } }) end)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-guid', 7386); W:flush()
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-guid', 7405); W:flush()
    local e = db.armorDebuffs.seen['Sunder Armor>Sundered Armor']
    T.truthy(e); T.eq(e.id, 1400001); T.eq(e.times, 2); T.eq(e.maxStacks, 3); T.eq(db.armorDebuffs.casts, 2)
    for _, s in ipairs(F.strings(db.armorDebuffs)) do T.falsy(s:find('cast-guid', 1, true), 'no cast GUID saved') end
  end)
  T.it('Expose Armor is kept apart from Sunder Armor; other spells and other units are ignored', function()
    local W, NS, db = boot(function(W) W.env.C_UnitAuras = auras({ { name = 'Expose Armor', spellId = 11198, applications = 0 } }) end)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'party1', 'g', 11198); W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'g', 133); W:flush()
    T.isnil(db.armorDebuffs)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'g', 11198); W:flush()
    T.truthy(db.armorDebuffs.seen['Expose Armor>Expose Armor'])
  end)
  T.it('UnitDebuff is the fallback; a secret debuff name is saved as "secret", with no error', function()
    local W, NS, db = boot(function(W)
      W.env.C_UnitAuras = nil
      W.env.issecretvalue = function(v) return v == 'hidden' end
      W.env.UnitDebuff = function(u, i) if i == 1 then return 'hidden', 1, 2, nil, 30, 0, 'player', false, false, 99 end end
    end)
    W:fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'g', 8647); W:flush()
    local e = db.armorDebuffs.seen['Expose Armor>secret']
    T.truthy(e); T.eq(e.id, 99); T.eq(e.maxStacks, 2)
  end)
end)

T.describe('ClassIntelCheck: E-26, the pet\'s own spellbook (D-045)', function()
  local function boot(setup)
    local W = F.new()
    if setup then setup(W) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  local BOOK = { { 'Firebolt', 'Rank 3' }, { 'Blood Pact', 'Rank 2' }, { 'Fire Shield', 'Rank 1' } }
  T.it('no pet out: n/a, and the run is still saved', function()
    local _, _, db = boot(function(W) W.env.HasPetSpells = function() return nil end end)
    T.eq(db.runs[1].petBook.status, 'n/a')
    local _, _, db2 = boot(function(W) W.env.HasPetSpells = nil end)
    T.eq(db2.runs[1].petBook.status, 'n/a'); T.eq(db2.runs[1].petBook.why, 'no HasPetSpells')
  end)
  T.it('a demon out: family, level, each spell with its rank, and the path that worked', function()
    local _, _, db = boot(function(W)
      W.env.HasPetSpells = function() return true, #BOOK end
      W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'Imp' end end
      W.env.UnitLevel = function(u) return u == 'pet' and 18 or 20 end
      W.env.GetSpellBookItemName = function(i, bank) if bank == 'pet' and BOOK[i] then return BOOK[i][1], BOOK[i][2] end end
    end)
    local p = db.runs[1].petBook
    T.eq(p.status, 'pass'); T.eq(p.family, 'Imp'); T.eq(p.petLevel, 18); T.eq(p.path, 'GetSpellBookItemName')
    T.eq(#p.spells, 3); T.eq(p.spells[1].n, 'Firebolt'); T.eq(p.spells[1].sub, 'Rank 3')
  end)
  T.it('falls back to C_SpellBook with the pet bank; none readable is a fail, not a pass', function()
    local _, _, db = boot(function(W)
      W.env.HasPetSpells = function() return true, 1 end
      W.env.Enum = W.env.Enum or {}; W.env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
      W.env.GetSpellBookItemName = nil
      W.env.C_SpellBook = W.env.C_SpellBook or {}
      W.env.C_SpellBook.GetSpellBookItemName = function(i, bank) if bank == 1 and i == 1 then return 'Torment', 'Rank 2' end end
    end)
    T.eq(db.runs[1].petBook.path, 'C_SpellBook.GetSpellBookItemName'); T.eq(db.runs[1].petBook.spells[1].n, 'Torment')
    local _, _, db2 = boot(function(W)
      W.env.HasPetSpells = function() return true, 2 end
      W.env.GetSpellBookItemName = function() return nil end
    end)
    T.eq(db2.runs[1].petBook.status, 'fail')
  end)
end)

T.describe('ClassIntelCheck: E-27, weapons, poisons and imbues, weapon skills (D-047)', function()
  local function boot(setup)
    local W = F.new({ class = 'ROGUE', classLoc = 'Rogue' })
    if setup then setup(W) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  local ITEMS = { [16] = 501, [17] = 502 }
  local INFO = { [501] = { 'Daggers', 'INVTYPE_WEAPON', 2, 15 }, [502] = { 'One-Handed Swords', 'INVTYPE_WEAPON', 2, 7 } }
  local SKILLS = { { 'Weapon Skills', true }, { 'Daggers', false, 95, 100 }, { 'Swords', false, 60, 100 } }
  local function rogue(W, extra)
    W.env.GetInventoryItemID = function(u, slot) return ITEMS[slot] end
    W.env.C_Item.GetItemInfoInstant = function(id)
      local i = INFO[id]; if i then return id, 'Weapon', i[1], i[2], 1, i[3], i[4] end
    end
    W.env.UnitAttackSpeed = function() return 1.8, 2.6 end
    W.env.GetWeaponEnchantInfo = function() return true, 3500000, 40, 323, false, nil, nil, nil end
    W.env.CanDualWield = function() return true end
    W.env.IsPlayerSpell = function(id) return id == 674 end
    W.env.GetNumSkillLines = function() return #SKILLS end
    W.env.GetSkillLineInfo = function(i) local s = SKILLS[i]; if s then return s[1], s[2], true, s[3], 0, 0, s[4] end end
    if extra then extra(W) end
  end
  T.it('a Rogue with a dagger and a sword: type, hand, speed, poison per hand, dual wield, skills', function()
    local _, _, db = boot(function(W) rogue(W) end)
    local w = db.runs[1].weapons
    T.eq(w.status, 'pass')
    T.eq(w.slots[1].subclassID, 15); T.eq(w.slots[1].subText, 'Daggers'); T.eq(w.slots[1].equipLoc, 'INVTYPE_WEAPON')
    T.eq(w.slots[2].subclassID, 7); T.isnil(w.slots[3].item)
    T.eq(w.speed.main, 1.8); T.eq(w.speed.off, 2.6)
    T.eq(w.enchant.main, true); T.eq(w.enchant.mainID, 323); T.eq(w.enchant.mainCharges, 40); T.eq(w.enchant.off, false)
    T.eq(w.canDualWield, true); T.eq(w.dualWieldSpell, true)
    T.eq(#w.skills, 3); T.eq(w.skills[2].n, 'Daggers'); T.eq(w.skills[2].rank, 95); T.eq(w.skills[2].max, 100); T.eq(w.skills[1].header, true)
    T.eq(w.paths.info, 'C_Item.GetItemInfoInstant'); T.eq(w.paths.enchant, 'GetWeaponEnchantInfo'); T.eq(w.paths.skills, 'GetSkillLineInfo')
    T.eq(db.weapons.ROGUE.last.slots[1].subclassID, 15); T.eq(#db.weapons.ROGUE.kinds, 1)
  end)
  T.it('missing calls are recorded as missing, never guessed; a secret flag stays secret', function()
    local _, _, db = boot(function(W) rogue(W, function()
      W.env.GetWeaponEnchantInfo = nil; W.env.CanDualWield = nil; W.env.GetNumSkillLines = nil
      local SECRET = setmetatable({}, { __tostring = function(t) return t end })
      W.env.issecretvalue = function(v) return v == SECRET end
      W.env.IsPlayerSpell = function() return SECRET end
    end) end)
    local w = db.runs[1].weapons
    T.eq(w.paths.enchant, 'missing'); T.isnil(w.enchant); T.eq(w.canDualWield, 'missing'); T.eq(w.paths.skills, 'missing')
    T.eq(w.dualWieldSpell, 'secret')
  end)
  T.it('no weapon: n/a; worn weapons with no item info: fail', function()
    local _, _, db = boot(function(W) W.env.GetInventoryItemID = function() return nil end end)
    T.eq(db.runs[1].weapons.status, 'n/a')
    local _, _, db2 = boot(function(W) rogue(W, function() W.env.C_Item.GetItemInfoInstant = function() return nil end; W.env.GetItemInfoInstant = nil end) end)
    T.eq(db2.runs[1].weapons.status, 'fail'); T.eq(db2.runs[1].weapons.slots[1].info, 'missing')
  end)
  T.it('a weapon change out of combat updates the record; kinds are capped, the oldest dropped; none in combat', function()
    local W, NS, db = boot(function(W) rogue(W) end)
    INFO[503] = { 'Fist Weapons', 'INVTYPE_WEAPON', 2, 13 }
    ITEMS[16] = 503
    W:fire('UNIT_INVENTORY_CHANGED', 'player')
    T.eq(db.weapons.ROGUE.last.slots[1].subclassID, 13); T.eq(#db.weapons.ROGUE.kinds, 2)
    W.env.InCombatLockdown = function() return true end
    ITEMS[16] = 501
    W:fire('UNIT_INVENTORY_CHANGED', 'player')
    T.eq(db.weapons.ROGUE.last.slots[1].subclassID, 13)
    W.env.InCombatLockdown = function() return false end
    for i = 1, NS.Run.MAX_WEAPON_KINDS + 5 do
      INFO[600 + i] = { 'x', 'INVTYPE_WEAPON', 2, 100 + i }; ITEMS[16] = 600 + i
      W:fire('UNIT_INVENTORY_CHANGED', 'player')
    end
    T.eq(#db.weapons.ROGUE.kinds, NS.Run.MAX_WEAPON_KINDS)
    T.eq(db.weapons.ROGUE.last.slots[1].subclassID, 100 + NS.Run.MAX_WEAPON_KINDS + 5)
    ITEMS[16] = 501
  end)
end)

T.describe('ClassIntelCheck: E-28, macros (D-048)', function()
  local function boot(setup)
    local W = F.new()
    local M = { list = {}, calls = {} }
    W.env.MAX_ACCOUNT_MACROS, W.env.MAX_CHARACTER_MACROS = 120, 18
    W.env.GetNumMacros = function() local c = 0; for _ in pairs(M.list) do c = c + 1 end; return 3, (M.char or 2) + c end
    W.env.GetMacroIndexByName = function(n) for i, m in pairs(M.list) do if m.name == n then return i end end; return 0 end
    W.env.CreateMacro = function(n, icon, body, per) M.calls[#M.calls + 1] = 'create'; M.list[121] = { name = n, body = body, per = per }; return 121 end
    W.env.GetMacroInfo = function(i) local m = M.list[i]; if m then return m.name, 134400, m.body end end
    W.env.PickupMacro = function(i) M.calls[#M.calls + 1] = 'pickup' end
    W.env.ClearCursor = function() M.calls[#M.calls + 1] = 'clear' end
    W.env.DeleteMacro = function(i) M.calls[#M.calls + 1] = 'delete'; if not M.keep then M.list[i] = nil end end
    W.env.EditMacro = function() M.calls[#M.calls + 1] = 'edit' end
    if setup then setup(W, M) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB, M
  end
  T.it('every run: which calls exist, counts, limits and free slots; no macro text read', function()
    local _, _, db = boot()
    local m = db.runs[1].macros
    T.eq(m.status, 'pass'); T.eq(m.calls.CreateMacro, true); T.eq(m.account, 3); T.eq(m.character, 2)
    T.eq(m.maxCharacter, 18); T.eq(m.freeCharacter, 16); T.eq(m.freeAccount, 117)
  end)
  T.it('/cicheck macro: creates CICHECK on the character list, reads it back, picks up, clears, deletes; never edits', function()
    local W, NS, db, M = boot()
    W.env.SlashCmdList.CLASSINTELCHECK('macro')
    local t = db.macroTest
    T.eq(t.result, 'pass', tostring(t.why))
    T.eq(table.concat(M.calls, ','), 'create,pickup,clear,delete')
    T.isnil(next(M.list)); T.eq(t.steps[2].k, 'create')
  end)
  T.it('refuses when CICHECK exists (never overwritten), when the list is full, and in combat', function()
    local W, _, db, M = boot(function(W, M) M.list[5] = { name = 'CICHECK', body = 'mine' } end)
    W.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db.macroTest.result, 'not run'); T.eq(#M.calls, 0); T.eq(M.list[5].body, 'mine')
    local W2, _, db2, M2 = boot(function(W, M) M.char = 18 end)
    W2.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db2.macroTest.result, 'not run'); T.truthy(db2.macroTest.why:find('full', 1, true)); T.eq(#M2.calls, 0)
    local W3, _, db3, M3 = boot()
    W3.env.InCombatLockdown = function() return true end
    W3.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db3.macroTest.why, 'in combat'); T.eq(#M3.calls, 0)
  end)
  T.it('a delete that fails says so; a blocked call is reported as blocked', function()
    local W, _, db = boot(function(W, M) M.keep = true end)
    W.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db.macroTest.result, 'fail'); T.truthy(db.macroTest.why:find('delete it in /macro', 1, true))
    local W2, _, db2 = boot(function(W)
      local old = W.env.CreateMacro
      W.env.CreateMacro = function(...) W:fire('ADDON_ACTION_BLOCKED', 'ClassIntelCheck', 'CreateMacro'); return old(...) end
    end)
    W2.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db2.macroTest.result, 'blocked')
  end)
  T.it('no macro API: the run records it as a fail, the test does not run', function()
    local W, _, db = boot(function(W) W.env.GetNumMacros = nil; W.env.CreateMacro = nil end)
    T.eq(db.runs[1].macros.status, 'fail')
    W.env.SlashCmdList.CLASSINTELCHECK('macro')
    T.eq(db.macroTest.result, 'not run')
  end)
end)

T.describe('ClassIntelCheck: E-26 for Hunter pets (D-042)', function()
  local function boot(setup)
    local W = F.new({ class = 'HUNTER', classLoc = 'Hunter' })
    W.env.HasPetSpells = function() return true, 2 end
    W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'Cat', 2 end end
    local book = { { 'Claw', 'Rank 2', 16827 }, { 'Growl', 'Rank 1', 2649 } }
    W.env.GetSpellBookItemName = function(i, bank) if bank == 'pet' and book[i] then return book[i][1], book[i][2] end end
    W.env.Enum = W.env.Enum or {}; W.env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }; W.env.Enum.TrainerType = { Pet = 2 }
    W.env.C_SpellBook = W.env.C_SpellBook or {}
    W.env.C_SpellBook.GetSpellBookItemInfo = function(i, bank) if bank == 1 and book[i] then return { spellID = book[i][3] } end end
    W.env.C_PetInfo = { GetPetTrainingPoints = function() return 12, 5 end }
    W.env.GetPetActionInfo = function(i)
      if i == 1 then return 'PET_ACTION_ATTACK', 'tex', true, false end
      if i == 4 then return 'Growl', 'tex', false, false, true, true, 2649 end
    end
    if setup then setup(W) end
    local NS = F.load(W, 'ClassIntelCheck', root); W:fire('PLAYER_LOGIN'); W:flush()
    return W, NS, W.env.ClassIntelCheckDB
  end
  T.it('family with its ID, each pet spell with its spell ID, training points, the bar with the Growl autocast', function()
    local _, _, db = boot()
    local p = db.runs[1].petBook
    T.eq(p.family, 'Cat'); T.eq(p.familyID, 2)
    T.eq(p.spells[1].id, 16827); T.eq(p.tp, 12); T.eq(p.tpUsed, 5); T.eq(p.tpPath, 'C_PetInfo.GetPetTrainingPoints')
    T.eq(#p.actions, 2); T.eq(p.actions[2].n, 'Growl'); T.eq(p.actions[2].id, 2649); T.truthy(p.actions[2].autoOn)
    T.truthy(p.actions[1].token)
    T.eq(db.pets.HUNTER.last.family, 'Cat', 'kept per class past the run cap')
  end)
  T.it('no training points call: recorded as missing, never guessed', function()
    local _, _, db = boot(function(W) W.env.C_PetInfo = nil; W.env.GetPetTrainingPoints = nil end)
    T.eq(db.runs[1].petBook.tpPath, 'missing'); T.isnil(db.runs[1].petBook.tp)
  end)
  T.it('a pet coming out (UNIT_PET, out of combat) saves it; a new family is kept beside the old; the list is capped', function()
    local W, NS, db = boot()
    W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'Boar', 5 end end
    W:fire('UNIT_PET', 'player'); W:flush()
    T.truthy(db.pets.HUNTER.byFamily.Cat and db.pets.HUNTER.byFamily.Boar)
    W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'Bear', 4 end end
    W:fire('UNIT_PET', 'target'); W:flush()
    T.isnil(db.pets.HUNTER.byFamily.Bear, 'another unit\'s pet: nothing saved')
    W.env.InCombatLockdown = function() return true end
    W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'Wolf', 1 end end
    W:fire('UNIT_PET', 'player'); W:flush()
    T.isnil(db.pets.HUNTER.byFamily.Wolf, 'not in combat')
    W.env.InCombatLockdown = function() return false end
    for i = 1, NS.Run.MAX_PET_KINDS + 3 do
      W.env.UnitCreatureFamily = function(u) if u == 'pet' then return 'F' .. i, i end end
      W:fire('UNIT_PET', 'player'); W:flush()
    end
    T.eq(#db.pets.HUNTER.order, NS.Run.MAX_PET_KINDS)
  end)
  T.it('a pet trainer: the trainer type and each row\'s cost, training points in the 2nd value', function()
    local W, NS = boot(function(W)
      W.env.C_Trainer = { GetTrainerType = function() return 2 end }
      W.env.GetNumTrainerServices = function() return 1 end
      W.env.GetTrainerServiceInfo = function(i) return 'Bite', 'available', 132278 end
      W.env.GetTrainerServiceLevelReq = function() return 8 end
      W.env.GetTrainerServiceCost = function() return 0, 1, 0 end
    end)
    local r = NS.Checks.E15('test')
    T.eq(r.trainerType, 2); T.eq(r.petTrainer, true)
    T.eq(r.services[1].cost[2], 1)
  end)
end)
