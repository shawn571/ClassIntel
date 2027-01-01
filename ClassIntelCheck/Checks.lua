local ADDON, NS = ...
-- ClassIntelCheck / Checks.lua                                                             (M1)
--
-- PURPOSE
--   The checks E-01..E-14 of ClassIntel_Docs/Evidence_Plan.md. Each returns
--     { status = 'pass' | 'fallback' | 'fail' | 'n/a', path = <the call that worked>, ... a short sample }
--   'pass' means the first call tried gave data; 'fallback' a later one; 'fail' none. Whether the data is RIGHT
--   (for example the talent points match the talent frame) is for the user to compare and for the M1 report.
--   Nothing here casts, targets, buys or clicks. C_SpecializationInfo.GetTalentInfo is never called (it errors
--   on 1.60.1 and taints, BiSIntel's finding [inherited]).

local C = {}
NS.Checks = C

-- Classic-era rank-1 Paladin spell IDs to test on Forever [assumed: classic IDs; Forever may use others]. The
-- check reports, for each, whether the client knows the ID at all (a name) and whether the player has it.
C.PALADIN_IDS = {
  { 635, 'Holy Light' }, { 19750, 'Flash of Light' }, { 21084, 'Seal of Righteousness' }, { 21082, 'Seal of the Crusader' },
  { 20375, 'Seal of Command' }, { 20165, 'Seal of Light' }, { 20166, 'Seal of Wisdom' }, { 20164, 'Seal of Justice' },
  { 20271, 'Judgement' }, { 19740, 'Blessing of Might' }, { 19742, 'Blessing of Wisdom' }, { 20217, 'Blessing of Kings' },
  { 1038, 'Blessing of Salvation' }, { 1022, 'Blessing of Protection' }, { 465, 'Devotion Aura' },
  { 7294, 'Retribution Aura' }, { 19746, 'Concentration Aura' }, { 498, 'Divine Protection' }, { 642, 'Divine Shield' },
  { 853, 'Hammer of Justice' }, { 633, 'Lay on Hands' }, { 1152, 'Purify' }, { 4987, 'Cleanse' },
  { 26573, 'Consecration' }, { 20473, 'Holy Shock' }, { 20925, 'Holy Shield' }, { 25780, 'Righteous Fury' },
  { 7328, 'Redemption' }, { 879, 'Exorcism' }, { 24275, 'Hammer of Wrath' }, { 20216, 'Divine Favor' },
  { 20066, 'Repentance' },
}

C.NAMESPACES = { 'C_SpellBook', 'C_Spell', 'C_Traits', 'C_ClassTalents', 'C_SpecializationInfo', 'C_Item', 'C_AddOns', 'C_TooltipInfo' }
C.GLOBALS = { 'GetMaxPlayerLevel', 'GetTrainerServiceCost', 'GetPetActionInfo', 'GetPetTrainingPoints', 'GetNumTrainerServices', 'GetTrainerServiceInfo', 'GetTrainerServiceLevelReq',
  'GetTrainerServiceTypeFilter', 'GetSpellInfo', 'GetSpellBookItemInfo', 'GetSpellBookItemName', 'GetNumSpellTabs', 'GetSpellTabInfo',
  'IsSpellKnown', 'IsPlayerSpell', 'GetSpellLevelLearned', 'GetNumTalentTabs', 'GetTalentInfo', 'GetSpecialization',
  'GetNumSpecializations', 'GetItemStats', 'UnitDamage', 'UnitAttackSpeed', 'UnitStat', 'GetInventoryItemLink', 'UnitArmor',
  'GetInventoryItemID', 'InCombatLockdown', 'IsAddOnLoaded', 'issecretvalue', 'canaccessvalue',
  'GetWeaponEnchantInfo', 'CanDualWield', 'GetNumSkillLines', 'GetSkillLineInfo', 'UnitRangedDamage', 'IsPlayerSpell' }

local MAX_BOOK = 200

---------------------------------------------------------------------------
-- E-01 the spellbook
---------------------------------------------------------------------------

local function bookModern()
  local ok, n = NS.callIn('C_SpellBook', 'GetNumSpellBookSkillLines')
  if not ok or type(n) ~= 'number' then return nil, 'GetNumSpellBookSkillLines: ' .. tostring(n) end
  local enum = NS.env.Enum
  local bank = type(enum) == 'table' and type(enum.SpellBookSpellBank) == 'table' and enum.SpellBookSpellBank.Player or 0
  local lines, entries = {}, {}
  for i = 1, n do
    local okL, li = NS.callIn('C_SpellBook', 'GetSpellBookSkillLineInfo', i)
    if okL and type(li) == 'table' then
      lines[#lines + 1] = { name = li.name, offset = li.itemIndexOffset, count = li.numSpellBookItems, offSpec = li.offSpecID }
      local first = (NS.num(li.itemIndexOffset) or 0) + 1
      local last = (NS.num(li.itemIndexOffset) or 0) + (NS.num(li.numSpellBookItems) or 0)
      for j = first, last do
        if #entries >= MAX_BOOK then break end
        local okI, it = NS.callIn('C_SpellBook', 'GetSpellBookItemInfo', j, bank)
        if okI and type(it) == 'table' then
          entries[#entries + 1] = { line = li.name, idx = j, id = it.spellID or it.actionID, t = it.itemType,
            n = it.name, sub = it.subName, pas = it.isPassive, off = it.isOffSpec }
        end
      end
    end
  end
  return { lines = lines, entries = entries, bank = bank, truncated = #entries >= MAX_BOOK or nil }
end

local function bookOld()
  local ok, n = NS.call('GetNumSpellTabs')
  if not ok or type(n) ~= 'number' then return nil, 'GetNumSpellTabs: ' .. tostring(n) end
  local lines, entries = {}, {}
  for tab = 1, n do
    local okT, name, _, offset, count = NS.call('GetSpellTabInfo', tab)
    if okT then
      lines[#lines + 1] = { name = name, offset = offset, count = count }
      for j = (offset or 0) + 1, (offset or 0) + (count or 0) do
        if #entries >= MAX_BOOK then break end
        local okI, kind, id = NS.call('GetSpellBookItemInfo', j, 'spell')
        local okN, sname, sub = NS.call('GetSpellBookItemName', j, 'spell')
        if okI then entries[#entries + 1] = { line = name, idx = j, id = id, t = kind, n = okN and sname or nil, sub = okN and sub or nil } end
      end
    end
  end
  return { lines = lines, entries = entries }
end

function C.E01()
  local r, why = bookModern()
  if r and #r.entries > 0 then r.status, r.path = 'pass', 'C_SpellBook skill lines'; return r end
  local r2, why2 = bookOld()
  if r2 and #r2.entries > 0 then r2.status, r2.path, r2.modernWhy = 'fallback', 'GetNumSpellTabs/GetSpellBookItemInfo', why; return r2 end
  return { status = 'fail', modernWhy = why, oldWhy = why2 }
end

---------------------------------------------------------------------------
-- E-02 ranks, E-03 known vs player spell (needs E-01)
---------------------------------------------------------------------------

function C.E02(book)
  local byName, dup = {}, {}
  for _, e in ipairs(book.entries or {}) do
    if e.n then
      byName[e.n] = byName[e.n] or {}
      table.insert(byName[e.n], e.id)
    end
  end
  for name, ids in pairs(byName) do if #ids > 1 then dup[name] = ids end end
  local subs = {}
  for i, e in ipairs(book.entries or {}) do
    if i > 30 then break end
    if type(e.id) == 'number' then
      local ok, s = NS.callIn('C_Spell', 'GetSpellSubtext', e.id)
      subs[#subs + 1] = { id = e.id, n = e.n, bookSub = e.sub, sub = ok and s or ('n/a ' .. tostring(s)) }
    end
  end
  local anyRank = false
  for _, s in ipairs(subs) do if type(s.sub) == 'string' and s.sub:find('%d') then anyRank = true end end
  return { status = #subs > 0 and 'pass' or 'fail', path = 'C_Spell.GetSpellSubtext',
    namesWithSeveralIds = dup, anyRankText = anyRank, subtexts = subs }
end

function C.E03(class)
  if class ~= 'PALADIN' then return { status = 'n/a', why = 'the Paladin ID list runs on a Paladin only' } end
  local out, exists, known = {}, 0, 0
  for _, p in ipairs(C.PALADIN_IDS) do
    local name = NS.spellName(p[1])
    local k = NS.known(p[1])
    if name then exists = exists + 1 end
    if k.ik == true or k.ip == true then known = known + 1 end
    out[#out + 1] = { id = p[1], classic = p[2], name = name, ik = k.ik, ip = k.ip }
  end
  local canAsk = NS.has('C_SpellBook', 'IsSpellKnown') or NS.has('IsSpellKnown') or NS.has('IsPlayerSpell')
  return { status = canAsk and 'pass' or 'fail', path = 'C_SpellBook.IsSpellKnown + IsPlayerSpell',
    idsTheClientKnows = exists, idsThePlayerHas = known, ids = out }
end

---------------------------------------------------------------------------
-- E-04 .. E-06 talents (trait tree)
---------------------------------------------------------------------------

function C.E04(level)
  local ok, configID = NS.callIn('C_ClassTalents', 'GetActiveConfigID')
  local r = { level = level, configID = ok and configID or ('n/a ' .. tostring(configID)) }
  if ok and configID then
    local okI, info = NS.callIn('C_Traits', 'GetConfigInfo', configID)
    if okI and type(info) == 'table' then r.treeIDs = NS.raw(info.treeIDs, 1); r.configType = info.type end
    local okU, un = NS.callIn('C_ClassTalents', 'HasUnspentTalentPoints')
    r.unspent = NS.orNA(okU, un)
  end
  if ok and configID and r.treeIDs then r.status = 'pass'
  elseif ok and NS.num(level) and level < 10 then r.status = 'pass-no-config'    -- no talents before level 10: right
  else r.status = 'fail'; r.why = ok and 'no trait config at level ' .. tostring(level) or 'GetActiveConfigID missing' end
  r.path = 'C_ClassTalents.GetActiveConfigID + C_Traits.GetConfigInfo'
  return r
end

-- reads every node of the first tree: { nodes, perGroup, bought }
local function readTree(configID, treeID)
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  if not okN or type(nodes) ~= 'table' then return nil, 'GetTreeNodes: ' .. tostring(nodes) end
  local list, perGroup, bought = {}, {}, {}
  for i, nodeID in ipairs(nodes) do
    if i > 200 then break end
    local okI, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    if okI and type(n) == 'table' then
      local g = type(n.groupIDs) == 'table' and n.groupIDs[1] or 'none'
      local rp = NS.num(n.ranksPurchased) or 0
      list[#list + 1] = { id = nodeID, rp = rp, ar = n.activeRank, mx = n.maxRanks, g = g, x = n.posX, y = n.posY,
        e = type(n.activeEntry) == 'table' and n.activeEntry.entryID or nil }
      perGroup[g] = (perGroup[g] or 0) + rp
      if rp > 0 then bought[#bought + 1] = list[#list] end
    end
  end
  return { count = #nodes, nodes = list, perGroup = perGroup, bought = bought }
end

function C.E05(e04)
  local configID = NS.num(e04 and e04.configID)
  local treeID = e04 and type(e04.treeIDs) == 'table' and e04.treeIDs[1] or nil
  local r = { path = 'C_Traits.GetTreeNodes + GetNodeInfo (ranksPurchased per groupIDs[1])' }
  -- the group calls Forever's own talent frame uses [inherited]; arguments tried in more than one shape
  if treeID then
    r.groupDisplay = NS.pack(NS.callIn('C_Traits', 'GetGroupDisplayInfoByTreeID', treeID))
    r.treeCurrency = NS.pack(NS.callIn('C_Traits', 'GetTreeCurrencyInfo', configID, treeID, false))
  end
  r.groupCurrency = {}
  -- the old specialization reads, raw (first values only); never C_SpecializationInfo.GetTalentInfo
  r.specInfo = {}
  for i = 1, 3 do r.specInfo[i] = NS.pack(NS.callIn('C_SpecializationInfo', 'GetSpecializationInfo', i)) end
  r.getSpecialization = NS.pack(NS.call('GetSpecialization'))
  if not (configID and treeID) then
    local lvl = NS.num(e04 and e04.level)
    if lvl and lvl < 10 then r.status, r.why = 'n/a', 'level ' .. lvl .. ': no talents before level 10'
    else r.status, r.why = 'fail', 'no config or tree' end
    return r
  end
  local t, why = readTree(configID, treeID)
  if not t then r.status, r.why = 'fail', why; return r end
  r.nodeCount, r.perGroup = t.count, t.perGroup
  for g in pairs(t.perGroup) do
    if g ~= 'none' then
      r.groupCurrency[tostring(g)] = { a = NS.pack(NS.callIn('C_Traits', 'GetGroupCurrencyInfo', configID, g)),
        b = NS.pack(NS.callIn('C_Traits', 'GetGroupCurrencyInfo', g)) }
    end
  end
  r.nodes = t.nodes
  r.bought = t.bought
  local groups = 0
  for g in pairs(t.perGroup) do if g ~= 'none' then groups = groups + 1 end end
  r.status = groups > 0 and 'pass' or 'fallback'
  if groups == 0 then r.why = 'nodes carry no groupIDs; points per group must come from the group calls' end
  return r
end

function C.E06(e04, e05)
  local configID = NS.num(e04 and e04.configID)
  local out = {}
  for i, n in ipairs(e05 and e05.bought or {}) do
    if i > 60 then break end
    local item = { node = n.id, rank = n.rp, group = n.g }
    if n.e and configID then
      local okE, entry = NS.callIn('C_Traits', 'GetEntryInfo', configID, n.e)
      if okE and type(entry) == 'table' and entry.definitionID then
        local okD, def = NS.callIn('C_Traits', 'GetDefinitionInfo', entry.definitionID)
        if okD and type(def) == 'table' then
          item.spell = def.spellID
          item.name = def.spellID and NS.spellName(def.spellID) or def.overrideName
        end
      end
    end
    out[#out + 1] = item
  end
  local withSpell = 0
  for _, x in ipairs(out) do if x.spell then withSpell = withSpell + 1 end end
  local status = (#out == 0) and 'n/a' or (withSpell == #out and 'pass' or (withSpell > 0 and 'fallback' or 'fail'))
  return { status = status, path = 'GetEntryInfo + GetDefinitionInfo', bought = out, withSpell = withSpell }
end

---------------------------------------------------------------------------
-- E-16 which talent group is which spec (D-008): every group and every node's full groupIDs
---------------------------------------------------------------------------
-- E-16 (D-008, D-009): GetGroupDisplayInfoByTreeID gives exactly 3 groups (displayName, orderIndex, skillLineID); a
-- node's groupIDs can also hold groups that are not spec trees. 0.2.1-m2 files showed every node's groupIDs empty
-- [reported, D-009], though points by first group were filled: each node now also saves its groups as a string
-- (gs), their count (gn) and the raw value (graw), so whichever the file keeps can be read.
C.MAX_GROUPS, C.MAX_NODES = 80, 400

function C.E16(e04)
  local configID = NS.num(e04 and e04.configID)
  local treeID = e04 and type(e04.treeIDs) == 'table' and e04.treeIDs[1] or nil
  local r = { path = 'GetGroupDisplayInfoByTreeID + GetTreeNodes / GetNodeInfo (all groupIDs) + GetGroupCurrencyInfo' }
  if not (configID and treeID) then
    local lvl = NS.num(e04 and e04.level)
    if lvl and lvl < 10 then r.status, r.why = 'n/a', 'level ' .. lvl .. ': no talents before level 10'
    else r.status, r.why = 'fail', 'no config or tree' end
    return r
  end
  r.configID, r.treeID = configID, treeID
  local okD, disp = NS.callIn('C_Traits', 'GetGroupDisplayInfoByTreeID', treeID)
  r.groups = {}
  local ids = {}
  if okD and type(disp) == 'table' then
    for i, d in ipairs(disp) do
      if i > C.MAX_GROUPS then r.groupsTruncated = true; break end
      if type(d) == 'table' then
        r.groups[#r.groups + 1] = { id = d.groupID, name = d.displayName or d.name, order = d.orderIndex,
          skill = d.skillLineID, raw = NS.raw(d, 2) }
        if d.groupID ~= nil then ids[#ids + 1] = d.groupID end
      else r.groups[#r.groups + 1] = { raw = NS.raw(d, 1) } end
    end
  else r.groupsWhy = tostring(disp) end
  -- points per group, the way Forever's talent frame reads them [inherited: BiSIntel]: both argument shapes
  r.currencyList = NS.pack(NS.callIn('C_Traits', 'GetGroupCurrencyInfo', configID, ids))
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  r.nodes, r.pointsByAnyGroup, r.pointsByFirstGroup = {}, {}, {}
  r.groupCheck, r.nodeFields = { nodes = 0, withGroups = 0 }, {}
  if not okN or type(nodes) ~= 'table' then r.status, r.why = 'fail', 'GetTreeNodes: ' .. tostring(nodes); return r end
  r.nodeCount = #nodes
  for i, nodeID in ipairs(nodes) do
    if i > C.MAX_NODES then r.nodesTruncated = true; break end
    local okI, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    if okI and type(n) == 'table' then
      local rp = NS.num(n.ranksPurchased) or 0
      -- D-011: 0.2.1 and 0.2.2 files showed the node groups empty on 51 of 51 nodes [reported], while E-05 (which
      -- reads n.groupIDs[1] by index) and ClassIntel's spec read them. So they are read here by index (1, 2, ...)
      -- as E-05 does, which also works if the list is a proxy that pairs and # cannot see, and saved under the
      -- API's own name, groupIDs, as well as a string (gs) and a count (gn).
      local g, gs = C.GroupList(n.groupIDs)
      local nG = #g
      for _, gid in ipairs(g) do r.pointsByAnyGroup[tostring(gid)] = (r.pointsByAnyGroup[tostring(gid)] or 0) + rp end
      local src = n.groupIDs
      if g[1] ~= nil then r.pointsByFirstGroup[tostring(g[1])] = (r.pointsByFirstGroup[tostring(g[1])] or 0) + rp end
      local item = { id = nodeID, rp = rp, mx = n.maxRanks, groupIDs = g, gs = table.concat(gs, ','), gn = nG,
        gtype = type(src), graw = NS.raw(src, 1), x = n.posX, y = n.posY }
      r.groupCheck.nodes = r.groupCheck.nodes + 1
      if nG > 0 then r.groupCheck.withGroups = r.groupCheck.withGroups + 1 end
      -- every field the node has (name and type), for the first 3 nodes with points: shows the API's field names
      if rp > 0 and #r.nodeFields < 3 then
        local f = {}
        for k, v in pairs(n) do f[#f + 1] = tostring(k) .. ':' .. type(v) end
        table.sort(f)
        r.nodeFields[#r.nodeFields + 1] = { id = nodeID, fields = table.concat(f, ' '), raw = NS.raw(n, 2) }
      end
      if rp > 0 and type(n.activeEntry) == 'table' and n.activeEntry.entryID then
        local okE, entry = NS.callIn('C_Traits', 'GetEntryInfo', configID, n.activeEntry.entryID)
        if okE and type(entry) == 'table' and entry.definitionID then
          local okF, def = NS.callIn('C_Traits', 'GetDefinitionInfo', entry.definitionID)
          if okF and type(def) == 'table' then item.spell = def.spellID; item.name = def.spellID and NS.spellName(def.spellID) or def.overrideName end
        end
      end
      r.nodes[#r.nodes + 1] = item
    end
  end
  r.status = (#r.groups > 0 and #r.nodes > 0) and 'pass' or 'fail'
  if r.status == 'fail' then r.why = #r.groups == 0 and 'no groups' or 'no nodes' end
  return r
end

--- A node's group IDs as a list and as strings, read by index first (like E-05's n.groupIDs[1]), then any other
--- keys with pairs (a list that starts at 0 or has holes): { ids }, { 'id' or 'key=id' }.
function C.GroupList(src)
  local g, gs, seen = {}, {}, {}
  if type(src) ~= 'table' and type(src) ~= 'userdata' then return g, gs end
  for i = 1, 64 do
    local ok, v = pcall(function() return src[i] end)
    if not ok or v == nil then break end
    g[#g + 1] = v; gs[#gs + 1] = tostring(v); seen[i] = true
  end
  if type(src) == 'table' then
    local keys = {}
    for k in pairs(src) do if not seen[k] then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b)
      if type(a) == type(b) and (type(a) == 'number' or type(a) == 'string') then return a < b end
      return type(a) < type(b)
    end)
    for _, k in ipairs(keys) do g[#g + 1] = src[k]; gs[#gs + 1] = tostring(k) .. '=' .. tostring(src[k]) end
  end
  return g, gs
end

--- The active talent loadout, for keying stats records (D-011 probe bug c): config ID, the spec group with the
--- most points (its display name and ID) and the points per group. A dual-spec switch changes it.
function C.Loadout()
  local out = { configID = 'none', spec = 'none' }
  local okC, configID = NS.callIn('C_ClassTalents', 'GetActiveConfigID')
  if not (okC and configID) then return out end
  out.configID = configID
  local okI, info = NS.callIn('C_Traits', 'GetConfigInfo', configID)
  local treeID = okI and type(info) == 'table' and type(info.treeIDs) == 'table' and info.treeIDs[1] or nil
  if not treeID then return out end
  local okD, disp = NS.callIn('C_Traits', 'GetGroupDisplayInfoByTreeID', treeID)
  local names, pts, order = {}, {}, {}
  if okD and type(disp) == 'table' then
    for i, d in ipairs(disp) do
      if i > 10 then break end
      if type(d) == 'table' and d.groupID ~= nil then names[d.groupID] = d.displayName or d.name; pts[d.groupID] = 0; order[#order + 1] = d.groupID end
    end
  end
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  for i, nodeID in ipairs(okN and type(nodes) == 'table' and nodes or {}) do
    if i > 500 then break end
    local okG, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    local rp = okG and type(n) == 'table' and NS.num(n.ranksPurchased) or 0
    if rp > 0 then
      for _, gid in ipairs((C.GroupList(n.groupIDs))) do
        if pts[gid] then pts[gid] = pts[gid] + rp; break end
      end
    end
  end
  local best, bestPts, parts = nil, 0, {}
  for _, gid in ipairs(order) do
    parts[#parts + 1] = tostring(pts[gid])
    if pts[gid] > bestPts then best, bestPts = gid, pts[gid] end
  end
  out.points = table.concat(parts, '/')
  if best then out.spec, out.specGroup = tostring(names[best] or best), best end
  return out
end

--- The shapeshift form, stance, aura or presence on (index 0 = none) and its spell (D-011: a Paladin's "form" is
--- an aura).
function C.Form()
  local okF, form = NS.call('GetShapeshiftForm')
  local out = { index = okF and NS.num(form) or 0 }
  if out.index > 0 then
    local ok, icon, active, castable, spellID = NS.call('GetShapeshiftFormInfo', out.index)
    if ok then out.spell = spellID; out.name = spellID and NS.spellName(spellID) or nil; out.icon = icon end
  end
  return out
end

---------------------------------------------------------------------------
-- E-18 the talents that pick ClassIntel's steps (D-014): for each name ClassIntel branches on, is it in the
-- talent tree (node, spell ID), how many ranks are bought, and does IsPlayerSpell agree (a second path)?
---------------------------------------------------------------------------
C.BRANCH_TALENTS = {
  PALADIN = { 'Unsealed Wrath', 'Seal of Command', 'Consecrated Ground' },
  WARRIOR = { 'Improved Slam', 'Improved Berserker Rage', 'Spearing Strike' },
  ROGUE = { 'Mutilate', 'Blood Splatter', 'Flawless Execution', 'Boot Knife', 'Hemorrhage' },
  DRUID = { 'Eclipse', 'Shredding Attacks' },
  MAGE = { 'Arcane Blast', 'Missile Barrage', 'Heating Up', 'Improved Scorch', 'Fingers of Frost', 'Winter\'s Chill' },
  WARLOCK = { 'Nightfall', 'Demonic Brand' },
  HUNTER = { 'Summon Hawk', 'Bestial Wrath', 'Sniper Shot' },     -- talent spells the Hunter steps show once known
  PRIEST = { 'Wand Specialization', 'Mind Flay', 'Shadowform', 'Penance' },   -- the wand extra and talent spells the Priest steps show
  SHAMAN = { 'Maelstrom Weapon', 'Stormstrike', 'Water Shield', 'Riptide' },     -- the Enhancement variant and talent spells
}
C.E18_MAX_NODES = 500

function C.E18(class)
  local want = C.BRANCH_TALENTS[class]
  if not want then return { status = 'n/a', why = 'ClassIntel has no talent steps for this class yet' } end
  local r = { path = 'GetTreeNodes + GetNodeInfo entryIDs + GetEntryInfo + GetDefinitionInfo; IsPlayerSpell', talents = {} }
  local okC, configID = NS.callIn('C_ClassTalents', 'GetActiveConfigID')
  if not (okC and configID) then r.status = 'n/a'; r.why = 'no talent config (below level 10?)'; return r end
  local okI, info = NS.callIn('C_Traits', 'GetConfigInfo', configID)
  local treeID = okI and type(info) == 'table' and type(info.treeIDs) == 'table' and info.treeIDs[1] or nil
  if not treeID then r.status = 'fail'; r.why = 'no talent tree in the config'; return r end
  local wanted = {}
  for _, n in ipairs(want) do wanted[n] = true; r.talents[n] = { inTree = false } end
  local okN, nodes = NS.callIn('C_Traits', 'GetTreeNodes', treeID)
  for i, nodeID in ipairs(okN and type(nodes) == 'table' and nodes or {}) do
    if i > C.E18_MAX_NODES then break end
    local okG, n = NS.callIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    if okG and type(n) == 'table' then
      for _, entryID in ipairs(type(n.entryIDs) == 'table' and n.entryIDs or {}) do
        local okE, entry = NS.callIn('C_Traits', 'GetEntryInfo', configID, entryID)
        local okD, def = false, nil
        if okE and type(entry) == 'table' and entry.definitionID then okD, def = NS.callIn('C_Traits', 'GetDefinitionInfo', entry.definitionID) end
        if okD and type(def) == 'table' then
          local name = def.spellID and NS.spellName(def.spellID) or def.overrideName
          if name and wanted[name] then
            local t = r.talents[name]
            t.inTree, t.node, t.spell = true, nodeID, def.spellID
            t.rank = NS.num(n.ranksPurchased) or 0
            t.maxRank = NS.num(n.maxRanks)
            t.bought = t.rank > 0
            if def.spellID then t.known = NS.known(def.spellID) end
          end
        end
      end
    end
  end
  local found, agree = 0, 0
  for _, n in ipairs(want) do
    local t = r.talents[n]
    if t.inTree then
      found = found + 1
      if t.known == nil or t.known.ip == 'n/a' or (t.known.ip == true) == t.bought then agree = agree + 1 end
    end
  end
  r.found, r.wanted, r.agree = found, #want, agree
  if found == #want and agree == found then r.status = 'pass'
  elseif found > 0 then r.status = 'fallback'; r.why = 'some names not in the tree, or IsPlayerSpell disagrees with the ranks bought'
  else r.status = 'fail'; r.why = 'none of the names is in the talent tree' end
  return r
end

---------------------------------------------------------------------------
-- E-17 base stats (D-009 point 6): for the Talent plan's stat model (point 7). UnitStat gives base, stat, posBuff,
-- negBuff; on Forever the race bonus is in posBuff [reported, D-009]. No name, no GUID.
---------------------------------------------------------------------------
C.STATS = { 'str', 'agi', 'sta', 'int', 'spi' }
C.SCHOOLS = { 'physical', 'holy', 'fire', 'nature', 'frost', 'shadow', 'arcane' }   -- GetSpellCritChance(1..7)

function C.E17()
  local r = { path = 'UnitStat 1-5, UnitArmor, worn items (GetItemStats), UnitHealthMax, UnitPowerMax, GetCritChance, GetSpellCritChance, GetDodgeChance, GetShapeshiftForm' }
  r.stats = {}
  local any = false
  for i, k in ipairs(C.STATS) do
    local ok, base, stat, pos, neg = NS.call('UnitStat', 'player', i)
    if ok and base ~= nil then
      r.stats[k] = { base = NS.plain(base), stat = NS.plain(stat), pos = NS.plain(pos), neg = NS.plain(neg) }; any = true
    else r.stats[k] = 'n/a' end
  end
  -- D-031: Stamina and Intellect from gear apart from the rest (UnitStat's base counts gear), armor, and whether
  -- anything is worn, to fit base health and health per Stamina (and mana per Intellect) by class and level
  r.gear = C.GearStats()
  local okA, aBase, aEff, aArm, aPos, aNeg = NS.call('UnitArmor', 'player')
  if okA and aBase ~= nil then
    r.armor = { base = NS.plain(aBase), effective = NS.plain(aEff), armor = NS.plain(aArm), pos = NS.plain(aPos), neg = NS.plain(aNeg) }
  else r.armor = 'n/a' end
  r.maxHealth = NS.orNA(NS.call('UnitHealthMax', 'player'))
  r.maxMana = NS.orNA(NS.call('UnitPowerMax', 'player', 0))
  r.meleeCrit = NS.orNA(NS.call('GetCritChance'))
  r.spellCrit = {}
  for i, k in ipairs(C.SCHOOLS) do r.spellCrit[k] = NS.orNA(NS.call('GetSpellCritChance', i)) end
  r.dodge = NS.orNA(NS.call('GetDodgeChance'))
  local fm = C.Form()
  r.form, r.formSpell, r.formName = fm.index, fm.spell, fm.name
  r.loadout = C.Loadout()
  r.buffs = C.Buffs()                                  -- D-033: so a fit can strip health, Stamina and world buffs
  r.status = any and 'pass' or 'fail'
  if not any then r.why = 'UnitStat gave nothing' end
  return r
end

--- D-033: the player's helpful auras (name and spell ID, at most 40), each flagged when it is a world buff or one that
--- adds health or Stamina, so a stats fit can strip it. Names are the game's spell names, never a character's.
--- Matched by spell ID where the ID is known, else by the English name (Might of Stormwind is a Forever world buff
--- whose ID is not in our sources: the record keeps whatever ID the game gives, to add it once seen).
C.WORLD_BUFFS = { [22888] = 'Rallying Cry of the Dragonslayer', [15366] = 'Songflower Serenade', [24425] = 'Spirit of Zandalar',
  [16609] = "Warchief's Blessing", [22817] = "Fengus' Ferocity", [22818] = "Mol'dar's Moxie", [22820] = "Slip'kik's Savvy" }
C.WORLD_BUFF_NAMES = { ['Might of Stormwind'] = true }
C.HEALTH_BUFFS = { [1243] = 'Power Word: Fortitude', [1244] = 'Power Word: Fortitude', [1245] = 'Power Word: Fortitude',
  [2791] = 'Power Word: Fortitude', [10937] = 'Power Word: Fortitude', [10938] = 'Power Word: Fortitude',
  [21562] = 'Prayer of Fortitude', [21564] = 'Prayer of Fortitude',
  [1126] = 'Mark of the Wild', [5232] = 'Mark of the Wild', [6756] = 'Mark of the Wild', [5234] = 'Mark of the Wild',
  [8907] = 'Mark of the Wild', [9884] = 'Mark of the Wild', [9885] = 'Mark of the Wild', [21849] = 'Gift of the Wild', [21850] = 'Gift of the Wild',
  [6307] = 'Blood Pact', [7804] = 'Blood Pact', [7805] = 'Blood Pact', [11766] = 'Blood Pact', [11767] = 'Blood Pact',
  [3593] = 'Elixir of Fortitude', [22818] = "Mol'dar's Moxie" }
C.HEALTH_BUFF_NAMES = { ['Power Word: Fortitude'] = true, ['Prayer of Fortitude'] = true, ['Mark of the Wild'] = true,
  ['Gift of the Wild'] = true, ['Blood Pact'] = true, ['Elixir of Fortitude'] = true, ["Mol'dar's Moxie"] = true,
  ['Might of Stormwind'] = true }
C.MAX_BUFFS = 40
function C.Buffs()
  local out = { list = {}, world = 0, health = 0 }
  local function add(name, id)
    name, id = NS.plain(name), NS.plain(id)
    if name == nil then return false end
    local b = { name = type(name) == 'string' and name or 'secret', id = type(id) == 'number' and id or nil }
    b.world = (b.id and C.WORLD_BUFFS[b.id] ~= nil) or C.WORLD_BUFF_NAMES[b.name] == true or nil
    b.health = (b.id and C.HEALTH_BUFFS[b.id] ~= nil) or C.HEALTH_BUFF_NAMES[b.name] == true or nil
    if b.world then out.world = out.world + 1 end
    if b.health then out.health = out.health + 1 end
    out.list[#out.list + 1] = b
    return true
  end
  if NS.has('C_UnitAuras', 'GetAuraDataByIndex') then
    out.path = 'C_UnitAuras.GetAuraDataByIndex'
    for i = 1, C.MAX_BUFFS do
      local ok, a = NS.callIn('C_UnitAuras', 'GetAuraDataByIndex', 'player', i, 'HELPFUL')
      if not ok or type(a) ~= 'table' or not add(a.name, a.spellId) then break end
    end
  elseif type(NS.env.UnitBuff) == 'function' then
    out.path = 'UnitBuff'
    for i = 1, C.MAX_BUFFS do
      local r = { NS.call('UnitBuff', 'player', i) }
      if not r[1] or not add(r[2], r[11]) then break end
    end
  else out.path = 'n/a' end
  out.count = #out.list
  return out
end

--- D-031: Stamina, Intellect and armor summed over the worn items (slots 1-19), how many are worn, and how many
--- were not loaded yet (their stats are then missing from the sums: the record says so). No item names.
C.GEAR_KEYS = { sta = 'ITEM_MOD_STAMINA_SHORT', int = 'ITEM_MOD_INTELLECT_SHORT', armor = 'RESISTANCE0_NAME' }
function C.GearStats()
  local g = { worn = 0, notLoaded = 0, sta = 0, int = 0, armor = 0 }
  for slot = 1, 19 do
    local ok, link = NS.call('GetInventoryItemLink', 'player', slot)
    if ok and link then
      g.worn = g.worn + 1
      local okS, st = NS.callIn('C_Item', 'GetItemStats', link)
      if not (okS and type(st) == 'table' and next(st) ~= nil) then okS, st = NS.call('GetItemStats', link) end
      if okS and type(st) == 'table' and next(st) ~= nil then
        for k, key in pairs(C.GEAR_KEYS) do g[k] = g[k] + (NS.num((st[key])) or 0) end
      else g.notLoaded = g.notLoaded + 1 end
    end
  end
  g.noGear = g.worn == 0
  return g
end

--- The target, for mob level / classification / health (E-17); nil for a player or no target. No name, no GUID.
--- D-012: on Forever the target's max health is a secret value. Every value goes through NS.plain, so a secret is
--- saved as the string 'secret' (t.secret says which fields, and how each was found) and never joined or compared.
function C.Target()
  local okE, exists = NS.call('UnitExists', 'target')
  if not okE or NS.plain(exists) ~= true and NS.plain(exists) ~= 'secret' then return nil end
  local okP, isPlayer = NS.call('UnitIsPlayer', 'target')
  if okP and NS.plain(isPlayer) == true then return nil end
  local t, secret = {}, {}
  -- a call that fails gives nothing (never its error text in a value)
  local function v(field, name)
    local ok, x = NS.call(name, 'target')
    if not ok then return end
    local p, how = NS.plain(x)
    if how then secret[field] = how end
    t[field] = p
  end
  v('level', 'UnitLevel'); v('classification', 'UnitClassification'); v('maxHealth', 'UnitHealthMax')
  v('creatureType', 'UnitCreatureType')
  if okP and NS.plain(isPlayer) == 'secret' then secret.isPlayer = 'secret' end
  if next(secret) then t.secret = secret end
  return t
end

---------------------------------------------------------------------------
-- E-07 future spells, E-08 tooltip, E-09 name and icon
---------------------------------------------------------------------------

-- the level cap: WoW Forever's cap is 60 [user]. The client's own GetMaxPlayerLevel is saved as evidence but not
-- trusted for the cap (a modern client can report a retail cap; M1 fix 2: E-07 still said fail at 60).
C.FOREVER_CAP = 60
function C.MaxLevel() return C.FOREVER_CAP end
function C.ClientMaxLevel()
  local ok, v = NS.call('GetMaxPlayerLevel')
  if ok then return v end
  return 'n/a'
end

function C.E07(book, level)
  local future, levels = 0, {}
  local enum = NS.env.Enum
  local FUTURE = type(enum) == 'table' and type(enum.SpellBookItemType) == 'table' and enum.SpellBookItemType.FutureSpell or 2
  for _, e in ipairs(book.entries or {}) do
    if e.t == FUTURE or e.t == 'FUTURESPELL' then
      future = future + 1
      if #levels < 20 then
        local lvl
        local ok, v = NS.callIn('C_SpellBook', 'GetSpellBookItemLevelLearned', e.idx, book.bank or 0)
        if ok then lvl = v else local ok2, v2 = NS.call('GetSpellLevelLearned', e.id); if ok2 then lvl = v2 end end
        levels[#levels + 1] = { id = e.id, n = e.n, level = lvl }
      end
    end
  end
  local withLevel = 0
  for _, l in ipairs(levels) do if NS.num(l.level) then withLevel = withLevel + 1 end end
  local maxLevel = C.MaxLevel()
  local status, why, path = nil, nil, 'spellbook FutureSpell + GetSpellBookItemLevelLearned / GetSpellLevelLearned'
  if future > 0 then status = withLevel > 0 and 'pass' or 'fallback'
  elseif (book.entries == nil or #book.entries == 0) then status, why = 'fail', 'no spellbook read (E-01)'
  elseif NS.num(level) and level >= maxLevel then status, why = 'n/a', 'level ' .. level .. ' is the cap (' .. maxLevel .. '): nothing left to learn'
  else
    -- Forever lists no future spells [reported, M1 test: levels 1-2, futureCount 0]: "Coming soon" uses our class
    -- table (source label guide, M2) and the trainer's levels when the trainer window was read (E-15)
    status, why, path = 'fallback', 'the spellbook lists no future spells', 'class table (guide), trainer levels (E-15)'
  end
  return { status = status, why = why, maxLevel = maxLevel, clientMaxLevel = C.ClientMaxLevel(), source = status == 'fallback' and future == 0 and 'guide' or nil,
    path = path, futureCount = future, sample = levels }
end

function C.E08(spellID)
  local gt, up = NS.env.GameTooltip, NS.env.UIParent
  if type(gt) ~= 'table' or not spellID then return { status = 'fail', why = 'no GameTooltip or no spell' } end
  local ok = pcall(function() gt:SetOwner(up, 'ANCHOR_NONE'); gt:SetSpellByID(spellID) end)
  local lines, first = nil, nil
  if ok then
    local okN, n = pcall(function() return gt:NumLines() end)
    lines = okN and n or nil
    local fs = NS.env.GameTooltipTextLeft1
    if type(fs) == 'table' then local okT, s = pcall(fs.GetText, fs); first = okT and s or nil end
  end
  pcall(function() gt:Hide() end)
  return { status = (ok and (lines or 0) > 0) and 'pass' or 'fail', path = 'GameTooltip:SetSpellByID', spell = spellID,
    lines = lines, firstLine = first }
end

function C.E09(spellID)
  if not spellID then return { status = 'fail', why = 'no spell' } end
  local ok, info = NS.callIn('C_Spell', 'GetSpellInfo', spellID)
  local okT, tex = NS.callIn('C_Spell', 'GetSpellTexture', spellID)
  local okO, name, _, icon = NS.call('GetSpellInfo', spellID)
  local status = (ok and type(info) == 'table' and info.name) and 'pass' or (okO and name and 'fallback' or 'fail')
  return { status = status, path = 'C_Spell.GetSpellInfo', spell = spellID, info = ok and NS.raw(info, 1) or nil,
    texture = okT and tex or nil, old = okO and { name = name, icon = icon } or nil }
end

---------------------------------------------------------------------------
-- E-10 weapon, E-11 stats
---------------------------------------------------------------------------

-- an item's stats, or nil when the client has not loaded the item yet (an empty table counts as not loaded)
local function itemStats(link)
  local ok, st = NS.callIn('C_Item', 'GetItemStats', link)
  if ok and type(st) == 'table' and next(st) ~= nil then return st, 'C_Item.GetItemStats' end
  ok, st = NS.call('GetItemStats', link)
  if ok and type(st) == 'table' and next(st) ~= nil then return st, 'GetItemStats' end
  return nil
end

function C.E10()
  local slots, waiting = {}, {}
  for _, slot in ipairs({ 16, 17, 18 }) do
    local okI, id = NS.call('GetInventoryItemID', 'player', slot)
    local okL, link = NS.call('GetInventoryItemLink', 'player', slot)
    local s = { slot = slot, item = okI and id or nil }
    if okL and link then
      local st, how = itemStats(link)
      if st then
        s.stats, s.statsPath = NS.raw(st, 1), how
        s.dps = st.ITEM_MOD_DAMAGE_PER_SECOND_SHORT
      elseif s.item then
        s.notLoaded = true
        waiting[#waiting + 1] = s.item
        NS.callIn('C_Item', 'RequestLoadItemDataByID', s.item)   -- asks the client to load the item's data (read only)
      end
    end
    slots[#slots + 1] = s
  end
  local okD, minD, maxD = NS.call('UnitDamage', 'player')
  local okA, speed = NS.call('UnitAttackSpeed', 'player')
  local est
  if okD and okA and NS.num(minD) and NS.num(maxD) and NS.num(speed) and speed > 0 then est = ((minD + maxD) / 2) / speed end
  local main = slots[1]
  local status, path
  if main.dps then status, path = 'pass', main.statsPath .. ' ITEM_MOD_DAMAGE_PER_SECOND_SHORT'
  elseif est then status, path = 'fallback', 'UnitDamage / UnitAttackSpeed (estimate)'
  elseif main.item then status = 'fail'
  else status = 'n/a' end
  return { status = status, path = path, slots = slots, waitingFor = #waiting > 0 and waiting or nil,
    unitDamage = okD and { minD, maxD } or nil, speed = okA and speed or nil, unitDps = est }
end

function C.E11()
  local stats, any = {}, false
  for i = 1, 5 do
    local ok, base, stat, pos, neg = NS.call('UnitStat', 'player', i)
    stats[i] = ok and { base = base, stat = stat, pos = pos, neg = neg } or 'n/a'
    if ok and stat then any = true end
  end
  return { status = any and 'pass' or 'fail', path = 'UnitStat 1..5 (Strength, Agility, Stamina, Intellect, Spirit)', stats = stats }
end

---------------------------------------------------------------------------
-- E-15 the trainer window: services, name, service type, icon ID, level required, spell ID, rank text, raw values
-- Approach informed by GoldIntel Platform/Evidence.lua Ev.ReadTrainer (MIT, same author): the filter is read, never
-- changed (with "unavailable" off, spells for later levels are hidden). Nothing is bought.
---------------------------------------------------------------------------

-- Every row is stored (0.1.2-m1 stopped at 80 and dropped headers: the Rogue's trainer listed 95 and 89, D-006).
-- C.MAX_SERVICES only guards against a broken count; reaching it is said (`truncated`), never silent.
C.MAX_SERVICES = 1000
C.FILTERS = { 'available', 'unavailable', 'used' }

-- a filter as read: on = true / false, raw = what the call returned ('nil' when it returned nothing, 'n/a' when it
-- failed). Read at every E-15 read, so a tick changed during the visit is seen at the next read (D-006 bug 2).
local function readFilters()
  local out = {}
  for _, f in ipairs(C.FILTERS) do
    local ok, v = NS.call('GetTrainerServiceTypeFilter', f)
    if not ok then out[f] = { on = 'n/a', raw = 'n/a' }
    else out[f] = { on = (v == true or v == 1), raw = v == nil and 'nil' or v } end
  end
  return out
end
C.ReadTrainerFilters = readFilters

--- E-15. trigger: what caused this read ('trainer', 'TRAINER_UPDATE', 'command', ...).
--- GetTrainerServiceInfo returns, as observed on 1.60.1 (D-005): 1st name, 2nd service type (available /
--- unavailable / used / header), 3rd icon file ID; every return is kept in `raw` too. Rank text: C_Spell.GetSpellSubtext
--- of the row's spell ID (the trainer gives none, D-005).
function C.E15(trigger)
  if not NS.has('GetNumTrainerServices') then return { status = 'fail', why = 'GetNumTrainerServices missing' } end
  local ok, n = NS.call('GetNumTrainerServices')
  if not ok then return { status = 'fail', why = 'GetNumTrainerServices: ' .. tostring(n) } end
  n = NS.num(n) or 0
  local okT, t = NS.call('GetTime')
  -- D-042 (E-26): which trainer this is (a pet trainer's rows cost training points, in the cost's 2nd value)
  local okTT, ttype = NS.callIn('C_Trainer', 'GetTrainerType')
  local enumT = type(NS.env.Enum) == 'table' and type(NS.env.Enum.TrainerType) == 'table' and NS.env.Enum.TrainerType or nil
  local trainerType = okTT and NS.plain(ttype) or 'missing'
  local isPet = enumT and enumT.Pet ~= nil and ttype == enumT.Pet or nil
  local r = { path = 'GetNumTrainerServices + GetTrainerServiceInfo + GetTrainerServiceLevelReq', count = n,
    trainerType = trainerType, petTrainer = isPet,
    filter = readFilters(), read = { trigger = trigger or 'run', at = okT and t or nil },
    hasLevelReq = NS.has('GetTrainerServiceLevelReq'), hasTooltipInfo = NS.has('C_TooltipInfo', 'GetTrainerService') }
  if n == 0 then r.status, r.why = 'n/a', 'no trainer window open (or it lists nothing)'; return r end
  local services, withLevel, types, headers, errors = {}, 0, {}, 0, 0
  local last = math.min(n, C.MAX_SERVICES)
  for i = 1, last do
    local packed = NS.pack(NS.call('GetTrainerServiceInfo', i))
    local svc = { i = i }
    if not packed.ok then
      svc.error = tostring(packed[1]); errors = errors + 1
    else
      svc.raw = {}
      for k = 1, 6 do svc.raw[k] = packed[k] == nil and 'nil' or packed[k] end
      svc.name = packed[1] ~= 'nil' and packed[1] or nil
      svc.type = packed[2] ~= 'nil' and packed[2] or nil
      svc.icon = packed[3] ~= 'nil' and packed[3] or nil
      svc.header = (svc.type == 'header' or svc.icon == 'header') or nil
      if svc.header then
        headers = headers + 1
      else
        local okL, lvl = NS.call('GetTrainerServiceLevelReq', i)
        svc.level = okL and NS.num(lvl) or nil
        local okC, money, points, prof = NS.call('GetTrainerServiceCost', i)   -- D-042: TP cost on a pet trainer
        if okC then svc.cost = { NS.num(money), NS.num(points), NS.num(prof) } end
        if r.hasTooltipInfo then
          local okTip, data = NS.callIn('C_TooltipInfo', 'GetTrainerService', i)
          if okTip and type(data) == 'table' then svc.id = data.id; svc.tipType = data.type end
        end
        if type(svc.id) == 'number' then
          local okR, rank = NS.callIn('C_Spell', 'GetSpellSubtext', svc.id)
          if okR and type(rank) == 'string' and rank ~= '' then svc.rank = rank else svc.rank = 'no rank' end
        end
        if svc.level then withLevel = withLevel + 1 end
      end
      types[tostring(svc.type)] = (types[tostring(svc.type)] or 0) + 1
    end
    services[#services + 1] = svc
  end
  r.services, r.stored, r.withLevel, r.types, r.headers, r.errors = services, #services, withLevel, types, headers, errors
  r.complete = (#services == n)
  if n > C.MAX_SERVICES then r.truncated = n - C.MAX_SERVICES end
  if withLevel > 0 then r.status = 'pass'
  elseif #services > headers then r.status, r.why = 'fallback', 'services listed but no level required'
  else r.status, r.why = 'fail', 'no service could be read' end
  return r
end

---------------------------------------------------------------------------
-- E-13 BiSIntel (names only, nothing called), discovery
---------------------------------------------------------------------------

function C.E13()
  local ok, loaded = NS.callIn('C_AddOns', 'IsAddOnLoaded', 'BiSIntel')
  if not ok then ok, loaded = NS.call('IsAddOnLoaded', 'BiSIntel') end
  local g = NS.env.BiSIntel
  local names
  if type(g) == 'table' then
    names = {}
    for k, v in pairs(g) do if type(k) == 'string' and type(v) == 'function' then names[#names + 1] = k end end
    table.sort(names)
  end
  return { status = 'pass', path = 'C_AddOns.IsAddOnLoaded + type(BiSIntel)', loaded = NS.orNA(ok, loaded),
    globalType = type(g), hasAPI = type(g) == 'table' and type(g.API) == 'table', functionNames = names }
end

--- D-033 (E-25): GetBuildInfo -> version, build, date, interface. 1.60.2 PTR: interface 16002 expected.
function C.Build()
  local ok, version, build, date, toc = NS.call('GetBuildInfo')
  if not ok then return { status = 'n/a', why = 'no GetBuildInfo' } end
  local t = NS.num(toc)
  local r = { status = 'pass', version = NS.plain(version), build = NS.plain(build), date = NS.plain(date), interface = t,
  }
  if t ~= nil then r.ptr = t >= 16002 end              -- live 16001 gives false; no interface gives nil
  return r
end

--- D-045 (E-26): the pet's own spellbook when a pet is out (a Warlock demon or a Hunter pet): family, level, and each
--- spell's name and rank text, so ClassIntel can confirm how a demon's later ranks are learned on Forever. Tries
--- GetSpellBookItemName(i, 'pet') and then C_SpellBook with the pet bank; records which path worked. No names of the
--- pet itself (a player-given name), no GUIDs.
function C.PetBook()
  local okH, has, count = NS.call('HasPetSpells')
  if not okH then return { status = 'n/a', why = 'no HasPetSpells' } end
  local n = NS.num(count)
  if not has or not n or n < 1 then return { status = 'n/a', why = 'no pet out (or no pet spells)' } end
  local okF, fam, famID = NS.call('UnitCreatureFamily', 'pet')
  local r = { status = 'pass', count = n, family = okF and NS.plain(fam) or 'n/a', familyID = okF and NS.num(famID) or nil,
    petLevel = NS.num(select(2, NS.call('UnitLevel', 'pet'))), spells = {} }
  -- D-042 (E-26 for Hunter pets): training points, and the pet bar's 10 slots (name, spell ID, autocast)
  local okT, tp, used = NS.callIn('C_PetInfo', 'GetPetTrainingPoints')
  r.tpPath = 'C_PetInfo.GetPetTrainingPoints'
  if not okT or tp == nil then okT, tp, used = NS.call('GetPetTrainingPoints'); r.tpPath = 'GetPetTrainingPoints' end
  if okT and tp ~= nil then r.tp, r.tpUsed = NS.num(tp), NS.num(used) else r.tpPath = 'missing' end
  r.actions = {}
  for i = 1, 10 do
    local okA, name, _, isToken, isActive, autoAllowed, autoOn, spellID = NS.call('GetPetActionInfo', i)
    if okA and name then
      r.actions[#r.actions + 1] = { slot = i, n = NS.plain(name), id = NS.num(spellID), token = isToken and true or nil,
        autoAllowed = autoAllowed and true or nil, autoOn = autoOn and true or nil }
    end
  end
  local bank = type(NS.env.Enum) == 'table' and type(NS.env.Enum.SpellBookSpellBank) == 'table' and NS.env.Enum.SpellBookSpellBank.Pet
  for i = 1, math.min(n, 40) do
    local ok, name, sub = NS.call('GetSpellBookItemName', i, 'pet')
    local path = 'GetSpellBookItemName'
    if not ok or not name then
      ok, name, sub = NS.callIn('C_SpellBook', 'GetSpellBookItemName', i, bank)
      path = 'C_SpellBook.GetSpellBookItemName'
    end
    if ok and name then
      r.path = r.path or path
      local okI, info = NS.callIn('C_SpellBook', 'GetSpellBookItemInfo', i, bank)
      local id = okI and type(info) == 'table' and NS.num(info.spellID) or nil
      r.spells[#r.spells + 1] = { n = NS.plain(name), sub = NS.plain(sub), id = id }
    end
  end
  if #r.spells == 0 then r.status = 'fail'; r.why = 'pet spells counted but none could be read' end
  return r
end

--- D-047 (E-27): what ClassIntel could read about the player's weapons, before any Weapons section is built.
--- Per slot (16 main hand, 17 off hand, 18 ranged): item ID, class and subclass IDs, the subclass text and equip
--- location (GetItemInfoInstant), DPS (GetItemStats); per hand speed (UnitAttackSpeed, UnitRangedDamage); the poison
--- or imbue state (GetWeaponEnchantInfo); dual wield (CanDualWield, IsPlayerSpell 674); the skill list (name, rank,
--- max: GetNumSkillLines / GetSkillLineInfo). Each part records the path that worked or "missing" (fail loud: a
--- missing call is recorded, never guessed). No item links, names of the player or GUIDs are saved.
C.DUAL_WIELD_ID = 674
local function flag(v)          -- true / false, or 'secret' (never a secret read as true)
  local p = NS.plain(v)
  if p == 'secret' then return 'secret' end
  return p and true or false
end
function C.Weapons()
  local r = { status = 'pass', slots = {}, paths = {} }
  for _, slot in ipairs({ 16, 17, 18 }) do
    local s = { slot = slot }
    local okI, id = NS.call('GetInventoryItemID', 'player', slot)
    s.item = okI and NS.num(id) or nil
    if s.item then
      local ok, _, _, sub, loc, _, cls, subID = NS.callIn('C_Item', 'GetItemInfoInstant', s.item)
      local path = 'C_Item.GetItemInfoInstant'
      if not ok or cls == nil then ok, _, _, sub, loc, _, cls, subID = NS.call('GetItemInfoInstant', s.item); path = 'GetItemInfoInstant' end
      if ok and cls ~= nil then
        s.classID, s.subclassID, s.subText, s.equipLoc = NS.num(cls), NS.num(subID), NS.plain(sub), NS.plain(loc)
        r.paths.info = r.paths.info or path
      else s.info = 'missing' end
      local okL, link = NS.call('GetInventoryItemLink', 'player', slot)
      if okL and link then
        local st, how = itemStats(link)
        if st then s.dps = NS.num(st.ITEM_MOD_DAMAGE_PER_SECOND_SHORT); r.paths.dps = r.paths.dps or how
        else s.notLoaded = true end
      end
    end
    r.slots[#r.slots + 1] = s
  end
  local okA, mh, oh = NS.call('UnitAttackSpeed', 'player')
  if okA then r.speed = { main = NS.num(mh), off = NS.num(oh) }; r.paths.speed = 'UnitAttackSpeed' else r.paths.speed = 'missing' end
  local okR, rs = NS.call('UnitRangedDamage', 'player')
  if okR then r.rangedSpeed = NS.num(rs) end
  local okE, hasM, expM, chM, idM, hasO, expO, chO, idO = NS.call('GetWeaponEnchantInfo')
  if okE then
    r.enchant = { main = flag(hasM), mainCharges = NS.num(chM), mainID = NS.num(idM), mainLeft = NS.num(expM),
      off = flag(hasO), offCharges = NS.num(chO), offID = NS.num(idO), offLeft = NS.num(expO) }
    r.paths.enchant = 'GetWeaponEnchantInfo'
  else r.paths.enchant = 'missing' end
  local okD, can = NS.call('CanDualWield')
  if okD then r.canDualWield = flag(can) else r.canDualWield = 'missing' end
  local okP, known = NS.call('IsPlayerSpell', C.DUAL_WIELD_ID)
  if okP then r.dualWieldSpell = flag(known) else r.dualWieldSpell = 'missing' end
  local okN, n = NS.call('GetNumSkillLines')
  n = okN and NS.num(n) or nil
  if n then
    r.skills, r.paths.skills = {}, 'GetSkillLineInfo'
    for i = 1, math.min(n, 80) do
      local ok, name, header, _, rank, _, _, max = NS.call('GetSkillLineInfo', i)
      if ok and name then r.skills[#r.skills + 1] = { n = NS.plain(name), header = flag(header) == true or nil, rank = NS.num(rank), max = NS.num(max) } end
    end
    if #r.skills == 0 then r.paths.skills = 'GetSkillLineInfo (no rows)' end
  else r.paths.skills = 'missing' end
  if r.paths.info == nil and (r.slots[1].item or r.slots[2].item or r.slots[3].item) then r.status = 'fail'; r.why = 'weapons worn but no item info read'
  elseif not (r.slots[1].item or r.slots[2].item or r.slots[3].item) then r.status = 'n/a'; r.why = 'no weapon worn' end
  return r
end

--- D-048 (E-28): can an add-on read and make macros on Forever, and how many slots are free? Read only: which
--- macro calls exist, the counts (GetNumMacros: account, character) and the limits (MAX_ACCOUNT_MACROS,
--- MAX_CHARACTER_MACROS). Never reads a macro's text. The write test is R.MacroTest (/cicheck macro).
C.MACRO_CALLS = { 'GetNumMacros', 'CreateMacro', 'PickupMacro', 'GetMacroInfo', 'GetMacroIndexByName', 'DeleteMacro', 'EditMacro', 'ClearCursor' }
function C.Macros()
  local r = { status = 'pass', calls = {} }
  for _, n in ipairs(C.MACRO_CALLS) do r.calls[n] = type(NS.env[n]) == 'function' end
  local ok, acc, char = NS.call('GetNumMacros')
  if ok then r.account, r.character = NS.num(acc), NS.num(char) else r.status = 'fail'; r.why = 'no GetNumMacros' end
  r.maxAccount, r.maxCharacter = NS.num(NS.env.MAX_ACCOUNT_MACROS), NS.num(NS.env.MAX_CHARACTER_MACROS)
  if r.maxCharacter and r.character then r.freeCharacter = r.maxCharacter - r.character end
  if r.maxAccount and r.account then r.freeAccount = r.maxAccount - r.account end
  return r
end

function C.Discover()
  local out = { namespaces = {}, globals = {} }
  for _, ns in ipairs(C.NAMESPACES) do out.namespaces[ns] = NS.functionNames(ns) or 'missing' end
  for _, g in ipairs(C.GLOBALS) do out.globals[g] = type(NS.env[g]) end
  return out
end
