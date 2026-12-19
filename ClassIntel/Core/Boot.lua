local ADDON, CI = ...
-- ClassIntel / Core / Boot.lua                                                             (M1, M2)
--
-- PURPOSE
--   Start-up and commands. ADDON_LOADED opens the saved data; PLAYER_LOGIN registers the commands; combat start
--   and end hide and bring back the window.
--     /classintel            open or close the window (also /ci when no other add-on uses it, D-002 Q-11)
--     /classintel kit | play | roles | gear      open that page
--     /classintel welcome    show the welcome again (M2)
--     /classintel reset      put the window back to its default size and place
--     /classintel version    the version
--     /classintel help       this list

CI = CI or {}
local P, S, W, K, Tr, WL = CI.Platform, CI.Store, CI.Window, CI.Kit, CI.Trainer, CI.Welcome
assert(P and S and W and K and Tr and WL, 'load order: Platform, Core/Store, Core/Kit, Core/Trainer, UI/Window, UI/Welcome, Core/Boot')

local B = {}
CI.Boot = B
B.SHORT = '/ci'

local PAGES = { kit = 'kit', play = 'play', roles = 'roles', gear = 'gear', how = 'play', role = 'roles' }

function B.Help()
  P.Print('/classintel - open or close the window' .. (B.shortSlash and ' (or ' .. B.SHORT .. ')' or ''))
  P.Print('/classintel kit | play | roles | gear - open that page')
  P.Print('/classintel welcome - show the welcome again')
  P.Print('/classintel reset - put the window back in the middle at its normal size')
  P.Print('/classintel version - which version you have')
end

function B.Command(msg)
  local cmd = string.lower(tostring(msg or '')):match('^%s*(%S*)') or ''
  if cmd == '' then W.Toggle(); return 'toggle' end
  if PAGES[cmd] then W.Open(PAGES[cmd]); return 'page' end
  if cmd == 'welcome' then
    if not WL.Open() then P.Print('the welcome opens when combat ends.') end
    return 'welcome'
  end
  if cmd == 'reset' then
    local ok, why = W.ResetGeometry()
    P.Print(ok and 'window put back to its normal size and place.' or ('window: ' .. tostring(why)))
    return 'reset'
  end
  if cmd == 'version' then P.Print('version ' .. P.VERSION); return 'version' end
  B.Help()
  return 'help'
end

--- Is a slash command already used by another add-on? (looks at SLASH_* globals and the game's hash table)
function B.SlashTaken(cmd)
  local env = P.env
  local want = string.lower(cmd)
  local hash = env.hash_SlashCmdList
  if type(hash) == 'table' and (hash[string.upper(cmd)] or hash[want]) then return true end
  for k, v in pairs(env) do
    if type(k) == 'string' and type(v) == 'string' and k:sub(1, 6) == 'SLASH_' and k:sub(1, 16) ~= 'SLASH_CLASSINTEL'
      and string.lower(v) == want then
      return true
    end
  end
  return false
end

function B.RegisterSlash()
  local env = P.env
  if type(env.SlashCmdList) ~= 'table' then P.Unexpected('slash', 'no SlashCmdList'); return false end
  env.SLASH_CLASSINTEL1 = '/classintel'
  B.shortSlash = not B.SlashTaken(B.SHORT)
  if B.shortSlash then env.SLASH_CLASSINTEL2 = B.SHORT end
  env.SlashCmdList.CLASSINTEL = function(msg) B.Command(msg) end
  return true
end

function B.Start()
  P.On('ADDON_LOADED', function(_, name)
    if name == ADDON then S.Open() end
  end)
  P.On('PLAYER_LOGIN', function()
    if not S.IsOpen() then S.Open() end
    B.RegisterSlash()
  end)
  P.On('PLAYER_ENTERING_WORLD', function(_, isInitialLogin, isReload)
    if S.IsOpen() then WL.OnEnterWorld(isInitialLogin, isReload) end
  end)
  P.On('PLAYER_REGEN_DISABLED', function() W.OnCombat(true); WL.OnCombatStart() end)
  P.On('PLAYER_REGEN_ENABLED', function() W.OnCombat(false); WL.OnCombatEnd() end)
  K.Start()
  Tr.Start()
end

B.Start()
