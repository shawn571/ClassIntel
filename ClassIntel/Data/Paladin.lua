local ADDON, CI = ...
-- ClassIntel / Data / Paladin.lua                                                          (M2)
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

CI = CI or {}
CI.Data = CI.Data or {}

local D = {
  class = 'PALADIN',
  -- the talent groups, in the talent frame's order, and what each spec does (Q-05: we only name the spec)
  specs = {
    { key = 'holy', name = 'Holy', role = 'healing' },
    { key = 'protection', name = 'Protection', role = 'tanking' },
    { key = 'retribution', name = 'Retribution', role = 'damage' },
  },
  abilities = {
    -- damage
    ['Seal of Righteousness'] = { 'damage', 'Your weapon hits deal extra Holy damage while it lasts.' },
    ['Seal of Command'] = { 'damage', 'Your weapon hits can strike again for extra Holy damage. Best with a slow two-hand weapon.' },
    ['Seal of the Crusader'] = { 'damage', 'You attack faster. Judge it to make the enemy take more Holy damage.' },
    ['Judgement'] = { 'damage', 'Spends the Seal you have on for an instant hit. Put a Seal back on after.' },
    ['Exorcism'] = { 'damage', 'A strong Holy hit that works only on Undead and Demons.' },
    ['Hammer of Wrath'] = { 'damage', 'A ranged hit that only works on an enemy that is almost dead.' },
    ['Consecration'] = { 'damage', 'Burns the ground around you. Hurts every enemy standing in it, so it is good on groups.' },
    ['Holy Wrath'] = { 'damage', 'Hits every Undead and Demon near you.' },
    -- survival
    ['Divine Protection'] = { 'survival', 'A few seconds where nothing can hurt you. Long wait before it is ready again.' },
    ['Divine Shield'] = { 'survival', 'A longer time where nothing can hurt you. Your attacks are slower meanwhile.' },
    ['Lay on Hands'] = { 'survival', 'Heals you or a friend to full health but takes all your mana. Long wait before it is ready again.' },
    ['Seal of Light'] = { 'survival', 'Your weapon hits can heal you.' },
    -- crowd control
    ['Hammer of Justice'] = { 'cc', 'Stuns an enemy for a few seconds. It also stops a spell being cast.' },
    ['Repentance'] = { 'cc', 'Puts a humanoid enemy out of the fight until something hits it.' },
    ['Turn Undead'] = { 'cc', 'Makes an Undead enemy run away in fear for a while.' },
    ['Seal of Justice'] = { 'cc', 'Your weapon hits can stun the enemy. Judge it to stop the enemy running away.' },
    -- healing
    ['Holy Light'] = { 'healing', 'A slow, big heal. Best between fights or when you have time to cast.' },
    ['Flash of Light'] = { 'healing', 'A quick, small heal that costs little mana.' },
    ['Holy Shock'] = { 'healing', 'Instant: heals a friend, or hits an enemy with Holy damage.' },
    ['Purify'] = { 'healing', 'Removes a poison or a disease from you or a friend.' },
    ['Cleanse'] = { 'healing', 'Removes a poison, a disease or a bad magic effect from you or a friend.' },
    ['Divine Favor'] = { 'healing', 'Your next heal is sure to be a critical heal (a much bigger one).' },
    -- tanking
    ['Righteous Fury'] = { 'tanking', 'Turn it on to tank: your Holy damage pulls enemies onto you, not onto your friends.' },
    ['Holy Shield'] = { 'tanking', 'You block more often, and enemies that hit your shield take Holy damage. Needs a shield.' },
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
