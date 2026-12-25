# D-041 build report: 0.3.27 (test package; 0.3.26 fixes + situation steps)
- **Commits:** on PR #4, not merged. Main `345b552`.
- **What changed from 0.3.26:**
  - New `Data/SituationSteps.lua`: the approved steps, in our words, each limited to its situations. At most 3 show in a situation, and they don't count toward the 7 steps (`Pl.MAX_TAC`). Each is gated on its spell (D-041 fix 1), and short forms are used when a named spell is missing.
  - **Warlock:**
    - Tough enemy: Fear plus damage over time, with both warnings. Labelled guide (Warcraft Tavern), and the tooltip says it's ClassIntel's own rule set by its author (`PLAY_RULE_OWNER`).
    - Also added: Healthstone or Death Coil; Drain Life and Life Tap; Voidwalker; Howl of Terror (with its risk); Soulstone and Healthstones before a dungeon; Curse of the Elements on bosses.
    - The two-enemy Fear step now says it can bring more back. No Fear step in a dungeon.
    - The dungeon tooltip gap is now Fear only.
    - The pull step says Demon Armor, or Demon Skin before you have it.
  - **Priest:** Psychic Scream moved above the damage steps. Shield and Shadow Word: Pain on a tough enemy (Method). Renew is ClassIntel's own step: source `ClassIntel`, and the tooltip says no guide times it.
  - **Mage:** Polymorph (heals-fast risk); Blink after Frost Nova; Ice Block (Frost talent); the Blizzard risk; hold AoE in a group; Mage Armor on bosses.
  - **Paladin:**
    - Hammer of Justice, then Judgement while the enemy is stunned. The clause shows only with the Seal of Command talent; WoWSims Forever `sim/paladin/seal_of_command.go` at `fd91935` confirms the double damage to a stunned enemy.
    - Divine Protection, then Holy Light.
    - Lay on Hands (uses all your mana), placed after the stun step.
    - Seal of Justice on runners (Retribution trash).
    - Consecration is "4 or more" in every spec (Warcraft Tavern's "about 4").
  - **Warrior:** Hamstring and bandage or Intimidating Shout; a healing potion; Retaliation and Intimidating Shout on a big pull.
  - **Rogue:** Cheap Shot, then Kidney Shot; Gouge or Blind on the second enemy; Sprint.
  - **Druid:** Faerie Fire, then Bear Form on a tough enemy; leave your form to heal; Entangling Roots on two enemies.
  - **Hunter:** pet holds it, Mend Pet; Frost Trap; Feign Death; don't leave a fleeing enemy alive.
  - **Shaman:** Searing Totem, then Earthbind or Frost Shock; Stoneclaw Totem; Magma Totem or Fire Nova; shield tanking (Enhancement dungeon).
- **Not built, and why:**
  - Warrior Protection "Retaliation too": your "not now" on Warrior Tough enemy.
  - Rogue Kick on bosses and Feint in trash: already in 0.3.26.
  - Priest dungeon steps: no guide covers them.
- **Skip reasons removed** (the spell is now a step): Warrior Hamstring and Retaliation, Mage Blink, Warlock Death Coil.
- **Tests:**
  - 473 Lua tests pass on 5.1 and 5.3, including 10 new ones. They cover: each step only in its approved situations (a known-answer table) and only from its spell's level; at most 3 situation steps; no empty situation at 10, 30 or 60; each risk said; the owner and inference labels; the Paladin clause; one Consecration threshold.
  - Every Python suite, check_docs, both importer --check runs and release --check pass. Two builds give the same sha256.
  - 9 of 9 deliberate breaks are caught. One slipped through at first: a step given an extra situation passed, because the test read the allowed situations from the data. It now has a known-answer table (a new LESSONS row).
- **Expected values changed by your rulings:** the Consecration texts; the Warlock gaps (Soulstone left out); `own` allowed as a source when the step is marked as an inference.
- **Text review aid:** `D041_steps_level30.txt` and `D041_steps_level15.txt` list every class, spec and situation as built.

## Test steps (live and PTR, one nine-class text review)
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
2. Replace both folders in `_forever_\Interface\AddOns\` and `_classic_beta_\Interface\AddOns\`, then type `/reload`.
3. On one character per class, type `/cicheck review`, then log out.
4. Read the review text against `D041_steps_level30.txt`. The 0.3.26 checks still apply: Druid 24 Prowl, Rogue 21 Gouge, Mage 13 no Ice Lance or wand, Priest 13 left-out list and Psychic Scream at 14, and ClassIntel labels.

## Reply to send
> 0.3.27 tested on live and PTR. Review text attached for all nine classes. Problems: <none / list>. Errors: <none / text>.

## Package block
- **Version:** 0.3.27 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders on live and the PTR, then `/reload`
- **Rollback:** the 0.3.26 test package (`aa981dd1…`), then `/reload`
- **File:** `ClassIntel_pkg_v0.3.27.zip`, sha256 `f76b2366f001b473dd927b23d754c5dc66e5c9c30ffb88c26d1c7e0ac75fe099`
