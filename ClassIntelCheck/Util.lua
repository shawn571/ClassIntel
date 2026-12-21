local ADDON, NS = ...
-- ClassIntelCheck / Util.lua                                                               (M1)
--
-- PURPOSE
--   Helpers for the probe add-on: every game call through NS.call / NS.callIn (pcall), a raw recorder that keeps
--   values short and table dumps shallow, and the chat line. The probe is passive and read-only: it never casts,
--   targets, buys or clicks (ClassIntel NFR-01) and saves no character name, GUID, realm or account (NFR-08).

NS = NS or {}
NS.env = NS.env or _G
NS.VERSION = '0.3.20-m3'
local unpack = unpack or table.unpack
local function packN(...) return { n = select('#', ...), ... } end   -- table.maxn is gone in Lua 5.3

--- Calls a global function under pcall: ok, r1, r2, ...  ok is false when missing or raised (r1 = the reason).
function NS.call(name, ...)
  local f = NS.env[name]
  if type(f) ~= 'function' then return false, 'missing' end
  local r = packN(pcall(f, ...))
  if not r[1] then return false, 'error: ' .. tostring(r[2]) end
  return true, unpack(r, 2, r.n)
end

--- The call's values when it worked, nothing when it failed (never its error text as a value; D-011 audit).
function NS.val(name, ...)
  local r = packN(NS.call(name, ...))
  if not r[1] then return nil end
  return unpack(r, 2, r.n)
end

--- Calls env[tableName][fnName] under pcall, the same way.
function NS.callIn(tableName, fnName, ...)
  local t = NS.env[tableName]
  local f = type(t) == 'table' and t[fnName] or nil
  if type(f) ~= 'function' then return false, 'missing' end
  local r = packN(pcall(f, ...))
  if not r[1] then return false, 'error: ' .. tostring(r[2]) end
  return true, unpack(r, 2, r.n)
end

function NS.has(tableName, fnName)
  local t = NS.env[tableName]
  if fnName == nil then return type(t) == 'function' or type(t) == 'table' end
  return type(t) == 'table' and type(t[fnName]) == 'function'
end

--- Is v a secret value (D-012: on Forever the target's max health is one; a secret cannot be turned into a string
--- or joined)? Returns true and how it was found: issecretvalue / canaccessvalue when the client has them, else a
--- value that tostring and .. cannot turn into a string. False for a plain value.
function NS.isSecret(v)
  local isf = NS.env.issecretvalue
  if type(isf) == 'function' then
    local ok, r = pcall(isf, v)
    if ok and r then return true, 'issecretvalue' end
  end
  local caf = NS.env.canaccessvalue
  if type(caf) == 'function' then
    local ok, r = pcall(caf, v)
    if ok and r == false then return true, 'canaccessvalue' end
  end
  local ok, s = pcall(function() return tostring(v) .. '' end)
  if not ok or type(s) ~= 'string' then return true, 'no string' end
  return false
end

--- v, or the string 'secret' (and how it was found) when v is a secret value. Never returns the secret itself.
function NS.plain(v)
  local secret, how = NS.isSecret(v)
  if secret then return 'secret', how end
  return v
end

--- A plain number, or nil (D-032). A secret value, the saved string 'secret', 'n/a' and nil all give nil, so
--- arithmetic on a probe or saved value never meets a secret or a string. Use it in place of tonumber.
function NS.num(v)
  if v == nil or v == 'secret' or NS.isSecret(v) then return nil end
  return tonumber(v)
end

--- a - b when both are plain numbers; 'secret' when either is secret (a secret value or the saved 'secret');
--- 'n/a' when either is missing or not a number (D-032: vsNoForm subtracted a saved 'secret').
function NS.diff(a, b)
  local x, y = NS.num(a), NS.num(b)
  if x and y then return x - y end
  if a == 'secret' or b == 'secret' or (a ~= nil and NS.isSecret(a)) or (b ~= nil and NS.isSecret(b)) then return 'secret' end
  return 'n/a'
end

--- Which secret-value calls the client has (D-012: proven per run, not assumed).
function NS.secretAPI()
  return { issecretvalue = type(NS.env.issecretvalue), canaccessvalue = type(NS.env.canaccessvalue) }
end

--- A short, saveable copy of a value: strings cut at 120 characters, tables `depth` levels deep, at most 40 keys.
function NS.raw(v, depth)
  depth = depth or 2
  if v ~= nil and NS.isSecret(v) then return 'secret' end   -- D-012: a secret is never saved or joined
  local tv = type(v)
  if tv == 'string' then return #v > 120 and (v:sub(1, 120) .. '...') or v end
  if tv == 'number' or tv == 'boolean' or tv == 'nil' then return v end
  if tv ~= 'table' then return '<' .. tv .. '>' end
  if depth <= 0 then return '<table>' end
  local out, n = {}, 0
  for k, x in pairs(v) do
    n = n + 1
    if n > 40 then out['...'] = 'more keys'; break end
    if type(k) == 'string' or type(k) == 'number' then out[k] = NS.raw(x, depth - 1) end
  end
  return out
end

--- Every return of a call as a list (nil kept as the string 'nil').
function NS.pack(ok, ...)
  local out = { ok = ok }
  local n = select('#', ...)
  for i = 1, math.min(n, 12) do
    local x = select(i, ...)
    out[i] = x == nil and 'nil' or NS.raw(x, 2)
  end
  return out
end

--- Sorted names of the functions in a namespace table (names only, nothing called).
function NS.functionNames(tableName)
  local t = NS.env[tableName]
  if type(t) ~= 'table' then return nil end
  local out = {}
  for k, v in pairs(t) do if type(k) == 'string' and type(v) == 'function' then out[#out + 1] = k end end
  table.sort(out)
  return out
end

function NS.print(msg)
  local cf = NS.env.DEFAULT_CHAT_FRAME
  local s = '|cffa5a8ffClassIntelCheck|r: ' .. tostring(msg)
  if type(cf) == 'table' and type(cf.AddMessage) == 'function' then pcall(cf.AddMessage, cf, s)
  elseif type(NS.env.print) == 'function' then pcall(NS.env.print, s) end
end

--- A spell's name through the newest call the client has (C_Spell.GetSpellInfo, else GetSpellInfo).
function NS.spellName(id)
  local ok, info = NS.callIn('C_Spell', 'GetSpellInfo', id)
  if ok and type(info) == 'table' then return info.name end
  local ok2, name = NS.call('GetSpellInfo', id)
  if ok2 then return name end
  return nil
end

--- v when the call worked (false kept), else 'n/a'.
function NS.orNA(ok, v) if ok then return (NS.plain(v)) end return 'n/a' end

--- Known? both ways: { ik = C_SpellBook.IsSpellKnown or IsSpellKnown, ip = IsPlayerSpell }
function NS.known(id)
  local ok, v = NS.callIn('C_SpellBook', 'IsSpellKnown', id)
  if not ok then ok, v = NS.call('IsSpellKnown', id) end
  local ok2, v2 = NS.call('IsPlayerSpell', id)
  local r = { ik = 'n/a', ip = 'n/a' }
  if ok then r.ik = v end            -- not `ok and v or 'n/a'`: that turns a false answer into 'n/a'
  if ok2 then r.ip = v2 end
  return r
end
