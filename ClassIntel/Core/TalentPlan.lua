local ADDON, CI = ...
-- ClassIntel / Core / TalentPlan.lua                                                       (D-049)
--
-- PURPOSE
--   The leveling talent plan for the spec ClassIntel uses (the talents' own, or the player's pick): the next point
--   with its rank, the next 3, the whole plan, and a calm line when a point went somewhere the plan doesn't have.
--   Display only: it never learns a talent. Ranks taken are read from the talent tree (Platform/Game.lua
--   G.TalentGroups: each bought node's talent name and ranks), never from an event alone.
--     TP.Build(m) -> nil (no plan) or { mode, guide, next = item, after = { items }, all = { items }, off = { names },
--                    free = points not spent, nextLevel }
--     item: { talent, id, rank (the rank this point gives), to (the plan's rank), max, tier, opens (level), why, open }

CI = CI or {}
local P = CI.Platform
assert(P and P.Game and CI.Kit and CI.Ideal, 'load order: Platform/Game, Core/Kit, Core/Ideal, Core/TalentPlan')
local G, Id = P.Game, CI.Ideal

local TP = {}
CI.TalentPlan = TP
TP.SHOW_AFTER = 3

local function learn(class) return CI.Data.LEARN and CI.Data.LEARN[class] end

--- Ranks taken per talent name, and the total, from the tree.
function TP.Taken()
  local t = G.TalentGroups()
  local out, total = {}, 0
  for _, n in ipairs(t.nodes or {}) do
    if n.talent then out[n.talent] = (out[n.talent] or 0) + (n.rp or 0) end
    total = total + (n.rp or 0)
  end
  return out, total
end

function TP.Build(m)
  local p, sp = m.player, m.spec or {}
  if not (sp.state == 'found' and sp.key) then return nil end
  local plan = CI.Data.TALENT_PLANS and CI.Data.TALENT_PLANS[p.class] and CI.Data.TALENT_PLANS[p.class][sp.key]
  local L = learn(p.class)
  if not (plan and L and L.talents) then return nil end
  local level = tonumber(p.level) or 0
  local taken, total = TP.Taken()
  local out = { mode = plan.mode, guide = plan.guide, all = {}, after = {}, off = {} }
  out.free = math.max(0, (level >= Id.FIRST_TALENT_LEVEL and (level - Id.FIRST_TALENT_LEVEL + 1) or 0) - total)
  -- what the plan has reached so far, rank by rank, in its order: each point after the ranks already taken
  local planned, given = {}, {}
  for _, e in ipairs(plan.points) do
    local tal = L.talents[e.talent]
    if tal then
      local to = e.rank or tal.max
      planned[e.talent] = math.max(planned[e.talent] or 0, to)
      local from = given[e.talent] or 0
      for r = from + 1, to do
        local item = { talent = e.talent, id = tal.id, rank = r, to = to, max = tal.max, tier = tal.tier,
          opens = Id.TierLevel(tal.tier), why = e.why, full = e.rank == nil }
        item.done = (taken[e.talent] or 0) >= r
        out.all[#out.all + 1] = item
      end
      given[e.talent] = math.max(from, to)
    end
  end
  for _, item in ipairs(out.all) do item.open = item.opens <= level end
  if plan.mode == 'order' then                     -- the next point in the guide's order, then the 3 after it
    for _, item in ipairs(out.all) do
      if not item.done then
        if not out.next then out.next = item
        elseif #out.after < TP.SHOW_AFTER then out.after[#out.after + 1] = item end
      end
    end
  else                                             -- key talents: the next one whose tier is open, then the next 3 talents
    for _, item in ipairs(out.all) do
      if not item.done and item.open and not out.next then out.next = item end
    end
    for _, item in ipairs(out.all) do
      if not item.done and not out.next then out.next = item end
    end
    local seen = { [out.next and out.next.talent or ''] = true }
    for _, item in ipairs(out.all) do
      if not item.done and not seen[item.talent] and #out.after < TP.SHOW_AFTER then
        seen[item.talent] = true; out.after[#out.after + 1] = item
      end
    end
  end
  -- a point the plan doesn't have (another talent, or more ranks than the plan takes): said calmly, never "wrong"
  for name, r in pairs(taken) do
    if L.talents[name] and r > (planned[name] or 0) then out.off[#out.off + 1] = name end
  end
  table.sort(out.off)
  if out.free == 0 and level < 60 then out.nextLevel = level + 1 end
  return out
end

local function rankText(it) return string.format('%s (%d/%d)', it.talent, it.rank, it.max) end

--- The words Home shows for a plan (all from Core/Text.lua). -> { head, next, why, opens, after, note, off, all = { lines } }
function TP.Texts(tp, class)
  local L = CI.L
  local d = CI.Data.PLAY and CI.Data.PLAY[class]
  local g = d and d.GUIDES and d.GUIDES[tp.guide]
  local out = { head = string.format(L.TP_HEAD, g and g.name or tostring(tp.guide)), all = {} }
  local n = tp.next
  if n then
    out.next = string.format(tp.mode == 'order' and L.TP_NEXT or L.TP_KEY_NEXT, n.talent, n.rank, n.max)
    if n.why then out.why = string.format(L.TP_WHY, n.why) end
    if not n.open then out.opens = string.format(L.TP_OPENS, n.opens)
    elseif tp.nextLevel then out.opens = string.format(L.TP_NO_POINT, tp.nextLevel) end
  else out.next = L.TP_DONE end
  if #tp.after > 0 then
    local t = {}
    for _, it in ipairs(tp.after) do t[#t + 1] = rankText(it) end
    out.after = string.format(L.TP_THEN, table.concat(t, ', '))
  end
  if tp.mode == 'key' then out.note = L.TP_KEY_ONLY end
  if #tp.off > 0 then out.off = string.format(L.TP_OFF, table.concat(tp.off, ', ')) end
  for i, it in ipairs(tp.all) do
    local tail = it.done and L.TP_ALL_DONE or (not it.open and string.format(L.TP_ALL_OPENS, it.opens) or '')
    out.all[#out.all + 1] = string.format(L.TP_ALL_LINE, i, it.talent, it.rank, it.max, tail)
  end
  return out
end
