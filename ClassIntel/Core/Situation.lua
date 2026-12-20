local ADDON, CI = ...
-- ClassIntel / Core / Situation.lua                                                        (D-020)
--
-- PURPOSE
--   How to play by situation. Five situations replace One enemy / Several enemies and Alone / In a group:
--   quest (Questing: one normal enemy, alone), tough (Tough enemy: elite, rare, or 3+ levels above, alone),
--   multi (Several enemies, alone), trash (Dungeon: trash), boss (Dungeon: boss).
--   Si.Of(step, class) -> the set of situations a step applies to:
--     step.sits = { keys } when the step names them; else from its old tag: none = all five; 'single' = quest,
--     tough, boss; 'multi' = multi, trash; 'solo' = quest, tough, multi; 'group' = trash, boss.
--     A damage step whose first spell's value shows only in a long fight (Data/Learn.lua `long`, from WoWSims
--     spell rows, label sim: a damage over time that outlasts the 25 s short fight, a debuff that stacks 3+, a
--     cooldown of 2 min or more) is dropped from quest and trash.
--   Si.Auto(where) -> key, reason: the pick, from Platform/Game G.Whereabouts (never health, which is secret on
--     Forever): in an instance and in a group = dungeon (boss when the target is a world boss, a skull or a rare,
--     else trash); otherwise tough when the target is elite, rare, a world boss, a skull or 3+ levels above, else
--     quest. Several enemies is never picked: nothing out of combat says how many will come.
--   Si.Current() -> key, reason, auto, overridden: out of combat it picks again; in combat it keeps the last pick.
--     Si.Choose(key) is the player's own pick; it holds until the pick (key and reason) changes.
--   Display only (NFR-01): nothing here targets or acts.

CI = CI or {}
local Si = {}
CI.Situation = Si

Si.KEYS = { 'quest', 'tough', 'multi', 'trash', 'boss' }
local ALL = { quest = true, tough = true, multi = true, trash = true, boss = true }
local FROM = {
  single = { quest = true, tough = true, boss = true },
  multi = { multi = true, trash = true },
  solo = { quest = true, tough = true, multi = true },
  group = { trash = true, boss = true },
}
Si.SHORT = { quest = true, trash = true }      -- the short fights, where a long-fight spell is dropped

local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end

--- Why a spell's value shows only in a long fight, from Data/Learn.lua (label sim), or nil.
function Si.Long(class, name)
  local L = CI.Data.LEARN and CI.Data.LEARN[class]
  return L and L.long and L.long[name] or nil
end

local function role(class, name)
  local d = CI.Data[class]
  local a = d and d.abilities and d.abilities[name]
  return a and a[1] or nil
end

--- D-021: the level band (10..60) a level falls in, for Learn.long[...].pays.
function Si.Band(level)
  level = tonumber(level)
  if not level then return nil end
  local b = math.floor(level / 10) * 10
  if b < 10 then b = 10 elseif b > 60 then b = 60 end
  return b
end

Si.level = nil      -- the player's level, set by the page before it picks steps (D-021: the fight length by level)

--- D-021 point 2: two independent guides that agree on a step win over the long-fight rule.
local function guidesAgree(step, class)
  local k = step.keep
  if type(k) ~= 'table' or #k < 2 then return false end
  local d = CI.Data.PLAY and CI.Data.PLAY[class]
  local G = d and d.GUIDES
  local seen, n = {}, 0
  for _, g in ipairs(k) do
    if (not G or G[g]) and not seen[g] then seen[g] = true; n = n + 1 end
  end
  return n >= 2
end
Si.GuidesAgree = guidesAgree

--- Is this step one the short fights drop: its first spell is a damage spell whose value shows only in a long
--- fight? D-021: a spell with a verdict for this level band (sim) is dropped only where it doesn't pay; two
--- guides that agree keep the step.
function Si.Dropped(step, class, level)
  local first = step.spells and step.spells[1]
  if first == nil or class == nil then return false end
  local long = Si.Long(class, first)
  if not long or role(class, first) ~= 'damage' then return false end
  if guidesAgree(step, class) then return false end
  local band = Si.Band(level or Si.level)
  if long.pays and band and long.pays[band] ~= nil then return long.pays[band] == false end
  -- no verdict for this band: the D-020 rule (a damage-over-time only when it outlasts the short fight)
  return long[1] ~= 'dot' or (long[2] or 0) > 22
end

function Si.Of(step, class, ignoreLong, level)
  local out
  if step.sits then
    out = {}
    for _, k in ipairs(step.sits) do out[k] = true end
  else out = copy(FROM[step.when] or ALL) end
  if not ignoreLong and Si.Dropped(step, class, level) then
    for k in pairs(Si.SHORT) do out[k] = nil end
  end
  return out
end

local SKULL = -1
local TOUGH_CLASS = { elite = true, rareelite = true, rare = true, worldboss = true }
local BOSS_CLASS = { worldboss = true, rare = true, rareelite = true }

function Si.Auto(w)
  w = w or {}
  local t = w.target
  local enemy = t and not t.player
  if w.inInstance and w.inGroup and (w.instanceType == 'party' or w.instanceType == 'raid') then
    if enemy and (BOSS_CLASS[t.classification] or t.level == SKULL) then return 'boss', 'dungeon_boss' end
    return 'trash', 'dungeon'
  end
  if enemy then
    if t.level == SKULL then return 'tough', 'skull' end
    if TOUGH_CLASS[t.classification] then
      return 'tough', (t.classification == 'elite' and 'elite') or (t.classification == 'worldboss' and 'skull') or 'rare'
    end
    if t.level and w.playerLevel and t.level - w.playerLevel >= 3 then return 'tough', 'higher' end
  end
  return 'quest', 'quest'
end

Si.last = nil            -- { key, reason }: the last pick made out of combat
Si.override = nil        -- { key, from = the pick's key .. reason when the player chose }

function Si.Reset() Si.last = nil; Si.override = nil end

local function pick()
  local P = CI.Platform
  if not Si.last or not (P and P.InCombat and P.InCombat()) then
    local k, r = Si.Auto(P and P.Game and P.Game.Whereabouts and P.Game.Whereabouts() or {})
    Si.last = { key = k, reason = r }
  end
  return Si.last
end

function Si.Current()
  local a = pick()
  local stamp = a.key .. ':' .. a.reason
  if Si.override and Si.override.from ~= stamp then Si.override = nil end   -- the situation changed
  if Si.override then return Si.override.key, a.reason, a.key, true end
  return a.key, a.reason, a.key, false
end

function Si.Choose(key)
  local a = pick()
  if key == a.key then Si.override = nil
  else Si.override = { key = key, from = a.key .. ':' .. a.reason } end
end

--- Pick again when the target, the group or the zone changes, out of combat only, and redraw How to play if it is
--- the page shown (Core/Boot.lua starts this).
function Si.Start()
  local P = CI.Platform
  for _, ev in ipairs({ 'PLAYER_TARGET_CHANGED', 'GROUP_ROSTER_UPDATE', 'ZONE_CHANGED_NEW_AREA', 'PLAYER_ENTERING_WORLD',
    'PLAYER_REGEN_ENABLED' }) do
    P.On(ev, function()
      if P.InCombat and P.InCombat() then return end
      local W = CI.Window
      if W and W.IsShown and W.IsShown() and W.Tab and W.Tab() == 'play' and CI.PlayPage and CI.PlayPage.Draw then
        CI.PlayPage.Draw()
      end
    end)
  end
end
