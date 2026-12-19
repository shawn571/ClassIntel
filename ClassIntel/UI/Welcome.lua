local ADDON, CI = ...
-- ClassIntel / UI / Welcome.lua                                                            (M2, M2 fix 1)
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

CI = CI or {}
local P, T, W, S = CI.Platform, CI.Theme, CI.Window, CI.Store
assert(P and P.UI and T and W and S and CI.Kit and CI.Glossary, 'load order: ... UI/Window, UI/Welcome')
local UI, K, Gl = P.UI, CI.Kit, CI.Glossary

local WL = {}
CI.Welcome = WL
WL.NAME = 'ClassIntelWelcome'
WL.W, WL.MIN_H, WL.MAX_H, WL.FOOT_H, WL.PAD = 400, 200, 640, 40, 14
WL.DELAY = 3
WL.waitCombat = false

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

local ROLE_WORD = { damage = 'damage', tanking = 'tanking', healing = 'healing' }

function WL.Texts(m)
  local p, sp = m.player, m.spec
  local who = 'You are a level ' .. tostring(p.level or '?') .. ' ' .. tostring(p.classLoc or 'character') .. '.'
  local spec
  if sp.state == 'found' then spec = 'Your talents say: ' .. sp.name .. ' (' .. (sp.roleText or ROLE_WORD[sp.role] or sp.role) .. ').'
  elseif sp.state == 'below10' then spec = 'You get talents at level 10. Until then, here is what your abilities do.'
  elseif sp.state == 'none' then spec = 'You have talent points to spend. Open your talents to choose what you get better at.'
  elseif sp.state == 'split' then spec = 'Your talent points are split evenly (' .. K.PointsText(sp) .. '), so you have no main spec yet.'
  else spec = 'ClassIntel cannot read your talents on this client.' end
  if not m.supported then spec = spec .. ' ClassIntel explains Paladin abilities so far.' end
  return { who = who, spec = spec, start = 'Start here: what each of your abilities is for.' }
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
  WL.alsoText:ClearAllPoints()
  WL.alsoText:SetPoint('TOPLEFT', f, 'TOPLEFT', pad, -(y + 3))
  local x = pad + 40
  for _, key in ipairs({ 'play', 'roles', 'gear' }) do
    local b = WL.pageButtons[key].button
    b:ClearAllPoints(); b:SetPoint('TOPLEFT', f, 'TOPLEFT', x, -y)
    x = x + 90
  end
  y = y + T.TAB_H + 12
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
  local ch = W.Chrome(f, 'Welcome to ClassIntel', function() WL.Close() end, 'See this again with /classintel welcome.')
  WL.chrome, WL.closeButton = ch, ch.close

  WL.who = text(f, T.FONTS.rows, T.SIZE.cardName, C.text)
  WL.spec = text(f, T.FONTS.rows, T.SIZE.text, C.soft)
  local specHit = UI.Create('Frame', f)
  specHit:SetAllPoints(WL.spec)
  specHit:EnableMouse(true)
  specHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = 'Your spec' }, { text = Gl.Get('spec') }, { text = 'talents: ' .. Gl.Get('talents') } })
  end)
  specHit:SetScript('OnLeave', function() UI.HideTooltip() end)
  WL.startText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  WL.startButton = pageButton(f, 'My kit', WL.StartPage(K.Current()), true)
  WL.alsoText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  WL.alsoText:SetText('Also:')
  WL.alsoText:SetWidth(36)
  WL.pageButtons = {}
  for _, def in ipairs({ { 'How to play', 'play' }, { 'Roles', 'roles' }, { 'Gear', 'gear' } }) do
    local o = pageButton(f, def[1], def[2], false)
    o.button:SetSize(86, T.TAB_H)
    WL.pageButtons[def[2]] = o
  end
  WL.hint = text(f, T.FONTS.rows, T.SIZE.small, C.dim)
  WL.hint:SetText('Open ClassIntel any time with /classintel. How to play, Roles and Gear come in later test packages.')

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
  tl:SetText("Don't show this again")
  tick:SetScript('OnClick', function()
    WL.SetTick(not WL.ticked)
    S.SetWelcomeSeen(WL.ticked)
  end)
  WL.tick = tick
  local closeB = W.TabButton(f, 'Close')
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
