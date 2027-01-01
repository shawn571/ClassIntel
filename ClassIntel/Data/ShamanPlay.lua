local ADDON, CI = ...
-- ClassIntel / Data / ShamanPlay.lua                                               (D-014 part 9, D-023)
--
-- PURPOSE
--   How to play a Shaman right now (FR-NOW), as Data/WarlockPlay.lua. Elemental and Enhancement take WoWSims'
--   lists in ui/specs/shaman/<spec>/defaults.siml (their apl: blocks); Restoration takes the UI's default list,
--   chain_heal.apl.json, which only heals: its solo steps come from the guides. Enhancement's list tests the
--   Maelstrom Weapon talent (its Lightning Bolt step), which picks a variant; its Elemental Alacrity check (an
--   Elemental talent, 3 points, for Chain Lightning in a big pull) is left out with a reason. A Shaman never
--   gets a wand step (D-022).
--   Guide facts used (our own words; read 2026-12-20):
--     Method (method.gg/wow-forever/wow-forever-shaman-leveling-guide-and-talents, updated 24 Nov 2026): pull with
--     Flame Shock, put Searing Totem down, then melee with Frost or Earth Shock, and Flame Shock again when it ends;
--     Rockbiter Weapon to level 30, then a two-hander with Windfury Weapon; Searing Totem 10, Magma Totem 26,
--     Windfury Totem 32; Fire Nova (12) hits several enemies but makes them come for you on Forever; Earthbind
--     Totem to kite; bandages save mana; Enhancement is the strongest for leveling, with Stormstrike (talent, 25)
--     as its main hit; Earth Shock stops a spell; Rage of the Farseer (40) makes you attack faster.
--     Warcraft Tavern (warcrafttavern.com/forever/guides/shaman-leveling): pull with Lightning Bolt, Earth Shock,
--     another Bolt if your mana allows, then melee; Rockbiter Weapon on; Lightning Shield kept up; Earthbind Totem
--     (6) to kite; Searing Totem for one enemy, Magma Totem for several; only the totems you need; Healing Wave is
--     your heal; Enhancement: Windfury Weapon and Lightning Shield, Stormstrike when ready; Elemental runs short on
--     mana; Mana Spring Totem if you stay in one place; Frost Shock slows.
--     Warcraft Tavern's threat guide (D-021): in a group, keep your threat below the tank's.
--   D-024 (the user, from play): Flame Shock is good for Enhancement; the Shocks share one cooldown, so on an enemy
--   that casts spells, leave Flame Shock off and keep Earth Shock to interrupt.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s, vs = vs } end

local LSHIELD = guide('tavern', { 'Lightning Shield' }, 'Keep Lightning Shield on (until you have Water Shield).')
local WSHIELD = sim({ 'Water Shield' }, 'Keep Water Shield on, if you have it: it gives you mana back.')
local TOTEMS = sim({ 'Strength of Earth Totem', 'Windfury Totem', 'Mana Spring Totem' },
  'Before a long fight: Strength of Earth, Windfury and Mana Spring Totems, the ones you have.', { 'tough', 'trash', 'boss' })
local SEARING = guide('method', { 'Searing Totem' }, 'Searing Totem down near the enemy as you pull.', 'single')
local MAGMA = sim({ 'Magma Totem' }, 'With several enemies: Magma Totem down among them.', 'multi')
-- D-046 fix 5: Fire Nova bursts from your Fire totem (its own step says so), and Magma Totem comes at 26, so until
-- then the several-enemies steps put Searing Totem down for it (Method: Searing Totem is the Fire totem to 26)
local SEARING_MULTI = guide('method', { 'Searing Totem' }, 'With several enemies: Searing Totem down first, so Fire Nova has a Fire totem.', 'multi')
SEARING_MULTI.notKnown = 'Magma Totem'
local NOVA = sim({ 'Fire Nova' }, 'With several enemies near your Fire totem: Fire Nova (they will come for you).', 'multi')
local GROUP = guide('threat', { 'Lightning Bolt', 'Earth Shock' }, 'In a dungeon: let the tank pull and hit first, and slow down if an enemy turns on you.', { 'trash', 'boss' })
GROUP.free = true      -- how to behave in the group, not a rotation step: not counted in the 7 steps
local INTERRUPT = guide('method', { 'Earth Shock' }, 'If the enemy casts a spell: Earth Shock stops it. Your Shocks share one wait, so keep Earth Shock ready for that.', { 'quest', 'tough', 'trash', 'boss' })
local KITE = guide('method', { 'Earthbind Totem' }, 'If the fight goes badly: Earthbind Totem slows the enemy while you step back.', { 'tough' })
local SELF = guide('tavern', { 'Healing Wave', 'Lesser Healing Wave' }, 'When your health gets low: Healing Wave on yourself.', 'solo')
local REST = guide('method', nil, 'Between fights: drink to get your mana back, or bandage yourself to save it.')
REST.free = true      -- between fights, not a rotation step: not counted in the 7 steps
local LEVEL60 = 'a level 60 item the list uses before the pull or in a long fight; gear, not a leveling step'
local GEAR = { dark_rune = LEVEL60, demonic_rune = LEVEL60, headmasters_charge = LEVEL60,
  manual_crowd_pummeler = 'Manual Crowd Pummeler, a level 60 weapon the list swaps in; gear, not a leveling step',
  item_swap = 'a level 60 weapon swap (Manual Crowd Pummeler); gear, not a leveling step' }

CI.Data.PLAY.SHAMAN = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-shaman-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/shaman-leveling' },
    threat = { name = 'Warcraft Tavern threat guide', url = 'warcrafttavern.com/wow-classic/guides/threat-guide-reference-table', group = true },
    method_resto = { name = 'Method (Restoration)', url = 'method.gg/wow-forever/class-guides/restoration-shaman/rotation-and-playstyle' },
  },
  starter = {
    guide('tavern', { 'Rockbiter Weapon' }, 'Before you pull: Rockbiter Weapon on your weapon.'),
    guide('tavern', { 'Lightning Shield' }, 'Lightning Shield on, once you have it (level 8).'),
    guide('tavern', { 'Lightning Bolt' }, 'Pull with Lightning Bolt.'),
    guide('tavern', { 'Earth Shock' }, 'Earth Shock as the enemy comes (from level 4).'),
    guide('tavern', { 'Lightning Bolt' }, 'Another Lightning Bolt if your mana allows, then fight in melee.'),
    guide('tavern', { 'Healing Wave' }, 'When your health gets low: Healing Wave on yourself.'),
    REST,
  },
  specs = {
    elemental = {
      steps = {
        LSHIELD, WSHIELD, TOTEMS, GROUP,
        SEARING, SEARING_MULTI,
        MAGMA,
        sim({ 'Mana Tide Totem' }, 'In a long fight, when your mana gets low: Mana Tide Totem, if you have it.', { 'tough', 'boss' }),
        sim({ 'Lightning Mastery' }, 'Lightning Mastery whenever it is ready, if you have it.'),
        -- D-046 ruling: alone, Warcraft Tavern's Chain Lightning on Clearcasting only (it costs a lot of mana);
        -- several enemies and dungeons, the WoWSims list (whenever it is ready)
        guide('tavern', { 'Chain Lightning' }, 'Chain Lightning only when Clearcasting is up: it costs a lot of mana.', { 'quest', 'tough' }),
        sim({ 'Chain Lightning' }, 'Chain Lightning whenever it is ready.', { 'multi', 'trash', 'boss' }),
        NOVA,
        sim({ 'Flame Shock' }, 'Flame Shock on the enemy, if it is not on yet; not on an enemy that casts spells (keep Earth Shock ready).'),
        sim({ 'Lightning Bolt' }, 'Lightning Bolt the rest of the time.'),
        INTERRUPT, KITE, SELF,
        guide('tavern', { 'Mana Spring Totem' }, 'If you stay in one place for several fights: Mana Spring Totem for your mana.', { 'quest', 'multi' }),
        REST,
      },
      branches = { gear = GEAR },
    },
    enhancement = {
      steps = {
        guide('method', { 'Windfury Weapon', 'Rockbiter Weapon' }, 'Before you pull: Windfury Weapon on your weapon (Rockbiter Weapon until you learn it at 30).'),
        LSHIELD, WSHIELD, TOTEMS, GROUP,
        SEARING, SEARING_MULTI, MAGMA,
        sim({ 'Flame Shock' }, 'Pull with Flame Shock, and put it on again when it ends; not on an enemy that casts spells (keep Earth Shock ready).'),
        sim({ 'Stormstrike' }, 'Stormstrike whenever it is ready.'),
        sim({ 'Lightning Bolt' }, 'When Maelstrom Weapon has 5 stacks: Lightning Bolt.', nil, { mw = true }),
        sim({ 'Earth Shock' }, 'Earth Shock whenever it is ready. On an enemy that casts spells, save it to stop each spell: your Shocks share one wait.'),
        NOVA,
        guide('method', { 'Rage of the Farseer' }, 'On a tough enemy: Rage of the Farseer, if you have it.', { 'tough', 'boss' }),
        KITE, SELF,
        REST,
      },
      variants = { { key = 'mw', needs = { 'Maelstrom Weapon' }, label = 'Maelstrom Weapon build' } },
      skip = { ['Chain Lightning'] = 'the list casts it only with 3 points in Elemental Alacrity, an Elemental talent, in a big pull' },
      branches = {
        talents = { elemental_alacrity = 'Elemental Alacrity' },
        talentReasons = { ['Elemental Alacrity'] = 'an Elemental talent the list needs 3 points in before Chain Lightning; not part of leveling steps' },
        aurasKnown = { maelstrom_weapon = 'Maelstrom Weapon, a talent: it picks the Maelstrom Weapon build (its Lightning Bolt step)' },
        gear = GEAR,
      },
    },
    restoration = {
      steps = {
        LSHIELD, GROUP,
        guide('tavern', { 'Lightning Bolt' }, 'Alone: pull with Lightning Bolt, Earth Shock as it comes, then fight in melee.', 'solo'),
        SEARING, SEARING_MULTI, INTERRUPT, KITE, SELF,
        sim({ 'Mana Tide Totem' }, 'Healing a group, when your mana gets low: Mana Tide Totem.', 'group'),
        sim({ 'Riptide' }, 'Riptide on the tank whenever it is ready.', 'group'),
        -- D-046: Warcraft Tavern Shaman leveling (Forever): Chain Heal is best with 3 or more friends close together
        sim({ 'Chain Heal' }, 'Chain Heal for the rest, best with 3 or more friends close together: it heals more on a friend with your Riptide.', 'group'),
        guide('tavern', { 'Healing Wave' }, 'Healing Wave on one friend who is badly hurt.', 'group'),
        REST,
      },
      branches = { gear = { ['item 12662'] = 'Demonic Rune, a mana item the level 60 list uses; not part of leveling steps' } },
    },
  },
}
