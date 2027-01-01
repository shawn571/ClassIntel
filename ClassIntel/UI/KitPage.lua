local ADDON, CI = ...
-- ClassIntel / UI / KitPage.lua                                                            (M2, M2 fix 3)
--
-- PURPOSE
--   The "My kit" page (UI_Mockups.md section 2): first the Trainer section (D-012: a gold heading, then "Ready now"
--   and "Coming soon" rows of icon, name and level from your class trainer, FR-KIT-6), then your abilities grouped
--   by what they are for, a role filter, as many rows as the window's height holds with the mouse wheel for the rest
--   (D-011). Hover a row: the game's tooltip, then our line and its source (FR-KIT-4). Hover a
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

local function spellText(row)
  local s = tostring(row.name)
  if row.rank then s = s .. ' (' .. row.rank .. ')' end
  return s
end
KP.SpellText = spellText

--- The Trainer section (D-012): { kind = 'trainerHead' }, { kind = 'trainerSub', text }, { kind = 'train', r, ready }
--- and { kind = 'trainerNote', text } lines.
-- D-038: spells learned from a quest, a book or elsewhere, each group under its own heading, never under Ready now
local function elsewhere(out, l)
  for _, how in ipairs({ 'quest', 'book', 'other' }) do
    local first = true
    for _, r in ipairs(l.elsewhere or {}) do
      if r.how == how then
        if first then out[#out + 1] = { kind = 'trainerSub', text = L.TRAINER_FROM[how] }; first = false end
        out[#out + 1] = { kind = 'train', r = r }
      end
    end
  end
end

-- D-045: a Warlock's demons' own spells, under a heading per demon, after the Warlock's own lists
local function demons(out, player)
  local list = Tr.Demons(player)
  if #list == 0 then return end
  out[#out + 1] = { kind = 'trainerNote', text = L.DEMON_NOTE }
  for _, dm in ipairs(list) do
    out[#out + 1] = { kind = 'trainerSub', text = string.format(L.DEMON_HEAD, L.DEMON_NAME[dm.key] or dm.key) }
    for _, r in ipairs(dm.spells) do out[#out + 1] = { kind = 'train', r = r, ready = r.ready } end
  end
end

function KP.TrainerLines(player)
  local l = Tr.Lists(player)
  local out = { { kind = 'trainerHead' } }
  if not l.has then
    -- D-037: before any class trainer visit, the spells our data says are due now, then the note to visit
    if #l.ready > 0 then
      out[#out + 1] = { kind = 'trainerSub', text = L.TRAINER_READY }
      for _, r in ipairs(l.ready) do out[#out + 1] = { kind = 'train', r = r, ready = true } end
    end
    out[#out + 1] = { kind = 'trainerNote', text = #l.ready > 0 and L.TRAINER_VISIT_CHECK or L.TRAINER_VISIT }
    elsewhere(out, l)
    demons(out, player)
    return out, l
  end
  -- D-013 nit 2: nothing to learn now and nothing on the list: one line, the heading with its note
  if not l.changed and #l.ready == 0 and #l.soon == 0 and #(l.elsewhere or {}) == 0 then
    out[1].note = L.TRAINER_NOTHING; demons(out, player); return out, l
  end
  out[#out + 1] = { kind = 'trainerSub', text = L.TRAINER_READY }
  if l.changed then out[#out + 1] = { kind = 'trainerNote', text = L.TRAINER_CHANGED }
  elseif #l.ready == 0 then out[#out + 1] = { kind = 'trainerNote', text = L.TRAINER_NOTHING_READY } end
  for _, r in ipairs(l.ready) do out[#out + 1] = { kind = 'train', r = r, ready = true } end
  elsewhere(out, l)
  out[#out + 1] = { kind = 'trainerSub', text = L.TRAINER_SOON }
  if #l.soon == 0 then out[#out + 1] = { kind = 'trainerNote', text = L.TRAINER_NOTHING_SOON } end
  for _, r in ipairs(l.soon) do out[#out + 1] = { kind = 'train', r = r } end
  demons(out, player)
  return out, l
end

--- The Trainer section (with "All"), then header rows and ability rows for the current filter:
--- { kind = 'role', role } | { kind = 'spell', a }.
--- D-042: "Choose a pet" for a Hunter: the guide's picks by use, then one line per family.
function KP.PetLines(player)
  local out, P = {}, CI.Data.PETS
  if not (P and player and player.class == 'HUNTER' and K.Data('HUNTER')) then return out end
  out[#out + 1] = { kind = 'trainerHead', label = L.PET_HEAD, pet = true }
  for _, f in ipairs(P.FOR) do
    out[#out + 1] = { kind = 'trainerSub', text = string.format(L.PET_FOR_LINE, L.PET_FOR[f.use], P.GUIDES[f.guide].name,
      table.concat(f.families, ', ')) }
  end
  for _, p in ipairs(P.PICKS) do
    local t = string.format(L.PET_LINE, p.family, p.line, table.concat(p.own, ', '), table.concat(p.eats, ', '))
    if p.against then t = t .. ' ' .. string.format(L.PET_AGAINST, P.GUIDES[p.against.guide].name, p.against.why) end
    out[#out + 1] = { kind = 'trainerNote', pet = true, text = t }
  end
  out[#out + 1] = { kind = 'trainerNote', pet = true, text = string.format(L.PET_RAID, P.GUIDES[P.RAID.guide].name) }
  out[#out + 1] = { kind = 'trainerNote', pet = true, text = L.PET_NOTE }
  return out
end

function KP.Lines(m)
  local out, last = {}, nil
  if KP.filter == 'all' then for _, x in ipairs((KP.TrainerLines(m.player))) do out[#out + 1] = x end end
  if KP.filter == 'all' then for _, x in ipairs(KP.PetLines(m.player)) do out[#out + 1] = x end end   -- D-042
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

local function trainTip(owner, item)
  local r = item.r
  local data = r.src == 'list'                                  -- D-037: from Data/Learn.lua, not the trainer
  local text
  local demon = r.demon and (L.DEMON_NAME[r.demon] or r.demon)
  if demon then                                                                                -- D-045
    text = string.format(r.how == 'start' and L.DEMON_TIP_START or L.DEMON_TIP_BOOK, demon, r.level)
    if (r.ranks or 0) > 1 then text = text .. ' ' .. L.DEMON_TIP_RANKS end
  elseif r.how and r.how ~= 'trainer' then text = string.format(L.TRAINER_TIP_FROM[r.how], r.level)   -- D-038
  elseif data then text = string.format(L.TRAINER_TIP_DATA, r.level)
  else text = item.ready and L.TRAINER_TIP_READY or string.format(L.TRAINER_TIP_SOON, r.level) end
  local lines = { { text = spellText(r) }, { text = text, r = 0.65, g = 0.66, b = 1 },
    { text = string.format(L.KIT_TIP_SOURCE, Gl.SOURCES[r.src or 'game']), r = 0.6, g = 0.61, b = 0.65 } }
  if not G.SpellTooltip(owner, r.spell, lines) then UI.Tooltip(owner, lines, 'cursor') end
end

local function petTip(owner)                                       -- D-042: the pet section's sources
  local lines = { { text = L.PET_HEAD }, { text = L.PET_TIP } }
  for _, k in ipairs({ 'best', 'families', 'icyveins' }) do
    local g = CI.Data.PETS.GUIDES[k]
    lines[#lines + 1] = { text = string.format(L.PLAY_TIP_GUIDE, g.name, g.url), r = 0.65, g = 0.66, b = 1 }
  end
  UI.Tooltip(owner, lines, 'below')
end

local function trainerHeadTip(owner)
  UI.Tooltip(owner, { { text = L.SOON_TIP_TITLE }, { text = Gl.SOURCES.game }, { text = L.SOON_TIP },
    { text = Gl.Line('trainer') } }, 'below')
end

-- columns of a row (D-011 bug 3: the line wraps and the row grows to fit it, never cut with "...")
KP.COL = { icon = 14, name = 38, nameW = 166, new = 208, line = 262, sourceW = 48, headNote = 96 }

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
  r.note = text(b, T.SIZE.small, C.muted, nil, true)
  r.note:SetPoint('TOPLEFT', b, 'TOPLEFT', KP.COL.name, -4)
  b:SetScript('OnEnter', function(self)
    if r.hover then r.hover:Show() end
    local k = r.item and r.item.kind
    if k == 'spell' then rowTip(self, r.item.a)
    elseif k == 'train' then trainTip(self, r.item)
    elseif k == 'trainerHead' and r.item.pet then petTip(self)
    elseif k == 'trainerHead' then trainerHeadTip(self)
    elseif k == 'role' then roleTip(self, r.item.role) end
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

--- The height a line needs as a row (spell rows grow with their wrapped line or name; notes with their text).
KP.MORE_H = 16
function KP.RowHeight(item)
  if not item then return T.ROW_H end
  local r = KP.measure
  if item.kind == 'trainerNote' then
    local w = KP.noteW or 200
    r.note:SetWidth(w); r.note:SetText(item.text)
    return math.max(T.ROW_H, math.ceil(UI.TextHeight(r.note, w, T.SIZE.small)) + 8)
  end
  if item.kind == 'train' then
    r.name:SetWidth(KP.COL.nameW); r.name:SetText(spellText(item.r))
    return math.max(T.ROW_H, math.ceil(UI.TextHeight(r.name, KP.COL.nameW, T.SIZE.text)) + 8)
  end
  if item.kind ~= 'spell' then return T.ROW_H end
  r.line:SetWidth(KP.lineW); r.line:SetText(item.a.line)
  r.name:SetWidth(KP.COL.nameW); r.name:SetText(item.a.name)
  local h = math.max(UI.TextHeight(r.line, KP.lineW, T.SIZE.small), UI.TextHeight(r.name, KP.COL.nameW, T.SIZE.text))
  return math.max(T.ROW_H, math.ceil(h) + 8)
end

--- Lays the page out for the window's current size (D-011 bugs 2 and 4): every text wraps at the page's width;
--- the list fills the height left under the role buttons.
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
  KP.noteW = math.max(80, listW - KP.COL.name - 8)
  -- the list fills the page down to the "more below" line (D-012 bug 4: nothing else under it now)
  local listH = math.max(T.ROW_H, ph - 6 - KP.MORE_H - y)
  KP.listH = listH
  KP.list:ClearAllPoints()
  KP.list:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', pad - 6, -y)
  KP.list:SetSize(listW, listH)
  KP.more:ClearAllPoints()
  KP.more:SetPoint('TOPRIGHT', KP.pane, 'TOPRIGHT', -pad, -(y + listH + 2))
  if KP.note:IsShown() then place(KP.note, pad, y + 4, inner, T.SIZE.text) end
end

local function heights(lines, from)
  local total = 0
  for i = from, #lines do total = total + KP.RowHeight(lines[i]) end
  return total
end

--- How many lines fit from line `from` on (at least one). D-012 bug 4: from the top, when every line fits in the
--- list plus the room kept for the "more below" line, all are shown (that line is then not needed).
local function fitFrom(lines, from)
  if from == 1 and heights(lines, 1) <= KP.listH + KP.MORE_H then return #lines end
  local used, n = 0, 0
  for i = from, #lines do
    local h = KP.RowHeight(lines[i])
    if n > 0 and used + h > KP.listH then break end
    used, n = used + h, n + 1
  end
  return n
end
KP.FitFrom = fitFrom

--- The largest offset: the last lines fill the list from the bottom (0 when everything fits from the top).
local function maxOffset(lines)
  if #lines == 0 or fitFrom(lines, 1) >= #lines then return 0 end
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
      local k = item.kind
      local spell, train = k == 'spell', k == 'train'
      local function vis(fs, on) if fs then if on then fs:Show() else fs:Hide() end end end
      vis(r.name, spell or train); vis(r.new, spell); vis(r.line, spell or train); vis(r.source, spell or train)
      vis(r.icon, spell or train); vis(r.head, k == 'role' or k == 'trainerHead' or k == 'trainerSub')
      vis(r.note, k == 'trainerNote' or (k == 'trainerHead' and item.note ~= nil))
      if r.note then r.note:ClearAllPoints(); r.note:SetPoint('TOPLEFT', r.button, 'TOPLEFT', k == 'trainerHead' and KP.COL.headNote or KP.COL.name, -4) end
      if spell then
        local a = item.a
        r.name:SetWidth(KP.COL.nameW); r.name:SetText(a.name)
        r.new:SetText(a.new == 'rank' and L.KIT_NEW_RANK or (a.new and L.KIT_NEW or ''))
        r.line:SetWidth(KP.lineW); r.line:SetText(a.line)
        r.line:SetHeight(h - 6)
        r.source:SetText(a.source)
        if r.icon and not UI.GameIcon(r.icon, a.icon) then r.icon:Hide() end
      elseif train then
        local t = item.r
        r.name:SetWidth(KP.COL.nameW); r.name:SetText(spellText(t))
        r.line:SetWidth(KP.lineW); r.line:SetText(string.format(L.TRAINER_LEVEL, t.level))
        r.line:SetHeight(h - 6)
        r.source:SetText(L.SOURCE_SHORT[t.src] or t.src or 'game')   -- D-038: the row's real source
        if r.icon and not UI.GameIcon(r.icon, t.icon) then r.icon:Hide() end
      elseif k == 'trainerNote' then
        r.note:SetWidth(KP.noteW); r.note:SetText(item.text); r.note:SetHeight(h - 6)
      else
        local C = T.C
        local color, label = C.accent, nil
        if k == 'trainerHead' then
          color, label = C.gold, item.label or L.TRAINER_HEAD
          if item.note then r.note:SetWidth(KP.noteW - (KP.COL.headNote - KP.COL.name)); r.note:SetText(item.note); r.note:SetHeight(h - 6) end
        elseif k == 'trainerSub' then color, label = C.soft, item.text
        else label = string.upper(Gl.ROLE[item.role].label) end
        r.head:ClearAllPoints()
        r.head:SetPoint('LEFT', r.button, 'LEFT', k == 'trainerSub' and KP.COL.icon or 6, 0)
        r.head:SetTextColor(color[1], color[2], color[3], color[4] or 1)
        r.head:SetText(label)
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
  -- D-041 audit: the trainer rows' sources too (the footer names every source shown)
  local ok, lines = pcall(KP.TrainerLines)
  for _, x in ipairs(ok and type(lines) == 'table' and lines or {}) do if x.kind == 'train' then seen[x.r.src or 'game'] = true end end
  if KP.model and #KP.PetLines(KP.model.player) > 0 then seen.guide = true end   -- D-042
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
  KP.Layout()
  KP.offset = math.max(0, math.min(KP.offset, maxOffset(KP.lines)))
  KP.DrawRows()
  if CI.Window and CI.Window.RefreshSources and CI.Window.Tab() == 'kit' then CI.Window.RefreshSources() end   -- D-043 fix 5
end

W.RegisterPage('kit', KP)
-- a real change (K.Changed compares first, NFR-11) or a closed trainer window: redraw the window if it is open
K.OnChange(function() if W.IsShown() then W.Redraw() end end)
Tr.OnChange(function() if W.IsShown() then W.Redraw() end end)
