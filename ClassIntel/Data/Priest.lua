local ADDON, CI = ...
-- ClassIntel / Data / Priest.lua                                                   (D-014 part 8, D-022, D-023)
--
-- PURPOSE
--   What each Priest ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method; Warcraft Tavern; read 2026-12-20) say an ability
--   is for. 'sim': read from WoWSims Forever's Priest code and spell rows at the pinned commit (sim/priest/*.go,
--   MIT): Shadow Word: Death (a Shadow hit that costs you some health; shadow_word_death.go), Penance (bolts that
--   hurt an enemy or heal an ally; penance.go), Devouring Plague (damage over time that heals you for the damage;
--   devouring_plague.go), Dark Sacrifice (health for mana over a few seconds; dark_sacrifice.go), Shadowguard
--   (a shield that strikes back at an attacker with no threat; shadowguard.go), Prayer of Mending (a heal that
--   jumps to the next ally hit; prayer_of_mending.go) and the race spells the sim gives each race (priest.go).
--   Some Priest spells belong to one race only (Starshards, Shadowguard, Chastise...): the line says so. Spells the
--   sim does not explain only say what kind of spell they are, and send you to the game's tooltip.

CI = CI or {}
CI.Data = CI.Data or {}

local RACE = ' Only some races have it.'

CI.Data.PRIEST = {
  class = 'PRIEST',
  terms = {
    { 'Wand', 'A ranged weapon for casters. Shoot uses it, costs no mana, and finishes enemies while your mana comes back.' },
    { 'Damage over time', 'A spell that keeps hurting the enemy for a while after you cast it, so you can do something else.' },
    { 'Weakened Soul', 'After Power Word: Shield, the same person cannot get another shield for a short while.' },
    { 'Spirit', 'A stat that makes your mana come back faster when you have not cast for a few seconds.' },
    { 'Shadowform', 'A form for Shadow Priests: your Shadow spells hit harder, but you cannot cast Holy spells in it.' },
  },
  abilities = {
    -- damage
    ['Shoot'] = { 'damage', 'Shoots your wand. It costs no mana: use it to finish enemies and save your mana.', 'guide' },
    ['Smite'] = { 'damage', 'A Holy bolt at the enemy. Your first damage spell.', 'guide' },
    ['Holy Fire'] = { 'damage', 'A slow Holy bolt that burns the enemy a little more over a few seconds.', 'guide' },
    ['Shadow Word: Pain'] = { 'damage', 'Damage over time: put it on the enemy and let it work while you cast or shoot.', 'guide' },
    ['Mind Blast'] = { 'damage', 'A strong Shadow hit with a short wait. Good to start a fight with.', 'guide' },
    ['Mind Flay'] = { 'damage', 'A channel that hurts the enemy and slows it while you hold it.', 'guide' },
    ['Devouring Plague'] = { 'damage', 'Damage over time that also heals you for the damage it does.', 'sim' },
    ['Shadow Word: Death'] = { 'damage', 'A quick Shadow hit with a short wait; it costs you a little health.', 'sim' },
    ['Penance'] = { 'damage', 'A burst of Holy bolts: on an enemy they hurt it, on a friend they heal.', 'sim' },
    ['Holy Nova'] = { 'damage', 'Hurts the enemies around you and heals your group a little.', 'guide' },
    ['Mana Burn'] = { 'damage', 'Burns an enemy caster\'s mana and hurts it for part of what burns.', 'guide' },
    ['Starshards'] = { 'damage', 'Stars fall on the enemy and hurt it over a few seconds.' .. RACE, 'sim' },
    ['Shadowfiend'] = { 'damage', 'A Forever Priest spell. Hover to read what the game says it does.', 'game' },
    ['Chastise'] = { 'damage', 'A Holy hit on the enemy.' .. RACE, 'sim' },
    -- survival
    ['Power Word: Shield'] = { 'survival', 'A shield that soaks damage, so you are not knocked back while casting.', 'guide' },
    ['Inner Fire'] = { 'survival', 'A buff that gives you armor and more damage. Keep it on when you fight alone.', 'guide' },
    ['Fade'] = { 'survival', 'Enemies forget about you for a few seconds. For when you pull too much attention.', 'guide' },
    ['Desperate Prayer'] = { 'survival', 'An instant heal on yourself, with a long wait.' .. RACE, 'sim' },
    ['Elune\'s Grace'] = { 'survival', 'For a while, enemies miss you more often.' .. RACE, 'sim' },
    ['Shadowguard'] = { 'survival', 'A shield on you that hurts enemies who hit you.' .. RACE, 'sim' },
    ['Touch of Weakness'] = { 'survival', 'The next enemy that hits you takes damage and hits weaker for a while.' .. RACE, 'sim' },
    ['Fear Ward'] = { 'survival', 'Protects someone from the next fear.' .. RACE, 'guide' },
    ['Dark Sacrifice'] = { 'other', 'Trades some of your health for mana over a few seconds.' .. RACE, 'sim' },
    ['Feedback'] = { 'survival', 'Hurts enemy casters\' mana when they cast spells at you.' .. RACE, 'sim' },
    ['Contingency Plan'] = { 'survival', 'A Holy ward on a friend.' .. RACE, 'sim' },
    ['Divine Grace'] = { 'survival', 'A Forever race spell. Hover to read what the game says it does.', 'game' },
    -- crowd control
    ['Psychic Scream'] = { 'cc', 'Enemies close to you run away in fear for a few seconds. They may run into more enemies.', 'guide' },
    ['Mind Control'] = { 'cc', 'You take control of a humanoid enemy for a while.', 'guide' },
    ['Mind Soothe'] = { 'cc', 'Calms an enemy so it notices you from less far away.', 'guide' },
    ['Shackle Undead'] = { 'cc', 'Holds one undead enemy in place, out of the fight, for a while.', 'guide' },
    ['Silence'] = { 'cc', 'Stops an enemy casting spells for a few seconds.', 'guide' },
    ['Hex of Weakness'] = { 'cc', 'Makes the enemy hit weaker and heal less for a while.' .. RACE, 'sim' },
    ['Confounding Flash'] = { 'cc', 'Confuses the enemies around you for a moment.' .. RACE, 'sim' },
    -- healing
    ['Lesser Heal'] = { 'healing', 'A small, cheap heal. Your first heal.', 'guide' },
    ['Heal'] = { 'healing', 'A steady heal for a fair amount, at a fair mana cost.', 'guide' },
    ['Flash Heal'] = { 'healing', 'A fast heal that costs more mana. For when someone is hurt badly and quickly.', 'guide' },
    ['Greater Heal'] = { 'healing', 'A slow, big heal.', 'guide' },
    ['Renew'] = { 'healing', 'Heals someone over a few seconds. Good for small damage.', 'guide' },
    ['Prayer of Healing'] = { 'healing', 'Heals your whole group at once.', 'guide' },
    ['Prayer of Mending'] = { 'healing', 'Sits on a friend and heals them when they are hit, then jumps to the next friend.', 'sim' },
    ['Binding Heal'] = { 'healing', 'Heals a friend and you at the same time.', 'sim' },
    ['Lightwell'] = { 'healing', 'Makes a well of light your group can click for healing.', 'guide' },
    ['Lightwell Renew'] = { 'healing', 'The heal a Lightwell gives the friend who clicks it.', 'guide' },
    -- the group
    ['Power Word: Fortitude'] = { 'group', 'Gives more Stamina (health). Put it on yourself and your group.', 'guide' },
    ['Prayer of Fortitude'] = { 'group', 'Power Word: Fortitude on your whole group at once.', 'guide' },
    ['Divine Spirit'] = { 'group', 'Gives more Spirit (mana coming back).', 'guide' },
    ['Prayer of Spirit'] = { 'group', 'Divine Spirit on your whole group at once.', 'guide' },
    ['Shadow Protection'] = { 'group', 'Helps someone resist Shadow damage.', 'guide' },
    ['Prayer of Shadow Protection'] = { 'group', 'Shadow Protection on your whole group at once.', 'guide' },
    ['Dispel Magic'] = { 'group', 'Takes a bad magic effect off a friend, or a good one off an enemy.', 'guide' },
    ['Cure Disease'] = { 'group', 'Takes a disease off someone.', 'guide' },
    ['Abolish Disease'] = { 'group', 'Takes diseases off someone over a few seconds.', 'guide' },
    ['Power Infusion'] = { 'group', 'Makes a friend\'s spells stronger and cheaper for a short while.', 'guide' },
    ['Vampiric Embrace'] = { 'group', 'Your Shadow damage heals your group a little.', 'guide' },
    -- other
    ['Shadowform'] = { 'other', 'A Shadow form: Shadow spells hit harder and cost less, but no Holy spells in it.', 'guide' },
    ['Inner Focus'] = { 'other', 'Your next spell costs no mana and is more likely to hit hard.', 'guide' },
    ['Resurrection'] = { 'other', 'Brings a dead friend back to life, out of combat.', 'guide' },
    ['Levitate'] = { 'other', 'You float: no fall damage, and you can walk on water.', 'guide' },
    ['Mind Vision'] = { 'other', 'You see through someone else\'s eyes for a while.', 'guide' },
  },
}
