# D-049 + D-042 (part 1) build report (not packaged yet)
- **Branch:** `claude/eloquent-pasteur-ijq1le` (PR #5), commits `bf8efbf` and the next. Not packaged: per your order, the test package (1.0.5) is built once your 1.0.4 results are in and any fixes are made. The build check refuses these files under 1.0.4 (shipped-version guard), as it should.
- **Checks:** Lua 542/542 on 5.1 and 5.3; Python suites; check_docs (must-read 25 KB). Deliberate breaks: 26 of 26 caught (one missed at first, key mode's "open tier first"; a Marksmanship test now covers it).

## D-049 spec picker and talent plan
- Picker on Home at every level when talents don't decide; "Change spec" link on Home and How to play otherwise. Each spec: our one-line description; "Recommended for leveling (Method, Warcraft Tavern)" where a Forever guide says so (Rogue: Combat alone, Subtlety in a group). Warrior and Priest: no tag, the guide's own line ("Method suggests: ..."). "Spec" tooltip on the title and the link.
- Talents pointing elsewhere: "Your talents point to X. Keep Y or switch?" with two buttons; Keep holds until the talents change; never cleared silently. `/classintel reset` also clears a pick.
- Talent plan on Home: next point with rank n/m and the guide's reason when it gives one (hover: the game's own text of the talent, the guide link), the next 3, "Show the whole plan", a calm line for points elsewhere, "Your next talent point comes at level N".
  - Point order: Paladin Retribution, Hunter Beast Mastery, Mage Frost (Method); Warlock all three (Warcraft Tavern, with ranks). Method gives no rank counts: those talents go to their last rank, said in the tooltip.
  - Key talents only (your answer 2): Rogue, Warrior, Druid, Shaman, Priest, and the other specs whose guide gives no order.
  - Left out, with the reason in `Data/TalentPlans.lua`: talents from another tree (Pursuit of Justice for Protection; Puncturing Wounds, Blade Flurry, Riposte for Assassination), and names Forever doesn't have as talents (Druid Feline Swiftness, Warrior Tactical Mastery). The Icy Veins Subtlety option is left out: Improved Sinister Strike is not a Forever talent.

## D-042 part 1
- **Probe E-26 extended** (ships in 1.0.5): the pet's family and family ID, each pet spell with its spell ID, training points (`C_PetInfo.GetPetTrainingPoints`, else the global, else "missing"), the pet bar's 10 slots (name, spell ID, autocast on or off: Growl), saved per class per family when a pet comes out (UNIT_PET, out of combat). At a trainer: the trainer type (pet or not) and each row's cost (training points in the 2nd value).
- **Choose a pet** (Hunter, My kit): each pick names its guide. Leveling: Warcraft Tavern Cat, Boar; Icy Veins Cat, Raptor, Bear (and it advises against Boar, shown on Boar's line). Dungeons: Warcraft Tavern Cat, Wolf. Raids: train the pet's resistance (Icy Veins). Each family with its own ability (WoWSims) and food (Warcraft Tavern). PvP picks left out.
- **Teacher table:** `Data/PetTeachers.lua` holds the batch 1 ladders (Cower ranks 5-55 from WoWSims spelldata, matching yours) and an empty row list with a tested format; npc ID optional. Nothing displays it yet.
- **Sources disagree on Q1:** Warcraft Tavern Forever says the new family abilities are learned by taming and cost TP; ConquestCapped says no TP. E-26 settles it.
- **Teacher rows to fill:** `Reports/D042_Teacher_Rows_Needed.md` (each ability's ranks with pet level and spell ID, the families, the row format).

## Waiting on
- Batch 1 teacher rows (`Reports/D042_Teacher_Rows_Needed.md`).
