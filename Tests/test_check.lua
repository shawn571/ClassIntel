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
  T.it('below level 10 (no trait config): no error, E-04 says no config, E-05 fails with a reason', function()
    local _, _, db = session({ level = 5, talents = false })
    local r = db.runs[1].results
    T.eq(r.E04.status, 'pass-no-config')
    T.eq(r.E05.status, 'fail'); T.truthy(r.E05.why)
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
  T.it('one run per burst: a level up and talent events give one run each burst', function()
    local W, _, db = session()
    W:fire('PLAYER_LEVEL_UP', 25); W:fire('TRAIT_CONFIG_UPDATED'); W:fire('PLAYER_TALENT_UPDATE')
    W:flush()
    T.eq(#db.runs, 2); T.eq(db.runs[2].reason, 'level up')
    W:fire('CHARACTER_POINTS_CHANGED'); W:flush()
    T.eq(#db.runs, 3); T.eq(db.runs[3].reason, 'talents')
    T.eq(db.runs[3].results.E12.counts.PLAYER_LEVEL_UP, 1)
    T.eq(db.runs[3].results.E12.counts.TRAIT_CONFIG_UPDATED, 1)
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
