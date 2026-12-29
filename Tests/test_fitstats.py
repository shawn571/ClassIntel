"""D-033: tools/levelsim/fit_stats.py reads a SavedVariables file and checks the health and mana formulas.
Synthetic data only (the user's fitted cases as numbers; no names)."""
import os, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools', 'levelsim'))
import fit_stats as FS  # noqa: E402

fails = 0
def check(name, ok, got=None):
    global fails
    print(('ok   ' if ok else 'FAIL ') + name + ('' if ok else '  got: %r' % (got,)))
    if not ok: fails += 1

LS = """class,race,level,str,agi,sta,int,spi,basehp,basemana,hp_mult,mana_mult,spi_mult,classic_combo,source
WARRIOR,Tauren,13,42,24,37,16,26,118,0,1.05,1.0,1.0,yes,t
WARRIOR,Human,13,37,29,35,21,24,118,0,1.0,1.0,1.1,yes,t
PALADIN,Human,60,1,1,1,1,1,1381,1512,1.0,1.0,1.1,yes,t
"""
DB = r'''
ClassIntelCheckDB = {
	["version"] = 1,
	["stats"] = {
		["WARRIOR:Tauren:13:spec Protection:cfg1:form1:gearworn"] = {
			["class"] = "WARRIOR", ["race"] = "Tauren", ["level"] = 13, ["maxHealth"] = 586, ["maxMana"] = 0,
			["stats"] = { ["sta"] = { ["base"] = 48, ["stat"] = 48, }, ["int"] = { ["stat"] = 16, }, },
		},
		["WARRIOR:Human:13:spec Protection:cfg1:form1:gearnone"] = {
			["class"] = "WARRIOR", ["race"] = "Human", ["level"] = 13, ["maxHealth"] = 723,
			["stats"] = { ["sta"] = { ["stat"] = 39, }, }, ["gear"] = { ["noGear"] = true, },
			["buffs"] = { ["list"] = { { ["name"] = "Might of Stormwind", ["world"] = true, }, { ["name"] = "Power Word: Fortitude", ["id"] = 1243, }, }, },
		},
		["PALADIN:Scourge:60:spec Retribution:cfg9:form2:gearworn"] = {
			["class"] = "PALADIN", ["race"] = "Scourge", ["level"] = 60, ["maxHealth"] = 6546, ["maxMana"] = 2732,
			["stats"] = { ["sta"] = { ["stat"] = 363, }, ["int"] = { ["stat"] = 100, }, }, -- a comment
		},
		["PALADIN:Scourge:60:x:secret"] = { ["statsSecret"] = true, ["class"] = "PALADIN", ["level"] = 60, },
		["PALADIN:Scourge:60:x:old"] = { ["class"] = "PALADIN", ["race"] = "Scourge", ["level"] = 60, ["maxHealth"] = "secret",
			["stats"] = { ["sta"] = { ["stat"] = "secret", }, }, },
	},
	["note"] = "a \"quoted\" -- not a comment",
	["neg"] = -2.5,
}
'''
d = tempfile.mkdtemp()
open(os.path.join(d, 'ls.csv'), 'w').write(LS)
open(os.path.join(d, 'db.lua'), 'w').write(DB)
sv = FS.read_saved(os.path.join(d, 'db.lua'))['ClassIntelCheckDB']
check('reads strings with escaped quotes, and a -- inside a string is not a comment', sv['note'] == 'a "quoted" -- not a comment', sv['note'])
check('reads negative and decimal numbers', sv['neg'] == -2.5)
rows = {r['key']: r for r in FS.fit(sv, FS.base_rows(os.path.join(d, 'ls.csv')))}
t = rows['WARRIOR:Tauren:13:spec Protection:cfg1:form1:gearworn']
check('Tauren Warrior 13, Stamina 48: model 586 (race share 1.05), 15 per Stamina', round(t['hp_model']) == 586 and abs(t['hp_per_sta'] - 15) < 0.05, t)
h = rows['WARRIOR:Human:13:spec Protection:cfg1:form1:gearnone']
check('Might of Stormwind\'s +300 is stripped; no gear is seen', round(h['hp_model']) == 723 and h['flat'] == 300 and h['noGear'], h)
p = rows['PALADIN:Scourge:60:spec Retribution:cfg9:form2:gearworn']
check('an Undead Paladin borrows the class row for basehp and basemana, race share 1.0', p['borrowed'] == 'human' and round(p['hp_model']) == 6546, p)
check('mana: 15 per Intellect above 20 fits 2732 at Int 100', round(p['mana_model']) == 2732 and abs(p['mana_per_int'] - 15) < 0.01, p)
check('a record marked statsSecret is left out', 'PALADIN:Scourge:60:x:secret' not in rows)
o = rows.get('PALADIN:Scourge:60:x:old')
check('a record whose values are "secret" gives no fit, and no error', o is not None and 'hp_model' not in o, o)
out = []
FS.main([os.path.join(d, 'db.lua'), '--levelstats', os.path.join(d, 'ls.csv')], say=out.append)
check('the command prints one line per record and the model line', len(out) == 1 + len(rows), out)
check('no line names a character', not any('Name' in l for l in out))
print('all fit_stats checks pass' if not fails else '%d FAILED' % fails)
sys.exit(1 if fails else 0)
