local ADDON, CI = ...
-- ClassIntel / Data / WarlockPlay.lua                                              (D-014 part 6)
--
-- PURPOSE
--   The steps of "How to play right now" for a Warlock, in our own words (NFR-03), as Data/PaladinPlay.lua.
--   WoWSims Forever lists: the Warlock lists sit in build files (ui/specs/warlock/dps/builds/*.build.json,
--   player.rotation). Each spec takes the build whose points sit in its tree: Affliction aff_wrack, Demonology
--   demo_shadow_brand, Destruction destro (Talent_Branches.md).
--   What the lists branch on: the number of enemies (several: Hellfire, Bane of Havoc, Immolate on each); how long
--   the fight has left (Bane of Doom only with a minute to go, a damage over time only if the enemy lives longer
--   than it lasts: the D-020 situations do that job, Core/Situation.lua); Shadow Trance, Nightfall's proc
--   (Affliction: an instant Shadow Bolt); Demonic Brand on the enemy (Demonology: Searing Pain to brand it).
--   Conflagrate, Shadowburn and Incinerate are talent spells: their steps show once you have them.
--   Left out of leveling, each with its reason in `branches`: Revelation (a weapon enchant), Blood Fury (an Orc
--   racial), level 60 items.
--   Guide facts used (read 2026-12-20, our words): Method's WoW Forever Warlock leveling guide (updated 10 Dec
--   2026): Immolate from level 1, Demon Skin, the Imp out from level 1, the Voidwalker at 10 to tank, the Succubus
--   at 20; Corruption and Bane of Agony on enemies that will live long enough; a wand as early as you can, over
--   Drain Life unless you need the health; drain tanking from about level 30; Affliction is the leveling spec,
--   Demonology takes Demonic Brand, Destruction has the weakest sustain. Warcraft Tavern's WoW Forever Warlock
--   leveling guide: send your demon in, Bane of Agony to pull from 8, Corruption from 4, Immolate on enemies that
--   live long enough, then the wand (Shadow Bolt until you have one); Life Tap between pulls; a second enemy:
--   Fear it, put your damage over time on it, and finish the first; Conflagrate and Shadowburn for burst,
--   Incinerate as the Destruction filler from 40.
--   The guides read say nothing we could use on dungeons, threat or tough enemies; no such steps are written.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s, vs = vs } end
local function set(...) local o = {}; for _, k in ipairs({ ... }) do o[k] = true end return o end

local BUFF = guide('tavern', { 'Demon Armor', 'Demon Skin' }, 'Before you pull: Demon Armor on, your demon out; send it in first.', { 'quest', 'tough', 'multi' })
-- D-046 fix 2: the short form says Demon Armor only as a level to come (opt), so it shows with Demon Skin at 10-19
BUFF.alts = { { text = 'Before you pull: Demon Skin on (Demon Armor from 20), your demon out; send it in first.', opt = { 'Demon Armor' } } }
-- D-021: in a dungeon, from Warcraft Tavern's threat guide (keep your threat below the tank's; slow down if needed)
-- and its healing guide (the tank pulls). No guide we use covers Fear or Soulstone in a group: PLAY_GAP_WARLOCK.
local GROUP = guide('threat', { 'Demon Armor', 'Demon Skin' }, 'In a dungeon: Demon Armor (Demon Skin before 20) on and your demon out. Let the tank pull and hit first, and slow down if an enemy turns on you.', { 'trash', 'boss' })
GROUP.noteKey = 'PLAY_GAP_WARLOCK'
GROUP.free = true      -- how to behave in the group, not a rotation step: not counted in the 7 steps
-- D-046: Icy Veins Affliction leveling (Forever, read by the owner): dismiss your demon before a ledge; free, as GROUP
local LEDGE = guide('icyveins', { 'Summon Imp', 'Summon Voidwalker' }, 'Before you jump down a ledge in a dungeon: dismiss your demon, so it doesn\'t pull enemies on the way.', { 'trash' })
LEDGE.free = true
local PET = guide('tavern', { 'Summon Voidwalker', 'Summon Imp' }, 'Send your demon at the enemy first; the Voidwalker holds it on itself.', 'solo')
local WAND = guide('method', nil, 'Once your damage over time spells are on: finish the enemy with your wand to save mana (Shadow Bolt until you have a wand).', { 'quest', 'tough' })
WAND.wand = true      -- D-022: a wand step (the note says so when the ranged slot holds no wand)
local WANDSTART = guide('tavern', { 'Shadow Bolt' }, 'Shadow Bolt until it dies, or your wand once you have one.')
WANDSTART.wand = true
local FEAR = guide('tavern', { 'Fear' }, 'If a second enemy comes: Fear it, put your damage over time on it, and finish the first. Watch where it runs: it can bring more back.', { 'multi' })
local REST = guide('tavern', { 'Life Tap' }, 'Between fights: Life Tap for mana, then eat to get your health back.', 'solo')
-- D-046: damage over time is left off Dungeon trash, which dies fast (owner ruling); Bane of Doom needs a minute,
-- so it is left off Several enemies (Questing drops it by the fight-length rule, and says so)
local NOTRASH = { 'quest', 'tough', 'multi', 'boss' }
local DOOM = sim({ 'Bane of Doom' }, 'On an enemy that will live a minute or more, like a boss: Bane of Doom.', { 'quest', 'tough', 'boss' })
local CORR = sim({ 'Corruption' }, 'Corruption on each enemy that will live a while.', NOTRASH)
local AGONY = sim({ 'Bane of Agony' }, 'Bane of Agony on an enemy that will live a while (Amplify Curse first, if you have it).', NOTRASH)
AGONY.keep = { 'method', 'tavern' }   -- D-021 point 2: both guides put it on every quest enemy
local TAP = sim({ 'Life Tap' }, 'When your mana is low and your health high: Life Tap.')
local HELL = sim({ 'Hellfire' }, 'With three or more enemies close around you: Hellfire (it burns you too).', 'multi')
local LEVEL60 = 'a level 60 item the list uses before the pull or in a long fight; gear, not a leveling step'

CI.Data.PLAY.WARLOCK = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-warlock-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/warlock-leveling' },
    icyveins = { name = 'Icy Veins (Affliction)', url = 'icy-veins.com/wow-forever/affliction-warlock-leveling' },
    threat = { name = 'Warcraft Tavern threat guide', url = 'warcrafttavern.com/wow-classic/guides/threat-guide-reference-table', group = true },
  },
  gaps = { 'Fear' },     -- D-021: group advice no guide we use gives (PLAY_GAP_WARLOCK)
  starter = {
    guide('method', { 'Demon Skin', 'Summon Imp' }, 'Before you pull: Demon Skin on, and your Imp out.'),
    PET,
    guide('method', { 'Immolate' }, 'Immolate the enemy as it comes: it is cheap.'),
    guide('tavern', { 'Corruption' }, 'Corruption on it once you have it (level 4).'),
    WANDSTART,
    FEAR,
    REST,
  },
  specs = {
    affliction = {
      steps = {
        BUFF,
        GROUP, LEDGE,
        FEAR,
        DOOM,
        CORR,
        AGONY,
        sim({ 'Siphon Life' }, 'Siphon Life on an enemy that will live a while: it heals you too.', NOTRASH),
        sim({ 'Shadow Bolt' }, 'Shadow Bolt when Shadow Trance lights up: it is instant then.', nil, set('nightfall')),
        WAND,
        TAP,
        sim({ 'Wrack' }, 'Once your damage over time spells are on: Wrack, to make them tick faster.', NOTRASH),
        REST,
      },
      variants = {
        { key = 'nightfall', needs = { 'Nightfall' }, label = 'Nightfall build' },
      },
      branches = {
        spellsKnown = { ['18881'] = 'Siphon Life' },
        aurasKnown = {
          ['17941'] = 'Shadow Trance, the proc of the Nightfall talent: it picks the Nightfall build (the talent, read by E-18)',
          ['17794'] = 'Shadow Vulnerability, from Improved Shadow Bolt, a Destruction talent this Affliction build does not take',
          ['20572'] = 'Blood Fury, an Orc racial the list uses with its cooldowns; a race\'s spell, not a class step',
        },
        gearItems = LEVEL60,
      },
      skip = {
        ['Amplify Curse'] = 'a cooldown the list uses right before Bane of Agony; the Bane of Agony step names it',
      },
    },
    demonology = {
      steps = {
        BUFF,
        GROUP, LEDGE,
        FEAR,
        DOOM,
        sim({ 'Searing Pain' }, 'Searing Pain when the enemy has no Demonic Brand: your demon\'s next hits on it deal more.', nil, set('brand')),
        AGONY,
        CORR,
        sim({ 'Immolate' }, 'With several enemies: Immolate on each one that will live a while.', { 'multi' }),
        sim({ 'Shadow Bolt' }, 'Shadow Bolt the rest of the time.'),
        WAND,
        TAP,
        HELL,
        REST,
      },
      variants = {
        { key = 'brand', needs = { 'Demonic Brand' }, label = 'Demonic Brand build' },
      },
      branches = {
        aurasKnown = {
          ['1323392'] = 'Revelation, a weapon enchant the list needs for its Shadow Bolt to keep Shadow Vulnerability up; gear, not a leveling step',
          ['17794'] = 'Shadow Vulnerability, from Improved Shadow Bolt; the list uses it only with the Revelation enchant (above)',
        },
        gearItems = LEVEL60,
      },
      skip = {
      },
    },
    destruction = {
      steps = {
        BUFF,
        GROUP, LEDGE,
        FEAR,
        sim({ 'Immolate' }, 'Pull with Immolate, and keep it on the enemy.'),
        DOOM,
        sim({ 'Bane of Havoc' }, 'With two or more enemies: Bane of Havoc on one; it takes part of your damage to the others.', 'multi'),
        AGONY,
        CORR,
        sim({ 'Conflagrate' }, 'Conflagrate when your Immolate is on the enemy: one big instant hit.'),
        sim({ 'Shadowburn' }, 'Shadowburn to finish an enemy; you get the Soul Shard back if it dies soon after.'),
        sim({ 'Incinerate' }, 'Incinerate the rest of the time: Immolate makes it hit harder.'),
        TAP,
        HELL,
        REST,
      },
      branches = {
        gearItems = LEVEL60,
      },
      skip = {
        ['Soul Fire'] = 'the list opens with this slow cast, which uses a Soul Shard; leveling, keep your shards for your demons and Healthstones (guide)',
        ['Amplify Curse'] = 'a cooldown the list uses right before Bane of Agony; the Bane of Agony step names it',
        ['Searing Pain'] = 'the level 60 list casts it only in the last second of a fight; leveling, Shadow Bolt or Incinerate does that job',
      },
    },
  },
}
