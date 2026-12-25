local ADDON, CI = ...
-- ClassIntel / Data / Rogue.lua                                                    (D-014 part 3)
--
-- PURPOSE
--   What each Rogue ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method, updated 14 Nov 2026; Warcraft Tavern; read
--   2026-12-20) say an ability is for. 'sim': read from WoWSims Forever's Rogue spell data at the pinned commit
--   (sim/core/spelldata/spells_auto_gen.go, sim/rogue/*.go, MIT), used for the Forever-only abilities: Shank (an
--   off-hand strike that gives energy), Mutilate (needs daggers; gives 2 combo points) and Death Mark (a finisher
--   that stores part of your damage for 6 seconds).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.ROGUE = {
  class = 'ROGUE',
  terms = {
    { 'Energy', 'What your attacks cost. It fills up again by itself, quickly, all the time.' },
    { 'Combo points', 'Your builder attacks add them to the enemy, up to 5. A finisher spends them all: more points, a bigger finisher.' },
    { 'Finisher', 'An attack that spends your combo points, such as Eviscerate, Slice and Dice or Rupture.' },
    { 'Stealth', 'You are hard to see and move slowly. Your openers (Ambush, Garrote, Cheap Shot, Sap) need it.' },
    { 'Poison', 'Put on your weapons before a fight; your hits then sometimes poison the enemy. Rogues learn them from level 20.' },
  },
  abilities = {
    -- damage: builders
    ['Sinister Strike'] = { 'damage', 'Your main attack. Gives 1 combo point.', 'guide' },
    ['Backstab'] = { 'damage', 'A big hit from behind the enemy. Needs a dagger. Gives 1 combo point.', 'guide' },
    ['Hemorrhage'] = { 'damage', 'An attack that makes the enemy take more from your hits. Gives 1 combo point.', 'guide' },
    ['Ghostly Strike'] = { 'damage', 'An attack that also helps you dodge for a few seconds. Gives 1 combo point.', 'guide' },
    ['Mutilate'] = { 'damage', 'Strikes with both daggers at once. Needs daggers. Gives 2 combo points.', 'sim' },
    ['Shank'] = { 'damage', 'A quick strike with your off-hand weapon that gives you energy. Needs a weapon in your off hand.', 'sim' },
    ['Riposte'] = { 'damage', 'A strong hit you can use right after you parry an attack.', 'guide' },
    -- damage: finishers
    ['Eviscerate'] = { 'damage', 'A finisher: one big hit. More combo points, more damage.', 'guide' },
    ['Rupture'] = { 'damage', 'A finisher: the enemy bleeds for a while. Good on enemies that live long.', 'guide' },
    ['Slice and Dice'] = { 'damage', 'A finisher: you attack faster for a while. More combo points, longer.', 'guide' },
    ['Expose Armor'] = { 'damage', 'A finisher: lowers the enemy\'s armor, so every hit does more. Best on long fights.', 'guide' },
    ['Death Mark'] = { 'damage', 'A finisher: for 6 seconds it stores part of the damage you deal, then deals it again.', 'sim' },
    -- damage: openers and boosts
    ['Ambush'] = { 'damage', 'A huge opening hit from Stealth, from behind the enemy. Needs a dagger.', 'guide' },
    ['Garrote'] = { 'damage', 'An opener from Stealth, from behind: the enemy bleeds for a while.', 'guide' },
    ['Cold Blood'] = { 'damage', 'Your next attack is sure to be a critical strike.', 'guide' },
    ['Premeditation'] = { 'damage', 'From Stealth: gives you 2 combo points before you attack.', 'guide' },
    ['Blade Flurry'] = { 'damage', 'For a short time you attack faster and your hits also strike a second enemy.', 'guide' },
    ['Adrenaline Rush'] = { 'damage', 'For a short time your energy fills up twice as fast.', 'guide' },
    ['Preparation'] = { 'other', 'Makes your other Rogue abilities ready again at once.', 'guide' },
    -- survival
    ['Evasion'] = { 'survival', 'For a short time you dodge most attacks. Your main way to survive a hard fight.', 'guide' },
    ['Vanish'] = { 'survival', 'You vanish into Stealth, even in a fight, and enemies lose track of you.', 'guide' },
    ['Sprint'] = { 'survival', 'You run much faster for a few seconds. Good for getting away.', 'guide' },
    ['Feint'] = { 'group', 'Makes enemies less angry at you, so they attack someone else in your group.', 'guide' },
    ['First Aid'] = { 'healing', 'Lets you make and use bandages to heal between or during fights.', 'guide' },
    -- crowd control
    ['Gouge'] = { 'cc', 'Stuns the enemy for a few seconds; any damage wakes it.', 'guide' },
    ['Kick'] = { 'cc', 'Interrupts the spell an enemy is casting.', 'guide' },
    ['Sap'] = { 'cc', 'From Stealth, puts a Humanoid to sleep for a while. Out of combat only; damage wakes it.', 'guide' },
    ['Cheap Shot'] = { 'cc', 'An opener from Stealth: stuns the enemy for a few seconds.', 'guide' },
    ['Kidney Shot'] = { 'cc', 'A finisher: stuns the enemy. More combo points, longer.', 'guide' },
    ['Blind'] = { 'cc', 'The enemy wanders, unable to attack, for a few seconds; damage wakes it.', 'guide' },
    ['Distract'] = { 'cc', 'Makes enemies near a spot turn to look at it for a few seconds.', 'guide' },
    -- moving and stealth
    ['Stealth'] = { 'other', 'You are hard to see and move slowly. Needed for Ambush, Garrote, Cheap Shot and Sap.', 'guide' },
    ['Pick Pocket'] = { 'other', 'From Stealth, steal coins or items from a Humanoid.', 'guide' },
    ['Pick Lock'] = { 'other', 'Opens locked boxes and doors.', 'guide' },
    ['Poisons'] = { 'other', 'Lets you make poisons to put on your weapons.', 'guide' },
    ['Instant Poison'] = { 'damage', 'Put it on a weapon: your hits sometimes deal extra Nature damage.', 'guide' },
    ['Deadly Poison'] = { 'damage', 'Put it on a weapon: your hits sometimes add poison damage over time.', 'guide' },
    ['Crippling Poison'] = { 'cc', 'Put it on a weapon: your hits sometimes slow the enemy.', 'guide' },
    ['Dual Wield'] = { 'other', 'Lets you hold a weapon in each hand.', 'guide' },
  },
}
