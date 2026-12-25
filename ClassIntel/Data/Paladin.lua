local ADDON, CI = ...
-- ClassIntel / Data / Paladin.lua                                                          (M2, M2 fix 2)
--
-- PURPOSE
--   What each Paladin ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09; spell IDs on Forever are not proven, E-03, and change with each rank).
--   Source label 'guide': the role and the line summarise what the leveling guides say an ability is for
--   (Sources.md). The game's own tooltip is always shown above our line on hover (FR-KIT-4), and it wins: Forever
--   changed some Paladin spells (Plan R-2), so a line here that disagrees with the tooltip is a bug to report.
--   An ability not listed here is shown under Other with "hover to read what the game says" (source game).
--
--   roles: damage, survival, cc, healing, tanking, group, other (Requirements FR-KIT-2)
--   An entry is { role, line[, source] }; source 'sim' (M2 fix 2, D-009): the line was checked against the game's
--   tooltip text as WoWSims Forever quotes it (sim/paladin/*.go at e31b083, MIT); else 'guide'. Forever-only spells
--   (Holy Strike, Seal of Fury, Light's Vigil, Oath of Light, Swift Judgement, Templar's Bulwark) are from there.
--   On Forever, Judgement does not use up the Seal [sim: judgement.go quotes the tooltip].

CI = CI or {}
CI.Data = CI.Data or {}

local D = {
  class = 'PALADIN',
  -- the specs are in Data/Specs.lua (every class)
  -- glossary words for this class only (Core/Glossary.lua puts them before the words for every class)
  terms = {
    { 'Echo', 'With the Unsealed Wrath talent, each melee hit stores a copy of your Seal (an Echo, up to 3). Changing to a different Seal sets them all off at once.' },
    { 'Seal', 'A spell you keep on yourself. It adds something to your weapon hits. Only one Seal at a time.' },
    { 'Judge', 'Judgement: unleashes your Seal on an enemy for an instant effect. Your Seal stays on.' },
    { 'Judgement', 'Unleashes your Seal on an enemy for an instant effect. Your Seal stays on.' },
    { 'Blessing', 'A spell you put on yourself or a friend. It lasts several minutes. One of each kind per person from you.' },
    { 'Aura', 'Always on while you choose it. It helps you and the friends in your group who are near you. One aura at a time.' },
    { 'Holy', 'Your kind of magic. Armor does not lower Holy damage.' },
    { 'Forbearance', 'A mark after Divine Shield, Divine Protection, Blessing of Protection or Templar\'s Bulwark: while it is on you, those cannot be used on you again.' },
  },
  abilities = {
    -- damage
    ['Seal of Righteousness'] = { 'damage', 'Every weapon hit deals extra Holy damage while it lasts. Judge it for an instant Holy hit.', 'sim' },
    ['Seal of Command'] = { 'damage', 'Your weapon hits have a chance to deal extra Holy damage. Judge it for a big hit, twice as big on a stunned enemy.', 'sim' },
    ['Seal of the Crusader'] = { 'damage', 'You hit harder and attack faster. Judge it to make the enemy take more Holy damage.', 'sim' },
    ['Judgement'] = { 'damage', 'Unleashes your Seal on an enemy for an instant effect. Your Seal stays on.', 'sim' },
    ['Exorcism'] = { 'damage', 'A strong Holy hit that works only on Undead and Demons.' },
    ['Hammer of Wrath'] = { 'damage', 'A ranged hit that only works on an enemy that is almost dead.' },
    ['Consecration'] = { 'damage', 'Burns the ground around you. Hurts every enemy standing in it, so it is good on groups.' },
    ['Holy Wrath'] = { 'damage', 'Hits every Undead and Demon near you.' },
    -- Forever-only (D-009; sim: the tooltip as WoWSims quotes it)
    ['Holy Strike'] = { 'damage', 'An instant weapon hit with extra Holy damage. Use it whenever it is ready.', 'sim' },
    ['Swift Judgement'] = { 'damage', 'Another Judgement with its own cooldown: unleash your Seal again. Your Seal stays on.', 'sim' },
    -- survival
    ['Divine Protection'] = { 'survival', 'A few seconds where nothing can hurt you. Long wait before it is ready again.' },
    ['Divine Shield'] = { 'survival', 'A longer time where nothing can hurt you. Your attacks are slower meanwhile.' },
    ['Lay on Hands'] = { 'survival', 'Heals you or a friend by your full health and gives them some mana, but takes all of yours. Long cooldown.', 'sim' },
    ['Seal of Light'] = { 'survival', 'Your weapon hits can heal you. Judge it so your friends\' hits on that enemy can heal them.', 'sim' },
    ['Templar\'s Bulwark'] = { 'survival', 'A shield that soaks up damage equal to your full health for 8 seconds. Not while Forbearance is on you.', 'sim' },
    -- crowd control
    ['Hammer of Justice'] = { 'cc', 'Stuns an enemy for a few seconds. It also stops a spell being cast.' },
    ['Repentance'] = { 'cc', 'Puts a humanoid enemy out of the fight until something hits it.' },
    ['Turn Undead'] = { 'cc', 'Makes an Undead enemy run away in fear for a while.' },
    ['Seal of Justice'] = { 'cc', 'Your weapon hits can stun the enemy. Judge it to stop the enemy running away.', 'sim' },
    -- healing
    ['Holy Light'] = { 'healing', 'A slow, big heal. Best between fights or when you have time to cast.' },
    ['Flash of Light'] = { 'healing', 'A quick, small heal that costs little mana.' },
    ['Holy Shock'] = { 'healing', 'Instant: heals a friend, or hits an enemy with Holy damage.', 'sim' },
    ['Purify'] = { 'healing', 'Removes a poison or a disease from you or a friend.' },
    ['Cleanse'] = { 'healing', 'Removes a poison, a disease or a bad magic effect from you or a friend.' },
    ['Divine Favor'] = { 'healing', 'Your next heal is sure to be a critical heal (a much bigger one).' },
    ['Light\'s Vigil'] = { 'healing', 'Put it on a friend: your next Holy Shock on them has no cooldown and also heals their whole party.', 'sim' },
    ['Oath of Light'] = { 'healing', 'Swear it on one friend, often your tank: your heals on them heal more. Lasts an hour.', 'sim' },
    -- tanking
    ['Seal of Fury'] = { 'tanking', 'Your weapon hits deal extra Holy damage, and with a shield on they give you an absorb shield too. Judge it to taunt the enemy.', 'sim' },
    ['Righteous Fury'] = { 'tanking', 'Turn it on to tank: everything you do, Holy attacks most, pulls enemies onto you and off your friends.', 'sim' },
    ['Holy Shield'] = { 'tanking', 'For a few seconds you block more often, and each block hurts the attacker. Needs a shield.', 'sim' },
    ['Blessing of Sanctuary'] = { 'tanking', 'Blocked hits hurt you less and hurt the attacker.' },
    -- helps the group
    ['Blessing of Might'] = { 'group', 'You or a friend hit harder with weapons.' },
    ['Blessing of Wisdom'] = { 'group', 'You or a friend get mana back over time, so you rest less.' },
    ['Blessing of Kings'] = { 'group', 'You or a friend get more of every main stat.' },
    ['Blessing of Salvation'] = { 'group', 'A friend pulls less enemy attention. Never put it on the tank.' },
    ['Blessing of Light'] = { 'group', 'Your heals on that friend heal more.' },
    ['Blessing of Protection'] = { 'group', 'A friend cannot be hit by weapons for a few seconds, but cannot attack either.' },
    ['Blessing of Freedom'] = { 'group', 'Frees you or a friend from slows and roots for a while.' },
    ['Blessing of Sacrifice'] = { 'group', 'Some of the damage a friend takes comes to you instead.' },
    ['Devotion Aura'] = { 'group', 'You and your group take less damage from weapon hits.' },
    ['Retribution Aura'] = { 'group', 'Enemies that hit you or your group take Holy damage.' },
    ['Concentration Aura'] = { 'group', 'You and your group are less likely to have a spell pushed back or stopped when hit.' },
    ['Sanctity Aura'] = { 'group', 'You and your group deal more Holy damage.' },
    ['Shadow Resistance Aura'] = { 'group', 'You and your group take less Shadow damage.' },
    ['Frost Resistance Aura'] = { 'group', 'You and your group take less Frost damage.' },
    ['Fire Resistance Aura'] = { 'group', 'You and your group take less Fire damage.' },
    ['Divine Intervention'] = { 'group', 'Saves a friend from a wipe: you die, they are kept safe and can bring the group back.' },
    -- other
    ['Seal of Wisdom'] = { 'other', 'Your weapon hits can give you mana back, so you rest less.' },
    ['Redemption'] = { 'other', 'Brings a dead friend back to life.' },
    ['Sense Undead'] = { 'other', 'Shows Undead enemies on your minimap.' },
    ['Summon Warhorse'] = { 'other', 'Calls your horse so you can ride.' },
    ['Summon Charger'] = { 'other', 'Calls your fast horse so you can ride.' },
  },
}

-- 'Greater Blessing of X' works like the blessing, on a whole class in your group
local greater = {}
for name, a in pairs(D.abilities) do
  local what = name:match('^Blessing of (.+)$')
  if what then
    greater['Greater Blessing of ' .. what] = { a[1], 'Like Blessing of ' .. what .. ', on everyone of one class in your group, and it lasts longer.' }
  end
end
for k, v in pairs(greater) do D.abilities[k] = v end   -- not added while pairs() runs (undefined in Lua)

CI.Data.PALADIN = D
