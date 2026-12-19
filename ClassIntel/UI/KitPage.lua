local ADDON, CI = ...
-- ClassIntel / UI / KitPage.lua                                                            (M2, M2 fix 3)
--
-- PURPOSE
--   The "My kit" page (UI_Mockups.md section 2): your abilities grouped by what they are for, a role filter, as
--   many rows as the window's height holds with the mouse wheel for the rest (D-011), and "Coming soon" from your
--   class trainer (FR-KIT-6). Hover a row: the game's tooltip, then our line and its source (FR-KIT-4). Hover a
--   role or a source: the glossary's plain words (NFR-04). NEW: learned since your last session (FR-KIT-5).
--     KP.Build(pane, head)   KP.Draw()   KP.Lines(model) -> the list of rows drawn (tests)
--   Frames only through Platform/UI; nothing here acts for the player (NFR-01).

CI = CI or {}
local P, T, W = CI.Platform, CI.Theme, CI.Window
assert(P and P.UI and T and W and CI.Kit and CI.Trainer and CI.Glossary, 'load order: ... UI/Window, UI/KitPage')
local UI, K, Tr, Gl, G, L = P.UI, CI.Kit, CI.Trainer, CI.Glossary, P.Game, CI.L

local KP = {}
CI.KitPage = KP
KP.filter = 'all'
KP.offset = 0

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end
local function text(parent, size, color, justify, wrap)
  local fs = UI.Text(parent, T.FONTS.rows, size or T.SIZE.text)
  if fs then
    fs:SetJustifyH(justify or 'LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(wrap == true) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

---------------------------------------------------------------------------
-- the rows to draw
---------------------------------------------------------------------------

--- Header rows and ability rows for the current filter: { kind = 'role', role } | { kind = 'spell', a }.
function KP.Lines(m)
  local out, last = {}, nil
  for _, a in ipairs(m.abilities) do
    if KP.filter == 'all' or KP.filter == a.role then
      if a.role ~= last then out[#out + 1] = { kind = 'role', role = a.role }; last = a.role end
      out[#out + 1] = { kind = 'spell', a = a }
    end
  end
  return out
end

--- The roles present, in the page's order.
local function rolesOf(m)
  local seen, out = {}, {}
  for _, a in ipairs(m.abilities) do if not seen[a.role] then seen[a.role] = true; out[#out + 1] = a.role end end
  return out
end

local function spellText(row)
  local s = tostring(row.name)
  if row.rank then s = s .. ' (' .. row.rank .. ')' end
  return s
end

--- The two "Coming soon" lines (FR-KIT-6).
function KP.SoonLines(player)
  local l = Tr.Lists(player)
  if not l.has then return { L.SOON_VISIT, '' } end
  local ready, soon = {}, {}
  for i, r in ipairs(l.ready) do if i <= 3 then ready[#ready + 1] = spellText(r) end end
  for _, r in ipairs(l.soon) do soon[#soon + 1] = string.format(L.SOON_AT, spellText(r), r.level) end
  local a = #ready > 0 and (string.format(L.SOON_READY, table.concat(ready, ', '))
    .. (#l.ready > 3 and string.format(L.SOON_READY_MORE, #l.ready - 3) or '')) or L.SOON_NOTHING_READY
  local b = #soon > 0 and string.format(L.SOON_LIST, table.concat(soon, ', ')) or L.SOON_NOTHING
  return { a, b }
end

---------------------------------------------------------------------------
-- frames
---------------------------------------------------------------------------

local function roleTip(owner, role, anchor)
  local r = Gl.ROLE[role]
  if r then UI.Tooltip(owner, { { text = r.label }, { text = r.text } }, anchor) end
end

local function rowTip(owner, a)
  local title = a.rank and (a.rankCount or 0) > 1 and string.format(L.KIT_RANK, a.name, a.rank) or a.name
  local lines = { { text = title } }
  if a.line ~= '' then lines[#lines + 1] = { text = string.format(L.KIT_TIP_OURS, a.line), r = 0.65, g = 0.66, b = 1 } end
  lines[#lines + 1] = { text = string.format(L.KIT_TIP_SOURCE, Gl.SOURCES[a.source]), r = 0.6, g = 0.61, b = 0.65 }
  if a.new == 'rank' then lines[#lines + 1] = { text = L.KIT_TIP_NEW_RANK, r = 0.65, g = 0.84, b = 0.65 }
  elseif a.new then lines[#lines + 1] = { text = L.KIT_TIP_NEW, r = 0.65, g = 0.84, b = 0.65 } end
  for _, g in ipairs(Gl.Find(a.name .. ' ' .. a.line, KP.model and KP.model.player and KP.model.player.class)) do
    lines[#lines + 1] = { text = string.format(L.TERM_LINE, g.term, g.text) }
  end
  if not G.SpellTooltip(owner, a.id, lines) then UI.Tooltip(owner, lines, 'cursor') end
end

-- columns of a row (D-011 bug 3: the line wraps and the row grows to fit it, never cut with "...")
KP.COL = { icon = 14, name = 38, nameW = 166, new = 208, line = 262, sourceW = 48 }

local function makeRow(list)
  local C = T.C
  local b = UI.Create('Button', list)
  b:SetHeight(T.ROW_H)
  local r = { button = b }
  r.hover = fill(b, 'BACKGROUND', C.rowHover)
  if r.hover then r.hover:SetAllPoints(b); r.hover:Hide() end
  r.icon = UI.Texture(b, 'ARTWORK')
  if r.icon then r.icon:SetSize(18, 18); r.icon:SetPoint('TOPLEFT', b, 'TOPLEFT', KP.COL.icon, -2) end
  r.name = text(b, T.SIZE.text, C.text, nil, true)
  r.name:SetPoint('TOPLEFT', b, 'TOPLEFT', KP.COL.name, -4)
  r.new = text(b, T.SIZE.tiny, C.green)
  r.new:SetPoint('TOPLEFT', b, 'TOPLEFT', KP.COL.new, -5)
  r.line = text(b, T.SIZE.small, C.soft, nil, true)
  r.line:SetPoint('TOPLEFT', b, 'TOPLEFT', KP.COL.line, -4)
  r.source = text(b, T.SIZE.tiny, C.dim, 'RIGHT')
  r.source:SetPoint('TOPRIGHT', b, 'TOPRIGHT', -8, -5)
  r.head = text(b, T.SIZE.small, C.accent)
  r.head:SetPoint('LEFT', b, 'LEFT', 6, 0)
  b:SetScript('OnEnter', function(self)
    if r.hover then r.hover:Show() end
    if r.item and r.item.kind == 'spell' then rowTip(self, r.item.a) elseif r.item then roleTip(self, r.item.role) end
  end)
  b:SetScript('OnLeave', function() if r.hover then r.hover:Hide() end; UI.HideTooltip() end)
  b:SetScript('OnMouseWheel', function(_, delta) KP.Scroll(delta > 0 and -1 or 1) end)
  return r
end

local FILTERS = { 'all', 'damage', 'survival', 'cc', 'healing', 'tanking', 'group', 'other' }
local function filterLabel(key) return key == 'all' and L.KIT_ALL or (key == 'group' and L.KIT_GROUP_SHORT or Gl.ROLE[key].label) end
local function filterWidth(label) return math.max(44, 12 + string.len(label) * 7) end

local function filterButton(parent, key, label)
  local o = W.TabButton(parent, label)
  o.button:SetSize(filterWidth(label), T.TAB_H)
  o.button:SetScript('OnClick', function() KP.filter = key; KP.offset = 0; KP.Draw() end)
  -- D-011 bug 5: the tooltip opens below the button, never over the title bar and the tabs
  o.button:SetScript('OnEnter', function(self)
    if o.hover and not o.on then o.hover:Show() end
    if key == 'all' then UI.Tooltip(self, { { text = L.KIT_ALL }, { text = L.KIT_ALL_TIP } }, 'below')
    else roleTip(self, key, 'below') end
  end)
  return o
end

function KP.Build(pane, head)
  local C = T.C
  KP.pane, KP.head, KP.LINE = pane, head, head:GetText()
  KP.filters = {}
  for _, key in ipairs(FILTERS) do
    local o = filterButton(pane, key, filterLabel(key))
    o.key = key
    KP.filters[key] = o
  end
  local list = UI.Create('Frame', pane)
  if list.EnableMouseWheel then list:EnableMouseWheel(true) end
  list:SetScript('OnMouseWheel', function(_, delta) KP.Scroll(delta > 0 and -1 or 1) end)
  KP.list = list
  KP.rows = {}
  KP.more = text(pane, T.SIZE.tiny, C.dim, 'RIGHT')
  KP.note = text(pane, T.SIZE.text, C.muted, nil, true)
  KP.soon1 = text(pane, T.SIZE.small, C.text, nil, true)
  KP.soon2 = text(pane, T.SIZE.small, C.text, nil, true)
  local soonHit = UI.Create('Frame', pane)
  soonHit:EnableMouse(true)
  soonHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = L.SOON_TIP_TITLE }, { text = Gl.SOURCES.game }, { text = L.SOON_TIP },
      { text = Gl.Line('trainer') } }, 'below')
  end)
  soonHit:SetScript('OnLeave', function() UI.HideTooltip() end)
  KP.soonHit = soonHit
end

--- The pane's size (the window's minus header and footer when the client cannot tell).
local function paneSize()
  local w = KP.pane.GetWidth and KP.pane:GetWidth()
  local h = KP.pane.GetHeight and KP.pane:GetHeight()
  local f = W.frame
  if (not w or w <= 0) and f then w = (f:GetWidth() or T.WINDOW.w) - 2 end
  if (not h or h <= 0) and f then h = (f:GetHeight() or T.WINDOW.h) - T.HEADER_H - T.FOOTER_H - 2 end
  return w or (T.WINDOW.w - 2), h or (T.WINDOW.h - T.HEADER_H - T.FOOTER_H - 2)
end

--- Places a wrapped line at (x, -y) with a width; returns its height.
local function place(fs, x, y, width, size)
  fs:ClearAllPoints()
  fs:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', x, -y)
  fs:SetWidth(width)
  local h = UI.TextHeight(fs, width, size)
  fs:SetHeight(h)
  return h
end

--- The height a line needs as a row (spell rows grow with their wrapped line or name).
function KP.RowHeight(item)
  if not item or item.kind ~= 'spell' then return T.ROW_H end
  local r = KP.measure
  r.line:SetWidth(KP.lineW); r.line:SetText(item.a.line)
  r.name:SetWidth(KP.COL.nameW); r.name:SetText(item.a.name)
  local h = math.max(UI.TextHeight(r.line, KP.lineW, T.SIZE.small), UI.TextHeight(r.name, KP.COL.nameW, T.SIZE.text))
  return math.max(T.ROW_H, math.ceil(h) + 8)
end

--- Lays the page out for the window's current size (D-011 bugs 2 and 4): every text wraps at the page's width;
--- the list fills the height left between the role buttons and the "Coming soon" lines.
function KP.Layout()
  local pw, ph = paneSize()
  local pad = T.PAD
  local inner = pw - 2 * pad
  local y = 10
  y = y + place(KP.head, pad, y, inner, T.SIZE.text) + 8
  -- role buttons: in rows, wrapping to a second row on a narrow window
  local x, rowsY = pad, y
  for _, key in ipairs(FILTERS) do
    local o = KP.filters[key]
    if o.button:IsShown() then
      local bw = o.button.GetWidth and o.button:GetWidth() or filterWidth(filterLabel(key))
      if x > pad and x + bw > pw - pad then x = pad; rowsY = rowsY + T.TAB_H + 4 end
      o.button:ClearAllPoints(); o.button:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', x, -rowsY)
      x = x + bw + 2
    end
  end
  y = rowsY + T.TAB_H + 8
  KP.listTop = y
  local listW = pw - 2 * pad + 6
  KP.listW = listW
  KP.lineW = math.max(80, listW - KP.COL.line - KP.COL.sourceW - 8)
  -- "Coming soon" at the bottom, measured first
  local s2h = UI.TextHeight(KP.soon2, inner, T.SIZE.small)
  KP.soon1:SetWidth(inner); KP.soon2:SetWidth(inner)
  local s1h = UI.TextHeight(KP.soon1, inner, T.SIZE.small)
  local soonH = s1h + (s2h > 0 and (6 + s2h) or 0)
  local soonTop = ph - 10 - soonH
  place(KP.soon1, pad, soonTop, inner, T.SIZE.small)
  place(KP.soon2, pad, soonTop + s1h + 6, inner, T.SIZE.small)
  KP.soonHit:ClearAllPoints()
  KP.soonHit:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', pad, -(soonTop - 2))
  KP.soonHit:SetSize(inner, soonH + 4)
  local listH = math.max(T.ROW_H, soonTop - 18 - y)
  KP.listH = listH
  KP.list:ClearAllPoints()
  KP.list:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', pad - 6, -y)
  KP.list:SetSize(listW, listH)
  KP.more:ClearAllPoints()
  KP.more:SetPoint('TOPRIGHT', KP.pane, 'TOPRIGHT', -pad, -(y + listH + 2))
  if KP.note:IsShown() then place(KP.note, pad, y + 4, inner, T.SIZE.text) end
end

--- How many lines fit from line `from` on (at least one).
local function fitFrom(lines, from)
  local used, n = 0, 0
  for i = from, #lines do
    local h = KP.RowHeight(lines[i])
    if n > 0 and used + h > KP.listH then break end
    used, n = used + h, n + 1
  end
  return n
end

--- The largest offset: the last lines fill the list from the bottom.
local function maxOffset(lines)
  local used, first = 0, #lines + 1
  for i = #lines, 1, -1 do
    local h = KP.RowHeight(lines[i])
    if used + h > KP.listH and first <= #lines then break end
    used, first = used + h, i
  end
  return math.max(0, first - 1)
end

function KP.Scroll(by)
  local lines = KP.lines or {}
  KP.offset = math.max(0, math.min(maxOffset(lines), KP.offset + by))
  KP.DrawRows()
end

function KP.DrawRows()
  local lines = KP.lines or {}
  local n = #lines > 0 and fitFrom(lines, KP.offset + 1) or 0
  while #KP.rows < n do KP.rows[#KP.rows + 1] = makeRow(KP.list) end
  local y = 0
  for i, r in ipairs(KP.rows) do
    local item = i <= n and lines[KP.offset + i] or nil
    r.item = item
    if not item then
      r.button:Hide()
    else
      local h = KP.RowHeight(item)
      r.button:ClearAllPoints()
      r.button:SetPoint('TOPLEFT', KP.list, 'TOPLEFT', 0, -y)
      r.button:SetSize(KP.listW, h)
      y = y + h
      r.button:Show()
      local spell = item.kind == 'spell'
      for _, k in ipairs({ 'name', 'new', 'line', 'source' }) do if spell then r[k]:Show() else r[k]:Hide() end end
      if r.icon then if spell then r.icon:Show() else r.icon:Hide() end end
      if spell then r.head:Hide() else r.head:Show() end
      if spell then
        local a = item.a
        r.name:SetWidth(KP.COL.nameW); r.name:SetText(a.name)
        r.new:SetText(a.new == 'rank' and L.KIT_NEW_RANK or (a.new and L.KIT_NEW or ''))
        r.line:SetWidth(KP.lineW); r.line:SetText(a.line)
        r.line:SetHeight(h - 6)
        r.source:SetText(a.source)
        if r.icon and not UI.GameIcon(r.icon, a.icon) then r.icon:Hide() end
      else
        r.head:SetText(string.upper(Gl.ROLE[item.role].label))
      end
    end
  end
  KP.shown = n
  local hidden = math.max(0, #lines - KP.offset - n)
  KP.more:SetText(hidden > 0 and string.format(L.KIT_MORE, hidden) or (KP.offset > 0 and L.KIT_TOP or ''))
end

--- The sources the page shows, for the footer (D-011 bug 6): game always (the spellbook), then those of the rows.
function KP.Sources()
  local seen = { game = true }
  for _, a in ipairs(KP.model and KP.model.abilities or {}) do seen[a.source] = true end
  return seen
end

function KP.Draw()
  if not KP.pane then return end
  if not KP.measure then KP.measure = makeRow(KP.pane); KP.measure.button:Hide() end
  local m = K.Current()
  KP.model = m
  local present = {}
  for _, r in ipairs(rolesOf(m)) do present[r] = true end
  if KP.filter ~= 'all' and not present[KP.filter] then KP.filter = 'all' end
  for key, o in pairs(KP.filters) do
    if key == 'all' or present[key] then o.button:Show() else o.button:Hide() end
    o.Set(key == KP.filter)
  end
  local note
  if m.why then note = L.KIT_NO_BOOK
  elseif #m.abilities == 0 then note = L.KIT_EMPTY end
  if note then
    KP.note:SetText(note); KP.note:Show()
    KP.lines = {}
  else
    KP.note:SetText(''); KP.note:Hide()
    KP.lines = KP.Lines(m)
  end
  KP.head:SetText(m.supported and KP.LINE or string.format(L.KIT_UNSUPPORTED, CI.Data.Supported()))
  local s = KP.SoonLines(m.player)
  KP.soon1:SetText(s[1]); KP.soon2:SetText(s[2])
  KP.Layout()
  KP.offset = math.max(0, math.min(KP.offset, maxOffset(KP.lines)))
  KP.DrawRows()
end

W.RegisterPage('kit', KP)
-- a real change (K.Changed compares first, NFR-11) or a closed trainer window: redraw the window if it is open
K.OnChange(function() if W.IsShown() then W.Redraw() end end)
Tr.OnChange(function() if W.IsShown() then W.Redraw() end end)
