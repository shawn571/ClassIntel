# D-037 report: weapon master window, spells due never hidden (0.3.23-m3)

PR #4 (branch `claude/eloquent-pasteur-ijq1le`). 0.3.23-m3 includes 0.3.22-m3 (D-036).

## Fixes
1. **Only a class trainer's window replaces the saved list.** A window counts when at least one of its rows is a spell of your class (by spell ID or name, from Data/Learn.lua). A weapon master's (Daggers, Staves) or any other trainer's is ignored. A list already saved from a weapon master (as in your file) counts as no visit.
2. **"Nothing to learn" never shows while a spell is due.** ClassIntel's spell list gives every spell due at your level that you don't know: the highest rank up to your level, not a talent spell, and for your race. These rows appear before any trainer visit, with "From ClassIntel's spell list. Visit your class trainer once to check it…". They also appear after a visit if the trainer didn't list them; the trainer's own row always wins. Their tooltip says where they come from, with the source label sim.
3. **Race spells** come from WoWSims Forever's Priest race table, imported into Learn.lua (label sim):
   - Dwarf: Desperate Prayer, Chastise
   - Night Elf: Starshards, Elune's Grace
   - Troll: Hex of Weakness, Shadowguard
   - Undead: Touch of Weakness, Dark Sacrifice

   No other class has race spells in WoWSims.

## Your Priest's case (test)
A Dwarf Priest 12 missing the 7 spells you named gets exactly these 7: Fade, Lesser Heal (rank 3), Resurrection, Desperate Prayer, Inner Fire, Power Word: Fortitude (rank 2) and Power Word: Shield (rank 2). Home says "7 new spells waiting at your trainer". A Troll Priest gets no Desperate Prayer.

## Audit
- The ideal-rotation note (Ideal.lua) reads the saved trainer list by spell name only, so a weapon master's rows can't change it.
- No other code reads the saved list.

## Checks
- Lua 5.1 and 5.3: 437 passed. The 5 new tests fail on 0.3.22-m3's code.
- The tests written before D-037 now turn the spells-due part off, because their test character knows only a few spells. Their assertions are unchanged.
- Python: import, build, fightlen and levelsim pass. The D-036 run of every suite also passed; only Learn.lua (the race table) and add-on Lua changed since.

## Test steps (live; the PTR is the same in `_classic_beta_`)
Update your local copy:
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull
```
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the Dwarf Priest, before visiting any trainer, type `/classintel` and open My kit. The Trainer section should list the spells you haven't learned yet under "Ready now", with the note to visit your trainer. Home should say "N new spells waiting at your trainer".
3. Visit a weapon master and open its window, then close it. The My kit list should not change.
4. Visit the Priest class trainer, tick Available and Unavailable, wait 2 seconds and close it. Ready now should match what the trainer offers, and Coming soon should show the next spells.
5. Buy one spell, and check that it leaves Ready now.
6. Play a few fights, log out, and send `ClassIntelCheck.lua` and `ClassIntel.lua` (per character: `WTF\Account\<account>\<realm>\<character>\SavedVariables\`). Expect `leveling.byClass.PRIEST.recent` with your fights and no `leveling.errors`.

Reply to send:
> 0.3.23-m3 installed, /reload done. Before trainer: <list ok / problems>. Weapon master: <list unchanged / replaced>. After class trainer: <ok / problems>. Bought spell left Ready now: <yes / no>. Files attached. Errors: <none / text>.

## Package block
- **Version:** 0.3.23-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\` and `_classic_beta_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.21-m3 (sha256 `4c253920…`), the version now running, then `/reload`
- **File:** `ClassIntel_M3_v0.3.23-m3.zip`, sha256 `86ae00e5f7a9ed01b4bfbe1ab9b14e408533bacd8607e6919ebd42a326201f98`
