ClassIntelCheck 0.2.1-m2 (ClassIntel test package M2; new check E-16: talent groups)

A passive, read-only check. It never casts, targets, buys or clicks anything, and saves no character name,
GUID, realm or account: only class, level, spell and talent IDs and what each game call returned.
Install: copy the ClassIntelCheck folder into _forever_\Interface\AddOns\. Then type /reload (a first install too).
It runs 5 seconds after login, after a level up, after a talent change, when a trainer window opens (and again when it changes while open), and on /cicheck.
The file to send: WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua (after /reload or logout).
Keep it installed: later test packages add checks (D-007).
