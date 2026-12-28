local ADDON, CI = ...
-- ClassIntel / UI / Window.lua                                                             (M1, M2)
--
-- PURPOSE
--   The main window: header (mark, title, the tabs My kit / How to play / Roles / Gear, close), one pane per tab,
--   footer (who you are; the source key); movable, resizable with our own grip, size and position saved per
--   character (Core/Store.lua); Escape closes it. It hides when combat starts and comes back when combat ends.
--   Made on first open, never before. Each page shows its one plain sentence; a page module registers itself with
--   W.RegisterPage(key, { Build(pane, head), Draw() }) and fills the pane (M2: My kit, UI/KitPage.lua). Pages not
--   built yet say they come in a later package (Plan.md).
--
--   W.Open(tab?) -> true | false, why        tab = 'kit' | 'play' | 'roles' | 'gear'
--   W.Close() / W.Toggle() / W.IsShown() / W.Tab() / W.Show(tab)
--
-- ADAPTED from EmpireIntel EmpireIntel/UI/Window.lua at commit cfaa3eb (shawn571/EmpireIntel, MIT, same author;
--   THIRD_PARTY.md): the frame, border, 36 px header and line, W.TabButton (the Intel tab bar), the icon close
--   button, the footer line, the resize grip, the saved geometry (top-left corner against the screen's top-left).
--   The combat hide follows GoldIntel UI/Window.lua (MIT, same author). The Plan tab, Up Next card, rows, Options
--   and pickers of EmpireIntel are not taken.
--
-- RULES
--   * Display only (NFR-01): no secure frame, no template, nothing done for the player.

CI = CI or {}
local P, T = CI.Platform, CI.Theme
assert(P and P.UI and T and CI.Store, 'load order: Platform, Platform/UI, UI/Theme, Core/Store, UI/Window')
local UI, S, L = P.UI, CI.Store, CI.L

local W = {}
CI.Window = W
W.NAME = 'ClassIntelMainWindow'
-- ready (release rule A-8c, D-009): a page that is not ready has no tab, no welcome button and no command, in
-- every build; tools/build_package.py --release fails if a page shown is not ready. Text: Core/Text.lua L.PAGES.
W.TABS = {
  { key = 'home', ready = true },   -- D-011: Home is the first tab, always there, and /classintel opens on it
  { key = 'kit', ready = true },
  { key = 'play', ready = true },    -- M3
  { key = 'roles', ready = false },
  { key = 'gear', ready = false },
}
for _, t in ipairs(W.TABS) do t.label, t.line = L.PAGES[t.key].label, L.PAGES[t.key].line end
W.DEFAULT_TAB = 'home'
W.tab = W.DEFAULT_TAB
W.hiddenForCombat = false
W.openAfterCombat = nil

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end

local function text(parent, font, size, color, justify, wrap)
  local fs = UI.Text(parent, font, size)
  if fs then
    fs:SetJustifyH(justify or 'LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(wrap == true) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

--- The saved (or default) size and position, kept within the limits and the screen.
function W.Geometry()
  local s = S.Window() or {}
  local D = T.WINDOW
  local w = clamp(tonumber(s.w) or D.w, D.minW, D.maxW)
  local h = clamp(tonumber(s.h) or D.h, D.minH, D.maxH)
  local sw, sh = UI.ScreenSize()
  w, h = math.min(w, math.max(D.minW, sw)), math.min(h, math.max(D.minH, sh))
  if tonumber(s.x) and tonumber(s.y) then return { point = 'TOPLEFT', x = tonumber(s.x), y = tonumber(s.y), w = w, h = h } end
  return { point = 'CENTER', x = 0, y = 0, w = w, h = h }
end

local function save()
  local f = W.frame
  if not f then return end
  local left, top = f:GetLeft(), f:GetTop()
  local _, sh = UI.ScreenSize()
  local D = T.WINDOW
  local g = { x = math.floor((left or 0) + 0.5), y = math.floor(((top or sh) - sh) + 0.5),
    w = clamp(math.floor((f:GetWidth() or D.w) + 0.5), D.minW, D.maxW),
    h = clamp(math.floor((f:GetHeight() or D.h) + 0.5), D.minH, D.maxH) }
  local ok, why = S.SetWindow(g)
  if not ok and not W.saidReadOnly then W.saidReadOnly = true; P.Print(string.format(L.WINDOW_PROBLEM, tostring(why))) end
end
W.Save = save

--- A tab of the Intel family's tab bar (EmpireIntel W.TabButton).
function W.TabButton(parent, label)
  local C = T.C
  local b = UI.Create('Button', parent)
  b:SetSize(T.TAB_W, T.TAB_H)
  local bg = fill(b, 'BACKGROUND', C.switchBg)
  if bg then bg:SetAllPoints(b) end
  local hv = fill(b, 'BORDER', C.menuHover)
  if hv then hv:SetAllPoints(b); hv:Hide() end
  local fs = text(b, T.FONTS.title, T.SIZE.small, C.text, 'CENTER')
  fs:SetPoint('CENTER', b, 'CENTER', 0, 0)
  fs:SetText(label)
  local o = { button = b, bg = bg, hover = hv, label = fs, on = false }
  b:SetScript('OnEnter', function() if hv and not o.on then hv:Show() end end)
  b:SetScript('OnLeave', function() if hv then hv:Hide() end; UI.HideTooltip() end)
  function o.Set(on)
    o.on = on
    UI.Fill(o.bg, on and C.switchOn or C.switchBg)
    local c = on and C.strong or C.text
    fs:SetTextColor(c[1], c[2], c[3], 1)
    if on and hv then hv:Hide() end
  end
  return o
end

local function tabDef(key)
  for _, t in ipairs(W.TABS) do if t.key == key then return t end end
end

--- Is the page there for the player (ready)?
function W.Ready(key) local t = tabDef(key); return t ~= nil and t.ready == true end
function W.ReadyKeys()
  local out = {}
  for _, t in ipairs(W.TABS) do if t.ready then out[#out + 1] = t.key end end
  return out
end

W.PAGES = W.PAGES or {}
--- A page module fills its tab: page.Build(pane, head) once, page.Draw() whenever the page is shown or redrawn.
function W.RegisterPage(key, page) W.PAGES[key] = page end

local function buildPane(pane, tdef)
  local C = T.C
  local head = text(pane, T.FONTS.title, T.SIZE.text, C.strong, nil, true)   -- wraps (D-011 bug 2)
  head:SetPoint('TOPLEFT', pane, 'TOPLEFT', T.PAD, -10)
  head:SetWidth((T.WINDOW.w - 2) - 2 * T.PAD)
  head:SetText(tdef.line)
  local page = W.PAGES[tdef.key]
  if page then
    local ok, err = pcall(page.Build, pane, head)
    if ok then return { head = head, page = page } end
    UI.Unexpected('page ' .. tdef.key, err)
  end
  return { head = head }
end

local function footerText()
  local who = P.Player()
  local spec = CI.Kit and CI.Kit.Current().spec
  local left = (who.classLoc or L.FOOTER_CLASS) .. (spec and spec.state == 'found' and (' - ' .. spec.name) or '')
    .. (who.level and string.format(L.FOOTER_LEVEL, who.level) or '')
  return left
end

--- "Sources: game / sim" with only the sources the shown page uses (D-011 bug 6); '' for none.
W.SOURCE_ORDER = { 'game', 'sim', 'guide', 'list', 'own' }
function W.SourcesText(set)
  local out = {}
  local had = {}
  for _, k in ipairs(W.SOURCE_ORDER) do
    local s = L.SOURCE_SHORT[k] or k
    if set and set[k] and not had[s] then had[s] = true; out[#out + 1] = s end
  end
  return #out > 0 and string.format(L.FOOTER_SOURCES, table.concat(out, ' / ')) or ''
end

local build

--- Shows a tab (the window must exist).
function W.Show(key)
  if not W.frame or not W.panes or not W.panes[key] or not W.Ready(key) then return false end
  W.tab = key
  for k, pane in pairs(W.panes) do if k == key then pane:Show() else pane:Hide() end end
  for k, b in pairs(W.tabs) do b.Set(k == key) end
  S.SetPage(key)
  W.Redraw()
  return true
end

function W.Tab() return W.tab end

--- Fills the footer (and, from M2, the shown page).
function W.Redraw()
  if not W.frame then return end
  W.footLeft:SetText(footerText())
  local pt = W.pageText and W.pageText[W.tab]
  local set
  if pt and pt.page and W.frame:IsShown() and W.panes[W.tab]:IsShown() then
    local ok, err = pcall(pt.page.Draw)
    if not ok then UI.Unexpected('page ' .. W.tab, err) end
  end
  W.RefreshSources()
end

--- D-043 fix 5: the Sources footer of the shown page, from what it shows now. A page calls it at the end of its own
--- Draw, so a click on the page (a situation, a filter) keeps the footer true, not only a whole redraw.
function W.RefreshSources()
  if not W.frame then return end
  local pt = W.pageText and W.pageText[W.tab]
  local set
  if pt and pt.page and pt.page.Sources and W.frame:IsShown() and W.panes[W.tab] and W.panes[W.tab]:IsShown() then
    local okS, v = pcall(pt.page.Sources); if okS then set = v end
  end
  W.footRight:SetText(W.SourcesText(set))
end

--- Opens the window on a tab. In combat it waits for combat to end and says so.
function W.Open(key)
  if key ~= nil and not tabDef(key) then return false, 'no such page' end
  if key ~= nil and not W.Ready(key) then P.Print(L.PAGE_NOT_READY); return false, 'not ready' end
  key = key or W.DEFAULT_TAB          -- D-011: /classintel always opens on Home
  if not W.Ready(key) then key = W.DEFAULT_TAB end
  if P.InCombat() then
    W.openAfterCombat = key
    P.Print(L.OPENS_AFTER_COMBAT)
    return false, 'combat'
  end
  if not W.frame then
    local ok, f = pcall(build)
    if not ok or not f then
      UI.Unexpected('window', ok and 'could not be made' or f)
      W.frame = nil
      return false, 'window could not be made'
    end
  end
  W.frame:Show()
  W.Show(key)
  return true
end

function W.Close()
  W.openAfterCombat = nil
  W.hiddenForCombat = false
  if W.frame then W.frame:Hide() end
end

function W.IsShown() return W.frame ~= nil and W.frame:IsShown() == true end

function W.Toggle(key)
  if W.IsShown() and (key == nil or key == W.tab) then W.Close(); return true end
  return W.Open(key)
end

--- Combat: hide the window when combat starts, bring it back when combat ends (GoldIntel's rule).
function W.OnCombat(inCombat)
  if inCombat then
    if W.IsShown() then W.hiddenForCombat = true; W.frame:Hide() end
  else
    if W.hiddenForCombat then W.hiddenForCombat = false; W.Open(W.tab)
    elseif W.openAfterCombat then local k = W.openAfterCombat; W.openAfterCombat = nil; W.Open(k) end
  end
end

--- Puts the window back to its default size and place.
function W.ResetGeometry()
  local ok, why = S.ResetWindow()
  if W.frame then
    local g = W.Geometry()
    W.frame:SetSize(g.w, g.h)
    W.frame:ClearAllPoints()
    W.frame:SetPoint(g.point, UI.Screen(), g.point, g.x, g.y)
  end
  return ok, why
end

--- The Intel window chrome on a frame (EmpireIntel's look, MIT): the fill check, a 1 px border, the background,
--- the 36 px header with the mark, the title and the icon close button, and the header line. Shared by the main
--- window and the welcome (D-008: the welcome had no background because it never ran the fill check).
function W.Chrome(f, titleText, onClose, closeHint)
  local C = T.C
  UI.ProbeFill(f)
  local o = {}
  o.edge = fill(f, 'BACKGROUND', C.border)
  if o.edge then o.edge:SetAllPoints(f) end
  o.bg = fill(f, 'BORDER', C.bg)
  if o.bg then o.bg:SetPoint('TOPLEFT', f, 'TOPLEFT', 1, -1); o.bg:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -1, 1) end
  local mark = UI.Texture(f, 'ARTWORK')
  if mark then mark:SetSize(16, 16); mark:SetPoint('TOPLEFT', f, 'TOPLEFT', 12, -10); UI.Icon(mark, T.ICON.route, C.accent) end
  o.mark = mark
  o.title = text(f, T.FONTS.title, T.SIZE.title, C.strong)
  o.title:SetPoint('LEFT', mark or f, mark and 'RIGHT' or 'LEFT', 8, 0)
  o.title:SetText(titleText)
  local close = UI.Create('Button', f)
  close:SetSize(20, 20)
  close:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -8, -8)
  local cx = UI.Texture(close, 'ARTWORK')
  if cx then cx:SetSize(12, 12); cx:SetPoint('CENTER', close, 'CENTER', 0, 0); UI.Icon(cx, T.ICON.close, C.muted) end
  close:SetScript('OnClick', onClose)
  close:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = L.CLOSE }, { text = closeHint } }) end)
  close:SetScript('OnLeave', function() UI.HideTooltip() end)
  o.close = close
  local hl = fill(f, 'ARTWORK', C.line)
  if hl then hl:SetHeight(1); hl:SetPoint('TOPLEFT', f, 'TOPLEFT', 1, -T.HEADER_H); hl:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -1, -T.HEADER_H) end
  o.line = hl
  return o
end

build = function()
  local C, D = T.C, T.WINDOW
  local f = UI.Create('Frame')
  if not f then return nil end
  W.frame = f
  f:Hide()
  UI.ProbeFill(f)
  local g = W.Geometry()
  f:SetSize(g.w, g.h)
  f:ClearAllPoints()
  f:SetPoint(g.point, UI.Screen(), g.point, g.x, g.y)
  f:SetFrameStrata('MEDIUM')
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag('LeftButton')
  f:SetScript('OnDragStart', function(self) self:StartMoving() end)
  f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing(); save() end)
  local okR = pcall(function()
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(D.minW, D.minH, D.maxW, D.maxH)
    else f:SetMinResize(D.minW, D.minH); f:SetMaxResize(D.maxW, D.maxH) end
  end)
  W.resizable = okR
  if not okR then UI.Unexpected('resize', 'the client refused SetResizable; the window keeps a fixed size') end

  local ch = W.Chrome(f, L.TITLE, function() W.Close() end, L.CLOSE_HINT)
  W.edge, W.bg, W.title, W.closeButton = ch.edge, ch.bg, ch.title, ch.close
  local title = ch.title
  W.tabs = {}
  local prev = title
  for _, tdef in ipairs(W.TABS) do
    local b = W.TabButton(f, tdef.label)
    if tdef.ready then b.button:SetPoint('LEFT', prev, 'RIGHT', prev == title and 14 or 2, 0) else b.button:Hide() end
    b.button:SetScript('OnClick', function() W.Show(tdef.key) end)
    W.tabs[tdef.key] = b
    if tdef.ready then prev = b.button end
  end

  -- one pane per tab, between the header and the footer
  W.panes, W.pageText = {}, {}
  for _, tdef in ipairs(W.TABS) do
    local pane = UI.Create('Frame', f)
    pane:SetPoint('TOPLEFT', f, 'TOPLEFT', 1, -(T.HEADER_H + 1))
    pane:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -1, T.FOOTER_H + 1)
    pane:Hide()
    W.panes[tdef.key] = pane
    W.pageText[tdef.key] = buildPane(pane, tdef)
  end

  -- footer
  local fl = fill(f, 'ARTWORK', C.line)
  if fl then fl:SetHeight(1); fl:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 1, T.FOOTER_H); fl:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -1, T.FOOTER_H) end
  W.footLeft = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  W.footLeft:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 12, 10)
  W.footRight = text(f, T.FONTS.rows, T.SIZE.small, C.muted, 'RIGHT')
  W.footRight:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -26, 10)

  if W.resizable then
    local grip = UI.Create('Button', f)
    grip:SetSize(16, 16)
    grip:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -2, 2)
    local gt = UI.Texture(grip, 'OVERLAY')
    if gt then gt:SetAllPoints(grip); UI.Icon(gt, T.ICON.grip, C.dim) end
    grip:SetScript('OnMouseDown', function() f:StartSizing('BOTTOMRIGHT') end)
    grip:SetScript('OnMouseUp', function() f:StopMovingOrSizing(); save(); W.Redraw() end)
    W.grip = grip
  end
  f:SetScript('OnHide', function() UI.HideTooltip() end)
  UI.CloseOnEscape(f, W.NAME)
  return f
end

--- Forgets the window (tests).
function W.Reset()
  W.frame, W.panes, W.tabs, W.pageText, W.saidReadOnly = nil, nil, nil, nil, nil
  W.tab, W.hiddenForCombat, W.openAfterCombat = W.DEFAULT_TAB, false, nil
end
