local ADDON, CI = ...
-- ClassIntel / UI / Table.lua   (M1)
-- COPIED from EmpireIntel EmpireIntel/UI/Table.lua at commit cfaa3eb (shawn571/EmpireIntel, MIT, same author;
-- THIRD_PARTY.md). Changes: the namespace (EI -> CI) and the media path only. EI-E-nn tags are EmpireIntel's evidence.
--
-- PURPOSE
--   The sortable table of the Characters, Professions and Legacy tabs, in the shared Intel style (UI/Theme.lua):
--   a header row (click a column to sort; ^ / v shows the order), pooled rows of T.ROW_H with short cells, bars,
--   icons, group rows (a realm with its type badge, a profession), the mouse wheel to scroll, a tooltip on hover
--   and a menu on right-click. Frames only through Platform/UI; no Blizzard template.
--
--   Tb.Create(parent, spec) -> tbl          spec = { cols = { { key, title, w, kind, align, sort } }, onSort(key),
--                                            onMenu(row) -> { { text, act, danger } }, onAct(act, row), onClick(row) }
--   Tb.SetData(tbl, list, sort)              list = { { kind = 'realm' | 'group', text, badge } | { kind = 'char', row } }
--   Column kinds: 'text' (row.cells[key]), 'name' (class colour, faction or race icon), 'level' (text and XP bar),
--   'rested' (bar to the cap, % and time), 'profs' (icon and skill, two primaries), 'bar' (row.frac and text).

CI = CI or {}
local P = CI.Platform
local UI = P.UI
local T = CI.Theme

local Tb = {}
CI.Table = Tb

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end
local function text(parent, size, color, justify)
  local fs = UI.Text(parent, T.FONTS.rows, size or T.SIZE.text)
  if not fs then return nil end
  if color then fs:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
  if justify then fs:SetJustifyH(justify) end
  return fs
end
local function setColor(fs, c) if fs and c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end end

-- a bar: a background and a fill, width set by Tb.Bar
local function bar(parent, color)
  local bg = fill(parent, 'BORDER', T.C.switchBg)
  local fg = fill(parent, 'ARTWORK', color or T.C.accent)
  return { bg = bg, fg = fg }
end
function Tb.Bar(b, x, y, w, frac, anchor)
  if not b.bg then return end
  b.bg:ClearAllPoints(); b.bg:SetPoint('BOTTOMLEFT', anchor, 'BOTTOMLEFT', x, y); b.bg:SetSize(w, T.BAR_H); b.bg:Show()
  if b.fg then
    if type(frac) == 'number' and frac > 0 then
      b.fg:ClearAllPoints(); b.fg:SetPoint('BOTTOMLEFT', anchor, 'BOTTOMLEFT', x, y); b.fg:SetSize(math.max(1, w * math.min(1, frac)), T.BAR_H); b.fg:Show()
    else b.fg:Hide() end
  end
end
local function hideBar(b) if b.bg then b.bg:Hide() end; if b.fg then b.fg:Hide() end end

-- the menu (the look of UI/Rows.lua's menu: menuBg, rows of 22 px with menuHover)
local function showMenu(tbl, items, row)
  local C = T.C
  local m = tbl.menu
  if not m then
    local f = UI.Create('Frame', tbl.frame)
    if not f then return end
    m = { frame = f, items = {} }
    f:SetFrameStrata('DIALOG')
    f:SetWidth(220)
    m.bg = fill(f, 'BACKGROUND', C.menuBg)
    if m.bg then m.bg:SetAllPoints(f) end
    tbl.menu = m
  end
  for i, it in ipairs(items) do
    local b = m.items[i]
    if not b then
      b = { button = UI.Create('Button', m.frame) }
      b.button:SetHeight(22)
      b.button:SetPoint('TOPLEFT', m.frame, 'TOPLEFT', 4, -4 - (i - 1) * 22)
      b.button:SetPoint('RIGHT', m.frame, 'RIGHT', -4, 0)
      b.hover = fill(b.button, 'BACKGROUND', C.menuHover)
      if b.hover then b.hover:SetAllPoints(b.button); b.hover:Hide() end
      b.label = text(b.button, T.SIZE.text, C.text)
      b.label:SetPoint('LEFT', b.button, 'LEFT', 8, 0)
      b.button:SetScript('OnEnter', function() if b.hover then b.hover:Show() end end)
      b.button:SetScript('OnLeave', function() if b.hover then b.hover:Hide() end end)
      m.items[i] = b
    end
    b.label:SetText(it.text)
    setColor(b.label, it.danger and C.danger or C.text)
    b.button:SetScript('OnClick', function() m.frame:Hide(); if it.onPick then it.onPick() elseif tbl.spec.onAct then tbl.spec.onAct(it.act, row) end end)
    b.button:Show()
  end
  for i = #items + 1, #m.items do m.items[i].button:Hide() end
  m.frame:SetHeight(8 + #items * 22)
  m.frame:ClearAllPoints()
  local x, y = UI.Cursor()
  if x then m.frame:SetPoint('TOPLEFT', UI.Screen(), 'BOTTOMLEFT', x, y) else m.frame:SetPoint('CENTER', tbl.frame, 'CENTER', 0, 0) end
  m.frame:Show()
  m.items.count = #items
  m.row = row
end
Tb.ShowMenu = showMenu
function Tb.HideMenu(tbl) if tbl.menu then tbl.menu.frame:Hide() end end

local function makeRow(tbl, i)
  local C = T.C
  local b = UI.Create('Button', tbl.body)
  b:SetHeight(T.ROW_H)
  b:SetPoint('TOPLEFT', tbl.body, 'TOPLEFT', 0, -(i - 1) * T.ROW_H)
  b:SetPoint('RIGHT', tbl.body, 'RIGHT', 0, 0)
  b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
  local r = { button = b, cells = {}, icons = {}, bars = {} }
  r.hover = fill(b, 'BACKGROUND', C.rowHover)
  if r.hover then r.hover:SetAllPoints(b); r.hover:Hide() end
  r.groupBg = fill(b, 'BACKGROUND', C.surface)
  if r.groupBg then r.groupBg:SetAllPoints(b); r.groupBg:Hide() end
  r.line = fill(b, 'BORDER', C.rowLine)
  if r.line then r.line:SetHeight(1); r.line:SetPoint('TOPLEFT', b, 'TOPLEFT', 0, 0); r.line:SetPoint('TOPRIGHT', b, 'TOPRIGHT', 0, 0) end
  r.groupText = text(b, T.SIZE.text, C.strong)
  r.groupText:SetPoint('LEFT', b, 'LEFT', 8, 0)
  r.badgeBg = fill(b, 'ARTWORK', C.unknownBg)
  r.badgeText = text(b, T.SIZE.tiny, C.unknownText, 'CENTER')
  local x = 0
  for _, col in ipairs(tbl.spec.cols) do
    local fs = text(b, T.SIZE.text, C.text, col.align)
    fs:SetPoint('LEFT', b, 'LEFT', x + 4 + ((col.kind == 'name') and 20 or 0), (col.kind == 'level' or col.kind == 'rested' or col.kind == 'bar') and 2 or 0)
    fs:SetWidth(col.w - 8 - ((col.kind == 'name') and 20 or 0))
    r.cells[col.key] = fs
    if col.kind == 'name' then
      local ic = UI.Texture(b, 'ARTWORK')
      if ic then ic:SetSize(16, 16); ic:SetPoint('LEFT', b, 'LEFT', x + 4, 0) end
      r.icons[col.key] = ic
    elseif col.kind == 'level' or col.kind == 'rested' or col.kind == 'bar' then
      r.bars[col.key] = bar(b, col.kind == 'rested' and C.green or C.accent)
      if col.kind == 'rested' then
        local t2 = text(b, T.SIZE.tiny, C.muted, 'RIGHT')
        t2:SetPoint('RIGHT', b, 'LEFT', x + col.w - 4, 2)
        r.cells[col.key .. 'Time'] = t2
      end
    elseif col.kind == 'profs' then
      r.icons[col.key .. '1'] = UI.Texture(b, 'ARTWORK')
      r.icons[col.key .. '2'] = UI.Texture(b, 'ARTWORK')
      r.cells[col.key .. '2'] = text(b, T.SIZE.text, C.text)
      for k = 1, 2 do
        local ic = r.icons[col.key .. k]
        if ic then ic:SetSize(14, 14); ic:SetPoint('LEFT', b, 'LEFT', x + 4 + (k - 1) * (col.w / 2), 0) end
      end
      fs:ClearAllPoints(); fs:SetPoint('LEFT', b, 'LEFT', x + 22, 0); fs:SetWidth(col.w / 2 - 22)
      r.cells[col.key .. '2']:SetPoint('LEFT', b, 'LEFT', x + 22 + col.w / 2, 0)
    end
    col.x = x
    x = x + col.w
  end
  b:SetScript('OnEnter', function(self) if r.hover and r.item and r.item.kind == 'char' then r.hover:Show() end; if r.item and (r.item.row and r.item.row.tooltip or r.item.tip) then UI.Tooltip(self, r.item.row and r.item.row.tooltip or r.item.tip) end end)
  b:SetScript('OnLeave', function() if r.hover then r.hover:Hide() end; UI.HideTooltip() end)
  b:SetScript('OnClick', function(_, button)
    local item = r.item
    if not item or item.kind ~= 'char' then return end
    if button == 'RightButton' and tbl.spec.onMenu then
      local items = tbl.spec.onMenu(item.row)
      if items and #items > 0 then UI.HideTooltip(); showMenu(tbl, items, item.row) end
    elseif tbl.spec.onClick then tbl.spec.onClick(item.row) end
  end)
  return r
end

function Tb.Create(parent, spec)
  local C = T.C
  local f = UI.Create('Frame', parent)
  if not f then return nil end
  local tbl = { frame = f, spec = spec, pool = {}, offset = 0, list = {}, head = {} }
  -- the header row
  local x = 0
  for _, col in ipairs(spec.cols) do
    local hb = UI.Create('Button', f)
    hb:SetHeight(T.TABLE_HEAD_H)
    hb:SetWidth(col.w)
    hb:SetPoint('TOPLEFT', f, 'TOPLEFT', x, 0)
    local fs = text(hb, T.SIZE.small, C.muted, col.align)
    fs:SetPoint('LEFT', hb, 'LEFT', 4, 0)
    fs:SetWidth(col.w - 8)
    fs:SetText(col.title)
    hb:SetScript('OnClick', function() if spec.onSort and col.sort ~= false then spec.onSort(col.sort or col.key) end end)
    if col.tip then
      hb:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = col.tip } }) end)
      hb:SetScript('OnLeave', function() UI.HideTooltip() end)
    end
    tbl.head[col.key] = { button = hb, label = fs, col = col }
    x = x + col.w
  end
  local hl = fill(f, 'ARTWORK', C.line)
  if hl then hl:SetHeight(1); hl:SetPoint('TOPLEFT', f, 'TOPLEFT', 0, -T.TABLE_HEAD_H); hl:SetPoint('TOPRIGHT', f, 'TOPRIGHT', 0, -T.TABLE_HEAD_H) end
  tbl.body = UI.Create('Frame', f)
  tbl.body:SetPoint('TOPLEFT', f, 'TOPLEFT', 0, -(T.TABLE_HEAD_H + 1))
  tbl.body:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', 0, 0)
  f:EnableMouseWheel(true)
  f:SetScript('OnMouseWheel', function(_, delta) Tb.Scroll(tbl, -delta * 3) end)
  return tbl
end

--- Rows that fit.
function Tb.Slots(tbl)
  local h = tbl.body and tbl.body:GetHeight() or 0
  if type(h) ~= 'number' or h <= 0 then h = 10 * T.ROW_H end
  return math.max(1, math.floor(h / T.ROW_H))
end

function Tb.Scroll(tbl, by)
  local maxOff = math.max(0, #tbl.list - Tb.Slots(tbl))
  tbl.offset = math.max(0, math.min(maxOff, tbl.offset + by))
  Tb.Draw(tbl)
end

function Tb.SetData(tbl, list, sort)
  tbl.list = list or {}
  tbl.sort = sort
  local maxOff = math.max(0, #tbl.list - Tb.Slots(tbl))
  if tbl.offset > maxOff then tbl.offset = maxOff end
  for key, h in pairs(tbl.head) do
    local on = sort and sort.key == (h.col.sort or key)
    h.label:SetText(h.col.title .. (on and (sort.desc and ' v' or ' ^') or ''))
    setColor(h.label, on and T.C.strong or T.C.muted)
  end
  Tb.Draw(tbl)
end

local BADGE = { normal = 'normal', pvp = 'pvp', hard = 'hard', unknown = 'unknown' }

local function drawChar(tbl, r, row)
  local C = T.C
  r.groupText:Hide(); if r.groupBg then r.groupBg:Hide() end
  if r.badgeBg then r.badgeBg:Hide() end; r.badgeText:Hide()
  for _, col in ipairs(tbl.spec.cols) do
    local fs = r.cells[col.key]
    fs:Show()
    local v = row.cells and row.cells[col.key] or ''
    fs:SetText(v)
    setColor(fs, row.ignored and C.dim or C.text)
    if col.kind == 'name' then
      local cc = UI.ClassColor(row.class)
      if cc and not row.ignored then fs:SetTextColor(cc[1], cc[2], cc[3], 1) end
      local ic = r.icons[col.key]
      if ic then
        local shown = false
        if row.art and row.art.kind == 'race' then shown = UI.Atlas(ic, row.art.atlas) end
        if not shown and row.faction then shown = UI.Emblem(ic, row.faction) ~= nil end
        if not shown and row.class then shown = UI.Atlas(ic, T.ClassAtlas(row.class)) end
        if shown then ic:Show() else ic:Hide() end
      end
    elseif col.kind == 'level' then
      Tb.Bar(r.bars[col.key], col.x + 4, 2, col.w - 8, row.xpFrac, r.button)
    elseif col.kind == 'rested' then
      Tb.Bar(r.bars[col.key], col.x + 4, 2, col.w - 8, row.rest and row.rest.frac, r.button)
      local t2 = r.cells[col.key .. 'Time']
      t2:SetText(row.cells.restedTime or ''); t2:Show()
    elseif col.kind == 'bar' then
      Tb.Bar(r.bars[col.key], col.x + 4, 2, col.w - 8, row.frac, r.button)
    elseif col.kind == 'profs' then
      for k = 1, 2 do
        local p = row.profs and row.profs[k]
        local ic = r.icons[col.key .. k]
        local cell = k == 1 and fs or r.cells[col.key .. '2']
        cell:SetText(p and tostring(p.skill or '?') or ''); cell:Show()
        if ic then
          if p and (UI.GameIcon(ic, p.icon) or UI.GameIcon(ic, T.PROF_ICON[p.name])) then ic:Show() else ic:Hide() end
        end
      end
    end
  end
end

local function drawGroup(tbl, r, item)
  local C = T.C
  for key, fs in pairs(r.cells) do fs:Hide() end
  for _, ic in pairs(r.icons) do if ic then ic:Hide() end end
  for _, b in pairs(r.bars) do hideBar(b) end
  if r.groupBg then r.groupBg:Show() end
  r.groupText:SetText(item.text or ''); r.groupText:Show()
  local bd = item.badge
  if bd and r.badgeBg then
    local kind = BADGE[bd.kind] or 'unknown'
    UI.Fill(r.badgeBg, C[kind .. 'Bg'])
    r.badgeBg:ClearAllPoints(); r.badgeBg:SetPoint('LEFT', r.groupText, 'RIGHT', 8, 0); r.badgeBg:SetSize(T.BADGE_W, 16); r.badgeBg:Show()
    r.badgeText:ClearAllPoints(); r.badgeText:SetPoint('CENTER', r.badgeBg, 'CENTER', 0, 0)
    r.badgeText:SetText(bd.text); setColor(r.badgeText, C[kind .. 'Text']); r.badgeText:Show()
    item.tip = item.tip or { { text = bd.why or bd.text } }
  else
    if r.badgeBg then r.badgeBg:Hide() end; r.badgeText:Hide()
  end
end

function Tb.Draw(tbl)
  local slots = Tb.Slots(tbl)
  for i = 1, math.max(slots, #tbl.pool) do
    local item = (i <= slots) and tbl.list[i + tbl.offset] or nil
    local r = tbl.pool[i]
    if item and not r then r = makeRow(tbl, i); tbl.pool[i] = r end
    if r then
      r.item = item
      if not item then r.button:Hide()
      else
        r.button:Show()
        if item.kind == 'char' then drawChar(tbl, r, item.row) else drawGroup(tbl, r, item) end
      end
    end
  end
  tbl.visible = math.min(slots, math.max(0, #tbl.list - tbl.offset))
end
