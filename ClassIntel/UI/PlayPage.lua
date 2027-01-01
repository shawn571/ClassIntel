local ADDON, CI = ...
-- ClassIntel / UI / PlayPage.lua                                                           (M3)
--
-- PURPOSE
--   The "How to play" page (UI_Mockups.md section 3): the top line, where the list comes from, the situation
--   chips (D-020: picked for the player out of combat, with why; a click picks another), up to 7 numbered steps, each with its source (sim or guide),
--   and a line saying how many spells of the level 60 list come later. At 60 with BiSIntel: a button to open it.
--   Every line wraps at the page's width and sits below the one before. Hover a step: its source and the glossary
--   words in it. Frames only through Platform/UI; nothing here acts for the player (NFR-01).
--   D-019: a gold note on what the steps lack at this level (hover: what it does, how to get it, the source), and
--   a "Show the ideal rotation" toggle that lists the ideal steps, the ones not learned yet marked.
--     PP.Build(pane, head)   PP.Draw()   PP.Sources()   PP.view (what Core/Play built; tests)

CI = CI or {}
local P, T, W = CI.Platform, CI.Theme, CI.Window
assert(P and P.UI and T and W and CI.Play and CI.Glossary, 'load order: ... UI/Window, Core/Play, UI/PlayPage')
local UI, Pl, Gl, G, L = P.UI, CI.Play, CI.Glossary, P.Game, CI.L

local PP = {}
CI.PlayPage = PP

local function text(parent, size, color, justify)
  local fs = UI.Text(parent, T.FONTS.rows, size)
  if fs then
    fs:SetJustifyH(justify or 'LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

local function stepTip(owner, line)
  local tip = { { text = line.text } }
  if line.source == 'sim' then tip[#tip + 1] = { text = L.PLAY_TIP_SIM, r = 0.65, g = 0.66, b = 1 }
  elseif line.guide then tip[#tip + 1] = { text = string.format(line.guide.group and L.PLAY_TIP_GUIDE_GROUP or L.PLAY_TIP_GUIDE, line.guide.name, line.guide.url), r = 0.65, g = 0.66, b = 1 } end
  if line.note then tip[#tip + 1] = { text = line.note, r = 1, g = 0.82, b = 0 } end
  tip[#tip + 1] = { text = Gl.SOURCES[line.source], r = 0.6, g = 0.61, b = 0.65 }
  local m = CI.Kit.Current()
  for _, g in ipairs(Gl.Find(line.text, m.player and m.player.class)) do
    tip[#tip + 1] = { text = string.format(L.TERM_LINE, g.term, g.text) }
  end
  UI.Tooltip(owner, tip, 'below')
end

local function makeStep(pane)
  local C = T.C
  local b = UI.Create('Button', pane)
  local r = { button = b }
  r.num = text(b, T.SIZE.text, C.accent, 'RIGHT')
  r.num:SetPoint('TOPLEFT', b, 'TOPLEFT', 0, 0); r.num:SetWidth(18)
  r.text = text(b, T.SIZE.text, C.text)
  r.text:SetPoint('TOPLEFT', b, 'TOPLEFT', 26, 0)
  r.source = text(b, T.SIZE.tiny, C.dim, 'RIGHT')
  r.source:SetPoint('TOPRIGHT', b, 'TOPRIGHT', 0, -1); r.source:SetWidth(44)
  b:SetScript('OnEnter', function(self) if r.line then stepTip(self, r.line) end end)
  b:SetScript('OnLeave', function() UI.HideTooltip() end)
  return r
end

function PP.Build(pane, head)
  local C = T.C
  PP.pane, PP.head = pane, head
  PP.based = text(pane, T.SIZE.small, C.muted)
  PP.variant = text(pane, T.SIZE.small, C.gold)
  PP.pick = CI.SpecPick.New(pane, false)               -- D-049: the question and the Change spec link
  -- D-019: the gold note on what the steps lack, with its tooltip, and the ideal-rotation toggle
  PP.idealBox = UI.Create('Button', pane)
  PP.ideal = text(PP.idealBox, T.SIZE.small, C.gold)
  PP.ideal:SetPoint('TOPLEFT', PP.idealBox, 'TOPLEFT', 0, 0)
  PP.idealBox:SetScript('OnEnter', function(self)
    local v, m = PP.view or {}, CI.Kit.Current()
    UI.Tooltip(self, CI.Ideal.Tip(v.items, m.player and m.player.class, v.noWand), 'below')
  end)
  PP.idealBox:SetScript('OnLeave', function() UI.HideTooltip() end)
  PP.idealToggle = W.TabButton(pane, L.PLAY_IDEAL_SHOW)
  PP.idealToggle.button:SetSize(16 + string.len(L.PLAY_IDEAL_SHOW) * 7, T.TAB_H)
  PP.idealToggle.button:SetScript('OnClick', function() Pl.showIdeal = not Pl.showIdeal; PP.Draw() end)
  PP.idealToggle.button:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = L.PLAY_IDEAL_SHOW }, { text = L.PLAY_IDEAL_TIP } }, 'below') end)
  PP.idealToggle.button:SetScript('OnLeave', function() UI.HideTooltip() end)
  -- D-020: the situation chips, the line that says why one was picked, and the steps left out of a short fight
  PP.sits = {}
  for _, key in ipairs(CI.Situation.KEYS) do
    local o = W.TabButton(pane, L.SIT[key])
    o.button:SetSize(16 + string.len(L.SIT[key]) * 7, T.TAB_H)
    o.button:SetScript('OnClick', function() CI.Situation.Choose(key); PP.Draw() end)
    o.button:SetScript('OnEnter', function(self)
      UI.Tooltip(self, { { text = L.SIT[key] }, { text = L.SIT_TIP[key] }, { text = L.SIT_PICK_TIP } }, 'below')
    end)
    o.button:SetScript('OnLeave', function() UI.HideTooltip() end)
    PP.sits[key] = o
  end
  PP.sitWhy = text(pane, T.SIZE.small, C.muted)
  PP.dropped = text(pane, T.SIZE.small, C.muted)
  PP.modes = {}
  for _, key in ipairs({ 'cat', 'bear' }) do
    local o = W.TabButton(pane, L.PLAY_MODE[key])
    o.button:SetSize(math.max(70, 16 + string.len(L.PLAY_MODE[key]) * 7), T.TAB_H)
    o.button:SetScript('OnClick', function() Pl.mode = key; Pl.modeSit = PP.view and PP.view.sit; PP.Draw() end)
    o.button:SetScript('OnEnter', function(self) UI.Tooltip(self, { { text = L.PLAY_MODE[key] }, { text = L.PLAY_MODE_TIP[key] } }, 'below') end)
    o.button:SetScript('OnLeave', function() UI.HideTooltip() end)
    PP.modes[key] = o
  end
  PP.steps = {}
  PP.note = text(pane, T.SIZE.small, C.muted)
  local bis = W.TabButton(pane, L.PLAY_BIS_BUTTON)
  bis.button:SetSize(120, T.TAB_H + 4)
  bis.button:SetScript('OnClick', function()
    if not G.OpenBiSIntel() then PP.note:SetText(L.PLAY_BIS .. ' ' .. L.PLAY_BIS_TYPE); PP.Layout() end
  end)
  PP.bis = bis
end

local function paneWidth()
  local w = PP.pane.GetWidth and PP.pane:GetWidth()
  if (not w or w <= 0) and W.frame then w = (W.frame:GetWidth() or T.WINDOW.w) - 2 end
  return w or (T.WINDOW.w - 2)
end

function PP.Layout()
  local pad = T.PAD
  local inner = paneWidth() - 2 * pad
  local y = 10
  local function place(fs, x, width, size, gap)
    fs:ClearAllPoints(); fs:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', x, -y); fs:SetWidth(width)
    local h = UI.TextHeight(fs, width, size)
    fs:SetHeight(h)
    y = y + h + gap
    return h
  end
  place(PP.head, pad, inner, T.SIZE.text, 6)
  if PP.based:IsShown() then place(PP.based, pad, inner, T.SIZE.small, 8) end
  y = PP.pick:Place(y, pad, inner)
  if PP.variant:IsShown() then place(PP.variant, pad, inner, T.SIZE.small, 8) end
  if PP.idealBox:IsShown() then
    PP.idealBox:ClearAllPoints(); PP.idealBox:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', pad, -y)
    PP.ideal:SetWidth(inner)
    local h = UI.TextHeight(PP.ideal, inner, T.SIZE.small)
    PP.ideal:SetHeight(h); PP.idealBox:SetSize(inner, h)
    y = y + h + 8
  end
  local v = PP.view or {}
  local x, any = pad, false
  for _, key in ipairs(CI.Situation.KEYS) do                     -- the chips, wrapped to the page's width
    local b = PP.sits[key].button
    if b:IsShown() then
      local bw = b:GetWidth() or 90
      if any and x + bw > pad + inner then x = pad; y = y + T.TAB_H + 4 end
      b:ClearAllPoints(); b:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', x, -y)
      x = x + bw + 2; any = true
    end
  end
  if any then y = y + T.TAB_H + 6 end
  if PP.sitWhy:IsShown() then place(PP.sitWhy, pad, inner, T.SIZE.small, 8) end
  x, any = pad, false
  for _, key in ipairs({ 'cat', 'bear' }) do
    local o = PP.modes[key]
    if o.button:IsShown() then
      o.button:ClearAllPoints(); o.button:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', x, -y)
      x = x + (o.button:GetWidth() or 90) + 2
      any = true
    end
  end
  local tg = PP.idealToggle.button
  if tg:IsShown() then
    tg:ClearAllPoints()
    local tw = tg:GetWidth() or 160
    if any and x + tw <= pad + inner then tg:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', x + 8, -y)
    else
      if any then y = y + T.TAB_H + 4 end
      tg:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', pad, -y); any = true
    end
  end
  if any then y = y + T.TAB_H + 10 end
  if PP.bis.button:IsShown() then
    PP.bis.button:ClearAllPoints(); PP.bis.button:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', pad, -y)
    y = y + T.TAB_H + 12
  end
  for _, r in ipairs(PP.steps) do
    if r.button:IsShown() then
      local tw = inner - 26 - 52
      r.text:SetWidth(tw)
      local h = math.max(T.ROW_H - 4, UI.TextHeight(r.text, tw, T.SIZE.text))
      r.text:SetHeight(h)
      r.button:ClearAllPoints(); r.button:SetPoint('TOPLEFT', PP.pane, 'TOPLEFT', pad, -y)
      r.button:SetSize(inner, h)
      y = y + h + 8
    end
  end
  if PP.dropped:IsShown() then y = y + 4; place(PP.dropped, pad, inner, T.SIZE.small, 6) end
  if PP.note:IsShown() then y = y + 4; place(PP.note, pad, inner, T.SIZE.small, 6) end
  PP.height = y
  return y
end

function PP.Sources()
  local seen = { game = true }
  for _, l in ipairs(PP.view and PP.view.lines or {}) do seen[l.source] = true end
  if PP.dropped and PP.dropped:IsShown() then seen.sim = true end           -- D-020: the short-fight line
  return seen
end

function PP.Draw()
  if not PP.pane then return end
  local m = CI.Kit.Current()
  local v = Pl.Build(m)
  PP.view = v
  PP.head:SetText(L.PAGES.play.line)
  local based
  if v.state == 'unsupported' then based = string.format(L.PLAY_UNSUPPORTED, CI.Data.Supported())
  elseif v.state == 'bis' then based = nil
  elseif v.kind == 'spec' then
    based = string.format(v.guideOnly and L.PLAY_BASED_GUIDE or L.PLAY_BASED, tostring(v.specName), tostring(v.level))
    if v.test then based = based .. ' ' .. string.format(L.PLAY_BASED_TEST, tostring(v.specName)) end
    if m.spec and m.spec.picked then based = based .. ' ' .. L.PLAY_PICKED end
  elseif v.kind == 'starter' then based = L.PLAY_STARTER
  else based = L.PLAY_NOSPEC end
  PP.based:SetText(based or '')
  PP.pick:Draw(m)
  if based then PP.based:Show() else PP.based:Hide() end
  local vt
  if v.state == 'list' and v.variantLabel then vt = string.format(L.PLAY_VARIANT, v.variantLabel) end
  if v.state == 'list' and v.change then
    local c = string.format(v.change.verb == 'gained' and L.PLAY_CHANGE_GAINED or L.PLAY_CHANGE_LOST, v.change.talent)
    vt = vt and (c .. ' ' .. vt) or c
  end
  if v.showIdeal then vt = L.PLAY_IDEAL_HEAD end
  PP.variant:SetText(vt or '')
  if vt then PP.variant:Show() else PP.variant:Hide() end
  local it = v.state == 'list' and not v.showIdeal and CI.Ideal.Text(v.items, v.noWand) or nil
  PP.ideal:SetText(it or '')
  if it then PP.idealBox:Show() else PP.idealBox:Hide() end
  local canIdeal = v.state == 'list' and v.kind == 'spec' and v.ideal ~= nil
  if canIdeal then PP.idealToggle.button:Show() else PP.idealToggle.button:Hide() end
  PP.idealToggle.Set(v.showIdeal == true)
  PP.idealToggle.label:SetText(v.showIdeal and L.PLAY_IDEAL_HIDE or L.PLAY_IDEAL_SHOW)
  for key, o in pairs(PP.sits) do
    if v.state == 'list' then o.button:Show() else o.button:Hide() end
    o.Set(key == v.sit)
  end
  local why
  if v.state == 'list' then
    why = v.sitOver and string.format(L.SIT_OVER, L.SIT[v.sit]) or L.SIT_WHY[v.sitReason]
  end
  PP.sitWhy:SetText(why or '')
  if why then PP.sitWhy:Show() else PP.sitWhy:Hide() end
  local drop, seen = {}, {}
  for _, n in ipairs(v.state == 'list' and v.dropped or {}) do
    if not seen[n] then seen[n] = true; drop[#drop + 1] = n end
  end
  local dt = #drop > 0 and string.format(L.SIT_DROPPED, table.concat(drop, ', ')) or nil
  PP.dropped:SetText(dt or '')
  if dt then PP.dropped:Show() else PP.dropped:Hide() end
  local modes = v.state == 'list' and v.toggle and Pl.MODES[v.toggle] or {}
  for key, o in pairs(PP.modes) do
    local on = modes[1] == key or modes[2] == key
    if on then o.button:Show() else o.button:Hide() end
    o.Set(key == v.mode)
  end
  if v.state == 'bis' then PP.bis.button:Show() else PP.bis.button:Hide() end
  while #PP.steps < #v.lines do PP.steps[#PP.steps + 1] = makeStep(PP.pane) end
  for i, r in ipairs(PP.steps) do
    local line = v.lines[i]
    r.line = line
    if line then
      r.num:SetText(i .. '.')
      r.text:SetText(line.missing and (line.text .. ' ' .. L.PLAY_NOT_LEARNED) or line.text)
      local c = line.missing and T.C.dim or T.C.text
      r.text:SetTextColor(c[1], c[2], c[3], c[4] or 1)
      r.source:SetText(L.SOURCE_SHORT[line.source] or line.source); r.button:Show()
    else r.button:Hide() end
  end
  local note
  if v.state == 'bis' then note = L.PLAY_BIS
  elseif v.state == 'list' then
    if #v.lines == 0 then note = L.PLAY_NONE
    elseif v.missing == 1 then note = L.PLAY_MISSING_ONE
    elseif (v.missing or 0) > 1 then note = string.format(L.PLAY_MISSING, v.missing) end
  end
  PP.note:SetText(note or '')
  if note then PP.note:Show() else PP.note:Hide() end
  PP.Layout()
  if CI.Window and CI.Window.RefreshSources and CI.Window.Tab() == 'play' then CI.Window.RefreshSources() end   -- D-043 fix 5
end

W.RegisterPage('play', PP)
