ClassIntelCheck 0.2.0-m2 (ClassIntel test package M2; the probe is unchanged since 0.1.3-m1)

A passive, read-only check. It never casts, targets, buys or clicks anything, and saves no character name,
GUID, realm or account: only class, level, spell and talent IDs and what each game call returned.
Install: copy the ClassIntelCheck folder into _forever_\Interface\AddOns\. Then type /reload (a first install too).
It runs 5 seconds after login, after a level up, after a talent change, when a trainer window opens (and again when it changes while open), and on /cicheck.
The file to send: WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua (after /reload or logout).
Remove the folder when the test is done.
