# M3 part 8 report: Priest (0.3.11-m3)

**Status:** built and tested here. Nothing has been tried in game, and no Priest line is checked against the tooltips yet. Built without waiting for your tests (D-023).

## What's in it
- **My kit** (`Data/Priest.lua`): 59 Priest abilities, each with a role and our own line, plus five terms: Wand, Damage over time, Weakened Soul, Spirit, Shadowform.
  - Labelled sim, from WoWSims' Priest code: Shadow Word: Death, Penance, Devouring Plague, Dark Sacrifice, Shadowguard, Prayer of Mending, Binding Heal and the race spells. The race spells' lines say "Only some races have it".
  - Shadowfiend and Divine Grace are Forever spells no source explains: their line says to hover for the game's text (label game).
- **How to play** (`Data/PriestPlay.lua`):
  - **Shadow:** WoWSims' `dps/defaults.siml`. Steps in sim order: Shadowguard (if you have it), Mind Blast to start, Shadowform, Dark Sacrifice when mana is low, Shadow Word: Pain, Devouring Plague, Mind Blast, Shadow Word: Death, Starshards, Mind Flay.
  - **Discipline and Holy:** the healer test builds (labelled test build). Healing steps in a dungeon (sim): Discipline shields the tank, Renew, Penance, Heal; Holy uses Renew, Prayer of Mending, Flash Heal, Heal, Binding Heal. Alone, both get the guides' pattern: Power Word: Shield, Mind Blast to pull, Shadow Word: Pain, wand; Discipline adds Penance (Tavern).
  - **Every spec:** Inner Fire and Fortitude before you pull (Method), Psychic Scream for a second enemy and the warning that they may bring more (Tavern), heal yourself when low (Tavern), and in a dungeon let the tank pull (Tavern threat guide). Shadow also gets "you can also heal a dungeon" (Method).
  - **Starter (below 10):** Smite, Shadow Word: Pain (from level 4), the wand once you have one, else Smite and melee, Power Word: Shield (6), Lesser Heal.
- **Wands (D-022):** every spec and the starter have the step "Once Shadow Word: Pain is on: finish the enemy with your wand". No guide gives a mana level, so the step says when by the spells only. Wand Specialization is an extra: with it, the wand step moves above Penance (Discipline) and Mind Flay (Shadow), and the note can recommend it to a Discipline Priest only.
- **Fight length (D-021):** the model now judges Shadow Word: Pain and Devouring Plague for the Priest (Smite filler).
  - Shadow Word: Pain doesn't pay at level 10 (the fight is about 14 s), but both guides put it on every quest enemy, so the guides' step stays.
  - Devouring Plague is left out of Questing at level 20 and kept from 30 on.
- **Importer:** knows Binding Heal rank 4 (ID 1240772, named in WoWSims' `names.json`) and spells Shadow Word: Pain and Shadow Word: Death with their colon. The other classes' lists are unchanged (`--check` passes).
- **Probe:** E-18 and E-20 now cover Wand Specialization, Mind Flay, Shadowform and Penance, and the learn levels of Shadow Word: Pain 4, Power Word: Shield 6, Mind Blast 10 and Inner Fire 12.

## Gaps
- Inner Focus sits in a sequence the importer can't read, so it has no step.
- No guide we use says how to heal a dungeon in detail. The Shadow "you can also heal" step only says to heal the tank first.

## Checks
- Lua tests: 372 pass on 5.1 and 5.3 (8 new). test_import 5/5, test_fightlen 21/21, test_levelsim 35/35, and both importer `--check`s pass.
- **Deliberate breaks:** 11 of 12 caught. Three were first missed and now have their own test: dropping the guides' Shadow Word: Pain keep, putting the wand above Shadow Word: Pain, and dropping the Mind Blast step. The one still missed (Devouring Plague modelled with Bane of Agony's ramp) changes no verdict at this pin.
- Two builds give the same sha256, and so does a fresh clone.

## Test steps (in game)
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. **Priest at 10+:** type `/classintel`, then open My kit. Hover 5 abilities and check our line against the game's tooltip.
3. **How to play, Questing:** check that Shadow Word: Pain comes before the wand step. Take the wand off: the gold note should say to get one.
4. **Discipline with Wand Specialization:** the wand step should come before Penance, and the label should say "with Wand Specialization".
5. **Holy or Discipline, click Dungeon: trash:** the healing steps should show, and "let the tank pull".
6. **Priest below 10:** the starter steps should show.
7. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`.

**Reply to send:**
> 0.3.11-m3 tested on a level <N> <spec> Priest. File attached. My kit: <ok / lines wrong>. Steps: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.3.11-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.10-m3 (commit `cb54467`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.11-m3.zip`, sha256 `e94a4cd69851745935afe2ac9cd1c8196198dc029892fd39e0d0a0efb7ac9d37`
