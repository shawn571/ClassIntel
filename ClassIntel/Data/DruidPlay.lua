local ADDON, CI = ...
-- ClassIntel / Data / DruidPlay.lua                                                (D-014 part 4)
--
-- PURPOSE
--   The steps of "How to play right now" for a Druid, in our own words (NFR-03), as Data/PaladinPlay.lua.
--   WoWSims Forever lists: Balance's list sits in balance/defaults.siml; Feral has feralcat/apls/adaptive.apl.siml
--   and feralbear/apls/adaptive.apl.siml, shown by the page's Cat Form / Bear Form toggle (`modeSpecs`: the
--   `feral_bear` entry is Feral's Bear Form steps, not a spec of its own); Restoration has no list, so its steps
--   come from the guides only (`noList`).
--   What the lists branch on: Balance casts Starfire only while Eclipse is up (a Balance talent), else Wrath. Cat:
--   with Shredding Attacks, Shred is the builder; without it, Claw (and Shred only with Clearcasting); Blood
--   Frenzy and Predatory Discipline only move Ferocious Bite's energy and combo point windows.
--   Guide facts used (read 2026-12-20, our words): Method's WoW Forever Druid leveling guide (updated 29 Nov
--   2026): levels 1-10, Wrath with Moonfire up, Rejuvenation to stay up, Mark of the Wild and Thorns on yourself;
--   Cat: Prowl, then Shred from behind (Ravage once you have it), Faerie Fire, Rake, Claw, then Rip on an enemy
--   that lives long, else Ferocious Bite; Shifting Power below 50 energy; Bear: Enrage, Demoralizing Roar, Maul,
--   Swipe with several enemies; Restoration is a dungeon off-spec. Warcraft Tavern's WoW Forever Druid leveling
--   guide: Thorns first, Wrath to pull, Moonfire, finish in melee when mana is low; Balance: Insect Swarm and
--   Moonfire kept up; Bear: Lacerate, Primal Bite on cooldown, Swipe or Maul; Restoration: Rejuvenation to keep
--   up, Regrowth for faster heals, Healing Touch for big ones, Swiftmend on a Rejuvenation target; Innervate and
--   water for mana.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s } end
-- D-021 point 2: Method and Warcraft Tavern both keep Moonfire up while leveling (notes above), so the step stays
-- in the short fights although the fight-length rule (sim) finds it costs more mana than Wrath below level 30
local function keep(step) step.keep = { 'method', 'tavern' }; return step end

local BUFF = guide('method', { 'Mark of the Wild', 'Thorns' }, 'Before you pull: Mark of the Wild and Thorns on yourself.')
local REST = guide('tavern', nil, 'Between fights: drink or eat to get your mana and health back.')
local RACIAL = 'a race\'s own spell (Elune\'s Light, Read Leyline) the list uses; not a class step'
local POTION = 'a potion the level 60 list drinks; not a leveling step'
local ITEMS = 'level 60 trinkets, runes and raid gear the list uses; not part of leveling steps'
local function gear(names)
  local out = {}
  for _, n in ipairs(names) do out[n] = ITEMS end
  return out
end

-- D-046: group basics no guide we read covers: a ClassIntel inference, labelled so; free (not counted in the 7 steps)
local GROUP = { text = 'In a dungeon: let the tank pull and hold the enemy a few seconds before you start. Don\'t hit an enemy someone has put to sleep or turned into a sheep.',
  source = 'own', noteKey = 'PLAY_INFERENCE', sits = { 'trash', 'boss' }, free = true }

CI.Data.PLAY.DRUID = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-druid-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/druid-leveling' },
    method_resto = { name = 'Method (Restoration)', url = 'method.gg/wow-forever/class-guides/restoration-druid/rotation-and-playstyle' },
    icyveins = { name = 'Icy Veins', url = 'icy-veins.com/wow-forever/feral-druid-leveling' },
  },
  starter = {
    BUFF,
    guide('tavern', { 'Wrath' }, 'Pull with Wrath.'),
    keep(guide('method', { 'Moonfire' }, 'Keep Moonfire on the enemy.')),
    guide('method', { 'Wrath' }, 'Wrath until the enemy is nearly dead or your mana is low, then finish it in melee.'),
    guide('method', { 'Rejuvenation', 'Healing Touch' }, 'When your health gets low: Rejuvenation (or Healing Touch between fights).'),
    REST,
  },
  specs = {
    balance = {
      steps = {
        BUFF, GROUP,
        sim({ 'Innervate' }, 'When your mana gets low: Innervate on yourself.'),
        sim({ 'Hurricane' }, 'With many enemies grouped together: Hurricane.', { 'multi' }),   -- D-046: in a dungeon, its own step (SituationSteps)
        keep(sim({ 'Moonfire' }, 'Moonfire on each enemy that will live a while.')),
        sim({ 'Insect Swarm' }, 'Insect Swarm on enemies that will live a while.'),
        sim({ 'Starfire' }, 'Starfire while Eclipse is up: each Wrath that lands gives it.', nil, { eclipse = true }),
        sim({ 'Wrath' }, 'Wrath the rest of the time.'),
        REST,
      },
      variants = { { key = 'eclipse', needs = { 'Eclipse' }, label = 'Eclipse build' } },
      branches = {
        spellReasons = { read_leyline = RACIAL },
        gear = gear({ 'dark_rune', 'demonic_rune', 'headmasters_charge' }),
      },
    },
    feral = {
      toggle = 'form',
      modeSpecs = { bear = 'feral_bear' },
      steps = {
        GROUP,
        sim({ 'Prowl', 'Dash', 'Ravage' }, 'Before you pull: Prowl, get behind the enemy (Dash to close in), then Ravage.'),
        sim({ 'Faerie Fire' }, 'Faerie Fire on enemies that will live a while: they take more from your hits.'),
        sim({ 'Ferocious Bite' }, 'Ferocious Bite to finish an enemy, or at 5 combo points with energy to spare.'),
        sim({ 'Shifting Power' }, 'Shifting Power when your energy is low: it gives you energy.'),
        sim({ 'Shred' }, 'Shred from behind to build combo points: Shredding Attacks makes it cheaper.', nil, { shred = true }),
        sim({ 'Shred' }, 'Shred when Clearcasting is up (it costs nothing then).', nil, { base = true }),
        sim({ 'Rip' }, 'Rip at 5 combo points on an enemy that will live a while.'),
        sim({ 'Rake' }, 'Rake on enemies that will live a while.'),
        sim({ 'Claw' }, 'Claw to build combo points.', nil, { base = true }),
        sim({ 'Claw' }, 'Claw when you can\'t get behind the enemy.', nil, { shred = true }),
        REST,
      },
      variants = { { key = 'shred', needs = { 'Shredding Attacks' }, label = 'Shredding Attacks build' } },
      branches = {
        talents = { blood_frenzy = 'Blood Frenzy', predatory_discipline = 'Predatory Discipline',
          shifting_power = 'Shifting Power', shredding_attacks = 'Shredding Attacks' },
        talentReasons = {
          ['Blood Frenzy'] = 'moves the energy Ferocious Bite waits for; the Bite step says "with energy to spare"',
          ['Predatory Discipline'] = 'moves the windows for Ferocious Bite and Faerie Fire; their steps stay the same',
        },
        spellsKnown = { faerie_fire = 'Faerie Fire' },
        spellReasons = { elunes_light = RACIAL, ['other.offensive_potion'] = POTION, ['other.resource_potion'] = POTION },
        aurasKnown = { energized = 'an energy buff from another player in a raid; not while leveling',
          faerie_fire_external = 'checks for another Druid\'s Faerie Fire in a raid; leveling, you cast your own',
          reduced_claw_and_rake_cost = 'a level 60 set bonus that makes Claw and Rake cheaper; raid gear' },
        gear = gear({ 'dark_rune', 'demonic_rune', 'item_swap', 'manual_crowd_pummeler', 'thistle_tea' }),
      },
      skip = { ['Innervate'] = 'the cat list uses it for its own mana at 60; see My kit and the Balance steps',
        ['Cat Form'] = 'the list shifts back into Cat Form after a heal or buff; see My kit' },
    },
    feral_bear = {
      steps = {
        sim({ 'Enrage', 'Maul' }, 'Before you pull: Enrage for rage, then Maul as you reach the enemy.'),
        sim({ 'Feral Charge' }, 'Feral Charge to reach the enemy.'),
        sim({ 'Barkskin' }, 'When you take a lot of damage: Barkskin.'),
        sim({ 'Frenzied Regeneration' }, 'When your health gets low: Frenzied Regeneration.'),
        sim({ 'Faerie Fire' }, 'Faerie Fire on the enemy you tank.'),
        sim({ 'Demoralizing Roar' }, 'Demoralizing Roar so the enemies near you hit softer.'),
        sim({ 'Primal Bite' }, 'Primal Bite whenever it is ready, to hold the enemy on you.'),
        sim({ 'Lacerate' }, 'Lacerate on the enemy you tank.'),
        -- D-046: a tactic (not one of the 7), so the step limit never pushes it off Several enemies
        (function() local s = sim({ 'Swipe' }, 'Swipe when two or more enemies are on you.', { 'multi' }); s.tac = true; return s end)(),
        sim({ 'Maul' }, 'Maul when your rage is high.'),
        REST,
      },
      branches = {
        spellsKnown = { faerie_fire = 'Faerie Fire', lacerate = 'Lacerate', primal_bite = 'Primal Bite' },
        spellReasons = { elunes_light = RACIAL, jom_gabbar = 'a level 60 trinket the list uses; gear',
          ['other.defensive_potion'] = POTION, ['other.offensive_potion'] = POTION },
        aurasKnown = { vindication = 'checks for a Paladin\'s Vindication on the enemy in a raid; not while leveling' },
        gear = gear({ 'adaptive_combat_assistant', 'arena_grand_master', 'badge_of_the_swarmguard', 'defilers_talisman',
          'earthstrike', 'flamebreak_talisman', 'goblin_sapper_charge', 'item_swap', 'kiss_of_the_spider', 'major_healthstone',
          'manual_crowd_pummeler', 'molten_heart_of_the_mountain', 'slayers_crest', 'smoking_heart_of_the_mountain',
          'talisman_of_arathor', 'vigilance_charm' }),
      },
    },
    restoration = {
      noList = true,
      steps = {
        guide('method', { 'Mark of the Wild', 'Thorns' }, 'Before you pull: Mark of the Wild and Thorns on yourself (and on your tank in a group).'),
        guide('tavern', { 'Rejuvenation' }, 'Keep Rejuvenation on whoever is taking damage.'),
        guide('tavern', { 'Swiftmend' }, 'Swiftmend on someone with Rejuvenation who needs a heal now.'),
        guide('tavern', { 'Regrowth' }, 'Regrowth for a faster heal.'),
        guide('tavern', { 'Healing Touch' }, 'Healing Touch for a big heal, when there is time to cast it.'),
        guide('tavern', { 'Wrath', 'Moonfire' }, 'Alone: Moonfire, then Wrath; save mana for healing yourself.', 'solo'),
        guide('tavern', { 'Innervate' }, 'When your mana gets low: Innervate on yourself.'),
        REST,
      },
    },
  },
}
