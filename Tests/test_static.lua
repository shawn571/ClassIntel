-- ClassIntel / Tests / test_static.lua: rules checked on the shipped files (no client needed)
local T, F, root = ...

local function read(path) local f = assert(io.open(path, 'rb')); local s = f:read('*a'); f:close(); return s end
local function tocFiles(folder)
  local out = {}
  for line in read(root .. '/' .. folder .. '/' .. folder .. '.toc'):gmatch('[^\n]+') do
    if line ~= '' and not line:find('^#') then out[#out + 1] = folder .. '/' .. line end
  end
  return out
end
local SHIPPED = {}
for _, folder in ipairs({ 'ClassIntel', 'ClassIntelCheck' }) do
  for _, f in ipairs(tocFiles(folder)) do SHIPPED[#SHIPPED + 1] = f end
  SHIPPED[#SHIPPED + 1] = folder .. '/' .. folder .. '.toc'
  SHIPPED[#SHIPPED + 1] = folder .. '/README.txt'
end

T.describe('static: files', function()
  T.it('every TOC file exists, is ASCII with LF endings', function()
    for _, f in ipairs(SHIPPED) do
      local s = read(root .. '/' .. f)
      T.falsy(s:find('\r', 1, true), f .. ' has CR')
      T.falsy(s:find('[\128-\255]'), f .. ' is not ASCII')
    end
  end)
  T.it('both TOCs say Interface 16001, 16002 (live and the 1.60.2 PTR, D-033) and the same version', function()
    local a = read(root .. '/ClassIntel/ClassIntel.toc')
    local b = read(root .. '/ClassIntelCheck/ClassIntelCheck.toc')
    for _, toc in ipairs({ a, b }) do
      local line = toc:match('## Interface:([^\n]*)')
      T.truthy(line, 'an Interface line')
      local seen = {}
      for n in line:gmatch('[^,]+') do
        n = n:match('^%s*(.-)%s*$')
        T.truthy(n:match('^%d%d%d%d%d$'), 'a 5-digit number: ' .. n); T.falsy(seen[n], 'listed twice: ' .. n); seen[n] = true
      end
      T.truthy(seen['16001'], 'live 16001'); T.truthy(seen['16002'], 'PTR 16002')
    end
    T.eq(a:match('## Interface:([^\n]*)'), b:match('## Interface:([^\n]*)'))
    local va, vb = a:match('## Version: (%S+)'), b:match('## Version: (%S+)')
    T.eq(va, vb)
    T.truthy(read(root .. '/ClassIntel/Platform/Platform.lua'):find("P.VERSION = '" .. va .. "'", 1, true), 'Platform VERSION = TOC')
    T.truthy(read(root .. '/ClassIntelCheck/Util.lua'):find("NS.VERSION = '" .. va .. "'", 1, true), 'check VERSION = TOC')
  end)
  T.it('ClassIntel saves per character only (D-002 Q-08)', function()
    local a = read(root .. '/ClassIntel/ClassIntel.toc')
    T.truthy(a:find('## SavedVariablesPerCharacter: ClassIntelCharDB', 1, true))
    T.falsy(a:find('## SavedVariables:', 1, true))
  end)
end)

-- display only (NFR-01): nothing in shipped code acts for the player
local FORBIDDEN = { 'CastSpell', 'CastSpellByName', 'CastSpellByID', 'UseAction', 'UseItemByName', 'TargetUnit',
  'AssistUnit', 'RunMacro', 'RunMacroText', 'BuyMerchantItem', 'PickupSpell', 'PlaceAction', 'SetBinding', 'SecureActionButtonTemplate',
  'SecureHandlerStateTemplate', 'EquipItemByName', 'LearnTalent', 'C_Traits.PurchaseRank', 'CommitConfig', 'SendChatMessage', 'BuyTrainerService', 'SetTrainerServiceTypeFilter' }

T.describe('static: display only', function()
  T.it('no call that acts for the player', function()
    for _, f in ipairs(SHIPPED) do
      if f:match('%.lua$') then
        local s = read(root .. '/' .. f):gsub('%-%-[^\n]*', '')
        for _, w in ipairs(FORBIDDEN) do T.falsy(s:find(w, 1, true), f .. ' uses ' .. w) end
      end
    end
  end)
  T.it('never calls C_SpecializationInfo.GetTalentInfo (errors and taints on 1.60.1)', function()
    for _, f in ipairs(SHIPPED) do
      if f:match('%.lua$') then
        local s = read(root .. '/' .. f):gsub('%-%-[^\n]*', '')
        T.falsy(s:find("'C_SpecializationInfo',%s*'GetTalentInfo'"), f)
        T.falsy(s:find('C_SpecializationInfo%.GetTalentInfo'), f)
        T.falsy(s:find('GetTalentInfo%s*%('), f)
      end
    end
  end)
  T.it('no Blizzard template in CreateFrame', function()
    for _, f in ipairs(SHIPPED) do
      if f:match('%.lua$') then
        local s = read(root .. '/' .. f):gsub('%-%-[^\n]*', '')
        T.falsy(s:find('Template', 1, true), f .. ' names a template')
      end
    end
  end)
  T.it('ClassIntel UI and Core touch no game global directly (Platform only)', function()
    for _, f in ipairs(SHIPPED) do
      if f:match('^ClassIntel/UI/') or f:match('^ClassIntel/Core/') then
        local s = read(root .. '/' .. f):gsub('%-%-[^\n]*', '')
        for _, g in ipairs({ 'CreateFrame', 'UIParent', 'GameTooltip', '_G', 'DEFAULT_CHAT_FRAME', 'UnitClass', 'UnitLevel' }) do
          T.falsy(s:find('%f[%w_]' .. g .. '%f[^%w_]'), f .. ' names ' .. g)
        end
      end
    end
  end)
end)

T.describe('static: privacy (public repo)', function()
  T.it('no GUID-shaped text and no saved-variable files in the repo', function()
    local p = io.popen('cd "' .. root .. '" && git ls-files --cached --others --exclude-standard')
    for path in p:lines() do
      T.falsy(path:find('SavedVariables', 1, true) and path:match('%.lua$') and not path:find('^Tests/'), 'saved file in repo: ' .. path)
      T.falsy(path:find('^WTF/'), path)
      if path:match('%.lua$') or path:match('%.md$') or path:match('%.txt$') or path:match('%.toc$') then
        local s = read(root .. '/' .. path)
        if path ~= 'Tests/helpers/fakeclient.lua' then T.falsy(s:find('Player%-%d+%-%x%x%x%x%x%x%x%x'), 'GUID in ' .. path) end
      end
    end
    p:close()
  end)
end)

T.describe('static: /reload is enough (D-003)', function()
  T.it('no shipped file tells the player to restart the client', function()
    for _, f in ipairs(SHIPPED) do T.falsy(read(root .. '/' .. f):lower():find('restart', 1, true), f .. ' says restart') end
  end)
end)

T.describe('static: trainer fields (D-005 / D-006)', function()
  T.it('the probe never calls a trainer field "category" (it is the icon ID)', function()
    for _, f in ipairs({ 'ClassIntelCheck/Checks.lua', 'ClassIntelCheck/Run.lua' }) do
      T.falsy(read(root .. '/' .. f):find('category', 1, true), f .. ' says category')
    end
  end)
end)
