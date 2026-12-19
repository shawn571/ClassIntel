local ADDON, CI = ...
-- ClassIntel / UI / KitPage.lua                                                            (M2)
--
-- PURPOSE
--   The "My kit" page (UI_Mockups.md section 2): your abilities grouped by what they are for, a role filter, at
--   most 7 rows on view with the mouse wheel for the rest (Requirements section 2), and "Coming soon" from your
--   class trainer (FR-KIT-6). Hover a row: the game's tooltip, then our line and its source (FR-KIT-4). Hover a
--   role or a source: the glossary's plain words (NFR-04). NEW: learned since your last session (FR-KIT-5).
--     KP.Build(pane, head)   KP.Draw()   KP.Lines(model) -> the list of rows drawn (tests)
--   Frames only through Platform/UI; nothing here acts for the player (NFR-01).

CI = CI or {}
local P, T, W = CI.Platform, CI.Theme, CI.Window
assert(P and P.UI and T and W and CI.Kit and CI.Trainer and CI.Glossary, 'load order: ... UI/Window, UI/KitPage')
local UI, K, Tr, Gl, G = P.UI, CI.Kit, CI.Trainer, CI.Glossary, P.Game

local KP = {}
CI.KitPage = KP
KP.VISIBLE = 7          -- Requirements section 2: at most 7 rows before scrolling
KP.filter = 'all'
KP.offset = 0
KP.SUPPORTED = 'Paladin'   -- the classes with a Data/ table (Plan: one class first)

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end
local function text(parent, size, color, justify)
  local fs = UI.Text(parent, T.FONTS.rows, size or T.SIZE.text)
  if fs then
    fs:SetJustifyH(justify or 'LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(false) end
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
  if not l.has then return { 'Coming soon: visit your class trainer once, and ClassIntel shows what you learn next.', '' } end
  local ready, soon = {}, {}
  for i, r in ipairs(l.ready) do if i <= 3 then ready[#ready + 1] = spellText(r) end end
  for _, r in ipairs(l.soon) do soon[#soon + 1] = spellText(r) .. ' at ' .. r.level end
  local a = #ready > 0 and ('Ready to learn at your trainer now: ' .. table.concat(ready, ', ')
    .. (#l.ready > 3 and (' and ' .. (#l.ready - 3) .. ' more') or '')) or 'Nothing new to learn at your trainer right now.'
  local b = #soon > 0 and ('Coming soon: ' .. table.concat(soon, ', ')) or 'Coming soon: nothing more on your trainer\'s list.'
  return { a, b }
end

---------------------------------------------------------------------------
-- frames
---------------------------------------------------------------------------

local function roleTip(owner, role)
  local r = Gl.ROLE[role]
  if r then UI.Tooltip(owner, { { text = r.label }, { text = r.text } }) end
end

local function rowTip(owner, a)
  local lines = { { text = a.name }, { text = 'ClassIntel: ' .. a.line, r = 0.65, g = 0.66, b = 1 },
    { text = 'Source: ' .. Gl.SOURCES[a.source], r = 0.6, g = 0.61, b = 0.65 } }
  if a.new then lines[#lines + 1] = { text = 'NEW: you learned this since you last played this character.', r = 0.65, g = 0.84, b = 0.65 } end
  for _, g in ipairs(Gl.Find(a.name .. ' ' .. a.line)) do lines[#lines + 1] = { text = g.term .. ': ' .. g.text } end
  if not G.SpellTooltip(owner, a.id, lines) then UI.Tooltip(owner, lines, 'cursor') end
end

local function makeRow(list, i)
  local C = T.C
  local b = UI.Create('Button', list)
  b:SetHeight(T.ROW_H)
  b:SetPoint('TOPLEFT', list, 'TOPLEFT', 0, -(i - 1) * T.ROW_H)
  b:SetPoint('RIGHT', list, 'RIGHT', 0, 0)
  local r = { button = b }
  r.hover = fill(b, 'BACKGROUND', C.rowHover)
  if r.hover then r.hover:SetAllPoints(b); r.hover:Hide() end
  r.icon = UI.Texture(b, 'ARTWORK')
  if r.icon then r.icon:SetSize(18, 18); r.icon:SetPoint('LEFT', b, 'LEFT', 14, 0) end
  r.name = text(b, T.SIZE.text, C.text)
  r.name:SetPoint('LEFT', b, 'LEFT', 38, 0); r.name:SetWidth(170)
  r.new = text(b, T.SIZE.tiny, C.green)
  r.new:SetPoint('LEFT', b, 'LEFT', 210, 0)
  r.line = text(b, T.SIZE.small, C.soft)
  r.line:SetPoint('LEFT', b, 'LEFT', 246, 0); r.line:SetPoint('RIGHT', b, 'RIGHT', -56, 0)
  r.source = text(b, T.SIZE.tiny, C.dim, 'RIGHT')
  r.source:SetPoint('RIGHT', b, 'RIGHT', -8, 0)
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

local function filterButton(parent, key, label, x)
  local o = W.TabButton(parent, label)
  o.button:SetSize(math.max(44, 12 + string.len(label) * 7), T.TAB_H)
  o.button:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -34)
  o.button:SetScript('OnClick', function() KP.filter = key; KP.offset = 0; KP.Draw() end)
  o.button:SetScript('OnEnter', function(self)
    if o.hover and not o.on then o.hover:Show() end
    if key == 'all' then UI.Tooltip(self, { { text = 'All' }, { text = 'Every ability, grouped by what it is for.' } })
    else roleTip(self, key) end
  end)
  return o
end

function KP.Build(pane, head)
  local C = T.C
  KP.pane, KP.head, KP.LINE = pane, head, head:GetText()
  KP.filters = {}
  local x = T.PAD
  for _, key in ipairs({ 'all', 'damage', 'survival', 'cc', 'healing', 'tanking', 'group', 'other' }) do
    local label = key == 'all' and 'All' or (key == 'group' and 'Group' or Gl.ROLE[key].label)
    local o = filterButton(pane, key, label, x)
    o.key = key
    KP.filters[key] = o
    x = x + math.max(44, 12 + string.len(label) * 7) + 2
  end
  local list = UI.Create('Frame', pane)
  list:SetPoint('TOPLEFT', pane, 'TOPLEFT', T.PAD - 6, -62)
  list:SetPoint('RIGHT', pane, 'RIGHT', -T.PAD, 0)
  list:SetHeight(KP.VISIBLE * T.ROW_H)
  if list.EnableMouseWheel then list:EnableMouseWheel(true) end
  list:SetScript('OnMouseWheel', function(_, delta) KP.Scroll(delta > 0 and -1 or 1) end)
  KP.list = list
  KP.rows = {}
  for i = 1, KP.VISIBLE do KP.rows[i] = makeRow(list, i) end
  KP.more = text(pane, T.SIZE.tiny, C.dim, 'RIGHT')
  KP.more:SetPoint('TOPRIGHT', list, 'BOTTOMRIGHT', 0, -2)
  KP.note = text(pane, T.SIZE.text, C.muted)
  KP.note:SetPoint('TOPLEFT', list, 'TOPLEFT', 6, -4)
  if KP.note.SetWordWrap then KP.note:SetWordWrap(true) end
  KP.note:SetPoint('RIGHT', pane, 'RIGHT', -T.PAD, 0)
  KP.soon1 = text(pane, T.SIZE.small, C.text)
  KP.soon1:SetPoint('TOPLEFT', list, 'BOTTOMLEFT', 6, -18)
  KP.soon1:SetPoint('RIGHT', pane, 'RIGHT', -T.PAD, 0)
  KP.soon2 = text(pane, T.SIZE.small, C.text)
  KP.soon2:SetPoint('TOPLEFT', KP.soon1, 'BOTTOMLEFT', 0, -6)
  KP.soon2:SetPoint('RIGHT', pane, 'RIGHT', -T.PAD, 0)
  -- D-008 audit: long lists wrap inside the page instead of being cut off
  for _, fs in ipairs({ KP.soon1, KP.soon2 }) do if fs.SetWordWrap then fs:SetWordWrap(true) end end
  local soonHit = UI.Create('Frame', pane)
  soonHit:SetPoint('TOPLEFT', KP.soon1, 'TOPLEFT', 0, 2)
  soonHit:SetPoint('RIGHT', pane, 'RIGHT', -T.PAD, 0)
  soonHit:SetHeight(34)
  soonHit:EnableMouse(true)
  soonHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = 'From your class trainer' }, { text = Gl.SOURCES.game },
      { text = 'The list is saved each time you close a class trainer\'s window. Tick "Unavailable" in its filter to see the later spells too.' },
      { text = 'trainer: ' .. Gl.Get('trainer') } })
  end)
  soonHit:SetScript('OnLeave', function() UI.HideTooltip() end)
  KP.soonHit = soonHit
end

function KP.Scroll(by)
  local lines = KP.lines or {}
  local maxOff = math.max(0, #lines - KP.VISIBLE)
  KP.offset = math.max(0, math.min(maxOff, KP.offset + by))
  KP.DrawRows()
end

function KP.DrawRows()
  local C = T.C
  local lines = KP.lines or {}
  for i, r in ipairs(KP.rows) do
    local item = lines[KP.offset + i]
    r.item = item
    if not item then
      r.button:Hide()
    else
      r.button:Show()
      local spell = item.kind == 'spell'
      for _, k in ipairs({ 'name', 'new', 'line', 'source' }) do if spell then r[k]:Show() else r[k]:Hide() end end
      if r.icon then if spell then r.icon:Show() else r.icon:Hide() end end
      if spell then r.head:Hide() else r.head:Show() end
      if spell then
        local a = item.a
        r.name:SetText(a.name)
        r.new:SetText(a.new and 'NEW' or '')
        r.line:SetText(a.line)
        r.source:SetText(a.source)
        if r.icon and not UI.GameIcon(r.icon, a.icon) then r.icon:Hide() end
      else
        r.head:SetText(string.upper(Gl.ROLE[item.role].label))
      end
    end
  end
  local hidden = math.max(0, #lines - KP.offset - KP.VISIBLE)
  KP.more:SetText(hidden > 0 and ('more below: ' .. hidden .. ' (scroll)') or (KP.offset > 0 and 'top: scroll up' or ''))
end

function KP.Draw()
  if not KP.pane then return end
  local m = K.Current()
  KP.model = m
  local present = {}
  for _, r in ipairs(rolesOf(m)) do present[r] = true end
  if KP.filter ~= 'all' and not present[KP.filter] then KP.filter = 'all' end
  for key, o in pairs(KP.filters) do
    if key == 'all' or present[key] then o.button:Show() else o.button:Hide() end
    o.Set(key == KP.filter)
  end
  -- show only the buttons present, packed from the left
  local x = T.PAD
  for _, key in ipairs({ 'all', 'damage', 'survival', 'cc', 'healing', 'tanking', 'group', 'other' }) do
    local o = KP.filters[key]
    if key == 'all' or present[key] then
      o.button:ClearAllPoints(); o.button:SetPoint('TOPLEFT', KP.pane, 'TOPLEFT', x, -34)
      x = x + (o.button.GetWidth and o.button:GetWidth() or T.TAB_W) + 2
    end
  end
  local note
  if m.why then note = 'ClassIntel cannot read your spellbook on this client. (' .. tostring(m.why) .. ')'
  elseif #m.abilities == 0 then note = 'No abilities found in your spellbook yet.' end
  if note then
    KP.note:SetText(note); KP.note:Show()
    KP.lines = {}
  else
    KP.note:SetText(''); KP.note:Hide()
    KP.lines = KP.Lines(m)
  end
  KP.head:SetText(m.supported and KP.LINE or ('ClassIntel explains ' .. KP.SUPPORTED .. ' abilities so far. Hover an ability to read what the game says it does.'))
  KP.offset = math.max(0, math.min(KP.offset, math.max(0, #KP.lines - KP.VISIBLE)))
  KP.DrawRows()
  local s = KP.SoonLines(m.player)
  KP.soon1:SetText(s[1]); KP.soon2:SetText(s[2])
end

W.RegisterPage('kit', KP)
-- a real change (K.Changed compares first, NFR-11) or a closed trainer window: redraw the window if it is open
K.OnChange(function() if W.IsShown() then W.Redraw() end end)
Tr.OnChange(function() if W.IsShown() then W.Redraw() end end)
