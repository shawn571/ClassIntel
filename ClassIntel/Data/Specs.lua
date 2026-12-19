local ADDON, CI = ...
-- ClassIntel / Data / Specs.lua                                                            (M2 fix 1)
--
-- PURPOSE
--   The three specs of each class, in the talent frame's order, and what each is for (Q-05: we only name the
--   spec). On Forever the talents are one tree split into groups, and GetGroupDisplayInfoByTreeID gives many more
--   groups than the three spec trees (about 28 on a Warrior, D-008). A group is a spec tree only when its name
--   starts with one of these names; every other group is ignored and never shown.
--   role: damage, tanking, healing (the words the welcome uses); roleText where one word is not enough.

CI = CI or {}
CI.Data = CI.Data or {}

local function s(key, name, role, roleText) return { key = key, name = name, role = role, roleText = roleText } end

CI.Data.SPECS = {
  WARRIOR = { s('arms', 'Arms', 'damage'), s('fury', 'Fury', 'damage'), s('protection', 'Protection', 'tanking') },
  PALADIN = { s('holy', 'Holy', 'healing'), s('protection', 'Protection', 'tanking'), s('retribution', 'Retribution', 'damage') },
  HUNTER = { s('beastmastery', 'Beast Mastery', 'damage'), s('marksmanship', 'Marksmanship', 'damage'), s('survival', 'Survival', 'damage') },
  ROGUE = { s('assassination', 'Assassination', 'damage'), s('combat', 'Combat', 'damage'), s('subtlety', 'Subtlety', 'damage') },
  PRIEST = { s('discipline', 'Discipline', 'healing'), s('holy', 'Holy', 'healing'), s('shadow', 'Shadow', 'damage') },
  SHAMAN = { s('elemental', 'Elemental', 'damage'), s('enhancement', 'Enhancement', 'damage'), s('restoration', 'Restoration', 'healing') },
  MAGE = { s('arcane', 'Arcane', 'damage'), s('fire', 'Fire', 'damage'), s('frost', 'Frost', 'damage') },
  WARLOCK = { s('affliction', 'Affliction', 'damage'), s('demonology', 'Demonology', 'damage'), s('destruction', 'Destruction', 'damage') },
  DRUID = { s('balance', 'Balance', 'damage'), s('feral', 'Feral', 'damage', 'damage or tanking'), s('restoration', 'Restoration', 'healing') },
}
