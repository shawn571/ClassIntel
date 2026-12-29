ClassIntelCheck 0.3.2-m3 (ClassIntel test package M3 part 2; E-18 knows the Warrior talents too)

A passive, read-only check. It never casts, targets, buys or clicks anything, and saves no character name,
GUID, realm or account: only class, race (English file name and race ID), level, spell and talent IDs, stats,
target mob level / classification / health, and what each game call returned.
Install: copy the ClassIntelCheck folder into _forever_\Interface\AddOns\. Then type /reload (a first install too).
On the 1.60.2 PTR: the folder is _classic_beta_\Interface\AddOns\, and the file to send is under _classic_beta_\WTF\ (it exists after the first login there).
It runs 5 seconds after login, after a level up, after a talent change, when a trainer window opens (and again when it changes while open), and on /cicheck.
It also saves a stats record per class, race, level and shapeshift form, and one record per kind of mob you target.
The file to send: WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua (after /reload or logout).
Keep it installed: later test packages add checks (D-007).
