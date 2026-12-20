local ADDON, CI = ...
-- ClassIntel / Data / Druid.lua                                                    (D-014 part 4)
--
-- PURPOSE
--   What each Druid ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method, Warcraft Tavern; read 2026-12-20) say an ability
--   is for. 'sim': read from WoWSims Forever's Druid code at the pinned commit (sim/druid/*.go, MIT), used for the
--   Forever-only abilities: Shifting Power (gives energy; not at full energy, shifting_power.go), Primal Bite (a
--   weapon strike with high threat, primal_bite.go), Lacerate (a bleed in Bear Form, lacerate.go) and Eclipse
--   (each Wrath that lands makes your next Starfires faster, talents_balance.go).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.DRUID = {
  class = 'DRUID',
  terms = {
    { 'Form', 'A shape you change into: Bear (tanking), Cat (damage), Travel, Aquatic or Moonkin. In a form you use its own attacks; most spells need caster form.' },
    { 'Energy', 'What Cat Form attacks cost. It fills up again by itself, quickly, all the time.' },
    { 'Rage', 'What Bear Form attacks cost. You get it by hitting and by being hit; it drains away out of combat.' },
    { 'Combo points', 'Cat builders add them to the enemy, up to 5. A finisher spends them all: more points, a bigger finisher.' },
    { 'Eclipse', 'A Balance talent: each Wrath that lands makes your next Starfires cast faster.' },
  },
  abilities = {
    -- damage: caster
    ['Wrath'] = { 'damage', 'Your main damage spell: a quick nature bolt.', 'guide' },
    ['Moonfire'] = { 'damage', 'Instant damage, then more over time. Good while moving.', 'guide' },
    ['Starfire'] = { 'damage', 'A slow, heavy arcane spell. Strong as an opener.', 'guide' },
    ['Insect Swarm'] = { 'damage', 'A swarm that damages the enemy over time and makes it miss more.', 'guide' },
    ['Hurricane'] = { 'damage', 'Damages every enemy in an area while you channel it.', 'guide' },
    ['Moonkin Form'] = { 'damage', 'A caster form: more armor and spell crits for you and your group. You can\'t heal in it.', 'guide' },
    -- damage: cat
    ['Cat Form'] = { 'damage', 'Your damage form: uses energy and combo points like a Rogue.', 'guide' },
    ['Claw'] = { 'damage', 'A cat attack. Gives 1 combo point.', 'guide' },
    ['Shred'] = { 'damage', 'A big cat attack from behind the enemy. Gives 1 combo point.', 'guide' },
    ['Rake'] = { 'damage', 'A cat attack that also makes the enemy bleed. Gives 1 combo point.', 'guide' },
    ['Rip'] = { 'damage', 'A finisher: the enemy bleeds for a while. More combo points, more damage.', 'guide' },
    ['Ferocious Bite'] = { 'damage', 'A finisher: one big hit. More combo points, more damage.', 'guide' },
    ['Ravage'] = { 'damage', 'A huge opening hit from Prowl, from behind the enemy.', 'guide' },
    ['Pounce'] = { 'cc', 'An opener from Prowl: stuns the enemy and makes it bleed.', 'guide' },
    ['Tiger\'s Fury'] = { 'damage', 'Your cat attacks hit harder for a few seconds.', 'guide' },
    ['Shifting Power'] = { 'damage', 'Gives you energy. Can\'t be used at full energy.', 'sim' },
    ['Prowl'] = { 'other', 'Cat Form stealth: you are hard to see and move slowly. Ravage and Pounce need it.', 'guide' },
    ['Dash'] = { 'survival', 'In Cat Form, run much faster for a few seconds.', 'guide' },
    ['Cower'] = { 'group', 'Makes the enemy less angry at you, so it attacks someone else in your group.', 'guide' },
    -- tanking: bear
    ['Bear Form'] = { 'tanking', 'Your tanking form: much more armor and health; attacks cost rage.', 'guide' },
    ['Dire Bear Form'] = { 'tanking', 'The stronger Bear Form you learn later.', 'guide' },
    ['Maul'] = { 'tanking', 'Your next bear swing hits harder and makes the enemy angrier at you.', 'guide' },
    ['Swipe'] = { 'tanking', 'Hits the enemies in front of you. Holds several enemies on you.', 'guide' },
    ['Growl'] = { 'tanking', 'Makes the enemy attack you.', 'guide' },
    ['Demoralizing Roar'] = { 'tanking', 'Enemies near you hit softer for a while.', 'guide' },
    ['Challenging Roar'] = { 'tanking', 'Makes every enemy near you attack you for a few seconds.', 'guide' },
    ['Enrage'] = { 'tanking', 'Gives rage over a few seconds, but lowers your armor while it lasts.', 'guide' },
    ['Lacerate'] = { 'tanking', 'A bear attack that makes the enemy bleed and angry at you.', 'sim' },
    ['Primal Bite'] = { 'tanking', 'A bear weapon strike that makes the enemy very angry at you.', 'sim' },
    ['Bash'] = { 'cc', 'Stuns the enemy for a few seconds (Bear Form).', 'guide' },
    ['Feral Charge'] = { 'cc', 'In Bear Form, rush to an enemy and stop it from moving for a moment.', 'guide' },
    ['Frenzied Regeneration'] = { 'survival', 'In Bear Form, turns rage into health over a few seconds.', 'guide' },
    -- survival and utility
    ['Barkskin'] = { 'survival', 'For a short time you take less damage, in any form.', 'guide' },
    ['Innervate'] = { 'other', 'Fills a target\'s mana quickly over a few seconds.', 'guide' },
    ['Thorns'] = { 'group', 'Enemies that hit the target take damage back.', 'guide' },
    ['Mark of the Wild'] = { 'group', 'Raises a target\'s stats and armor for a long time.', 'guide' },
    ['Gift of the Wild'] = { 'group', 'Mark of the Wild on your whole group at once.', 'guide' },
    ['Travel Form'] = { 'other', 'Run faster outdoors.', 'guide' },
    ['Aquatic Form'] = { 'other', 'Swim faster and breathe under water.', 'guide' },
    ['Teleport: Moonglade'] = { 'other', 'Teleports you to Moonglade.', 'guide' },
    -- crowd control
    ['Entangling Roots'] = { 'cc', 'Roots the enemy in place for a while.', 'guide' },
    ['Hibernate'] = { 'cc', 'Puts a Beast or Dragonkin to sleep for a while; damage wakes it.', 'guide' },
    ['Soothe Animal'] = { 'cc', 'Makes a Beast less likely to notice you, so you can pass it.', 'guide' },
    ['Nature\'s Grasp'] = { 'cc', 'The next enemies that hit you are rooted in place.', 'guide' },
    ['Faerie Fire'] = { 'damage', 'Lowers the enemy\'s armor and stops it from going invisible.', 'guide' },
    ['Faerie Fire (Feral)'] = { 'damage', 'Faerie Fire you can use in Cat or Bear Form.', 'guide' },
    -- healing
    ['Healing Touch'] = { 'healing', 'A slow, big heal.', 'guide' },
    ['Rejuvenation'] = { 'healing', 'Heals the target over a while. Instant.', 'guide' },
    ['Regrowth'] = { 'healing', 'A heal now, and more over a while.', 'guide' },
    ['Tranquility'] = { 'healing', 'Heals your whole group while you channel it.', 'guide' },
    ['Swiftmend'] = { 'healing', 'Uses up a Rejuvenation or Regrowth on the target to heal it at once.', 'guide' },
    ['Nature\'s Swiftness'] = { 'healing', 'Your next nature spell is instant.', 'guide' },
    ['Rebirth'] = { 'healing', 'Brings a dead group member back to life, even in a fight.', 'guide' },
    ['Remove Curse'] = { 'healing', 'Removes a curse from a friend.', 'guide' },
    ['Cure Poison'] = { 'healing', 'Removes a poison from a friend.', 'guide' },
    ['Abolish Poison'] = { 'healing', 'Removes poisons from a friend for a few seconds.', 'guide' },
  },
}
