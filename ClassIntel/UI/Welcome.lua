local ADDON, CI = ...
-- ClassIntel / UI / Welcome.lua                                                            (M2)
--
-- PURPOSE
--   The first-run welcome (FR-WELCOME-1..3, UI_Mockups.md section 1): a small window that says your class, level
--   and spec, lights the page to start with, and opens any page with one click.
--     WL.Open() / WL.Close() / WL.IsShown()     WL.Texts(model) -> { who, spec, start }   WL.StartPage(model)
--   Shown by itself at login (PLAYER_ENTERING_WORLD with isInitialLogin; a /reload does not show it again) until
--   "Don't show this again" is ticked; never in combat: it waits for combat to end (FR-WELCOME-2). /classintel
--   welcome shows it any time. Escape closes it.

CI = CI or {}
local P, T, W, S = CI.Platform, CI.Theme, CI.Window, CI.Store
assert(P and P.UI and T and W and S and CI.Kit and CI.Glossary, 'load order: ... UI/Window, UI/Welcome')
local UI, K, Gl = P.UI, CI.Kit, CI.Glossary

local WL = {}
CI.Welcome = WL
WL.NAME = 'ClassIntelWelcome'
WL.W, WL.H = 380, 232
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
  if sp.state == 'found' then spec = 'Your talents say: ' .. sp.name .. ' (' .. (ROLE_WORD[sp.role] or sp.role) .. ').'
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
end

function WL.SetTick(on)
  WL.ticked = on == true
  if WL.tickMark then if WL.ticked then WL.tickMark:Show() else WL.tickMark:Hide() end end
end

build = function()
  local C = T.C
  local f = UI.Create('Frame')
  if not f then return nil end
  WL.frame = f
  f:Hide()
  f:SetSize(WL.W, WL.H)
  f:SetPoint('CENTER', UI.Screen(), 'CENTER', 0, 80)
  f:SetFrameStrata('DIALOG')
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag('LeftButton')
  f:SetScript('OnDragStart', function(self) self:StartMoving() end)
  f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
  local edge = fill(f, 'BACKGROUND', C.border)
  if edge then edge:SetAllPoints(f) end
  local bg = fill(f, 'BORDER', C.bg)
  if bg then bg:SetPoint('TOPLEFT', f, 'TOPLEFT', 1, -1); bg:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -1, 1) end

  local title = text(f, T.FONTS.title, T.SIZE.title, C.strong)
  title:SetPoint('TOPLEFT', f, 'TOPLEFT', 14, -12)
  title:SetText('Welcome to ClassIntel')
  local close = UI.Create('Button', f)
  close:SetSize(20, 20)
  close:SetPoint('TOPRIGHT', f, 'TOPRIGHT', -8, -8)
  local cx = UI.Texture(close, 'ARTWORK')
  if cx then cx:SetSize(12, 12); cx:SetPoint('CENTER', close, 'CENTER', 0, 0); UI.Icon(cx, T.ICON.close, C.muted) end
  close:SetScript('OnClick', function() WL.Close() end)
  close:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = 'Close' }, { text = 'See this again with /classintel welcome.' } }) end)
  close:SetScript('OnLeave', function() UI.HideTooltip() end)
  WL.closeButton = close

  WL.who = text(f, T.FONTS.rows, T.SIZE.cardName, C.text)
  WL.who:SetPoint('TOPLEFT', f, 'TOPLEFT', 14, -44); WL.who:SetPoint('RIGHT', f, 'RIGHT', -14, 0)
  WL.spec = text(f, T.FONTS.rows, T.SIZE.text, C.soft)
  WL.spec:SetPoint('TOPLEFT', WL.who, 'BOTTOMLEFT', 0, -6); WL.spec:SetPoint('RIGHT', f, 'RIGHT', -14, 0)
  local specHit = UI.Create('Frame', f)
  specHit:SetPoint('TOPLEFT', WL.spec, 'TOPLEFT', 0, 0); specHit:SetSize(WL.W - 28, 30)
  specHit:EnableMouse(true)
  specHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = 'Your spec' }, { text = Gl.Get('spec') }, { text = 'talents: ' .. Gl.Get('talents') } })
  end)
  specHit:SetScript('OnLeave', function() UI.HideTooltip() end)

  WL.startText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  WL.startText:SetPoint('TOPLEFT', f, 'TOPLEFT', 14, -112)
  local start = pageButton(f, 'My kit', WL.StartPage(K.Current()), true)
  start.button:SetPoint('TOPLEFT', f, 'TOPLEFT', 14, -132)
  WL.startButton = start
  local alsoText = text(f, T.FONTS.rows, T.SIZE.small, C.muted)
  alsoText:SetPoint('TOPLEFT', f, 'TOPLEFT', 14, -164)
  alsoText:SetText('Also:')
  WL.pageButtons = {}
  local prev
  for _, def in ipairs({ { 'How to play', 'play' }, { 'Roles', 'roles' }, { 'Gear', 'gear' } }) do
    local o = pageButton(f, def[1], def[2], false)
    o.button:SetSize(86, T.TAB_H)
    if prev then o.button:SetPoint('LEFT', prev, 'RIGHT', 4, 0) else o.button:SetPoint('LEFT', alsoText, 'RIGHT', 8, 0) end
    WL.pageButtons[def[2]] = o
    prev = o.button
  end

  -- "Don't show this again" (FR-WELCOME-3): our own tick box, no template
  local tick = UI.Create('Button', f)
  tick:SetSize(170, 18)
  tick:SetPoint('BOTTOMLEFT', f, 'BOTTOMLEFT', 12, 12)
  local box = fill(tick, 'BORDER', C.switchOn)
  if box then box:SetSize(12, 12); box:SetPoint('LEFT', tick, 'LEFT', 2, 0) end
  local mark = UI.Texture(tick, 'ARTWORK')
  if mark then mark:SetSize(12, 12); mark:SetPoint('LEFT', tick, 'LEFT', 2, 0); UI.Icon(mark, T.ICON.check, C.strong) end
  WL.tickMark = mark
  local tl = text(tick, T.FONTS.rows, T.SIZE.small, C.text)
  tl:SetPoint('LEFT', tick, 'LEFT', 20, 0)
  tl:SetText("Don't show this again")
  tick:SetScript('OnClick', function()
    WL.SetTick(not WL.ticked)
    S.SetWelcomeSeen(WL.ticked)
  end)
  WL.tick = tick
  local hint = text(f, T.FONTS.rows, T.SIZE.tiny, C.dim)
  hint:SetJustifyH('RIGHT')
  hint:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -14, 15)
  hint:SetText('Open any time: /classintel')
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
