local ADDON, CI = ...
-- ClassIntel / UI / Welcome.lua                                                            (M2, M2 fix 1, M2 fix 2)
--
-- PURPOSE
--   The first-run welcome (FR-WELCOME-1..3, UI_Mockups.md section 1): a small window that says your class, level
--   and spec, lights the page to start with, and opens any page with one click.
--     WL.Open() / WL.Close() / WL.IsShown()     WL.Texts(model) -> { who, spec, start }   WL.StartPage(model)
--   Shown by itself at login (PLAYER_ENTERING_WORLD with isInitialLogin; a /reload does not show it again) until
--   "Don't show this again" is ticked; never in combat: it waits for combat to end (FR-WELCOME-2). /classintel
--   welcome shows it any time. Escape closes it.
--   M2 fix 1 (D-008): a proper Intel window: the main window's chrome (W.Chrome: background, border, header with
--   the title and the close button, drag, Escape), a footer with the tick box and a Close button, and every line
--   wrapped at the window's width and measured, so the window grows to fit its text (the layout of VendorIntel's
--   What's new note; no VendorIntel code is used: it is GPL-3.0 and its scroll frame is a Blizzard template).
--   M2 fix 2 (D-009): every word from Core/Text.lua; a class with no data is told plainly which classes ClassIntel
--   supports and no page is lit; buttons for pages that are not ready are hidden (release rule 4c).

CI = CI or {}
local P, T, W, S = CI.Platform, CI.Theme, CI.Window, CI.Store
assert(P and P.UI and T and W and S and CI.Kit and CI.Glossary, 'load order: ... UI/Window, UI/Welcome')
local UI, K, Gl, L = P.UI, CI.Kit, CI.Glossary, CI.L

local WL = {}
CI.Welcome = WL
WL.NAME = 'ClassIntelWelcome'
WL.W, WL.MIN_H, WL.MAX_H, WL.FOOT_H, WL.PAD = 400, 200, 640, 40, 14
WL.DELAY = 3
WL.waitCombat = false
WL.PAGES = { 'play', 'roles', 'gear' }   -- the "Also" buttons, each shown only when its page is ready

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end
local function text(parent, font, size, color)
  local fs = UI.Text(parent, font, size)
  if fs then
    fs:SetJustifyH('LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

--- The page to start on. M2: My kit at every level (How to play is filled in M3; then 10+ starts there).
function WL.StartPage(m) return 'kit' end

function WL.Texts(m)
  local p, sp = m.player, m.spec
  local who = string.format(L.WELCOME_WHO, tostring(p.level or '?'), tostring(p.classLoc or p.class or ''))
  local spec
  if sp.state == 'found' then
    if sp.setup then spec = string.format(L.WELCOME_SPEC_SETUP, sp.name, L.ROLE_WORD[sp.setup] or sp.setup)
    else spec = string.format(L.WELCOME_SPEC_FOUND, sp.name, sp.roleText or L.ROLE_WORD[sp.role] or sp.role) end
  elseif sp.state == 'below10' then spec = L.WELCOME_BELOW10
  elseif sp.state == 'none' then spec = L.WELCOME_NONE
  elseif sp.state == 'split' then spec = string.format(L.WELCOME_SPLIT, K.PointsText(sp))
  else spec = L.WELCOME_UNREADABLE end
  if not m.supported then
    return { who = who, spec = spec, start = string.format(L.WELCOME_UNSUPPORTED, CI.Data.Supported()) .. ' '
      .. L.WELCOME_UNSUPPORTED_KIT, lit = false }
  end
  return { who = who, spec = spec, start = L.WELCOME_START, lit = true }
end

local function pageButton(parent, label, key, lit)
  local o = W.TabButton(parent, label)
  o.button:SetSize(lit and 140 or 100, T.TAB_H + 4)
  o.Set(lit == true)
  o.button:SetScript('OnClick', function() WL.Close(); W.Open(key) end)
  return o
end

local build
function WL.Open()
  if P.InCombat() then WL.waitCombat = true; return false, 'combat' end
  if not WL.frame then
    local ok, f = pcall(build)
    if not ok or not f then UI.Unexpected('welcome', ok and 'could not be made' or f); WL.frame = nil; return false end
  end
  WL.Draw()
  WL.frame:Show()
  WL.Layout()            -- again once shown: some clients measure wrapped text only on a shown frame
  return true
end

function WL.Close() WL.waitCombat = false; if WL.frame then WL.frame:Hide() end end
function WL.IsShown() return WL.frame ~= nil and WL.frame:IsShown() == true end

function WL.Draw()
  local m = K.Current()
  local t = WL.Texts(m)
  WL.who:SetText(t.who)
  WL.spec:SetText(t.spec)
  WL.startText:SetText(t.start)
  WL.startButton.Set(t.lit == true)
  WL.lit = t.lit == true
  WL.SetTick(S.WelcomeSeen())
  WL.Layout()
end

function WL.SetTick(on)
  WL.ticked = on == true
  if WL.tickMark then if WL.ticked then WL.tickMark:Show() else WL.tickMark:Hide() end end
end

--- Places every line under the one before it, each at the height its wrapped text needs; the window's height is
--- the sum (between MIN_H and MAX_H). Returns the height.
function WL.Layout()
  local f, pad = WL.frame, WL.PAD
  local inner = WL.W - 2 * pad
  local y = T.HEADER_H + 12
  local function place(fs, size, gap)
    fs:SetWidth(inner)
    fs:ClearAllPoints()
    fs:SetPoint('TOPLEFT', f, 'TOPLEFT', pad, -y)
    local h = UI.TextHeight(fs, inner, size)
    fs:SetHeight(h)
    y = y + h + gap
  end
  place(WL.who, T.SIZE.cardName, 6)
  place(WL.spec, T.SIZE.text, 14)
  place(WL.startText, T.SIZE.small, 6)
  WL.startButton.button:ClearAllPoints()
  WL.startButton.button:SetPoint('TOPLEFT', f, 'TOPLEFT', pad, -y)
  y = y + T.TAB_H + 4 + 12
  local x, any = pad + 40, false
  for _, key in ipairs(WL.PAGES) do
    local b = WL.pageButtons[key].button
    b:ClearAllPoints()
    if W.Ready(key) then b:SetPoint('TOPLEFT', f, 'TOPLEFT', x, -y); b:Show(); x = x + 90; any = true
    else b:Hide() end
  end
  WL.alsoText:ClearAllPoints()
  if any then
    WL.alsoText:SetPoint('TOPLEFT', f, 'TOPLEFT', pad, -(y + 3)); WL.alsoText:Show()
    y = y + T.TAB_H + 12
  else WL.alsoText:Hide() end
  place(WL.hint, T.SIZE.small, 10)
  local h = math.max(WL.MIN_H, math.min(WL.MAX_H, math.floor(y + WL.FOOT_H + 0.5)))
  f:SetHeight(h)
  WL.height = h
  return h
end

build = function()
  local C = T.C
  local f = UI.Create('Frame')
  if not f then return nil end
  WL.frame = f
  f:Hide()
  f:SetSize(WL.W, WL.MIN_H)
  f:SetPoint('CENTER', UI.Screen(), 'CENTER', 0, 80)
  f:SetFrameStrata('DIALOG')
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag('LeftButton')
  f:SetScript('OnDragStart', function(self) self:StartMoving() end)
  f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
  local ch = W.Chrome(f, L.WELCOME_TITLE, function() WL.Close() end, L.WELCOME_CLOSE_HINT)
  WL.chrome, WL.closeButton = ch, ch.close

  WL.who = text(f, T.FONTS.rows, T.SIZE.cardName, C.text)
  WL.spec = text(f, T.FONTS.rows, T.SIZE.text, C.soft)
  local specHit = UI.Create('Frame', f)
  specHit:SetAllPoints(WL.spec)
  specHit:EnableMouse(true)
  specHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = L.WELCOME_SPEC_TIP }, { text = Gl.Get('spec') }, { text = Gl.Line('talents') } })
  end)
  specHit:SetScript('OnLeave', function() UI.HideTooltip() end)
  WL.startText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  WL.startButton = pageButton(f, L.PAGES.kit.label, WL.StartPage(), true)
  WL.alsoText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  WL.alsoText:SetText(L.WELCOME_ALSO)
  WL.alsoText:SetWidth(36)
  WL.pageButtons = {}
  for _, key in ipairs(WL.PAGES) do
    local o = pageButton(f, L.PAGES[key].label, key, false)
    o.button:SetSize(86, T.TAB_H)
    WL.pageButtons[key] = o
  end
  WL.hint = text(f, T.FONTS.rows, T.SIZE.small, C.dim)
  WL.hint:SetText(L.WELCOME_HINT)

  -- footer (VendorIntel's What's new layout): a line, the tick box on the left, Close on the right
  local fl = fill(f, 'ARTWORK', C.line)
  if fl then fl:SetHeight(1); fl:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 1, WL.FOOT_H); fl:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -1, WL.FOOT_H) end
  local tick = UI.Create('Button', f)
  tick:SetSize(190, 20)
  tick:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 12, 10)
  local box = fill(tick, 'BORDER', C.switchOn)
  if box then box:SetSize(12, 12); box:SetPoint('LEFT', tick, 'LEFT', 2, 0) end
  local mark = UI.Texture(tick, 'ARTWORK')
  if mark then mark:SetSize(12, 12); mark:SetPoint('LEFT', tick, 'LEFT', 2, 0); UI.Icon(mark, T.ICON.check, C.strong) end
  WL.tickMark = mark
  local tl = text(tick, T.FONTS.rows, T.SIZE.small, C.text)
  tl:SetPoint('LEFT', tick, 'LEFT', 20, 0)
  tl:SetWidth(166)
  if tl.SetWordWrap then tl:SetWordWrap(false) end
  tl:SetText(L.WELCOME_TICK)
  tick:SetScript('OnClick', function()
    WL.SetTick(not WL.ticked)
    S.SetWelcomeSeen(WL.ticked)
  end)
  WL.tick = tick
  local closeB = W.TabButton(f, L.CLOSE)
  closeB.button:SetSize(80, T.TAB_H + 2)
  closeB.button:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -12, 9)
  closeB.button:SetScript('OnClick', function() WL.Close() end)
  WL.footClose = closeB
  UI.CloseOnEscape(f, WL.NAME)
  return f
end

--- At login: shown by itself unless "Don't show this again" was ticked; not after a /reload.
function WL.OnEnterWorld(isInitialLogin, isReload)
  if WL.checked then return false end
  WL.checked = true
  if S.WelcomeSeen() then return false end
  if isReload == true or isInitialLogin == false then return false end
  local function go() WL.Open() end
  if not P.After(WL.DELAY, go) then go() end
  return true
end

function WL.OnCombatEnd() if WL.waitCombat then WL.waitCombat = false; WL.Open() end end
function WL.OnCombatStart() if WL.IsShown() then WL.frame:Hide(); WL.waitCombat = true end end

function WL.Reset() WL.frame, WL.checked, WL.waitCombat, WL.ticked = nil, nil, false, nil end
