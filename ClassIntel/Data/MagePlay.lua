local ADDON, CI = ...
-- ClassIntel / Data / MagePlay.lua                                                 (D-014 part 5)
--
-- PURPOSE
--   The steps of "How to play right now" for a Mage, in our own words (NFR-03), as Data/PaladinPlay.lua.
--   WoWSims Forever lists (ui/specs/mage/dps/apls): one list per build and no talent checks inside them. Each spec
--   takes the list of the preset whose points sit in its tree (presets.ts): Arcane -> arcane.apl.json, Fire ->
--   deepFire.apl.json, Frost -> frost.apl.json. ffb (Fire + Frost) and arcaneFireFill (Arcane + Fire) are two-tree
--   level 60 builds, not a leveling spec's list.
--   What the lists branch on: the procs of talents. Arcane casts Arcane Missiles only while Missile Barrage is up,
--   and fills with Arcane Blast (a talent); Fire casts Pyroblast at 3 stacks of Heating Up and keeps 5 stacks of
--   Fire Vulnerability with Scorch (Improved Scorch); Frost casts Cone of Cold at 5 stacks of Winter's Chill and
--   Ice Lance with Fingers of Frost. Those talents pick our variants; without them the steps leave the proc out.
--   Guide facts used (read 2026-12-20, our words): Method's WoW Forever Mage leveling guide (updated 29 Nov 2026):
--   Frost for leveling; Frostbolt is the main spell to 60; Arcane Intellect and Frost Armor from level 1; conjured
--   water and food between pulls. Warcraft Tavern's WoW Forever Mage leveling guide: Fireball until Frostbolt at 4,
--   Fire Blast on cooldown, Frost Nova to get away, Polymorph to take one enemy out of a pull, a wand when mana is
--   low; Arcane: wand and Frostbolt until Arcane Blast; Fire: Fireball to pull and as filler, Scorch to 5 Improved
--   Scorch stacks, Pyroblast at 3 Heating Up stacks; Frost: Frost Nova then Ice Lance when nothing is lit.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s, vs = vs } end
local function set(...) local t = {}; for _, k in ipairs({ ... }) do t[k] = true end; return t end

local BUFF = guide('method', { 'Arcane Intellect', 'Frost Armor', 'Ice Armor', 'Mage Armor' }, 'Before you pull: Arcane Intellect and your armor spell on yourself.')
local REST = guide('tavern', { 'Conjure Water' }, 'Between fights: drink your conjured water (and eat) to get your mana and health back.')
REST.free = true      -- between fights, not a rotation step: not counted in the 7 steps
local NOVA = guide('tavern', { 'Frost Nova' }, 'If an enemy reaches you: Frost Nova, step away, and keep casting.')
-- D-046: in a dungeon (Warcraft Tavern Mage leveling, Forever: hold while the tank's hold is shaky; Frost Nova to get
-- away); free, not one of the 7 steps. No spell gate, so its lead is no repeat of the Frost Nova step.
local GROUP = guide('tavern', nil, 'In a dungeon: let the tank pull and hold the enemy first. If one turns on you: stop casting and Frost Nova.', { 'trash', 'boss' })
GROUP.free = true
-- D-022: the wand. Warcraft Tavern: finish with the wand when your mana is low. With Wand Specialization (Arcane,
-- tier 1: +13% / +25% wand damage, sim) the wand step moves up: after the opening spells (our leveling model,
-- tools/levelsim/fightlen.py: with it the wand takes a larger share of each kill and the rest gets shorter).
local WAND = guide('tavern', nil, 'When your mana is low: finish the enemy with your wand.', { 'quest', 'tough' })
WAND.wand, WAND.without = true, 'wandspec'
local WANDUP = sim(nil, 'Once your opening spells are on: finish the enemy with your wand to save mana (Wand Specialization makes it hit harder).', { 'quest', 'tough' })
WANDUP.wand, WANDUP.with = true, 'wandspec'
local WANDSPEC = { { key = 'wandspec', needs = { 'Wand Specialization' }, label = 'Wand Specialization' } }
local SKY = 'a race\'s own spell (Skyborne) the list uses before Evocation; not a class step'
local ITEMS = 'a level 60 item (Headmaster\'s Charge) the list uses before the pull; gear, not a leveling step'

CI.Data.PLAY.MAGE = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-mage-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/mage-leveling' },
    tavern_aoe = { name = 'Warcraft Tavern (AoE)', url = 'warcrafttavern.com/forever/guides/mage-aoe' },
  },
  starter = {
    BUFF,
    guide('tavern', { 'Frostbolt', 'Fireball' }, 'Frostbolt as your main spell (Fireball until you learn it at level 4).'),
    guide('tavern', { 'Fire Blast' }, 'Fire Blast whenever it is ready.'),
    NOVA,
    guide('tavern', { 'Polymorph' }, 'If two enemies come: Polymorph one and fight the other.', 'solo'),
    WAND,
    REST,
  },
  specs = {
    arcane = {
      steps = {
        BUFF, GROUP,
        sim({ 'Evocation' }, 'When your mana is nearly gone: Evocation.'),
        sim({ 'Arcane Missiles' }, 'Arcane Missiles when Missile Barrage lights up: it is fast and free then.', nil, set('full', 'barrage')),
        sim({ 'Arcane Wrath' }, 'Arcane Wrath whenever it is ready (Presence of Mind first, if you have it).'),
        sim({ 'Fire Blast' }, 'Fire Blast whenever it is ready.'),
        WANDUP,
        sim({ 'Arcane Blast' }, 'Arcane Blast the rest of the time.', nil, set('full', 'blast')),
        guide('tavern', { 'Frostbolt' }, 'Frostbolt the rest of the time, until you take the Arcane Blast talent.', nil, set('barrage', 'base')),
        WAND,
        NOVA,
        REST,
      },
      variants = {
        { key = 'full', needs = { 'Arcane Blast', 'Missile Barrage' }, label = 'Arcane Blast and Missile Barrage build' },
        { key = 'blast', needs = { 'Arcane Blast' }, label = 'Arcane Blast build' },
        { key = 'barrage', needs = { 'Missile Barrage' }, label = 'Missile Barrage build' },
      },
      extras = WANDSPEC,
      branches = {
        spellReasons = { ['1259705'] = SKY },
        gearItems = ITEMS,
      },
      skip = {
        ['Presence of Mind'] = 'the list casts it right before Arcane Wrath; the Arcane Wrath step says so',
      },
    },
    fire = {
      steps = {
        GROUP,
        BUFF,
        sim({ 'Evocation' }, 'When your mana is nearly gone: Evocation.'),   -- D-046: the same words as Arcane and Frost
        sim({ 'Pyroblast' }, 'Pyroblast when Heating Up reaches 3 stacks: it casts much faster then.', nil, set('full', 'heat')),
        sim({ 'Fire Blast' }, 'Fire Blast whenever it is ready.'),
        sim({ 'Scorch' }, 'On enemies that live a while: Scorch until they have 5 stacks of Fire Vulnerability.', nil, set('full', 'scorch')),
        sim({ 'Fireball' }, 'Fireball the rest of the time.'),
        WAND,
        NOVA,
        REST,
      },
      variants = {
        { key = 'full', needs = { 'Heating Up', 'Improved Scorch' }, label = 'Heating Up and Improved Scorch build' },
        { key = 'heat', needs = { 'Heating Up' }, label = 'Heating Up build' },
        { key = 'scorch', needs = { 'Improved Scorch' }, label = 'Improved Scorch build' },
      },
      extras = WANDSPEC,
      branches = {
        spellReasons = { ['1259705'] = SKY },
        gearItems = ITEMS,
      },
      skip = {
        ['Arcane Blast'] = 'the level 60 Fire build takes Arcane Blast from the Arcane tree; a Fire leveling build does not',
        ['Arcane Missiles'] = 'cast only with Missile Barrage, an Arcane talent the level 60 Fire build borrows; see the Arcane steps',
      },
    },
    frost = {
      steps = {
        BUFF, GROUP,
        sim({ 'Evocation' }, 'When your mana is nearly gone: Evocation.'),
        sim({ 'Cone of Cold', 'Ice Lance' }, 'With Fingers of Frost lit: Cone of Cold if they are close, else Ice Lance.', 'multi', set('full', 'fof')),
        sim({ 'Cone of Cold' }, 'Cone of Cold once the enemy has 5 stacks of Winter\'s Chill (stand close).', 'single', set('full', 'chill')),
        sim({ 'Ice Lance' }, 'Ice Lance while Fingers of Frost is lit.', 'single', set('full', 'fof')),
        sim({ 'Ice Barrier' }, 'Keep Ice Barrier up: cast it again when it is about to end.'),
        sim({ 'Blizzard' }, 'With three or more enemies: Blizzard. Being hit cuts it short, so keep mana for Frost Nova to get away (Method).', 'multi'),
        sim({ 'Frostbolt' }, 'Frostbolt the rest of the time.'),
        WAND,
        guide('tavern', { 'Frost Nova' }, 'If an enemy reaches you: Frost Nova, then Ice Lance or step away.'),
        REST,
      },
      variants = {
        { key = 'full', needs = { 'Fingers of Frost', 'Winter\'s Chill' }, label = 'Fingers of Frost and Winter\'s Chill build' },
        { key = 'fof', needs = { 'Fingers of Frost' }, label = 'Fingers of Frost build' },
        { key = 'chill', needs = { 'Winter\'s Chill' }, label = 'Winter\'s Chill build' },
      },
      extras = WANDSPEC,
      branches = {
        spellReasons = { ['1259705'] = SKY },
        gearItems = ITEMS,
      },
      skip = {
        ['Cold Snap'] = 'the level 60 list uses it to make Cone of Cold ready again; leveling, the guides keep it for Ice Block or Frost Nova (My kit)',
      },
    },
  },
}
