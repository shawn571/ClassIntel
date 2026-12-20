local ADDON, CI = ...
-- ClassIntel / Platform / Game.lua                                                         (M2)
--
-- PURPOSE
--   The game reads ClassIntel uses, each with the call the M1 probe proved on 1.60.1 first (Evidence_Plan):
--     G.Book(classLoc)        the class abilities in the spellbook                     (E-01 pass: C_SpellBook skill lines)
--     G.SpellInfo(id)         name and icon                                            (E-09 pass: C_Spell.GetSpellInfo)
--     G.Subtext(id)           the rank text ('Rank 2'), or nil                         (E-02 / E-15: C_Spell.GetSpellSubtext)
--     G.Known(id)             does the player have this spell ID                       (E-03: C_SpellBook.IsSpellKnown)
--     G.TalentGroups()        points per talent group, with the group names            (E-04 / E-05 pass)
--     G.Trainer()             the rows of the open trainer window                      (E-15 pass, D-006)
--     G.SpellTooltip(owner, id, lines)  the game's spell tooltip plus our lines        (E-08 pass: SetSpellByID)
--   Every call is under pcall (P.Call / P.CallIn); a missing call gives nil, never an error.
--
-- RULES
--   * Display only (NFR-01): reads only. Never C_SpecializationInfo.GetTalentInfo (errors and taints on 1.60.1).
--   * The trainer filters are never set and nothing is bought.

CI = CI or {}
local P = CI.Platform
assert(P, 'load order: Platform/Platform.lua before Platform/Game.lua')

local G = {}
P.Game = G
G.MAX_BOOK = 400
G.MAX_TRAINER = 1000

local function env() return P.env end

---------------------------------------------------------------------------
-- the spellbook
---------------------------------------------------------------------------

local function spellType()
  local e = env().Enum
  return type(e) == 'table' and type(e.SpellBookItemType) == 'table' and e.SpellBookItemType.Spell or 1
end

-- modern book (E-01 path): { lines = { { name, entries } } } or nil
local function modernLines()
  local n = P.CallIn('C_SpellBook', 'GetNumSpellBookSkillLines')
  if type(n) ~= 'number' then return nil end
  local e = env().Enum
  local bank = type(e) == 'table' and type(e.SpellBookSpellBank) == 'table' and e.SpellBookSpellBank.Player or 0
  local want, lines, total = spellType(), {}, 0
  for i = 1, n do
    local li = P.CallIn('C_SpellBook', 'GetSpellBookSkillLineInfo', i)
    if type(li) == 'table' then
      local line = { name = li.name, entries = {} }
      local off = tonumber(li.itemIndexOffset) or 0
      for j = off + 1, off + (tonumber(li.numSpellBookItems) or 0) do
        if total >= G.MAX_BOOK then break end
        local it = P.CallIn('C_SpellBook', 'GetSpellBookItemInfo', j, bank)
        if type(it) == 'table' and it.itemType == want and type(it.spellID or it.actionID) == 'number' then
          total = total + 1
          line.entries[#line.entries + 1] = { id = it.spellID or it.actionID, name = it.name, sub = it.subName,
            passive = it.isPassive == true, icon = it.iconID }
        end
      end
      lines[#lines + 1] = line
    end
  end
  return lines
end

-- old book (fallback): GetNumSpellTabs / GetSpellBookItemInfo(i, 'spell')
local function oldLines()
  local n = P.Call('GetNumSpellTabs')
  if type(n) ~= 'number' then return nil end
  local lines = {}
  for tab = 1, n do
    local name, _, off, count = P.Call('GetSpellTabInfo', tab)
    local line = { name = name, entries = {} }
    for j = (tonumber(off) or 0) + 1, (tonumber(off) or 0) + (tonumber(count) or 0) do
      local kind, id = P.Call('GetSpellBookItemInfo', j, 'spell')
      if kind == 'SPELL' and type(id) == 'number' then
        local sname, sub = P.Call('GetSpellBookItemName', j, 'spell')
        local passive = P.Call('IsPassiveSpell', j, 'spell')
        line.entries[#line.entries + 1] = { id = id, name = sname, sub = sub, passive = passive == true or passive == 1 }
      end
    end
    lines[#lines + 1] = line
  end
  return lines
end

--- The class abilities: the skill line named like the class (UnitClass's first return); when no line has that
--- name, every line but the first (the first is General). Returns list, path, or nil, why.
--- Each: { id, name, sub, passive, icon }
function G.Book(classLoc)
  local lines, path = modernLines(), 'C_SpellBook skill lines'
  if not lines or #lines == 0 then lines, path = oldLines(), 'GetNumSpellTabs' end
  if not lines or #lines == 0 then return nil, 'the spellbook could not be read' end
  local pick = {}
  for _, l in ipairs(lines) do if classLoc and l.name == classLoc then pick[#pick + 1] = l end end
  if #pick == 0 then
    for i, l in ipairs(lines) do if i > 1 then pick[#pick + 1] = l end end
    path = path .. ' (no line named ' .. tostring(classLoc) .. ': all but the first)'
  end
  local out = {}
  for _, l in ipairs(pick) do for _, e in ipairs(l.entries) do out[#out + 1] = e end end
  return out, path
end

--- { name, icon } or nil.
function G.SpellInfo(id)
  if type(id) ~= 'number' then return nil end
  local t = P.CallIn('C_Spell', 'GetSpellInfo', id)
  if type(t) == 'table' and t.name then return { name = t.name, icon = t.iconID or t.originalIconID } end
  local name, _, icon = P.Call('GetSpellInfo', id)
  if name then return { name = name, icon = icon } end
  return nil
end

function G.Subtext(id)
  if type(id) ~= 'number' then return nil end
  local s = P.CallIn('C_Spell', 'GetSpellSubtext', id)
  if type(s) == 'string' and s ~= '' then return s end
  return nil
end

--- true / false, or nil when the client can't be asked.
--- Is another add-on loaded (C_AddOns.IsAddOnLoaded, then the old global)?
function G.AddonLoaded(name)
  local v = P.CallIn('C_AddOns', 'IsAddOnLoaded', name)
  if v == nil then v = P.Call('IsAddOnLoaded', name) end
  return v == true or v == 1
end

--- Opens BiSIntel's window by its own slash command handler (D-002 Q-03; BiSIntel has no documented interface yet,
--- Q-02b). Only on the player's click. True when the handler was there and ran.
function G.OpenBiSIntel()
  local list = P.env.SlashCmdList
  local fn = type(list) == 'table' and list.BISINTEL or nil
  if type(fn) ~= 'function' then return false end
  return (pcall(fn, ''))
end

G.RANGED_SLOT = 18
G.WAND_CLASS, G.WAND_SUBCLASS = 2, 19        -- weapon, wand (item class and subclass IDs; E-22 proves them on Forever)

--- D-022: is a wand in the ranged slot? true / false, or nil when the client can't tell (the item's data not loaded,
--- or a call missing). Reads only; never equips anything.
function G.HasWand()
  if type(P.env.GetInventoryItemID) ~= 'function' then return nil end
  local id = P.Call('GetInventoryItemID', 'player', G.RANGED_SLOT)
  if id == nil then return false end
  local _, _, _, _, _, classID, subID = P.CallIn('C_Item', 'GetItemInfoInstant', id)
  if classID == nil then _, _, _, _, _, classID, subID = P.Call('GetItemInfoInstant', id) end
  if classID == nil then return nil end
  return classID == G.WAND_CLASS and subID == G.WAND_SUBCLASS
end

--- A spell's icon from the game, or nil.
function G.SpellIcon(id)
  if type(id) ~= 'number' then return nil end
  local t = P.CallIn('C_Spell', 'GetSpellTexture', id)
  if type(t) == 'number' or type(t) == 'string' then return t end
  return nil
end

function G.Known(id)
  if type(id) ~= 'number' then return nil end
  local k = P.CallIn('C_SpellBook', 'IsSpellKnown', id)
  if k == nil then k = P.Call('IsSpellKnown', id) end
  if k == true then return true end
  local p = P.Call('IsPlayerSpell', id)
  if p == true then return true end
  if k == false or p == false then return false end
  return nil
end

---------------------------------------------------------------------------
-- talents: one trait tree split into groups (Forever, [inherited] BiSIntel; E-04 / E-05 pass)
---------------------------------------------------------------------------

--- { state = 'ok' | 'none' | 'unreadable', groups = { { id, skill, order } }, nodes = { { rp, groups, talent } },
---   total, why }
--- groups: only what GetGroupDisplayInfoByTreeID lists: on Forever exactly the three spec trees, each with
--- groupID, displayName, orderIndex and skillLineID [reported: the user's E-16 runs 9-12, D-009]. A node keeps
--- all its groupIDs (one of them is its spec tree; the others are not trees and are ignored by Core/Kit.lua).
--- talent: the bought talent's English name (E-06 path), for the key-talent tags. 'none': no talent config
--- (below level 10, E-04).
function G.TalentGroups()
  local configID = P.CallIn('C_ClassTalents', 'GetActiveConfigID')
  if configID == nil then
    if type(env().C_ClassTalents) ~= 'table' then return { state = 'unreadable', why = 'no C_ClassTalents' } end
    return { state = 'none' }
  end
  local info = P.CallIn('C_Traits', 'GetConfigInfo', configID)
  local treeID = type(info) == 'table' and type(info.treeIDs) == 'table' and info.treeIDs[1] or nil
  if not treeID then return { state = 'unreadable', why = 'no talent tree in the config' } end
  local groups = {}
  local disp = P.CallIn('C_Traits', 'GetGroupDisplayInfoByTreeID', treeID)
  if type(disp) == 'table' then
    for i, d in ipairs(disp) do
      if i > 10 then break end
      if type(d) == 'table' and d.groupID ~= nil then
        local nm = d.displayName or d.name
        groups[#groups + 1] = { id = d.groupID, skill = tonumber(d.skillLineID), order = tonumber(d.orderIndex) or i,
          name = type(nm) == 'string' and nm ~= '' and nm or nil }
      end
    end
  end
  table.sort(groups, function(a, b) return a.order < b.order end)
  local list = P.CallIn('C_Traits', 'GetTreeNodes', treeID)
  if type(list) ~= 'table' then return { state = 'unreadable', why = 'GetTreeNodes gave nothing' } end
  local nodes, total = {}, 0
  for i, nodeID in ipairs(list) do
    if i > 500 then break end
    local n = P.CallIn('C_Traits', 'GetNodeInfo', configID, nodeID)
    local rp = type(n) == 'table' and tonumber(n.ranksPurchased) or 0
    if rp > 0 then
      local g = {}
      for _, gid in ipairs(type(n.groupIDs) == 'table' and n.groupIDs or {}) do g[#g + 1] = gid end
      local talent
      local entryID = type(n.activeEntry) == 'table' and n.activeEntry.entryID or nil
      local entry = entryID and P.CallIn('C_Traits', 'GetEntryInfo', configID, entryID)
      local def = type(entry) == 'table' and entry.definitionID and P.CallIn('C_Traits', 'GetDefinitionInfo', entry.definitionID)
      if type(def) == 'table' then
        local sp = def.spellID and G.SpellInfo(def.spellID)
        talent = sp and sp.name or def.overrideName
      end
      nodes[#nodes + 1] = { id = nodeID, rp = rp, groups = g, talent = talent }
      total = total + rp
    end
  end
  return { state = 'ok', groups = groups, nodes = nodes, total = total }
end

---------------------------------------------------------------------------
-- the trainer window (E-15, D-006): read only
---------------------------------------------------------------------------

--- The open trainer's rows, or nil, why. Each: { spell, name, type, level }. Header rows are left out.
--- `tradeskill` is true when the client says it is a profession trainer.
function G.Trainer()
  local n = P.Call('GetNumTrainerServices')
  if type(n) ~= 'number' then return nil, 'no trainer calls' end
  local trade = P.Call('IsTradeskillTrainer')
  local rows = {}
  for i = 1, math.min(n, G.MAX_TRAINER) do
    local name, kind, icon = P.Call('GetTrainerServiceInfo', i)   -- the 3rd value is an icon ID (D-005)
    if name and kind ~= 'header' then
      local level = tonumber(P.Call('GetTrainerServiceLevelReq', i))
      local spell
      local tip = P.CallIn('C_TooltipInfo', 'GetTrainerService', i)
      if type(tip) == 'table' then spell = tip.id end
      rows[#rows + 1] = { spell = type(spell) == 'number' and spell or nil, name = name, type = kind, level = level,
        icon = (type(icon) == 'number' or type(icon) == 'string') and icon or nil }
    end
  end
  return { rows = rows, count = n, tradeskill = trade == true or trade == 1 }
end

---------------------------------------------------------------------------
-- the spell tooltip (E-08)
---------------------------------------------------------------------------

--- The game's tooltip for a spell, then our lines ({ text, r, g, b }) under it. Falls back to our lines only.
function G.SpellTooltip(owner, id, lines)
  local tt = env().GameTooltip
  if type(tt) ~= 'table' or not owner then return false end
  local ok = pcall(function()
    tt:SetOwner(owner, 'ANCHOR_CURSOR')
    if tt.ClearLines then tt:ClearLines() end
    local shown = false
    if type(id) == 'number' and type(tt.SetSpellByID) == 'function' then shown = pcall(tt.SetSpellByID, tt, id) end
    for i, l in ipairs(lines or {}) do
      if i == 1 and not shown then tt:AddLine(l.text, 1, 1, 1) else tt:AddLine(l.text, l.r or 0.85, l.g or 0.85, l.b or 0.87, true) end
    end
    tt:Show()
  end)
  return ok
end

--- A value the client hides (Forever's secret values, D-011: enemy health) reads as nil here.
local function open(v)
  local e = P.env
  if type(e.issecretvalue) == 'function' and e.issecretvalue(v) then return nil end
  return v
end

--- Where the player is, for the situation auto-pick (D-020; E-21 proves the calls on Forever). Never reads health.
--- -> { inInstance = bool, instanceType = string|nil, inGroup = bool, playerLevel = n|nil,
---      target = nil | { level = n|nil (-1 for a skull), classification = string|nil, player = bool } }
function G.Whereabouts()
  local inInstance, kind = P.Call('IsInInstance')
  local out = { inInstance = open(inInstance) == true or open(inInstance) == 1, instanceType = open(kind),
    inGroup = open(P.Call('IsInGroup')) == true, playerLevel = tonumber(open(P.Call('UnitLevel', 'player'))) }
  if open(P.Call('UnitExists', 'target')) then
    out.target = { level = tonumber(open(P.Call('UnitLevel', 'target'))),
      classification = open(P.Call('UnitClassification', 'target')),
      player = open(P.Call('UnitIsPlayer', 'target')) == true }
  end
  return out
end
