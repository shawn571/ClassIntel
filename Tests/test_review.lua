-- ClassIntel / Tests / test_review.lua: D-039, the text review (every ready page's text, saved by the probe)
local T, F, root = ...
local FU = require('fakeui')

local function session(opts)
  local W = F.new(opts)
  FU.install(W, opts)
  local CI = F.load(W, 'ClassIntel', root)
  W:fire('ADDON_LOADED', 'ClassIntel')
  W:fire('PLAYER_LOGIN')
  return W, CI
end
local function has(list, s) for _, x in ipairs(list or {}) do if x:find(s, 1, true) then return true end end return false end

T.describe('ClassIntel D-039: the text review', function()
  T.it('every ready page is read, Roles and Gear never; the window is put back closed', function()
    local W, CI = session()
    local v = CI.Review.Pages()
    T.truthy(v and v.pages)
    T.truthy(v.pages.home and v.pages.kit and v.pages.play)
    T.falsy(v.pages.roles); T.falsy(v.pages.gear)
    T.eq(v.class, 'PALADIN'); T.eq(v.version, CI.Platform.VERSION)
    T.falsy(CI.Window.IsShown(), 'closed again')
  end)
  T.it('My kit gives every line of the list, not only the rows on screen; each line has its source', function()
    local W, CI = session()
    local kit = CI.Review.Pages().pages.kit
    local n = 0
    for _, x in ipairs(CI.KitPage.Lines(CI.Kit.Current())) do n = n + 1 end
    T.truthy(#kit >= n, #kit .. ' < ' .. n)
    T.truthy(has(kit, 'TRAINER')); T.truthy(has(kit, 'Holy Light |')); T.truthy(has(kit, 'Sources:'))
  end)
  T.it('Home has who you are and the trainer line; How to play is read once per situation, then put back', function()
    local W, CI = session({ level = 30 })
    local v = CI.Review.Pages()
    T.truthy(has(v.pages.home, 'Paladin'), table.concat(v.pages.home, ' / '))
    local sits = 0
    for _, x in ipairs(v.pages.play) do if x:match('^%[') then sits = sits + 1 end end
    T.truthy(sits == 5 or sits == 0, 'five situations, or none when there is no list: ' .. sits)
    T.falsy(CI.Situation.override, 'no situation left chosen')
  end)
  T.it('an open window stays open on its page', function()
    local W, CI = session()
    W:slash('/classintel', 'kit')
    CI.Review.Pages()
    T.truthy(CI.Window.IsShown()); T.eq(CI.Window.Tab(), 'kit')
  end)
  T.it('in combat: nothing is read', function()
    local W, CI = session()
    W.combat = true
    local v, why = CI.Review.Pages()
    T.falsy(v); T.eq(why, 'combat')
  end)
  T.it('the probe saves it per class on /cicheck and /cicheck review, with no names', function()
    local W, CI = session({ class = 'PRIEST', classLoc = 'Priest', level = 12 })
    F.load(W, 'ClassIntelCheck', root)
    W:fire('ADDON_LOADED', 'ClassIntelCheck')
    W:slash('/cicheck', 'review')
    local r = W.env.ClassIntelCheckDB.review
    T.truthy(r and r.PRIEST and r.PRIEST.pages.kit)
    T.falsy(r.PRIEST.name); T.falsy(r.PRIEST.guid)
    T.truthy(has(W.chat, 'review:'))
  end)
  T.it('the release build has no probe name in Review.lua', function()
    local f = assert(io.open(root .. '/ClassIntel/UI/Review.lua', 'rb')); local s = f:read('*a'); f:close()
    T.falsy(s:find('ClassIntelCheck', 1, true)); T.falsy(s:find('/cicheck', 1, true))
  end)
end)
