local ADDON, CI = ...
-- ClassIntel / Data / StepTexts.lua                                                  (D-041 fix 1)
--
-- PURPOSE
--   A step's text names spells and talents. Core/Play.lua shows a step only when every name its text says is usable
--   (Pl.TextOf); else the first short form here whose names all are; else the step is hidden. opt: names a text
--   mentions but does not ask the player to use ("until you learn it", "if you have it", a shared cooldown); an
--   alt's own opt is per alt. noWand: the text a wand step shows when the ranged slot holds no wand. Keyed by class, then the step's exact text (Data/<Class>Play.lua). Tests/test_play.lua
--   fails on a key that matches no step, so a reworded step can't silently lose its short form.

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.STEP_TEXTS = {
  HUNTER = {
    ['Before you pull: Aspect of the Hawk on (Aspect of the Monkey until you learn it).'] = { alts = {
      { text = 'Before you pull: Aspect of the Monkey on (Aspect of the Hawk comes later).', opt = { 'Aspect of the Hawk' } } } },
    ['Summon Hawk when it is ready (it shares its cooldown with Arcane Shot).'] = { opt = { 'Arcane Shot' } },
    ['With two or more enemies: Multi-Shot first (it shares its cooldown with Aimed Shot).'] = { opt = { 'Aimed Shot' } },
    ['Your pet holds the enemy, so melee is safe: Raptor Strike, and Mongoose Bite when it lights up (after you dodge).'] = { alts = {
      'Your pet holds the enemy, so melee is safe: Raptor Strike.' } },
    ['If the enemy turns on you: Wing Clip or Concussive Shot, step back, and shoot.'] = { alts = {
      'If the enemy turns on you: Wing Clip, step back, and shoot.',
      'If the enemy turns on you: Concussive Shot, step back, and shoot.' } },
  },
  WARRIOR = {
    ['Before you pull: Battle Shout, then Charge in.'] = { alts = { 'Before you pull: Battle Shout.', 'Before you pull: Charge in.' } },
    -- D-046: without the Death Wish talent the step hid at 50-60, though Recklessness (50) was known: its own short form
    ['On a hard fight: Death Wish first (and Recklessness, once you have it).'] = { alts = { 'On a hard fight: Death Wish first.',
      'On a hard fight: Recklessness. You take more damage while it lasts.' } },
    ['Overpower whenever it lights up (after the enemy dodges). Battle Stance only.'] = { opt = { 'Battle Stance' } },
    ['Cleave instead of Heroic Strike when two enemies are near you.'] = { opt = { 'Heroic Strike' } },
    -- Whirlwind needs Berserker Stance, so the stance named beside it is a reminder, not a second spell
    ['Whirlwind when two or more enemies are near you (Berserker Stance).'] = { opt = { 'Berserker Stance' } },
    ['Whirlwind whenever it is ready (Berserker Stance).'] = { opt = { 'Berserker Stance' } },
    ['Before you pull: Battle Shout, then Charge in. Tanking for a group: Defensive Stance.'] = { alts = {
      'Before you pull: Battle Shout, then Charge in.', 'Before you pull: Battle Shout.' } },
    ['In a dungeon you tank: Thunder Clap and Demoralizing Shout on each pack, so the enemies hit softer.'] = { alts = {
      'In a dungeon you tank: Thunder Clap on each pack, so the enemies hit softer.',
      'In a dungeon you tank: Demoralizing Shout on each pack, so the enemies hit softer.' } },
    ['In a dungeon: let the tank hit first and build threat; hold Cleave, Whirlwind and Thunder Clap until it has the pack.'] = { alts = {
      'In a dungeon: let the tank hit first and build threat; hold Cleave and Thunder Clap until it has the pack.',
      'In a dungeon: let the tank hit first and build threat; hold Thunder Clap until it has the pack.',
      'In a dungeon: let the tank hit first and build threat before you start.' } },
    ['When your health gets low: Last Stand, then Shield Wall.'] = { alts = {
      'When your health gets low: Last Stand.', 'When your health gets low: Shield Wall.' } },
  },
  ROGUE = {
    ['With a dagger, from behind: Backstab instead of Sinister Strike.'] = { opt = { 'Sinister Strike' } },
    ['In trouble: Evasion, or Gouge to stop the enemy for a few seconds.'] = { alts = {
      'In trouble: Evasion.', 'In trouble: Gouge to stop the enemy for a few seconds.' } },
    ['Before you pull: Stealth, get behind the enemy, then Ambush with a dagger in your main hand (or Garrote on an enemy that will live long).'] = { alts = {
      -- D-047 answer 1: Ambush needs a dagger in the main hand (Icy Veins Forever Subtlety; WoWSims ambush.go HasDagger)
      'Before you pull: Stealth, get behind the enemy, then Ambush with a dagger in your main hand.',
      'Before you pull: Stealth, then Garrote on an enemy that will live long.',
      -- D-046: before Garrote (14) and Ambush (18), Stealth and getting behind still open the fight (Method)
      'Before you pull: Stealth and get behind the enemy, then start with Backstab (dagger) or Sinister Strike.' } },
    ['Tough fight: Gouge or Cheap Shot to stop a dangerous enemy for a moment (damage breaks Gouge).'] = { alts = {
      'Tough fight: Gouge to stop a dangerous enemy for a moment (damage breaks it).',
      'Tough fight: Cheap Shot to stop a dangerous enemy for a moment.' } },
    ['In a dungeon: if an enemy turns on you, Feint (or Vanish if Feint isn\'t ready), so it goes back to the tank.'] = { alts = {
      'In a dungeon: Feint when an enemy turns on you, so it goes back to the tank.' } },
    -- D-046 fix 8: Instant Poison comes from a level 20 quest on Forever
    ['Between fights: eat food or use a bandage, and keep Instant Poison on your weapons.'] = { alts = {
      'Between fights: eat food or use a bandage.' } },
    ['Death Mark at 4 or 5 combo points instead of Eviscerate, whenever it is ready.'] = { opt = { 'Eviscerate' } },
    ['Rupture at 3 or more combo points when it is not on the enemy (4 or more once you have Death Mark).'] = { alts = {
      'Rupture at 3 or more combo points when it is not on the enemy.' } },
    ['Ghostly Strike whenever it is ready (from behind, or from any side with Dirty Deeds).'] = { alts = {
      'Ghostly Strike whenever it is ready (from behind).' } },
    ['When your health gets low: Evasion. If that is not enough, Vanish and get away.'] = { alts = { 'When your health gets low: Evasion.' } },
  },
  MAGE = {
    ['Frostbolt as your main spell (Fireball until you learn it at level 4).'] = { alts = {
      { text = 'Fireball as your main spell, until you learn Frostbolt at level 4.', opt = { 'Frostbolt' } } } },
    ['If an enemy reaches you: Frost Nova, then Ice Lance or step away.'] = { alts = { 'If an enemy reaches you: Frost Nova, then step away.' } },
    ['Arcane Wrath whenever it is ready (Presence of Mind first, if you have it).'] = { alts = { 'Arcane Wrath whenever it is ready.' } },
    ['Frostbolt the rest of the time, until you take the Arcane Blast talent.'] = { opt = { 'Arcane Blast' } },
    ['In a dungeon: let the tank pull and hold the enemy first. If one turns on you: stop casting and Frost Nova.'] = { alts = {
      'In a dungeon: let the tank pull and hold the enemy first.' } },
    -- the debuff Improved Scorch puts on the enemy, not a talent to buy
    ['On enemies that live a while: Scorch until they have 5 stacks of Fire Vulnerability.'] = { opt = { 'Fire Vulnerability' } },
  },
  PRIEST = {
    ['Before you pull: Inner Fire and Power Word: Fortitude on yourself.'] = { alts = {
      'Before you pull: Inner Fire on yourself.', 'Before you pull: Power Word: Fortitude on yourself.' } },
    ['Starshards, if you have it, while Mind Blast is not ready.'] = { alts = { 'Starshards whenever it is ready.' } },
    -- D-046: before Heal (16), the healing specs' last group step names Lesser Heal (Warcraft Tavern Priest leveling)
    ['Heal for the rest of the healing.'] = { alts = { { text = 'Lesser Heal for the rest of the healing, until you learn Heal.', opt = { 'Heal' } } } },
    ['Pull with Mind Blast from range (Smite until you learn it).'] = { alts = {
      { text = 'Pull with Smite from range, until you learn Mind Blast.', opt = { 'Mind Blast' } } } },
  },
  WARLOCK = {
    ['Send your demon at the enemy first; the Voidwalker holds it on itself.'] = { alts = { 'Send your demon at the enemy first.' } },   -- D-043 fix 2: no Voidwalker yet
    ['In a dungeon: Demon Armor (Demon Skin before 20) on and your demon out. Let the tank pull and hit first, and slow down if an enemy turns on you.'] = { alts = {
      'In a dungeon: Demon Skin on and your demon out. Let the tank pull and hit first, and slow down if an enemy turns on you.' } },
    -- D-041 fix 5: with no wand in the ranged slot, the step's own fallback (its text: Shadow Bolt until you have a wand)
    ['Once your damage over time spells are on: finish the enemy with your wand to save mana (Shadow Bolt until you have a wand).'] = {
      noWand = 'Once your damage over time spells are on: Shadow Bolt to finish the enemy.' },
    ['Bane of Agony on an enemy that will live a while (Amplify Curse first, if you have it).'] = { alts = {
      'Bane of Agony on an enemy that will live a while.' } },
  },
  DRUID = {
    ['Before you pull: Mark of the Wild and Thorns on yourself.'] = { alts = {
      'Before you pull: Mark of the Wild on yourself.', 'Before you pull: Thorns on yourself.' } },
    ['Before you pull: Mark of the Wild and Thorns on yourself (and on your tank in a group).'] = { alts = {
      'Before you pull: Mark of the Wild on yourself (and on your tank in a group).',
      'Before you pull: Thorns on yourself (and on your tank in a group).' } },
    ['When your health gets low: Rejuvenation (or Healing Touch between fights).'] = { alts = {
      'When your health gets low: Rejuvenation.', 'When your health gets low: Healing Touch between fights.' } },
    ['Before you pull: Prowl, get behind the enemy (Dash to close in), then Ravage.'] = { alts = {
      'Before you pull: Prowl, get behind the enemy, then Ravage.',
      'Before you pull: Prowl and get behind the enemy (Dash to close in).',
      'Before you pull: Prowl and get behind the enemy.' } },
    ['Alone: Moonfire, then Wrath; save mana for healing yourself.'] = { alts = {
      'Alone: Wrath; save mana for healing yourself.', 'Alone: Moonfire; save mana for healing yourself.' } },
    ['Before you pull: Enrage for rage, then Maul as you reach the enemy.'] = { alts = {
      'Before you pull: Enrage for rage.', 'Maul as you reach the enemy.' } },
  },
  SHAMAN = {
    ['Before you pull: Windfury Weapon on your weapon (Rockbiter Weapon until you learn it at 30).'] = { alts = {
      { text = 'Before you pull: Rockbiter Weapon on your weapon, until you learn Windfury Weapon at 30.', opt = { 'Windfury Weapon' } } } },
    ['Keep Lightning Shield on (until you have Water Shield).'] = { opt = { 'Water Shield' } },
    ['Alone: pull with Lightning Bolt, Earth Shock as it comes, then fight in melee.'] = { alts = {
      'Alone: pull with Lightning Bolt, then fight in melee.' } },
    ['Chain Heal for the rest, best with 3 or more friends close together: it heals more on a friend with your Riptide.'] = { alts = { 'Chain Heal for the rest, best with 3 or more friends close together.' } },
  },
  PALADIN = {
    ['Before you pull: turn on the ones you have of Righteous Fury (enemies attack you more), Retribution Aura and Blessing of Kings.'] = {
      opt = { 'Righteous Fury', 'Retribution Aura', 'Blessing of Kings' } },
    ['Holy Shock whenever it is ready (with Light\'s Vigil first, if you have it).'] = { alts = { 'Holy Shock whenever it is ready.' } },
    ['Before you pull: Blessing of Might on yourself (and Retribution Aura, once you have it).'] = { alts = {
      'Before you pull: Blessing of Might on yourself.' } },
  },
}

-- Attach each entry to its steps (every spec sharing the text gets it). Unmatched keys are kept for the test.
CI.Data.STEP_TEXTS_UNMATCHED = {}
for class, map in pairs(CI.Data.STEP_TEXTS) do
  local data = CI.Data.PLAY and CI.Data.PLAY[class]
  local hit = {}
  local function each(steps) for _, st in ipairs(steps or {}) do local e = map[st.text]; if e then st.alts, st.opt, st.noWand = e.alts, e.opt, e.noWand; hit[st.text] = true end end end
  if data then
    each(data.starter)
    for _, d in pairs(data.specs or {}) do each(d.steps) end
  end
  for text in pairs(map) do if not hit[text] then CI.Data.STEP_TEXTS_UNMATCHED[#CI.Data.STEP_TEXTS_UNMATCHED + 1] = class .. ': ' .. text end end
end

-- D-043 fix 3: names a step uses for what a spell or talent gives; the name check (Core/Play.lua) reads each as the
-- spell or talent itself, so the step shows only with it
CI.Data.NAME_FORMS = {
  DRUID = { ['Clearcasting'] = 'Omen of Clarity' },
  WARLOCK = { ['Shadow Trance'] = 'Nightfall' },
  SHAMAN = { ['Clearcasting'] = 'Elemental Focus' },   -- D-046: Elemental Focus gives Clearcasting
}
