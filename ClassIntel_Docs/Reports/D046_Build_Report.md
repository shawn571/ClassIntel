# D-046 build report: 1.0.2 test package (situations audit), on top of 1.0.1 (PR #5)
- **8 confirmed bugs, fixed:**
  1. Feral 10-19 showed only "drink between fights": with no form chosen, the page opens the first form the player has (Bear Form 10, Cat Form 20).
  2. Warlock 10-19 lost its pull step: the Demon Armor clause is optional below 20 ("Demon Skin on (Demon Armor from 20)").
  3. Rogue dungeon steps pushed out the builder and Evasion: Kick, Feint, Gouge/Cheap Shot, Expose Armor and the boss Slice and Dice are tactics; Sap and the group step are free; Evasion is free.
  4. Priest group step hidden at 10: it no longer needs a spell.
  5. Shaman Several enemies below 26: "Searing Totem down first, so Fire Nova has a Fire totem", until Magma Totem (new `notKnown`).
  6. Bear Form had no situation steps: Swipe (Icy Veins), Growl back (ClassIntel inference), leave-form heal (Warcraft Tavern), Frenzied Regeneration.
  7. Victory Rush (20) added for every Warrior spec.
  8. Rogue poison text only from 20.
- **Recklessness/Death Wish cause:** the name check hid the step without the Death Wish talent; it now has a Recklessness-only form.
- **Approved steps built,** per your rulings: Shaman Chain Lightning split (Warcraft Tavern for Questing and Tough, sim for the rest); Mage Frost Nova + Arcane Explosion, Ice Block for Tough only; Hunter Growl off, Immolation then Explosive Trap, the Survival melee branch, no Aspect of the Beast; Warrior Slam from Forever data (1.5 s cast, 15 s cooldown), Shield Bash, Challenging Shout; Priest one Fade step and "unless it will die within 9 seconds" (alone only); Warlock no damage over time on trash, Torment off, Spell Lock, one Seduction/Banish step, a ledge step; Paladin and Shaman audit rows (Hammer of Justice for two enemies, Holy's stun step, Retribution Aura and Consecration 4+ for Holy, Blessing of Protection, Cleanse, Divine Shield; Stoneclaw, Magma, Purge, Tremor, Grounding, Lesser Healing Wave, Healing Stream, Chain Heal 3+).
- **Left out:** group blessings (Forever's Blessings target one friend: WoWSims rows 19740, 19742, 20217; Greater Blessings from 52), Judgement of Wisdom, Cower, Frostfire Bolt. Protection Paladin's Seal of Fury boss row (its own step already says it).
- **New rule in the code:** past the 7 steps, tactics and free steps still show (they never counted). Without it, Bear Form Swipe vanished at 40+.
- **Demon gate:** demon steps show only with that demon (the name check, D-045 tags). A second copy of the gate in `fits()` changed nothing a test could see, so it was removed.
- **Talent dump:** `tools/dump_steps.lua <level> talents` prints every class, spec, form and situation with every talent the level opens. `Tests/test_dump.lua` checks 14 levels (10-60): every tab has a step of its own or a stated reason (10 listed, all at 10-19, e.g. Mage Tough until Blink at 20, Priest Several until Psychic Scream at 14).
- **Not re-checked:** the Mobalytics and Icy Veins facts are your reading (both sites return 403 here); each was checked against Forever's spell data only.
- **Checks:** Lua 511/511 on 5.1 and 5.3; every Python suite; check_docs (23.9 KB); both importer --check runs; release check. 15 of 15 deliberate breaks caught (3 slipped at first: Holy's stun step, Priest "alone only", the demon gate; each now has a test or was removed). Two builds give the same sha256.

## Test steps (live)
1. Update your local copy of the branch, in your ClassIntel folder:
   ```bash
   git fetch origin claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git checkout claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git pull
   ```
2. Replace both folders in `_forever_\Interface\AddOns\` (and `_classic_beta_` if you want), then type `/reload`.
3. On each class you have, open How to play and click through the five situations, then type `/cicheck review` and log out.
4. Feral under 20: the page opens in Bear Form. Warlock under 20: the pull step shows.

## Reply to send
> 1.0.2 text review on <classes and levels>. Situations: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 1.0.2 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `20739d1` (1.0.0); this is PR #5 (1.0.1 + 1.0.2)
- **Reload or restart:** `/reload`
- **Install:** replace both folders, then `/reload`
- **Rollback:** 1.0.1 (`ClassIntel_pkg_v1.0.1.zip`, `8ce343c8…`), then `/reload`
- **File:** `ClassIntel_pkg_v1.0.2.zip`, sha256 `d997377ae558815e81bd54a87a9e31a499dec141c237fa0fe62e915e1b9ccc56`
