# Changelog

## 0.1.0-m1 (test package M1, 2026-12-18)
- ClassIntelCheck: passive probe of the spellbook, talent, tooltip, weapon and stat calls (Evidence_Plan E-01..E-14).
- ClassIntel: the window (My kit, How to play, Roles, Gear; pages filled from M2), /classintel and /ci, per-character saved data.

## 0.1.1-m1 (2026-12-19)
- ClassIntelCheck: E-07 is n/a at the level cap; E-10 waits for the weapon to load and reads again (GET_ITEM_INFO_RECEIVED), saving which call worked; E-05 is n/a below level 10; E-03 is pass when the client can be asked; E-04 at level 10+ without talents is fail.
- Package: the same files now give the same zip on any machine.
