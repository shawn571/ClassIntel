local ADDON, CI = ...
-- ClassIntel / Data / Mage.lua                                                     (D-014 part 5)
--
-- PURPOSE
--   What each Mage ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method, Warcraft Tavern; read 2026-12-20) say an ability
--   is for. 'sim': read from WoWSims Forever's Mage code at the pinned commit (sim/mage/*.go, MIT), used for the
--   Forever-only abilities and talents: Arcane Blast (each cast adds an Arcane Charge: more damage, dearer Arcane
--   Blasts; arcane_charge.go), Arcane Wrath (gains damage from your maximum mana; arcane_wrath.go), Ice Lance
--   (much more damage to a Frozen enemy; ice_lance.go), Frostfire Bolt, Missile Barrage (a faster, free Arcane
--   Missiles; talents_arcane.go), Heating Up (up to 3 stacks, each makes Pyroblast cast faster; talents_fire.go,
--   spell row 400625) and Fingers of Frost (your next 2 spells act as if the enemy were Frozen; talents_frost.go).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.MAGE = {
  class = 'MAGE',
  terms = {
    { 'Mana', 'What your spells cost. Drink between fights to fill it; Evocation fills it in a fight.' },
    { 'Frozen', 'An enemy held by Frost Nova or a freeze. Some spells, like Ice Lance, hit a Frozen enemy much harder.' },
    { 'Arcane Charge', 'Each Arcane Blast adds one: your next Arcane Blasts hit harder but cost more mana.' },
    { 'Proc', 'A short bonus that a spell or talent sometimes gives you. It lights up: use it before it ends.' },
    { 'Kite', 'Slow or root the enemy, step away, and keep casting while it can\'t reach you.' },
  },
  abilities = {
    -- damage: single enemy
    ['Fireball'] = { 'damage', 'Your first main spell: a fire bolt that also burns for a few seconds.', 'guide' },
    ['Frostbolt'] = { 'damage', 'A frost bolt that also slows the enemy, so it reaches you later.', 'guide' },
    ['Fire Blast'] = { 'damage', 'Instant fire damage. Good to finish an enemy or while moving.', 'guide' },
    ['Arcane Missiles'] = { 'damage', 'Fires missiles at the enemy while you channel it.', 'guide' },
    ['Scorch'] = { 'damage', 'A quick fire spell. With Improved Scorch it makes the enemy take more fire damage.', 'guide' },
    ['Pyroblast'] = { 'damage', 'A slow, very heavy fire spell that also burns. Best as an opener.', 'guide' },
    ['Arcane Blast'] = { 'damage', 'An arcane spell: each cast hits harder and costs more mana than the last, for a while.', 'sim' },
    ['Arcane Wrath'] = { 'damage', 'An arcane bolt that hits harder the more maximum mana you have.', 'sim' },
    ['Ice Lance'] = { 'damage', 'A quick frost spell that hits a Frozen enemy much harder.', 'sim' },
    ['Frostfire Bolt'] = { 'damage', 'A bolt of fire and frost that also burns and slows.', 'sim' },
    -- damage: several enemies
    ['Arcane Explosion'] = { 'damage', 'Damages every enemy close around you. Instant.', 'guide' },
    ['Blizzard'] = { 'damage', 'Damages every enemy in an area while you channel it.', 'guide' },
    ['Flamestrike'] = { 'damage', 'Damages every enemy in an area, then burns them.', 'guide' },
    ['Cone of Cold'] = { 'damage', 'Damages and slows every enemy in front of you, close up.', 'guide' },
    ['Blast Wave'] = { 'damage', 'Damages and slows every enemy close around you. Instant.', 'guide' },
    -- damage: cooldowns
    ['Presence of Mind'] = { 'damage', 'Your next spell with a cast time is instant.', 'guide' },
    ['Arcane Power'] = { 'damage', 'For a short time your spells hit harder but cost more mana.', 'guide' },
    ['Combustion'] = { 'damage', 'Your next fire spells are more likely to crit.', 'guide' },
    -- survival
    ['Frost Nova'] = { 'survival', 'Freezes every enemy close around you in place, so you can step away and cast.', 'guide' },
    ['Blink'] = { 'survival', 'Teleports you a short way forward and frees you from stuns and roots.', 'guide' },
    ['Ice Barrier'] = { 'survival', 'A shield that soaks up damage for a while.', 'guide' },
    ['Mana Shield'] = { 'survival', 'A shield that takes damage out of your mana instead of your health.', 'guide' },
    ['Ice Block'] = { 'survival', 'Frozen in ice: nothing can hurt you, but you can\'t act, for a few seconds.', 'guide' },
    ['Cold Snap'] = { 'survival', 'Makes your other frost spells, like Frost Nova and Ice Block, ready again at once.', 'guide' },
    ['Frost Armor'] = { 'survival', 'More armor, and enemies that hit you in melee are slowed.', 'guide' },
    ['Ice Armor'] = { 'survival', 'The stronger Frost Armor you learn later.', 'guide' },
    ['Mage Armor'] = { 'survival', 'More resistance to magic, and more mana back while you cast.', 'guide' },
    ['Fire Ward'] = { 'survival', 'Soaks up fire damage for a while.', 'guide' },
    ['Frost Ward'] = { 'survival', 'Soaks up frost damage for a while.', 'guide' },
    ['Evocation'] = { 'survival', 'Channel it to get a lot of your mana back quickly.', 'guide' },
    -- crowd control
    ['Polymorph'] = { 'cc', 'Turns a Humanoid or Beast into a sheep for a while; damage breaks it.', 'guide' },
    ['Polymorph: Cow'] = { 'cc', 'Polymorph that turns the enemy into a cow.', 'guide' },
    ['Counterspell'] = { 'cc', 'Interrupts the enemy\'s spell; it can\'t cast that kind of spell for a few seconds.', 'guide' },
    -- group and utility
    ['Arcane Intellect'] = { 'group', 'Raises a target\'s Intellect (more mana) for a long time.', 'guide' },
    ['Arcane Brilliance'] = { 'group', 'Arcane Intellect on your whole group at once.', 'guide' },
    ['Amplify Magic'] = { 'group', 'The target takes more from magic, and gets more from heals.', 'guide' },
    ['Dampen Magic'] = { 'group', 'The target takes less from magic, and gets less from heals.', 'guide' },
    ['Remove Lesser Curse'] = { 'healing', 'Removes a curse from a friend.', 'guide' },
    ['Conjure Water'] = { 'other', 'Makes water to drink between fights for mana. Make some for your group too.', 'guide' },
    ['Conjure Food'] = { 'other', 'Makes food to eat between fights for health.', 'guide' },
    ['Conjure Mana Agate'] = { 'other', 'Makes a gem you use in a fight to get mana back.', 'guide' },
    ['Conjure Mana Jade'] = { 'other', 'Makes a gem you use in a fight to get mana back.', 'guide' },
    ['Conjure Mana Citrine'] = { 'other', 'Makes a gem you use in a fight to get mana back.', 'guide' },
    ['Conjure Mana Ruby'] = { 'other', 'Makes a gem you use in a fight to get mana back.', 'guide' },
    ['Slow Fall'] = { 'other', 'The target falls slowly and takes no fall damage.', 'guide' },
    ['Teleport: Stormwind'] = { 'other', 'Teleports you to Stormwind.', 'guide' },
    ['Teleport: Ironforge'] = { 'other', 'Teleports you to Ironforge.', 'guide' },
    ['Teleport: Darnassus'] = { 'other', 'Teleports you to Darnassus.', 'guide' },
    ['Teleport: Orgrimmar'] = { 'other', 'Teleports you to Orgrimmar.', 'guide' },
    ['Teleport: Undercity'] = { 'other', 'Teleports you to Undercity.', 'guide' },
    ['Teleport: Thunder Bluff'] = { 'other', 'Teleports you to Thunder Bluff.', 'guide' },
    ['Teleport: Dalaran'] = { 'other', 'Teleports you to Dalaran.', 'guide' },
    ['Portal: Stormwind'] = { 'group', 'Opens a portal to Stormwind for your group.', 'guide' },
    ['Portal: Ironforge'] = { 'group', 'Opens a portal to Ironforge for your group.', 'guide' },
    ['Portal: Darnassus'] = { 'group', 'Opens a portal to Darnassus for your group.', 'guide' },
    ['Portal: Orgrimmar'] = { 'group', 'Opens a portal to Orgrimmar for your group.', 'guide' },
    ['Portal: Undercity'] = { 'group', 'Opens a portal to Undercity for your group.', 'guide' },
    ['Portal: Thunder Bluff'] = { 'group', 'Opens a portal to Thunder Bluff for your group.', 'guide' },
  },
}
