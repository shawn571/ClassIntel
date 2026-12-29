#!/usr/bin/env python3
"""D-038: the Forever ability pages (tools/data/forever_abilities.txt) drive races and how each spell is learned
in Data/Learn.lua, and another game version's spells are left out. No WoWSims checkout needed."""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import import_learn as il  # noqa: E402

fails = 0


def eq(a, b, what):
    global fails
    if a != b:
        fails += 1; print('FAIL', what, a, '!=', b)
    else:
        print('ok  ', what)


W = il.wiki()
eq(sorted(W), sorted(il.CLASSES), 'the list has all nine classes')
P = W['PRIEST']
eq([e[2] for e in P['Confounding Flash']], ['Gnome'], 'Confounding Flash: Gnome only')
eq([e[2] for e in P['Contingency Plan']], ['Gnome'], 'Contingency Plan: Gnome only')
eq([e[2] for e in P['Divine Grace']], ['Human'], 'Divine Grace: Human only')
eq([e[2] for e in P['Feedback']], ['Human'], 'Feedback: Human only')
eq([(e[1], e[2]) for e in P['Desperate Prayer']], [('quest', 'Dwarf')], 'Desperate Prayer: a Dwarf quest')
eq([(e[1], e[2]) for e in P['Touch of Weakness']], [('quest', 'Scourge')], 'Touch of Weakness: an Undead quest (Scourge)')
eq('Shadowfiend' in P, False, 'Shadowfiend is not on the Forever page')
eq([e[1] for e in W['PALADIN']['Holy Light']], ['start', 'quest'], 'Holy Light: from the start, an Undead quest')
eq(il.other_version(401977), True, 'Shadowfiend 401977: another version\'s range')
eq(il.other_version(1277455), False, 'Confounding Flash 1277455: Forever\'s own range')
eq(il.other_version(13908), False, 'Desperate Prayer 13908: the classic range')

# the generated file says the same (Data/Learn.lua is checked against the pin by test_import / --check)
src = open(os.path.join(ROOT, 'ClassIntel', 'Data', 'Learn.lua'), encoding='utf-8').read()
pri = src[src.index('  PRIEST = {'):src.index('  SHAMAN = {')]
eq('["Shadowfiend"]' in pri, False, 'Learn.lua: no Shadowfiend')
races = dict(re.findall(r'\["([^"]+)"\] = \{ ("[^}]+") \},', pri[pri.index('races = {'):pri.index('how = {')]))
eq(races.get('Confounding Flash'), '"Gnome"', 'Learn.lua races: Confounding Flash Gnome')
eq(races.get('Divine Grace'), '"Human"', 'Learn.lua races: Divine Grace Human')
how = dict(re.findall(r'\["([^"]+)"\] = "(\w+)",', pri[pri.index('how = {'):pri.index('howRace = {')]))
eq(how.get('Desperate Prayer'), 'quest', 'Learn.lua how: Desperate Prayer quest')
eq(how.get('Fade'), 'trainer', 'Learn.lua how: Fade trainer')
print('%d failed' % fails)
sys.exit(1 if fails else 0)
