local ADDON, CI = ...
-- ClassIntel / Data / HunterPlay.lua                                               (D-014 part 7, D-023)
--
-- PURPOSE
--   How to play a Hunter right now (FR-NOW), as Data/WarlockPlay.lua. Every spec takes WoWSims' ranged ("turret")
--   list, turret.apl.siml (Data/Rotations.lua): the MM and SV builds use it, and the BM build uses it with its
--   Summon Hawk toggle on (turret_hawk.apl.siml). The toggles are the list's own variables, not talent checks, so
--   there are no variants: a talent spell's step (Summon Hawk, Sniper Shot, Bestial Wrath) shows once you know it.
--   The weave and melee lists are level 60 builds with a two-hander: not leveling steps (Talent_Branches.md).
--   Guide facts used (our own words; read 2026-12-20):
--     Method (method.gg/wow-forever/wow-forever-hunter-leveling-guide-and-talents, updated 28 Nov 2026): keep
--     Aspect of the Hawk up; the pet pulls and gets a few hits in before you shoot, so it keeps the enemy; Auto
--     Shot is your main damage; Serpent Sting is skipped on enemies that die fast; Concussive Shot slows to kite
--     before 10; Raptor Strike only when melee can't be avoided; from 10 the pet tanks; Mend Pet for tough
--     elites; Freezing Trap holds an enemy; Frost Trap slows; Summon Hawk (25) shares its cooldown with Arcane
--     Shot; Beast Mastery first.
--     Warcraft Tavern (warcrafttavern.com/forever/guides/hunter-leveling): early levels Aspect of the Monkey,
--     Auto Shot, Serpent Sting, Arcane Shot, Concussive Shot, Raptor Strike in melee; Beast Mastery: Aspect of
--     the Hawk, Auto Shot as you send the pet, Serpent Sting, then Arcane Shot, Aimed Shot, Bestial Wrath and
--     Rapid Fire on cooldown; if the pet loses the enemy: Wing Clip, Concussive Shot or Frost Trap; several
--     enemies: Frost Trap, Freezing Trap, Scatter Shot, Intimidation.
--     Warcraft Tavern's threat guide (D-021): in a group, keep your threat below the tank's.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s, vs = vs } end

local BUFF = guide('method', { 'Aspect of the Hawk', 'Aspect of the Monkey' }, 'Before you pull: Aspect of the Hawk on (Aspect of the Monkey until you learn it).')
local PET = guide('method', { 'Call Pet' }, 'Send your pet in first and let it hit a few times before you shoot, so the enemy stays on it.', 'solo')
local GROUP = guide('threat', { 'Call Pet', 'Auto Shot' }, 'In a dungeon: let the tank pull and hit first, and slow down if an enemy turns on you.', { 'trash', 'boss' })
GROUP.free = true      -- how to behave in the group, not a rotation step: not counted in the 7 steps
local MELEE = guide('tavern', { 'Wing Clip', 'Concussive Shot' }, 'If the enemy turns on you: Wing Clip or Concussive Shot, step back, and shoot.', 'solo')
local SECOND = guide('method', { 'Freezing Trap' }, 'If a second enemy comes: Freezing Trap it, and finish the first. Damage breaks the trap, so don\'t hit it.', { 'multi' })
-- D-046: Survival's melee branch. Mobalytics Survival (Forever, read by the owner): the pet holds the enemy, so melee
-- is safe; Warcraft Tavern: Raptor Strike, Mongoose Bite when it lights up (Forever 16, 5 s cooldown, after a dodge).
local SVMELEE = guide('mobalytics_sv', { 'Raptor Strike', 'Mongoose Bite' }, 'Your pet holds the enemy, so melee is safe: Raptor Strike, and Mongoose Bite when it lights up (after you dodge).')
local MULTI_AFTER = 'With two or more enemies: Multi-Shot first (it shares its cooldown with Aimed Shot).'
-- D-043 fix 4: the tough-enemy Mend Pet step is in Data/SituationSteps.lua (one step, not two)
local RAPID = guide('tavern', { 'Rapid Fire' }, 'Rapid Fire whenever it is ready.')
local MARK = sim({ 'Hunter\'s Mark' }, 'Hunter\'s Mark on the enemy, if it is not marked yet.')
local VOLLEY = sim({ 'Volley' }, 'With four or more enemies: Volley.', 'multi')
-- D-046: Forever's Multi-Shot (18) has a 6 s cooldown shared with Aimed Shot (WoWSims Forever category 2)
local MULTI = sim({ 'Multi-Shot' }, MULTI_AFTER, { 'multi' })   -- in a dungeon, its own step (SituationSteps)
local STING = sim({ 'Serpent Sting' }, 'Serpent Sting on an enemy that will live a while.')
local HAWK = sim({ 'Summon Hawk' }, 'Summon Hawk when it is ready (it shares its cooldown with Arcane Shot).')
local ARCANE = sim({ 'Arcane Shot' }, 'Arcane Shot whenever it is ready.')
local AIMED = sim({ 'Aimed Shot' }, 'Aimed Shot whenever it is ready, while your pet holds the enemy.')
local SNIPER = sim({ 'Sniper Shot' }, 'Sniper Shot when nothing above is ready: it is slow.')

local function list(extra)
  local t = { BUFF, GROUP, PET, MARK, VOLLEY, MULTI, SECOND, STING }
  for _, s in ipairs(extra or {}) do t[#t + 1] = s end
  for _, s in ipairs({ HAWK, ARCANE, AIMED, SNIPER, RAPID, MELEE }) do t[#t + 1] = s end
  return t
end

CI.Data.PLAY.HUNTER = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-hunter-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/hunter-leveling' },
    mobalytics_sv = { name = 'Mobalytics (Survival)', url = 'mobalytics.gg/wow-forever/classes/survival-hunter-guide-1-60-ludideo' },
    mobalytics_bm = { name = 'Mobalytics (Beast Mastery)', url = 'mobalytics.gg/wow-forever/classes/1-60-beast-mastery-hunter-leveling-guide' },
    threat = { name = 'Warcraft Tavern threat guide', url = 'warcrafttavern.com/wow-classic/guides/threat-guide-reference-table', group = true },
  },
  starter = {
    guide('tavern', { 'Aspect of the Monkey' }, 'Before you pull: Aspect of the Monkey on, once you have it (level 4).'),
    guide('tavern', { 'Auto Shot' }, 'Pull with your bow or gun: Auto Shot shoots on its own.'),
    guide('tavern', { 'Serpent Sting' }, 'Serpent Sting on the enemy as it comes.'),
    guide('tavern', { 'Arcane Shot' }, 'Arcane Shot whenever it is ready.'),
    guide('method', { 'Concussive Shot' }, 'Concussive Shot to slow it, then step back and keep shooting (level 8).'),
    guide('method', { 'Raptor Strike' }, 'Only if it reaches you anyway: Raptor Strike and fight in melee.'),
  },
  specs = {
    beastmastery = {
      steps = list({ guide('tavern', { 'Bestial Wrath' }, 'Bestial Wrath whenever it is ready: your pet hits much harder.') }),
    },
    marksmanship = { steps = list() },
    survival = { steps = list({ SVMELEE }) },
  },
}
