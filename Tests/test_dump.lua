-- ClassIntel / Tests / test_dump.lua: D-046, the talent dump (tools/dump_steps.lua) and each situation's own step
local T, F, root = ...
_G.CI_DUMP_ROOT = root
local D = dofile(root .. '/tools/dump_steps.lua')

local LEVELS = { 10, 12, 14, 16, 18, 20, 25, 30, 35, 40, 45, 50, 55, 60 }
local cache = {}
local function run(lv)
  if not cache[lv] then cache[lv] = D.Run(lv, true) end
  return cache[lv]
end
local function row(lv, class, spec, sit)
  for _, r in ipairs(run(lv)) do if r.class == class and r.spec == spec and r.sit == sit then return r end end
end
local function has(r, s) for _, l in ipairs(r.lines) do if l.text:find(s, 1, true) then return true end end return false end

-- D-046: a tab that has no step of its own at a level, and why (the owner's rule: a step specific to it, or a reason)
local REASONS = {
  ['DRUID|feral|multi'] = { to = 15, why = 'Feral opens in Bear Form before Cat Form (20); Swipe comes at 16' },
  ['DRUID|feral_bear|multi'] = { to = 15, why = 'Swipe, the Bear Form spell for several enemies, comes at 16' },
  ['DRUID|restoration|trash'] = { to = 13, why = 'its group heals are the same in every fight; Cure Poison comes at 14' },
  ['DRUID|restoration|boss'] = { to = 13, why = 'its group heals are the same in every fight; Cure Poison comes at 14' },
  ['MAGE|arcane|tough'] = { to = 19, why = 'the Frost Nova step (every situation) is the way out; Blink comes at 20' },
  ['MAGE|fire|tough'] = { to = 19, why = 'the Frost Nova step (every situation) is the way out; Blink comes at 20' },
  ['MAGE|frost|tough'] = { to = 19, why = 'the Frost Nova step (every situation) is the way out; Blink comes at 20' },
  ['PRIEST|discipline|multi'] = { to = 13, why = 'Psychic Scream, the Priest spell for a second enemy, comes at 14' },
  ['PRIEST|holy|multi'] = { to = 13, why = 'Psychic Scream, the Priest spell for a second enemy, comes at 14' },
  ['PRIEST|shadow|multi'] = { to = 13, why = 'Psychic Scream, the Priest spell for a second enemy, comes at 14' },
}

T.describe('D-046: the talent dump (tools/dump_steps.lua)', function()
  T.it('known answers: Feral opens in Bear Form at 15, Cat Form from 20; a full talent tree shows its talent steps', function()
    local r = row(15, 'DRUID', 'feral', 'quest')
    T.truthy(has(r, 'Enrage for rage'), D.Line(r))
    T.truthy(has(row(20, 'DRUID', 'feral', 'quest'), 'Prowl'), D.Line(row(20, 'DRUID', 'feral', 'quest')))
    T.truthy(has(row(30, 'ROGUE', 'combat', 'multi'), 'Blade Flurry'), 'a tier 5 talent at 30')
    T.truthy(D.Line(r):find('^DRUID|feral|quest|1%. '), D.Line(r))
  end)
end)

T.describe('D-046: every situation has a step of its own (or a stated reason), at levels 10 to 60', function()
  T.it('tough, several, trash and boss each show a step Questing does not, unless REASONS says why', function()
    local used = {}
    for _, lv in ipairs(LEVELS) do
      local by = {}
      for _, r in ipairs(run(lv)) do
        local k = r.class .. '|' .. r.spec
        by[k] = by[k] or {}; by[k][r.sit] = r
      end
      for k, s in pairs(by) do
        local q = {}
        for _, l in ipairs(s.quest.lines) do q[l.text] = true end
        for _, sit in ipairs({ 'tough', 'multi', 'trash', 'boss' }) do
          local own = false
          for _, l in ipairs(s[sit].lines) do if not q[l.text] then own = true end end
          local why = REASONS[k .. '|' .. sit]
          local covered = why and lv <= why.to
          if covered then used[k .. '|' .. sit] = true end
          T.truthy(own or covered, lv .. ' ' .. k .. ' ' .. sit .. ': no step of its own: ' .. D.Line(s[sit]))
        end
      end
    end
    for k in pairs(REASONS) do T.truthy(used[k], 'a reason that no longer applies: ' .. k) end
  end)
  T.it('no situation is empty at any level', function()
    for _, lv in ipairs(LEVELS) do
      for _, r in ipairs(run(lv)) do T.truthy(#r.lines > 0, lv .. ' ' .. r.class .. ' ' .. r.spec .. ' ' .. r.sit) end
    end
  end)
end)

-- D-046 build: known answers for each confirmed bug and each owner ruling, read from the talent dump
local function count(r, s) local n = 0; for _, l in ipairs(r.lines) do if l.text:find(s, 1, true) then n = n + 1 end end return n end
local function anywhere(s)
  for _, lv in ipairs(LEVELS) do for _, r in ipairs(run(lv)) do if has(r, s) then return lv .. ' ' .. D.Line(r) end end end
end
T.describe('D-046: the 8 confirmed bugs', function()
  T.it('1: Feral at 10-19 opens the Bear Form steps (Cat Form comes at 20)', function()
    for _, lv in ipairs({ 10, 14, 18 }) do
      local r = row(lv, 'DRUID', 'feral', 'quest')
      T.truthy(has(r, 'Maul'), D.Line(r)); T.falsy(has(r, 'Prowl'))
    end
  end)
  T.it('2: the Warlock pull step shows at 10-19 with Demon Skin', function()
    T.truthy(has(row(14, 'WARLOCK', 'affliction', 'quest'), 'Before you pull: Demon Skin on (Demon Armor from 20)'))
    T.truthy(has(row(20, 'WARLOCK', 'affliction', 'quest'), 'Before you pull: Demon Armor on'))
  end)
  T.it('3: Rogue dungeon steps no longer push out the builder or Evasion', function()
    for _, lv in ipairs({ 30, 45, 60 }) do
      for _, spec in ipairs({ 'assassination', 'combat', 'subtlety' }) do
        local b, t = row(lv, 'ROGUE', spec, 'boss'), row(lv, 'ROGUE', spec, 'tough')
        -- Subtlety from 40: Shank with Boot Knife is its builder
        T.truthy(has(b, 'to build combo points') or has(b, 'makes it give combo points'), D.Line(b))
        T.truthy(has(t, 'Evasion'), D.Line(t))
      end
    end
  end)
  T.it('4: the Priest group step shows on Dungeon trash at 10', function()
    for _, spec in ipairs({ 'discipline', 'holy', 'shadow' }) do
      T.truthy(has(row(10, 'PRIEST', spec, 'trash'), 'let the tank pull'), spec)
    end
  end)
  T.it('5: Shaman Several enemies puts Searing Totem down for Fire Nova until Magma Totem (26)', function()
    for _, spec in ipairs({ 'elemental', 'enhancement', 'restoration' }) do
      T.truthy(has(row(20, 'SHAMAN', spec, 'multi'), 'Searing Totem down first'), spec .. ' 20')
      T.falsy(has(row(30, 'SHAMAN', spec, 'multi'), 'Searing Totem down first'), spec .. ' 30')
    end
  end)
  T.it('6: Bear Form gets its own situation steps', function()
    T.truthy(has(row(30, 'DRUID', 'feral_bear', 'trash'), 'Growl it back'))
    T.truthy(has(row(30, 'DRUID', 'feral_bear', 'tough'), 'leave Bear Form and heal'))
  end)
  T.it('7: Victory Rush from 20', function()
    T.falsy(has(row(18, 'WARRIOR', 'arms', 'quest'), 'Victory Rush'))
    for _, spec in ipairs({ 'arms', 'fury', 'protection' }) do T.truthy(has(row(20, 'WARRIOR', spec, 'quest'), 'Victory Rush right after each kill'), spec) end
  end)
  T.it('8: Rogue poison only from 20 (a level 20 quest on Forever)', function()
    T.truthy(has(row(18, 'ROGUE', 'combat', 'quest'), 'Between fights: eat food or use a bandage.'))
    T.falsy(has(row(18, 'ROGUE', 'combat', 'quest'), 'poison'))
    T.truthy(has(row(20, 'ROGUE', 'combat', 'quest'), 'keep Instant Poison on your weapons'))
  end)
end)

T.describe('D-046: the owner\'s rulings', function()
  T.it('Shaman Chain Lightning: Clearcasting only alone, whenever ready with several enemies and in dungeons', function()
    local q, m = row(40, 'SHAMAN', 'elemental', 'quest'), row(40, 'SHAMAN', 'elemental', 'multi')
    T.truthy(has(q, 'Chain Lightning only when Clearcasting is up'), D.Line(q)); T.falsy(has(q, 'Chain Lightning whenever'))
    T.truthy(has(m, 'Chain Lightning whenever it is ready'), D.Line(m)); T.falsy(has(m, 'only when Clearcasting'))
  end)
  T.it('Mage Several enemies: no Ice Block; Frost Nova, then Arcane Explosion', function()
    for _, spec in ipairs({ 'arcane', 'fire', 'frost' }) do
      local r = row(40, 'MAGE', spec, 'multi')
      T.falsy(has(r, 'Ice Block'), D.Line(r)); T.truthy(has(r, 'then Arcane Explosion while they are frozen'), D.Line(r))
    end
  end)
  T.it('left out: group blessings, Judgement of Wisdom, Cower, Frostfire Bolt', function()
    for _, s in ipairs({ 'Blessing of Kings on each', 'Judgement of Wisdom', 'Cower', 'Frostfire Bolt' }) do T.isnil(anywhere(s), s) end
  end)
  T.it('Warlock: no damage over time on Dungeon trash; Torment off; demon steps only with that demon', function()
    for _, spec in ipairs({ 'affliction', 'demonology', 'destruction' }) do
      local r = row(40, 'WARLOCK', spec, 'trash')
      for _, s in ipairs({ 'Corruption on each', 'Bane of Agony on', 'Siphon Life', 'Wrack' }) do T.falsy(has(r, s), spec .. ': ' .. s) end
      T.truthy(has(r, 'Torment off'), D.Line(r))
    end
    T.truthy(has(row(40, 'WARLOCK', 'affliction', 'quest'), 'Corruption on each'))
  end)
  T.it('Hunter: Growl off in a dungeon; Immolation Trap for every spec, then Explosive Trap; Survival melee', function()
    for _, spec in ipairs({ 'beastmastery', 'marksmanship', 'survival' }) do
      T.truthy(has(row(20, 'HUNTER', spec, 'trash'), 'Growl off'), spec)
      T.truthy(has(row(20, 'HUNTER', spec, 'multi'), 'Immolation Trap where you stand'), spec)
      local r = row(40, 'HUNTER', spec, 'multi')
      T.truthy(has(r, 'Explosive Trap'), D.Line(r)); T.falsy(has(r, 'Immolation Trap where you stand'))
    end
    T.truthy(has(row(20, 'HUNTER', 'survival', 'quest'), 'melee is safe'))
    T.isnil(anywhere('Aspect of the Beast'))
  end)
  T.it('Warrior: Slam by the Forever spell data; Recklessness without the Death Wish talent', function()
    T.truthy(has(row(30, 'WARRIOR', 'arms', 'quest'), 'a 1.5 second cast, every 15 seconds'))
    T.isnil(anywhere('weapon swings'))
    T.truthy(has(row(50, 'WARRIOR', 'arms', 'tough'), 'Recklessness'), D.Line(row(50, 'WARRIOR', 'arms', 'tough')))
  end)
  T.it('Priest: one Fade step', function()
    for _, spec in ipairs({ 'discipline', 'holy', 'shadow' }) do
      for _, sit in ipairs({ 'trash', 'boss' }) do T.eq(count(row(30, 'PRIEST', spec, sit), 'Fade'), 1, spec .. ' ' .. sit) end
    end
  end)
  T.it('a tactic past the 7 steps still shows (Bear Form Swipe at 40)', function()
    T.truthy(has(row(40, 'DRUID', 'feral_bear', 'multi'), 'Swipe'), D.Line(row(40, 'DRUID', 'feral_bear', 'multi')))
  end)
end)

T.describe('D-046: demon steps only with their demon (D-045 tags)', function()
  T.it('a known Spell Lock with no Felhunter, or Torment with no Voidwalker, shows no step', function()
    local all = D.Run(40, true)
    local function r(rows, sit) for _, x in ipairs(rows) do if x.class == 'WARLOCK' and x.spec == 'affliction' and x.sit == sit then return x end end end
    T.truthy(has(r(all, 'trash'), 'Spell Lock'), D.Line(r(all, 'trash')))
    T.truthy(has(r(all, 'trash'), 'Torment off'), D.Line(r(all, 'trash')))
    local none = D.Run(40, true, { ['Summon Felhunter'] = true, ['Summon Voidwalker'] = true })
    T.falsy(has(r(none, 'trash'), 'Spell Lock'), D.Line(r(none, 'trash')))
    T.falsy(has(r(none, 'trash'), 'Torment off'), D.Line(r(none, 'trash')))
  end)
end)

T.describe('D-046: the Paladin and Priest audit rows', function()
  T.it('Holy Paladin gets the Hammer of Justice step on a tough enemy', function()
    T.truthy(has(row(20, 'PALADIN', 'holy', 'tough'), 'Hammer of Justice'), D.Line(row(20, 'PALADIN', 'holy', 'tough')))
  end)
  T.it('the Priest "dies within 9 seconds" step is for fighting alone only', function()
    for _, spec in ipairs({ 'discipline', 'holy' }) do
      T.truthy(has(row(30, 'PRIEST', spec, 'quest'), 'unless it will die within 9 seconds'), spec)
      for _, sit in ipairs({ 'trash', 'boss' }) do T.falsy(has(row(30, 'PRIEST', spec, sit), 'unless it will die within 9 seconds'), spec .. ' ' .. sit) end
    end
  end)
  T.it('a demon step needs the demon even when only the step\'s first spell is a demon spell', function()
    local rows = D.Run(40, true, { ['Summon Felhunter'] = true, ['Summon Voidwalker'] = true, ['Summon Succubus'] = true, ['Summon Incubus'] = true })
    for _, x in ipairs(rows) do
      if x.class == 'WARLOCK' then T.falsy(has(x, 'Seduction'), D.Line(x)) end
    end
  end)
end)

T.describe('D-047 answer 1: Ambush needs a dagger in the main hand', function()
  T.it('the Rogue opener says so wherever it names Ambush', function()
    for _, lv in ipairs({ 20, 40 }) do
      for _, r in ipairs(run(lv)) do
        if r.class == 'ROGUE' then
          for _, l in ipairs(r.lines) do
            if l.text:find('then Ambush', 1, true) then T.truthy(l.text:find('dagger in your main hand', 1, true), l.text) end
          end
        end
      end
    end
    T.truthy(has(row(20, 'ROGUE', 'subtlety', 'quest'), 'Ambush with a dagger in your main hand'))
  end)
end)

T.describe('D-049: Subtlety builds with Hemorrhage only, once it has it', function()
  T.it('at 30+ no Sinister Strike or Backstab builder step; under 30 the note and the Combat-style builders', function()
    for _, lv in ipairs({ 30, 40, 60 }) do
      for _, sit in ipairs({ 'quest', 'tough', 'multi', 'trash', 'boss' }) do
        local r = row(lv, 'ROGUE', 'subtlety', sit)
        T.falsy(has(r, 'Sinister Strike to build combo points'), lv .. ' ' .. sit)
        T.falsy(has(r, 'Backstab instead of Sinister Strike'), lv .. ' ' .. sit)
        T.falsy(has(r, 'plays like Combat'), lv .. ' ' .. sit)
      end
      T.truthy(has(row(lv, 'ROGUE', 'subtlety', 'quest'), 'Hemorrhage to build') or lv >= 40, lv)
    end
    local r = row(20, 'ROGUE', 'subtlety', 'quest')
    T.truthy(has(r, 'Subtlety plays like Combat until Hemorrhage (30).'), D.Line(r))
    T.truthy(has(r, 'Sinister Strike to build combo points'), D.Line(r))
  end)
  T.it('audit: Assassination with Mutilate keeps Sinister Strike only for a Rogue without two daggers', function()
    local r = row(40, 'ROGUE', 'assassination', 'quest')
    T.truthy(has(r, 'Without a dagger in each hand: Sinister Strike'), D.Line(r))
    T.falsy(has(r, '. Sinister Strike to build combo points'))
    T.truthy(has(row(20, 'ROGUE', 'assassination', 'quest'), 'Sinister Strike to build combo points'))
  end)
end)
