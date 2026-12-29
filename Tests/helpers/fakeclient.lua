--[[
ClassIntel / Tests / helpers / fakeclient.lua                                                 (M1)

A small fake WoW Forever 1.60.1 client for ClassIntel and ClassIntelCheck. Written for ClassIntel; its shape
follows EmpireIntel's Tests/helpers/fakeclient.lua (MIT, same author). The API shapes are the modern ones the
Evidence_Plan checks try [assumed until the M1 probe file proves them]; nothing here is evidence about the game.

F.new(opts) -> W            opts (all optional):
  class = 'PALADIN', classLoc = 'Paladin', level = 24
  book = { { id, name, type = 1|2, passive, sub, line } }   the spellbook (default: a small Paladin book)
  known = { [id] = true }   extra IDs IsSpellKnown says yes to (default: every type-1 book entry)
  talents = { { node, group, rank, spell } } | false        false: no trait config (below level 10); group may be a
                             list of group IDs (a node in several groups, D-008)
                             optional 5th and 6th: the node's posY and maxRanks (E-20; default 0 and 5)
  noModernBook = true       no C_SpellBook skill-line calls (forces the old spell-tab path)
  noApis = true             none of the C_ namespaces, no UnitStat / UnitDamage (every check must survive)
  timer = 'queue' | 'none'  C_Timer.After queues (W:flush runs them) or is missing
  itemLate = true            item stats are an empty table until W:loadItem() (then GET_ITEM_INFO_RECEIVED fires)
  oldItemStats = true        no C_Item.GetItemStats; the global GetItemStats only
  maxLevel = n               GetMaxPlayerLevel returns n (default: missing)
  groups = { { groupID, displayName, orderIndex, skillLineID } }   the 3 display groups (default: Holy 1 / 594,
                             Protection 2 / 267, Retribution 3 / 184; E-16 proved exactly 3 groups with these fields,
                             D-009; the skill line numbers are the classic ones [assumed])
  names = { [spellID] = name }   extra spell names (talent definitions)
  race = { 'Human', 'Human', 1 } UnitRace's three values; stats = { [i] = { base, stat, pos, neg } }
  instance = { inInstance, type } (IsInInstance), group = bool (IsInGroup)
  form = n                   GetShapeshiftForm (default 0); target = { level, classification, maxHealth, player,
                             creatureType }   the target (default: none)
W:fire(event, ...)          sends an event to every frame registered for it
W:flush()                   runs queued C_Timer callbacks
W:slash(cmd, msg)           runs a slash command the way the chat box would
F.load(W, folder, root)     loads an add-on folder from its TOC into a namespace table
]]

local F = {}
F.NAME, F.REALM, F.GUID = 'Testname', 'Testrealm', 'Player-1234-0ABCDEF0'

local DEFAULT_BOOK = {
  { 635, 'Holy Light', 1, false, 'Rank 3', 'Paladin' }, { 21084, 'Seal of Righteousness', 1, false, 'Rank 2', 'Paladin' },
  { 20271, 'Judgement', 1, false, '', 'Paladin' }, { 19740, 'Blessing of Might', 1, false, 'Rank 2', 'Paladin' },
  { 465, 'Devotion Aura', 1, false, 'Rank 3', 'Paladin' }, { 853, 'Hammer of Justice', 1, false, 'Rank 1', 'Paladin' },
  { 20375, 'Seal of Command', 1, false, 'Rank 1', 'Paladin' }, { 26573, 'Consecration', 2, false, '', 'Paladin' },
  { 20473, 'Holy Shock', 2, false, '', 'Paladin' }, { 6603, 'Attack', 1, false, '', 'General' },
  { 81, 'Dodge', 1, true, '', 'General' },
}

local DEFAULT_TALENTS = { { 101, 3, 5, 20117 }, { 102, 3, 5, 20060 }, { 103, 3, 2, 20375 }, { 201, 1, 2, 20262 }, { 301, 2, 0, 20925 } }

local function frame(W, name)
  local f = { name = name, scripts = {}, events = {}, shown = true }
  function f:SetScript(k, fn) self.scripts[k] = fn end
  function f:GetScript(k) return self.scripts[k] end
  function f:RegisterEvent(ev) self.events[ev] = true end
  function f:UnregisterEvent(ev) self.events[ev] = nil end
  function f:Show() self.shown = true end
  function f:Hide() self.shown = false end
  function f:IsShown() return self.shown end
  table.insert(W.frames, f)
  return f
end

function F.new(opts)
  opts = opts or {}
  local env, W = {}, nil
  W = { env = env, frames = {}, chat = {}, timers = {}, calls = {}, combat = false, opts = opts }
  local class, classLoc, level = opts.class or 'PALADIN', opts.classLoc or 'Paladin', opts.level or 24
  local book = {}
  for _, b in ipairs(opts.book or DEFAULT_BOOK) do
    book[#book + 1] = { id = b[1] or b.id, name = b[2] or b.name, type = b[3] or b.type or 1, passive = b[4], sub = b[5], line = b[6] or 'Paladin' }
  end
  local known = {}
  for _, b in ipairs(book) do if b.type == 1 then known[b.id] = true end end
  for id in pairs(opts.known or {}) do known[id] = true end
  local names = {}
  for _, b in ipairs(book) do names[b.id] = b.name end
  for id, n in pairs({ [635] = 'Holy Light', [19750] = 'Flash of Light', [20117] = 'Benediction', [20060] = 'Precision',
    [20262] = 'Divine Strength', [20925] = 'Holy Shield', [25780] = 'Righteous Fury' }) do names[id] = names[id] or n end
  for id, n in pairs(opts.names or {}) do names[id] = n end
  local talents = opts.talents
  if talents == nil then talents = DEFAULT_TALENTS end

  env.CreateFrame = function(kind, n) return frame(W, n) end
  env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, s) table.insert(W.chat, s) end }
  env.SlashCmdList = {}
  env.UnitClass = function(u) if u == 'player' then return classLoc, class, 2 end end
  local race = opts.race or { 'Human', 'Human', 1 }
  env.UnitRace = function(u) if u == 'player' then return race[1], race[2], race[3] end end
  W.form = opts.form or 0
  env.GetShapeshiftForm = function() return W.form end
  W.target = opts.target
  env.UnitExists = function(u) if u == 'target' then return W.target ~= nil end return u == 'player' end
  env.UnitLevel = function(u)
    if u == 'player' then return level end
    if u == 'target' and W.target then return W.target[1] end
  end
  env.UnitClassification = function(u) if u == 'target' and W.target then return W.target[2] end end
  env.UnitIsPlayer = function(u) if u == 'player' then return true end; if u == 'target' and W.target then return W.target[4] == true end end
  env.UnitCreatureType = function(u) if u == 'target' and W.target then return W.target[5] end end
  env.UnitHealthMax = function(u)
    if u == 'player' then return opts.maxHealth or 500 end
    if u == 'target' and W.target then return W.target[3] end
  end
  env.UnitPowerMax = function(u, kind) if u == 'player' then return opts.maxMana or 400 end end
  env.UnitName = function(u) if u == 'player' then return F.NAME, nil end end
  env.GetRealmName = function() return F.REALM end
  env.UnitGUID = function(u) if u == 'player' then return F.GUID end end
  env.InCombatLockdown = function() return W.combat end
  W.instance = opts.instance                          -- D-020: nil, or { true, 'party' } as IsInInstance returns it
  W.group = opts.group == true
  env.IsInInstance = function() if W.instance then return W.instance[1], W.instance[2] end return false, 'none' end
  env.IsInGroup = function() return W.group end
  if opts.maxLevel then env.GetMaxPlayerLevel = function() return opts.maxLevel end end
  env.time = function() return 1800000000 end
  env.Enum = { SpellBookSpellBank = { Player = 0, Pet = 1 }, SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 } }
  env.GameTooltip = {
    SetOwner = function() end, SetSpellByID = function(self, id) self.spell = id end,
    NumLines = function(self) return self.spell and 3 or 0 end, Hide = function() end,
    AddLine = function() end, ClearLines = function() end, Show = function() end,
  }
  env.GameTooltipTextLeft1 = { GetText = function() return names[env.GameTooltip.spell] end }
  if opts.timer ~= 'none' then
    env.C_Timer = { After = function(sec, fn) table.insert(W.timers, fn) end }
  end
  if not opts.noApis then
    env.C_Spell = {
      GetSpellInfo = function(id) if names[id] then return { name = names[id], spellID = id, iconID = 1000 + id } end end,
      GetSpellTexture = function(id) if names[id] then return 1000 + id end end,
      GetSpellSubtext = function(id) for _, b in ipairs(book) do if b.id == id then return b.sub end end end,
    }
    env.C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end }
    if opts.isPlayerSpell then env.IsPlayerSpell = opts.isPlayerSpell end
    if not opts.noModernBook then
      local lines = {}
      for _, b in ipairs(book) do
        if not lines[b.line] then lines[b.line] = {}; table.insert(lines, b.line) end
        table.insert(lines[b.line], b)
      end
      local flat = {}
      env.C_SpellBook.GetNumSpellBookSkillLines = function() return #lines end
      local offset = 0
      local infos = {}
      for i, ln in ipairs(lines) do
        infos[i] = { name = ln, itemIndexOffset = offset, numSpellBookItems = #lines[ln] }
        for _, b in ipairs(lines[ln]) do table.insert(flat, b) end
        offset = offset + #lines[ln]
      end
      env.C_SpellBook.GetSpellBookSkillLineInfo = function(i) return infos[i] end
      env.C_SpellBook.GetSpellBookItemInfo = function(j, bank)
        local b = flat[j]
        if b and bank == 0 then return { spellID = b.id, actionID = b.id, itemType = b.type, name = b.name, subName = b.sub, isPassive = b.passive == true } end
      end
      env.C_SpellBook.GetSpellBookItemLevelLearned = function(j) local b = flat[j]; if b and b.type == 2 then return 30 end end
    end
    env.C_ClassTalents = {
      GetActiveConfigID = function() if talents then return 77 end end,
      HasUnspentTalentPoints = function() return false end,
    }
    env.C_Traits = {
      GetConfigInfo = function(id) if id == 77 then return { ID = 77, type = 1, name = 'loadout typed by the player', treeIDs = { 9 } } end end,
      GetTreeNodes = function(tree) local out = {}; for _, t in ipairs(talents or {}) do out[#out + 1] = t[1] end; return out end,
      GetNodeInfo = function(config, node)
        for _, t in ipairs(talents or {}) do
          if t[1] == node then return { ID = node, ranksPurchased = t[3], activeRank = t[3], maxRanks = t[6] or 5, groupIDs = type(t[2]) == 'table' and t[2] or { t[2] },
            activeEntry = { entryID = node * 10, rank = t[3] }, entryIDs = { node * 10 }, posX = 0, posY = t[5] or 0 } end
        end
      end,
      GetEntryInfo = function(config, entry) return { definitionID = entry + 1 } end,
      GetDefinitionInfo = function(def)
        local node = (def - 1) / 10
        for _, t in ipairs(talents or {}) do if t[1] == node then return { spellID = t[4] } end end
      end,
      GetGroupDisplayInfoByTreeID = function() return opts.groups or { { groupID = 1, displayName = 'Holy', orderIndex = 0, skillLineID = 594 },
        { groupID = 2, displayName = 'Protection', orderIndex = 1, skillLineID = 267 },
        { groupID = 3, displayName = 'Retribution', orderIndex = 2, skillLineID = 184 } } end,
      GetGroupCurrencyInfo = function(config, g) return { spent = 0 } end,
      GetTreeCurrencyInfo = function() return { { quantity = 0, spent = 14 } } end,
    }
    env.C_SpecializationInfo = {
      GetSpecializationInfo = function(i) return i, 'Spec' .. i end,
      GetTalentInfo = function() W.calls.badTalentInfo = (W.calls.badTalentInfo or 0) + 1; error('GetTalentInfo errors on 1.60.1 (fake)') end,
    }
    W.itemLoaded = not opts.itemLate
    -- D-031: worn items by slot (opts.worn = { [slot] = link }, opts.naked: none); 'item:5' is a chest piece
    W.worn = opts.naked and {} or (opts.worn or { [16] = 'item:1' })
    local function stats(link)
      if link == 'item:5' then return { ITEM_MOD_STAMINA_SHORT = 12, ITEM_MOD_INTELLECT_SHORT = 3, RESISTANCE0_NAME = 90 } end
      if link ~= 'item:1' then return nil end
      if not W.itemLoaded then return {} end
      return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 18.4, ITEM_MOD_STRENGTH_SHORT = 7, ITEM_MOD_STAMINA_SHORT = 4 }
    end
    env.C_Item = { RequestLoadItemDataByID = function(id) W.calls.requested = id end }
    if opts.oldItemStats then env.GetItemStats = stats else env.C_Item.GetItemStats = stats end
    env.C_AddOns = { IsAddOnLoaded = function(n) return env[n] ~= nil end }
    env.GetInventoryItemID = function(u, slot)
      if slot == 16 then return 1 end
      if slot == 18 and opts.ranged then return 2 end          -- D-022: opts.ranged = { classID, subclassID } (wand: 2, 19)
    end
    env.C_Item.GetItemInfoInstant = function(id)
      if id == 2 and opts.ranged then
        if opts.ranged == 'unloaded' then return nil end
        return 2, 'Weapon', 'Wand', 'INVTYPE_RANGEDRIGHT', 135463, opts.ranged[1], opts.ranged[2]
      end
    end
    env.GetInventoryItemLink = function(u, slot) if u == 'player' then return W.worn[slot] end end
    env.UnitArmor = function(u) if u == 'player' then return 300, 330, 330, 30, 0 end end
    env.UnitDamage = function() return 30, 50 end
    env.UnitAttackSpeed = function() return 3.5 end
    env.UnitStat = function(u, i)
      local st = opts.stats and opts.stats[i]
      if st then return st[1], st[2], st[3], st[4] end
      return 40 + i, 50 + i, 0, 0
    end
    env.GetCritChance = function() return 5.5 end
    env.GetSpellCritChance = function(school) return 3 + (school or 0) / 10 end
    env.GetDodgeChance = function() return 4.25 end
  end
  if opts.noModernBook and not opts.noApis then
    local tabs = { { 'General', {} }, { 'Paladin', {} } }
    for _, b in ipairs(book) do table.insert(b.line == 'General' and tabs[1][2] or tabs[2][2], b) end
    local flat = {}
    for _, t in ipairs(tabs) do for _, b in ipairs(t[2]) do flat[#flat + 1] = b end end
    env.GetNumSpellTabs = function() return 2 end
    env.GetSpellTabInfo = function(i) local off = i == 1 and 0 or #tabs[1][2]; return tabs[i][1], 1, off, #tabs[i][2] end
    env.GetSpellBookItemInfo = function(j) local b = flat[j]; if b then return b.type == 2 and 'FUTURESPELL' or 'SPELL', b.id end end
    env.GetSpellBookItemName = function(j) local b = flat[j]; if b then return b.name, b.sub end end
  end

  function W:fire(event, ...)
    if event == 'PLAYER_REGEN_DISABLED' then W.combat = true elseif event == 'PLAYER_REGEN_ENABLED' then W.combat = false end
    for _, f in ipairs(W.frames) do
      if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
  end
  function W:flush()
    local list = W.timers
    W.timers = {}
    for _, fn in ipairs(list) do fn() end
  end
  function W:slash(cmd, msg)
    for k, v in pairs(env) do
      if type(k) == 'string' and k:match('^SLASH_') and v == cmd then
        local key = k:match('^SLASH_(.-)%d+$')
        return env.SlashCmdList[key](msg or '')
      end
    end
    error('no slash command ' .. cmd)
  end
  function W:setLevel(l) level = l end
  function W:setTarget(t) W.target = t; W:fire('PLAYER_TARGET_CHANGED') end
  function W:setInstance(i) W.instance = i; W:fire('ZONE_CHANGED_NEW_AREA') end
  function W:setGroup(g) W.group = g; W:fire('GROUP_ROSTER_UPDATE') end
  function W:setForm(n) W.form = n; W:fire('UPDATE_SHAPESHIFT_FORM') end
  function W:loadItem() W.itemLoaded = true; W:fire('GET_ITEM_INFO_RECEIVED', 1, true) end
  return W
end

function F.load(W, folder, root, ns)
  root = root or F.root
  ns = ns or {}
  if folder == 'ClassIntel' then ns.Platform = ns.Platform or { env = W.env } else ns.env = W.env end
  local toc = assert(io.open(root .. '/' .. folder .. '/' .. folder .. '.toc', 'r'))
  local files = {}
  for line in toc:lines() do
    line = line:gsub('\r', '')
    if line ~= '' and not line:find('^#') then files[#files + 1] = line end
  end
  toc:close()
  -- opts.noData = 'HUNTER': load ClassIntel without that class's data files, for the "class with no data" tests
  local skip = W.opts and W.opts.noData
  local skipName = skip and (skip:sub(1, 1) .. skip:sub(2):lower()) or nil
  for _, file in ipairs(files) do
    if not (skipName and (file == 'Data/' .. skipName .. '.lua' or file == 'Data/' .. skipName .. 'Play.lua')) then
      local chunk, err = loadfile(root .. '/' .. folder .. '/' .. file)
      if not chunk then error(err) end
      chunk(folder, ns)
    end
  end
  return ns, files
end

--- Every string in a table, deep (for privacy checks).
function F.strings(t, out, seen)
  out, seen = out or {}, seen or {}
  if type(t) ~= 'table' or seen[t] then return out end
  seen[t] = true
  for k, v in pairs(t) do
    if type(k) == 'string' then out[#out + 1] = k end
    if type(v) == 'string' then out[#out + 1] = v elseif type(v) == 'table' then F.strings(v, out, seen) end
  end
  return out
end

return F
