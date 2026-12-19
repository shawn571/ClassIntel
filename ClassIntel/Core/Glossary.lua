local ADDON, CI = ...
-- ClassIntel / Core / Glossary.lua                                                         (M2)
--
-- PURPOSE
--   One table of plain-word explanations shared by every page (NFR-04), in our own words.
--     Gl.Get(term) -> text | nil
--     Gl.Find(s)   -> { { term, text } } for every glossary word found in s (whole words, any case), in table order
--   The role tags (FR-KIT-2) and the source labels (NFR-02) are here too, so their tooltips say the same thing
--   everywhere.

CI = CI or {}
local Gl = {}
CI.Glossary = Gl

Gl.ROLES = {
  { key = 'damage', label = 'Damage', text = 'Hurting enemies. This is how you win most fights.' },
  { key = 'survival', label = 'Survival', text = 'Keeping yourself alive when a fight goes badly.' },
  { key = 'cc', label = 'Crowd control', text = 'Stopping an enemy from fighting for a while: a stun, a sleep or a fear. Handy when more than one enemy comes.' },
  { key = 'healing', label = 'Healing', text = 'Giving health back to you or a friend.' },
  { key = 'tanking', label = 'Tanking', text = 'Making enemies attack you, so they leave your friends alone. Only in a group.' },
  { key = 'group', label = 'Helps the group', text = 'Blessings and auras: they make you, or you and your friends, stronger for a while.' },
  { key = 'other', label = 'Other', text = 'Travel, bringing friends back to life, and other things you do outside a fight.' },
}
Gl.ROLE = {}
for i, r in ipairs(Gl.ROLES) do r.order = i; Gl.ROLE[r.key] = r end

Gl.SOURCES = {
  game = 'game: read from the game itself, on your character.',
  guide = 'guide: our short summary of what the leveling guides say. The game\'s own text comes first.',
  sim = 'sim: from WoWSims, a tool that tests rotations at level 60.',
}

-- terms, in the order they are shown when several are found
Gl.TERMS = {
  { 'Seal', 'A Paladin spell you keep on yourself. It adds something to your weapon hits. Only one Seal at a time.' },
  { 'Judge', 'Judgement: spends your Seal for an instant effect on the enemy.' },
  { 'Judgement', 'Spends your Seal for an instant effect on the enemy.' },
  { 'Blessing', 'A spell you put on yourself or a friend. It lasts several minutes. One of each kind per person from you.' },
  { 'Aura', 'Always on while you choose it. It helps you and the friends in your group who are near you. One aura at a time.' },
  { 'Holy', 'The Paladin\'s kind of magic. Armor does not lower Holy damage.' },
  { 'mana', 'The blue bar. Spells cost mana. It comes back when you stop casting for a few seconds, or when you drink.' },
  { 'stun', 'The enemy cannot move or attack for a short time.' },
  { 'critical', 'A critical hit or heal is about twice as big as usual. It happens by chance.' },
  { 'Undead', 'A kind of enemy: skeletons, ghosts, zombies. Some Paladin spells work only on Undead.' },
  { 'Demons', 'A kind of enemy: imps, felhounds and the like. Some Paladin spells work only on them.' },
  { 'humanoid', 'A kind of enemy: people such as humans, orcs, trolls, bandits.' },
  { 'roots', 'A root holds you in place; a slow makes you move slower.' },
  { 'talents', 'Points you spend from level 10 to make your character better at one thing. Where most of them go is your spec.' },
  { 'spec', 'Short for specialisation: what your talent points make you best at (damage, tanking or healing).' },
  { 'trainer', 'Your class trainer, found in the big cities and some towns. You learn new abilities there.' },
  { 'rank', 'A stronger version of an ability you already have. Learn it at your trainer.' },
  { 'wipe', 'When the whole group dies.' },
}
local BY = {}
for _, t in ipairs(Gl.TERMS) do BY[string.lower(t[1])] = t[2] end

function Gl.Get(term) return term and BY[string.lower(term)] or nil end

local function hasWord(s, w)
  s, w = ' ' .. string.lower(s) .. ' ', string.lower(w)
  local i = 1
  while true do
    local a, b = s:find(w, i, true)
    if not a then return false end
    local before, after = s:sub(a - 1, a - 1), s:sub(b + 1, b + 1)
    if not before:match('[%w]') and not after:match('[%w]') then return true end
    i = b + 1
  end
end

function Gl.Find(s)
  local out = {}
  if type(s) ~= 'string' then return out end
  for _, t in ipairs(Gl.TERMS) do
    if hasWord(s, t[1]) then out[#out + 1] = { term = t[1], text = t[2] } end
  end
  return out
end
