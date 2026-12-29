local ADDON, CI = ...
-------------------------------------------------------------------------------------------------------------------
-- Data/SituationSteps.lua (D-041): steps for one situation only (Tough enemy, Several enemies, Dungeon trash,
--   Dungeon boss), from the owner-approved audit (ClassIntel_Docs/Reports/D041_Situations.md), our own words.
--   Guides read 2026-12-25: Method's and Warcraft Tavern's WoW Forever leveling guide for each class (the class's
--   own GUIDES table names them). Each step is a tactic (`tac`): it does not count toward the 7 steps, and at most
--   3 show in one situation (Core/Play.lua). Every spell named in a step's text is checked (D-041 fix 1); `alts`
--   are the shorter forms for a player who lacks one. A step the owner asked for is marked PLAY_RULE_OWNER; a
--   step no guide times is marked PLAY_INFERENCE (Core/Text.lua), so its tooltip says so.
--   Inserted after a spec's opening steps (those before the pull, and the free group steps), or right after the
--   step whose text names the first of `after` that the spec has (an unknown one fails the tests).
-------------------------------------------------------------------------------------------------------------------
CI.Data = CI.Data or {}
local function tac(g, spells, text, sits, extra)
  local s = { spells = spells, text = text, source = 'guide', guide = g, sits = sits, tac = true }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end
local ALL = 'all'

CI.Data.SITUATION_STEPS = {
  WARLOCK = {
    { ALL, tac('tavern', { 'Fear' }, 'Tough enemy: Corruption and Bane of Agony on it, then Fear it and let them tick. It can run into others and bring them; and a big hit (Shadow Bolt) breaks Fear.', { 'tough' },
      { noteKey = 'PLAY_RULE_OWNER', alts = { 'Tough enemy: Corruption on it, then Fear it and let it tick. It can run into others and bring them; and a big hit (Shadow Bolt) breaks Fear.' } }) },
    { ALL, tac('tavern', { 'Create Healthstone', 'Death Coil' }, 'In trouble: Death Coil to get away and heal, or your Healthstone.', { 'tough', 'multi' },
      { alts = { 'In trouble: your Healthstone (make one with Create Healthstone between fights).' } }) },
    { ALL, tac('method', { 'Drain Life' }, 'Low on health: Drain Life. Low on mana with your health high: Life Tap, then Drain Life.', { 'tough' }) },
    { ALL, tac('tavern', { 'Summon Voidwalker' }, 'Several enemies: fight with your Voidwalker out.', { 'multi' }) },
    { ALL, tac('tavern', { 'Howl of Terror' }, 'Howl of Terror makes the enemies around you run; they may run into others and bring them back.', { 'multi' }) },
    { ALL, tac('tavern', { 'Create Soulstone', 'Create Healthstone' }, 'Before a dungeon: a Soulstone on your healer, and Healthstones for the group.', { 'trash', 'boss' },
      { alts = { 'Before a dungeon: Healthstones for the group.' } }) },
    { ALL, tac('tavern', { 'Curse of the Elements' }, 'Long fights: Curse of the Elements on the enemy, if no one else has it on.', { 'boss' }) },
  },
  PRIEST = {
    { ALL, tac('tavern', { 'Psychic Scream' }, 'If a second enemy reaches you: Psychic Scream makes them run, but they may bring more back.', { 'multi' }), replace = 'If a second enemy reaches you: Psychic Scream makes them run, but they may bring more back.' },
    -- D-043 fix 4 audit: no "keep Shield and Pain on" step: the Shield and Shadow Word: Pain steps already show
    { ALL, tac(nil, { 'Renew' }, 'Tough enemy that hits hard: Renew on yourself.', { 'tough' }, { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
  },
  MAGE = {
    { ALL, tac('method', { 'Polymorph' }, 'Two enemies: Polymorph the second, kill the first, then the second. Damage breaks it, and a sheeped enemy heals fast, so keep it for a dangerous one.', { 'multi' }) },
    { ALL, tac('tavern', { 'Blink' }, 'Tough enemy: after Frost Nova, Blink away for more room, then cast again.', { 'tough' }) },
    { ALL, tac('method', { 'Ice Block' }, 'If it goes wrong: Ice Block.', { 'tough', 'multi' }) },
    -- D-043: Frost's own Blizzard step (sim) carries this risk; one step, not two
    { { 'arcane', 'fire' }, tac('method', { 'Blizzard' }, 'Blizzard on several enemies: being hit cuts it short, so keep mana for Frost Nova to get away.', { 'multi' }) },
    { ALL, tac('tavern', { 'Arcane Explosion', 'Blizzard' }, 'In a group: hold Blizzard and Arcane Explosion until the tank has every enemy. If they turn on you: Ice Block.', { 'trash' },
      { alts = { 'In a group: hold Blizzard and Arcane Explosion until the tank has every enemy.', 'In a group: hold Arcane Explosion until the tank has every enemy.' } }) },
    { ALL, tac('tavern', { 'Mage Armor' }, 'Long fights: Mage Armor, for your mana.', { 'boss' }) },
  },
  WARRIOR = {
    { ALL, tac('method', { 'Hamstring' }, 'If it goes wrong: Hamstring and step back to bandage, or Intimidating Shout.', { 'tough' },
      { alts = { 'If it goes wrong: Hamstring, and step back to bandage.' } }) },
    { ALL, tac('tavern', nil, 'Hard fight: drink a healing potion when your health gets low.', { 'tough' }) },
    { ALL, tac('tavern', { 'Retaliation' }, 'Big pull: Retaliation, and Intimidating Shout to make room.', { 'multi' },
      { alts = { 'Big pull: Retaliation.' } }) },
  },
  PALADIN = {
    { ALL, tac('tavern', { 'Lay on Hands' }, 'Only to save your life: Lay on Hands heals you fully, but uses all your mana.', { 'tough' }), after = { 'Hammer of Justice', 'Divine Protection' } },
    { { 'retribution' }, tac('tavern', { 'Seal of Justice' }, 'Seal of Justice on an enemy that runs away.', { 'trash' }) },
  },
  ROGUE = {
    { ALL, tac('tavern', { 'Kidney Shot' }, 'Dangerous enemy: Cheap Shot, then Kidney Shot.', { 'tough' }) },
    { ALL, tac('tavern', { 'Gouge' }, 'Two enemies: Gouge or Blind the one you are not hitting; damage breaks both.', { 'multi' },
      { alts = { 'Two enemies: Gouge the one you are not hitting; damage breaks it.' } }) },
    { ALL, tac('tavern', { 'Sprint' }, 'Running away: Sprint.', { 'tough', 'multi' }) },
  },
  DRUID = {
    { { 'balance', 'feral' }, tac('method', { 'Bear Form' }, 'Tough enemy: Faerie Fire first; if it hits hard, Bear Form (Enrage, Demoralizing Roar, Maul).', { 'tough' },
      { alts = { 'Tough enemy: if it hits hard, Bear Form (Demoralizing Roar, Maul).', 'Tough enemy: if it hits hard, Bear Form.' } }) },
    -- D-043 fix 6: "this also clears slows" is dropped: no Forever data says leaving a form clears a slow (leaving a
    -- form has no spell row; WoWSims Forever has no such effect). Restoration has its own healing steps (a repeat).
    { { 'balance', 'feral' }, tac('tavern', { 'Healing Touch' }, 'Low on health: leave your form and heal yourself (Regrowth or Healing Touch).', { 'tough' },
      { alts = { 'Low on health: leave your form and heal yourself (Healing Touch).' } }) },
    { { 'balance', 'feral' }, tac('tavern', { 'Entangling Roots' }, 'Two enemies: Entangling Roots on one, and kill the other. More: Bear Form, Swipe and Demoralizing Roar.', { 'multi' },
      { alts = { 'Two enemies: Entangling Roots on one, and kill the other.' } }) },
  },
  HUNTER = {
    { ALL, tac('method', { 'Mend Pet' }, 'Tough enemy: let your pet hold it, and Mend Pet if your pet gets low.', { 'tough' }) },
    { ALL, tac('tavern', { 'Frost Trap' }, 'If your pet loses the enemy: Frost Trap to slow it while you step back.', { 'tough' }) },
    { ALL, tac('method', { 'Feign Death' }, 'If it goes wrong: Feign Death. Keep mana for it.', { 'tough', 'multi' }) },
    { ALL, tac('tavern', nil, 'Don\'t leave a fleeing enemy alive: it can bring others back.', { 'quest', 'tough' }) },
  },
  SHAMAN = {
    -- D-043 fix 4 audit: Searing Totem and Earthbind Totem already have steps; only Frost Shock is new
    { ALL, tac('method', { 'Frost Shock' }, 'To get away from a tough enemy: Frost Shock slows it.', { 'tough' }) },
    { ALL, tac('tavern', { 'Stoneclaw Totem' }, 'Stoneclaw Totem takes a few hits for you.', { 'tough' }) },
    -- D-043 fix 4 audit: Magma Totem and Fire Nova already have their own steps (sim), so no extra one
    { { 'enhancement' }, tac('method', { 'Rockbiter Weapon', 'Earth Shock' }, 'Tanking with a shield: Rockbiter Weapon and Earth Shock; Fire Nova\'s threat goes to you.', { 'trash', 'boss' },
      { alts = { 'Tanking with a shield: Rockbiter Weapon and Earth Shock.' } }) },
  },
}

-- put the steps in (once, at load)
local function opening(st) return st.free or (st.text and st.text:find('^Before')) end
local function apply()
  local unknown = {}
  for class, rows in pairs(CI.Data.SITUATION_STEPS) do
    local data = CI.Data.PLAY and CI.Data.PLAY[class]
    for _, row in ipairs(rows) do
      local which, step = row[1], row[2]
      local specs = {}
      if which == ALL then for k in pairs(data and data.specs or {}) do specs[#specs + 1] = k end
      else for _, k in ipairs(which) do specs[#specs + 1] = k end end
      table.sort(specs)
      for _, key in ipairs(specs) do
        local def = data and data.specs[key]
        if not def or key == 'feral_bear' then
          if not def then unknown[#unknown + 1] = class .. ':' .. key end
        else
          local steps = def.steps
          if row.replace then
            for i = #steps, 1, -1 do if steps[i].text == row.replace then table.remove(steps, i) end end
          end
          local dup = false
          for _, st in ipairs(steps) do if st == step then dup = true end end
          local at = 1
          while steps[at] and opening(steps[at]) do at = at + 1 end
          -- after the tactics already put in, in their order; or right after the step that names `after`
          while steps[at] and steps[at].tac do at = at + 1 end
          if row.after then
            at = nil
            for _, name in ipairs(row.after) do         -- the first name a step of this spec has
              if not at then
                for i, st in ipairs(steps) do if st.text and st.text:find(name, 1, true) then at = i + 1 end end
              end
            end
            if not at then unknown[#unknown + 1] = class .. ':' .. key .. ':after ' .. table.concat(row.after, '/'); at = #steps + 1 end
          end
          if not dup then table.insert(steps, at, step) end
        end
      end
    end
  end
  CI.Data.SITUATION_STEPS_UNKNOWN = unknown
end
apply()
