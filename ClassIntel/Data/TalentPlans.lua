local ADDON, CI = ...
-- ClassIntel / Data / TalentPlans.lua                                                      (D-049)
--
-- PURPOSE
--   The leveling talent plan per class and spec, from the Forever leveling guides only (read 2026-12-31; each
--   plan names its guide, a key of the class's Data/<Class>Play.lua GUIDES). Talent names as Data/Learn.lua has
--   them (WoWSims Forever); Tests/test_talentplan.lua checks every name, tree and rank against it.
--   mode 'order': the guide gives the talents in a point order. Each entry { talent, rank, why }: take it up to
--     that rank, in this order. rank nil: the guide gives no count, so up to the talent's max (said on screen).
--   mode 'key': the guide gives only key talents or a final build (owner D-049 answer 2: never a made-up order).
--     Entries in the guide's order; the plan shows the next one not taken whose tier is open.
--   why: our own few words from the guide's reason; nil when the guide gives none (the tooltip shows the game's
--   own text of the talent).
--   Not listed, with why: Druid Feline Swiftness (Method Feral) and Warrior Tactical Mastery (Method Arms) are not
--   talents on Forever (no such talent; Tactical Mastery is a trainer spell); Icy Veins' early Improved Sinister
--   Strike option (Subtlety) names a talent Forever has no longer, so the option is left out.

CI = CI or {}
CI.Data = CI.Data or {}

local function e(talent, rank, why) return { talent = talent, rank = rank, why = why } end

CI.Data.TALENT_PLANS = {
  PALADIN = {
    retribution = { mode = 'order', guide = 'method', points = {
      e('Benediction'), e('Sanctified Judgement'), e('Improved Judgement'),
      e('Pursuit of Justice', nil, 'run faster between fights; take it as soon as you can'),
      e('Seal of Command'), e('Conviction'), e('Sacred Arbiter'), e('Two-Handed Weapon Specialization'),
      e('Vengeance'), e('Champion of the Light'), e('Unyielding Faith', 1), e('Unsealed Wrath'),
      e('Divine Strength'), e('Improved Seals'), e('Holy Conduit'), e('Precision') } },
    -- Method's Protection spec from 40 also takes Pursuit of Justice, a Retribution talent: left out, as the plan keeps
    -- to the spec's own tree (D-019 rule 6)
    protection = { mode = 'key', guide = 'method', points = { e('Divine Intellect') } },
  },
  HUNTER = {
    beastmastery = { mode = 'order', guide = 'method', points = {
      e('Deadly Aspects'), e('Focused Fire'), e('Improved Revive Pet'), e('Endurance Training', 1), e('Pathfinding'),
      e('Unleashed Fury', 4), e('Summon Hawk'), e('Bestial Swiftness'), e('Frenzy', 4), e('Intimidation'),
      e('Bestial Discipline'), e('Bestial Wrath'),
      e('Lethal Attacks'), e('Careful Aim'), e('Rapid Killing'), e('Efficiency'), e('Trueshot Aura'), e('Mortal Shots', 4) } },
    marksmanship = { mode = 'key', guide = 'tavern', points = {
      e('Improved Concussive Shot', 5), e('Trueshot Aura'), e('Efficiency', nil, 'less mana, so less resting'),
      e('Rapid Recuperation', nil, 'less mana, so less resting'), e('Scatter Shot'), e('Sniper Shot') } },
    survival = { mode = 'key', guide = 'tavern', points = {
      e('Strider Kick'), e('Expose Prey'), e('Resourcefulness'), e('Lacerating Strikes') } },
  },
  MAGE = {
    frost = { mode = 'order', guide = 'method', points = {
      e('Improved Frostbolt'), e('Precision'), e('Frostbite'), e('Ice Lance'), e('Ice Shards', 3), e('Ice Block'),
      e('Shatter'), e('Fingers of Frost'), e('Improved Cone of Cold'), e("Winter's Chill"), e('Cold Snap'),
      e('Ice Barrier'), e('Ice Shards'),
      e('Improved Channeling', 5), e('Arcane Concentration'), e('Missile Barrage'), e('Arcane Subtlety'),
      e('Arcane Blast'), e('Arcane Meditation') } },
    arcane = { mode = 'key', guide = 'tavern', points = {
      e('Arcane Subtlety'), e('Arcane Concentration', nil, 'free Arcane Blasts'), e('Missile Barrage', nil, 'free Arcane Missiles'),
      e('Arcane Blast'), e('Arcane Meditation'), e('Arcane Wrath'), e('Presence of Mind'), e('Arcane Mind'),
      e('Arcane Instability'), e('Arcane Power') } },
    fire = { mode = 'key', guide = 'tavern', points = {
      e('Incineration', nil, 'more critical hits'), e('Ignite'), e('Pyroblast'), e('Improved Scorch', nil, 'makes Pyroblast stronger'),
      e('Heating Up', nil, 'makes Pyroblast stronger'), e('Master of Elements', nil, 'some mana back'), e('Critical Mass', nil, 'more critical hits') } },
  },
  WARLOCK = {
    affliction = { mode = 'order', guide = 'tavern', points = {
      e('Improved Corruption', 5), e('Suppression', 3), e('Unholy Power', 5), e('Demonic Energies', 2),
      e('Improved Drains', 3), e('Amplify Curse', 1), e('Improved Bane of Agony', 2), e('Suppression', 5),
      e('Pandemic', 3), e('Improved Life Tap', 1), e('Siphon Life', 1), e('Soul Siphon', 3), e('Improved Life Tap', 2),
      e('Shadow Mastery', 5), e('Wrack', 1), e('Malevolence', 5), e('Fel Concentration', 3), e('Nightfall', 2),
      e('Improved Shadow Bolt', 3) } },
    demonology = { mode = 'order', guide = 'tavern', points = {
      e('Unholy Power', 5), e('Demonic Energies', 2), e('Fel Vitality', 3), e('Master Summoner', 2), e('Demonic Embrace', 3),
      e('Demonic Brand', 3), e('Demonic Sacrifice', 1), e('Fel Domination', 1), e('Soul Link', 1), e('Demonic Knowledge', 3),
      e('Demonic Embrace', 4), e('Master Demonologist', 5), e('Demonic Pact', 1),
      e('Improved Corruption', 5), e('Improved Life Tap', 2), e('Suppression', 5), e('Improved Drains', 3), e('Pandemic', 3),
      e('Malevolence', 2) } },
    destruction = { mode = 'order', guide = 'tavern', points = {
      e('Bane', 5), e('Cataclysm', 3), e('Aftermath', 2), e('Shadowburn', 1), e('Aftermath', 5), e('Ruin', 1),
      e('Conflagrate', 1), e('Ruin', 3), e('Agonizing Flames', 3), e('Bane of Havoc', 1), e('Fire and Brimstone', 3),
      e('Shadow and Flame', 5), e('Incinerate', 1),
      e('Suppression', 5), e('Improved Life Tap', 2), e('Improved Corruption', 5), e('Improved Imp', 3), e('Amplify Curse', 1),
      e('Pandemic', 3), e('Malevolence', 1) } },
  },
  ROGUE = {
    combat = { mode = 'key', guide = 'method', points = { e('Lightning Reflexes'), e('Endurance'), e('Riposte'), e('Blade Flurry') } },
    -- Method's Assassination also takes Combat talents (Puncturing Wounds with daggers, Blade Flurry, Riposte): left
    -- out, as the plan keeps to the spec's own tree (D-019 rule 6)
    assassination = { mode = 'key', guide = 'method', points = { e('Cold Blood'), e('Mutilate') } },
    subtlety = { mode = 'key', guide = 'method', points = { e('Ghostly Strike'), e('Preparation'), e('Hemorrhage') } },
  },
  WARRIOR = {
    arms = { mode = 'key', guide = 'method', points = { e('Improved Rend'), e('Deep Wounds'), e('Bloodthrill'),
      e('Sweeping Strikes'), e('Weaponmaster'), e('Mortal Strike') } },
    fury = { mode = 'key', guide = 'tavern', points = { e('Piercing Howl'), e('Enrage'), e('Bloodthirst') } },
    protection = { mode = 'key', guide = 'method', points = { e('Shield Specialization'), e('Improved Bloodrage'),
      e('Improved Thunder Clap'), e('Improved Revenge'), e('Master of Defense'), e('Vanguard'), e('Focused Rage'), e('Bastion') } },
  },
  DRUID = {
    feral = { mode = 'key', guide = 'method', points = { e('Ferocity'), e('Savage Fury'), e('Feral Charge'),
      e('Predatory Strikes'), e('Leader of the Pack'), e('Primal Bite'), e('Shifting Power') } },
    balance = { mode = 'key', guide = 'method', points = { e('Genesis', 5), e("Nature's Reach"), e('Moonglow'),
      e("Nature's Splendor"), e('Insect Swarm') } },
    restoration = { mode = 'key', guide = 'tavern', points = { e('Bloom'), e('Swiftmend', nil, 'a quick heal for emergencies'),
      e("Nature's Swiftness"), e('Wild Growth') } },
  },
  SHAMAN = {
    enhancement = { mode = 'key', guide = 'method', points = { e('Stormstrike'),
      e('Improved Ghost Wolf', 2, 'Ghost Wolf without a cast') } },
    elemental = { mode = 'key', guide = 'tavern', points = { e('Earthbound'), e('Lightning Mastery') } },
    restoration = { mode = 'key', guide = 'tavern', points = { e('Water Shield', nil, 'keeps your mana up'),
      e('Mana Tide Totem', nil, 'mana for your group'), e("Nature's Swiftness"), e('Riptide') } },
  },
  PRIEST = {
    shadow = { mode = 'key', guide = 'tavern', points = { e('Mind Flay'), e('Vampiric Embrace', nil, 'your damage heals your group'),
      e('Silence'), e('Shadowform') } },
    discipline = { mode = 'key', guide = 'tavern', points = { e('Inner Focus'), e('Penance'), e('Power Infusion') } },
    holy = { mode = 'key', guide = 'tavern', points = { e('Holy Nova'), e('Prayer of Mending') } },
  },
}
