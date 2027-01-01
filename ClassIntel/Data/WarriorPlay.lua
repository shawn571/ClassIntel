local ADDON, CI = ...
-- ClassIntel / Data / WarriorPlay.lua                                              (D-014 part 2)
--
-- PURPOSE
--   The steps of "How to play right now" for a Warrior, in our own words (NFR-03), as Data/PaladinPlay.lua:
--   'sim' steps keep their place in the WoWSims Forever level 60 list (Data/Rotations.lua, generated); 'guide' steps
--   are leveling changes from the guide named. Fury: WoWSims has fury.apl.json (one-hand weapons) and
--   fury_2h.apl.json (a two-hander); at the pinned commit both give the same order of spells (they differ in rage
--   numbers), so the steps use fury.apl.json for either weapon.
--   Guide facts used (read 2026-12-20, our words): Method's WoW Forever Warrior leveling guide (updated 14 Nov 2026):
--   Battle Shout at 1, Rend and Charge at 4, Hamstring at 8, Sunder Armor and Defensive Stance at 10, Overpower 12,
--   Revenge and Demoralizing Shout 14, Victory Rush 20, Berserker Stance 30, Whirlwind 36; bandages from First Aid
--   between fights. Warcraft Tavern's WoW Forever Warrior leveling guide: early, Battle Shout, Charge, Rend, then
--   Heroic Strike with spare rage, Thunder Clap against several enemies; Arms: Overpower, Mortal Strike, Spearing
--   Strike against Giants and Dragonkin, Slam with Improved Slam; Fury: Bloodthirst, Whirlwind; Protection:
--   Shield Slam, Revenge, Thunder Clap; eat food between fights.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s } end

local REST = guide('method', nil, 'Between fights, eat food or use a bandage to get your health back.')
-- D-020 guide steps (read 2026-12-20, our words): Retaliation for a dangerous single enemy (Method); Defensive
-- Stance for threat, and Thunder Clap and Demoralizing Shout make a group of enemies hit softer (Warcraft Tavern).
-- Neither guide says how to pull or when to wait for the tank.
local RETAL = guide('method', { 'Retaliation' }, 'Tough fight: Retaliation, so the enemy is hit back each time it hits you.', { 'tough' })
local OPEN = guide('tavern', { 'Battle Shout', 'Charge' }, 'Before you pull: Battle Shout, then Charge in.')
-- D-046: group basics no guide we read covers for a damage Warrior: a ClassIntel inference; free (not in the 7)
local GROUP = { text = 'In a dungeon: let the tank hit first and build threat; hold Cleave, Whirlwind and Thunder Clap until it has the pack.',
  source = 'own', noteKey = 'PLAY_INFERENCE', sits = { 'trash', 'boss' }, free = true }
local SPEAR = 'Spearing Strike when the enemy is a Giant or Dragonkin: it deals much more to them.'
-- a reason for every item the level 60 lists use (trinkets, potions, raid gear)
local ITEMS = 'level 60 trinkets, potions and raid gear the list uses; not part of leveling steps'
local RAID_SHOUT = 'checks whether another Warrior in the raid gives Battle Shout; leveling, you give your own'
local WINDFURY = 'checks for a Shaman\'s Windfury Totem in a raid group; not while leveling alone'

CI.Data.PLAY.WARRIOR = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-warrior-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/warrior-leveling' },
    icyveins = { name = 'Icy Veins (Protection)', url = 'icy-veins.com/wow-forever/protection-warrior-tank-pve-rotation-cooldowns-abilities' },
  },
  starter = {
    OPEN,
    guide('tavern', { 'Rend' }, 'Rend on enemies that will live a while.'),
    guide('tavern', { 'Thunder Clap' }, 'Thunder Clap when two or more enemies are on you.', 'multi'),
    guide('tavern', { 'Heroic Strike' }, 'Heroic Strike when you have rage to spare.'),
    REST,
  },
  specs = {
    arms = {
      steps = {
        OPEN, GROUP, RETAL,
        sim({ 'Death Wish', 'Recklessness' }, 'On a hard fight: Death Wish first (and Recklessness, once you have it).'),
        sim({ 'Sweeping Strikes' }, 'With two or more enemies: Sweeping Strikes first.', 'multi'),
        sim({ 'Overpower' }, 'Overpower whenever it lights up (after the enemy dodges). Battle Stance only.'),
        sim({ 'Whirlwind' }, 'Whirlwind when two or more enemies are near you (Berserker Stance).', 'multi'),
        sim({ 'Slam' }, 'Slam whenever you have the rage: Improved Slam makes it quick.', nil, { islam = true }),
        -- D-046: Forever's Slam is a 1.5 s cast with a 15 s cooldown (WoWSims Forever spell rows 1240193 and 1464, and
        -- its slam.go has no swing reset), so the Classic "right after your swing" text went
        sim({ 'Slam' }, 'Slam whenever it is ready: a 1.5 second cast, every 15 seconds.', nil, { base = true }),
        sim({ 'Mortal Strike' }, 'Mortal Strike whenever it is ready.'),
        sim({ 'Execute' }, 'Execute when the enemy is nearly dead.'),
        sim({ 'Rend' }, 'Rend on enemies that will live a while.'),
        sim({ 'Spearing Strike' }, SPEAR),
        sim({ 'Cleave' }, 'Cleave instead of Heroic Strike when two enemies are near you.', 'multi'),
        sim({ 'Heroic Strike' }, 'Heroic Strike when your rage is high.', 'single'),
        sim({ 'Reckless Swings' }, 'Reckless Swings whenever it is ready, for more rage.'),
        REST,
      },
      variants = { { key = 'islam', needs = { 'Improved Slam' }, label = 'Improved Slam build' } },
      branches = {
        talents = { ['12862 r1'] = 'Improved Slam' },
        aurasKnown = { ['10612'] = WINDFURY, ['11551'] = RAID_SHOUT, ['25289'] = RAID_SHOUT },
        gearItems = ITEMS,
      },
      skip = {
        ['Sunder Armor'] = 'the level 60 list keeps it up for a raid; alone it costs rage for little',
        ['Berserker Stance'] = 'the list swaps stances for Whirlwind; the Whirlwind step says so',
        ['Battle Stance'] = 'the list swaps back for Overpower; the Overpower step says so',
        ['Bloodrage'] = 'gives rage; use it before a pull or when you are short (My kit)',
        ['Intercept'] = 'Charge comes first; Intercept is for Berserker Stance (My kit)',
        ['Berserker Rage'] = 'used at 60 against fear; see My kit',
      },
    },
    fury = {
      steps = {
        OPEN, GROUP, RETAL,
        sim({ 'Death Wish', 'Recklessness' }, 'On a hard fight: Death Wish first (and Recklessness, once you have it).'),
        sim({ 'Berserker Rage' }, 'Berserker Rage whenever it is ready: Improved Berserker Rage makes it give rage.', nil, { ibr = true }),
        sim({ 'Sweeping Strikes' }, 'With two or more enemies: Sweeping Strikes first.', 'multi'),
        sim({ 'Whirlwind' }, 'Whirlwind whenever it is ready (Berserker Stance).'),
        sim({ 'Overpower' }, 'Overpower whenever it lights up (after the enemy dodges). Battle Stance only.'),
        sim({ 'Spearing Strike' }, SPEAR),
        sim({ 'Execute' }, 'Execute when the enemy is nearly dead.'),
        sim({ 'Cleave' }, 'Cleave instead of Heroic Strike when two enemies are near you.', 'multi'),
        sim({ 'Bloodthirst' }, 'Bloodthirst whenever it is ready. It heals you a little.'),
        sim({ 'Heroic Strike' }, 'Heroic Strike when your rage is high.', 'single'),
        sim({ 'Rend' }, 'Rend on enemies that will live a while.'),
        sim({ 'Reckless Swings' }, 'Reckless Swings whenever it is ready, for more rage.'),
        REST,
      },
      variants = { { key = 'ibr', needs = { 'Improved Berserker Rage' }, label = 'Improved Berserker Rage build' } },
      branches = {
        talents = { ['20500 r1'] = 'Improved Berserker Rage' },
        spellsKnown = { ['1310222'] = 'Spearing Strike' },
        aurasKnown = { ['10612'] = WINDFURY, ['11551'] = RAID_SHOUT, ['25289'] = RAID_SHOUT },
        gearItems = ITEMS,
      },
      skip = {
        ['Sunder Armor'] = 'the level 60 list keeps it up for a raid; alone it costs rage for little',
        ['Berserker Stance'] = 'the list swaps stances for Whirlwind; the Whirlwind step says so',
        ['Battle Stance'] = 'the list swaps back for Overpower; the Overpower step says so',
        ['Bloodrage'] = 'gives rage; use it before a pull or when you are short (My kit)',
        ['Intercept'] = 'Charge comes first; Intercept is for Berserker Stance (My kit)',
      },
    },
    protection = {
      steps = {
        guide('tavern', { 'Battle Shout', 'Charge', 'Defensive Stance' }, 'Before you pull: Battle Shout, then Charge in. Tanking for a group: Defensive Stance.'),
        guide('tavern', { 'Thunder Clap', 'Demoralizing Shout' }, 'In a dungeon you tank: Thunder Clap and Demoralizing Shout on each pack, so the enemies hit softer.', { 'trash' }),
        sim({ 'Last Stand', 'Shield Wall' }, 'When your health gets low: Last Stand, then Shield Wall.'),
        sim({ 'Reckless Swings' }, 'Reckless Swings whenever it is ready, for more rage.'),
        sim({ 'Shield Block' }, 'Shield Block while an enemy is hitting you.'),
        sim({ 'Thunder Clap' }, 'Thunder Clap when two or more enemies are on you.', { 'multi' }),   -- D-043: in trash the tank step says it
        sim({ 'Execute' }, 'Execute when the enemy is nearly dead.'),
        sim({ 'Revenge' }, 'Revenge whenever it lights up (after you block, dodge or parry).'),
        sim({ 'Shield Slam' }, 'Shield Slam whenever it is ready.'),
        sim({ 'Sunder Armor' }, 'Sunder Armor to keep the enemy angry at you.', 'single'),
        sim({ 'Demoralizing Shout' }, 'Demoralizing Shout when several enemies are hitting you.', 'multi'),
        sim({ 'Heroic Strike' }, 'Heroic Strike when your rage is high.', 'single'),
        sim({ 'Cleave' }, 'Cleave instead of Heroic Strike when two enemies are near you.', 'multi'),
        REST,
      },
      branches = {
        aurasKnown = { ['11551'] = RAID_SHOUT, ['25289'] = RAID_SHOUT },
        gear = { item_swap = 'a weapon swap at 60 for Execute; not while leveling' },
        gearItems = ITEMS,
      },
      skip = {
        ['Death Wish'] = 'a damage cooldown the level 60 list uses with a two-tree build; not a tank\'s leveling step',
        ['Recklessness'] = 'a damage cooldown that makes you take more damage; not while tanking',
        ['Sweeping Strikes'] = 'an Arms talent the level 60 list uses with a two-tree build',
        ['Bloodthirst'] = 'a Fury talent the level 60 list uses with a two-tree build',
        ['Mortal Strike'] = 'an Arms talent the level 60 list uses with a two-tree build',
        ['Berserker Stance'] = 'the level 60 list swaps stance for a damage burst; a tank stays in Defensive Stance',
        ['Battle Stance'] = 'the level 60 opener starts in it for Charge; the first step says so',
        ['Rend'] = 'costs rage a tank needs for threat',
        ['Bloodrage'] = 'gives rage; use it before a pull or when you are short (My kit)',
      },
    },
  },
}
