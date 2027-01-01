local ADDON, CI = ...
-- ClassIntel / UI / Home.lua                                                               (M2 fix 3, D-011)
--
-- PURPOSE
--   The Home page (D-011 design change): the first tab, and where /classintel always opens. It says your class,
--   level and what your talents point to, a short "what's here", and a button to each page that is ready, each with
--   its one plain line. Every line wraps at the page's width and sits below the one before.
--     H.Build(pane, head)   H.Draw()   H.Texts(model) -> { who, spec, start, lit }   H.Sources()
--     H.TrainerText(player) -> the trainer line (D-012): "3 new spells waiting at your trainer", or what to do; a
--     click opens My kit at its top, where the Trainer section is
--   The welcome is Home's first-run version (it replaces the 0.2.x pop-up): at the first login of a session (not
--   after a /reload) the window opens on Home with a welcome line and "Don't show this again", until that is ticked.
--   /classintel welcome opens it any time. In combat the window waits for combat to end (UI/Window.lua).
--     WL.OnEnterWorld(isInitialLogin, isReload)   WL.Open()   WL.IsShown()   WL.Close()
--   Frames only through Platform/UI; nothing here acts for the player (NFR-01).

CI = CI or {}
local P, T, W, S = CI.Platform, CI.Theme, CI.Window, CI.Store
assert(P and P.UI and T and W and S and CI.Kit and CI.Glossary, 'load order: ... UI/Window, UI/KitPage, UI/Home')
local UI, K, Gl, L, G = P.UI, CI.Kit, CI.Glossary, CI.L, P.Game

local H = {}
CI.Home = H
H.firstRun = false

local function fill(parent, layer, color)
  local t = UI.Texture(parent, layer)
  if t then UI.Fill(t, color) end
  return t
end
local function text(parent, size, color, wrap)
  local fs = UI.Text(parent, T.FONTS.rows, size)
  if fs then
    fs:SetJustifyH('LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(wrap ~= false) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

--- The page to start on (FR-WELCOME-1): How to play from level 10 with a spec, else My kit.
function H.StartPage(m)
  m = m or H.model or K.Current()
  local sp = m and m.spec or {}
  if m and m.supported and sp.state == 'found' and W.Ready('play') then return 'play' end
  return 'kit'
end

function H.Texts(m)
  local p, sp = m.player, m.spec
  local who = string.format(L.WELCOME_WHO, tostring(p.level or '?'), tostring(p.classLoc or p.class or ''))
  local spec
  if sp.state == 'found' and sp.picked then spec = string.format(L.WELCOME_SPEC_PICKED, sp.name)
  elseif sp.state == 'found' then
    if sp.setup then spec = string.format(L.WELCOME_SPEC_SETUP, sp.name, L.ROLE_WORD[sp.setup] or sp.setup)
    else spec = string.format(L.WELCOME_SPEC_FOUND, sp.name, sp.roleText or L.ROLE_WORD[sp.role] or sp.role) end
  elseif sp.state == 'below10' then spec = L.WELCOME_BELOW10
  elseif sp.state == 'none' then spec = L.WELCOME_NONE
  elseif sp.state == 'split' then spec = string.format(L.WELCOME_SPLIT, K.PointsText(sp))
  else spec = L.WELCOME_UNREADABLE end
  if not m.supported then
    return { who = who, spec = spec, start = string.format(L.WELCOME_UNSUPPORTED, CI.Data.Supported()) .. ' '
      .. L.WELCOME_UNSUPPORTED_KIT, lit = false, page = 'kit' }
  end
  local page = H.StartPage(m)
  return { who = who, spec = spec, start = page == 'play' and L.WELCOME_START_PLAY or L.WELCOME_START, lit = true, page = page }
end

--- The trainer line on Home (D-012 UX change), from the same lists as My kit's Trainer section.
function H.TrainerText(player)
  local l = CI.Trainer.Lists(player)
  if not l.has then
    if #l.ready == 1 then return L.HOME_TRAINER_ONE end                     -- D-037: due by our spell data
    if #l.ready > 1 then return string.format(L.HOME_TRAINER_MANY, #l.ready) end
    return L.HOME_TRAINER_VISIT
  end
  if l.changed then return L.HOME_TRAINER_CHANGED end
  if #l.ready == 1 then return L.HOME_TRAINER_ONE end
  if #l.ready > 1 then return string.format(L.HOME_TRAINER_MANY, #l.ready) end
  local n = l.soon[1]
  if n then return string.format(L.HOME_TRAINER_NEXT, CI.KitPage.SpellText(n), n.level) end
  return L.HOME_TRAINER_NOTHING
end

--- Opens My kit at its top ("All", scrolled up), where the Trainer section is.
function H.OpenTrainer()
  local KP = CI.KitPage
  KP.filter, KP.offset = 'all', 0
  H.firstRun = false
  W.Show('kit')
end

function H.Sources()
  local out = { game = true }
  if H.tp or (H.pick and H.pick.shows and H.pick.shows.picker) then out.guide = true end   -- D-049: the plan, the tags
  return out
end

function H.Build(pane, head)
  local C = T.C
  H.pane, H.head, H.LINE = pane, head, head:GetText()
  H.who = text(pane, T.SIZE.cardName, C.text)
  H.spec = text(pane, T.SIZE.text, C.soft)
  local specHit = UI.Create('Frame', pane)
  specHit:SetAllPoints(H.spec)
  specHit:EnableMouse(true)
  specHit:SetScript('OnEnter', function(self)
    UI.Tooltip(self, { { text = L.WELCOME_SPEC_TIP }, { text = Gl.Get('spec') }, { text = Gl.Line('talents') } }, 'below')
  end)
  specHit:SetScript('OnLeave', function() UI.HideTooltip() end)
  H.pick = CI.SpecPick.New(pane, true)                 -- D-049
  local tb = UI.Create('Button', pane)
  H.trainerText = text(tb, T.SIZE.text, C.gold)
  H.trainerText:SetPoint('TOPLEFT', tb, 'TOPLEFT', 0, 0)
  tb:SetScript('OnClick', function() H.OpenTrainer() end)
  tb:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = H.trainerText:GetText() }, { text = L.HOME_TRAINER_TIP } }, 'below') end)
  tb:SetScript('OnLeave', function() UI.HideTooltip() end)
  H.trainer = tb
  -- D-049: the leveling talent plan
  H.tpHead = text(pane, T.SIZE.small, C.gold)
  H.tpNextBox = UI.Create('Button', pane)
  H.tpNext = text(H.tpNextBox, T.SIZE.text, C.text)
  H.tpNext:SetPoint('TOPLEFT', H.tpNextBox, 'TOPLEFT', 0, 0)
  H.tpNextBox:SetScript('OnEnter', function(self)
    local it = H.tp and H.tp.next
    if not it then return end
    local d = CI.Data.PLAY[H.model.player.class]
    local g = d and d.GUIDES and d.GUIDES[H.tp.guide]
    local lines = { { text = it.talent } }
    if it.full then lines[#lines + 1] = { text = string.format(L.TP_FULL_TIP, it.max) } end
    if g then lines[#lines + 1] = { text = string.format(L.PLAY_TIP_GUIDE, g.name, g.url), r = 0.65, g = 0.66, b = 1 } end
    G.SpellTooltip(self, it.id, lines)
  end)
  H.tpNextBox:SetScript('OnLeave', function() UI.HideTooltip() end)
  H.tpWhy = text(pane, T.SIZE.small, C.soft)
  H.tpAfter = text(pane, T.SIZE.small, C.soft)
  H.tpNote = text(pane, T.SIZE.small, C.muted)
  H.tpOff = text(pane, T.SIZE.small, C.muted)
  H.tpAll = text(pane, T.SIZE.small, C.soft)
  H.tpToggle = W.TabButton(pane, L.TP_SHOW)
  H.tpToggle.button:SetSize(16 + string.len(L.TP_HIDE) * 7, T.TAB_H)
  H.tpToggle.button:SetScript('OnClick', function() H.tpOpen = not H.tpOpen; H.Draw() end)
  H.whatsHere = text(pane, T.SIZE.small, C.muted)
  H.whatsHere:SetText(L.HOME_WHATS_HERE)
  H.pageButtons, H.pageLines = {}, {}
  for _, t in ipairs(W.TABS) do
    if t.key ~= 'home' then
      local o = W.TabButton(pane, t.label)
      o.button:SetSize(120, T.TAB_H + 4)
      o.button:SetScript('OnClick', function() H.firstRun = false; W.Show(t.key) end)
      H.pageButtons[t.key] = o
      H.pageLines[t.key] = text(pane, T.SIZE.small, C.soft)
    end
  end
  H.hint = text(pane, T.SIZE.small, C.dim)
  H.hint:SetText(L.WELCOME_HINT)
  -- the first-run tick box: "Don't show this again"
  local tick = UI.Create('Button', pane)
  tick:SetSize(220, 20)
  local box = fill(tick, 'BORDER', C.switchOn)
  if box then box:SetSize(12, 12); box:SetPoint('LEFT', tick, 'LEFT', 2, 0) end
  local mark = UI.Texture(tick, 'ARTWORK')
  if mark then mark:SetSize(12, 12); mark:SetPoint('LEFT', tick, 'LEFT', 2, 0); UI.Icon(mark, T.ICON.check, C.strong) end
  H.tickMark = mark
  local tl = text(tick, T.SIZE.small, C.text, false)
  tl:SetPoint('LEFT', tick, 'LEFT', 20, 0)
  tl:SetWidth(196)
  tl:SetText(L.WELCOME_TICK)
  H.tickLabel = tl
  tick:SetScript('OnClick', function() H.SetTick(not H.ticked); S.SetWelcomeSeen(H.ticked) end)
  H.tick = tick
end

function H.SetTick(on)
  H.ticked = on == true
  if H.tickMark then if H.ticked then H.tickMark:Show() else H.tickMark:Hide() end end
end

local function paneWidth()
  local w = H.pane.GetWidth and H.pane:GetWidth()
  if (not w or w <= 0) and W.frame then w = (W.frame:GetWidth() or T.WINDOW.w) - 2 end
  return w or (T.WINDOW.w - 2)
end

--- Places every line under the one before, each as high as its wrapped text. Returns the height used.
function H.Layout()
  local pad = T.PAD
  local inner = paneWidth() - 2 * pad
  local y = 10
  local function place(fs, x, width, size, gap)
    fs:ClearAllPoints()
    fs:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', x, -y)
    fs:SetWidth(width)
    local h = UI.TextHeight(fs, width, size)
    fs:SetHeight(h)
    y = y + h + gap
    return h
  end
  place(H.head, pad, inner, T.SIZE.text, 12)
  place(H.who, pad, inner, T.SIZE.cardName, 6)
  place(H.spec, pad, inner, T.SIZE.text, 10)
  y = H.pick:Place(y, pad, inner)
  H.trainer:ClearAllPoints(); H.trainer:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', pad, -y)
  H.trainerText:SetWidth(inner)
  local th = UI.TextHeight(H.trainerText, inner, T.SIZE.text)
  H.trainerText:SetHeight(th)
  H.trainer:SetSize(inner, th)
  y = y + th + 14
  if H.tpHead:IsShown() then
    place(H.tpHead, pad, inner, T.SIZE.small, 4)
    H.tpNextBox:ClearAllPoints(); H.tpNextBox:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', pad, -y)
    H.tpNext:SetWidth(inner)
    local nh = UI.TextHeight(H.tpNext, inner, T.SIZE.text)
    H.tpNext:SetHeight(nh); H.tpNextBox:SetSize(inner, nh)
    y = y + nh + 4
    for _, fs in ipairs({ H.tpWhy, H.tpAfter, H.tpNote, H.tpOff }) do
      if fs:IsShown() then place(fs, pad, inner, T.SIZE.small, 4) end
    end
    H.tpToggle.button:ClearAllPoints(); H.tpToggle.button:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', pad, -y)
    y = y + T.TAB_H + 6
    if H.tpAll:IsShown() then place(H.tpAll, pad, inner, T.SIZE.small, 6) end
    y = y + 8
  end
  place(H.whatsHere, pad, inner, T.SIZE.small, 6)
  local bw = 120
  for _, t in ipairs(W.TABS) do
    local o = H.pageButtons[t.key]
    if o then
      local line = H.pageLines[t.key]
      if W.Ready(t.key) then
        o.button:Show(); line:Show()
        o.button:ClearAllPoints(); o.button:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', pad, -y)
        local top = y
        y = y + 3
        local lh = place(line, pad + bw + 10, inner - bw - 10, T.SIZE.small, 0)
        y = math.max(top + T.TAB_H + 4, y) + 8
      else
        o.button:Hide(); line:Hide()
      end
    end
  end
  y = y + 4
  place(H.hint, pad, inner, T.SIZE.small, 10)
  if H.firstRun then
    H.tick:ClearAllPoints(); H.tick:SetPoint('TOPLEFT', H.pane, 'TOPLEFT', pad, -y); H.tick:Show()
    y = y + 24
  else H.tick:Hide() end
  H.height = y
  return y
end

function H.Draw()
  if not H.pane then return end
  local m = K.Current()
  H.model = m
  local t = H.Texts(m)
  H.head:SetText(H.firstRun and L.HOME_FIRST or H.LINE)
  H.who:SetText(t.who)
  H.spec:SetText(t.spec)
  H.pick:Draw(m)
  H.trainerText:SetText(H.TrainerText(m.player))
  H.tp = m.supported and CI.TalentPlan.Build(m) or nil            -- D-049
  local tt = H.tp and CI.TalentPlan.Texts(H.tp, m.player.class) or {}
  local function set(fs, v) fs:SetText(v or ''); if v then fs:Show() else fs:Hide() end end
  set(H.tpHead, tt.head)
  set(H.tpNext, tt.next); if tt.next then H.tpNextBox:Show() else H.tpNextBox:Hide() end
  set(H.tpWhy, tt.why and tt.opens and (tt.why .. ' ' .. tt.opens) or tt.why or tt.opens)
  set(H.tpAfter, tt.after); set(H.tpNote, tt.note); set(H.tpOff, tt.off)
  set(H.tpAll, H.tpOpen and #(tt.all or {}) > 0 and table.concat(tt.all, '\n') or nil)
  if H.tp then H.tpToggle.button:Show() else H.tpToggle.button:Hide() end
  H.tpToggle.Set(H.tpOpen == true)
  H.tpToggle.label:SetText(H.tpOpen and L.TP_HIDE or L.TP_SHOW)
  for key, line in pairs(H.pageLines) do line:SetText(key == t.page and t.start or L.PAGES[key].line) end
  for key, o in pairs(H.pageButtons) do o.Set(key == t.page and t.lit == true) end
  H.startButton = H.pageButtons[t.page]
  H.lit = t.lit == true
  H.SetTick(S.WelcomeSeen())
  H.Layout()
end

W.RegisterPage('home', H)

---------------------------------------------------------------------------
-- the welcome: Home's first-run version
---------------------------------------------------------------------------

local WL = {}
CI.Welcome = WL
WL.DELAY = 3

--- Opens the window on Home with the welcome line and the tick box. False in combat (it opens when combat ends).
function WL.Open()
  H.firstRun = true
  local ok = W.Open('home')
  return ok == true
end

function WL.IsShown() return W.IsShown() and W.Tab() == 'home' and H.firstRun == true end
function WL.Close() H.firstRun = false; W.Close() end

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

function WL.Reset() WL.checked = nil; H.firstRun = false; H.pane = nil; H.ticked = nil end
