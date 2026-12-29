local ADDON, CI = ...
-- ClassIntel / Data / Warlock.lua                                                  (D-014 part 6)
--
-- PURPOSE
--   What each Warlock ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method, updated 10 Dec 2026; Warcraft Tavern; read
--   2026-12-20) say an ability is for. 'sim': read from WoWSims Forever's Warlock code at the pinned commit
--   (sim/warlock/*.go, MIT), used for the Forever-only names and talents: Bane of Agony (its damage grows in
--   thirds of its time on the enemy; agony.go), Bane of Doom (one big hit after a minute; doom.go), Bane of Havoc
--   (while it is on one enemy, part of the damage you deal to others is dealt to it too; bane_of_havoc.go), Wrack
--   (a channel that makes your Corruption, Siphon Life and Bane of Agony on the target tick faster; wrack.go),
--   Conflagrate (burns up your Immolate on the enemy for a hit; conflagrate.go), Incinerate (more damage to an
--   enemy with Immolate; incinerate.go), Shadowburn (gives the Soul Shard back if the enemy dies under it;
--   shadowburn.go) and Demonic Brand (Searing Pain brands the enemy, and your demon's next hits on it deal more;
--   talents_demonology.go, pets.go).
--   Role 'cc' (crowd control) for Death Coil: the guides keep it to stop an enemy, and its damage only matters at the end of
--   a long fight in the level 60 list (Data/WarlockPlay.lua skip).

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.WARLOCK = {
  class = 'WARLOCK',
  terms = {
    { 'Soul Shard', 'An item you get when an enemy dies under Drain Soul. Some demons, Healthstones and a few spells use one. Keep two or three.' },
    { 'Demon', 'Your pet. The Imp, Voidwalker, Succubus or Incubus and Felhunter each help in a different way.' },
    { 'Damage over time', 'A spell that keeps hurting the enemy for a while after you cast it, like Corruption.' },
    { 'Bane', 'A Warlock spell that hurts or harms an enemy for a long time. One Bane of yours at a time on an enemy.' },
    { 'Drain tanking', 'Letting the enemy hit you while Drain Life heals you, so you spend less time resting.' },
  },
  abilities = {
    -- damage: single enemy
    ['Shadow Bolt'] = { 'damage', 'Your first main spell: a bolt of shadow. Your filler until you have a wand.', 'guide' },
    ['Immolate'] = { 'damage', 'Sets the enemy on fire: a hit, then burning for a few seconds. Cheap, from level 1.', 'guide' },
    ['Corruption'] = { 'damage', 'Damage over time on the enemy. Put it on every enemy that will live a while.', 'guide' },
    ['Bane of Agony'] = { 'damage', 'Damage over time that grows the longer it is on the enemy. A good spell to pull with.', 'sim' },
    ['Bane of Doom'] = { 'damage', 'One big hit after a full minute. Only for an enemy that lives that long, like a boss.', 'sim' },
    ['Bane of Havoc'] = { 'damage', 'Put it on one enemy: it also takes part of the damage you deal to the others.', 'sim' },
    ['Siphon Life'] = { 'damage', 'Damage over time that heals you as it hurts the enemy.', 'guide' },
    ['Drain Life'] = { 'survival', 'A channel that takes health from the enemy and gives it to you.', 'guide' },
    ['Drain Soul'] = { 'damage', 'A channel that hurts the enemy. If it dies under it, you get a Soul Shard.', 'guide' },
    ['Searing Pain'] = { 'damage', 'A quick fire spell that makes the enemy angrier at you than other spells do.', 'guide' },
    ['Soul Fire'] = { 'damage', 'A slow, very big fire spell. It uses a Soul Shard.', 'guide' },
    ['Shadowburn'] = { 'damage', 'An instant hit to finish an enemy. It uses a Soul Shard, and gives it back if the enemy dies soon after.', 'sim' },
    ['Conflagrate'] = { 'damage', 'Burns up your Immolate on the enemy for one big instant hit.', 'sim' },
    ['Incinerate'] = { 'damage', 'A fire spell that hits harder when the enemy has your Immolate on it.', 'sim' },
    ['Wrack'] = { 'damage', 'A channel that makes your Corruption, Siphon Life and Bane of Agony on the enemy tick faster.', 'sim' },
    ['Amplify Curse'] = { 'damage', 'Makes your next Bane of Agony or curse stronger.', 'guide' },
    -- damage: several enemies
    ['Hellfire'] = { 'damage', 'Burns every enemy near you, and you too, while you channel it.', 'guide' },
    ['Rain of Fire'] = { 'damage', 'Fire falls on an area and burns every enemy in it while you channel.', 'guide' },
    -- survival
    ['Demon Skin'] = { 'survival', 'More armor and some health back over time. Keep it on.', 'guide' },
    ['Demon Armor'] = { 'survival', 'Demon Skin\'s stronger form, from level 20. Keep it on.', 'guide' },
    ['Life Tap'] = { 'other', 'Turns some of your health into mana. Use it when your health is high and mana low.', 'guide' },
    ['Health Funnel'] = { 'healing', 'Gives your demon some of your health while you channel it.', 'guide' },
    ['Shadow Ward'] = { 'survival', 'Soaks up some shadow damage for a short while.', 'guide' },
    ['Create Healthstone'] = { 'survival', 'Makes a Healthstone: use it in a fight for health. Make some for your group.', 'guide' },
    ['Create Soulstone'] = { 'group', 'Makes a Soulstone: put it on a friend so they can come back to life if they die.', 'guide' },
    ['Create Spellstone'] = { 'survival', 'Makes a stone you hold that you can use to block some magic damage.', 'guide' },
    ['Create Firestone'] = { 'damage', 'Makes a stone you hold that adds fire damage to your attacks.', 'guide' },
    ['Fel Domination'] = { 'other', 'Your next demon summon is much faster and cheaper.', 'guide' },
    ['Soul Link'] = { 'survival', 'Some of the damage you take goes to your demon instead.', 'guide' },
    ['Demonic Sacrifice'] = { 'damage', 'Sacrifices your demon for a strong bonus while you fight without one.', 'guide' },
    -- crowd control
    ['Fear'] = { 'cc', 'The enemy runs away in fear for a while. Damage can break it.', 'guide' },
    ['Howl of Terror'] = { 'cc', 'Enemies near you run away in fear.', 'guide' },
    ['Death Coil'] = { 'cc', 'The enemy runs in horror for a few seconds, and you get some health back.', 'guide' },
    ['Banish'] = { 'cc', 'Holds a demon or elemental out of the fight for a while.', 'guide' },
    ['Curse of Weakness'] = { 'cc', 'The enemy hits softer. Good on enemies that fight in melee.', 'guide' },
    ['Curse of Tongues'] = { 'cc', 'The enemy casts its spells more slowly. Good on casters.', 'guide' },
    ['Curse of Exhaustion'] = { 'cc', 'The enemy moves slowly.', 'guide' },
    ['Curse of Recklessness'] = { 'cc', 'The enemy can\'t run in fear and has less armor, but hits harder.', 'guide' },
    ['Curse of the Elements'] = { 'group', 'The enemy takes more fire, frost, arcane and shadow damage. Good on a long fight.', 'guide' },
    ['Curse of Idiocy'] = { 'cc', 'The enemy has less intellect and spirit.', 'guide' },
    ['Subjugate Demon'] = { 'cc', 'Takes control of a demon for a while.', 'guide' },
    ['Devour Magic'] = { 'healing', 'Your Felhunter eats a magic effect from a friend or an enemy.', 'guide' },
    -- demons
    ['Summon Imp'] = { 'damage', 'Calls your Imp, from level 1: it shoots fire and gives your group more stamina.', 'guide' },
    ['Summon Voidwalker'] = { 'tanking', 'Calls your Voidwalker, from level 10: it holds enemies on itself so you can cast.', 'guide' },
    ['Summon Succubus'] = { 'damage', 'Calls your Succubus, from level 20: it hits harder, and can charm an enemy still.', 'guide' },
    ['Summon Incubus'] = { 'damage', 'Calls your Incubus, from level 20: the same as the Succubus.', 'guide' },
    ['Summon Felhunter'] = { 'cc', 'Calls your Felhunter: it can stop an enemy\'s spell.', 'guide' },
    ['Inferno'] = { 'damage', 'Calls an Infernal from the sky for a while. It needs an item.', 'guide' },
    ['Ritual of Summoning'] = { 'group', 'With two more players, brings a friend to you.', 'guide' },
    ['Ritual of Doom'] = { 'other', 'Calls a Doomguard. It needs other players and an item.', 'guide' },
    -- other
    ['Unending Breath'] = { 'other', 'The target can breathe under water for a long time.', 'guide' },
    ['Detect Invisibility'] = { 'other', 'Lets the target see things that are invisible.', 'guide' },
    ['Sense Demons'] = { 'other', 'Shows demons near you on your minimap.', 'guide' },
    ['Eye of Kilrogg'] = { 'other', 'Calls an eye you can move to scout ahead.', 'guide' },
    ['Drain Mana'] = { 'other', 'A channel that takes mana from the enemy and gives it to you.', 'guide' },
  },
}
