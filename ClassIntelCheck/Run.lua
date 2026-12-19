local ADDON, NS = ...
-- ClassIntelCheck / Run.lua                                                                (M1)
--
-- PURPOSE
--   When the checks run and where the results go.
--     * E-10 is read again when GET_ITEM_INFO_RECEIVED says a weapon it waited for has loaded.
--     * 5 seconds after login; 3 seconds after a level up or a talent change (one run per change); /cicheck.
--     * ClassIntelCheckDB = { version = 1, runs = { newest last, at most 12 } }. A run saves class, level, spell and
--       talent IDs and the call results; never a character name, GUID, realm or account.
--     * E-12 counts the events below while you play; E-14 counts blocked-action events that name ClassIntel or
--       ClassIntelCheck and shows / hides a small frame of ours when combat starts and ends.
--   Commands: /cicheck (run now), /cicheck events (event counts), /cicheck help.

local C = NS.Checks
assert(C, 'load order: Util.lua, Checks.lua, Run.lua')

local R = {}
NS.Run = R
R.MAX_RUNS = 12
R.EVENTS = { 'SPELLS_CHANGED', 'LEARNED_SPELL_IN_SKILL_LINE', 'PLAYER_LEVEL_UP', 'TRAIT_CONFIG_UPDATED',
  'PLAYER_TALENT_UPDATE', 'CHARACTER_POINTS_CHANGED', 'ACTIVE_PLAYER_SPECIALIZATION_CHANGED', 'PLAYER_EQUIPMENT_CHANGED' }
R.counts = {}
R.combat = { blocked = 0, forbidden = 0, starts = 0, ends = 0, showInCombat = 'not tried', hideInCombat = 'not tried',
  lockdownAtStart = 'n/a', lockdownAtEnd = 'n/a' }
R.pending = nil

local function db()
  local env = NS.env
  if type(env.ClassIntelCheckDB) ~= 'table' then env.ClassIntelCheckDB = { version = 1, runs = {} } end
  local t = env.ClassIntelCheckDB
  if type(t.runs) ~= 'table' then t.runs = {} end
  return t
end

local function copyCounts()
  local out = {}
  for _, e in ipairs(R.EVENTS) do out[e] = R.counts[e] or 0 end
  return out
end

--- Runs every check once and saves the run. Returns the run.
function R.RunAll(reason)
  local _, classLoc, class = NS.call('UnitClass', 'player')
  local _, level = NS.call('UnitLevel', 'player')
  local run = { v = NS.VERSION, reason = reason, class = class, level = level, results = {} }
  local okT, t = NS.call('time')
  run.when = okT and t or nil
  local res = run.results
  local function safe(key, fn, ...)
    local ok, r = pcall(fn, ...)
    res[key] = ok and r or { status = 'fail', why = 'check raised: ' .. tostring(r) }
    return res[key]
  end
  local book = safe('E01', C.E01)
  safe('E02', C.E02, book)
  safe('E03', C.E03, class)
  local e04 = safe('E04', C.E04, level)
  local e05 = safe('E05', C.E05, e04)
  safe('E06', C.E06, e04, e05)
  safe('E07', C.E07, book, level)
  local first
  for _, e in ipairs(book.entries or {}) do if type(e.id) == 'number' and not e.pas then first = e.id; break end end
  safe('E08', C.E08, first)
  safe('E09', C.E09, first)
  safe('E10', C.E10)
  safe('E11', C.E11)
  res.E12 = { status = 'counting', counts = copyCounts() }
  safe('E13', C.E13)
  local cb = {}
  for k, v in pairs(R.combat) do cb[k] = v end
  cb.status = (R.combat.blocked + R.combat.forbidden == 0) and (R.combat.starts > 0 and 'pass' or 'not yet (no combat seen)') or 'fail'
  res.E14 = cb
  run.discover = C.Discover()
  local d = db()
  table.insert(d.runs, run)
  while #d.runs > R.MAX_RUNS do table.remove(d.runs, 1) end
  R.lastRun = run
  R.waitItems = nil
  if res.E10 and res.E10.waitingFor then
    R.waitItems = {}
    for _, id in ipairs(res.E10.waitingFor) do R.waitItems[id] = true end
  end
  local n = R.Summarize(run)
  NS.print(string.format('run %d saved (%s, level %s): %d pass, %d fallback, %d fail, %d other. Send the file after /reload or logout.',
    #d.runs, tostring(classLoc or class or '?'), tostring(level or '?'), n.pass, n.fallback, n.fail, n.other))
  return run
end

--- Counts the statuses of a run into run.summary.
function R.Summarize(run)
  local n = { pass = 0, fallback = 0, fail = 0, other = 0 }
  for _, r in pairs(run.results) do
    local st = r.status
    if st == 'pass' then n.pass = n.pass + 1 elseif st == 'fallback' then n.fallback = n.fallback + 1
    elseif st == 'fail' then n.fail = n.fail + 1 else n.other = n.other + 1 end
  end
  run.summary = n
  return n
end

--- E-10 again, once an item the first read waited for has loaded (GET_ITEM_INFO_RECEIVED). The first result is
--- kept in `first`, and `retry` says what triggered the second read.
function R.RetryWeapon(itemID, success)
  local run = R.lastRun
  if not (run and R.waitItems and R.waitItems[itemID]) then return false end
  R.waitItems = nil
  local before = run.results.E10
  local ok, again = pcall(C.E10)
  if not ok then again = { status = 'fail', why = 'check raised: ' .. tostring(again) } end
  again.first = { status = before.status, path = before.path, waitingFor = before.waitingFor }
  again.retry = { trigger = 'GET_ITEM_INFO_RECEIVED', item = itemID, success = success }
  run.results.E10 = again
  R.Summarize(run)
  NS.print('weapon check read again after the item loaded: ' .. tostring(again.status) .. ' (' .. tostring(again.path) .. ')')
  return true
end

local function later(sec, reason)
  if R.pending then return end           -- one run per burst of events
  R.pending = reason
  local function go() R.pending = nil; R.RunAll(reason) end
  local ok = NS.callIn('C_Timer', 'After', sec, go)
  if not ok then go() end
end
R.Later = later

function R.OnEvent(_, event, a1, a2)
  if R.counts[event] ~= nil then R.counts[event] = R.counts[event] + 1 end
  if event == 'PLAYER_LOGIN' then later(5, 'login')
  elseif event == 'PLAYER_LEVEL_UP' then later(3, 'level up')
  elseif event == 'TRAIT_CONFIG_UPDATED' or event == 'PLAYER_TALENT_UPDATE' or event == 'CHARACTER_POINTS_CHANGED' then
    if R.loggedIn then later(3, 'talents') end
  elseif event == 'ADDON_ACTION_BLOCKED' or event == 'ADDON_ACTION_FORBIDDEN' then
    if a1 == 'ClassIntel' or a1 == 'ClassIntelCheck' then
      if event == 'ADDON_ACTION_BLOCKED' then R.combat.blocked = R.combat.blocked + 1 else R.combat.forbidden = R.combat.forbidden + 1 end
    end
  elseif event == 'GET_ITEM_INFO_RECEIVED' then
    R.RetryWeapon(a1, a2)
  elseif event == 'PLAYER_REGEN_DISABLED' then
    R.combat.starts = R.combat.starts + 1
    local _, lock = NS.call('InCombatLockdown'); R.combat.lockdownAtStart = lock
    if R.testFrame then
      R.combat.showInCombat = pcall(R.testFrame.Show, R.testFrame) and 'ok' or 'error'
      R.combat.hideInCombat = pcall(R.testFrame.Hide, R.testFrame) and 'ok' or 'error'
    end
  elseif event == 'PLAYER_REGEN_ENABLED' then
    R.combat.ends = R.combat.ends + 1
    local _, lock = NS.call('InCombatLockdown'); R.combat.lockdownAtEnd = lock
  end
  if event == 'PLAYER_LOGIN' then R.loggedIn = true end
end

function R.Command(msg)
  local cmd = string.lower(tostring(msg or '')):match('^%s*(%S*)') or ''
  if cmd == '' or cmd == 'run' then R.RunAll('command'); return 'run' end
  if cmd == 'events' then
    for _, e in ipairs(R.EVENTS) do NS.print(e .. ': ' .. tostring(R.counts[e] or 0)) end
    NS.print(string.format('combat: %d starts, %d ends, %d blocked, %d forbidden', R.combat.starts, R.combat.ends,
      R.combat.blocked, R.combat.forbidden))
    return 'events'
  end
  NS.print('/cicheck - run the checks now and save them; /cicheck events - the event counts so far')
  return 'help'
end

function R.Start()
  local env = NS.env
  local ok, f = pcall(env.CreateFrame, 'Frame')
  if not ok or not f then NS.print('UNEXPECTED: CreateFrame failed; the checks cannot run'); return false end
  R.frame = f
  for _, e in ipairs(R.EVENTS) do R.counts[e] = 0; pcall(f.RegisterEvent, f, e) end
  for _, e in ipairs({ 'PLAYER_LOGIN', 'GET_ITEM_INFO_RECEIVED', 'ADDON_ACTION_BLOCKED', 'ADDON_ACTION_FORBIDDEN', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do
    pcall(f.RegisterEvent, f, e)
  end
  pcall(f.SetScript, f, 'OnEvent', R.OnEvent)
  local okT, tf = pcall(env.CreateFrame, 'Frame', nil, env.UIParent)
  if okT and tf then R.testFrame = tf; pcall(tf.Hide, tf) end
  if type(env.SlashCmdList) == 'table' then
    env.SLASH_CLASSINTELCHECK1 = '/cicheck'
    env.SlashCmdList.CLASSINTELCHECK = R.Command
  end
  return true
end

R.Start()
