local ADDON, CI = ...
-- ClassIntel / Data / PaladinPlay.lua                                                       (M3)
--
-- PURPOSE
--   The steps of "How to play right now" for a Paladin (FR-NOW), in our own words (NFR-03).
--     source 'sim': the step is in the WoWSims Forever level 60 list (Data/Rotations.lua, generated) and keeps its
--       place in that list; our line says what to do in plain words (WoWSims' conditions are not copied).
--     source 'guide': a leveling change, from the guide named in `guide` (GUIDES below), never its text.
--   A step is shown when the player knows one of its `spells` (by the spellbook name; none = always), and it is
--   tagged for the situation (D-020, Core/Situation.lua): `when` 'single' (Questing, Tough enemy, Dungeon: boss),
--   'multi' (Several enemies, Dungeon: trash), 'solo' (the three alone), 'group' (the two dungeon ones), a list of
--   situation keys, or nil = all five. Sim steps from the list's opener may come first. Tests check that every sim step's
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

-- vs: the talent variants a step belongs to (nil = all). A spec's `variants` are tried in order; the first whose
-- `needs` (bought talent names, all of them) are all bought wins, else 'base'. `branches` names what the spec's
-- level 60 list tests (Data/Rotations.lua `talents`, `spellsKnown`, `mobTypes`, `gear`): every one must be here,
-- as a talent name the variants use, or with the reason it is left out of leveling (Tests/test_play.lua, D-014).
-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s } end

-- Exorcism works on Undead and Demons only (the game's tooltip, checked by the user in game, D-014).
local EXORCISM = 'Exorcism when the enemy is Undead or a Demon and it is ready.'
-- D-020 guide steps (Method's and Warcraft Tavern's Paladin guides, read 2026-12-20, our words): Divine Protection
-- stops all damage for a few seconds and Hammer of Justice stuns to give time to heal (Method); Righteous Fury
-- raises the threat you cause (Method); Blessing or Seal of Wisdom for mana, and Lay on Hands, a full heal that uses
-- all your mana (Warcraft Tavern). Neither guide says how to pull or when to wait for the tank.
local TOUGH = guide('tavern', { 'Divine Protection' }, 'Tough fight: when your health gets low, Divine Protection (nothing can hurt you for a few seconds), then heal yourself with Holy Light.', { 'tough' })
-- D-041: Judgement of Command (the Judgement of Seal of Command) deals twice the damage to a stunned enemy
-- (WoWSims Forever sim/paladin/seal_of_command.go at fd91935: the game halves it on an enemy not stunned).
local HOJ = guide('tavern', { 'Hammer of Justice' }, 'Tough fight: Hammer of Justice to stun the enemy, then Judgement while it is stunned: with Seal of Command on, that Judgement hits twice as hard.', { 'tough' })
HOJ.alts = { 'Tough fight: Hammer of Justice stuns the enemy, which gives you time to heal.' }
local WATER = guide('tavern', nil, 'Carry water. Between fights, sit and drink when your mana runs low.')
-- D-046: group basics for Retribution (a ClassIntel inference; free, not one of the 7 steps). No spell gate, so the
-- one Consecration threshold (Warcraft Tavern, 4 or more) stays its own step's.
local GROUP = { text = 'In a dungeon: let the tank pull and hit first. Consecration only once the tank has the pack, and never near a crowd-controlled enemy.',
  source = 'own', noteKey = 'PLAY_INFERENCE', sits = { 'trash', 'boss' }, free = true,
  alts = { 'In a dungeon: let the tank pull and hit first, and never hit a crowd-controlled enemy.' } }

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
        GROUP, TOUGH, HOJ,
        sim({ 'Seal of Command' }, 'Swap Seals: Seal of Command until 3 Echoes, then Seal of Righteousness (if Judgement is not ready by your next swing). After 1 Echo, back to Command.', nil, { uw = true }),
        sim({ 'Seal of Command' }, 'Keep Seal of Command on.', nil, { soc = true }),
        sim({ 'Seal of Righteousness' }, 'Keep Seal of Righteousness on.', nil, { base = true }),
        sim({ 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.'),
        sim({ 'Hammer of Wrath' }, 'Hammer of Wrath when the enemy is nearly dead (it only works then).'),
        sim({ 'Holy Strike' }, 'Holy Strike whenever it is ready.'),
        guide('tavern', { 'Consecration' }, 'Consecration when 4 or more enemies are around you. It costs a lot of mana.', 'multi'),   -- D-041: one threshold, Warcraft Tavern's "about 4"
        sim({ 'Exorcism' }, EXORCISM),
        WATER,
      },
      variants = {
        { key = 'uw', needs = { 'Unsealed Wrath', 'Seal of Command' }, label = 'Unsealed Wrath build' },
        { key = 'soc', needs = { 'Seal of Command' }, label = 'Seal of Command build' },
      },
      branches = {
        talents = { unsealed_wrath = 'Unsealed Wrath', seal_of_command_rank1 = 'Seal of Command' },
        gear = {
          manual_crowd_pummeler = 'a level 60 dungeon weapon used for one burst; not while leveling',
          item_swap = 'a weapon swap at 60 for the Pummeler; not while leveling',
        },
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
        guide('method', { 'Righteous Fury' }, 'In a dungeon you tank: keep Righteous Fury on, so the enemies attack you and not your group.', { 'trash', 'boss' }),
        TOUGH, HOJ,
        guide('tavern', { 'Seal of Fury' }, 'Keep Seal of Fury on. Its Judgement makes the enemy attack you.'),
        guide('tavern', { 'Consecration' }, 'Gather 4 or more enemies around you, then Consecration.', 'multi'),
        sim({ 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.'),
        sim({ 'Swift Judgement' }, 'Swift Judgement whenever it is ready: a second Judgement with its own wait.'),
        sim({ 'Holy Shock' }, 'Holy Shock while your Consecration is on the enemy (Consecrated Ground makes it hit harder then).', nil, { cg = true }),
        sim({ 'Holy Shock' }, 'Holy Shock whenever it is ready.', nil, { base = true }),
        sim({ 'Holy Shield' }, 'Holy Shield whenever it is ready: you block more often.'),
        sim({ 'Holy Strike' }, 'Holy Strike whenever it is ready.'),
        sim({ 'Exorcism' }, EXORCISM),
        WATER,
      },
      variants = { { key = 'cg', needs = { 'Consecrated Ground' }, label = 'Consecrated Ground build' } },
      branches = { talents = { consecrated_ground = 'Consecrated Ground' } },
      skip = {
        ['Seal of the Crusader'] = 'a raid seal for the group\'s Judgement',
      },
    },
    holy = {
      steps = {
        guide('method', { 'Seal of Righteousness' }, 'Alone, you fight in melee: keep Seal of Righteousness on.', 'solo'),
        guide('tavern', { 'Judgement' }, 'Judgement whenever it is ready. Your Seal stays on.', 'solo'),
        guide('tavern', { 'Holy Strike' }, 'Holy Strike whenever it is ready.', 'solo'),
        TOUGH, HOJ,   -- D-046: Holy had no Hammer of Justice step (Protection and Retribution do)
        sim({ 'Oath of Light' }, 'Healing a group: put Oath of Light on before the fight.', 'group'),
        sim({ 'Holy Shock' }, 'Holy Shock whenever it is ready (with Light\'s Vigil first, if you have it).', 'group'),
        sim({ 'Divine Favor' }, 'Divine Favor, then Holy Light, for one very big heal.', 'group'),
        sim({ 'Holy Light' }, 'Holy Light for big heals while your mana is high.', 'group'),
        sim({ 'Flash of Light' }, 'Flash of Light for small, quick, cheap heals.', 'group'),
        guide('tavern', { 'Lay on Hands' }, 'If someone is about to die: Lay on Hands heals them fully, but uses all your mana.', 'group'),
        guide('tavern', { 'Blessing of Wisdom', 'Seal of Wisdom' }, 'Healing a group: Blessing of Wisdom on yourself, for more mana.', 'group'),
        WATER,
      },
      skip = { ["Light's Vigil"] = 'said in the Holy Shock step' },
      branches = { gear = {
        ['item 12662'] = 'Demonic Rune, a mana item the level 60 list uses; not part of leveling steps',
        ['item 13444'] = 'Major Mana Potion, a level 60 potion; not part of leveling steps',
        ['item 20520'] = 'Dark Rune, a mana item the level 60 list uses; not part of leveling steps',
      } },
    },
  },
}
