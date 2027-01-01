local ADDON, CI = ...
-- ClassIntel / Data / Specs.lua                                                            (M2 fix 1, fix 2)
--
-- PURPOSE
--   The three specs of each class, in the talent frame's order, with the skill line ID of each spec tree, what
--   each is for (Q-05: we only name the spec), and a few key talents per spec with the role they set you up for.
--
--   How a talent group becomes a spec (D-009, the user's E-16 evidence on four characters): GetGroupDisplayInfoByTreeID
--   returns exactly the three spec groups, each with groupID, displayName, orderIndex and skillLineID. A group is
--   matched by its skillLineID first (`skill` below) and, when that ID is not in this table, by its place in the
--   talent frame (orderIndex). Names are never used. Any other group ID on a node is ignored.
--   skill: the classic SkillLine IDs of the spec trees [assumed: classic SkillLine.dbc; E-16 saves Forever's own,
--   so a mismatch shows in the next file and the order still decides].
--
--   keys: talent name (English, as GetDefinitionInfo -> C_Spell.GetSpellInfo gives it) -> role. Our tags, from
--   the talents' tooltips (Paladin: as WoWSims Forever quotes them, sim/paladin/talents_*.go at e31b083) and the
--   leveling guides (source guide). Only where a spec can lead to more than one role, or to say it plainly.

CI = CI or {}
CI.Data = CI.Data or {}

local function s(key, name, role, skill, keys, roleText)
  return { key = key, name = name, role = role, skill = skill, keys = keys or {}, roleText = roleText }
end

CI.Data.SPECS = {
  WARRIOR = {
    s('arms', 'Arms', 'damage', 26, { ['Mortal Strike'] = 'damage', ['Sweeping Strikes'] = 'damage' }),
    s('fury', 'Fury', 'damage', 256, { ['Bloodthirst'] = 'damage', ['Flurry'] = 'damage' }),
    s('protection', 'Protection', 'tanking', 257, { ['Shield Specialization'] = 'tanking', ['Defiance'] = 'tanking',
      ['Shield Slam'] = 'tanking', ['Last Stand'] = 'tanking' }),
  },
  PALADIN = {
    s('holy', 'Holy', 'healing', 594, { ['Healing Light'] = 'healing', ['Illumination'] = 'healing',
      ['Spiritual Focus'] = 'healing', ['Infusion of Light'] = 'healing', ['Holy Power'] = 'healing' }),
    s('protection', 'Protection', 'tanking', 267, { ['Redoubt'] = 'tanking', ['Shield Specialization'] = 'tanking',
      ['Improved Righteous Fury'] = 'tanking', ['Anticipation'] = 'tanking', ['Iron Creed'] = 'tanking',
      ['Shieldsworn'] = 'tanking', ['Reckoning'] = 'tanking', ['Sacred Duty'] = 'tanking' }),
    s('retribution', 'Retribution', 'damage', 184, { ['Two-Handed Weapon Specialization'] = 'damage', ['Conviction'] = 'damage',
      ['Vengeance'] = 'damage', ['Unsealed Wrath'] = 'damage', ['Sacred Arbiter'] = 'damage' }),
  },
  HUNTER = { s('beastmastery', 'Beast Mastery', 'damage', 50), s('marksmanship', 'Marksmanship', 'damage', 163),
    s('survival', 'Survival', 'damage', 51) },
  ROGUE = { s('assassination', 'Assassination', 'damage', 253), s('combat', 'Combat', 'damage', 38),
    s('subtlety', 'Subtlety', 'damage', 39) },
  PRIEST = {
    s('discipline', 'Discipline', 'healing', 613, { ['Power Infusion'] = 'healing', ['Divine Spirit'] = 'healing' }),
    s('holy', 'Holy', 'healing', 56, { ['Spirit of Redemption'] = 'healing', ['Holy Specialization'] = 'healing' }),
    s('shadow', 'Shadow', 'damage', 78, { ['Shadowform'] = 'damage', ['Mind Flay'] = 'damage', ['Shadow Weaving'] = 'damage' }),
  },
  SHAMAN = {
    s('elemental', 'Elemental', 'damage', 375, { ['Elemental Mastery'] = 'damage', ['Call of Thunder'] = 'damage' }),
    s('enhancement', 'Enhancement', 'damage', 373, { ['Stormstrike'] = 'damage', ['Flurry'] = 'damage' }),
    s('restoration', 'Restoration', 'healing', 374, { ['Mana Tide Totem'] = 'healing', ['Purification'] = 'healing',
      ['Tidal Focus'] = 'healing' }),
  },
  MAGE = { s('arcane', 'Arcane', 'damage', 237), s('fire', 'Fire', 'damage', 8), s('frost', 'Frost', 'damage', 6) },
  WARLOCK = { s('affliction', 'Affliction', 'damage', 355), s('demonology', 'Demonology', 'damage', 354),
    s('destruction', 'Destruction', 'damage', 593) },
  DRUID = {
    s('balance', 'Balance', 'damage', 574, { ['Moonkin Form'] = 'damage', ['Nature\'s Grace'] = 'damage' }),
    s('feral', 'Feral', 'damage', 134, { ['Thick Hide'] = 'tanking', ['Feral Instinct'] = 'tanking',
      ['Sharpened Claws'] = 'damage', ['Blood Frenzy'] = 'damage' }, 'damage or tanking'),
    s('restoration', 'Restoration', 'healing', 573, { ['Swiftmend'] = 'healing', ['Nature\'s Swiftness'] = 'healing',
      ['Improved Healing Touch'] = 'healing' }),
  },
}

--- The classes ClassIntel explains, from the Data/<Class>.lua files, in the order they were added (for
--- "ClassIntel supports %s for now"): "Paladin, Warrior, Rogue, Druid, Mage, Warlock and Hunter".
function CI.Data.Supported()
  local names = { PALADIN = 'Paladin', WARRIOR = 'Warrior', HUNTER = 'Hunter', ROGUE = 'Rogue', PRIEST = 'Priest',
    SHAMAN = 'Shaman', MAGE = 'Mage', WARLOCK = 'Warlock', DRUID = 'Druid' }
  local out = {}
  for _, class in ipairs({ 'PALADIN', 'WARRIOR', 'ROGUE', 'DRUID', 'MAGE', 'WARLOCK', 'HUNTER', 'PRIEST', 'SHAMAN' }) do
    if CI.Data[class] and CI.Data[class].abilities then out[#out + 1] = names[class] end
  end
  if #out <= 1 then return out[1] or '' end
  return table.concat(out, ', ', 1, #out - 1) .. ' and ' .. out[#out]
end

--- D-049: what the spec picker says about each spec. line: our own plain words (role, weapons, playstyle).
--- rec: the leveling guides that recommend it (keys of the class's Data/<Class>Play.lua GUIDES, Forever pages only,
--- read 2026-12-31); recFor: 'solo' or 'group' when the guide says which. A class whose guides name no single
--- spec gets no tag; the picker shows the guide's own advice instead (SPEC_GUIDE_SAYS, owner D-049 answer 1).
CI.Data.SPEC_LINES = {
  WARRIOR = { arms = { line = 'A two-handed weapon and big single hits.' },
    fury = { line = 'A weapon in each hand, fast attacks and lots of rage.' },
    protection = { line = 'A shield and a one-handed weapon: you take hits best and hold enemies in dungeons.' } },
  PALADIN = { holy = { line = 'Heals your group; light melee while you level.' },
    protection = { line = 'A shield: you hold enemies on you in dungeons.' },
    retribution = { line = 'A two-handed weapon, melee damage with your Seals.', rec = { 'method', 'tavern' } } },
  ROGUE = { assassination = { line = 'Daggers and poisons, with big finishing moves.' },
    combat = { line = 'Any melee weapon, steady damage, and you last longer in a fight.', rec = { 'method' }, recFor = 'solo' },
    subtlety = { line = 'Openers from stealth, and daggers from behind.', rec = { 'method' }, recFor = 'group' } },
  HUNTER = { beastmastery = { line = 'Your pet does much of the fighting: the easiest to play.', rec = { 'method', 'tavern' } },
    marksmanship = { line = 'Strong shots from range with a bow, gun or crossbow.' },
    survival = { line = 'Traps, and melee strikes when an enemy gets close.' } },
  MAGE = { arcane = { line = 'Strong spells that use a lot of mana.' },
    fire = { line = 'Fire spells with big hits.' },
    frost = { line = 'Slows and freezes enemies: the safest way to level.', rec = { 'method', 'tavern' } } },
  WARLOCK = { affliction = { line = 'Curses and damage over time, so you rest less.', rec = { 'method', 'tavern' } },
    demonology = { line = 'A stronger demon fights at your side.' },
    destruction = { line = 'Big direct Fire and Shadow spells.' } },
  DRUID = { balance = { line = 'Nature and Arcane spells from range.' },
    feral = { line = 'Cat Form for damage, Bear Form for tanking.', rec = { 'method', 'tavern' } },
    restoration = { line = 'Heals over time; for groups.' } },
  PRIEST = { discipline = { line = 'Shields and a wand, so your mana lasts.' },
    holy = { line = 'The strongest heals, for groups.' },
    shadow = { line = 'Damage over time and Shadow spells: the best alone.' } },
  SHAMAN = { elemental = { line = 'Lightning and fire spells from range.' },
    enhancement = { line = 'Melee with a two-handed weapon, shocks and totems.', rec = { 'method', 'tavern' } },
    restoration = { line = 'Heals and totems, for groups.' } },
}
CI.Data.SPEC_GUIDE_SAYS = {
  WARRIOR = { guide = 'method', text = 'Arms for groups, Protection for leveling alone.' },
  PRIEST = { guide = 'method', text = 'switch to Shadow at level 40 and stay in it.' },
}
