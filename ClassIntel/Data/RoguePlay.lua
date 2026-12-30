local ADDON, CI = ...
-- ClassIntel / Data / RoguePlay.lua                                                (D-014 part 3)
--
-- PURPOSE
--   The steps of "How to play right now" for a Rogue, in our own words (NFR-03), as Data/PaladinPlay.lua.
--   WoWSims Forever has one Rogue list, ui/specs/rogue/dps/apls/default.apl.json, for all three specs: it picks its
--   finishers from the talents bought (any tree), so each spec here keeps its order and picks a variant from the
--   talents the list tests:
--     Rupture only with Blood Splatter or Hemorrhage, and never with Flawless Execution; at 3+ combo points, or 4+
--       with Death Mark. Cold Blood at 5 points, or 4+ with Mutilate. Eviscerate waits for Rupture with Serrated
--       Blades. Shank at 3 points or fewer with Boot Knife, else whenever energy allows.
--   The list's own settings switch off Slice and Dice, Backstab, the Ambush opener and Expose Armor (raid choices
--   at 60); the leveling guides use all of them, so those come back as guide steps.
--   Guide facts used (read 2026-12-20, our words): Method's WoW Forever Rogue leveling guide (updated 14 Nov 2026):
--   Stealth before a pull, Garrote if the enemy will live long, else Ambush; Shank whenever it is ready; build combo
--   points with Sinister Strike, Backstab or Mutilate; Slice and Dice first, then Eviscerate; Evasion when in
--   trouble; bandages from First Aid and poisons on your weapons between fights. Warcraft Tavern's WoW Forever
--   Rogue leveling guide: Blade Flurry against several enemies; Hemorrhage as the Subtlety builder.

CI = CI or {}
CI.Data = CI.Data or {}
CI.Data.PLAY = CI.Data.PLAY or {}

-- when: 'single' | 'multi' | 'solo' | 'group' (Core/Situation.lua maps it), or a list of D-020 situations
local function sits(when) if type(when) == 'table' then return nil, when end return when, nil end
local function sim(spells, text, when, vs) local w, s = sits(when); return { spells = spells, text = text, source = 'sim', when = w, sits = s, vs = vs } end
local function guide(g, spells, text, when) local w, s = sits(when); return { spells = spells, text = text, source = 'guide', guide = g, when = w, sits = s } end
-- D-046 fix 3: a step for one situation is a tactic (`tac`): it doesn't count toward the 7 steps (Core/Play.lua), so
-- it never pushes out the combo point builder or Evasion. A free step (`free`) doesn't count either (group basics).
local function tac(st) st.tac = true; return st end
local function own(text, sits) return { text = text, source = 'own', noteKey = 'PLAY_INFERENCE', sits = sits, free = true } end

local OPEN = guide('method', { 'Stealth', 'Ambush', 'Garrote' },
  'Before you pull: Stealth, get behind the enemy, then Ambush with a dagger in your main hand (or Garrote on an enemy that will live long).')
local PREMED = sim({ 'Premeditation' }, 'In Stealth, just before your opener: Premeditation, for 2 free combo points.')
local FLURRY = sim({ 'Blade Flurry' }, 'With two or more enemies: Blade Flurry, so your hits strike a second enemy.', 'multi')
local SHANK = sim({ 'Shank' }, 'Shank whenever it is ready, for energy. Needs a weapon in your off hand.')
local RUSH = sim({ 'Adrenaline Rush' }, 'On a hard fight: Adrenaline Rush, for fast energy.')
local SND = guide('method', { 'Slice and Dice' }, 'Slice and Dice before your other finishers, and keep it up: you attack faster.')
local GHOST = sim({ 'Ghostly Strike' }, 'Ghostly Strike whenever it is ready (from behind, or from any side with Dirty Deeds).')
local BUILD = sim({ 'Sinister Strike' }, 'Sinister Strike to build combo points.')
local BACKSTAB = guide('method', { 'Backstab' }, 'With a dagger, from behind: Backstab instead of Sinister Strike.', 'single')
-- D-049 (owner): with Hemorrhage (Subtlety talent, tier 5 = level 30) it is Subtlety's only builder, so the Sinister
-- Strike and Backstab builder steps end there; before it, Subtlety plays like Combat (a note says so)
local function until_(step, spell) local c = {}; for k, v in pairs(step) do c[k] = v end; c.notKnown = spell; return c end
local SUB_BUILD, SUB_BACKSTAB = until_(BUILD, 'Hemorrhage'), until_(BACKSTAB, 'Hemorrhage')
local SUB_NOTE = { text = 'Subtlety plays like Combat until Hemorrhage (30).', source = 'own', noteKey = 'PLAY_RULE_OWNER',
  free = true, notKnown = 'Hemorrhage', opt = { 'Hemorrhage' } }   -- names Hemorrhage before the player has it
-- D-049 audit: Mutilate needs a dagger in each hand, so with it Sinister Strike stays, for a Rogue without two daggers
local MUT_BUILD = sim({ 'Sinister Strike' }, 'Without a dagger in each hand: Sinister Strike to build combo points.', nil, { mutsplat = true, mut = true })
local BASE_BUILD = until_(BUILD, nil); BASE_BUILD.vs = { splat = true, base = true }
local EVADE = guide('method', { 'Evasion' }, 'When your health gets low: Evasion. If that is not enough, Vanish and get away.')
EVADE.free = true   -- D-046 fix 3: a way out, not a rotation step; never pushed out by the 7-step limit
-- D-020 guide steps (read 2026-12-20, our words): Kick to stop a spell (Warcraft Tavern); Feint lowers how angry
-- an enemy is at you (Method); Gouge and Cheap Shot stop a dangerous enemy (Method); Expose Armor for a dungeon
-- boss (Warcraft Tavern). Neither guide says how to pull or when to wait for the tank.
local KICK = tac(guide('tavern', { 'Kick' }, 'In a dungeon: Kick an enemy that is casting a spell.', { 'trash', 'boss' }))
-- D-046: Feint, or Vanish (22) when Feint is not ready (Warcraft Tavern Assassination, Forever)
local FEINT = tac(guide('tavern_ass', { 'Feint' }, 'In a dungeon: if an enemy turns on you, Feint (or Vanish if Feint isn\'t ready), so it goes back to the tank.', { 'trash', 'boss' }))
-- D-046: Gouge breaks on damage (Icy Veins Forever, read by the owner); Cheap Shot comes at 26 on Forever. At 30+
-- the Kidney Shot step (Data/SituationSteps.lua) says Cheap Shot, then Kidney Shot.
local STOP = tac(guide('icyveins', { 'Gouge', 'Cheap Shot' }, 'Tough fight: Gouge or Cheap Shot to stop a dangerous enemy for a moment (damage breaks Gouge).', { 'tough' }))
local EXPOSE = tac(guide('tavern_ass', { 'Expose Armor' }, 'On a dungeon boss: Expose Armor at 5 combo points, so your group\'s attacks hit it harder.', { 'boss' }))
-- D-046 fix 8: Forever's poisons come from a level 20 quest (Instant Poison), so the poison part names it
local REST = guide('method', nil, 'Between fights: eat food or use a bandage, and keep Instant Poison on your weapons.')
local GROUP = own('In a dungeon: let the tank pull and hit first, then attack its enemy from behind. Don\'t hit an enemy that is sapped or sheeped.', { 'trash', 'boss' })
local SAP = guide('tavern_ass', { 'Sap' }, 'Before the pull, if the tank asks: Sap one enemy (a caster first) from Stealth so it stays out of the fight.', { 'trash' })
SAP.free = true
local ONE = tac(guide('tavern_ass', nil, 'Several enemies: stay on one until it dies; switching loses your combo points. Sap one first if you can.', { 'multi' }))
STOP.notKnown = 'Kidney Shot'   -- D-046: from 30 the Kidney Shot step says Cheap Shot, then Kidney Shot
local SNDBOSS = tac(guide('tavern_ass', { 'Slice and Dice' }, 'On a boss: keep Slice and Dice up the whole fight; renew it just before it runs out.', { 'boss' }))
local function evis(vs, text) return sim({ 'Eviscerate' }, text or 'Eviscerate at 5 combo points.', nil, vs) end

-- the talents the one list tests, and what each picks (every spec reads the same list)
local TALENTS = {
  ['1310711'] = 'Flawless Execution', ['1316709'] = 'Death Mark', ['1316709 r1'] = 'Death Mark',
  ['1329256'] = 'Blood Splatter', ['1329286'] = 'Boot Knife', ['1329286 r2'] = 'Boot Knife',
  ['1329286 r3'] = 'Boot Knife', ['1329286 r4'] = 'Boot Knife', ['1329286 r5'] = 'Boot Knife',
  ['13877'] = 'Blade Flurry', ['14079'] = 'Improved Ambush', ['14082 r2'] = 'Dirty Deeds',
  ['14171'] = 'Serrated Blades', ['14177'] = 'Cold Blood', ['14183'] = 'Premeditation',
  ['14278'] = 'Ghostly Strike', ['16511'] = 'Hemorrhage', ['399956'] = 'Mutilate',
}
local SPELLS = { ['1241584'] = 'Mutilate', ['13750'] = 'Adrenaline Rush', ['13877'] = 'Blade Flurry', ['16511'] = 'Hemorrhage' }
local RACIAL = 'a race\'s own spell (Blood Fury, Elune\'s Light, Eureka!) the list lines up with Adrenaline Rush; not a step'
local IMP_AMBUSH = 'the list tests it only inside a setting that is always off, so it never changes the order'
local DIRTY = 'lets Ghostly Strike hit from the front; the Ghostly Strike step says so'
local SERRATED = 'makes Eviscerate wait until Rupture is up; at leveling fight lengths the Rupture step comes first anyway'
local FLAWLESS = 'a Combat talent: with it the list skips Rupture and Death Mark; the Combat steps use it'
local SPLAT = 'a talent in another tree that brings Rupture into the list; the spec with it shows that step'
local BOOT = 'a Subtlety talent that changes when to Shank; the Subtlety steps use it'
local MUT = 'an Assassination talent that lowers Cold Blood to 4 points; the Assassination steps use it'
local GEAR = { ['item 7676'] = 'Thistle Tea, an energy drink the level 60 list uses on boss fights; not a leveling step' }
local SKIP = {
  ['Vanish'] = 'the level 60 list vanishes for an extra Ambush; while leveling, keep it to get away (Evasion step)',
  ['Preparation'] = 'makes your abilities ready again; the list uses it once they are all used; see My kit',
}
local function skip(extra)
  local out = {}
  for k, v in pairs(SKIP) do out[k] = v end
  for k, v in pairs(extra or {}) do out[k] = v end
  return out
end

CI.Data.PLAY.ROGUE = {
  GUIDES = {
    method = { name = 'Method', url = 'method.gg/wow-forever/wow-forever-rogue-leveling-guide-and-talents' },
    tavern = { name = 'Warcraft Tavern', url = 'warcrafttavern.com/forever/guides/rogue-leveling' },
    tavern_ass = { name = 'Warcraft Tavern (Assassination)', url = 'warcrafttavern.com/forever/guides/assassination-rogue' },
    icyveins = { name = 'Icy Veins', url = 'icy-veins.com/wow-forever/combat-rogue-leveling' },
  },
  starter = {
    guide('tavern', { 'Sinister Strike' }, 'Sinister Strike to build combo points.'),
    guide('tavern', { 'Eviscerate' }, 'Eviscerate at 3 or more combo points.'),
    guide('tavern', { 'Backstab' }, 'With a dagger, from behind: Backstab instead of Sinister Strike.', 'single'),
    guide('tavern', { 'Evasion', 'Gouge' }, 'In trouble: Evasion, or Gouge to stop the enemy for a few seconds.'),
    REST,
  },
  specs = {
    assassination = {
      steps = {
        OPEN, SAP, GROUP, ONE, KICK, FEINT, STOP, EXPOSE, SNDBOSS, PREMED, FLURRY, SHANK, RUSH,
        sim({ 'Rupture' }, 'Rupture at 3 or more combo points when it is not on the enemy: Blood Splatter makes it last longer.', nil,
          { mutsplat = true, splat = true }),
        SND,
        sim({ 'Cold Blood' }, 'Cold Blood at 4 or 5 combo points, just before your finisher.', nil, { mutsplat = true, mut = true }),
        sim({ 'Cold Blood' }, 'Cold Blood at 5 combo points, just before your finisher.', nil, { splat = true, base = true }),
        evis(),
        sim({ 'Mutilate' }, 'Mutilate to build combo points (needs a dagger in each hand).'),
        MUT_BUILD, BASE_BUILD, BACKSTAB, EVADE, REST,
      },
      variants = {
        { key = 'mutsplat', needs = { 'Mutilate', 'Blood Splatter' }, label = 'Mutilate and Blood Splatter build' },
        { key = 'mut', needs = { 'Mutilate' }, label = 'Mutilate build' },
        { key = 'splat', needs = { 'Blood Splatter' }, label = 'Blood Splatter build' },
      },
      branches = {
        talents = TALENTS, spellsKnown = SPELLS, gear = GEAR,
        talentReasons = { ['Flawless Execution'] = FLAWLESS, ['Boot Knife'] = BOOT, ['Improved Ambush'] = IMP_AMBUSH,
          ['Dirty Deeds'] = DIRTY, ['Serrated Blades'] = SERRATED,
          ['Death Mark'] = 'a Subtlety finisher; the Subtlety steps use it',
          ['Hemorrhage'] = 'a Subtlety talent; the Subtlety steps use it',
          ['Ghostly Strike'] = 'a Subtlety talent; the Subtlety steps use it' },
        spellReasons = { ['20572'] = RACIAL, ['1259799'] = RACIAL, ['1259812'] = RACIAL,
          ['16511'] = 'Hemorrhage, a Subtlety talent; the Subtlety steps use it' },
      },
      skip = skip({
        ['Death Mark'] = 'a Subtlety finisher; the Subtlety steps use it',
        ['Hemorrhage'] = 'a Subtlety builder; Mutilate or Sinister Strike builds here',
        ['Ghostly Strike'] = 'a Subtlety talent; the Subtlety steps use it',
      }),
    },
    combat = {
      steps = {
        OPEN, SAP, GROUP, ONE, KICK, FEINT, STOP, EXPOSE, SNDBOSS, FLURRY, SHANK, RUSH, SND,
        evis({ flawless = true }, 'Eviscerate at 5 combo points: Flawless Execution makes it cheaper, so it is your only finisher.'),
        evis({ base = true }),
        BUILD, BACKSTAB, EVADE, REST,
      },
      variants = { { key = 'flawless', needs = { 'Flawless Execution' }, label = 'Flawless Execution build' } },
      branches = {
        talents = TALENTS, spellsKnown = SPELLS, gear = GEAR,
        talentReasons = { ['Death Mark'] = 'a Subtlety finisher the list skips with Flawless Execution; the Subtlety steps use it',
          ['Blood Splatter'] = SPLAT, ['Boot Knife'] = BOOT, ['Mutilate'] = MUT, ['Improved Ambush'] = IMP_AMBUSH,
          ['Dirty Deeds'] = DIRTY, ['Serrated Blades'] = SERRATED, ['Cold Blood'] = 'an Assassination talent; the Assassination steps use it',
          ['Premeditation'] = 'a Subtlety talent; the Subtlety steps use it',
          ['Ghostly Strike'] = 'a Subtlety talent; the Subtlety steps use it',
          ['Hemorrhage'] = 'a Subtlety talent; the Subtlety steps use it' },
        spellReasons = { ['20572'] = RACIAL, ['1259799'] = RACIAL, ['1259812'] = RACIAL,
          ['1241584'] = 'Mutilate, an Assassination talent; the Assassination steps use it',
          ['16511'] = 'Hemorrhage, a Subtlety talent; the Subtlety steps use it' },
      },
      skip = skip({
        ['Premeditation'] = 'a Subtlety talent; the Subtlety steps use it',
        ['Death Mark'] = 'a Subtlety finisher; the Subtlety steps use it',
        ['Rupture'] = 'the list uses it only with Blood Splatter or Hemorrhage, talents in other trees',
        ['Cold Blood'] = 'an Assassination talent; the Assassination steps use it',
        ['Ghostly Strike'] = 'a Subtlety talent; the Subtlety steps use it',
        ['Hemorrhage'] = 'a Subtlety builder; Sinister Strike builds here',
        ['Mutilate'] = 'an Assassination builder; Sinister Strike builds here',
      }),
    },
    subtlety = {
      steps = {
        SUB_NOTE, OPEN, SAP, GROUP, ONE, KICK, FEINT, STOP, EXPOSE, SNDBOSS, PREMED,
        sim({ 'Shank' }, 'Shank at 3 combo points or fewer: Boot Knife makes it give combo points. Needs an off-hand weapon.', nil,
          { bkhemo = true, bk = true }),
        sim({ 'Shank' }, 'Shank whenever it is ready, for energy. Needs a weapon in your off hand.', nil, { hemo = true, base = true }),
        sim({ 'Death Mark' }, 'Death Mark at 4 or 5 combo points instead of Eviscerate, whenever it is ready.'),
        sim({ 'Rupture' }, 'Rupture at 3 or more combo points when it is not on the enemy (4 or more once you have Death Mark).', nil,
          { bkhemo = true, hemo = true }),
        SND, evis(), GHOST,
        sim({ 'Hemorrhage' }, 'Hemorrhage to build combo points.'),
        SUB_BUILD, SUB_BACKSTAB, EVADE, REST,
      },
      variants = {
        { key = 'bkhemo', needs = { 'Boot Knife', 'Hemorrhage' }, label = 'Hemorrhage and Boot Knife build' },
        { key = 'bk', needs = { 'Boot Knife' }, label = 'Boot Knife build' },
        { key = 'hemo', needs = { 'Hemorrhage' }, label = 'Hemorrhage build' },
      },
      branches = {
        talents = TALENTS, spellsKnown = SPELLS, gear = GEAR,
        talentReasons = { ['Flawless Execution'] = FLAWLESS, ['Blood Splatter'] = SPLAT, ['Mutilate'] = MUT,
          ['Improved Ambush'] = IMP_AMBUSH, ['Dirty Deeds'] = DIRTY, ['Serrated Blades'] = SERRATED,
          ['Cold Blood'] = 'an Assassination talent; the Assassination steps use it',
          ['Blade Flurry'] = 'a Combat talent; the Combat steps use it' },
        spellReasons = { ['20572'] = RACIAL, ['1259799'] = RACIAL, ['1259812'] = RACIAL,
          ['1241584'] = 'Mutilate, an Assassination talent; the Assassination steps use it',
          ['13750'] = 'Adrenaline Rush, a Combat talent; the Combat steps use it',
          ['13877'] = 'Blade Flurry, a Combat talent; the Combat steps use it' },
      },
      skip = skip({
        ['Blade Flurry'] = 'a Combat talent; the Combat steps use it',
        ['Adrenaline Rush'] = 'a Combat talent; the Combat steps use it',
        ['Cold Blood'] = 'an Assassination talent; the Assassination steps use it',
        ['Mutilate'] = 'an Assassination builder; Hemorrhage builds here',
      }),
    },
  },
}
