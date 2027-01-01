# ClassIntel SPEC
Owner requirements. Test id = `Tests/<file>#<text in it>`; checked by `tools/check_docs.py`. Owner's words: archive/Decisions.md. Rulings: rulings.json.

## Product
| Id | Requirement | Test |
|---|---|---|
| P-1 | WoW Forever add-on, Lua 5.1, `## Interface: 16001, 16002` (live and PTR) | `Tests/test_build.py#"16001, 16002" is accepted` |
| P-2 | For a first-time player of a class: plain words, every game word has a tooltip, each screen understood in under 10 s | `Tests/test_release.lua#release rules: what a player sees` |
| P-3 | Display only: never casts, targets, buys, clicks, binds or writes macros; no protected calls | `Tests/test_static.lua#static: display only` |
| P-4 | Every line carries its source: game, sim (WoWSims Forever), guide | `Tests/test_release.lua#release rules: what a player sees` |
| P-5 | No guide text copied; own words. GPL sources (BiSIntel, VendorIntel, CMaNGOS) never copied | manual (rulings D-001) |
| P-6 | Saved data per character (`ClassIntelCharDB`), no Name-Realm keys, no names or GUIDs | `Tests/test_window.lua#ClassIntel: saved data (per character, D-002 Q-08)` |
| P-7 | Every client call guarded; secret values (enemy health, some stats) never reach arithmetic or logic | `Tests/test_check.lua#ClassIntel: secret game values never reach arithmetic (D-032)` |
| P-8 | Events are hints: re-read and compare before changing anything | `Tests/test_kit.lua#ClassIntel M2: events are hints (NFR-11)` |
| P-9 | Nothing scanned in combat; the window hides in combat and comes back | `Tests/test_window.lua#ClassIntel: window` |
| P-10 | Commands: `/classintel`; `/ci` only if free; `welcome`, `reset`, `version` | `Tests/test_window.lua#ClassIntel: commands` |

## Pages
| Id | Requirement | Test |
|---|---|---|
| H-1 | Home is the first tab and where `/classintel` opens: class, level, what talents point to, a button per ready page | `Tests/test_kit.lua#ClassIntel M2 fix 3: Home and its first-run welcome (D-011)` |
| H-2 | First run: Home's welcome version, once per character; "Don't show this again"; never in combat | `Tests/test_kit.lua#ClassIntel M2 fix 3: Home and its first-run welcome (D-011)` |
| H-3 | Spec from points in the 3 display groups only, never "group N"; key-talent tags say what it is set up for | `Tests/test_kit.lua#ClassIntel M2: spec from talent points (E-04 / E-05)` |
| H-4 | Every text wraps or fits; the list fills the window; tooltips open below buttons | `Tests/test_kit.lua#ClassIntel M2 fix 3: every text fits its page (D-011 bugs 2, 5, 6)` |
| K-1 | My kit: every learned ability, one row at its highest rank, grouped by role (damage, survival, crowd control, healing, tanking, helps the group, other), our plain line, the game tooltip on hover | `Tests/test_kit.lua#ClassIntel M2: reading the kit` |
| K-2 | NEW mark only for a new ability or a new rank | `Tests/test_kit.lua#ClassIntel M2: New since last time (FR-KIT-5)` |
| K-3 | Forever-only spells in the class data, checked against the game tooltip | `Tests/test_kit.lua#ClassIntel M2 fix 2: Forever-only Paladin spells (D-009 3e)` |
| T-1 | Trainer section (top of My kit, line on Home): Ready now and Coming soon (next 5 by level) | `Tests/test_kit.lua#ClassIntel M2 fix 4: Ready now and Coming soon (D-012 bug 3, UX change)` |
| T-2 | Only a class trainer's window replaces the saved list (a weapon master's never does) | `Tests/test_kit.lua#window never replaces the saved class trainer list` |
| T-3 | Before any visit: spells due from Learn.lua (label sim); never "nothing to learn" while one is due | `Tests/test_kit.lua#before any visit: the 6 trainer spells under Ready now` |
| T-4 | After a class trainer visit, Ready now is exactly its list (label game) | `Tests/test_kit.lua#exact case: after the class trainer visit` |
| T-5 | Quest, book and other spells under their own heading, never Ready now (label guide); race-only spells for that race only | `Tests/test_kit.lua#race spells only for their race, from the Forever pages` |
| T-7 | Coming soon: ClassIntel's list fills it before a visit and when the trainer showed nothing to come; rows from the list are labelled ClassIntel | `Tests/test_ideal.lua#still shows Psychic Scream at 14` |
| T-6 | Race and how-learned from the Forever ability pages (`tools/data/forever_abilities.txt`); other game versions' spells left out | `Tests/test_learn_wiki.py#D-038: the Forever ability pages` |
| N-1 | How to play: a short priority list for the spec at its level, from the WoWSims Forever level 60 list (pinned commit), trimmed to known spells | `Tests/test_play.lua#M3: the imported WoWSims lists and our steps agree` |
| N-2 | Talents pick the list variant, for every class; the page names the variant and says when it changes | `Tests/test_play.lua#M3 part 1: talents pick the steps (D-014)` |
| N-3 | Below 10 or no main spec: starter steps (guide) | `Tests/test_play.lua#M3: How to play right now` |
| N-4 | Situations: Questing, Tough enemy, Several enemies, Dungeon: trash, Dungeon: boss; auto-picked out of combat from instance, group and target class/level (never health), says why; the override holds until the situation changes | `Tests/test_situation.lua#D-020: the page follows the game, and your own pick holds until the situation changes` |
| N-5 | Long-fight spells judged by the class's fight length; when two guides agree against the rule, the guides win | `Tests/test_situation.lua#D-021: the long-fight rule by class fight length, with the guides winning when two agree` |
| N-6 | Ideal note: at most 2 missing pieces, current main tree only, never "wrong"; trainer, quest or level text; never another race's spell | `Tests/test_ideal.lua#D-019: the ideal rotation for the level` |
| N-7 | Ideal note says "from a quest" where that is how a spell is learned | `Tests/test_ideal.lua#ClassIntel D-038: the note says how a spell is learned` |
| N-8 | Casters: wand steps; no wand gives the "get one" note; never for Druid or Shaman; Wand Specialization picks its variant | `Tests/test_ideal.lua#D-022: wands for casters` |
| N-9 | Shocks share a cooldown: leave Flame Shock off a caster, keep Earth Shock to interrupt | `Tests/test_ideal.lua#D-024: Flame Shock and Earth Shock share a cooldown` |
| N-10 | Spells limited by target type say so (Exorcism: Undead or Demons) | `Tests/test_play.lua#Exorcism` |
| N-12 | A step's text names only spells the player has (a short form, else hidden); no wand: wand steps left out; a shown spell is never "left out" | `Tests/test_ideal.lua#fix 1, every class and spec at 60: take away any one spell` |
| N-13 | Druid with tanking talents: Dungeon trash and boss open in Bear Form | `Tests/test_ideal.lua#opens the dungeon situations in Bear Form` |
| N-14 | Situation steps: only in their approved situations, at most 3, risks said, labelled guide, the owner's rule or ClassIntel's own | `Tests/test_ideal.lua#each step keeps exactly its approved situations and its spell gate` |
| N-15 | Each situation tab shows a step Questing doesn't, at every level 10-60, or a stated reason; tactics and free steps are never pushed out by the 7-step limit | `Tests/test_dump.lua#tough, several, trash and boss each show a step Questing does not, unless REASONS says why` |
| N-16 | A step can end once a better spell is known (`notKnown`); a demon's spell counts only once that demon is known | `Tests/test_dump.lua#a known Spell Lock with no Felhunter, or Torment with no Voidwalker, shows no step` |
| N-16 | A Warlock's demon spells sit under a heading per demon with where to get them, never in the Warlock's own trainer lists | `Tests/test_kit.lua#rows say where to get each spell` |
| N-15 | Learn levels: the game's spell rows only; names in other forms and procs gate a step; no spell leads two steps | `Tests/test_ideal.lua#no spell leads two shown steps` |
| SP-1 | Spec picker at every level when talents don't decide (below 10, no points, split); "Change spec" link otherwise; a plain line per spec; "Recommended for leveling (guide)" only where a Forever guide says so (Warrior, Priest: the guide's own line) | `Tests/test_picker.lua#shows by itself below 10, with no points and on a split; not when the talents decide` |
| SP-2 | A pick is never cleared silently: talents pointing elsewhere ask "Keep Y or switch?"; Keep holds until the talents change; reset clears | `Tests/test_picker.lua#talents that point elsewhere ask, never switch silently; Keep holds until the talents change; Switch follows them` |
| TP-1 | Talent plan on Home from Forever guides, each linked: next point with rank n/m and why, the next 3, the whole plan on a click, a calm note for points elsewhere; key-talents mode (no made-up order) for Rogue, Warrior, Druid, Shaman, Priest; spec's own tree only | `Tests/test_picker.lua#every plan talent is a Forever talent of that class, in the tree of that spec, within its ranks; guides exist` |
| PET-1 | Hunter My kit: "Choose a pet" with the Forever guide's picks by use (leveling, dungeons), each family's own ability (WoWSims) and food (guide), guides linked; no other class | `Tests/test_picker.lua#no section for another class` |
| N-11 | At 60 with BiSIntel: only an "Open BiSIntel" button; own list only when it is missing | `Tests/test_play.lua#BiSIntel` |
| R-1 | Roles page (tank or heal as class/spec, off-specs: you have / the real spec also has / 2-3 tips) | not built; hidden (`ready = false`) |
| G-1 | Gear page (weapon DPS and main stat first, Stamina and Spirit for downtime; hit a little; hands over to BiSIntel at 60) | not built; hidden |

## Release
| Id | Requirement | Test |
|---|---|---|
| A-1 | All player text in Core/Text.lua; banned words fail (test package, probe, milestone names, TODO, reload, restart, debug, "group N", a class name shown to every class) | `Tests/test_release.lua#release rules: player text (A-8a, A-8b)` |
| A-2 | Ready flag per page; unfinished pages hidden; `--release` fails on a shown unready page | `Tests/test_release.lua#release rules: pages (A-8c)` |
| A-3 | Release zip: ClassIntel only, no probe names, version without `-mN` | `Tests/test_release.lua#release rules: the release zip (A-8e)` |
| A-4 | Reproducible zip; a sent version never changes (`Release/shipped.json`) | `Tests/test_d035.py#the build refuses a different zip under a version that was sent` |
| A-5 | Text review replaces screenshots: `/cicheck` saves every ready page's text per class to `ClassIntelCheckDB.review`; reviewed before a release | `Tests/test_review.lua#ClassIntel D-039: the text review` |
| A-6 | Player-facing texts (changelog, CurseForge, Discord) never mention reload or restart; CurseForge: features, how to use, what it does, known issues, the Discord link, no history | manual |

## Probe (ClassIntelCheck, test package only)
| Id | Requirement | Test |
|---|---|---|
| E-1 | Read-only checks; a correct answer is never a failure; a real failure never a pass | `Tests/test_check.lua#ClassIntelCheck: correct answers are not failures (M1 fixes)` |
| E-15 | Trainer: every row stored, filters read each time, rows combined per visit | `Tests/test_check.lua#ClassIntelCheck: E-15 audit` |
| E-17 | Stats records per class, race, level, spec and loadout; buffs listed; no-gear key | `Tests/test_check.lua#ClassIntelCheck: buffs with each stats record, and a no-gear key (D-033)` |
| E-19 | Leveling log per class: fights, kill and rest time, deaths, talent build, errors counted; bounded | `Tests/test_check.lua#E-19: the leveling log (D-018)` |

## Leveling sim (tools/levelsim, runs on the owner's PC)
| Id | Requirement | Test |
|---|---|---|
| S-1 | Bands of 10 levels, every class; seconds per mob = kill + rest + travel + deaths | `Tests/test_bandsim.py#the leveling model by level band (D-025)` |
| S-2 | A winner must beat twice the noise, across gear, travel and pull size, and agree with the guides, or it isn't shown | `Tests/test_d035.py#the BiSIntel lessons` |
| S-3 | Results fingerprinted (levelstats, pin, model, setup); never reused across versions | `Tests/test_d035.py#the BiSIntel lessons` |
| S-4 | Pause and resume give the same result as an unbroken run | `Tests/test_levelsim.py#--resume` |
| S-5 | Health = basehp + 20 + 15 x (Stamina - 20), x racial; mana 15 per Intellect above 20 | `Tests/test_fitstats.py#checks the health and mana formulas` |
| S-6 | No full run without approval, until calibrated by E-19 | manual |
