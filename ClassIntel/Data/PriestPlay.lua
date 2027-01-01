local ADDON, CI = ...
-- ClassIntel / Data / PriestPlay.lua                                               (D-014 part 8, D-022, D-023)
--
-- PURPOSE
--   How to play a Priest right now (FR-NOW), as Data/WarlockPlay.lua. Shadow takes WoWSims' Shadow list
--   (ui/specs/priest/dps/defaults.siml); Discipline and Holy take the healer test builds (disc_testing and
--   holy_testing.build.json), which only heal: their solo steps come from the guides. The lists test no talents,
--   so there are no variants: a talent spell's step (Mind Flay, Shadowform, Penance, Prayer of Mending) shows once
--   you know it. Wand Specialization is an extra (D-022): with it, the wand step moves up.
--   Guide facts used (our own words; read 2026-12-20):
--     Method (method.gg/wow-forever/wow-forever-priest-leveling-guide-and-talents, updated 5 Dec 2026): levels 1-3
--     Smite, then melee when your mana is low; 4-9 Smite, Shadow Word: Pain, Smite, melee; 10-39 Power Word:
--     Shield first, Mind Blast to pull, Shadow Word: Pain, then the wand (no mana number given); from 40, Shadow:
--     Mind Flay after Mind Blast, Shadow Word: Death when ready; Inner Fire matters when you fight alone; a Shadow
--     Priest can still heal a dungeon; the Priest has no good spell for many enemies.
--     Warcraft Tavern (warcrafttavern.com/forever/guides/priest-leveling): early: the wand, Lesser Heal when you are
--     low, Power Word: Shield if your casts are pushed back, Shadow Word: Pain when the mana allows; Discipline:
--     shield, Smite to pull, Shadow Word: Pain, the wand to finish, Penance after 30; Shadow: Mind Flay, Shadow
--     Word: Pain, Mind Blast, Devouring Plague; Psychic Scream (14) makes near enemies run, and they may bring
--     more; Spirit brings mana back; Holy is not a leveling spec.
--     Warcraft Tavern's threat guide (D-021): in a group, keep your threat below the tank's.
--   Shadow Word: Pain at level 10: the fight-length rule (D-021) says it does not pay in a quest fight, but both
--   guides put it on every quest enemy, so the guides' step stays (keep).

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s, vs = vs } end
local function keep(step) step.keep = { 'method', 'tavern' }; return step end

local BUFF = guide('method', { 'Inner Fire', 'Power Word: Fortitude' }, 'Before you pull: Inner Fire and Power Word: Fortitude on yourself.', { 'quest', 'tough', 'multi' })
local FORT = guide('tavern', { 'Power Word: Fortitude' }, 'Before the pull: Power Word: Fortitude on yourself and your group.', { 'trash', 'boss' })
-- D-046 fix 4: no spell gate. Its first spell, Shadow Word: Pain, does not pay in a level 10 short fight (D-021),
-- so the short-fight rule hid this group step on Dungeon trash at 10.
local GROUP = guide('threat', nil, 'In a dungeon: let the tank pull and hit first, and slow down if an enemy turns on you.', { 'trash', 'boss' })
GROUP.free = true      -- how to behave in the group, not a rotation step: not counted in the 7 steps
local SHIELD = guide('method', { 'Power Word: Shield' }, 'Power Word: Shield on yourself before you pull, so hits do not push your casts back.', 'solo')
local PULL = guide('method', { 'Mind Blast', 'Smite' }, 'Pull with Mind Blast from range (Smite until you learn it).', 'solo')
-- D-046: Icy Veins Shadow (Forever, read by the owner): Shadow Word: Pain on every enemy but one that dies within 9 s
local PAIN = guide('icyveins', { 'Shadow Word: Pain' }, 'Shadow Word: Pain on the enemy, unless it will die within 9 seconds.', 'solo')
PAIN.keep = { 'icyveins', 'method', 'tavern' }
local SCREAM = guide('tavern', { 'Psychic Scream' }, 'If a second enemy reaches you: Psychic Scream makes them run, but they may bring more back.', { 'multi' })
local SELF = guide('tavern', { 'Lesser Heal', 'Heal', 'Flash Heal' }, 'When your health gets low: heal yourself.', 'solo')
local REST = guide('tavern', nil, 'Between fights: drink to get your mana back (Spirit makes it come back faster).')
REST.free = true      -- between fights, not a rotation step: not counted in the 7 steps
-- D-022: the wand. Both guides: Shadow Word: Pain on, then the wand while your mana lasts. No guide gives a mana
-- number, so the step says when by the opening spells only.
local WAND = guide('method', nil, 'Once Shadow Word: Pain is on: finish the enemy with your wand while your mana comes back.', { 'quest', 'tough' })
WAND.wand, WAND.without = true, 'wandspec'
local WANDUP = sim(nil, 'Once Shadow Word: Pain is on: finish the enemy with your wand (Wand Specialization makes it hit harder).', { 'quest', 'tough' })
WANDUP.wand, WANDUP.with = true, 'wandspec'
local WANDSPEC = { { key = 'wandspec', needs = { 'Wand Specialization' }, label = 'Wand Specialization' } }
local RACIAL = 'a race spell of another race (Night Elf or Gnome); only that race has it'
local LEVEL60 = 'a level 60 item the list uses before the pull or in a long fight; gear, not a leveling step'
local MANA_ITEMS = {
  ['item 12662'] = 'Demonic Rune, a mana item the level 60 list uses; not part of leveling steps',
  ['item 13444'] = 'Major Mana Potion, a level 60 potion; not part of leveling steps',
  ['item 20520'] = 'Dark Rune, a mana item the level 60 list uses; not part of leveling steps',
}

-- the solo steps of a healing spec: the guides' leveling pattern (Method; Warcraft Tavern for Discipline)
local function solo(extra)
  local t = { BUFF, FORT, GROUP, SHIELD, PULL, PAIN, WANDUP }
  for _, s in ipairs(extra or {}) do t[#t + 1] = s end
  for _, s in ipairs({ WAND, SCREAM, SELF }) do t[#t + 1] = s end
  return t
end
local function add(t, list) for _, s in ipairs(list) do t[#t + 1] = s end; t[#t + 1] = REST; return t end

CI.Data.PLAY.PRIEST = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-priest-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/priest-leveling' },
    icyveins = { name = 'Icy Veins (Shadow)', url = 'icy-veins.com/wow-forever/shadow-priest-ranged-dps-pve-rotation-cooldowns-abilities' },
    tavern_disc = { name = 'Warcraft Tavern (Discipline)', url = 'warcrafttavern.com/forever/guides/discipline-priest' },
    tavern_sh = { name = 'Warcraft Tavern (Shadow)', url = 'warcrafttavern.com/forever/guides/shadow-priest' },
    threat = { name = 'Warcraft Tavern threat guide', url = 'warcrafttavern.com/wow-classic/guides/threat-guide-reference-table', group = true },
  },
  starter = {
    guide('method', { 'Smite' }, 'Pull with Smite.'),
    keep(guide('method', { 'Shadow Word: Pain' }, 'Shadow Word: Pain on the enemy, once you have it (level 4).')),
    (function() local s = guide('method', nil, 'Once Shadow Word: Pain is on: finish the enemy with your wand, once you have one.'); s.wand = true; return s end)(),
    guide('method', { 'Smite' }, 'No wand yet: Smite again, and hit it in melee when your mana runs low.'),
    guide('tavern', { 'Power Word: Shield' }, 'If hits push your casts back: Power Word: Shield on yourself (level 6).'),
    guide('tavern', { 'Lesser Heal' }, 'When your health gets low: Lesser Heal on yourself.'),
    REST,
  },
  specs = {
    shadow = {
      steps = {
        BUFF, FORT, GROUP, SHIELD,
        sim({ 'Shadowguard' }, 'Before the pull: Shadowguard on, if you have it.'),
        sim({ 'Mind Blast' }, 'Start with Mind Blast from range.'),
        sim({ 'Shadowform' }, 'Shadowform on, once you have it (you cannot cast Holy spells in it).'),
        sim({ 'Dark Sacrifice' }, 'When your mana gets low: Dark Sacrifice, if you have it (it costs some health).'),
        keep(sim({ 'Shadow Word: Pain' }, 'Shadow Word: Pain on the enemy, if it is not on yet.')),
        sim({ 'Devouring Plague' }, 'Devouring Plague on the enemy, if it is not on yet (it heals you too).'),
        sim({ 'Mind Blast' }, 'Mind Blast whenever it is ready.'),
        sim({ 'Shadow Word: Death' }, 'Shadow Word: Death whenever it is ready.'),
        sim({ 'Starshards' }, 'Starshards, if you have it, while Mind Blast is not ready.'),
        WANDUP,
        sim({ 'Mind Flay' }, 'Mind Flay the rest of the time.'),
        WAND, SCREAM, SELF,
        guide('method', { 'Renew', 'Heal', 'Flash Heal' }, 'In a dungeon you can also heal: if no one else heals, heal the tank first.', 'group'),
        REST,
      },
      extras = WANDSPEC,
      branches = {
        spellsKnown = { shadowguard = 'Shadowguard', elunes_light = 'Elune\'s Light', eureka = 'Eureka!' },
        spellReasons = { elunes_light = RACIAL, eureka = RACIAL },
        gear = { eye_of_the_beast = LEVEL60, headmasters_charge = LEVEL60, weakness_analyzer = LEVEL60 },
      },
    },
    discipline = {
      steps = add(solo({ guide('tavern', { 'Penance' }, 'Penance on the enemy whenever it is ready (from level 30).', 'solo') }), {
        sim({ 'Power Word: Shield' }, 'Healing a group: Power Word: Shield on the tank before the pull, and again when it can take one.', 'group'),
        sim({ 'Renew' }, 'Renew on anyone taking damage.', 'group'),
        sim({ 'Penance' }, 'Penance on a friend who is hurt badly.', 'group'),
        sim({ 'Heal' }, 'Heal for the rest of the healing.', 'group'),
      }),
      extras = WANDSPEC,
      branches = { gear = MANA_ITEMS },
    },
    holy = {
      steps = add(solo(), {
        sim({ 'Renew' }, 'Healing a group: Renew on anyone taking damage.', 'group'),
        sim({ 'Prayer of Mending' }, 'Prayer of Mending on the tank whenever it is ready.', 'group'),
        sim({ 'Flash Heal' }, 'Flash Heal when someone is hurt badly and quickly.', 'group'),
        sim({ 'Heal' }, 'Heal for the rest of the healing.', 'group'),
        sim({ 'Binding Heal' }, 'Binding Heal when you and a friend are both hurt.', 'group'),
      }),
      extras = WANDSPEC,
      branches = { gear = MANA_ITEMS },
    },
  },
}
