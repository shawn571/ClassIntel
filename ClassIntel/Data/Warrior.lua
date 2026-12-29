local ADDON, CI = ...
-- ClassIntel / Data / Warrior.lua                                                  (D-014 part 2)
--
-- PURPOSE
--   What each Warrior ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method, Warcraft Tavern; read 2026-12-20) say an
--   ability is for. 'sim': read from WoWSims Forever's Warrior code at the pinned commit (sim/warrior/*.go, MIT),
--   used for the Forever-only abilities: Spearing Strike (an extra share of damage on Giants and Dragonkin,
--   talents_arms.go) and Reckless Swings (costs a share of your health; your next hits each give rage,
--   talents_fury.go).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.WARRIOR = {
  class = 'WARRIOR',
  terms = {
    { 'Rage', 'What your attacks cost. You get it by hitting and by being hit; it drains away out of combat.' },
    { 'Stance', 'How you fight: Battle, Defensive or Berserker. Some attacks work only in one stance. Changing stance loses most of your rage.' },
    { 'Execute', 'A finishing attack that only works when the enemy is nearly dead (below one fifth of its health).' },
    { 'Sunder', 'Sunder Armor: lowers the enemy\'s armor so every physical hit does more. Stacks up to 5 times.' },
    { 'Giant', 'A kind of enemy. Hover an enemy to read its kind: Giant, Dragonkin, Undead, Beast and so on.' },
  },
  abilities = {
    -- damage
    ['Heroic Strike'] = { 'damage', 'Your next swing hits harder. Use it when you have rage to spare.', 'guide' },
    ['Cleave'] = { 'damage', 'Your next swing also hits a second enemy next to the first.', 'guide' },
    ['Rend'] = { 'damage', 'The enemy bleeds for a while. Good on enemies that live long.', 'guide' },
    ['Overpower'] = { 'damage', 'A strong hit you can use right after the enemy dodges. Battle Stance only.', 'guide' },
    ['Execute'] = { 'damage', 'A big finishing hit when the enemy is nearly dead. Uses all your rage.', 'guide' },
    ['Slam'] = { 'damage', 'A heavy hit that resets your swing; best right after your weapon swings.', 'guide' },
    ['Mortal Strike'] = { 'damage', 'A big hit that also cuts the healing the enemy gets.', 'guide' },
    ['Bloodthirst'] = { 'damage', 'A strong hit that heals you a little.', 'guide' },
    ['Whirlwind'] = { 'damage', 'Hits every enemy near you.', 'guide' },
    ['Sweeping Strikes'] = { 'damage', 'For a short time, your hits also strike a second enemy.', 'guide' },
    ['Spearing Strike'] = { 'damage', 'A weapon strike that deals much more damage to Giants and Dragonkin.', 'sim' },
    ['Reckless Swings'] = { 'damage', 'Costs a little of your health; your next few hits each give you rage.', 'sim' },
    ['Victory Rush'] = { 'damage', 'A free hit after you kill an enemy that gave experience. It heals you.', 'guide' },
    ['Death Wish'] = { 'damage', 'For a short time you deal more damage but take more too.', 'guide' },
    ['Recklessness'] = { 'damage', 'For a short time every hit is a critical strike, but you take more damage.', 'guide' },
    ['Thunder Clap'] = { 'damage', 'Hits enemies around you and slows their attacks.', 'guide' },
    -- survival
    ['Battle Shout'] = { 'group', 'You and your group hit harder for a few minutes.', 'guide' },
    ['Demoralizing Shout'] = { 'survival', 'Enemies near you hit softer for a while.', 'guide' },
    ['Bloodrage'] = { 'other', 'Gives rage now and over a few seconds, at the cost of some health.', 'guide' },
    ['Berserker Rage'] = { 'survival', 'You cannot be feared or knocked down for a short time, and you get rage when hit.', 'guide' },
    ['Shield Block'] = { 'survival', 'Blocks the next attacks with your shield. Needs a shield.', 'guide' },
    ['Shield Wall'] = { 'survival', 'For a short time you take much less damage. Needs a shield.', 'guide' },
    ['Last Stand'] = { 'survival', 'Gives you extra health for a while when you are in trouble.', 'guide' },
    ['Retaliation'] = { 'survival', 'For a short time you strike back at every enemy that hits you.', 'guide' },
    ['Intimidating Shout'] = { 'cc', 'Makes nearby enemies run away in fear for a few seconds.', 'guide' },
    ['First Aid'] = { 'healing', 'Lets you make and use bandages to heal between or during fights.', 'guide' },
    -- crowd control
    ['Hamstring'] = { 'cc', 'Slows the enemy, so it cannot run away from you.', 'guide' },
    ['Piercing Howl'] = { 'cc', 'Slows every enemy near you.', 'guide' },
    ['Disarm'] = { 'cc', 'Takes away the enemy\'s weapon for a few seconds.', 'guide' },
    ['Pummel'] = { 'cc', 'Interrupts the spell an enemy is casting.', 'guide' },
    ['Shield Bash'] = { 'cc', 'Interrupts the spell an enemy is casting. Needs a shield.', 'guide' },
    ['Concussion Blow'] = { 'cc', 'Stuns the enemy for a few seconds.', 'guide' },
    -- moving in
    ['Charge'] = { 'other', 'Rush to an enemy from range, giving rage and stunning it briefly. Out of combat only.', 'guide' },
    ['Intercept'] = { 'cc', 'Rush to an enemy in combat and stun it briefly. Berserker Stance.', 'guide' },
    -- tanking
    ['Taunt'] = { 'tanking', 'Makes the enemy attack you.', 'guide' },
    ['Mocking Blow'] = { 'tanking', 'A hit that makes the enemy attack you for a few seconds.', 'guide' },
    ['Challenging Shout'] = { 'tanking', 'Makes every enemy near you attack you for a few seconds.', 'guide' },
    ['Sunder Armor'] = { 'tanking', 'Lowers the enemy\'s armor and makes it angry at you. Stacks up to 5 times.', 'guide' },
    ['Revenge'] = { 'tanking', 'A cheap strong hit you can use after you block, dodge or parry. Defensive Stance.', 'guide' },
    ['Shield Slam'] = { 'tanking', 'A strong shield hit that makes the enemy angry at you. Needs a shield.', 'guide' },
    -- stances
    ['Battle Stance'] = { 'other', 'Your all-round stance. Overpower and Charge need it.', 'guide' },
    ['Defensive Stance'] = { 'tanking', 'You take less damage and make enemies angrier at you, but deal less. For tanking.', 'guide' },
    ['Berserker Stance'] = { 'damage', 'More critical strikes, but you take more damage. Whirlwind and Intercept need it.', 'guide' },
  },
}
