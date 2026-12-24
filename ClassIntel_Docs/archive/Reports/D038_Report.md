# D-038 report: Forever-page race and quest spells, trainer list wins, real row sources (0.3.24-m3)

PR #4 (branch `claude/eloquent-pasteur-ijq1le`). 0.3.24-m3 includes 0.3.22 and 0.3.23.

## Source
The nine WoW Forever ability pages on warcraft.wiki.gg (`<Class>_abilities_(Forever)`, read 2026-12-24) are now the source for which races get a spell and how it is learned.
- Our own list of names, levels and sources (no page text) is `tools/data/forever_abilities.txt`. `tools/import_learn.py` turns it into `races`, `how`, `howRace` and `from` in `Data/Learn.lua`. Label guide.
- The pages give no spell IDs (their database view has none either), so IDs and rank levels stay WoWSims'. Label sim.
- Only the Priest and Paladin pages have race-only spells. The others are limited by faction at most, and faction doesn't limit what you can learn.

## Fixes
1. **Race spells (Priest):**
   - Gnome: Confounding Flash, Contingency Plan.
   - Human: Divine Grace, Feedback.
   - Dwarf: Desperate Prayer.
   - Night Elf: Starshards, Elune's Grace.
   - Troll: Hex of Weakness, Shadowguard.
   - Undead: Touch of Weakness, Dark Sacrifice.
   - WoWSims' table missed the Gnome and Human ones, and listed Chastise for Dwarves, which the Forever page doesn't have.
   - Paladin: Undead learn Holy Light and Redemption by quest, and only they get Summon Forsaken Charger.
2. **Quest, book and other spells** go under their own heading in My kit's Trainer section ("From a quest", "From a book", "Not from your trainer"), never under Ready now, labelled guide. All 11 Priest race spells are quest spells. Starshards is "other", because the page names "Returning Home" without saying what kind of source it is.
3. **Other game versions:** 18 spells with IDs from 40,000 to 999,999 (Season of Discovery and later) that neither the Forever pages nor the talent trees list are gone from Learn.lua:
   - Paladin: Enhanced Blessings, Exorcist, Hammer of the Righteous.
   - Rogue: Atrophic, Numbing and Sebacious Poison, Redirect.
   - Druid: Deeper Wilds.
   - Mage: Expanded Intellect.
   - Warlock: Explorer Imp, Portal of Summoning, Warlock Pet Scaling.
   - Hunter: Aspect of the Falcon, Aspect of the Viper, Heart of the Lion, Lava Breath.
   - Priest: Increased Fortitude, Shadowfiend.

   Spells the pages list keep their IDs, even in that range (Victory Rush, Frostfire Bolt, Fire Nova), because Forever uses them. A spell the pages don't list is never shown as due.
4. **The class trainer's list wins.** After a class trainer visit, Ready now is exactly what it offers. Before any visit, Ready now comes from the spell list, labelled sim.
5. **Each row's source** is shown: game for the trainer window's rows, sim for spell-list trainer spells, guide for quest and book spells. The label used to be hard-coded to "game".
- **Also:** a spell known from the start (Lesser Heal, Smite) gets its later ranks at the trainer, and Ferocious Bite now starts at 32 (the page) instead of 24.

## Your Priest's case (test)
On a Dwarf Priest 12, after the trainer you saw:
- Ready now: Fade, Lesser Heal, Resurrection, Inner Fire, Power Word: Fortitude, Power Word: Shield.
- From a quest: Desperate Prayer.
- Coming soon: Mind Blast.
- None of Shadowfiend, Confounding Flash, Divine Grace, Feedback or Contingency Plan.

Before the visit it shows the same 6 (labelled sim) and the quest line, and Home says "6 new spells waiting at your trainer". Each other race gets its own quest spell.

## Audit
- The ideal-rotation note (D-019) said "Learn X from your class trainer" for every spell. It now says "Get X from a quest", for example for Warrior Sunder Armor or Druid Bear Form.
- It could also name another race's spell: a Dwarf Shadow Priest could be told to learn Shadowguard, Dark Sacrifice or Starshards. Now it never names a spell the player's race can't have.
- 27 trainer or quest abilities on the pages have no WoWSims spell row, so they can't be listed as due:
  - mounts, and Parry, Dual Wield, Plate Mail and Mail;
  - Rogue Poisons, Pick Lock, Detect Traps and Safe Fall;
  - Mage Study, Polymorph: Pig and Polymorph: Turtle.

  The trainer window still shows them.
- Kit lines for the removed spells (Priest Shadowfiend, Hunter Aspect of the Viper and Aspect of the Falcon) only show if the spell is in your spellbook, so they're harmless. I left them in place.

## Checks
- Lua 5.1 and 5.3: 446 passed. The 7 new trainer tests fail on 0.3.23's code.
- Two D-037 tests now expect the D-038 behaviour (your decision).
- New `Tests/test_learn_wiki.py` checks the pages list and the generated races and how. `import_learn.py --check` matches the pin.
- Of 11 deliberate breaks, 3 slipped through at first (row label, first level, race in the note); each now has its own test.
- Python: import, build, fightlen, levelsim, d030, d034, d035, d036, fitstats, bandsim and band2 all pass.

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
2. On the Dwarf Priest, open My kit. Ready now should show your trainer's 6, with Desperate Prayer under "From a quest". Shadowfiend, Confounding Flash and Divine Grace should be gone, and the source column should say game for the trainer's rows and guide for Desperate Prayer.
3. Hover Desperate Prayer: the tooltip should say you learn it from a quest.
4. Buy one spell at the trainer: it should leave Ready now.
5. Go on with the other 0.3.23 checks (Priest 19, Rogue 19 and Druid 11 `/cicheck`, fights, PTR pages). Then log out and send `ClassIntelCheck.lua`, `ClassIntel.lua` and a screenshot of the Trainer section.

Reply to send:
> 0.3.24-m3 installed, /reload done. Ready now: <list>. From a quest: <list>. Sources: <ok / problems>. Bought spell left: <yes / no>. Errors: <none / text>. Files attached.

## Package block
- **Version:** 0.3.24-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\` and `_classic_beta_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.23-m3 (sha256 `86ae00e5…201f98`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.24-m3.zip`, sha256 `ae66c11fe94486790dbf27053e2226a6b5110bf3dde5367b6708a1aff9d5251b`
