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
    -- D-046 (owner-approved; Icy Veins Affliction leveling, Forever, read by the owner). A demon's spell counts once the
    -- demon is known (ruling; Core/Play.lua usable). Torment off with a tank; Spell Lock (36, Felhunter Grimoire)
    -- interrupts; Seduction (26) breaks on any damage, damage over time too; Banish (28) an extra Demon or Elemental.
    { ALL, tac('icyveins', { 'Torment' }, 'In a dungeon with a tank: turn your Voidwalker\'s Torment off (right-click it on the pet bar), so it doesn\'t take enemies from the tank.', { 'trash', 'boss' }) },
    { ALL, tac('icyveins', { 'Spell Lock' }, 'Dangerous casters: Felhunter out, and Spell Lock to stop a big spell.', { 'trash', 'boss' }) },
    -- one crowd control step (the 3-tactic cap): Seduction for a humanoid, Banish for a Demon or Elemental
    { ALL, tac('icyveins', { 'Seduction', 'Banish' }, 'Crowd control: Seduction on one humanoid (any damage breaks it, damage over time too), or Banish on an extra Demon or Elemental.', { 'trash' },
      { alts = { 'Crowd control: Seduction on one humanoid. Any damage breaks it, damage over time too, so pick one with nothing on it.',
        'Crowd control: Banish an extra Demon or Elemental in the pull until the others are dead.' } }) },
  },
  PRIEST = {
    { ALL, tac('tavern', { 'Psychic Scream' }, 'If a second enemy reaches you: Psychic Scream makes them run, but they may bring more back.', { 'multi' }), replace = 'If a second enemy reaches you: Psychic Scream makes them run, but they may bring more back.' },
    -- D-043 fix 4 audit: no "keep Shield and Pain on" step: the Shield and Shadow Word: Pain steps already show
    { ALL, tac(nil, { 'Renew' }, 'Tough enemy that hits hard: Renew on yourself.', { 'tough' }, { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
    -- D-046 ruling: one Fade step (Icy Veins Shadow, Forever, read by the owner: Fade when you pull aggro, and before
    -- the pull). Warcraft Tavern Discipline and Shadow (Forever): dispels, the tank's Shield, Inner Focus, Vampiric Embrace.
    { ALL, tac('icyveins', { 'Fade' }, 'In a dungeon: Fade just before the pull, and again if an enemy turns on you, so it goes back to the tank.', { 'trash', 'boss' }) },
    { { 'discipline', 'holy' }, tac('tavern_disc', { 'Dispel Magic', 'Cure Disease' }, 'A friend has a harmful spell on them: Dispel Magic (or Cure Disease for a disease).', { 'trash' },
      { alts = { 'A friend has a disease: Cure Disease.' } }) },
    { { 'holy' }, tac('tavern_disc', { 'Power Word: Shield' }, 'On a boss: Power Word: Shield on the tank just before its big hits.', { 'boss' }) },
    { { 'discipline' }, tac('tavern_disc', { 'Inner Focus' }, 'Inner Focus, then Greater Heal, for a big heal that costs no mana.', { 'boss' }) },
    { { 'shadow' }, tac('tavern_sh', { 'Vampiric Embrace' }, 'Vampiric Embrace on the boss and keep it up: your Shadow damage heals the group.', { 'boss' }) },
  },
  MAGE = {
    { ALL, tac('method', { 'Polymorph' }, 'Two enemies: Polymorph the second, kill the first, then the second. Damage breaks it, and a sheeped enemy heals fast, so keep it for a dangerous one.', { 'multi' }) },
    { ALL, tac('tavern', { 'Blink' }, 'Tough enemy: after Frost Nova, Blink away for more room, then cast again.', { 'tough' }) },
    -- D-046 ruling: Ice Block off Several enemies; Frost Nova then Arcane Explosion there (Warcraft Tavern Mage AoE)
    { ALL, tac('method', { 'Ice Block' }, 'If it goes wrong: Ice Block.', { 'tough' }) },
    { ALL, tac('tavern_aoe', { 'Arcane Explosion' }, 'Enemies close: Frost Nova them, then Arcane Explosion while they are frozen.', { 'multi' }) },
    -- D-046 (owner-approved; Warcraft Tavern Mage leveling, Forever): Counterspell, the mana gem, Polymorph in a group,
    -- Remove Lesser Curse
    { ALL, tac('tavern', { 'Counterspell' }, 'If it casts spells: Counterspell stops the cast.', { 'tough' }) },
    { ALL, tac('tavern', { 'Conjure Mana Agate', 'Conjure Mana Jade', 'Conjure Mana Citrine', 'Conjure Mana Ruby' }, 'Hard fight: use your mana gem when your mana gets low (make it between fights).', { 'tough', 'boss' }) },
    { ALL, tac('tavern', { 'Polymorph' }, 'In a group: Polymorph the enemy the group marks before the pull, and don\'t hit it.', { 'trash' }) },
    { ALL, tac('tavern', { 'Remove Lesser Curse' }, 'A friend has a curse: Remove Lesser Curse, quickly.', { 'trash', 'boss' }) },
    -- D-043: Frost's own Blizzard step (sim) carries this risk; one step, not two
    { { 'arcane', 'fire' }, tac('method', { 'Blizzard' }, 'Blizzard on several enemies: being hit cuts it short, so keep mana for Frost Nova to get away.', { 'multi' }) },
    { ALL, tac('tavern', { 'Arcane Explosion', 'Blizzard' }, 'In a group: hold Blizzard and Arcane Explosion until the tank has every enemy. If they turn on you: Ice Block.', { 'trash' },
      { alts = { 'In a group: hold Blizzard and Arcane Explosion until the tank has every enemy.', 'In a group: hold Arcane Explosion until the tank has every enemy.' } }) },
    { ALL, tac('tavern', { 'Mage Armor' }, 'Long fights: Mage Armor, for your mana.', { 'boss' }) },
  },
  WARRIOR = {
    -- D-046 (owner-approved): Victory Rush (20, 30 s cooldown, within 20 s of a kill, heals 10%: WoWSims Forever row
    -- 402927); Method names it the leveling heal
    { ALL, tac('method', { 'Victory Rush' }, 'Victory Rush right after each kill (you have 20 seconds): it heals you.', { 'quest', 'tough', 'multi' }) },
    { { 'arms', 'fury' }, tac('tavern', { 'Thunder Clap' }, 'Two or more enemies: Thunder Clap (Battle Stance), and Demoralizing Shout so they hit softer.', { 'multi' },
      { opt = { 'Battle Stance' }, alts = { { text = 'Two or more enemies: Thunder Clap (Battle Stance).', opt = { 'Battle Stance' } } } }) },
    { { 'arms', 'fury' }, tac('icyveins', { 'Pummel', 'Shield Bash' }, 'Interrupt a spell: Pummel (Berserker Stance), or Shield Bash if you carry a shield.', { 'boss' },
      { opt = { 'Berserker Stance' }, alts = { 'Interrupt a spell: Shield Bash (it needs a shield).' } }) },
    -- Icy Veins Protection (Forever, read by the owner): Shield Bash interrupts in Defensive Stance with a shield;
    -- Challenging Shout holds them 6 s, build threat in that time. Taunt in Defensive Stance at 10 (Method).
    { { 'protection' }, tac('icyveins', { 'Shield Bash' }, 'Shield Bash an enemy that is casting a spell (Defensive Stance, with a shield).', { 'trash', 'boss' }, { opt = { 'Defensive Stance' } }) },
    { { 'protection' }, tac('icyveins', { 'Challenging Shout' }, 'Pack loose on your group: Challenging Shout holds them all on you for 6 seconds; build threat on each in that time.', { 'trash' }) },
    { { 'protection' }, tac('method', { 'Taunt' }, 'If the boss turns to someone else: Taunt (Defensive Stance), then Sunder Armor to keep it on you.', { 'boss' }, { opt = { 'Defensive Stance' } }) },
    { ALL, tac('method', { 'Hamstring' }, 'If it goes wrong: Hamstring and step back to bandage, or Intimidating Shout.', { 'tough' },
      { alts = { 'If it goes wrong: Hamstring, and step back to bandage.' } }) },
    { ALL, tac('tavern', nil, 'Hard fight: drink a healing potion when your health gets low.', { 'tough' }) },
    { ALL, tac('tavern', { 'Retaliation' }, 'Big pull: Retaliation, and Intimidating Shout to make room.', { 'multi' },
      { alts = { 'Big pull: Retaliation.' } }) },
  },
  PALADIN = {
    { ALL, tac('tavern', { 'Lay on Hands' }, 'Only to save your life: Lay on Hands heals you fully, but uses all your mana.', { 'tough' }), after = { 'Hammer of Justice', 'Divine Protection' } },
    { { 'retribution' }, tac('tavern', { 'Seal of Justice' }, 'Seal of Justice on an enemy that runs away.', { 'trash' }) },
    -- D-046 (owner-approved audit rows). Left out by ruling: group blessings (Forever's Blessings are on one friend,
    -- 60 min: WoWSims Forever rows 19740, 19742, 20217, target 21; Greater Blessings from 52) and Judgement of Wisdom.
    { ALL, tac(nil, { 'Hammer of Justice' }, 'Two enemies: Hammer of Justice the second one while you finish the first.', { 'multi' },
      { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
    { { 'holy' }, tac('method', { 'Retribution Aura' }, 'Several enemies: Retribution Aura on; it hurts each one that hits you.', { 'multi' }) },
    { { 'holy' }, tac('tavern', { 'Consecration' }, 'With 4 or more enemies on you: Consecration (it costs a lot of mana).', { 'multi' }) },
    { { 'retribution' }, tac('method', { 'Blessing of Protection', 'Lay on Hands' }, 'If a friend is about to die: Blessing of Protection (not on the tank: enemies leave them) or Lay on Hands.', { 'trash', 'boss' },
      { alts = { 'If a friend is about to die: Lay on Hands.' } }) },
    { { 'holy' }, tac(nil, { 'Purify', 'Cleanse' }, 'Boss: Cleanse poisons and diseases off your group.', { 'boss' },
      { noteKey = 'PLAY_INFERENCE', source = 'own', alts = { 'Boss: Purify poisons and diseases off your group.' } }) },
    { { 'holy' }, tac(nil, { 'Divine Shield' }, 'If a pack turns on you: Divine Shield, and let the tank take them back.', { 'trash' },
      { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
    -- not added: Protection's own Seal of Fury step already says its Judgement makes the enemy attack you (a repeat)
  },
  ROGUE = {
    { ALL, tac('tavern', { 'Kidney Shot' }, 'Dangerous enemy: Cheap Shot, then Kidney Shot.', { 'tough' }) },
    { ALL, tac('tavern', { 'Gouge' }, 'Two enemies: Gouge or Blind the one you are not hitting; damage breaks both.', { 'multi' },
      { alts = { 'Two enemies: Gouge the one you are not hitting; damage breaks it.' } }) },
    { ALL, tac('tavern', { 'Sprint' }, 'Running away: Sprint.', { 'tough', 'multi' }) },
  },
  DRUID = {
    { { 'balance', 'feral' }, tac('method', { 'Bear Form' }, 'Tough enemy: Faerie Fire first; if it hits hard, Bear Form (Enrage, Demoralizing Roar, Maul; Frenzied Regeneration when your health is low).', { 'tough' },
      { alts = { 'Tough enemy: Faerie Fire first; if it hits hard, Bear Form (Enrage, Demoralizing Roar, Maul).',
        'Tough enemy: if it hits hard, Bear Form (Demoralizing Roar, Maul).', 'Tough enemy: if it hits hard, Bear Form.' } }) },
    -- D-043 fix 6: "this also clears slows" is dropped: no Forever data says leaving a form clears a slow (leaving a
    -- form has no spell row; WoWSims Forever has no such effect). Restoration has its own healing steps (a repeat).
    { { 'balance', 'feral' }, tac('tavern', { 'Healing Touch' }, 'Low on health: leave your form and heal yourself (Regrowth or Healing Touch).', { 'tough' },
      { alts = { 'Low on health: leave your form and heal yourself (Healing Touch).' } }) },
    { { 'balance', 'feral' }, tac('tavern', { 'Entangling Roots' }, 'Two enemies: Entangling Roots on one, and kill the other. More: Bear Form, Swipe and Demoralizing Roar.', { 'multi' },
      { alts = { 'Two enemies: Entangling Roots on one, and kill the other.' } }) },
    -- D-046 (audit rows, approved): Warcraft Tavern Druid leveling, Method Restoration Druid (Forever)
    { { 'balance', 'feral', 'restoration' }, tac('tavern', { 'Barkskin' }, 'Barkskin when it hits hard: less damage, and your heals are not pushed back.', { 'tough' }) },
    { { 'balance', 'feral', 'restoration' }, tac('tavern', { 'Hibernate' }, 'Crowd control: Hibernate puts one Beast or Dragonkin to sleep; any damage wakes it.', { 'trash' }) },
    { { 'balance' }, tac('method_resto', { 'Hurricane' }, 'In a group: Hurricane only once the tank holds them all; it can pull them onto you.', { 'trash' }) },
    { { 'balance', 'feral', 'restoration' }, tac('tavern', { 'Rebirth' }, 'If a friend dies in the fight: Rebirth brings them back (it needs a reagent; carry some).', { 'boss' }) },
    { { 'balance', 'feral' }, tac('method_resto', { 'Faerie Fire' }, 'Keep Faerie Fire on the boss: your melee friends hit it harder.', { 'boss' }) },
    { { 'restoration' }, tac('tavern', { 'Bear Form' }, 'Tough enemy alone: Bear Form if it hits hard; leave it to heal.', { 'tough' }) },
    { { 'restoration' }, tac('tavern', { 'Entangling Roots' }, 'Two enemies: Entangling Roots on one, and kill the other.', { 'multi' }) },
    { { 'restoration' }, tac('tavern', { 'Remove Curse', 'Abolish Poison', 'Cure Poison' }, 'Remove Curse and Abolish Poison on friends who get one; it saves you healing.', { 'trash', 'boss' },
      { alts = { 'Remove Curse and Cure Poison on friends who get one; it saves you healing.',
        'Cure Poison on a friend who is poisoned; it saves you healing.' } }) },
    { { 'restoration' }, tac('method_resto', { 'Bloom' }, 'Low on mana: rank 1 Rejuvenation still gives the last heal (Bloom) for little mana.', { 'trash' }) },
    { { 'restoration' }, tac('method_resto', { 'Tranquility' }, 'Whole group hurt at once: Tranquility.', { 'boss' }) },
    -- D-046 fix 6: the Bear Form steps get their own rows. Icy Veins Feral leveling (Forever, read by the owner): in a
    -- group, Bear Form with Swipe as the filler and Demoralizing Roar up. The Growl step is a ClassIntel inference.
    { { 'feral_bear' }, tac('tavern', { 'Healing Touch' }, 'Tough enemy: if your health gets low, leave Bear Form and heal yourself with Healing Touch, then shift back.', { 'tough' }) },
    { { 'feral_bear' }, tac('icyveins', { 'Swipe' }, 'In a dungeon pull: Swipe as your filler so every enemy stays on you, with Demoralizing Roar up.', { 'trash' },
      { alts = { 'In a dungeon pull: Demoralizing Roar up, and hit each enemy so it stays on you.' } }) },
    { { 'feral_bear' }, tac(nil, { 'Growl' }, 'If an enemy leaves you for a friend: Growl it back. Big pull loose: Challenging Roar.', { 'trash', 'boss' },
      { noteKey = 'PLAY_INFERENCE', source = 'own', alts = { 'If an enemy leaves you for a friend: Growl it back.' } }) },
  },
  HUNTER = {
    -- D-046 (owner-approved; Mobalytics Survival and Beast Mastery, Forever, read by the owner): Growl off in a
    -- dungeon; Immolation Trap (16) for every spec when an enemy reaches you; Explosive Trap (34) for several. One
    -- Fire trap at a time (30 s trap cooldown), so the Immolation step goes once Explosive Trap is known.
    { ALL, tac('mobalytics_sv', { 'Call Pet' }, 'In a dungeon: turn your pet\'s Growl off (right-click it on the pet bar) so it doesn\'t take enemies from the tank.', { 'trash', 'boss' },
      { opt = { 'Growl' } }) },
    { ALL, tac('mobalytics_bm', { 'Immolation Trap' }, 'An enemy reaches you: Immolation Trap where you stand; it burns the one that steps on it.', { 'multi' }, { notKnown = 'Explosive Trap' }) },
    { ALL, tac('mobalytics_sv', { 'Explosive Trap' }, 'Several enemies coming into melee: Explosive Trap at your feet first.', { 'multi' }) },
    { ALL, tac(nil, { 'Concussive Shot' }, 'Two enemies: send your pet at one; shoot the other and slow it with Concussive Shot.', { 'multi' },
      { noteKey = 'PLAY_INFERENCE', source = 'own', notKnown = 'Freezing Trap' }) },
    { ALL, tac(nil, { 'Mend Pet', 'Call Pet' }, 'Tough enemy: pull it alone, away from others, so your pet can hold it the whole fight.', { 'tough' },
      { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
    { ALL, tac(nil, { 'Multi-Shot' }, 'In a dungeon: Multi-Shot only once the tank has every enemy, and never near a trapped or sheeped one.', { 'trash' },
      { noteKey = 'PLAY_INFERENCE', source = 'own' }) },
    { ALL, tac('method', { 'Mend Pet' }, 'Tough enemy: let your pet hold it, and Mend Pet if your pet gets low.', { 'tough' }) },
    { ALL, tac('tavern', { 'Frost Trap' }, 'If your pet loses the enemy: Frost Trap to slow it while you step back.', { 'tough' }) },
    { ALL, tac('method', { 'Feign Death' }, 'If it goes wrong: Feign Death. Keep mana for it.', { 'tough', 'multi' }) },
    { ALL, tac('tavern', nil, 'Don\'t leave a fleeing enemy alive: it can bring others back.', { 'quest', 'tough' }) },
  },
  SHAMAN = {
    -- D-043 fix 4 audit: Searing Totem and Earthbind Totem already have steps; only Frost Shock is new
    { ALL, tac('method', { 'Frost Shock' }, 'To get away from a tough enemy: Frost Shock slows it.', { 'tough' }) },
    -- D-046 (owner-approved; Warcraft Tavern Shaman leveling and Method Restoration Shaman, Forever)
    { ALL, tac('tavern', { 'Stoneclaw Totem' }, 'Stoneclaw Totem takes a few hits for you.', { 'tough', 'multi' }) },
    { { 'restoration' }, tac('tavern', { 'Magma Totem' }, 'Several enemies around you: Magma Totem down among them.', { 'multi' }) },
    { { 'elemental', 'enhancement' }, tac('tavern', { 'Purge' }, 'Purge takes a buff off an enemy: look for a shield or a speed buff.', { 'trash' }) },
    { ALL, tac('tavern', { 'Tremor Totem' }, 'An enemy that fears: Tremor Totem down near the group before the pull.', { 'trash', 'boss' }) },
    { ALL, tac('tavern', { 'Grounding Totem' }, 'Boss that casts at the group: Grounding Totem takes one spell, then put your Air totem back.', { 'boss' }) },
    { { 'restoration' }, tac('method_resto', { 'Lesser Healing Wave' }, 'Someone about to die: Lesser Healing Wave; Healing Wave the rest of the time.', { 'trash', 'boss' }) },
    { { 'restoration' }, tac('tavern', { 'Healing Stream Totem', 'Mana Spring Totem' }, 'Healing Stream Totem when the group needs healing, Mana Spring Totem when you need mana.', { 'trash' },
      { alts = { 'Healing Stream Totem when the group needs healing.' } }) },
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
        -- feral_bear (Feral's Bear Form steps) takes only the rows that name it (D-046 fix 6), not ALL rows
        if not def or (key == 'feral_bear' and which == ALL) then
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
