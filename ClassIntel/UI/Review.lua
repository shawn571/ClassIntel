local ADDON, CI = ...
-- ClassIntel / UI / Review.lua                                                                      (D-039)
--
-- The text review (standing orders A-8f, D-039): every ready page's text as the player sees it, for the user's
-- Claude chat to read in place of screenshots. Review.Pages() opens each ready page in turn, reads the shown text
-- (Home and How to play: their text lines; My kit: every line of the list, not only the rows on screen; the
-- footer), and puts the window back as it was. How to play is read once per situation. Nothing is printed and
-- nothing is stored here: the test build's probe calls it on its check command and saves the result. Out of
-- combat only. P.env.ClassIntelReview is how the probe finds it.
CI = CI or {}
local R = {}
CI.Review = R

local function shown(fs)
  if not fs or not fs.GetText then return nil end
  if fs.IsShown and not fs:IsShown() then return nil end
  local t = fs:GetText()
  if t == nil or t == '' then return nil end
  return tostring(t)
end
local function add(out, s) if s then out[#out + 1] = s end end
-- D-043 fix 5: a source as the screen shows it ("ClassIntel", not its key)
local function label(k) k = k or 'game'; return CI.L.SOURCE_SHORT[k] or k end
local function foot(out)
  local W = CI.Window
  add(out, shown(W.footLeft)); add(out, shown(W.footRight))
end

function R.home()
  local H, out = CI.Home, {}
  add(out, shown(H.head)); add(out, shown(H.who)); add(out, shown(H.spec))
  for _, l in ipairs(CI.SpecPick.Lines(H.pick)) do add(out, l) end          -- D-049
  add(out, shown(H.trainerText))
  for _, k in ipairs({ 'tpHead', 'tpNext', 'tpWhy', 'tpAfter', 'tpNote', 'tpOff', 'tpAll' }) do add(out, H[k] and shown(H[k])) end
  add(out, shown(H.whatsHere))
  for _, key in ipairs(CI.Window.ReadyKeys()) do add(out, H.pageLines[key] and shown(H.pageLines[key])) end
  add(out, shown(H.hint))
  if H.tick and (not H.tick.IsShown or H.tick:IsShown()) then add(out, shown(H.tickLabel)) end
  foot(out)
  return out
end

function R.kit()
  local KP, L, Gl, out = CI.KitPage, CI.L, CI.Glossary, {}
  add(out, shown(KP.head)); add(out, shown(KP.note))
  local saved = KP.filter
  KP.filter = 'all'
  local m = CI.Kit.Current()
  for _, x in ipairs(KP.Lines(m)) do
    local k = x.kind
    if k == 'trainerHead' then add(out, (x.label or L.TRAINER_HEAD) .. (x.note and (' | ' .. x.note) or ''))
    elseif k == 'trainerSub' or k == 'trainerNote' then add(out, x.text)
    elseif k == 'train' then
      add(out, KP.SpellText(x.r) .. ' | ' .. string.format(L.TRAINER_LEVEL, x.r.level) .. ' | ' .. label(x.r.src))
    elseif k == 'role' then add(out, string.upper(Gl.ROLE[x.role] and Gl.ROLE[x.role].label or tostring(x.role)))
    elseif k == 'spell' then
      local a = x.a
      local new = a.new == 'rank' and L.KIT_NEW_RANK or (a.new and L.KIT_NEW or nil)
      add(out, a.name .. (new and (' ' .. new) or '') .. ' | ' .. (a.line or '') .. ' | ' .. label(a.source))
    end
  end
  KP.filter = saved
  foot(out)
  return out
end

local function playOnce(out)
  local PP = CI.PlayPage
  PP.Draw()
  add(out, shown(PP.head)); add(out, shown(PP.based))
  for _, l in ipairs(CI.SpecPick.Lines(PP.pick)) do add(out, l) end          -- D-049
  add(out, shown(PP.variant))
  if PP.idealBox and (not PP.idealBox.IsShown or PP.idealBox:IsShown()) then add(out, shown(PP.ideal)) end
  add(out, shown(PP.sitWhy)); add(out, shown(PP.dropped))
  for i, r in ipairs(PP.steps or {}) do
    if r.button and (not r.button.IsShown or r.button:IsShown()) and r.line then
      add(out, i .. '. ' .. tostring(shown(r.text) or '') .. ' | ' .. label(r.line.source))
    end
  end
  add(out, shown(PP.note))
end

function R.play()
  local Si, L, out = CI.Situation, CI.L, {}
  local keep, last = Si.override, Si.last
  local cur = Si.Current()
  local view = CI.Play.Build(CI.Kit.Current())
  if view.state ~= 'list' then playOnce(out); foot(out); return out end
  for _, key in ipairs(Si.KEYS) do
    Si.override = (key ~= (last and last.key)) and { key = key, from = last and (last.key .. ':' .. last.reason) } or nil
    add(out, '[' .. L.SIT[key] .. (key == cur and ' *' or '') .. ']')
    playOnce(out)
  end
  Si.override, Si.last = keep, last
  CI.PlayPage.Draw()
  foot(out)
  return out
end

--- { version, class, race, level, spec, pages = { [key] = { line, ... } } }, or nil and why.
function R.Pages()
  local P, W = CI.Platform, CI.Window
  if P.InCombat() then return nil, 'combat' end
  local wasShown, wasTab = W.IsShown(), W.Tab()
  if not wasShown then W.Open('home') end
  if not W.IsShown() then return nil, 'window' end
  local p = P.Player()
  local m = CI.Kit.Current()
  local out = { version = P.VERSION, class = p.class, race = p.race, level = p.level,
    spec = m and m.spec and m.spec.name or nil, pages = {} }
  for _, key in ipairs(W.ReadyKeys()) do
    if R[key] and W.Show(key) then
      local ok, v = pcall(R[key])
      out.pages[key] = ok and v or { 'error: ' .. tostring(v) }
    end
  end
  if wasShown then W.Show(wasTab or W.DEFAULT_TAB) else W.Close() end
  return out
end

if CI.Platform and CI.Platform.env then CI.Platform.env.ClassIntelReview = function() return R.Pages() end end
