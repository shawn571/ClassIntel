-- ClassIntel / Tests / test_release.lua: the release rules of standing orders Part A item 8 (D-009)
--   a: all player text in Core/Text.lua (UI files call P.Print / SetText only with L strings or game data)
--   b: no banned words in player text   c: a ready flag per page, unfinished pages hidden   d: the welcome on a
--   class with no data   e: the release zip never holds ClassIntelCheck or its chat lines (tools/build_package.py)
local T, F, root = ...
local FU = require('fakeui')

local function read(p) local f = assert(io.open(root .. '/' .. p, 'rb')); local s = f:read('*a'); f:close(); return s end

-- release rule A-8b, the user's list (D-009): test package, probe, milestone names, TODO, reload, restart, debug,
-- "group N", and (in text shown to every class) a class name
local BANNED = {
  { 'test package', 'test%s*package' }, { 'probe', 'probe' }, { 'milestone name', '%f[%w]m%d+%f[%W]' },
  { 'milestone', 'milestone' }, { 'TODO', 'todo' }, { 'reload', 'reload' }, { 'restart', 'restart' },
  { 'debug', 'debug' }, { 'group N', 'group%s*%d' }, { 'ClassIntelCheck', 'classintelcheck' }, { '/cicheck', 'cicheck' },
}
local CLASSES = { 'warrior', 'paladin', 'hunter', 'rogue', 'priest', 'shaman', 'mage', 'warlock', 'druid' }

local function banned(s, withClasses)
  local low = string.lower(s)
  for _, b in ipairs(BANNED) do if low:find(b[2]) then return b[1] end end
  if withClasses then
    for _, c in ipairs(CLASSES) do if low:find('%f[%a]' .. c .. '%f[%A]') then return 'class name ' .. c end end
  end
  return nil
end
T.banned = banned

-- every string value in a table, deep
local function strings(t, out, seen)
  out, seen = out or {}, seen or {}
  if type(t) ~= 'table' or seen[t] then return out end
  seen[t] = true
  for _, v in pairs(t) do
    if type(v) == 'string' then out[#out + 1] = v elseif type(v) == 'table' then strings(v, out, seen) end
  end
  return out
end

local function loadText()
  local ns = {}
  assert(loadfile(root .. '/ClassIntel/Core/Text.lua'))('ClassIntel', ns)
  return ns.L
end

T.describe('release rules: player text (A-8a, A-8b)', function()
  T.it('the banned-word check itself catches each banned word', function()
    for _, s in ipairs({ 'a test package', 'the probe', 'in M3', 'TODO later', 'type /reload', 'restart the game',
      'debug on', 'group 24', 'ClassIntelCheck', '/cicheck' }) do T.truthy(banned(s), s) end
    T.truthy(banned('for the Paladin', true)); T.falsy(banned('for the Paladin', false))
    T.falsy(banned('damage and image', true))                       -- "mage" only as a word
    T.falsy(banned('your group of 5 players'))                       -- "group" alone is fine
  end)
  T.it('Core/Text.lua: no banned word and no class name in any string', function()
    local L = loadText()
    local n = 0
    for _, s in ipairs(strings(L)) do n = n + 1; T.isnil(banned(s, true), 'Text.lua: "' .. s .. '"') end
    T.truthy(n > 50)
  end)
  T.it('Data/*.lua: no banned word in any ability line, term or spec text', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    for _, s in ipairs(strings(CI.Data)) do T.isnil(banned(s, false), 'Data: "' .. s .. '"') end
  end)
  T.it('UI and Core files show no text of their own: no quoted sentence passed to SetText or P.Print', function()
    for _, f in ipairs({ 'ClassIntel/UI/Window.lua', 'ClassIntel/UI/KitPage.lua', 'ClassIntel/UI/Home.lua', 'ClassIntel/UI/PlayPage.lua', 'ClassIntel/Core/Play.lua',
      'ClassIntel/Core/Boot.lua', 'ClassIntel/Core/Store.lua', 'ClassIntel/Core/Kit.lua', 'ClassIntel/Core/Trainer.lua' }) do
      local src = read(f)
      for line in src:gmatch('[^\n]+') do
        if not line:match('^%s*%-%-') then
          T.falsy(line:find("SetText%(%s*'[%a][^']* [^']*'"), f .. ': ' .. line)
          T.falsy(line:find('SetText%(%s*"[%a][^"]* [^"]*"'), f .. ': ' .. line)
          T.falsy(line:find("P%.Print%(%s*'[%a]"), f .. ': ' .. line)
          T.falsy(line:find("{ text = '[%a][^']* [^']*'"), f .. ': ' .. line)
        end
      end
    end
  end)
end)

-- everything a player can see in a session, collected from the fake UI (font strings, tooltips, chat)
local function seen(opts, act)
  local W = F.new(opts)
  local ui = FU.install(W, opts)
  local CI = F.load(W, 'ClassIntel', root)
  W:fire('ADDON_LOADED', 'ClassIntel'); W:fire('PLAYER_LOGIN')
  W:fire('PLAYER_ENTERING_WORLD', true, false); W:flush()
  W:slash('/classintel')
  local KP = CI.KitPage
  for _, r in ipairs(KP.rows or {}) do if r.button.shown and r.button.scripts.OnEnter then r.button.scripts.OnEnter(r.button) end end
  for _, o in pairs(KP.filters or {}) do if o.button.scripts.OnEnter then o.button.scripts.OnEnter(o.button) end end
  for _, w in ipairs({ 'help', 'version', 'roles', 'gear', 'how', 'welcome', 'reset', 'nonsense' }) do CI.Boot.Command(w) end
  if act then act(W, CI) end
  -- a test version ends in -mN; a release version may not (tools/build_package.py --release), so the version
  -- number itself is taken out before the check
  local ver = CI.Platform.VERSION
  local all = {}
  local function add(s) local a, b = s:find(ver, 1, true); if a then s = s:sub(1, a - 1) .. s:sub(b + 1) end; all[#all + 1] = s end
  for _, s in ipairs(ui.everText) do add(s) end
  for _, s in ipairs(ui.everTip) do add(s) end
  for _, s in ipairs(W.chat) do add(s) end
  return all, CI, W
end

T.describe('release rules: what a player sees (A-8b, A-8d)', function()
  T.it('a Paladin session: no banned word on any screen, tooltip or chat line', function()
    local all = seen()
    T.truthy(#all > 30)
    for _, s in ipairs(all) do T.isnil(banned(s, false), 'Paladin sees: "' .. s .. '"') end
  end)
  T.it('a class with no data (Hunter): no banned word, no other class named but the supported ones', function()
    local book = { { 2973, 'Raptor Strike', 1, false, '', 'Hunter' }, { 3044, 'Arcane Shot', 1, false, '', 'Hunter' } }
    local groups = { { groupID = 501, displayName = 'Beast Mastery', orderIndex = 0 }, { groupID = 502, displayName = 'Marksmanship', orderIndex = 1 },
      { groupID = 503, displayName = 'Survival', orderIndex = 2 } }
    local all, CI = seen({ class = 'HUNTER', classLoc = 'Hunter', noData = 'HUNTER', level = 13, book = book, groups = groups,
      talents = { { 101, { 12835, 503 }, 2, 1 }, { 102, { 503 }, 2, 2 } } })
    for _, s in ipairs(all) do
      T.isnil(banned(s, false), 'Hunter sees: "' .. s .. '"')
      for _, c in ipairs({ 'priest', 'shaman' }) do
        T.falsy(string.lower(s):find('%f[%a]' .. c .. '%f[%A]'), 'Hunter sees ' .. c .. ': "' .. s .. '"')
      end
    end
    for _, o in pairs(CI.Home.pageButtons) do T.falsy(o.on) end
  end)
  T.it('a Warrior session: no banned word, and no Paladin word (Seal, Judgement, Blessing) on any screen', function()
    local book = { { 6673, 'Battle Shout', 1, false, '', 'Warrior' }, { 78, 'Heroic Strike', 1, false, '', 'Warrior' },
      { 100, 'Charge', 1, false, '', 'Warrior' }, { 772, 'Rend', 1, false, '', 'Warrior' } }
    local groups = { { groupID = 501, displayName = 'Arms', orderIndex = 0, skillLineID = 26 }, { groupID = 502, displayName = 'Fury', orderIndex = 1, skillLineID = 256 },
      { groupID = 503, displayName = 'Protection', orderIndex = 2, skillLineID = 257 } }
    local all = seen({ class = 'WARRIOR', classLoc = 'Warrior', level = 13, book = book, groups = groups,
      talents = { { 101, { 501 }, 4, 1 } } })
    T.truthy(#all > 20)
    for _, s in ipairs(all) do
      T.isnil(banned(s, false), 'Warrior sees: "' .. s .. '"')
      for _, w in ipairs({ 'seal', 'judgement', 'blessing', 'paladin' }) do
        if w ~= 'paladin' or not s:find('supports', 1, true) then
          T.falsy(string.lower(s):find('%f[%a]' .. w .. '%f[%A]'), 'Warrior sees ' .. w .. ': "' .. s .. '"')
        end
      end
    end
  end)
end)

T.describe('release rules: a Rogue session (A-8b)', function()
  T.it('no banned word, and no Paladin or Warrior word (Seal, Rage, Stance) on any screen', function()
    local book = { { 1784, 'Stealth', 1, false, '', 'Rogue' }, { 1752, 'Sinister Strike', 1, false, '', 'Rogue' },
      { 2098, 'Eviscerate', 1, false, '', 'Rogue' }, { 53, 'Backstab', 1, false, '', 'Rogue' } }
    local groups = { { groupID = 601, displayName = 'Assassination', orderIndex = 0, skillLineID = 253 },
      { groupID = 602, displayName = 'Combat', orderIndex = 1, skillLineID = 38 },
      { groupID = 603, displayName = 'Subtlety', orderIndex = 2, skillLineID = 39 } }
    local all = seen({ class = 'ROGUE', classLoc = 'Rogue', level = 13, book = book, groups = groups,
      talents = { { 101, { 602 }, 4, 1 } } })
    T.truthy(#all > 20)
    for _, s in ipairs(all) do
      T.isnil(banned(s, false), 'Rogue sees: "' .. s .. '"')
      for _, w in ipairs({ 'seal', 'judgement', 'rage', 'stance', 'paladin', 'warrior' }) do
        if (w ~= 'paladin' and w ~= 'warrior') or not s:find('supports', 1, true) then
          T.falsy(string.lower(s):find('%f[%a]' .. w .. '%f[%A]'), 'Rogue sees ' .. w .. ': "' .. s .. '"')
        end
      end
    end
  end)
end)

T.describe('release rules: pages (A-8c)', function()
  T.it('every page has a ready flag; a page marked ready has its page code', function()
    local W = F.new(); FU.install(W)
    local CI = F.load(W, 'ClassIntel', root)
    local PAGE_CODE = { home = 'Home', kit = 'KitPage', play = 'PlayPage' }
    for _, t in ipairs(CI.Window.TABS) do
      T.eq(type(t.ready), 'boolean', t.key .. ' has no ready flag')
      if t.ready then T.truthy(PAGE_CODE[t.key] and CI[PAGE_CODE[t.key]], t.key .. ' is ready but has no page code') end
    end
  end)
  T.it('no tab, welcome button or command shows a page that is not ready', function()
    local _, CI = seen()
    for _, t in ipairs(CI.Window.TABS) do
      if not t.ready then
        T.falsy(CI.Window.tabs[t.key].button.shown, t.key .. ' tab')
        T.falsy(CI.Home.pageButtons[t.key] and CI.Home.pageButtons[t.key].button.shown, t.key .. ' button')
        T.falsy(CI.Window.Tab() == t.key, t.key .. ' opened')
      end
    end
  end)
end)

T.describe('release rules: the release zip (A-8e)', function()
  T.it('ClassIntel never names the probe, and the build has a release mode that leaves it out', function()
    local toc = read('ClassIntel/ClassIntel.toc')
    for line in toc:gmatch('[^\n]+') do
      if not line:find('^#') then
        local src = read('ClassIntel/' .. line:gsub('\r', ''))
        T.falsy(src:lower():find('classintelcheck', 1, true), line .. ' names ClassIntelCheck')
        T.falsy(src:lower():find('cicheck', 1, true), line .. ' names /cicheck')
      end
    end
    local b = read('tools/build_package.py')
    T.truthy(b:find("RELEASE_ADDONS = ['ClassIntel']", 1, true))
    T.truthy(b:find('--release', 1, true))
  end)
  T.it('the README and TOC notes in the zip are player text: no banned word', function()
    T.isnil(banned(read('ClassIntel/README.txt'), false))
    for line in read('ClassIntel/ClassIntel.toc'):gmatch('[^\n]+') do
      if line:find('^## Notes') or line:find('^## Title') then T.isnil(banned(line, true), line) end
    end
  end)
end)
