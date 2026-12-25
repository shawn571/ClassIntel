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
