local ADDON, NS = ...
-- ClassIntelCheck / Run.lua                                                                (M1)
--
-- PURPOSE
--   When the checks run and where the results go.
--     * E-10 is read again when GET_ITEM_INFO_RECEIVED says a weapon it waited for has loaded.
--     * 5 seconds after login; 3 seconds after a level up or a talent change; 1.5 seconds after the trainer window
--       opens (E-15, once per visit); /cicheck. Events close together make one run; its reason is the most important
--       one seen (level up beats talents: a level up brings talent events with it), and `triggers` lists them all.
--       A talent run is skipped within 10 s after a level-up run (the level-up run already read the talents).
--     * E-12 gives pass / fail / n/a per event: pass = seen; fail = its cause happened (level, spells, talents or
--       weapon changed since the first run, or the login for SPELLS_CHANGED) but it was not seen; n/a = no cause yet.
--     * ClassIntelCheckDB = { version = 1, runs = { newest last, at most 12 } }. A run saves class, level, spell and
--       talent IDs and the call results; never a character name, GUID, realm or account.
--     * E-12 counts the events below while you play; E-14 counts blocked-action events that name ClassIntel or
--       ClassIntelCheck and shows / hides a small frame of ours when combat starts and ends.
--   Commands: /cicheck (run now, and save ClassIntel's page text, D-039), /cicheck review (the page text only),
--   /cicheck events (event counts), /cicheck help.

local C = NS.Checks
assert(C, 'load order: Util.lua, Checks.lua, Run.lua')

local R = {}
NS.Run = R
R.MAX_RUNS = 12
R.MAX_STATS, R.MAX_MOBS = 300, 50   -- D-009: stats records and mobs are kept outside the 12-run history
R.EVENTS = { 'SPELLS_CHANGED', 'LEARNED_SPELL_IN_SKILL_LINE', 'PLAYER_LEVEL_UP', 'TRAIT_CONFIG_UPDATED',
  'PLAYER_TALENT_UPDATE', 'CHARACTER_POINTS_CHANGED', 'ACTIVE_PLAYER_SPECIALIZATION_CHANGED', 'PLAYER_EQUIPMENT_CHANGED' }
R.counts = {}
R.combat = { blocked = 0, forbidden = 0, starts = 0, ends = 0, showInCombat = 'not tried', hideInCombat = 'not tried',
  lockdownAtStart = 'n/a', lockdownAtEnd = 'n/a' }
R.pending = nil
R.triggers = {}
R.PRIORITY = { command = 5, login = 4, ['level up'] = 3, trainer = 2, talents = 1 }
R.TALENT_EVENTS = { TRAIT_CONFIG_UPDATED = true, PLAYER_TALENT_UPDATE = true, CHARACTER_POINTS_CHANGED = true }

--- E-12: per event pass / fail / n/a against what changed since the first run of this session (R.base).
function R.EventResults(now)
  local base = R.base or now
  local cause = {
    SPELLS_CHANGED = true,                                              -- the game sends it at every login
    LEARNED_SPELL_IN_SKILL_LINE = (now.spells or 0) > (base.spells or 0),
    PLAYER_LEVEL_UP = (NS.num(now.level) or 0) > (NS.num(base.level) or 0),
    PLAYER_EQUIPMENT_CHANGED = now.weapon ~= base.weapon,
    ACTIVE_PLAYER_SPECIALIZATION_CHANGED = false,                       -- Forever: one spec per class [inherited]
  }
  local talentsChanged = (now.talents or 0) ~= (base.talents or 0)
  local anyTalentSeen = false
  for e in pairs(R.TALENT_EVENTS) do if (R.counts[e] or 0) > 0 then anyTalentSeen = true end end
  local out, overall = {}, 'pass'
  for _, e in ipairs(R.EVENTS) do
    local seen = R.counts[e] or 0
    local st
    if seen > 0 then st = 'pass'
    elseif R.TALENT_EVENTS[e] then
      -- which of the three Forever sends is what we want to learn: one seen is enough for the others
      st = (talentsChanged and not anyTalentSeen) and 'fail' or 'n/a'
    else st = cause[e] and 'fail' or 'n/a' end
    if st == 'fail' then overall = 'fail' end
    out[e] = { status = st, count = seen }
  end
  return { status = overall, events = out, base = base, now = now,
    note = 'pass = seen; fail = its cause happened but it was not seen; n/a = no cause yet' }
end

-- what E-12 compares: level, learned spells, talent points, main-hand item
local function snapshot(level, book, e05, e10)
  local spells = 0
  for _, e in ipairs(book and book.entries or {}) do if e.t == 1 or e.t == 'SPELL' then spells = spells + 1 end end
  local talents = 0
  for _, v in pairs(e05 and e05.perGroup or {}) do talents = talents + (NS.num(v) or 0) end
  local weapon = e10 and e10.slots and e10.slots[1] and e10.slots[1].item or 'none'
  return { level = level, spells = spells, talents = talents, weapon = weapon }
end

local function db()
  local env = NS.env
  if type(env.ClassIntelCheckDB) ~= 'table' then env.ClassIntelCheckDB = { version = 1, runs = {} } end
  local t = env.ClassIntelCheckDB
  if type(t.runs) ~= 'table' then t.runs = {} end
  return t
end

--- Runs every check once and saves the run. Returns the run.
function R.RunAll(reason)
  local classLoc, class = NS.val('UnitClass', 'player')
  local level = NS.val('UnitLevel', 'player')
  local _, raceFile, raceID = NS.val('UnitRace', 'player')     -- the English file name and the race ID only
  local run = { v = NS.VERSION, reason = reason, class = class, level = level, race = raceFile, raceID = raceID,
    results = {}, triggers = R.triggers }
  R.triggers = {}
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
  safe('E16', C.E16, e04)
  safe('E18', C.E18, class)
  safe('E07', C.E07, book, level)
  local first
  for _, e in ipairs(book.entries or {}) do if type(e.id) == 'number' and not e.pas then first = e.id; break end end
  safe('E08', C.E08, first)
  safe('E09', C.E09, first)
  local e10 = safe('E10', C.E10)
  safe('E11', C.E11)
  local now = snapshot(level, book, e05, e10)
  if not R.base then R.base = now end
  safe('E12', R.EventResults, now)
  safe('E13', C.E13)
  local cb = {}
  for k, v in pairs(R.combat) do cb[k] = v end
  cb.status = (R.combat.blocked + R.combat.forbidden == 0) and (R.combat.starts > 0 and 'pass' or 'not yet (no combat seen)') or 'fail'
  res.E14 = cb
  safe('E15', C.E15, reason)
  local Lv = NS.Leveling
  if Lv then
    safe('E19', Lv.E19)
    -- the trainer's levels: this run's visit, else the latest saved run with one (E-15 services)
    local tr, src = {}, res.E15 and res.E15.services
    local d0 = NS.env.ClassIntelCheckDB
    if not src and type(d0) == 'table' and type(d0.runs) == 'table' then
      for i = #d0.runs, 1, -1 do
        local e = d0.runs[i].results and d0.runs[i].results.E15
        if e and type(e.services) == 'table' and #e.services > 0 then src = e.services; break end
      end
    end
    for _, svc in ipairs(src or {}) do if svc.name and svc.level then tr[#tr + 1] = { n = svc.name, l = svc.level } end end
    safe('E20', Lv.E20, class, tr)
    safe('E21', Lv.E21)
    safe('E22', Lv.E22)
    safe('E23', Lv.E23, tr)
  end
  local e17 = safe('E17', C.E17)
  local okR, errR = pcall(R.RecordStats, e17, class, raceFile, raceID, level, reason)   -- D-032: never stops the run
  if not okR and type(e17) == 'table' then e17.recordError = tostring(errR) end
  -- the visit's run: also when the list was still empty 1.5 s after TRAINER_SHOW (a TRAINER_UPDATE then fills it)
  if reason == 'trainer' or (res.E15.status ~= 'n/a' and res.E15.status ~= 'fail') then R.trainerRun = run end
  if reason == 'level up' then R.MarkLevelUpRun() end
  run.discover = C.Discover()
  run.build = C.Build()                                -- D-033 (E-25): live 1.60.1 or the 1.60.2 PTR
  local okP, pet = pcall(C.PetBook)                    -- D-045 (E-26): a pet's own spellbook, never stops the run
  run.petBook = okP and pet or { status = 'fail', why = tostring(pet) }
  if okP then pcall(R.RecordPet, pet, class) end           -- D-042: kept per class past the run cap
  local okM, mac = pcall(C.Macros)                     -- D-048 (E-28): macro calls and limits, read only
  run.macros = okM and mac or { status = 'fail', why = tostring(mac) }
  local okW, wpn = pcall(C.Weapons)                    -- D-047 (E-27): weapons, enchants, skills; never stops the run
  run.weapons = okW and wpn or { status = 'fail', why = tostring(wpn) }
  if okW then pcall(R.RecordWeapons, wpn, class, level) end
  local d = db()
  table.insert(d.runs, run)
  while #d.runs > R.MAX_RUNS do table.remove(d.runs, 1) end
  R.lastRun = run
  R.waitItems = nil
  if res.E10 and res.E10.waitingFor then
    R.waitItems = {}
    for _, id in ipairs(res.E10.waitingFor) do R.waitItems[id] = true end
  end
  local okS, n = pcall(R.Summarize, run)
  if not okS then n = { pass = 0, fallback = 0, fail = 0, other = 0 } end
  NS.print(string.format('run %d saved (%s, level %s): %d pass, %d fallback, %d fail, %d other. Send the file after /reload or logout.',
    #d.runs, tostring(classLoc or class or '?'), tostring(level or '?'), n.pass, n.fallback, n.fail, n.other))
  R.E16Line(run)
  return run
end

--- D-012 bug 2: the E-16 line is printed after every run, also when the talent groups could not be read (at login
--- the talent data can come later than the run). Then E-16 alone is read again, every R.E16_WAIT s, at most
--- R.E16_RETRIES times, into the same run; each try prints its line. run.results.E16.tries counts them.
R.E16_WAIT, R.E16_RETRIES = 5, 3
function R.E16Text(e16)
  e16 = type(e16) == 'table' and e16 or {}
  local gc = e16.groupCheck
  if gc then return string.format('E-16: %d of %d talent nodes have groupIDs saved', gc.withGroups or 0, gc.nodes or 0) end
  return string.format('E-16: talent groups not read (%s: %s)', tostring(e16.status or 'no result'), tostring(e16.why or '?'))
end

function R.E16Line(run)
  local e16 = run and run.results and run.results.E16
  pcall(NS.print, R.E16Text(e16))
  if type(e16) == 'table' and e16.groupCheck == nil and e16.status == 'fail' then
    run.e16Tries = run.e16Tries or 0
    if run.e16Tries >= R.E16_RETRIES then return false end
    run.e16Tries = run.e16Tries + 1
    local function go() R.RetryE16(run) end
    local ok = NS.callIn('C_Timer', 'After', R.E16_WAIT, go)
    if not ok then run.e16Tries = R.E16_RETRIES end   -- no timer: no retry (never a loop)
    return ok
  end
  return false
end

function R.RetryE16(run)
  local level = NS.plain(NS.val('UnitLevel', 'player'))
  local okA, e04 = pcall(C.E04, level)
  local okB, e16 = pcall(C.E16, okA and e04 or nil)
  if not okB then e16 = { status = 'fail', why = 'check raised: ' .. tostring(e16) } end
  e16.tries = run.e16Tries
  run.results.E16 = e16
  if okA and type(e04) == 'table' and e04.status == 'pass' then run.results.E04 = e04 end
  return R.E16Line(run)
end

--- One stats record per class, race, level and shapeshift form (D-009), outside the run history. A record in a
--- form also saves how each stat differs from the record in no form at the same level (does a form change UnitStat?).
--- D-032: the fields of an E-17 read that came back secret (a secret value, or the saved string 'secret').
function R.SecretFields(rec)
  local out = {}
  local function chk(name, v)
    if v == 'secret' or (v ~= nil and type(v) ~= 'table' and NS.isSecret(v)) then out[#out + 1] = name end
  end
  for _, k in ipairs(C.STATS) do
    local st = type(rec.stats) == 'table' and rec.stats[k]
    if st == 'secret' then out[#out + 1] = k
    elseif type(st) == 'table' then for _, f in ipairs({ 'base', 'stat', 'pos', 'neg' }) do chk(k .. '.' .. f, st[f]) end end
  end
  chk('maxHealth', rec.maxHealth); chk('maxMana', rec.maxMana); chk('meleeCrit', rec.meleeCrit); chk('dodge', rec.dodge)
  for k, v in pairs(type(rec.spellCrit) == 'table' and rec.spellCrit or {}) do chk('spellCrit.' .. k, v) end
  for k, v in pairs(type(rec.armor) == 'table' and rec.armor or {}) do chk('armor.' .. k, v) end
  table.sort(out)
  return out
end

R.MAX_SECRET_LOG = 20

--- Saves one stats record per class, race, level, spec, loadout and form (D-009 point 6, D-011 probe c). A record in a
--- form also saves how each stat differs from the record in no form at the same level (does a form change UnitStat?).
--- D-032: a read with secret stats is marked (statsSecret, secretFields) and never used as the no-form base; it never
--- replaces a plain record, and the next plain read replaces it. Each secret read is logged (E-24: when, in combat?).
function R.RecordStats(e17, class, race, raceID, level, reason)
  if type(e17) ~= 'table' or e17.status ~= 'pass' then return nil end
  local d = db()
  if type(d.stats) ~= 'table' then d.stats = {} end
  local lo = e17.loadout or {}
  -- D-033: a reading with no gear gets its own record, so a geared reading never overwrites it (and the reverse)
  local gearTag = (type(e17.gear) == 'table' and e17.gear.noGear == true) and 'none' or 'worn'
  local function keyFor(form)
    return table.concat({ tostring(class), tostring(race), tostring(level), 'spec ' .. tostring(lo.spec or 'none'),
      'cfg' .. tostring(lo.configID or 'none'), 'form' .. tostring(form), 'gear' .. gearTag }, ':')
  end
  local key = keyFor(e17.form or 0)
  local rec = { class = class, race = race, raceID = raceID, level = level, form = e17.form, formSpell = e17.formSpell,
    formName = e17.formName, spec = lo.spec, configID = lo.configID, points = lo.points, stats = e17.stats,
    maxHealth = e17.maxHealth, maxMana = e17.maxMana, meleeCrit = e17.meleeCrit, spellCrit = e17.spellCrit,
    dodge = e17.dodge, armor = e17.armor, gear = e17.gear, reason = reason, v = NS.VERSION, buffs = e17.buffs }
  -- D-033: readings with a health, Stamina or world buff on are marked, so a fit can strip them or leave them out
  if type(e17.buffs) == 'table' then
    rec.buffed = (e17.buffs.health or 0) > 0 or (e17.buffs.world or 0) > 0
  end
  local secret = R.SecretFields(rec)
  local inCombat = NS.plain(NS.val('InCombatLockdown'))
  if #secret > 0 then
    rec.statsSecret, rec.secretFields, rec.inCombat = true, secret, inCombat
    if type(d.statsSecretLog) ~= 'table' then d.statsSecretLog = {} end
    local log = d.statsSecretLog
    log[#log + 1] = { reason = reason, inCombat = inCombat, form = e17.form, formName = e17.formName, level = level,
      fields = #secret, first = secret[1], v = NS.VERSION }
    while #log > R.MAX_SECRET_LOG do table.remove(log, 1) end
  end
  if (e17.form or 0) ~= 0 then
    local base = d.stats[keyFor(0)] or d.stats[(keyFor(0):gsub(':gear%a+$', ''))]
    local baseSecret = base and (base.statsSecret or #R.SecretFields(base) > 0)
    if base and type(base.stats) == 'table' and not baseSecret then
      rec.vsNoForm = {}
      for _, k in ipairs(C.STATS) do
        local a, b = rec.stats and rec.stats[k], base.stats[k]
        if type(a) == 'table' and type(b) == 'table' then
          rec.vsNoForm[k] = { base = NS.diff(a.base, b.base), stat = NS.diff(a.stat, b.stat) }
        elseif a == 'secret' or b == 'secret' then rec.vsNoForm[k] = 'secret' end
      end
    elseif baseSecret then rec.vsNoForm = 'secret: the no-form record has secret stats; a plain read will replace it'
    else rec.vsNoForm = 'no record in no form at this level and loadout yet' end
  end
  -- D-033: a record under the old key (before the gear tag) is replaced like one under the new key: a secret one goes
  -- when this read is plain; a plain one stays as it is, under its old key
  local legacy = d.stats[keyFor(e17.form or 0):gsub(':gear%a+$', '')]
  if legacy and #secret == 0 and (legacy.statsSecret or #R.SecretFields(legacy) > 0) then
    d.stats[keyFor(e17.form or 0):gsub(':gear%a+$', '')] = nil
  end
  local old = d.stats[key]
  if old == nil then
    local n = 0
    for _ in pairs(d.stats) do n = n + 1 end
    if n >= R.MAX_STATS then d.statsFull = true; return nil end
  elseif #secret > 0 and not (old.statsSecret or #R.SecretFields(old) > 0) then
    return key, old                                    -- a secret read never replaces a plain record
  end
  d.stats[key] = rec
  return key, rec
end

--- D-033 (E-25): after the player's Sunder Armor or Expose Armor, the debuffs the player put on the target (name and
--- spell ID), half a second later. 1.60.2's PTR files say both now apply one effect, "Sundered Armor" (datamined, not
--- confirmed). One entry per spell and debuff seen, at most R.MAX_ARMOR. No names of the target, never a GUID.
R.ARMOR_SPELLS = { [7386] = 'Sunder Armor', [7405] = 'Sunder Armor', [8380] = 'Sunder Armor', [11596] = 'Sunder Armor',
  [11597] = 'Sunder Armor', [8647] = 'Expose Armor', [8649] = 'Expose Armor', [8650] = 'Expose Armor', [11197] = 'Expose Armor',
  [11198] = 'Expose Armor' }
R.MAX_ARMOR = 20
function R.ArmorCast(spellID)
  spellID = NS.num(spellID)
  local cast = spellID and R.ARMOR_SPELLS[spellID]
  if not cast then return end
  local function go()
    local d = db()
    if type(d.armorDebuffs) ~= 'table' then d.armorDebuffs = { seen = {}, casts = 0 } end
    local a = d.armorDebuffs
    a.casts = a.casts + 1
    for i = 1, 16 do
      local ok, au = NS.callIn('C_UnitAuras', 'GetAuraDataByIndex', 'target', i, 'HARMFUL|PLAYER')
      local name, id, stacks
      if ok and type(au) == 'table' then name, id, stacks = NS.plain(au.name), NS.num(au.spellId), NS.num(au.applications)
      elseif type(NS.env.UnitDebuff) == 'function' then
        local r = { NS.call('UnitDebuff', 'target', i, 'PLAYER') }
        if r[1] then name, stacks, id = NS.plain(r[2]), NS.num(r[4]), NS.num(r[11]) end
      end
      if name == nil then break end
      local key = cast .. '>' .. tostring(name)
      local e = a.seen[key]
      if not e then
        local n = 0
        for _ in pairs(a.seen) do n = n + 1 end
        if n >= R.MAX_ARMOR then a.full = true; return end
        e = { cast = cast, castID = spellID, debuff = type(name) == 'string' and name or 'secret', id = id, times = 0 }
        a.seen[key] = e
      end
      e.times = e.times + 1; e.maxStacks = math.max(e.maxStacks or 0, stacks or 0); e.v = NS.VERSION
    end
  end
  local ok = NS.callIn('C_Timer', 'After', 0.5, go)
  if not ok then go() end
end

--- PLAYER_TARGET_CHANGED: one record per mob kind (level, classification, max health), at most R.MAX_MOBS.
--- D-012: the whole record runs under one pcall, so a failure always adds 1 to errors and sets lastError together
--- (0.2.3-m2 set lastError with errors 0). Secret values arrive as the string 'secret' (C.Target), so the key joins
--- plain strings only.
local function newLog()
  return { events = 0, saved = 0, again = 0, noTarget = 0, player = 0, full = 0, errors = 0 }
end

local function recordTarget(d, log)
  local t = C.Target()
  if not t then
    local exists = NS.plain(NS.val('UnitExists', 'target'))
    if exists == true or exists == 'secret' then log.player = log.player + 1 else log.noTarget = log.noTarget + 1 end
    return nil
  end
  local parts = {}
  for i, k in ipairs({ 'level', 'classification', 'maxHealth', 'creatureType' }) do parts[i] = tostring(NS.plain(t[k])) end
  local key = table.concat(parts, ':')
  for _, m in ipairs(d.mobs) do if m.key == key then m.seen = (m.seen or 1) + 1; log.again = log.again + 1; return m end end
  if #d.mobs >= R.MAX_MOBS then log.full = log.full + 1; return nil end
  local pl = NS.plain(NS.val('UnitLevel', 'player'))
  t.key, t.playerLevel, t.seen = key, pl, 1
  table.insert(d.mobs, t)
  log.saved = log.saved + 1
  if t.secret then log.secretSeen = true end
  if log.saved <= 3 then
    local sec = {}
    for k in pairs(t.secret or {}) do sec[#sec + 1] = k end
    table.sort(sec)
    NS.print(string.format('mob %d saved (level %s, %s%s)', #d.mobs, tostring(t.level), tostring(t.classification),
      #sec > 0 and (', secret: ' .. table.concat(sec, ', ')) or ''))
  end
  return t
end

function R.RecordTarget()
  local d = db()
  if type(d.mobs) ~= 'table' then d.mobs = {} end
  -- D-013 nit 1: a log from another version starts again, so an old lastError never sits beside errors = 0
  if type(d.mobLog) ~= 'table' or d.mobLog.version ~= NS.VERSION then d.mobLog = newLog(); d.mobLog.version = NS.VERSION end
  local log = d.mobLog
  for k, v in pairs(newLog()) do if type(log[k]) ~= 'number' then log[k] = v end end
  log.events = log.events + 1
  log.secretAPI = NS.secretAPI()
  local ok, t = pcall(recordTarget, d, log)
  if not ok then
    log.errors = log.errors + 1
    log.lastError = tostring(NS.plain(t))
    log.lastErrorVersion = NS.VERSION
    return nil
  end
  return t
end

--- A shapeshift: a stats record in the new form (no full run).
function R.FormChanged()
  local _, class = NS.val('UnitClass', 'player')
  local _, raceFile, raceID = NS.val('UnitRace', 'player')
  local level = NS.val('UnitLevel', 'player')
  local ok, e17 = pcall(C.E17)
  if ok then return R.RecordStats(e17, class, raceFile, raceID, level, 'form') end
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

--- After a level-up run, talent events for 10 s make no run of their own (they come with the level up).
--- D-047 (E-27): the newest weapons record per class, plus each kind of weapon setup seen (main and off hand
--- subclass and equip location), at most R.MAX_WEAPON_KINDS per class, the oldest dropped. Out of combat only.
R.MAX_WEAPON_KINDS = 20
function R.RecordWeapons(w, class, level)
  if type(w) ~= 'table' or not class then return end
  local d = db()
  d.weapons = type(d.weapons) == 'table' and d.weapons or {}
  local c = type(d.weapons[class]) == 'table' and d.weapons[class] or { kinds = {} }
  d.weapons[class] = c
  c.last, c.level, c.v = w, level, NS.VERSION
  local function k(s) return tostring(s.subclassID) .. ':' .. tostring(s.equipLoc) end
  local key = k(w.slots[1] or {}) .. '|' .. k(w.slots[2] or {}) .. '|' .. k(w.slots[3] or {})
  for i = #c.kinds, 1, -1 do if c.kinds[i].key == key then table.remove(c.kinds, i) end end
  c.kinds[#c.kinds + 1] = { key = key, level = level, enchant = w.enchant }
  while #c.kinds > R.MAX_WEAPON_KINDS do table.remove(c.kinds, 1) end
end

function R.WeaponsChanged()
  if NS.plain(NS.val('InCombatLockdown')) then return end
  local classLoc, class = NS.val('UnitClass', 'player')
  local ok, w = pcall(C.Weapons)
  if ok then R.RecordWeapons(w, class, NS.val('UnitLevel', 'player')) end
end

function R.MarkLevelUpRun()
  R.quietTalents = true
  local ok = NS.callIn('C_Timer', 'After', 10, function() R.quietTalents = nil end)
  if not ok then R.quietTalents = nil end
end

--- The trainer window changed while open (a filter ticked, a spell learned): E-15 is read again 0.5 s later and
--- replaces the visit run's E-15; `reads` keeps a short line for every earlier read (D-006 bug 2).
R.MAX_TRAINER_READS = 20
function R.TrainerChanged()
  if not R.trainerRun or R.trainerPending then return false end
  R.trainerPending = true
  local function go()
    R.trainerPending = nil
    local run = R.trainerRun
    if not run then return end
    local before = run.results.E15
    local ok, again = pcall(C.E15, 'TRAINER_UPDATE')
    if not ok then again = { status = 'fail', why = 'check raised: ' .. tostring(again) } end
    if again.status == 'n/a' then return end            -- the window closed meanwhile: keep the last full read
    local reads = before.reads or {}
    reads[#reads + 1] = { trigger = before.read and before.read.trigger, at = before.read and before.read.at, count = before.count,
      stored = before.stored, filter = before.filter }
    while #reads > R.MAX_TRAINER_READS do table.remove(reads, 1) end
    again.reads = reads
    run.results.E15 = again
    R.Summarize(run)
  end
  local ok = NS.callIn('C_Timer', 'After', 0.5, go)
  if not ok then go() end
  return true
end

local function later(sec, reason, event)
  R.triggers[#R.triggers + 1] = event or reason
  if R.pending then                          -- one run per burst; keep the most important reason
    if (R.PRIORITY[reason] or 0) > (R.PRIORITY[R.pending] or 0) then R.pending = reason end
    return
  end
  R.pending = reason
  local function go() local why = R.pending; R.pending = nil; R.RunAll(why) end
  local ok = NS.callIn('C_Timer', 'After', sec, go)
  if not ok then go() end
end
R.Later = later

function R.OnEvent(_, event, a1, a2, a3)      -- a2 of UNIT_SPELLCAST_SUCCEEDED is a cast GUID: never saved
  if R.counts[event] ~= nil then R.counts[event] = R.counts[event] + 1 end
  if event == 'PLAYER_LOGIN' then later(5, 'login', event)
  elseif event == 'PLAYER_LEVEL_UP' then later(3, 'level up', event)
  elseif R.TALENT_EVENTS[event] then
    if R.loggedIn and not R.quietTalents then later(3, 'talents', event) end
  elseif event == 'TRAINER_SHOW' then
    if not R.trainerRead then R.trainerRead = true; later(1.5, 'trainer', event) end
  elseif event == 'TRAINER_UPDATE' then
    R.TrainerChanged()
  elseif event == 'TRAINER_CLOSED' then
    R.trainerRead, R.trainerRun = nil, nil
  elseif event == 'ADDON_ACTION_BLOCKED' or event == 'ADDON_ACTION_FORBIDDEN' then
    if a1 == 'ClassIntel' or a1 == 'ClassIntelCheck' then
      if event == 'ADDON_ACTION_BLOCKED' then R.combat.blocked = R.combat.blocked + 1 else R.combat.forbidden = R.combat.forbidden + 1 end
    end
  elseif event == 'PLAYER_TARGET_CHANGED' then
    pcall(R.RecordTarget)                     -- counts its own errors (D-012)
    if NS.Leveling then pcall(NS.Leveling.RecordSituation, 'target') end   -- E-21 (D-020)
  elseif event == 'UPDATE_SHAPESHIFT_FORM' then
    if R.loggedIn then pcall(R.FormChanged) end
  elseif event == 'UNIT_PET' then
    if a1 == 'player' and R.loggedIn then pcall(R.PetChanged) end           -- E-26 (D-042)
  elseif event == 'UNIT_INVENTORY_CHANGED' then
    if a1 == 'player' and R.loggedIn then pcall(R.WeaponsChanged) end   -- E-27 (D-047)
  elseif event == 'GET_ITEM_INFO_RECEIVED' then
    R.RetryWeapon(a1, a2)
  elseif event == 'PLAYER_REGEN_DISABLED' then
    R.combat.starts = R.combat.starts + 1
    local lock = NS.val('InCombatLockdown'); R.combat.lockdownAtStart = lock
    if R.testFrame then
      R.combat.showInCombat = pcall(R.testFrame.Show, R.testFrame) and 'ok' or 'error'
      R.combat.hideInCombat = pcall(R.testFrame.Hide, R.testFrame) and 'ok' or 'error'
    end
  elseif event == 'PLAYER_REGEN_ENABLED' then
    R.combat.ends = R.combat.ends + 1
    local lock = NS.val('InCombatLockdown'); R.combat.lockdownAtEnd = lock
  elseif event == 'PLAYER_DEAD' then
    if NS.Leveling then NS.Leveling.Safe('Died') end
  elseif event == 'UNIT_HEALTH' or event == 'UNIT_POWER_UPDATE' then
    if a1 == 'player' and NS.Leveling then NS.Leveling.Safe('Changed') end
  end
  -- E-19: the leveling log (Leveling.lua) times each fight and the rest after it
  if NS.Leveling and R.loggedIn then
    if event == 'PLAYER_REGEN_DISABLED' then NS.Leveling.Safe('FightStart')
    elseif event == 'PLAYER_REGEN_ENABLED' then NS.Leveling.Safe('FightEnd')
    elseif event == 'UNIT_SPELLCAST_SUCCEEDED' and a1 == 'player' then NS.Leveling.Safe('Cast', a3) end
  end
  if event == 'UNIT_SPELLCAST_SUCCEEDED' and a1 == 'player' and R.loggedIn then pcall(R.ArmorCast, a3)
  end
  if event == 'PLAYER_LOGIN' then
    R.loggedIn = true
    if NS.Leveling then pcall(NS.Leveling.StartMoveTicker) end   -- E-23 (D-028)
  end
  -- E-19 (D-026): the talent build is read here, out of combat, never at a fight's start or end
  if NS.Leveling and (event == 'PLAYER_LOGIN' or R.TALENT_EVENTS[event] or event == 'PLAYER_LEVEL_UP') then
    if not NS.plain(NS.val('InCombatLockdown')) then pcall(NS.Leveling.ReadBuild) end
  end
end

--- D-039: the text review. ClassIntel's pages as the player sees them, saved per class (account-wide file, one
--- entry per class, the newest wins): review[CLASS] = { version, race, level, spec, when, pages = { key = lines } }.
--- No names or GUIDs. Out of combat only; in combat, or without ClassIntel, it says why and saves nothing.
function R.Review()
  local env = NS.env
  local f = env.ClassIntelReview
  if type(f) ~= 'function' then NS.print('review: ClassIntel is not loaded, so no page text was saved'); return false end
  local ok, v, why = pcall(f)
  if not ok then NS.print('review: failed: ' .. tostring(v)); return false end
  if not v then NS.print('review: not saved (' .. tostring(why) .. ')'); return false end
  if type(env.ClassIntelCheckDB) ~= 'table' then env.ClassIntelCheckDB = { version = 1, runs = {} } end
  local d = env.ClassIntelCheckDB
  d.review = type(d.review) == 'table' and d.review or {}
  local okT, t = pcall(env.time)
  v.when = okT and t or nil
  local n = 0
  for _, lines in pairs(v.pages or {}) do n = n + #lines end
  d.review[tostring(v.class)] = v
  NS.print(string.format('review: %d lines of page text saved for this class', n))
  return true
end

--- D-048 (E-28) write test, only on /cicheck macro, out of combat: makes one character macro named CICHECK, reads
--- it back, picks it up and clears the cursor, then deletes it. Never touches another macro: if CICHECK already
--- exists, or the character list is full, it says so and makes nothing. Each step's result goes to macroTest, with
--- the blocked / forbidden counts before and after (an add-on call the game blocks shows there).
R.MACRO_NAME, R.MACRO_BODY = 'CICHECK', '#showtooltip'
function R.MacroTest()
  local d = db()
  local t = { v = NS.VERSION, steps = {}, blockedBefore = R.combat.blocked, forbiddenBefore = R.combat.forbidden }
  d.macroTest = t
  local function step(k, v) t.steps[#t.steps + 1] = { k = k, v = v } end
  local function done(result, why)
    t.result, t.why = result, why
    t.blockedAfter, t.forbiddenAfter = R.combat.blocked, R.combat.forbidden
    NS.print('macro test: ' .. result .. (why and (' (' .. why .. ')') or ''))
    return t
  end
  if NS.plain(NS.val('InCombatLockdown')) then return done('not run', 'in combat') end
  local m = C.Macros()
  t.before = m
  if not (m.calls.CreateMacro and m.calls.GetMacroIndexByName and m.calls.DeleteMacro) then return done('not run', 'a macro call is missing') end
  local okI, idx = NS.call('GetMacroIndexByName', R.MACRO_NAME)
  step('exists', okI and NS.num(idx) or 'error')
  if not okI then return done('fail', 'GetMacroIndexByName failed') end
  if (NS.num(idx) or 0) > 0 then return done('not run', 'a macro named CICHECK already exists; it was not changed') end
  if m.freeCharacter ~= nil and m.freeCharacter <= 0 then return done('not run', 'your character macro list is full') end
  local okC, made = NS.call('CreateMacro', R.MACRO_NAME, 'INV_MISC_QUESTIONMARK', R.MACRO_BODY, true)
  step('create', okC and NS.num(made) or tostring(made))
  if not okC or not NS.num(made) then
    okC, made = NS.call('CreateMacro', R.MACRO_NAME, 134400, R.MACRO_BODY, true)    -- the icon as a file ID
    step('create (icon ID)', okC and NS.num(made) or tostring(made))
  end
  made = okC and NS.num(made) or nil
  if not made then return done('fail', 'CreateMacro made nothing') end
  local okR, name, _, body = NS.call('GetMacroInfo', made)
  step('read back', okR and (NS.plain(name) == R.MACRO_NAME and NS.plain(body) == R.MACRO_BODY) or false)
  local okP = NS.call('PickupMacro', made)
  step('pick up', okP)
  step('clear cursor', (NS.call('ClearCursor')))
  local okD = NS.call('DeleteMacro', made)
  step('delete', okD)
  local okG, gone = NS.call('GetMacroIndexByName', R.MACRO_NAME)
  local left = okG and NS.num(gone) or nil
  step('gone', left == 0)
  t.after = C.Macros()
  if left ~= 0 then return done('fail', 'CICHECK could not be deleted: delete it in /macro') end
  if R.combat.blocked > t.blockedBefore or R.combat.forbidden > t.forbiddenBefore then return done('blocked', 'the game blocked a macro call') end
  return done('pass')
end

--- D-042 (E-26): the pet's book, training points and bar, saved per class when a pet comes out (out of combat,
--- 1 s later so the book is filled). pets[CLASS] = { last, byFamily = { [family] = newest } } (at most R.MAX_PET_KINDS).
R.MAX_PET_KINDS = 12
function R.RecordPet(pet, class)
  if type(pet) ~= 'table' or pet.status ~= 'pass' then return false end
  local d = db()
  d.pets = type(d.pets) == 'table' and d.pets or {}
  local c = type(d.pets[class]) == 'table' and d.pets[class] or { byFamily = {}, order = {} }
  d.pets[class] = c
  pet.v = NS.VERSION
  c.last = pet
  local fam = tostring(pet.family)
  if not c.byFamily[fam] then c.order[#c.order + 1] = fam end
  c.byFamily[fam] = pet
  while #c.order > R.MAX_PET_KINDS do c.byFamily[table.remove(c.order, 1)] = nil end
  return true
end
function R.PetChanged()
  local function go()
    if NS.plain(NS.val('InCombatLockdown')) then return end
    local ok, pet = pcall(C.PetBook)
    if ok then pcall(R.RecordPet, pet, NS.plain(select(3, NS.call('UnitClass', 'player'))) or '?') end
  end
  if type(NS.env.C_Timer) == 'table' and type(NS.env.C_Timer.After) == 'function' then pcall(NS.env.C_Timer.After, 1, go) else go() end
end

function R.Command(msg)
  local cmd = string.lower(tostring(msg or '')):match('^%s*(%S*)') or ''
  if cmd == '' or cmd == 'run' then R.RunAll('command'); R.Review(); return 'run' end
  if cmd == 'review' then R.Review(); return 'review' end
  if cmd == 'macro' then R.MacroTest(); return 'macro' end
  if cmd == 'events' then
    for _, e in ipairs(R.EVENTS) do NS.print(e .. ': ' .. tostring(R.counts[e] or 0)) end
    NS.print(string.format('combat: %d starts, %d ends, %d blocked, %d forbidden', R.combat.starts, R.combat.ends,
      R.combat.blocked, R.combat.forbidden))
    return 'events'
  end
  NS.print('/cicheck - run the checks now and save them, with ClassIntel\'s page text; /cicheck review - the page text only; /cicheck events - the event counts so far; /cicheck macro - make, read back and delete one test macro (CICHECK)')
  return 'help'
end

function R.Start()
  local env = NS.env
  local ok, f = pcall(env.CreateFrame, 'Frame')
  if not ok or not f then NS.print('UNEXPECTED: CreateFrame failed; the checks cannot run'); return false end
  R.frame = f
  for _, e in ipairs(R.EVENTS) do R.counts[e] = 0; pcall(f.RegisterEvent, f, e) end
  for _, e in ipairs({ 'PLAYER_LOGIN', 'GET_ITEM_INFO_RECEIVED', 'TRAINER_SHOW', 'TRAINER_UPDATE', 'TRAINER_CLOSED', 'ADDON_ACTION_BLOCKED', 'ADDON_ACTION_FORBIDDEN', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED',
    'PLAYER_TARGET_CHANGED', 'UPDATE_SHAPESHIFT_FORM', 'PLAYER_DEAD', 'UNIT_HEALTH', 'UNIT_POWER_UPDATE', 'UNIT_SPELLCAST_SUCCEEDED', 'UNIT_INVENTORY_CHANGED', 'UNIT_PET' }) do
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
