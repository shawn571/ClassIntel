# ClassIntel lessons
One row per mistake class. Add or widen a row in the same commit as the fix. Old detail: archive/LESSONS_v1.md.

| Mistake class | Guard | Test |
|---|---|---|
| A correct empty answer reported as a failure (or the reverse) | n/a state per check; audit each check for both directions | `Tests/test_check.lua#correct answers are not failures` |
| An API shape assumed from code or titles, not evidence | probe saves the raw shape first; fix only from the record | `Tests/test_check.lua#E-16 talent groups (D-008)` |
| Secret game values reach arithmetic or logic | every game value through `NS.num`/`P.Num`; hostile stubs error on arithmetic | `Tests/test_check.lua#secret game values never reach arithmetic` |
| Data loaded late (item info, talents at login) | retry on the load event; record which path worked | `Tests/test_check.lua#E-10 before the item loads` |
| Saved data cut or overwritten (row caps, shared lists, keys) | store every row; caps per class and band; distinct keys per reading | `Tests/test_check.lua#E-19: the leveling log (D-018)` |
| Silent failure (bare pcall, skipped step, fallback) | count every error with the version; fail loud; a missing input stops | `Tests/test_check.lua#E-19: the leveling log (D-018)` |
| Wrong source trusted (weapon master as class trainer; WoWSims for race and how-learned) | name the source per fact; a primary source per field | `Tests/test_learn_wiki.py#D-038: the Forever ability pages` |
| Classic numbers assumed for Forever (health per Stamina, armor) | fit from the owner's records; placeholders named | `Tests/test_fitstats.py#checks the health and mana formulas` |
| A buffed reading used as a base | buffs saved with each record; buffed readings stripped | `Tests/test_check.lua#buffs with each stats record` |
| A racial copied between races without proof | racial per race with its proof | `Tests/test_d035.py#the BiSIntel lessons` |
| A sim result reused with other inputs | full fingerprint; resume refuses a mismatch | `Tests/test_d035.py#the BiSIntel lessons` |
| A tie or noise read as a winner (or rounding hides a bug) | twice the measured noise; finalists re-run; tie check counts casts | `Tests/test_d035.py#the BiSIntel lessons` |
| A model detail wrong (rank by level, double cost, no damage range) | known-answer test per fix; sense checks and a 5% pilot before a run | `Tests/test_d035.py#the D-035 known answers` |
| A step's text names more than its gate checks (any-of gate, all-of text) | every name in the text checked; short forms in Data/StepTexts.lua; drop-one-spell test over every spec | `Tests/test_ideal.lua#fix 1, every class and spec at 60: take away any one spell` |
| A test reads its expected values from the data it checks (a wrong situation passed) | known-answer table in the test, not derived from the data | `Tests/test_ideal.lua#each step keeps exactly its approved situations and its spell gate` |
| A loop over situations set state the code does not read (only Questing was tested) | assert the state the code reports (`out.sit`) | `Tests/test_ideal.lua#fix 1, every class and spec at 60: take away any one spell` |
| Two readers of one fact disagree (learn level, trainer vs list) | one function per fact, used by every reader | `Tests/test_ideal.lua#Ferocious Bite at 24` |
| A secondary source overrode the game's own data (page level 32 vs row 24) | game data wins; the generator only prints disagreements | `Tests/test_ideal.lua#Ferocious Bite at 24` |
| A name check missed other forms of a name (Soulstone, plurals, possessives, procs) | aliases from Create/Conjure/Summon, NAME_FORMS, apostrophe edge | `Tests/test_ideal.lua#the forms a Create, Conjure or Summon spell makes` |
| A check at one level only missed what shows at others (Mend Pet twice) | repeat checks at 20, 40 and 60 | `Tests/test_ideal.lua#no spell leads two shown steps` |
| A text dump read raw keys, not what the screen shows | the review prints the on-screen label | `Tests/test_ideal.lua#labelled ClassIntel on screen` |
| A spell's limit missed (target type, shared cooldown) | the step says the limit; creature-type sense check | `Tests/test_play.lua#Exorcism` |
| "Unchanged" claimed without proof; a sent version changed | byte diff; shipped ledger refuses a different zip | `Tests/test_d035.py#the build refuses a different zip under a version that was sent` |
| Non-reproducible build | fixed dates and order; `--check` | `Tests/test_build.py#"16001, 16002" is accepted` |
| Script fails on the owner's platform (PowerShell 5.1) | native stderr not fatal; one writer per file; checked against 5.1 rules | `Tests/test_levelsim.py#--resume` |
| A new branch of code not covered | deliberate breaks per part; each miss gets a test | manual (each report lists the breaks) |
| A test hard-codes something the code computes (zip name) | the test computes it the way the code does | `Tests/test_d035.py#the build refuses a different zip under a version that was sent` |
| Docs grow past what a session should read | must-read gate; history to archive/ | `Tests/test_check_docs.py#this repo passes` |
| Another unit's spells listed as the player's (Warlock demon spells as trainer and book spells) | the data tags a pet's own spells; every trainer list skips them | `Tests/test_kit.lua#no demon spell in Ready now, Coming soon, books or the Home count` |
| A situation tab checked only at a few levels or with no talents (Feral 10-19 page empty; tabs equal to Questing) | the talent dump at 14 levels, every spec and form; each tab needs its own step or a reason | `Tests/test_dump.lua#tough, several, trash and boss each show a step Questing does not, unless REASONS says why` |
| A step limit that cuts by position (situation steps pushed out by rotation steps) | tactics and free steps don't count and are never cut | `Tests/test_dump.lua#a tactic past the 7 steps still shows (Bear Form Swipe at 40)` |
