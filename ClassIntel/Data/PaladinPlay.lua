local ADDON, CI = ...
-- ClassIntel / Data / PaladinPlay.lua                                                       (M3)
--
-- PURPOSE
--   The steps of "How to play right now" for a Paladin (FR-NOW), in our own words (NFR-03).
--     source 'sim': the step is in the WoWSims Forever level 60 list (Data/Rotations.lua, generated) and keeps its
--       place in that list; our line says what to do in plain words (WoWSims' conditions are not copied).
--     source 'guide': a leveling change, from the guide named in `guide` (GUIDES below), never its text.
--   A step is shown when the player knows one of its `spells` (by the spellbook name; none = always), and `when`
--   fits the page's toggle: 'single' / 'multi' (One enemy / Several enemies), or for a spec with toggle = 'party'
--   'solo' / 'group' (Alone / In a group); nil = both. Sim steps from the list's opener may come first. Tests check that every sim step's
--   spells are in the imported list, in its order, and that every spell of the list is a step or in `skip`.
--   Guide facts used (read 2026-12-19): Method's WoW Forever Paladin leveling guide (updated 14 Nov 2026): levels
--   1-10 Seal of Righteousness, Judgement, Holy Strike; Judgement off the global cooldown, the Seal stays on;
--   Consecration costs a lot of mana, use it with care in the open world; Seal of Fury is the tank seal and its
--   Judgement taunts; Blessing of Might at 4, Kings at 20. Warcraft Tavern's WoW Forever Paladin leveling guide:
--   Seal of Command from 20 in the Retribution build (Righteousness below 20 or with a one-hand weapon); Holy
--   Strike on cooldown from 6; Judgement as you run in; Blessing of Might and Retribution Aura (Retribution),
--   Blessing of Kings and Retribution Aura (Protection); Protection gathers about 4 enemies, then Consecration;
--   carry water. No drink threshold is given by either guide, so none is given here.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

local function sim(spells, text, when) return { spells = spells, text = text, source = 'sim', when = when } end
local function guide(g, spells, text, when) return { spells = spells, text = text, source = 'guide', guide = g, when = when } end

local WATER = guide('tavern', nil, 'Carry water. Between fights, sit and drink when your mana runs low.')

CI.Data.PLAY.PALADIN = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-paladin-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/paladin-leveling' },
  },
  -- below level 10, or no spec yet (FR-NOW-5)
  starter = {
    guide('method', { 'Blessing of Might' }, 'Before you pull: put Blessing of Might on yourself.'),
    guide('method', { 'Seal of Righteousness' }, 'Keep Seal of Righteousness on.'),
    guide('tavern', { 'Judgement' }, 'Judgement as you run in, then whenever it is ready. Your Seal stays on.'),
    guide('tavern', { 'Holy Strike' }, 'Holy Strike whenever it is ready.'),
    WATER,
  },
  specs = {
    retribution = {
      steps = {
        guide('tavern', { 'Retribution Aura', 'Blessing of Might' }, 'Before you pull: Blessing of Might on yourself (and Retribution Aura, once you have it).'),
        sim({ 'Seal of Command', 'Seal of Righteousness' }, 'Keep a Seal on: Seal of Command if you have it, else Seal of Righteousness.'),
        sim({ 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.'),
        sim({ 'Hammer of Wrath' }, 'Hammer of Wrath when the enemy is nearly dead (it only works then).'),
        sim({ 'Holy Strike' }, 'Holy Strike whenever it is ready.'),
        sim({ 'Consecration' }, 'Consecration when two or more enemies are around you. It costs a lot of mana.', 'multi'),
        sim({ 'Exorcism' }, 'Exorcism when it is ready and you have mana to spare.'),
        WATER,
      },
      -- in the level 60 list, left out while leveling (each with why)
      skip = {
        ['Seal of Fury'] = 'at 60 only with an item swap; its Judgement taunts, which a damage dealer does not want',
        ['Seal of the Crusader'] = 'a raid seal for the group\'s Judgement',
      },
    },
    protection = {
      steps = {
        guide('tavern', { 'Righteous Fury', 'Retribution Aura', 'Blessing of Kings' }, 'Before you pull: turn on the ones you have of Righteous Fury (enemies attack you more), Retribution Aura and Blessing of Kings.'),
        guide('tavern', { 'Seal of Fury' }, 'Keep Seal of Fury on. Its Judgement makes the enemy attack you.'),
        guide('tavern', { 'Consecration' }, 'Gather the enemies around you (about 4), then Consecration.', 'multi'),
        sim({ 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.'),
        sim({ 'Swift Judgement' }, 'Swift Judgement whenever it is ready: a second Judgement with its own wait.'),
        sim({ 'Holy Shock' }, 'Holy Shock whenever it is ready.'),
        sim({ 'Holy Shield' }, 'Holy Shield whenever it is ready: you block more often.'),
        sim({ 'Holy Strike' }, 'Holy Strike whenever it is ready.'),
        sim({ 'Exorcism' }, 'Exorcism when it is ready and you have mana to spare.'),
        WATER,
      },
      skip = {
        ['Seal of the Crusader'] = 'a raid seal for the group\'s Judgement',
      },
    },
    holy = {
      steps = {
        guide('method', { 'Seal of Righteousness' }, 'Alone, you fight in melee: keep Seal of Righteousness on.', 'solo'),
        guide('tavern', { 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.', 'solo'),
        guide('tavern', { 'Holy Strike' }, 'Holy Strike whenever it is ready.', 'solo'),
        sim({ 'Oath of Light' }, 'Healing a group: put Oath of Light on before the fight.', 'group'),
        sim({ 'Holy Shock' }, 'Holy Shock whenever it is ready (with Light\'s Vigil first, if you have it).', 'group'),
        sim({ 'Divine Favor' }, 'Divine Favor, then Holy Light, for one very big heal.', 'group'),
        sim({ 'Holy Light' }, 'Holy Light for big heals while your mana is high.', 'group'),
        sim({ 'Flash of Light' }, 'Flash of Light for small, quick, cheap heals.', 'group'),
        WATER,
      },
      skip = { ["Light's Vigil"] = 'said in the Holy Shock step' },
      toggle = 'party',
    },
  },
}
