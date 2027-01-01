local ADDON, CI = ...
-- ClassIntel / UI / SpecPick.lua                                                           (D-049)
--
-- PURPOSE
--   The spec picker, shared by Home and How to play. Display only: a pick changes which steps ClassIntel shows,
--   never the talents (Core/Kit.lua K.Apply).
--     - the question, when the talents point to another tree than the pick: "Your talents point to X. Keep Y or
--       switch?" with two buttons (never cleared silently);
--     - the picker (Home only): one row per spec, its plain line and, where a Forever guide says so, "Recommended
--       for leveling (source)". Shown by itself when the talents don't decide (below 10, no points, split), and
--       after a click on "Change spec";
--     - the "Change spec" link, shown whenever the picker is not.
--   SPK.New(pane, withPicker) -> o;  o:Draw(m);  o:Place(y, pad, inner) -> y

CI = CI or {}
local P, T, W = CI.Platform, CI.Theme, CI.Window
assert(P and P.UI and T and W and CI.Kit, 'load order: ... UI/Window, Core/Kit, UI/SpecPick')
local UI, K, L = P.UI, CI.Kit, CI.L

local SPK = {}
CI.SpecPick = SPK
SPK.open = false                                    -- "Change spec" was clicked

local function text(parent, size, color)
  local fs = UI.Text(parent, T.FONTS.rows, size)
  if fs then
    fs:SetJustifyH('LEFT')
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
  return fs
end

local function guideOf(class, key)
  local d = CI.Data.PLAY and CI.Data.PLAY[class]
  return d and d.GUIDES and d.GUIDES[key] or nil
end

--- The tag of a spec: "Recommended for leveling (Method, Warcraft Tavern)." or nil.
function SPK.Tag(class, specKey)
  local s = CI.Data.SPEC_LINES and CI.Data.SPEC_LINES[class] and CI.Data.SPEC_LINES[class][specKey]
  if not (s and s.rec) then return nil end
  local names = {}
  for _, g in ipairs(s.rec) do local gd = guideOf(class, g); if gd then names[#names + 1] = gd.name end end
  if #names == 0 then return nil end
  local f = s.recFor == 'solo' and L.PICK_REC_SOLO or s.recFor == 'group' and L.PICK_REC_GROUP or L.PICK_REC
  return string.format(f, table.concat(names, ', '))
end

--- The guide's own advice for a class without a single recommended spec, or nil.
function SPK.GuideSays(class)
  local g = CI.Data.SPEC_GUIDE_SAYS and CI.Data.SPEC_GUIDE_SAYS[class]
  local gd = g and guideOf(class, g.guide)
  return gd and string.format(L.PICK_GUIDE_SAYS, gd.name, g.text) or nil
end

--- What the picker shows for a model: { ask, picker, change } booleans.
function SPK.Shows(m, withPicker)
  local raw = m.talentSpec or m.spec or {}
  local can = m.supported and raw.state ~= 'unreadable' and K.SpecsOf(m.player.class) ~= nil
  local picker = withPicker and can and ((K.PICK_STATES[raw.state] and not (m.spec and m.spec.picked)) or SPK.open) or false
  return { ask = m.ask ~= nil, picker = picker == true, change = can and not picker }
end

local function tip(owner, lines) UI.Tooltip(owner, lines, 'below') end

function SPK.New(pane, withPicker)
  local C = T.C
  local o = { pane = pane, withPicker = withPicker, rows = {} }
  o.ask = text(pane, T.SIZE.small, C.gold)
  o.keep = W.TabButton(pane, '')
  o.switch = W.TabButton(pane, '')
  o.keep.button:SetScript('OnClick', function() if o.m and o.m.ask then K.KeepPick(o.m.ask.found) end end)
  o.switch.button:SetScript('OnClick', function() SPK.open = false; K.SwitchToTalents() end)
  o.keep.button:SetScript('OnEnter', function(self) tip(self, { { text = L.PICK_KEEP_TIP } }) end)
  o.switch.button:SetScript('OnEnter', function(self) tip(self, { { text = L.PICK_SWITCH_TIP } }) end)
  o.keep.button:SetScript('OnLeave', function() UI.HideTooltip() end)
  o.switch.button:SetScript('OnLeave', function() UI.HideTooltip() end)
  o.change = UI.Create('Button', pane)
  o.changeText = text(o.change, T.SIZE.small, C.accent)
  o.changeText:SetPoint('TOPLEFT', o.change, 'TOPLEFT', 0, 0)
  o.changeText:SetText(L.PICK_CHANGE)
  o.change:SetScript('OnClick', function()
    SPK.open = true
    if W.Tab() ~= 'home' then W.Show('home') else W.Redraw() end
  end)
  o.change:SetScript('OnEnter', function(self) tip(self, { { text = L.PICK_CHANGE }, { text = L.PICK_SPEC_TIP } }) end)
  o.change:SetScript('OnLeave', function() UI.HideTooltip() end)
  if withPicker then
    o.titleBox = UI.Create('Button', pane)
    o.title = text(o.titleBox, T.SIZE.small, C.soft)
    o.title:SetPoint('TOPLEFT', o.titleBox, 'TOPLEFT', 0, 0)
    o.titleBox:SetScript('OnEnter', function(self) tip(self, { { text = L.PICK_SPEC_TIP } }) end)
    o.titleBox:SetScript('OnLeave', function() UI.HideTooltip() end)
    o.says = text(pane, T.SIZE.small, C.muted)
    for i = 1, 3 do
      local r = { b = W.TabButton(pane, ''), line = text(pane, T.SIZE.small, C.soft) }
      r.b.button:SetSize(110, T.TAB_H + 4)
      r.b.button:SetScript('OnClick', function() if r.key then SPK.open = false; K.SetPick(r.key) end end)
      r.b.button:SetScript('OnEnter', function(self) if r.tip then tip(self, r.tip) end end)
      r.b.button:SetScript('OnLeave', function() UI.HideTooltip() end)
      o.rows[i] = r
    end
  end
  function o:Draw(m)
    self.m = m
    local s = SPK.Shows(m, self.withPicker)
    self.shows = s
    if s.ask then
      local a = m.ask
      self.ask:SetText(string.format(L.PICK_ASK, a.foundName, a.pickName)); self.ask:Show()
      self.keep.label:SetText(string.format(L.PICK_KEEP, a.pickName))
      self.switch.label:SetText(string.format(L.PICK_SWITCH, a.foundName))
      for _, b in ipairs({ self.keep, self.switch }) do
        b.button:SetSize(24 + string.len(b.label:GetText() or '') * 7, T.TAB_H + 4); b.button:Show()
      end
    else
      self.ask:Hide(); self.keep.button:Hide(); self.switch.button:Hide()
    end
    if s.change then self.change:Show() else self.change:Hide() end
    if self.withPicker then
      local class = m.player.class
      local specs = K.SpecsOf(class) or {}
      if s.picker then self.titleBox:Show() else self.titleBox:Hide() end
      self.title:SetText(L.PICK_TITLE)
      local says = s.picker and SPK.GuideSays(class) or nil
      self.says:SetText(says or ''); if says then self.says:Show() else self.says:Hide() end
      for i, r in ipairs(self.rows) do
        local sp = specs[i]
        if s.picker and sp then
          local sl = CI.Data.SPEC_LINES[class] and CI.Data.SPEC_LINES[class][sp.key] or {}
          local tag = SPK.Tag(class, sp.key)
          r.key = sp.key
          r.b.label:SetText(sp.name)
          r.b.Set(m.spec and m.spec.state == 'found' and m.spec.key == sp.key)
          r.line:SetText((sl.line or '') .. (tag and (' ' .. tag) or ''))
          r.tip = { { text = sp.name }, { text = sl.line or '' } }
          local s2 = CI.Data.SPEC_LINES[class][sp.key]
          for _, g in ipairs(s2 and s2.rec or {}) do
            local gd = guideOf(class, g)
            if gd then r.tip[#r.tip + 1] = { text = string.format(L.PLAY_TIP_GUIDE, gd.name, gd.url), r = 0.65, g = 0.66, b = 1 } end
          end
          r.b.button:Show(); r.line:Show()
        else
          r.key = nil; r.b.button:Hide(); r.line:Hide()
        end
      end
    end
  end
  function o:Place(y, pad, inner)
    local function place(fs, x, width, size, gap)
      fs:ClearAllPoints(); fs:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', x, -y); fs:SetWidth(width)
      local h = UI.TextHeight(fs, width, size)
      fs:SetHeight(h)
      y = y + h + gap
      return h
    end
    local s = self.shows or {}
    if s.ask then
      place(self.ask, pad, inner, T.SIZE.small, 4)
      self.keep.button:ClearAllPoints(); self.keep.button:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', pad, -y)
      self.switch.button:ClearAllPoints()
      self.switch.button:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', pad + (self.keep.button:GetWidth() or 100) + 6, -y)
      y = y + T.TAB_H + 12
    end
    if s.picker then
      self.titleBox:ClearAllPoints(); self.titleBox:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', pad, -y)
      self.title:SetWidth(inner)
      local h = UI.TextHeight(self.title, inner, T.SIZE.small)
      self.title:SetHeight(h); self.titleBox:SetSize(inner, h)
      y = y + h + 6
      if self.says:IsShown() then place(self.says, pad, inner, T.SIZE.small, 6) end
      local bw = 110
      for _, r in ipairs(self.rows) do
        if r.b.button:IsShown() then
          r.b.button:ClearAllPoints(); r.b.button:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', pad, -y)
          local top = y
          y = y + 3
          place(r.line, pad + bw + 10, inner - bw - 10, T.SIZE.small, 0)
          y = math.max(top + T.TAB_H + 4, y) + 6
        end
      end
      y = y + 6
    elseif s.change then
      self.change:ClearAllPoints(); self.change:SetPoint('TOPLEFT', self.pane, 'TOPLEFT', pad, -y)
      self.changeText:SetWidth(inner)
      local h = UI.TextHeight(self.changeText, inner, T.SIZE.small)
      self.changeText:SetHeight(h); self.change:SetSize(math.min(inner, 120), h)
      y = y + h + 8
    end
    return y
  end
  return o
end

--- Shown lines for the text review (UI/Review.lua).
function SPK.Lines(o)
  local out = {}
  if not o or not o.shows then return out end
  if o.shows.ask then
    out[#out + 1] = o.ask:GetText()
    out[#out + 1] = 'Buttons: ' .. (o.keep.label:GetText() or '') .. ' / ' .. (o.switch.label:GetText() or '')
  end
  if o.shows.picker then
    out[#out + 1] = o.title:GetText()
    if o.says:IsShown() then out[#out + 1] = o.says:GetText() end
    for _, r in ipairs(o.rows) do
      if r.key then out[#out + 1] = 'Button ' .. (r.b.label:GetText() or '') .. ': ' .. (r.line:GetText() or '') end
    end
  elseif o.shows.change then out[#out + 1] = 'Link: ' .. L.PICK_CHANGE end
  return out
end
