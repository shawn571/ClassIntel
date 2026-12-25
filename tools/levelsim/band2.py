"""Band 2 (levels 10-19) of the ClassIntel leveling model (D-025 point 5, D-026, D-028, D-029).

What it adds to bandsim (band 1 is unchanged by it, a test proves that):
  * talent effects, read from each talent's WoWSims row (label sim): spell modifiers matched by class flags, and the
    global auras (crit, hit, stats, damage done and taken, health, avoidance, mana). Effects the model cannot use are
    listed with a reason (`unmodelled`), never scored as if they did nothing without saying so;
  * the band 2 ways of playing: Sunder Armor stacks (Warrior), the pet (Hunter, from 10; Warlock Voidwalker, from 10),
    Bear Form (Druid, from 10), Mind Blast (Priest, from 10), Rockbiter against Flametongue at three weapon speeds
    (Shaman, from 10);
  * the talent-order search: a beam over one point a level, 10 -> 19, inside one tree, every talent competing on the
    one score (seconds per mob), with a save after each level, --resume and the PAUSE file;
  * the Shaman imbue sweep and the guide-threshold checks of D-029;
  * the guide comparison of the searched orders (Method, Warcraft Tavern), our own words.

Everything here that no data source gives is marked PLACEHOLDER, as in bandsim.
"""
import json, os, random, re, sys, time
from concurrent.futures import ProcessPoolExecutor

import bandsim as B
import levelsim as LS

# ------------------------------------------------------------------------------------------- talent effects
# SpellModOp numbers (the Misc of A_ADD_FLAT_MODIFIER / A_ADD_PCT_MODIFIER, 1.12 client)
OP = {0: 'damage', 1: 'duration', 2: 'threat', 3: 'effect 1', 4: 'charges', 5: 'range', 6: 'radius', 7: 'crit chance',
      8: 'all effects', 9: 'pushback', 10: 'cast time', 11: 'cooldown', 12: 'effect 2', 14: 'cost', 15: 'crit damage',
      16: 'hit', 17: 'jump targets', 18: 'chance of success', 21: 'global cooldown', 22: 'periodic damage', 23: 'effect 3',
      24: 'spell power', 32: 'op 32'}
MODELLED_OPS = {0, 1, 3, 7, 8, 10, 11, 12, 14, 15, 16, 22, 23}
NO_SOLO_EFFECT = {2: 'threat does not change a solo kill (no threat model)', 5: 'range: no positions in the model',
                  6: 'radius: every enemy of a pull counts as in range', 9: 'pushback: the mobs never interrupt casts in the model',
                  17: 'jump targets: no chain spells in band 2', 18: 'chance of success: no resists or dispels in the model',
                  4: 'charges: Lightning Shield charges are fixed at 3', 21: 'global cooldown: fixed at 1.5 s (1.0 s energy)',
                  24: 'spell power: no gear spell power in the leveling model', 32: 'unknown modifier'}
STAT_BITS = {1: 'str', 2: 'agi', 4: 'sta', 8: 'int', 16: 'spi'}
# assumed leveling weapons (PLACEHOLDER until M5): item subclass bits, as EquipSubclass masks name them
SUB = {'1h_axe': 0, '2h_axe': 1, 'bow': 2, 'gun': 3, '1h_mace': 4, '2h_mace': 5, 'polearm': 6, '1h_sword': 7,
       '2h_sword': 8, 'staff': 10, 'fist': 13, 'dagger': 15, 'thrown': 16, 'crossbow': 18, 'wand': 19}
WEAPON = {('WARRIOR', '2h'): '2h_sword', ('WARRIOR', '1h_shield'): '1h_sword', ('PALADIN', '2h'): '2h_mace',
          ('PALADIN', '1h_shield'): '1h_mace', ('SHAMAN', '2h'): '2h_mace', ('SHAMAN', '1h_shield'): '1h_mace',
          ('ROGUE', '2h'): '1h_sword', ('HUNTER', '2h'): 'polearm', ('DRUID', '2h'): 'staff',
          ('MAGE', '2h'): 'staff', ('WARLOCK', '2h'): 'staff', ('PRIEST', '2h'): 'staff'}
RANGED = {'HUNTER': 'bow', 'MAGE': 'wand', 'WARLOCK': 'wand', 'PRIEST': 'wand'}
MELEE_SUBS = 173555        # the mask of every melee weapon (Cruelty, Precision, Flametongue Weapon)

EFF_LINE = re.compile(r'\{ID: \d+, SpellID: \d+(?:, Index: (\d+))?, Type: dbcenums\.(\w+)(.*)\},?$')

def num(txt, key, default=0.0):
    m = re.search(r'\b%s: (-?[\d.]+)' % key, txt)
    return float(m.group(1)) if m else default

def flags_of(txt):
    """(family, (mask0..3)) of a ClassFlags field, or None."""
    m = re.search(r'ClassFlags: core\.ClassFlags\{Family: (\d+)(?:, Mask: \[4\]uint32\{([^}]*)\})?\}', txt)
    if not m: return None
    mask = [0, 0, 0, 0]
    for a, b in re.findall(r'(\d): (\d+)', m.group(2) or ''): mask[int(a)] = int(b)
    return int(m.group(1)), tuple(mask)

def row_text(src, i):
    m = re.search(r'\n\t\{ID: %d, Name: "([^"]+)"([^\n]*)\n((?:\t\t[^\n]*\n)*?)\t(?:\{ID|\})' % i, src)
    return (m.group(1), m.group(2), m.group(3)) if m else None

def read_talent_effects(src, talent_rows):
    """{CLASS: {talent: {'id', 'equip': (class, subclass mask) or None, 'effects': [ {index, type, aura, bp, misc,
    misc2, flags} ]}}} from the talents' WoWSims rows (label sim)."""
    out = {}
    for cls, rows in talent_rows.items():
        for name, t in rows.items():
            rt = row_text(src, t['id'])
            if not rt: continue
            _, head, body = rt
            ec, es = num(head, 'EquipClass'), num(head, 'EquipSubclass')
            effs = []
            for line in body.splitlines():
                m = EFF_LINE.search(line.strip())
                if not m: continue
                rest = m.group(3)
                au = re.search(r'Aura: (?:dbcenums\.)?(\w+)', rest)
                effs.append({'index': int(m.group(1) or 0), 'type': m.group(2), 'aura': au.group(1) if au else None,
                             'bp': num(rest, 'BasePoints'), 'misc': int(num(rest, 'Misc')), 'misc2': int(num(rest, 'Misc2')),
                             'flags': flags_of(rest), 'trigger': int(num(rest, 'TriggerID'))})
            out.setdefault(cls, {})[name] = {'id': t['id'], 'equip': (int(ec), int(es)) if ec else None, 'effects': effs}
    return out

def read_spell_flags(src, ids):
    """{spell id: (family, mask)} from the spells' own rows: what a talent's class flags match against."""
    out = {}
    for i in ids:
        rt = row_text(src, i)
        if rt:
            f = flags_of(rt[1])
            if f: out[i] = f
    return out

def matches(tf, sf):
    """A talent effect's class flags apply to a spell when the family is the same and any mask word overlaps."""
    return bool(tf and sf and tf[0] == sf[0] and any(a & b for a, b in zip(tf[1], sf[1])))

def value(D, cls, name, eff_pos, rank, bp):
    """An effect's points at a rank: WoWSims's talent curve when it has one, else base points x rank (MODEL)."""
    t = D['talent_rows'][cls][name]
    c = (D.get('curves') or {}).get(t['id'])
    if c and eff_pos < len(c):
        row = c[eff_pos]
        return row[min(rank, len(row)) - 1]
    return bp * rank

class Fx:
    """The effects of one talent build on one character (bandsim.Kit asks it at every cost, cast, hit and tick)."""
    def __init__(self, D, cls, talents, P):
        self.stat_pct = {}; self.hp_pct = self.power_pct = self.armor_pct = self.wand_pct = self.ranged_pct = 0.0
        self.taken_pct = self.melee_crit = self.spell_crit = self.melee_hit = self.spell_hit = 0.0
        self.dodge = self.parry = self.block = 0.0
        self.school_pct = {'phys': 0.0, 'magic': 0.0}
        self.mods = []          # (flags, op, kind 'flat' or 'pct', value)
        self.speed_pct = 0.0
        self.unmodelled = []    # (talent, effect index, reason)
        style = P.get('weapon', '2h')
        main = SUB[WEAPON.get((cls, style), WEAPON.get((cls, '2h'), 'staff'))]
        ranged = SUB[RANGED[cls]] if cls in RANGED else None
        shield = style == '1h_shield'
        eff_all = (D.get('talent_fx') or {}).get(cls, {})
        for name, rank in talents.items():
            if rank <= 0: continue
            tf = eff_all.get(name)
            if not tf:
                self.unmodelled.append((name, -1, 'no WoWSims row read')); continue
            gate = tf['equip']
            gate_main = gate_ranged = True
            if gate and gate[0] == 2:
                gate_main = bool(gate[1] >> main & 1)
                gate_ranged = ranged is not None and bool(gate[1] >> ranged & 1)
            for pos, e in enumerate(tf['effects']):
                v = value(D, cls, name, pos, rank, e['bp'])
                self.add(name, pos, e, v, gate, gate_main, gate_ranged, shield)
    def add(self, name, pos, e, v, gate, gate_main, gate_ranged, shield):
        au, ty = e['aura'], e['type']
        skip = lambda why: self.unmodelled.append((name, pos, why))
        if ty == 'E_LEARN_SPELL' or ty == 'E_TRIGGER_SPELL':
            return skip('teaches a spell: the spell itself is in the kit only when its own row is read (Learn.lua)')
        if ty != 'E_APPLY_AURA':
            return skip('effect %s is not modelled' % ty)
        if gate and not (gate_main or gate_ranged) and au not in ('A_ADD_FLAT_MODIFIER', 'A_ADD_PCT_MODIFIER'):
            return skip('needs a weapon the leveling model does not assume (PLACEHOLDER weapons)')
        if au in ('A_ADD_FLAT_MODIFIER', 'A_ADD_PCT_MODIFIER'):
            op = e['misc']
            if op in MODELLED_OPS:
                self.mods.append((e['flags'], op, 'flat' if au == 'A_ADD_FLAT_MODIFIER' else 'pct', v)); return
            return skip(NO_SOLO_EFFECT.get(op, 'modifier %s not modelled' % OP.get(op, op)))
        if au in ('A_MOD_CRIT_PCT', 'A_MOD_WEAPON_CRIT_PERCENT'):
            if gate_main: self.melee_crit += v
            return
        if au == 'A_MOD_SPELL_CRIT_CHANCE': self.spell_crit += v; return
        if au == 'A_MOD_HIT_CHANCE':
            if gate_main: self.melee_hit += v
            return
        if au == 'A_MOD_SPELL_HIT_CHANCE': self.spell_hit += v; return
        if au == 'A_MOD_TOTAL_STAT_PERCENTAGE':
            bits = e['misc2'] if e['misc2'] > 0 else 31
            for b, s in STAT_BITS.items():
                if bits & b: self.stat_pct[s] = self.stat_pct.get(s, 0.0) + v
            return
        if au == 'A_MOD_DAMAGE_PERCENT_DONE':
            if gate and gate[0] == 2:
                if gate[1] >> SUB['wand'] & 1 and not gate[1] & ~(1 << SUB['wand']): self.wand_pct += v; return
                if gate_ranged and not gate_main: self.ranged_pct += v; return
                if not gate_main: return skip('needs a weapon the leveling model does not assume (PLACEHOLDER weapons)')
            sch = e['misc']
            if sch & 1: self.school_pct['phys'] += v
            if sch & 126: self.school_pct['magic'] += v
            return
        if au == 'A_MOD_DAMAGE_PERCENT_TAKEN':
            if e['misc'] & 1: self.taken_pct -= v          # negative points: less damage taken
            else: skip('spell damage taken: the leveling mobs only hit in melee')
            return
        if au == 'A_MOD_INCREASE_HEALTH_PERCENT': self.hp_pct += v; return
        if au == 'A_MOD_MAX_POWER_PCT': self.power_pct += v; return
        if au == 'A_MOD_DODGE_PERCENT': self.dodge += v; return
        if au == 'A_MOD_PARRY_PERCENT': self.parry += v; return
        if au == 'A_MOD_BLOCK_PERCENT':
            if shield: self.block += v
            else: skip('block needs a shield; this tree is scored with a two-hander (PLACEHOLDER weapons)')
            return
        if au == 'A_MOD_RESISTANCE_PCT' and e['misc'] & 1: self.armor_pct += v; return
        if au == 'A_MOD_INCREASE_SPEED': self.speed_pct += v; return
        reasons = {'A_DUMMY': 'scripted effect (A_DUMMY): its rule is in WoWSims Go code, not in the row',
                   'A_PROC_TRIGGER_SPELL': 'a proc: the triggered spell is not modelled in band 2',
                   'A_PROC_TRIGGER_SPELL_WITH_VALUE': 'a proc: the triggered spell is not modelled in band 2',
                   'A_MOD_MANA_REGEN_INTERRUPT': 'mana regen while casting: in-fight regen is not modelled',
                   'A_MECHANIC_DURATION_MOD': 'shorter stuns or fears: the mobs never stun or fear in the model',
                   'A_MOD_THREAT': 'threat does not change a solo kill (no threat model)',
                   'A_MOD_SKILL': 'weapon skill: not modelled (fixed miss chance)',
                   'A_MOD_ATTACK_POWER_OF_STAT_PERCENT': 'attack power from a stat: not modelled yet',
                   'A_MOD_RANGED_ATTACK_POWER_OF_STAT_PERCENT': 'attack power from a stat: not modelled yet',
                   'A_MOD_STEALTH_LEVEL': 'stealth: no stealth openers in band 2',
                   'A_ADD_TARGET_TRIGGER': 'a proc on the target: not modelled',
                   'A_MOD_TARGET_RESISTANCE': 'enemy resistances are not modelled',
                   'A_MOD_RESISTANCE': 'magic resistance: the mobs only hit in melee',
                   'A_MOD_ARMOR_PCT_FROM_STAT': 'armor from a stat: not modelled yet'}
        skip(reasons.get(au, 'aura %s not modelled' % au))
    # ---- what the fight asks
    def _sum(self, k, n, ops, kind):
        if n is None: return 0.0
        sf = k.D.get('spell_flags', {}).get(k.sp[n]['id']) if n in k.sp else k.D.get('spell_flags', {}).get(n)
        return sum(v for f, op, kd, v in self.mods if op in ops and kd == kind and matches(f, sf))
    def row_pct(self, k, flags, op):
        return sum(v for f, o, kd, v in self.mods if o == op and kd == 'pct' and matches(f, flags))
    def cost(self, k, n, c): return max(0.0, (c + self._sum(k, n, (14,), 'flat')) * (1 + self._sum(k, n, (14,), 'pct') / 100.0))
    def cast(self, k, n, c): return max(0.0, (c + self._sum(k, n, (10,), 'flat') / 1000.0) * (1 + self._sum(k, n, (10,), 'pct') / 100.0))
    def cd(self, k, n, c): return max(0.0, (c + self._sum(k, n, (11,), 'flat') / 1000.0) * (1 + self._sum(k, n, (11,), 'pct') / 100.0))
    def dur(self, k, n, d): return max(0.0, (d + self._sum(k, n, (1,), 'flat') / 1000.0) * (1 + self._sum(k, n, (1,), 'pct') / 100.0))
    def dmg(self, k, n, phys, spell):
        school = self.school_pct['phys' if phys else 'magic']
        return (1 + school / 100.0) * (1 + self._sum(k, n, (0, 3, 8, 12, 23), 'pct') / 100.0)
    def dot(self, k, n): return (1 + self.school_pct['magic'] / 100.0) * (1 + self._sum(k, n, (0, 8, 22), 'pct') / 100.0)
    def crit(self, k, n): return self._sum(k, n, (7,), 'flat')
    def critdmg(self, k, n): return self._sum(k, n, (15,), 'pct')
    def hit(self, k, n): return self._sum(k, n, (16,), 'flat')

B.FX_READER = Fx

def unmodelled(D, cls, names=None):
    """[(talent, reason)] of every talent effect the model cannot score, for the report."""
    out = []
    for n, t in D['talent_rows'].get(cls, {}).items():
        if names is not None and n not in names: continue
        fx = Fx(D, cls, {n: 1}, B.PH)
        for name, pos, why in fx.unmodelled: out.append((name, pos, why))
    return out

# ------------------------------------------------------------------------------------------- band 2 spells
def land_sunder(f, r):
    e = B.eff(r, 'E_APPLY_AURA')
    f.buffs['sunder_val'] = -e['bp'] if e else 0.0
    j = f.tgt(); f.sunders[j] = min(5, f.sunders.get(j, 0) + 1)

def land_bear(f, r):
    """Bear Form (label sim, rows 5487 and 1178): rage, a 2.5 s paw swing (forms.go), +180% armor, more health
    and attack power by level; health keeps its share as the form changes (forms.go keepHealthPercent)."""
    k, L = f.k, f.k.L
    p = f.k.D['rows'].get(k.D.get('bear_passive', 0))
    arm_pct = hp_add = ap_add = 0.0
    if p:
        for e in p['effects'].values():
            if e['type'] != 'E_APPLY_AURA': continue
            if e.get('aura') == 'A_MOD_BONUS_ARMOR_PCT' or e['bp'] == 180: arm_pct = 180.0
        hp_add = LS.eff_value(p['effects'].get(2), L) if p['effects'].get(2) else 0.0
        ap_add = LS.eff_value(p['effects'].get(3), L) if p['effects'].get(3) else 0.0
    a = k.armor * (1 + arm_pct / 100.0)
    f.form = 'bear'; f.buffs['form_speed'] = 2.5; f.buffs['form_ap'] = ap_add
    f.buffs['form_arm'] = a / (a + 400 + 85 * L)
    share = f.hp / f.max_hp
    f.max_hp = k.max_hp + hp_add; f.hp = share * f.max_hp
    f.rage = 0.0
    furor = k.talents.get('Furor', 0)
    if furor and f.rng.random() < 0.2 * furor: f.rage = 10.0       # Furor: 20% a rank for 10 rage (classic tooltip, label guide)
    f.mode = 'melee'

def land_imbue(name):
    def h(f, r):
        f.buffs['imbue'] = name; f.buffs['imbue_until'] = f.t + 300
    return h

def land_pet(f, r):
    f.buffs['pet_called'] = 1

B.EXTRA_LAND.update({'Sunder Armor': land_sunder, 'Bear Form': land_bear, 'Flametongue Weapon': land_imbue('ft'),
                     'Frostbrand Weapon': land_imbue('fb'), 'Windfury Weapon': land_imbue('wf')})
B.QUEUED['Maul'] = 'E_WEAPON_DAMAGE'
B.Fight.LONG = tuple(B.Fight.LONG) + ('imbue', 'imbue_until')
B.KEEP_ABS.add('imbue')

def imbue_rows(D, name, L):
    """The highest rank of an imbue learned by L, with its proc rows (RefIDs), or None."""
    r = B.rank(D, 'SHAMAN', name, L)
    return (r, D.get('imbue_refs', {}).get(r['id'], [])) if r else None

def on_swing_imbue(f, d):
    """Flametongue, Frostbrand and Windfury on a main-hand hit (weapon_imbues.go, label sim)."""
    k = f.k
    im = f.buffs.get('imbue')
    if not im or f.buffs.get('imbue_until', -1) <= f.t or k.cls != 'SHAMAN': return
    D, L, speed = k.D, k.L, k.speed
    if im == 'ft':
        x = imbue_rows(D, 'Flametongue Weapon', L)
        if not x or len(x[1]) < 2: return
        proc, attack = D['rows'].get(x[1][0]), D['rows'].get(x[1][1])
        per = LS.eff_value(B.eff(proc, 'E_DUMMY'), L) if proc and B.eff(proc, 'E_DUMMY') else 0.0
        base = per * speed / 100.0 + (B.direct(attack, L) if attack else 0.0)
        base *= 1 + k.fx.row_pct(k, D['spell_flags'].get(x[1][1]), 0) / 100.0
        f.hit(base, False, spell=True)
    elif im == 'fb':
        x = imbue_rows(D, 'Frostbrand Weapon', L)
        if not x or not x[1]: return
        attack = D['rows'].get(x[1][0])
        if f.rng.random() < D.get('fb_ppm', 9.0) * speed / 60.0:
            base = B.direct(attack, L) if attack else 0.0
            base *= 1 + k.fx.row_pct(k, D['spell_flags'].get(x[1][0]), 0) / 100.0
            f.hit(base, False, spell=True)
    elif im == 'wf':
        x = imbue_rows(D, 'Windfury Weapon', L)
        if not x or not x[1] or f.buffs.get('wf_icd', -1) > f.t: return
        if f.rng.random() < D.get('wf_chance', 20.0) / 100.0:
            f.buffs['wf_icd'] = f.t + D.get('wf_icd', 1.5)
            att = D['rows'].get(x[1][0])
            e = B.eff(att, 'E_APPLY_AURA') if att else None
            ap = LS.eff_value(e, L) if e else 0.0
            ap *= 1 + k.fx.row_pct(k, D['spell_flags'].get(x[1][0]), 3) / 100.0
            for _ in range(int(D.get('wf_extra', 2))):
                f.hit(k.swing(ap + (k.rb_ap if f.buffs.get('rb', -1) > f.t else 0.0)), True)

B.ON_SWING.append(on_swing_imbue)

# d030: Stormstrike and Flurry (Enhancement tier 4, from 24), so Windfury's extra hits are scored with the attacks
# a real Enhancement build has by 40-60 (sim/shaman/stormstrike.go, talents_enhancement.go at the pin, label sim).
NORMALIZED = {'2h': 3.3, '1h_shield': 2.4}     # WoWSims MHNormalizedWeaponDamage: the speed a strike is worked on
def land_stormstrike(f, r):
    """A main-hand strike for normalized weapon damage (effect 1, scaled by effect 3's weapon percent). It runs the
    on-hit hooks, so Windfury can proc from it. Its second effect (+20% to the next Lightning Bolt, Chain Lightning or
    Earth Shock on the target) is left out: the leveling ways don't hold a Shock for it (see the D-030 report)."""
    k = f.k
    norm = NORMALIZED.get(k.style, 3.3)
    pct = 1.0
    for e in (r.get('effects') or {}).values():
        if e.get('type') == 'E_WEAPON_PERCENT_DAMAGE' and e.get('bp'): pct = e['bp'] / 100.0
    extra = k.rb_ap if f.buffs.get('rb', -1) > f.t else 0.0
    B.mh_special(f, f.hit((k.wdps * f.wroll() + (k.ap + extra) / 14) * norm * pct, True, name='Stormstrike'))

FLURRY_CHARGES, FLURRY_DUR = 3, 15.0           # 16257: ProcCharges 3, 15 s (spells_auto_gen at the pin)
def flurry_haste(k):
    """Flurry's attack speed at the build's rank: the talent curve 6/12/18/24/30% (16256), 0 without it."""
    rk = (k.talents or {}).get('Flurry', 0)
    if rk <= 0 or k.cls != 'SHAMAN': return 0.0
    return value(k.D, 'SHAMAN', 'Flurry', 0, rk, 6.0) / 100.0

def flurry_on_hit(f, d, phys, crit):
    """Any melee crit sets three charges (talents_enhancement.go applyFlurry)."""
    if crit and phys and d > 0 and flurry_haste(f.k) > 0:
        f.buffs['flurry'] = FLURRY_CHARGES; f.buffs['flurry_until'] = f.t + FLURRY_DUR

def flurry_speed(f, gap):
    """A white swing while charges last comes sooner by the haste and uses one charge. The 0.5 s charge cooldown
    and Windfury hits spending charges are left out (both small at leveling weapon speeds)."""
    if f.buffs.get('flurry', 0) > 0 and f.buffs.get('flurry_until', -1) > f.t:
        f.buffs['flurry'] -= 1
        return gap / (1 + flurry_haste(f.k))
    return gap

B.EXTRA_LAND['Stormstrike'] = land_stormstrike
B.ON_HIT.append(flurry_on_hit)
B.SWING_SPEED.append(flurry_speed)

# ------------------------------------------------------------------------------------------- band 2 ways
def w_sunder(stacks, then):
    def w(f):
        if f.sunder < stacks and f.ready('Sunder Armor'): return 'Sunder Armor'
        return then(f)
    return w

def w_bear(open_with=None):
    def w(f):
        if f.form != 'bear':
            if open_with and f.pull and f.ready(open_with): return open_with
            if f.ready('Bear Form'): return 'Bear Form'
            return 'melee'
        if f.ready('Maul') and f.queued is None: return 'Maul'
        return None
    return w

def w_shaman_imbue(spell):
    def w(f):
        if f.ready('Lightning Shield') and not f.buffs.get('ls', -1) > f.t: return 'Lightning Shield'
        if spell == 'Rockbiter Weapon':
            if f.ready(spell) and not f.buffs.get('rb', -1) > f.t: return spell
        elif f.ready(spell) and not (f.buffs.get('imbue_until', -1) > f.t and f.buffs.get('imbue') == IMB[spell]): return spell
        if f.ready('Stormstrike'): return 'Stormstrike'      # d030: on cooldown once the talent is bought
        return None
    return w
IMB = {'Flametongue Weapon': 'ft', 'Frostbrand Weapon': 'fb', 'Windfury Weapon': 'wf'}

def w_priest_mb(f):
    if f.ready('Power Word: Shield') and f.shield <= 0 and f.buffs.get('ws', -1) <= f.t: return 'Power Word: Shield'
    if f.ready('Shadow Word: Pain') and not f.on('Shadow Word: Pain'): return 'Shadow Word: Pain'
    if f.mana_pct < 30: return 'wand'
    if f.ready('Mind Blast'): return 'Mind Blast'
    return B._filler(f, ('Smite',)) or 'wand'

SPEEDS = {'fast': 1.8, 'mid': 2.7, 'slow': 3.6}      # PLACEHOLDER: three leveling weapon speeds (D-029 claims at 2.7, 2.9)
PET = {'HUNTER': {'dps_mult': 1.0, 'taken_mult': 1.0, 'hp_mult': 1.0, 'revive_s': 10.0},
       'WARLOCK': {'dps_mult': 0.35, 'taken_mult': 0.7, 'hp_mult': 1.3, 'revive_s': 12.0}}
# PLACEHOLDER pets: a same-level creature's damage and health from CreatureStatsByLevel, scaled; the pet holds the
# mobs while it lives (no threat model); Revive Pet's 10 s cast (game tooltip) and Summon Voidwalker's 10 s cast (sim row 697)

def pet_P(cls):
    pk = PET[cls]
    return {'pet': dict(pk, hp=None)}

ONE = B.WAYS[1]
WAYS2 = {
    'WARRIOR': ONE['WARRIOR'] + [
        ('sunder1', 'one Sunder Armor, then Rend and Heroic Strike', w_sunder(1, B.w_warrior_rend)),
        ('sunder2', 'two Sunder Armors, then Rend and Heroic Strike', w_sunder(2, B.w_warrior_rend)),
        ('sunder3', 'three Sunder Armors, then Rend and Heroic Strike', w_sunder(3, B.w_warrior_rend)),
        ('sunder5', 'five Sunder Armors, then Heroic Strike', w_sunder(5, B.w_warrior_hs))],
    'PALADIN': list(ONE['PALADIN']),
    'ROGUE': list(ONE['ROGUE']),
    'HUNTER': ONE['HUNTER'] + [
        ('pet_auto', 'your pet holds the enemy; you Auto Shot', B.w_hunter_auto, 'pet'),
        ('pet_sting', 'your pet holds the enemy; Serpent Sting, Arcane Shot and Auto Shot', B.w_hunter_sting, 'pet')],
    'MAGE': list(ONE['MAGE']),
    'WARLOCK': ONE['WARLOCK'] + [
        ('vw_dots_wand', 'your Voidwalker holds the enemy; the damage over time spells, then the wand',
         B.w_caster(('Shadow Bolt',), dots=('Immolate', 'Corruption', 'Bane of Agony'), wand_below=101), 'pet'),
        ('vw_bolt', 'your Voidwalker holds the enemy; Shadow Bolt until your mana runs out',
         B.w_caster(('Shadow Bolt',)), 'pet')],
    'PRIEST': ONE['PRIEST'] + [('mind_blast', 'Shadow Word: Pain, Mind Blast when ready, Smite, the wand when low', w_priest_mb)],
    'DRUID': ONE['DRUID'] + [('bear', 'Bear Form and melee, Maul when you have the rage', w_bear()),
                             ('wrath_bear', 'Wrath to pull, then Bear Form', w_bear('Wrath'))],
    'SHAMAN': [(('rb_' if s == 'Rockbiter Weapon' else 'ft_') + sp, '%s with a %s weapon (%.1f s)' % (s, sp, SPEEDS[sp]),
                w_shaman_imbue(s), {'melee_speed': SPEEDS[sp]})
               for s in ('Rockbiter Weapon', 'Flametongue Weapon') for sp in ('fast', 'mid', 'slow')]
              + [w for w in ONE['SHAMAN'] if w[0] in ('shock', 'bolt')],
}
B.WAYS[2] = WAYS2
B.BANDS[2] = (10, 19)
# The guides' way per class for 10-19 (our reading; Method and Warcraft Tavern Forever leveling guides, read
# 2026-12-20). None of them says how many Sunder Armors to use while leveling.
B.GUIDE_VIEW[2] = {
    'WARRIOR': {'1': ('rend', 'tavern, method', 'Rend, then Heroic Strike with rage to spare'),
                'multi': ('tc', 'tavern', 'Thunder Clap when two or more enemies are on you')},
    'PALADIN': {'1': ('strike', 'method, tavern', 'Seal, Judgement, Holy Strike'), 'multi': ('strike', 'method, tavern', 'the same steps')},
    'ROGUE': {'1': ('evis3', 'tavern', 'Eviscerate at 3 to 5 combo points'), 'multi': ('evis3', 'tavern', 'the same steps')},
    'HUNTER': {'1': ('pet_sting', 'method', 'the pet holds the enemy from 10; Serpent Sting and Arcane Shot'),
               'multi': ('pet_sting', 'method', 'the same steps')},
    'MAGE': {'1': ('blast', 'tavern', 'Frostbolt, Fire Blast when ready, wand when mana is low'), 'multi': ('blast', 'tavern', 'the same steps')},
    'WARLOCK': {'1': ('vw_dots_wand', 'tavern, method', 'the Voidwalker holds the enemy until 20; damage over time, then the wand'),
                'multi': ('vw_dots_wand', 'tavern, method', 'the same steps')},
    'PRIEST': {'1': ('mind_blast', 'method', 'Mind Blast whenever it is ready, from 10'), 'multi': ('mind_blast', 'method', 'the same steps')},
    'DRUID': {'1': ('wrath_bear', 'method, tavern', 'cast to open, then Bear Form from 10'), 'multi': ('wrath_bear', 'method', 'the same steps')},
    'SHAMAN': {'1': ('rb_slow', 'method, tavern', 'Rockbiter to 30, with a slow weapon'), 'multi': ('rb_slow', 'method', 'the same steps')},
}
# guide steps and spells a shown band-2 step needs (D-028 point 3; a sim step shows only if it agrees with the guides)
B.WAY_SPELLS.update({'sunder1': ('Sunder Armor',), 'sunder2': ('Sunder Armor',), 'sunder3': ('Sunder Armor',),
                     'sunder5': ('Sunder Armor',), 'pet_auto': ('Call Pet',), 'pet_sting': ('Call Pet',),
                     'vw_dots_wand': ('Summon Voidwalker',), 'vw_bolt': ('Summon Voidwalker',), 'mind_blast': ('Mind Blast',),
                     'bear': ('Bear Form',), 'wrath_bear': ('Bear Form',),
                     **{'rb_' + s: ('Rockbiter Weapon',) for s in SPEEDS}, **{'ft_' + s: ('Flametongue Weapon',) for s in SPEEDS}})

def way_P(cls, L, way, P, k_hp=None, D=None):
    """The P overrides a way carries: a weapon speed, or the pet (sized by the level's creature health)."""
    if len(way) < 4: return P
    o = way[3]
    if o == 'pet':
        pk = dict(PET[cls]); mobs = D['mobs']; hp = mobs[min(L, max(mobs))]['hp'] * pk['hp_mult']
        pk['hp'] = hp
        return dict(P, pet=pk)
    return dict(P, **o)

B.WAY_P = way_P

# ------------------------------------------------------------------------------------------- the data band 2 reads
def extend_data(D, src):
    """Adds what band 2 needs to bandsim's data: talent effects, spell flags, imbue and Bear Form rows."""
    D['talent_fx'] = read_talent_effects(src, D['talent_rows'])
    D['curves'] = B.curves(src, {t['id'] for c in D['talent_rows'].values() for t in c.values()})
    ids = {i for c in D['learn'].values() for v in c.values() for i, _ in v}
    refs = {}
    for name in ('Flametongue Weapon', 'Frostbrand Weapon', 'Windfury Weapon'):
        for i, _ in D['learn'].get('SHAMAN', {}).get(name, []):
            m = re.search(r'\{ID: %d, Name[^\n]*RefIDs: \[\]int32\{([\d, ]+)\}' % i, src)
            if m: refs[i] = [int(x) for x in m.group(1).split(',')]
    D['imbue_refs'] = refs
    more = {j for v in refs.values() for j in v} | {1178} | {r['id'] for r in D.get('rb_passive', {}).values() if 'id' in r}
    D['rows'].update(LS.parse_spells(src, more - set(D['rows'])))
    for j in more:
        rt = row_text(src, j)
        if rt and j in D['rows']:
            for e_i, line in enumerate(l for l in rt[2].splitlines() if 'SpellID' in l):
                au = re.search(r'Aura: dbcenums\.(\w+)', line)
                idx = re.search(r'Index: (\d+)', line)
                ii = int(idx.group(1)) if idx else 0
                if ii in D['rows'][j]['effects'] and au: D['rows'][j]['effects'][ii]['aura'] = au.group(1)
    D['bear_passive'] = 1178
    D['spell_flags'] = read_spell_flags(src, ids | more)
    # Frostbrand: 9 procs a minute, from the rank 5 attack row (16353, RPPM 9); WoWSims reads the top rank for all
    # (weapon_imbues.go frostbrandWeaponAttack.RPPM), so every rank uses it here too (label sim)
    m = re.search(r'\{ID: 16353, Name[^\n]*RPPM: ([\d.]+)', src)
    D['fb_ppm'] = float(m.group(1)) if m else 9.0
    D['fb_ppm_src'] = 'sim (16353 RPPM)' if m else 'PLACEHOLDER (classic 9 PPM)'
    m = re.search(r'\{ID: 439431, Name[^\n]*', src)
    if m:
        D['wf_chance'] = num(m.group(0), 'ProcChance', 20.0) or 20.0
        D['wf_icd'] = num(m.group(0), 'ICDMs', 1500.0) / 1000.0 or 1.5
    wf = D['rows'].get(8233)
    D['wf_extra'] = (B.eff(wf, 'E_ADD_EXTRA_ATTACKS') or {}).get('bp', 2) if wf else 2
    return D

_read_data = B.read_data
def read_data(root, learn_path=None):
    D = _read_data(root, learn_path)
    src = open(os.path.join(root, 'sim/core/spelldata/spells_auto_gen.go'), encoding='utf-8').read()
    return extend_data(D, src)
B.read_data = read_data

_tiny = B.tiny_data
def tiny_data():
    """bandsim's invented data plus band 2 spells and two invented talents (tests and selftest)."""
    D = _tiny()
    E = lambda kind, bp, period=0, ppl=0: {'type': kind, 'bp': bp, 'ppl': ppl, 'base': 1, 'max': 0, 'sp': 0, 'trigger': 0, 'period': period}
    nid = [5000]
    def add(cls, name, cost, cast=0.0, cd=0.0, dur=0.0, effects=None, lv=10):
        nid[0] += 1; i = nid[0]
        D['rows'][i] = {'id': i, 'name': name, 'level': lv, 'cast': cast, 'cd': cd, 'dur': dur, 'cost': cost, 'ppr': 0.0,
                        'effects': dict(enumerate(effects or []))}
        D['learn'][cls][name] = [(i, lv)]
        return i
    add('WARRIOR', 'Sunder Armor', 150, dur=30, effects=[E('E_APPLY_AURA', -90)])
    add('DRUID', 'Bear Form', 0)
    add('DRUID', 'Maul', 150, effects=[E('E_WEAPON_DAMAGE', 18)])
    add('PRIEST', 'Mind Blast', 50, cast=1.5, cd=8, effects=[E('E_SCHOOL_DAMAGE', 39, ppl=1)])
    add('HUNTER', 'Call Pet', 0); add('WARLOCK', 'Summon Voidwalker', 0)
    ft = add('SHAMAN', 'Flametongue Weapon', 30)
    proc = add('SHAMAN', 'FT proc', 0, effects=[E('E_DUMMY', 326, ppl=19)]); att = add('SHAMAN', 'FT attack', 0, effects=[E('E_SCHOOL_DAMAGE', 0)])
    del D['learn']['SHAMAN']['FT proc'], D['learn']['SHAMAN']['FT attack']
    D['imbue_refs'] = {ft: [proc, att]}
    D['rows'][9178] = {'id': 9178, 'name': 'Bear Form (Passive)', 'level': 10, 'cast': 0, 'cd': 0, 'dur': 0, 'cost': 0, 'ppr': 0,
                       'effects': {0: dict(E('E_APPLY_AURA', 180), aura='A_MOD_BONUS_ARMOR_PCT'), 1: E('E_APPLY_AURA', 180),
                                   2: E('E_APPLY_AURA', 20, ppl=18), 3: E('E_APPLY_AURA', 30, ppl=3)}}
    D['bear_passive'] = 9178
    rend = D['learn']['WARRIOR']['Rend'][0][0]
    D['spell_flags'] = {rend: (4, (32, 0, 0, 0))}
    D['talent_rows'] = {'WARRIOR': {'Improved Rend': {'tree': 1, 'tier': 1, 'max': 3, 'id': 12286},
                                    'Deflection': {'tree': 1, 'tier': 1, 'max': 5, 'id': 13713},
                                    'Tactical Mastery': {'tree': 1, 'tier': 2, 'max': 5, 'id': 12295}}}
    D['talent_fx'] = {'WARRIOR': {
        'Improved Rend': {'id': 12286, 'equip': None, 'effects': [{'index': 0, 'type': 'E_APPLY_AURA', 'aura': 'A_ADD_PCT_MODIFIER',
                                                                   'bp': 15, 'misc': 22, 'misc2': 0, 'flags': (4, (32, 0, 0, 0)), 'trigger': 0}]},
        'Deflection': {'id': 13713, 'equip': None, 'effects': [{'index': 0, 'type': 'E_APPLY_AURA', 'aura': 'A_MOD_PARRY_PERCENT',
                                                                'bp': 1, 'misc': 0, 'misc2': 0, 'flags': None, 'trigger': 0}]},
        'Tactical Mastery': {'id': 12295, 'equip': None, 'effects': [{'index': 0, 'type': 'E_APPLY_AURA', 'aura': 'A_DUMMY',
                                                                      'bp': 5, 'misc': 0, 'misc2': 0, 'flags': None, 'trigger': 0}]}}}
    D['talents'] = {'WARRIOR': {'Improved Rend', 'Deflection', 'Tactical Mastery'}}
    D['curves'] = {12286: [[12, 23, 35]]}
    D['fb_ppm'], D['wf_chance'], D['wf_icd'], D['wf_extra'] = 9.0, 20.0, 1.5, 2
    return D
B.tiny_data = tiny_data

# score(): ways may carry P overrides (a weapon speed, a pet); a level outside the built bands scores with an
# explicit way (the sweep)
def score_way(D, cls, L, way, gear, enemies, levelstats=None, P=None, seed=1, mv='walk'):
    P = way_P(cls, L, way, P or B.PH, D=D)
    k = B.Kit(D, cls, L, gear, levelstats, P)
    if P.get('pet') and not (k.has('Call Pet') or k.has('Summon Voidwalker')):
        P = dict(P); P.pop('pet'); k = B.Kit(D, cls, L, gear, levelstats, P)
    keys = ('per_mob', 'kill', 'rest', 'travel', 'deaths', 'hp_lost', 'mana_used')
    acc = dict.fromkeys(keys, 0.0)
    for it in range(P['iterations']):
        r = B.series(k, way[2], enemies, random.Random(B.seed_of(seed, cls, L, way[0], gear, enemies, it)), mv)
        for x in keys: acc[x] += r[x] / P['iterations']
    return acc

def score(D, cls, L, key, gear, enemies, levelstats=None, P=None, seed=1, mv='walk'):
    way = next(w for w in B.WAYS[B.band_of(L)][cls] if w[0] == key)
    return score_way(D, cls, L, way, gear, enemies, levelstats, P, seed, mv)
B.score = score

# ------------------------------------------------------------------------------------------- the talent search
TREE_STYLE = {('WARRIOR', 3): '1h_shield', ('PALADIN', 2): '1h_shield'}   # Protection trees: one-hander and shield
# the overnight profile (D-029 point 3): band 2 alone is well under 5 hours on the user's PC, so the spare time buys
# less noise: 8 iterations a build (not 2), 16 for the finalists' rescore over the 5 x 5 gear and travel grid
SEARCH = {'beam': 50, 'iterations': 8, 'pulls': 10, 'rescore_iterations': 16, 'top': 5}
SEARCH_SITS = {'1': 1, '3': 3}

def tree_talents(D, cls, tree):
    return sorted(n for n, t in D['talent_rows'].get(cls, {}).items() if t['tree'] == tree)

def build_key(b): return tuple(sorted((n, r) for n, r in b.items() if r))

def build_score(D, cls, L, build, enemies, P, levelstats, seed, gear='typical', travel='mid'):
    """A build's score: its best way of playing (lowest seconds per mob) at this level."""
    P1 = dict(P, talents=dict(build), travel_yd=B.TRAVEL[travel] * P.get('travel_scale', 1.0))
    best, best_key = None, None
    for w in B.WAYS[2][cls]:
        r = score_way(D, cls, L, w, gear, enemies, levelstats, P1, seed)
        if best is None or r['per_mob'] < best['per_mob']: best, best_key = r, w[0]
    return best['per_mob'], best_key, best

def expand(D, cls, tree, build, L):
    out = []
    for n in tree_talents(D, cls, tree):
        t = D['talent_rows'][cls][n]
        b = dict(build); b[n] = b.get(n, 0) + 1
        if b[n] <= t['max'] and B.build_ok(D, cls, b, L): out.append(b)
    return out

def search_path(out, cls, tree, sit): return os.path.join(out, 'model_' + B.MODEL_VERSION, 'search', '%s_t%d_%s.json' % (cls, tree, sit))

def search_task(args):
    """One (class, tree, situation): one point a level from 10 to 19, the best `beam` builds kept, saved after each
    level. The same random draws score every build of a level (common random numbers), so builds compare fairly."""
    root, learn, cls, tree, sit, levelstats, out, seed, over = args
    D = B.DATA_CACHE.get(root) or B.load(root, learn); B.DATA_CACHE[root] = D
    P = dict(B.PH, iterations=over.get('iterations', SEARCH['iterations']), pulls=over.get('pulls', SEARCH['pulls']))
    style = TREE_STYLE.get((cls, tree))
    if style: P['weapon'] = style
    path = search_path(out, cls, tree, sit)
    state = json.load(open(path)) if os.path.exists(path) else {'level': 9, 'beam': [[{}, 0.0, None, []]], 'history': []}
    if state.get('model') not in (None, B.MODEL_VERSION):
        raise SystemExit('%s was saved by model %s: it is not resumed (start in a new folder)' % (path, state['model']))
    lo, hi = B.BANDS[2]
    beam_n = over.get('beam', SEARCH['beam'])
    while state['level'] < hi:
        LS.wait_if_paused(out, lambda m: None)
        L = state['level'] + 1
        cand, seen = [], set()
        for b, _, _, path_ in state['beam']:
            for nb in expand(D, cls, tree, b, L):
                kk = build_key(nb)
                if kk not in seen:
                    seen.add(kk)
                    cand.append((nb, path_ + [next(n for n in nb if nb[n] > b.get(n, 0))]))
        if not cand: cand = [(b, p_) for b, _, _, p_ in state['beam']]     # nothing open in this tree: carry the beam
        scored = []
        for nb, path_ in cand:
            s, wk, _ = build_score(D, cls, L, nb, SEARCH_SITS[sit], P, levelstats, B.seed_of(seed, cls, tree, sit, L))
            scored.append([nb, s, wk, path_])
        scored.sort(key=lambda x: (x[1], build_key(x[0])))
        state['beam'] = scored[:beam_n]
        state['history'].append({'level': L, 'candidates': len(cand), 'best': scored[0][:3], 'worst_kept': scored[:beam_n][-1][1]})
        state['level'] = L; state['model'] = B.MODEL_VERSION
        if os.environ.get('BANDSIM_TEST_CRASH') == 'search:%s:%d' % (cls, L): os._exit(9)
        LS.save_json(path, state)
    if 'rescore' not in state:
        state['rescore'] = rescore(D, cls, sit, [x[0] for x in state['beam'][:over.get('top', SEARCH['top'])]],
                                   dict(P, iterations=over.get('rescore_iterations', SEARCH['rescore_iterations'])), levelstats, seed)
        LS.save_json(path, state)
    return cls, tree, sit, state

def rescore(D, cls, sit, builds, P, levelstats, seed):
    """The finalists at level 19 over every gear level, travel distance and (several enemies) pull size: for each
    grid point, which build is fastest. 'robust' when the search's best build wins (or ties) at every point."""
    L = B.BANDS[2][1]
    sizes = (1,) if sit == '1' else B.MULTI
    tie = B.PH['tie_pct'] / 100.0
    points, best_everywhere = [], True
    for g in B.GEAR:
        for tk in B.TRAVEL:
            for e in sizes:
                sc = [build_score(D, cls, L, b, e, P, levelstats, B.seed_of(seed, cls, 'rescore', g, tk, e), gear=g, travel=tk)[0]
                      for b in builds]
                i = min(range(len(sc)), key=sc.__getitem__)
                ok = sc[0] <= sc[i] * (1 + tie)
                best_everywhere &= ok
                points.append({'gear': g, 'travel': tk, 'enemies': e, 'best': i, 'first_ok': ok, 'scores': sc})
    return {'robust': best_everywhere, 'points': points, 'builds': builds}

def order_of(history):
    """The order points were bought in, read from the best build of each level (it may change between levels)."""
    order, prev = [], {}
    for h in history:
        b = dict(h['best'][0])
        for n, r in sorted(b.items()):
            if r > prev.get(n, 0): order.append(n)
        prev = b
    return order

def cmd_search(a, say=print):
    D = B.load(a.wowsims, a.learn)
    classes = a.classes or B.CLASSES
    trees = [1, 2, 3]
    sits = list(SEARCH_SITS)
    over = {k: v for k, v in (('iterations', a.iterations), ('pulls', a.pulls), ('beam', a.beam)) if v}
    if a.iterations: over['rescore_iterations'] = 2 * a.iterations      # a quick run stays quick
    todo = [(c, t, s) for c in classes for t in trees for s in sits]
    done_before = [x for x in todo if os.path.exists(search_path(a.out, *x)) and
                   json.load(open(search_path(a.out, *x))).get('level') == B.BANDS[2][1]]
    if done_before and not a.resume:
        raise SystemExit('%s already holds band 2 search results: add --resume to go on from them, or use another --out folder' % a.out)
    os.makedirs(os.path.dirname(search_path(a.out, 'X', 1, '1')), exist_ok=True)
    levelstats = B.load_levelstats(a.levelstats)
    say('band 2 talent search: %d searches (class x tree x situation), beam %d, %d workers' % (len(todo), over.get('beam', SEARCH['beam']), a.workers))
    t0 = time.time()
    args = [(a.wowsims, a.learn, c, t, s, levelstats, a.out, a.seed, over) for c, t, s in todo]
    res = []
    if a.workers <= 1:
        for x in args:
            r = search_task(x); res.append(r); say('  %s tree %d, %s enemy: done' % r[:3])
    else:
        with ProcessPoolExecutor(max_workers=a.workers) as ex:
            for r in ex.map(search_task, args):
                res.append(r); say('  %s tree %d, %s enemy: done' % r[:3])
    say('band 2 search done in %.1f s' % (time.time() - t0))
    return 0

# ------------------------------------------------------------------------------------------- guide comparison
# Leveling orders for 10-19 from the guides (D-026 point 2), our own short paraphrase of the talent ORDER only.
# Method (method.gg, WoW Forever leveling guides, pages dated November-December 2026); Warcraft Tavern gives finished
# builds for most classes, not orders. Read 2026-12-20; Icy Veins and Mobalytics refuse automated reads.
GUIDE_TALENTS = {
    ('PALADIN', 3): ('Method', ['Benediction', 'Sanctified Judgement', 'Improved Judgement']),
    ('WARRIOR', 1): ('Method', ['Improved Rend', 'Tactical Mastery']),
    ('WARRIOR', 3): ('Method', ['Shield Specialization', 'Improved Thunder Clap', 'Improved Bloodrage']),
    ('DRUID', 2): ('Method', ['Ferocity', 'Feral Swiftness']),
    ('MAGE', 3): ('Method', ['Improved Frostbolt', 'Precision', 'Frostbite']),
    ('WARLOCK', 1): ('Method', ['Suppression', 'Improved Corruption', 'Improved Life Tap']),
    ('HUNTER', 1): ('Method', ['Deadly Aspects', 'Focused Fire', 'Improved Revive Pet', 'Endurance Training']),
}
GUIDE_URL = {'Method': 'https://www.method.gg/wow-forever/', 'Warcraft Tavern': 'https://www.warcrafttavern.com/forever/guides/'}

def compare_guides(out, D):
    """[(class, tree, situation, guide, guide order, sim order, verdict, why)] per guide-covered spec."""
    rows = []
    for (cls, tree), (g, order) in sorted(GUIDE_TALENTS.items()):
        for sit in SEARCH_SITS:
            p = search_path(out, cls, tree, sit)
            if not os.path.exists(p): continue
            st = json.load(open(p))
            if st.get('level') != B.BANDS[2][1]: continue
            final = dict(st['beam'][0][0])
            sim = st['beam'][0][3]
            tied = search_tied(st)
            known = [n for n in order if n in D['talent_rows'].get(cls, {})]
            absent = [n for n in order if n not in D['talent_rows'].get(cls, {})]
            P_ = tree_P(cls, tree)
            got = [n for n in known if final.get(n)]
            gaps = [n for n in known if not final.get(n) and gap_reason(D, cls, n, P_)]
            if tied: v, why = 'no ranking', tied
            elif len(got) == len(known): v, why = 'agree', 'every talent the guide takes in 10-19 is in the sim build'
            elif gaps and len(got) + len(gaps) == len(known):
                v, why = 'model gap', '; '.join('%s: %s' % (n, gap_reason(D, cls, n, P_)) for n in gaps)
            else:
                v = 'disagree'
                why = 'the sim spends points on %s instead of %s' % (
                    ', '.join(sorted(set(final) - set(known))) or 'nothing else',
                    ', '.join(n for n in known if not final.get(n)))
            if absent: why += '; not in the WoWSims tree (renamed or not on Forever): ' + ', '.join(absent)
            rows.append((cls, tree, sit, g, order, sim, v, why))
    return rows

def search_tied(st):
    """Why a search's order means nothing, or '': every kept build within tie_pct of the best (often: every
    build dies in each pull, as with 3 enemies while mob damage is not calibrated)."""
    beam = st['beam']
    if len(beam) < 2: return ''
    best, last = beam[0][1], beam[-1][1]
    if last <= best * (1 + B.PH['tie_pct'] / 100.0):
        dies = best > 300
        return 'all %d kept builds within %.0f%% of the best%s' % (len(beam), B.PH['tie_pct'],
               ' (%.0f s a mob: every build dies in these pulls while mob damage is not calibrated)' % best if dies else '')
    return ''

def tree_P(cls, tree):
    st = TREE_STYLE.get((cls, tree))
    return dict(B.PH, weapon=st) if st else B.PH

# talents modelled by hand in a band 2 spell rather than through the talent reader (each with its source label)
HAND_MODELLED = {('DRUID', 'Furor'): 'Bear Form: 20% a rank for 10 rage on shifting (guide)',
                 ('SHAMAN', 'Stormstrike'): 'a normalized main-hand strike that can proc Windfury (sim, d030)',
                 ('SHAMAN', 'Flurry'): '6-30% attack speed for 3 swings after a melee crit (sim, d030)'}

def filler(D, cls, build, P=None):
    """Talents of a build with no modelled effect: they only take a point the level must spend."""
    P = P or B.PH
    return sorted(n for n in build if (cls, n) not in HAND_MODELLED and gap_reason(D, cls, n, P) and not Fx(D, cls, {n: 1}, P).mods and not any(
        getattr(Fx(D, cls, {n: 1}, P), x) for x in ('melee_crit', 'spell_crit', 'melee_hit', 'spell_hit', 'dodge',
        'parry', 'block', 'hp_pct', 'power_pct', 'taken_pct', 'wand_pct', 'ranged_pct', 'armor_pct', 'stat_pct')))

def gap_reason(D, cls, name, P=None):
    """Why a talent may score nothing in the model, or '' when every effect it has is modelled."""
    if name not in D['talent_rows'].get(cls, {}): return 'not in the WoWSims tree'
    whys = [w for _, _, w in Fx(D, cls, {name: 1}, P or B.PH).unmodelled]
    return whys[0] if whys else ''

# ------------------------------------------------------------------------------------------- D-029 point 1
SWEEP = {'speeds': [round(1.5 + 0.1 * i, 1) for i in range(24)], 'levels': (10, 20, 30, 40, 50, 60),
         'styles': ('1h_shield', '2h'), 'enemies': (1, 3), 'iterations': 16, 'pulls': 20,   # 16 x 20: crossovers to 0.1 s
         # d030: Strength from gear per level, 0, 1 and 2 (PLACEHOLDER until M5), from 30 where Windfury comes in:
         # Rockbiter's flat attack power is worth the same at any Strength, Windfury's extra hits grow with it
         'gear_str': (0, 2, 5, 8), 'gear_str_from': 30}   # d030: +5 to +8 a level reaches the 900-1,400 attack power
                                                        # where Windfury overtook Rockbiter at 50-60 in the check

def sweep_gears(L):
    return ['typical'] + (['typical+str%d' % g for g in SWEEP['gear_str'] if g] if L >= SWEEP['gear_str_from'] else [])

def imbues_at(D, L):
    return [n for n in ('Rockbiter Weapon', 'Flametongue Weapon', 'Frostbrand Weapon', 'Windfury Weapon') if B.rank(D, 'SHAMAN', n, L)]

def ew_rank(L):
    """Elemental Weapons (Enhancement tier 3, max 3): open once 10 points are spent, so rank r from level 19 + r."""
    return max(0, min(3, L - 19))

def sweep_cell(args):
    root, learn, L, style, ew, enemies, speed, name, gear, seed, over = args
    D = B.DATA_CACHE.get(root) or B.load(root, learn); B.DATA_CACHE[root] = D
    P = dict(B.PH, iterations=over.get('iterations', SWEEP['iterations']), pulls=over.get('pulls', SWEEP['pulls']),
             weapon=style, melee_speed=speed)
    base_gear, _, plus = gear.partition('+')
    if plus: P['gear_str_pl'] = int(plus[3:])
    if L >= 20 and 'Elemental Weapons' in D['talent_rows'].get('SHAMAN', {}):
        # the same number of Enhancement points with and without Elemental Weapons; without it, its points go to
        # the next talent in FILLER_ORDER, so Stormstrike and Flurry stay in both builds (d030)
        P['talents'] = filler_build(D, L, ew_rank(L) if ew else 0)
    # common random numbers: every imbue (and every speed) at one level, weapon and pull size gets the same random
    # draws, so a gap between two imbues is the imbues, not the dice. The seed key is the same for every imbue.
    w = ('imbue sweep', name, w_shaman_imbue(name), {})
    # the sweep compares imbues at an exact speed, so the way carries no speed of its own
    r = score_way(D, 'SHAMAN', L, w, base_gear, enemies, None, P, seed)
    return (L, style, ew, enemies, speed, name, gear), r

# d030: the order the sweep's Enhancement build spends points in (MODEL, our own pick, not a guide build): the
# attack talents first so Stormstrike and Flurry are bought from 24, as in a real Enhancement build at 40-60.
FILLER_ORDER = ('Thundering Strikes', 'Ancestral Knowledge', 'Elemental Weapons', 'Stormstrike', 'Flurry',
                'Improved Lightning Shield', 'Anticipation', 'Shamanistic Focus')

def filler_build(D, L, ew):
    """A legal Enhancement build for the imbue sweep holding exactly `ew` ranks of Elemental Weapons. Each point goes
    to the first talent in FILLER_ORDER (then the rest of the tree by tier) that the tier gates allow, so a build
    without Elemental Weapons spends those points on the next talent in the list and keeps its tier 4 talents."""
    rows = D['talent_rows']['SHAMAN']; tree = rows['Elemental Weapons']['tree']
    names = [n for n in FILLER_ORDER if n in rows and rows[n]['tree'] == tree]
    names += sorted((n for n, t in rows.items() if t['tree'] == tree and n not in names), key=lambda n: (rows[n]['tier'], n))
    cap = {n: (ew if n == 'Elemental Weapons' else rows[n]['max']) for n in names}
    b, left = {}, max(0, L - 9)
    while left > 0:
        for n in names:
            if b.get(n, 0) >= cap[n]: continue
            t = dict(b); t[n] = t.get(n, 0) + 1
            if B.build_ok(D, 'SHAMAN', t, L): b = t; left -= 1; break
        else:
            break
    if b.get('Elemental Weapons', 0) != ew:
        raise ValueError('level %d cannot hold Elemental Weapons %d' % (L, ew))
    return b

def crossovers(rows, a, b, tie_pct=None):
    """Speeds where imbue a and imbue b swap places, each side clear of the tie margin: (last speed where one led,
    first speed where the other leads). Speeds where they sit within the margin are a tie, not a swap."""
    tie = (B.PH['tie_pct'] if tie_pct is None else tie_pct) / 100.0
    def side(sp):
        x, y = rows[sp].get(a), rows[sp].get(b)
        if x is None or y is None: return None
        if x < y * (1 - tie): return 1
        if y < x * (1 - tie): return -1
        return 0
    out, last = [], None
    for sp in sorted(rows):
        sd = side(sp)
        if not sd: continue
        if last and sd != last[1]: out.append((last[0], sp))
        last = (sp, sd)
    return out

CLAIMS = [
    ('Icy Veins Forever', 'Rockbiter before level 30, Windfury from 30', 'rb_until_30_then_wf'),
    ('Method Forever', 'Rockbiter with a two-hander or with a one-hander and shield (through 30)', 'rb_any_weapon'),
    ('Mobalytics Forever', 'Rockbiter with a two-hander, Flametongue with a one-hander and shield', 'rb_2h_ft_1h'),
    ('Classic player tests', 'Rockbiter beats Windfury at weapon speed 2.9 and above', 'rb_beats_wf_29'),
    ('Classic player tests', 'Frostbrand beats Flametongue at weapon speed 2.7 and below', 'fb_beats_ft_27'),
    ('Classic player tests', "Flametongue's damage is about the same at every weapon speed", 'ft_flat'),
    ('Classic player tests', 'Windfury overkills on slow two-handers while leveling', 'wf_overkill_slow'),
]

def cmd_sweep(a, say=print):
    D = B.load(a.wowsims, a.learn)
    over = {k: v for k, v in (('iterations', a.iterations), ('pulls', a.pulls)) if v}
    levels = a.levels or SWEEP['levels']
    args = []
    for L in levels:
        for style in SWEEP['styles']:
            for ew in ((False, True) if L >= 20 else (False,)):
                for e in SWEEP['enemies']:
                    for sp in SWEEP['speeds']:
                        for n in imbues_at(D, L):
                            for g in sweep_gears(L):
                                args.append((a.wowsims, a.learn, L, style, ew, e, sp, n, g, a.seed, over))
    path = sweep_path(a.out)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    res = load_sweep(path) if os.path.exists(path) else {}
    if res and not a.resume:
        raise SystemExit('%s already holds sweep results: add --resume to go on from them, or use another --out folder' % path)
    args = [x for x in args if x[2:9] not in res]
    say('D-029 imbue sweep: %d scores to run (%d saved), %d workers' % (len(args), len(res), a.workers))
    t0 = time.time()
    chunk = max(1, a.workers) * 24
    # one pool for the whole sweep: each worker loads the WoWSims data once (about 13 s), not once a chunk
    ex = ProcessPoolExecutor(max_workers=a.workers) if a.workers > 1 else None
    try:
        for i in range(0, len(args), chunk):
            LS.wait_if_paused(a.out, say)
            part = args[i:i + chunk]
            got = list(ex.map(sweep_cell, part, chunksize=4)) if ex else [sweep_cell(x) for x in part]
            for k, r in got: res[k] = r
            LS.save_json(path, {'|'.join(str(x) for x in k): v for k, v in res.items()})
    finally:
        if ex: ex.shutdown()
    say('sweep done in %.1f s; saved %s' % (time.time() - t0, path))
    for line in sweep_report(res): say(line)
    for line in wf_rb_by_strength(res): say(line)
    say('guide claims (D-029 point 1):')
    for src, claim, v, nums in claims_by_gear(res, D=D):
        say('  %s: %s -> %s' % (src, claim, v))
        for n_ in nums[:12]: say('      ' + n_)
    return 0

def sweep_path(out): return os.path.join(out, 'model_' + B.MODEL_VERSION, 'sweep_imbues.json')

def load_sweep(path):
    out = {}
    for k, v in json.load(open(path)).items():
        L, st, ew, e, sp, n, g = k.split('|')
        out[(int(L), st, ew == 'True', int(e), float(sp), n, g)] = v
    return out

def sweep_table(res, L, style, ew, enemies, gear='typical'):
    rows = {}
    for (l, s, e_, n_, sp, name, g), r in res.items():
        if (l, s, e_, n_, g) == (L, style, ew, enemies, gear): rows.setdefault(sp, {})[name] = r['per_mob']
    return rows

SHORT = {'Rockbiter Weapon': 'Rockbiter', 'Flametongue Weapon': 'Flametongue', 'Frostbrand Weapon': 'Frostbrand', 'Windfury Weapon': 'Windfury'}

def sweep_report(res):
    out = []
    keys = sorted({k[:4] + (k[6],) for k in res})
    for L, style, ew, enemies, g in keys:
        rows = sweep_table(res, L, style, ew, enemies, g)
        names = sorted({n for v in rows.values() for n in v})
        tie = B.PH['tie_pct'] / 100.0
        def lead(v):
            o = sorted(v, key=v.get)
            return o[0] if len(o) < 2 or v[o[0]] < v[o[1]] * (1 - tie) else None
        best = {sp: lead(v) for sp, v in rows.items()}
        runs, prev = [], 'start'
        for sp in sorted(best):
            if best[sp] != prev: runs.append([sp, sp, best[sp]]); prev = best[sp]
            else: runs[-1][1] = sp
        txt = ', '.join('%s %.1f-%.1f' % (SHORT[n] if n else 'tie', a_, b_) for a_, b_, n in runs)
        out.append('level %d, %s, %s, %d enem%s%s: fastest %s' % (L, 'one-hander and shield' if style == '1h_shield' else 'two-hander',
                   'Elemental Weapons %d' % ew_rank(L) if ew else 'no Elemental Weapons', enemies, 'y' if enemies == 1 else 'ies',
                   '' if g == 'typical' else ', +%s Strength a level from gear' % g.partition('+str')[2], txt))
        for i, a_ in enumerate(names):
            for b_ in names[i + 1:]:
                for x, y in crossovers(rows, a_, b_):
                    out.append('    %s and %s swap between %.1f and %.1f s' % (SHORT[a_], SHORT[b_], x, y))
    return out

def wf_rb_by_strength(res):
    """d030 point 2: Windfury against Rockbiter on a two-hander of 3.3 s and slower, Elemental Weapons 3, one enemy,
    at each gear Strength: seconds a mob and which is faster (a tie within tie_pct)."""
    tie = B.PH['tie_pct'] / 100.0
    out = ['Windfury against Rockbiter by Strength from gear (two-hander 3.3 s and slower, Elemental Weapons 3, one enemy):']
    for L in sorted({k[0] for k in res if k[0] >= SWEEP['gear_str_from']}):
        cells = []
        for g in sweep_gears(L):
            w_ = [r['per_mob'] for (l, s, ew, e, sp, n, g_), r in res.items() if (l, s, ew, e, g_, n) == (L, '2h', True, 1, g, 'Windfury Weapon') and sp >= 3.3]
            r_ = [r['per_mob'] for (l, s, ew, e, sp, n, g_), r in res.items() if (l, s, ew, e, g_, n) == (L, '2h', True, 1, g, 'Rockbiter Weapon') and sp >= 3.3]
            if not w_ or not r_: continue
            wm, rm = sum(w_) / len(w_), sum(r_) / len(r_)
            who = 'Windfury' if wm < rm * (1 - tie) else ('Rockbiter' if rm < wm * (1 - tie) else 'tie')
            cells.append('%s: Windfury %.1f, Rockbiter %.1f s a mob (%s)' % ('no gear Strength' if g == 'typical' else '+%s Strength a level' % g.partition('+str')[2], wm, rm, who))
        if cells: out.append('  level %d: %s' % (L, '; '.join(cells)))
    return out

def claim_verdicts(res, tie_pct=None, D=None, gear='typical'):
    """[(source, claim, verdict, numbers)] for the D-029 imbue claims. Each claim is checked case by case over the
    sweep (level, weapon, Elemental Weapons on when it can be held, pull size, weapon speed): 'agrees' when every case
    fits, 'disagrees' when none does, else 'depends' with the count. A tie (within tie_pct) fits either side."""
    tie = (B.PH['tie_pct'] if tie_pct is None else tie_pct) / 100.0
    def pm(L, st, e, sp, n):
        r = res.get((L, st, L >= 20, e, sp, n, gear if L >= SWEEP['gear_str_from'] else 'typical'))
        return r['per_mob'] if r else None
    def best_of(L, st, e, sp):
        v = {n: pm(L, st, e, sp, n) for n in SHORT}
        v = {n: x for n, x in v.items() if x is not None}
        if not v: return None, v
        m = min(v.values())
        return {n for n, x in v.items() if x <= m * (1 + tie)}, v
    lv = sorted({k[0] for k in res}); sp_all = sorted({k[4] for k in res})
    styles = sorted({k[1] for k in res}); pulls = sorted({k[3] for k in res})
    out = []
    for src, claim, key in CLAIMS:
        fit, nums = [], []
        for L in lv:
            n_fit = n_all = 0; extra = ''
            for st in styles:
                for e in pulls:
                    sw = sweep_table(res, L, st, L >= 20, e)
                    for sp in sp_all:
                        top, v = best_of(L, st, e, sp)
                        if top is None: continue
                        rb, ft = v.get('Rockbiter Weapon'), v.get('Flametongue Weapon')
                        fb, wf = v.get('Frostbrand Weapon'), v.get('Windfury Weapon')
                        ok = None
                        if key == 'rb_until_30_then_wf':
                            ok = ('Rockbiter Weapon' in top) if L < 30 else ('Windfury Weapon' in top)
                        elif key == 'rb_any_weapon' and L <= 30:
                            ok = 'Rockbiter Weapon' in top
                        elif key == 'rb_2h_ft_1h' and L <= 30:
                            ok = ('Rockbiter Weapon' in top) if st == '2h' else ('Flametongue Weapon' in top)
                        elif key == 'rb_beats_wf_29' and rb is not None and wf is not None:
                            ok = (rb <= wf * (1 + tie)) if sp >= 2.9 else (wf <= rb * (1 + tie))
                        elif key == 'fb_beats_ft_27' and fb is not None and ft is not None:
                            ok = (fb <= ft * (1 + tie)) if sp <= 2.7 else (ft <= fb * (1 + tie))
                        if ok is None: continue
                        n_all += 1; n_fit += bool(ok)
                    if key == 'ft_flat' and st == '2h' and e == pulls[0] and D is not None:
                        # by WoWSims's formula (weapon_imbues.go): a hit adds perSwing x speed / 100, and hits come
                        # once per swing, so the damage a second is perSwing / 100 at every speed
                        x = imbue_rows(D, 'Flametongue Weapon', L)
                        proc = D['rows'].get(x[1][0]) if x and x[1] else None
                        if proc and B.eff(proc, 'E_DUMMY'):
                            per = LS.eff_value(B.eff(proc, 'E_DUMMY'), L)
                            a_s = [per * sp / 100.0 / sp for sp in sp_all]
                            spread = (max(a_s) - min(a_s)) / max(min(a_s), 1e-9)
                            n_all += 1; n_fit += spread <= 0.10
                            extra += ' %.1f fire damage a second at every speed 1.5-3.8 (rank %s, per swing %.0f);' % (a_s[0], x[0].get('name', ''), per)
                    if key == 'wf_overkill_slow' and st == '2h' and L >= 30:
                        slow = [sp for sp in sp_all if sp >= 3.3]
                        w_ = [res.get((L, st, True, e, sp, 'Windfury Weapon', gear)) for sp in slow]
                        r_ = [res.get((L, st, True, e, sp, 'Rockbiter Weapon', gear)) for sp in slow]
                        pairs = [(x, y) for x, y in zip(w_, r_) if x and y]
                        if pairs:
                            wk = sum(x['kill'] for x, _ in pairs) / len(pairs); rk = sum(y['kill'] for _, y in pairs) / len(pairs)
                            # overkill: Windfury's extra damage does not shorten the kill
                            n_all += 1; n_fit += wk >= rk * (1 - tie)
                            extra += ' %d enem.: kill %.1f s Windfury, %.1f s Rockbiter;' % (e, wk, rk)
                    if key in ('rb_beats_wf_29', 'fb_beats_ft_27'):
                        a_, b_ = ('Rockbiter Weapon', 'Windfury Weapon') if key == 'rb_beats_wf_29' else ('Frostbrand Weapon', 'Flametongue Weapon')
                        cx = crossovers(sw, a_, b_)
                        if cx: extra += ' %s %d enem.: swap %s;' % (st, e, ', '.join('%.1f-%.1f' % c for c in cx))
            if n_all:
                fit.append((n_fit, n_all))
                nums.append('level %d: %d of %d cases fit.%s' % (L, n_fit, n_all, extra))
        got = sum(x for x, _ in fit); alln = sum(y for _, y in fit)
        if not alln: v = 'not tested (no level in the sweep reaches it)'
        elif got == alln: v = 'agrees'
        elif got == 0: v = 'disagrees'
        else: v = 'depends (%d of %d cases fit)' % (got, alln)
        out.append((src, claim, v, nums))
    return out

def claims_by_gear(res, tie_pct=None, D=None):
    """d030: each claim judged at every gear Strength in the sweep. One verdict when they all agree, else
    'depends on gear' with the verdict at each Strength (Windfury grows with attack power, Rockbiter does not)."""
    gears = sorted({k[6] for k in res}, key=lambda g: (g != 'typical', int(g.partition('+str')[2] or 0)))
    per = [claim_verdicts(res, tie_pct, D, g) for g in gears]
    out = []
    for i, (src, claim, v, nums) in enumerate(per[0]):
        vs = [p[i][2] for p in per]
        if len(set(vs)) == 1:
            out.append((src, claim, v, nums)); continue
        lab = lambda g: 'no gear Strength' if g == 'typical' else '+%s Strength a level' % g.partition('+str')[2]
        out.append((src, claim, 'depends on gear (%s)' % '; '.join('%s: %s' % (lab(g), x) for g, x in zip(gears, vs)), nums))
    return out

# ------------------------------------------------------------------------------------------- D-029 point 2
# Stated thresholds from the guides (read 2026-12-20; Method and Warcraft Tavern, WoW Forever; our own words).
# Each is tested at its stated value +/-1 level where the model has both sides; the rest wait for their band.
THRESHOLDS = [
    ('MAGE', 'Warcraft Tavern', 'Fireball until level 4, then Frostbolt', 4, ('fireball', 'frostbolt')),
    ('PRIEST', 'Method', 'Mind Blast over Smite from level 10', 10, ('smite_pain', 'mind_blast')),
    ('DRUID', 'Warcraft Tavern', 'Wrath until level 10, then (Method) Bear Form', 10, ('wrath', 'bear')),
    ('HUNTER', 'Method', 'Raptor Strike loses its value after level 10 (the pet holds the enemy)', 10, ('auto', 'pet_auto')),
    ('WARLOCK', 'Method', 'the Voidwalker holds the enemy from level 10', 10, ('dots_wand', 'vw_dots_wand')),
    ('SHAMAN', 'Method', 'Rockbiter through level 30', None, None),
    ('PALADIN', 'Warcraft Tavern', 'Seal of Righteousness below 20, Seal of Command after (a tier 3 talent: band 3)', None, None),
    ('WARLOCK', 'Warcraft Tavern', 'wand and damage over time until 29, drain-tanking from 30 (band 3-4)', None, None),
    ('MAGE', 'Method', 'Wand Specialization at levels 12-13 (talent search, band 2)', None, None),
    ('HUNTER', 'Method', 'Arcane Shot is worth it in fights of 12 s or more', None, None),
    ('ROGUE', 'Warcraft Tavern', 'Eviscerate at 3 to 5 combo points', None, None),
]

def cmd_thresholds(a, say=print):
    D = B.load(a.wowsims, a.learn)
    P = dict(B.PH, iterations=a.iterations or 6, pulls=a.pulls or 10)
    rows = []
    t0 = time.time()
    for cls, g, claim, lv, pair in THRESHOLDS:
        LS.wait_if_paused(a.out, say)
        if not lv:
            rows.append((cls, g, claim, 'waits for its band, or is tested by the talent search / D-029 sweep', [])); continue
        nums, side = [], []
        for L in (lv - 1, lv, lv + 1):
            ways = {w[0]: w for w in (B.WAYS[B.band_of(L)][cls] if L <= 19 else [])}
            if pair[0] not in ways or pair[1] not in ways:
                nums.append('L%d: %s not a way at this level' % (L, pair[1] if pair[1] not in ways else pair[0])); continue
            need = [n for n in B.WAY_SPELLS.get(pair[1], ()) if n not in B.WAY_SPELLS.get(pair[0], ())]
            if need and not any(B.rank(D, cls, n, L) for n in need):
                nums.append('L%d: %s not learned yet, so both ways play the same' % (L, ', '.join(need))); continue
            s = {}
            for key in pair:
                vals = [score_way(D, cls, L, ways[key], gr, e, None, P, a.seed)['per_mob'] for gr in B.GEAR for e in (1, 3)]
                s[key] = vals
            wins = sum(1 for x, y in zip(s[pair[1]], s[pair[0]]) if x < y)
            side.append((L, wins, len(s[pair[1]])))
            nums.append('L%d: %s faster in %d of %d gear x pull cases (%.1f vs %.1f s/mob, typical gear, one enemy)'
                        % (L, pair[1], wins, len(s[pair[1]]), s[pair[1]][2], s[pair[0]][2]))
        # the claim holds if the switch is right at the stated level: before it the first way, from it the second
        ok = [w == n if L >= lv else w == 0 for L, w, n in side]
        v = 'agrees' if ok and all(ok) else ('disagrees' if ok and not any(ok) else ('depends' if ok else 'not testable'))
        rows.append((cls, g, claim, v, nums))
    for cls, g, claim, v, nums in rows:
        say('%s (%s): %s -> %s' % (cls, g, claim, v))
        for n in nums: say('    ' + n)
    say('thresholds done in %.1f s' % (time.time() - t0))
    return rows

# ------------------------------------------------------------------------------------------- report and estimate
def cmd_report(a, say=print):
    """The band 2 guide comparison and the talents the model cannot score, from saved search results."""
    D = B.load(a.wowsims, a.learn)
    rows = compare_guides(a.out, D)
    say('band 2 talent orders against the guides (agree / disagree / model gap / no ranking):')
    for cls, tree, sit, g, order, sim, v, why in rows:
        say('  %s tree %d, %s enem%s: %s. %s: %s; sim: %s. %s' % (cls, tree, sit, 'y' if sit == '1' else 'ies', v, g,
            ', '.join(order), ', '.join(sim[:10]), why))
    say('every search (best build at 19, its way of playing, seconds a mob; robust = best at every gear x travel x pull point):')
    for cls in B.CLASSES:
        for tree in (1, 2, 3):
            for sit in SEARCH_SITS:
                p = search_path(a.out, cls, tree, sit)
                if not os.path.exists(p): continue
                st = json.load(open(p))
                if st.get('level') != B.BANDS[2][1]: say('  %s tree %d, %s: not finished (level %d)' % (cls, tree, sit, st.get('level'))); continue
                b, sc, wk, path_ = st['beam'][0]
                rob = st.get('rescore', {}).get('robust')
                fl = filler(D, cls, b, tree_P(cls, tree))
                say('  %s tree %d, %s enem%s: %s; %s, %.1f s/mob; %s%s%s' % (cls, tree, sit, 'y' if sit == '1' else 'ies',
                    ' > '.join(path_), wk, sc,
                    'robust' if rob else ('not robust' if rob is False else 'not rescored'),
                    '; no modelled effect: ' + ', '.join(fl) if fl else '', '; ' + search_tied(st) if search_tied(st) else ''))
    mv = [n for c in B.CLASSES for n, t in D['talent_rows'].get(c, {}).items() if t['tier'] <= 2 and
          (Fx(D, c, {n: 1}, B.PH).speed_pct or (n in B.MOVE_TALENTS and n != 'Improved Sprint'))]
    say('movement talents open in 10-19 (tiers 1-2): %s' % (', '.join(mv) or
        'none: Pursuit of Justice is tier 3 and Improved Ghost Wolf tier 4 (open from 20); Improved Sprint (tier 2) '
        'only removes slows, which the mobs never cast in the model; Feral Swiftness needs Cat Form (level 20)'))
    return 0

def cmd_estimate(a, say=print):
    """Times real builds of every class at the overnight settings, one enemy and three (fights where every build dies
    run to the 120 s cap, so they cost more), and scales by the exact number of builds the search scores."""
    D = B.load(a.wowsims, a.learn)
    P = dict(B.PH, iterations=SEARCH['iterations'], pulls=SEARCH['pulls'])
    w = max(1, a.workers); pc = 2.5
    total_s = resc_s = 0.0
    for c in B.CLASSES:
        for sit, e in SEARCH_SITS.items():
            t0 = time.time(); n = 0
            for L in (12, 16, 19):
                b = {}
                tr = 1 + (L % 3)
                while sum(b.values()) < L - 9:
                    nb = expand(D, c, tr, b, L)
                    if not nb: break
                    b = nb[0]
                build_score(D, c, L, b, e, P, None, 1); n += 1
            per = (time.time() - t0) / n
            cands = count_candidates(D, [c])
            total_s += per * cands
            sizes = 1 if sit == '1' else len(B.MULTI)
            resc_s += per * 3 * SEARCH['top'] * len(B.GEAR) * len(B.TRAVEL) * sizes * SEARCH['rescore_iterations'] / SEARCH['iterations']
    say('search: %d builds a situation; about %.1f h here on %d workers, %.1f h on a Windows PC at low priority (x%.1f, D-017)'
        % (count_candidates(D), total_s / w / 3600, w, pc * total_s / w / 3600, pc))
    say('rescore of the finalists (top %d, %d gear x %d travel x pull sizes, %d iterations): about %.1f h on the PC'
        % (SEARCH['top'], len(B.GEAR), len(B.TRAVEL), SEARCH['rescore_iterations'], pc * resc_s / w / 3600))
    n_sw = sweep_size(D)
    t0 = time.time()
    # one cell at every sweep level, both pull sizes and both weapons (long one-enemy fights at 60 cost the most;
    # timing only the three-enemy case at a few levels came out about 4x low against a real sweep)
    cells = [(L, st, e) for L in SWEEP['levels'] for e in SWEEP['enemies'] for st in SWEEP['styles']]
    for L, st, e in cells:
        sweep_cell((a.wowsims, a.learn, L, st, L >= 20, e, 2.7, imbues_at(D, L)[-1], 'typical', 1, {}))
    per_sw = (time.time() - t0) / len(cells)
    say('D-029 imbue sweep: %d scores (%d iterations of %d pulls): about %.1f h on the PC' % (
        n_sw, SWEEP['iterations'], SWEEP['pulls'], pc * n_sw * per_sw / w / 3600))
    say('(each worker first loads the WoWSims data once, about 13 s here)')
    return 0

def count_candidates(D, classes=None):
    """How many builds the search scores (one situation): expand the beam level by level without scoring, keeping the
    first `beam` builds (the count does not depend on which builds are kept, only on how many)."""
    total = 0
    for c in classes or B.CLASSES:
        for tree in (1, 2, 3):
            beam = [{}]
            for L in range(10, 20):
                cand, seen = [], set()
                for b in beam:
                    for nb in expand(D, c, tree, b, L):
                        kk = build_key(nb)
                        if kk not in seen: seen.add(kk); cand.append(nb)
                if not cand: cand = beam
                total += len(cand)
                beam = sorted(cand, key=build_key)[:SEARCH['beam']]
    return total

def sweep_size(D, levels=None):
    n = 0
    for L in levels or SWEEP['levels']:
        n += len(SWEEP['styles']) * (2 if L >= 20 else 1) * len(SWEEP['enemies']) * len(SWEEP['speeds']) * len(imbues_at(D, L)) * len(sweep_gears(L))
    return n
