local ADDON, CI = ...
-- ClassIntel / Data / Shaman.lua                                                   (D-014 part 9, D-023)
--
-- PURPOSE
--   What each Shaman ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method; Warcraft Tavern; read 2026-12-20) say an ability
--   is for. 'sim': read from WoWSims Forever's Shaman code and spell rows at the pinned commit (sim/shaman/*.go,
--   MIT): Fire Nova (hits the enemies near your Fire totem; fire_totems.go), Water Shield (globes that give you
--   mana back; shields.go), Riptide (a heal over time that makes your next Chain Heal on that friend stronger;
--   riptide.go), Rage of the Farseer (you attack faster for a while; talents_enhancement.go) and Lightning
--   Mastery (the siml's elemental_mastery, 16166: your next spells are stronger).
--   Forever spells no source explains only say what kind of spell they are, and send you to the game's tooltip.

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.SHAMAN = {
  class = 'SHAMAN',
  terms = {
    { 'Totem', 'You set it on the ground near you. It helps you or hurts enemies until it runs out or you walk too far.' },
    { 'Shock', 'A quick instant spell. All your Shocks share one wait, so you use one at a time.' },
    { 'Weapon imbue', 'A spell you put on your weapon for a while, so your hits do something extra.' },
    { 'Fire totem', 'The totem in your fire slot: Searing, Magma or Flametongue. Fire Nova needs one down.' },
    { 'Maelstrom Weapon', 'A talent: your melee hits build stacks that make your next Lightning Bolt faster.' },
  },
  abilities = {
    -- damage
    ['Lightning Bolt'] = { 'damage', 'Your main spell from range: a bolt of lightning.', 'guide' },
    ['Chain Lightning'] = { 'damage', 'Lightning that jumps from your target to enemies near it.', 'guide' },
    ['Earth Shock'] = { 'damage', 'An instant hit that also stops an enemy\'s spell.', 'guide' },
    ['Flame Shock'] = { 'damage', 'An instant fire hit that keeps burning the enemy for a while.', 'guide' },
    ['Frost Shock'] = { 'damage', 'An instant frost hit that slows the enemy.', 'guide' },
    ['Stormstrike'] = { 'damage', 'A strong strike with your weapon; the enemy takes more Nature damage for a while.', 'guide' },
    ['Searing Totem'] = { 'damage', 'A totem that shoots fire at one enemy near it.', 'guide' },
    ['Magma Totem'] = { 'damage', 'A totem that burns every enemy around it: for several enemies.', 'guide' },
    ['Fire Nova'] = { 'damage', 'Hits every enemy near your Fire totem. It also makes them come for you.', 'sim' },
    ['Lightning Mastery'] = { 'damage', 'Your next spells are stronger. Use it when it is ready.', 'sim' },
    ['Rage of the Farseer'] = { 'damage', 'You attack much faster for a while. Save it for a tough enemy.', 'sim' },
    -- weapon imbues
    ['Rockbiter Weapon'] = { 'damage', 'A weapon imbue: your hits do more damage. Your first imbue.', 'guide' },
    ['Flametongue Weapon'] = { 'damage', 'A weapon imbue: your hits add fire damage.', 'guide' },
    ['Frostbrand Weapon'] = { 'damage', 'A weapon imbue: your hits can slow the enemy.', 'guide' },
    ['Windfury Weapon'] = { 'damage', 'A weapon imbue: your hits sometimes strike again at once. Best with a two-hander.', 'guide' },
    -- survival
    ['Lightning Shield'] = { 'survival', 'Balls of lightning around you hurt enemies that hit you. Keep it on.', 'guide' },
    ['Water Shield'] = { 'survival', 'Water globes around you give you mana back when you are hit.', 'sim' },
    ['Stoneskin Totem'] = { 'survival', 'A totem: you and your group take less melee damage.', 'guide' },
    ['Stoneclaw Totem'] = { 'survival', 'A totem that draws enemies to attack it instead of you.', 'guide' },
    ['Ghost Wolf'] = { 'other', 'You turn into a wolf and run faster. For travel.', 'guide' },
    ['Reincarnation'] = { 'survival', 'When you die, you can come back to life where you fell. Needs an Ankh.', 'guide' },
    ['Grounding Totem'] = { 'survival', 'A totem that takes the next enemy spell aimed at you or your group.', 'guide' },
    -- crowd control
    ['Earthbind Totem'] = { 'cc', 'A totem that slows enemies near it: step back while they walk to you.', 'guide' },
    ['Purge'] = { 'cc', 'Takes a good magic effect off an enemy.', 'guide' },
    -- healing
    ['Healing Wave'] = { 'healing', 'Your main heal: slow, but heals a lot.', 'guide' },
    ['Lesser Healing Wave'] = { 'healing', 'A faster, smaller heal.', 'guide' },
    ['Chain Heal'] = { 'healing', 'A heal that jumps to hurt friends near the first one.', 'guide' },
    ['Riptide'] = { 'healing', 'Heals over time, and makes your next Chain Heal on that friend stronger.', 'sim' },
    ['Healing Stream Totem'] = { 'healing', 'A totem that heals you and your group a little at a time.', 'guide' },
    ['Mana Tide Totem'] = { 'healing', 'A totem that gives your group mana back quickly, for a short while.', 'guide' },
    ['Nature\'s Swiftness'] = { 'healing', 'Your next Nature spell casts at once. For a quick big heal.', 'guide' },
    ['Ancestral Spirit'] = { 'other', 'Brings a dead friend back to life, out of combat.', 'guide' },
    -- the group
    ['Strength of Earth Totem'] = { 'group', 'A totem: you and your group get more Strength.', 'guide' },
    ['Grace of Air Totem'] = { 'group', 'A totem: you and your group get more Agility.', 'guide' },
    ['Windfury Totem'] = { 'group', 'A totem: your group\'s melee hits sometimes strike again.', 'guide' },
    ['Mana Spring Totem'] = { 'group', 'A totem: you and your group get mana back over time.', 'guide' },
    ['Flametongue Totem'] = { 'group', 'A totem: your group\'s weapons hit with some fire.', 'guide' },
    ['Tremor Totem'] = { 'group', 'A totem that frees you and your group from fear, sleep and charm.', 'guide' },
    ['Poison Cleansing Totem'] = { 'group', 'A totem that takes poisons off you and your group.', 'guide' },
    ['Disease Cleansing Totem'] = { 'group', 'A totem that takes diseases off you and your group.', 'guide' },
    ['Fire Resistance Totem'] = { 'group', 'A totem: you and your group resist fire.', 'guide' },
    ['Frost Resistance Totem'] = { 'group', 'A totem: you and your group resist frost.', 'guide' },
    ['Nature Resistance Totem'] = { 'group', 'A totem: you and your group resist nature.', 'guide' },
    ['Windwall Totem'] = { 'group', 'A totem: you and your group take less damage from ranged attacks.', 'guide' },
    ['Cure Poison'] = { 'group', 'Takes a poison off someone.', 'guide' },
    ['Cure Disease'] = { 'group', 'Takes a disease off someone.', 'guide' },
    -- other
    ['Sentry Totem'] = { 'other', 'A totem you can look through to scout.', 'guide' },
    ['Far Sight'] = { 'other', 'Lets you look far ahead to scout.', 'guide' },
    ['Astral Recall'] = { 'other', 'Takes you home to your inn, like a Hearthstone.', 'guide' },
    ['Water Breathing'] = { 'other', 'Lets someone breathe under water.', 'guide' },
    ['Water Walking'] = { 'other', 'Lets someone walk on water.', 'guide' },
    ['Totemic Recall'] = { 'other', 'Takes your totems back and gives you some of their mana back.', 'guide' },
    ['Totemic Call'] = { 'other', 'A Forever Shaman spell. Hover to read what the game says it does.', 'game' },
    ['Call of the Elements'] = { 'other', 'A Forever Shaman spell. Hover to read what the game says it does.', 'game' },
    ['Call of the Ancestors'] = { 'other', 'A Forever Shaman spell. Hover to read what the game says it does.', 'game' },
    ['Call of the Spirits'] = { 'other', 'A Forever Shaman spell. Hover to read what the game says it does.', 'game' },
  },
}
