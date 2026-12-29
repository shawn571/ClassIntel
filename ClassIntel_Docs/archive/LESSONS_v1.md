# ClassIntel lessons

Every miss gets one row: what happened, its cause, and the rule or test that now stops that whole kind of miss. Add a row in the same commit as the fix. Adopted from BiSIntel's LESSONS.md (D-035), kept light: no gate framework.

## Rules (D-035)

1. **Fingerprint every result.** A band result is stamped with the WoWSims commit, the levelstats file, the calibration file, the sim's source and the whole setup. `run --resume` refuses results made with other inputs and names what differs (`bandsim.py fingerprint`).
2. **Noise margin.** Each class level measures its own noise (5 repeats at the run's iterations). A way wins only by twice that, and by `tie_pct` at least. A narrow win is scored again at 4x the iterations before it counts.
3. **Sense checks before results are used** (`bandsim.py pilot`, `sense_checks`):
   - Ways that cast different spells can't all take exactly the same time.
   - Something with no effect in a situation shows about 0 difference (Thunder Clap against one enemy).
   - The enemy has no creature type, so no way may cast a spell limited by type.
4. **Known-answer tests.** Each bug fixed becomes a permanent test with the right answer. A failing test is never moved or loosened to pass; if its expected value was itself wrong, the report says so and why.
5. **Proof for "unchanged".** A claim that a package or a file is unchanged needs a byte diff (`build_package.py --diff OLD.zip`) or a search of every file that reads it. A version that was sent never changes: `ClassIntel_Docs/Release/shipped.json` makes the build refuse a different zip under a sent name.
6. **Count, then pilot, then run.** No full band runs on a model that fails its pilot. `run_band` runs about 5% first, and skips the band if a sense check fails.
7. **No copying between races without proof.** Each racial applies to its own race only, and the levelstats file says what proves it (`racial_proof`).
8. **Every bug found goes in the report** and in this file, even one found in passing.

## Misses

| # | When | Miss | Cause | Now prevented by |
|---|---|---|---|---|
| 1 | M1 | E-07 said "fail" at the level cap, where nothing is left to learn | a check had no "n/a" for a correct empty answer | the probe audit for correct answers reported as failures; a regression test per state (D-004) |
| 2 | M1 | E-10 fell back after `/reload` | `GetItemStats` is empty before the item loads | retry on GET_ITEM_INFO_RECEIVED, with the path recorded |
| 3 | M1 | two builds of one commit gave different zips | file dates and order in the zip | fixed dates and order, `build_package.py --check` |
| 4 | M1 | the trainer stored 80 of 95 rows | a cap in the probe | a test that stores every row (D-006) |
| 5 | M2 | specs read as "group 4 ... 27"; my diagnosis said about 28 groups | I read the API shape from code, not evidence | E-16 saves raw groups; specs come from the 3 display groups only (D-009) |
| 6 | M2 | E-16 saved empty `groupIDs` twice | the wrong field, and my fix wasn't tested on real shape | a test with the real record shape |
| 7 | M2, D-032 | crashes on secret values (mob health concat, stats arithmetic) | Forever returns secret values; code did arithmetic on them | `NS.num` / `NS.diff` / `P.Num` on every game value; hostile-stub tests that error on any arithmetic |
| 8 | M2 | "Ready to learn" listed spells that weren't available | trainer status not filtered, ranks repeated | tests on status and one entry per spell |
| 9 | D-016 | run_phase0.ps1 quit after step 1, then lost output | PowerShell 5.1: native stderr fatal; one file opened twice | the PS 5.1 rule checks in `Tests/test_levelsim.py` |
| 10 | D-028 fix | old band results crashed the verdict | results weren't stamped | model version stamp, now the full fingerprint (rule 1) |
| 11 | D-029 | Heroic Strike's rage was paid twice | double bookkeeping in the swing code | a known-answer rage test |
| 12 | D-031 | player health 2-3x too low | the Classic 10 per Stamina rule assumed for Forever | Forever's 15 per Stamina, fitted from records; Forever data before Classic assumptions |
| 13 | D-031 | "health explains most deaths" | the recorded 783 included Might of Stormwind's +300 | buffs saved with each stats record; buffed readings stripped (D-033) |
| 14 | D-033 | the report listed post-pin rotation changes that were already in the pin | I read commit titles, not file content | rule 5: a byte diff of the files we read (D-034) |
| 15 | D-034 | "no new package", yet the zip changed under 0.3.20-m3 | the pin text in two shipped data files counts as a change | rule 5 and the shipped ledger (D-035) |
| 16 | D-034 | the Warrior's ways all showed 22.9 s, and the report left it out | no weapon damage range, so kill time moved in whole swings (the gaps were 0-0.2%, hidden by rounding to 0.1 s); I didn't report a bug I'd seen | weapon spread 0.30 from WoWSims' weapons; the tie sense check; rule 8 |
| 17 | D-035 | Lightning Shield hit for Rank 7's 178 at every level | the first row of WoWSims' rank list was used | `ls_trigger` picks the rank by level; known-answer test |
| 18 | D-035 | the Shaman "Bolt to pull" way never cast Lightning Bolt | "first cast" was used up by the buffs | one Bolt a fight; known-answer test; the tie check counts casts |
| 19 | M3 | Exorcism advised on any enemy | the target type wasn't checked | the step names Undead and Demons (D-021); rule 3's creature-type check |
| 20 | every part | deliberate breaks slipped past the tests | tests didn't cover a new branch | a mutation pass per part; each miss gets a test |
| 21 | D-034 | cloth armor 2.2x too high (161 against 74 at 11) | cloth and leather were set as 1/3 and 2/3 of mail without a source | each armor type comes from a record; placeholders are named as such until one exists (Tests/test_d036.py) |
| 22 | D-036 | a Priest's fights may have been lost with no trace | the fight log's handlers ran in bare pcall, as the mob log's did before D-012 | `Lv.Safe` counts every error with the version; a test makes a handler throw. Rule: no bare pcall around anything that saves data |
| 23 | D-036 | a level 60's fights filled the one shared list of 30 | an account-wide list capped for every class at once | per-class lists; a test plays 40 level 60 fights after a Priest's one. Rule: a cap on saved data is per class (and band) unless shown otherwise |
| 24 | D-037 | a weapon master's window (Daggers, Staves) replaced the Priest's class trainer list, and the page said "nothing to learn" | every trainer window but a profession trainer was taken as the class trainer; the page trusted the saved list alone | a window must hold a spell of the class; spells due by our data are always listed (5 tests). Rule: an empty answer needs a second source to agree before it says "nothing" |
| 25 | D-038 | Ready now listed other races' Priest spells, quest spells and Shadowfiend 401977, all labelled game | race and "how learned" came from WoWSims alone, which models level 60 raids, not how a spell is learned; the row label was hard-coded | facts about the game come from a Forever primary source (the ability pages), WoWSims only for numbers; every row carries its source and the page shows it (11 tests). Rule: a data source is used only for what it is about |
