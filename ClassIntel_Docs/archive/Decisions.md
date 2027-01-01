# ClassIntel - Decisions

Each decision quotes the user's exact words (standing orders section 5).

## D-001 (the user, 2026-12-18): kickoff and Phase 0 scope

- "Copy the standing orders into ClassIntel_Docs/CODE_STANDING_ORDERS.md and follow them. Then do Phase 0 only: no add-on code until I approve."
- "WHO IT'S FOR: someone playing a class for the first time. Plain words, no jargon without a tooltip, nothing assumed. Every screen must make sense to a brand-new player in under 10 seconds. That outranks feature count."
- Scope: "My kit", "How to play right now", role cards ("Tanking as <class/spec>" and "Healing as <class/spec>", including off-specs), leveling gear hint ("Hands over to BiSIntel at 60; read the BiSIntel API if it's available, never duplicate it"), first-run welcome.
- "Never copy guide text: write our own short tips and link the guide. Every tip carries its source label (game, sim, or guide)."
- "Display only: never casts, targets, buys or clicks anything for the player."
- "The repo is public, so no character names, GUIDs or account names in commits."
- "Never push to main or force-push. Use PRs with the gates in the standing orders."
- "Intel look: reuse EmpireIntel's Theme, UI/Window.lua and UI/Table.lua (same author, MIT)."
- "Write compact reports to ClassIntel_Docs/Reports/ and reply with one line."
- "Plan.md (milestones, one class first: Paladin, all three specs)".

### Claude, within D-001
- Two extra role tags for My kit: "Helps the group" and "Other" (blessings and auras fit none of the five).
- Docs-only standing approval is not assumed for ClassIntel (asked as Q-10).

## D-002 (the user, 2026-12-18): Phase 0 approved, answers to Q-01..Q-12, start M1

The user's words: "Phase 0 approved; merge PR #1 with the REST command. Answers: Q-01, Q-02, Q-04, Q-05, Q-06, Q-07, Q-09, Q-11 as you recommend (Q-02b goes to a BiSIntel milestone, separate approval). Q-03: at 60 with BiSIntel installed, show only an "open BiSIntel" button; show our own short list only when BiSIntel is missing. Q-08: use SavedVariablesPerCharacter, with no Name-Realm keys. Q-10: yes, same file list as EmpireIntel. Q-12: I checked WoWSims at 23a4e1e: 28 rotation files (18 .siml, 10 .json), not 52 .apl.json. Ret has default, holy_shock and uw_sor_sof; Prot has default; Holy's list is inside holy_testing.build.json. Pin the newest commit, use Ret default, label Holy "test build", and write our own .siml reader. Record these answers with my exact words in Decisions.md, then start M1."

What it means:
- PR #1 merged with the REST command: merge commit `efeea4a` on main.
- Q-01 yes (M1 starts). Q-02: (a) no BiSIntel code or data copied; (b) the small `BiSIntel.API` is a BiSIntel milestone with its own approval; until then the handoff is text only. Q-04 yes (Blizzard's Forever notes as a source; "classic guide" label). Q-05 spec name only. Q-06 equipped weapon and main stat only. Q-07 issue labels with M1. Q-09 Druid, Warrior, Priest, Shaman, then the rest. Q-11 `/ci` when free.
- Q-03: at 60 with BiSIntel installed, the How to play page shows only an "Open BiSIntel" button; our own short list only when BiSIntel is missing.
- Q-08: `## SavedVariablesPerCharacter: ClassIntelCharDB`; no character keys at all.
- Q-10: docs-only standing approval for ClassIntel, same file list as EmpireIntel (D-049 + D-051): Session_Handoff.md, NEXT_SESSION_PROMPT.md, CODE_STANDING_ORDERS.md, Decisions.md (or a report's section recording a decision), TODO.md, Changelog.md. Claude tells the user each time.
- Q-12: pin the newest WoWSims commit at M3; Ret uses `default`; Holy labelled "test build"; our own `.siml` reader (no WoWSims or BiSIntel code).

### Claude, within D-002 (M1)
- Issue labels: standing orders 9a's list with `route` replaced by `rotation` (ClassIntel has no route). `bug` already existed.
- The probe add-on saves account-wide (`ClassIntelCheckDB`, one file to send) but only class, level, spell and talent IDs and call results; ClassIntel itself saves per character only (Q-08).
- The window hides in combat and comes back after (GoldIntel's rule); opening it in combat waits for combat to end.
- `/classintel` commands in M1: no word (toggle), kit, play (or how), roles, gear, reset, version, help.

## D-003 (the user, 2026-12-19): M1 live-test bugs; /reload is enough

The user's words: "M1 test, level 60 Ret Paladin, file read by my reviewer: E01–E06, E08, E09, E11, E13 pass. Bugs: (1) E07 says "fail" at max level when nothing is left to learn; it should be "n/a" at 60. Fix it with a regression test. (2) E10 passed on the first login but fell back on the second (after /reload); GetItemStats is probably empty before the item loads. Retry on GET_ITEM_INFO_RECEIVED and record which path worked. (3) The package build isn't reproducible: my reviewer rebuilt PR #2 and got the same files but a different sha256; build twice and compare. (4) Correction: on Forever, /reload is enough even for a first install of a new add-on folder; packages never say full restart. Put this in Part A of the standing orders and record it in Decisions.md with my words. Fix these on the M1 branch and audit the probe for any other correct answer that gets reported as a failure. I'll send combat and low-level results next."

What it means:
- Evidence [reported, the user's reviewer, level 60 Ret Paladin]: E-01..E-06, E-08, E-09, E-11, E-13 pass on 1.60.1.
- (4) is in CODE_STANDING_ORDERS.md Part A item 6 and replaces Part B section 3's first bullet. Every package and test step says `/reload`.

### Claude, within D-003
- E-07: the cap is `GetMaxPlayerLevel()` when the client has it, else 60.
- E-10: an empty stats table counts as "not loaded"; the probe asks `C_Item.RequestLoadItemDataByID` (a data request, nothing done for the player) and reads again on GET_ITEM_INFO_RECEIVED for that item only.
- Audit results: E-05 below level 10 with no talents is n/a (was fail); E-03 is pass whenever the client can be asked, even if it knows none of the classic IDs (that is the answer); and the reverse, E-04 at level 10+ with no trait config is now fail (it said pass-no-config).
- Build: STORED zip with fixed headers; `--check` builds twice; `.gitattributes` keeps LF on Windows checkouts. Version 0.1.1-m1.

## D-004 (the user, 2026-12-19): M1 test 2 results and fix 2

The user's words: "M1 test results, read by my reviewer from ClassIntelCheck.lua (runs 1–3 level 60 Ret Paladin, runs 4–7 new Druid at levels 1–2): * Pass: E01, E02, E04, E05, E08, E09, E11, E13 on both classes; E14 passed on the Druid (8 fights, hide and show ok, 0 blocked, 0 forbidden); E10 read weapon DPS directly on all Druid runs. * Fix with regression tests: (1) E07 says "fail" at 60, where nothing is left to learn; make it "n/a" at max level. (2) E07 is a real fail at levels 1–2 (futureCount=0): Forever doesn't list future spells. Use the class-table fallback (labelled guide), and add a check E-15 for the trainer window (GetNumTrainerServices / GetTrainerServiceInfo / GetTrainerServiceLevelReq) so the spell levels can come from the game. (3) The level-up run was labelled "talents": PLAYER_TALENT_UPDATE fired after PLAYER_LEVEL_UP and overwrote the pending reason; keep "level up". (4) E12 never reaches a result; give it pass or fail per event. (5) E10 fell back on the Paladin's second login; retry on GET_ITEM_INFO_RECEIVED. (6) The package build isn't reproducible; build twice and compare hashes. (7) On Forever, /reload is enough even for a first install of a new add-on folder; put this in Part A of the standing orders and record it in Decisions.md with my words. * Audit the probe for other correct answers that get reported as failures. Send one M1 fix package. I'll then test the trainer check and a level 10 talent point. Don't start M2."

What it means:
- Evidence [reported]: E-01, E-02, E-04, E-05, E-08, E-09, E-11, E-13 pass on a Paladin (60) and a Druid (1-2); E-14 pass on the Druid (8 fights, 0 blocked, 0 forbidden); E-10 direct on the Druid. **Forever lists no future spells in the spellbook** (futureCount 0 at levels 1-2).
- Items (5), (6) and (7) were already in 0.1.1-m1 (D-003, commit 860dc7e); item (1) too, but with the client's GetMaxPlayerLevel as the cap. 0.1.2-m1 fixes the cap to 60 in case the client reports another. Each run saves the version that made it (`v`), which shows whether a result came from 0.1.0-m1 or 0.1.1-m1.
- M2 not started.

### Claude, within D-004
- E-07 cap: Forever's 60 (the client's GetMaxPlayerLevel is saved as `clientMaxLevel`, not used).
- E-07 below the cap with no future spells: `fallback`, source `guide`, path "class table (guide), trainer levels (E-15)".
- E-12 "pass or fail per event", with n/a where the event's cause has not happened yet (from the audit: an event not triggered yet is not a failure). Causes: SPELLS_CHANGED at every login; PLAYER_LEVEL_UP when the level rose; LEARNED_SPELL_IN_SKILL_LINE when the spell count rose; PLAYER_EQUIPMENT_CHANGED when the main-hand item changed; the three talent events when the talent points changed, where one seen is enough for the other two (which one Forever sends is what we want to learn). The overall E-12 is fail if any event fails.
- Run reasons: priority command > login > level up > trainer > talents; each run lists its `triggers`; talent events within 10 s after a level-up run make no run of their own.
- E-15: read 1.5 s after TRAINER_SHOW, once per visit (again after TRAINER_CLOSED); the "unavailable" filter is read, never changed (approach informed by GoldIntel Ev.ReadTrainer, MIT). `BuyTrainerService` and `SetTrainerServiceTypeFilter` are on the static forbidden list.

## D-005 (the user, 2026-12-19): 0.1.2-m1 results on the level 60 Paladin (runs 8 and 9)

The user's words (the reply they sent): "0.1.2-m1 on the level 60 Paladin, my reviewer read the file: E-07 n/a at the cap, ok. E-10 direct, ok. E-12 per event, ok. E-15 pass: 6 services, all with spell ID, name and required level. Notes: (1) the "category" field is an icon file ID, not a category; rename it or map it. (2) No rank is recorded; "sub" holds the service type. Record the rank text if the API gives one. (3) At 60, all 6 were "unavailable" (talent or book spells?), so "unavailable" may not mean "later level"; check against the Druid run before designing "coming soon". (4) PLAYER_TALENT_UPDATE fired 3 times with no talent change; ClassIntel must re-read and compare, never trust the event. Fold these in without a new package unless you find a blocker. Druid trainer and level 10 results to follow. Don't start M2."

Also from the user's message: "The trainer check (E-15) works: the game gives each spell's level directly." Examples [reported]: Holy Shock at 48 and 56, Light's Vigil at 50 and 60, Greater Blessing of Might and of Wisdom at 60. Still untested (need the Druid): a low-level trainer visit, the "level up" run label, a talent point at 10.

### Claude, within D-005
- No blocker found, so no new package: the branch stays the same code as the installed 0.1.2-m1, and the probe fixes below wait for the next package (TODO.md).
- Side effect for reading the Druid file: 0.1.2-m1 skips header rows by the 3rd return (an icon), so header rows (for example a talent-tree name) are saved as services with `sub = "header"`. Skip those rows when reading; nothing is lost.
- ClassIntel rule (Requirements NFR-11): talent and spell events only mean "maybe changed"; ClassIntel re-reads and compares.

## D-006 (the user, 2026-12-19): Rogue results on 0.1.2-m1, two trainer bugs, package 0.1.3-m1

The user's words: "Rogue test on 0.1.2-m1 (level 18→19), read by my reviewer: level-up label pass (triggers PLAYER_TALENT_UPDATE+PLAYER_LEVEL_UP → "level up"); talents pass (unspent true then false, TRAIT_CONFIG_UPDATED); E-14 pass (117 fights, 0 blocked/forbidden). E-15: on the first visit, 74 unavailable were all above the player's level and 6 available were at or below it; later visits had 80 unavailable, all above. So "unavailable" means level too low, and "Coming soon" can use GetTrainerServiceLevelReq labelled game (the Paladin's level ≤60 unavailables were talent spells). Bugs: (1) the trainer reported 95 then 89 services but every run stored exactly 80, and no header rows; find the cap or filter and store every row. (2) filter.used was false although I ticked Already known; read the filters at each run, not only at TRAINER_SHOW, or record when they were read. Fix both with regression tests, together with the queued trainer-field changes (name, service type, icon ID, rank text, raw values), as 0.1.3-m1, and audit the E-15 code. After my retest, I'll decide on merging M1. Don't start M2."

### Claude, within D-006
- Bug 1 cause: the probe's own guard `MAX_SERVICES = 80`. Now 1000, every row stored (headers too, flagged `header`), and `complete` / `truncated` say whether the list was whole.
- Bug 2: filters are read at every E-15 read, and each read records `read.trigger` and `read.at`. A `TRAINER_UPDATE` while the window is open (a filter ticked) reads E-15 again 0.5 s later; earlier reads stay in `reads` (up to 20).
- Fields: `name`, `type` (2nd return), `icon` (3rd return, icon file ID), `level`, `spell`, `rank` (C_Spell.GetSpellSubtext, else `no rank`), `raw` (first 6 returns).
- Audit: if the list was still empty 1.5 s after the window opened, the visit now still gets the re-read on TRAINER_UPDATE; a row whose call raises is stored with its error; the E-01 spellbook guard also says when it cut the list.
- "Coming soon" (FR-KIT-6) uses `GetTrainerServiceLevelReq`, labelled game, for "unavailable" spells.

## D-007 (the user, 2026-12-19): 0.1.3-m1 passed; M1 approved and merged; start M2

The user's words: "w0.1.3-m1 tested on the Rogue, read by my reviewer (run 11): bug 1 fixed (89 of 89 stored, complete; 23 of 23 with only Already known); bug 2 fixed (7 reads, each with the right filters); rank text, icon ID, raw values ok, 0 row errors. Findings for the requirements: (1) known spells have level 0 at the trainer, so "My kit" levels can't come from the trainer; (2) the probe keeps only the last read's rows. ClassIntel's trainer reader must combine rows from every read in a visit (by service type and spell ID) so a filter change never loses the "Coming soon" list; (3) all three filters were never on together; <I unticked Available and Unavailable myself / I didn't, so check whether the game switches them off>. M1 approved: merge PR #2 with the REST command, record this with my words, then start M2 (My kit and the first-run welcome, Paladin) under the gates. ClassIntelCheck stays installed for later checks."

### Claude, within D-007
- PR #2 merged with the REST command: merge commit `ef01ee4`. M1 is closed.
- Finding 3 is unanswered: the message kept both choices of the template (`<I unticked ... / I didn't, ...>`). So ClassIntel never assumes all three filters are on: it combines every read (finding 2) and says how to see later spells ("tick Unavailable"). To settle: the user says which, or the M2 test shows it.
- Finding 1: "My kit" shows no learn level; the trainer gives levels only for spells not known yet, which is all "Coming soon" needs.
- FR-KIT-6 changed (within scope, to keep to "evidence first"): "Coming soon" comes from the trainer only (source game). Our class table has no proven Forever levels, so instead of a guessed list the page says "visit your class trainer once". A class-table fallback (guide) needs a named source and waits for the user's word.
- The welcome lights My kit at every level in M2, because How to play is filled in M3; from M3, level 10+ starts on How to play (UI_Mockups section 1).

## D-008 (the user, 2026-12-19): 0.2.0-m2 bugs on a level 13 Warrior; one fix package, no M3

The user's words: "0.2.0-m2 bugs, seen on a level 13 Warrior (2 screenshots):

1. Spec reading is wrong. The welcome listed Arms 0, Fury 0, Protection 2 plus "group 4"…"group 27", with "group 24 2", and said my points are "split evenly", so no main spec. The talent frame shows Protection 4 (two talents at 2/2 each). From your code: G.TalentGroups treats every group from GetGroupDisplayInfoByTreeID as a spec tree (about 28 on Forever), and counts each node under groupIDs[1], which can be a non-spec group. E-04/E-05 proved that points can be read, not which group is which spec. Add a probe check that saves every group (ID, name, order) and every node's full groupIDs, so I can run it on this Warrior and a Paladin. Fix the mapping from that evidence and never show "group N" to a player.
2. The welcome must be a proper window like the What's new windows in my other Intel add-ons: the Intel Theme and Window look, background, title bar, close button, drag, Escape to close. If GoldIntel or EmpireIntel already has a What's new window, reuse its design (same author, MIT). Right now it's bare text over the game world.
3. Layout: the spec line overflows into the lines below and over the My kit button, and "Open any time: /classintel" is cut off. Text must wrap inside the window, and the window must grow to fit.
Fix with regression tests, audit everything else that uses TalentGroups (My kit footer, role filter, NEW marks), and send one fix package. Don't start M3."

Then, during the work: "check vendorintel, that has a what's new I believe"

### Claude, within D-008
- Bug 1: only groups whose name starts with one of the class's three spec names (Data/Specs.lua) are spec trees; a node counts for a spec when any of its groupIDs is that spec's group, once per node. Other groups are ignored and never shown. With no group named like a spec, the spec is "cannot read your talents", never a guess by order. The new probe check E-16 saves every group and every node's full groupIDs, plus points per group counted both ways, so the rule can be checked on the Warrior and a Paladin.
- Bug 2 cause: the welcome never ran the fill check (UI.ProbeFill) that the main window runs, so when it opened first nothing was filled. The welcome now uses the main window's chrome (W.Chrome).
- GoldIntel and EmpireIntel have no What's new window. VendorIntel has one but is GPL-3.0 and uses a Blizzard scroll template (banned here), so only its layout idea is followed: header, footer with Close, height fitted to the text (up to 640 px). No code taken.
- Audit: TalentGroups is read only by K.Spec; the footer, the My kit order, the welcome and the change check use K.Spec and are covered by tests. The role filter and NEW marks do not use talents. Found also: the two "Coming soon" lines did not wrap; they do now.

## D-009 (the user, 2026-12-19): 0.2.1-m2 results, fixes, release rules, probe changes, the queued Talent plan; package 0.2.2-m2

The user's words: "Consolidated reply: 0.2.1-m2 results, fixes, release rules, probe changes and the queued Talent plan. One fix package; don't start M3.
1. 0.2.1-m2 results (screenshots plus ClassIntelCheck.lua, read by my reviewer): the welcome is now a proper window (frame, title bar, wrap, Close). The Warrior shows Protection (tanking), which is correct.
2. E-16 evidence (runs 9–12: Tauren Warrior 13, Human Warrior 13, Skyborne Druid 11, Gnome Warlock 11):

* GetGroupDisplayInfoByTreeID returns exactly 3 groups, each with displayName, orderIndex and skillLineID. Your earlier diagnosis that it returns about 28 was wrong. The "group 4…27" came from G.TalentGroups adding every node group ID not in the display list as a new group.
* Points counted by any of a node's groups that is one of the 3 display groups are correct: Warrior Protection 4, Druid Feral 1, Warlock Demonology 2, Human Warrior Protection 3. Counting by first group is wrong (Protection 2 + 12835 2).
* Fix: identify specs by the 3 display groups' groupID and skillLineID, not by name. Ignore every other group ID. Remove the name-prefix stopgap.
* Probe bug: every node was saved with an empty groupIDs list. Fix and test.

3. Player-facing bugs (fix with regression tests):

* (a) "How to play, Roles and Gear come in later test packages" is internal wording a player must never see.
* (b) On a class with no data, the welcome says "ClassIntel explains Paladin abilities so far" and lights My kit as "Start here". For unsupported classes, say plainly that ClassIntel supports Paladin for now, and light nothing.
* (c) How to play, Roles and Gear are clickable before they exist.
* (d) Change "Your talents say:" to "Your talents point to:".
* (e) Data/Paladin.lua has no Forever-only spells (Seal of Fury, Light's Vigil, and any others the trainer or the WoWSims Ret rotation uses). Add them in our own words, checked against the game's tooltip.
* No guessed levels in Coming soon: approved.

4. Release rules. Add these to Part A of the standing orders, record them with my words in Decisions.md, and build them now:

* (a) All player text in one file.
* (b) A test that fails on banned words in player text: test package, probe, milestone names, TODO, reload, restart, debug, "group N", or a class name in text shown to every class.
* (c) A ready flag per page. Unfinished pages are hidden in release builds, and the build fails if a visible page isn't ready.
* (d) A test for the welcome on a class with no data.
* (e) The release zip never contains ClassIntelCheck or probe chat lines.
* (f) Before any release, I send one screenshot per screen on a supported class and an unsupported class for review.

5. Spec from talents and the next talent:

* Read the spec from points per display group, as in point 2. Then add our own short key-talent tags per spec (e.g. Warrior Shield Specialization = tanking) so the welcome can say "Protection, set up for tanking".
* Explaining what each spec is for and why to choose it goes on the Role cards (M4).

6. Probe changes in this package:

* Save the race name (English file name) and race ID (UnitRace's third value) with each run.
* Keep one stats record per class, race and level, separate from the 12-run history, so the cap doesn't drop them.
* New check E-17, at login and level up: base stats, max health and mana, melee and spell crit, and dodge. On target change: the mob's level, classification and max health.
* Check whether shapeshift forms change UnitStat.
* No names or GUIDs.

7. Base stats evidence for the Talent plan (7 characters, 5 classes, 4 races, checked by my reviewer):

* The model is the CMaNGOS classic-db player_levelstats (1.12) class row plus a flat race offset. It matches exactly once Classic's Human Spirit and Gnome Intellect racials (×1.05, rounded to nearest) are removed: Human Rogue 19/20/21, Tauren Warrior 13, Human Warrior 13, Gnome Warlock 11. Forever's UnitStat counts the racial in posBuff.
* Skyborne offset vs Dwarf, from a level 11 Druid in caster form: −6 Str, +7 Agi, −3 Sta, 0 Int, +4 Spi. One data point; confirm with a second Skyborne if one turns up.
* Forever racials on top: Human Spirit +10%, Gnome +5% max resource, Tauren Endurance health only. Sources: wowhead news 383597 and Warcraft Tavern, October 26.

8. Queued after M2 is approved: "Talent plan", a clean-room competitor to Sharpie's Talents, lighter. First a Phase 0, docs only, no code until I approve:

* Sources: game talent data (labelled game); WoWSims Forever level 60 builds (MIT with credit, labelled sim); leveling principles from guides in our own words (labelled guide). Never read or compare against Sharpie's builds or code.
* Clean-room process: one session writes the principles from the guides; a separate session builds the orders from the principles plus game data only.
* Scope: one plan per spec for Solo and Dungeon, the next point with a one-line reason, and an "off plan" note. No auto-learn and no clicking (display-only), no stat weights.
* Feasibility of a leveling model, using these findings at wowsims/forever 23a4e1e:
   * Already level-aware: CreatureStatsByLevel for levels 1–63, spelldata AverageAt(level), HealCoefficientShare, level-difference combat tables.
   * Pinned to 60: the 28 CharacterLevel uses.
   * Missing: base stats (now solved by point 7) and the crit and dodge ratios by level (PlayerExpectedStat has every level, but their parser keeps only 60; find out whether we can rebuild their database).
   * Not a sim: downtime (damage taken, rest and regen, travel).
   * Compare a fork against a small model of our own (kill time against a same-level mob plus downtime, checked against WoWSims at 60). For each, give effort, accuracy, upkeep and the number of Code sessions, and recommend one.
* A Paladin Ret example.

Record all of this with my words in Decisions.md. Send one fix package with regression tests and an audit. Don't start M3."

### Claude, within D-009
- **Spec mapping (point 2, 5):** only the display groups count (at most 10 read, sorted by orderIndex); a node counts once, under the first of its groupIDs that is a display group; every other group ID is ignored and never shown. A display group is matched to a spec by skillLineID against `Data/Specs.lua`; a group whose skillLineID is not in the table is matched by order (Data/Specs.lua lists the three specs in the talent frame's order). Not exactly 3 display groups (with points spent): "cannot read your talents". The name-prefix stopgap of 0.2.1-m2 is gone. The skill line numbers in Data/Specs.lua are the classic ones [assumed]; E-16 now saves each group's skillLineID, so the next file proves or corrects them. The welcome and footer show the game's own tree name (displayName), never "group N".
- **Key-talent tags (point 5):** our own short tags in `Data/Specs.lua` (`keys`): a bought key talent votes for a role; the welcome then says "Your talents point to: <spec>, set up for <role>." Talent names are read from the node's definition spell. Tags exist for Warrior, Paladin (Forever names from WoWSims, e31b083), Priest, Shaman and Druid; tags for Hunter, Rogue, Mage and Warlock are not needed for a role (their specs have one role).
- **Probe groups (point 2, last bullet):** the cause of the empty lists was not found in the code (points by first group were filled from the same list in the same loop). Each node now saves its groups as a list (read with pairs, so a list that starts at 0 or has holes is kept whole), a string `gs` ("12835,503"), a count `gn` and the raw value `graw`. A test writes the nodes out the way SavedVariables do and reads them back. Question for the reviewer: which field was empty: `groups` on every node, or only on nodes with rp 0?
- **3a-3c:** the hint is now "Open ClassIntel any time with /classintel."; unsupported classes: "ClassIntel supports Paladin for now. More classes come later. You can still open My kit to see your abilities with the game's own text." with no button lit; How to play, Roles and Gear have no tab, no welcome button and no command until they are ready (their words print "that page is not in this version yet.").
- **3e:** added Holy Strike, Swift Judgement, Templar's Bulwark, Light's Vigil, Oath of Light and Seal of Fury, and corrected Judgement ("Your Seal stays on"), Seal of Command, Seal of Righteousness, Seal of the Crusader, Seal of Justice, Seal of Light, Lay on Hands (also restores mana), Holy Shield (charges), Righteous Fury and Holy Shock. Source: the tooltip text WoWSims Forever quotes in its Paladin code (commit e31b083, MIT), labelled **sim**. Not yet checked against the game's own tooltip in the client: the test steps ask the user to hover them.
- **Release rules (point 4):** built as Part A item 8 says. Reading of (a): one file for UI text; class facts stay in Data and pass the same test. Reading of (c): not-ready pages are hidden in every build, test and release alike, so a test package shows what a release would.
- **Probe (point 6):** E-17 runs with every run (login, level up, talents, trainer, command); a stats record per class:race:level:form is kept outside the 12 runs (at most 300); a shapeshift saves a record in that form and its difference from no form at the same level; a target that is not a player saves level, classification, max health and creature type, once per kind, at most 50. Nothing else about the target.
- **Points 7 and 8** are recorded only. The Talent plan Phase 0 is queued in TODO.md after M2 approval; no Talent plan work was done.

## D-010 (the user, 2026-12-19): CurseForge alpha 0.2.2-alpha1 from the M2 branch, A-8(f) skipped for this alpha only

The user's words: "Cut a CurseForge alpha now from the current M2 branch: version 0.2.2-alpha1, built with python3 tools/build_package.py --release (ClassIntel only, no ClassIntelCheck). I'm skipping the A-8(f) screenshot review for this alpha only, because it's for testers in a private channel. Record that with my words in Decisions.md. Run all tests and --check, commit, push, and reply with one line: the zip's path in the repo (or attach it), its sha256, and the changelog file. Don't merge to main and don't start M3."

### Claude, within D-010
- A-8(f) still applies to every later release; this exception covers 0.2.2-alpha1 only.
- ClassIntelCheck carries the same version number (0.2.2-alpha1), so the test package still builds; it is not in the alpha zip.
- The zip is built into `dist/` (not committed: `dist/` is ignored) and attached in chat. Changelog: `ClassIntel_Docs/Release/CHANGELOG_0.2.2-alpha1.md`.

## D-011 (the user, 2026-12-19): 0.2.2-alpha1 test results, six page bugs, a Home page, three probe bugs; package 0.2.3-m2

The user's words: "0.2.2-alpha1 test results (my reviewer read ClassIntelCheck.lua runs 9–12 and my screenshots). Record this with my words in Decisions.md, fix everything with regression tests plus an audit, and send one test package. Don't start M3.
Passed: welcome window on Warrior (wraps, "Protection, set up for tanking", "supports Paladin for now"; the My kit button with an explanation line is fine, keep it); spec on Paladin (Prot, then Ret after a dual-spec switch, footer updated with no reload); NEW marks (Seal of Command, Repentance); role buttons and their tooltips; combat hide; resize; Coming soon on Warrior from the trainer (Demoralizing Shout, Revenge, Tactical Mastery at 14); all 7 Forever Paladin lines match the game tooltips.
Answers:

* In 0.2.1 and 0.2.2, E-16 `groupIDs` is empty on every node (51 of 51), so your fix didn't take.
* D-007 finding 3: the game does not switch filters off; Available and Unavailable can both be ticked.

ClassIntel bugs:

1. Duplicate ranks: My kit shows one row per rank (Consecration ×5, Holy Shield ×4, Flash of Light ×5, Seal of Fury ×5; about 125 rows at 60). Show one row per ability at the highest known rank, with "Rank N" if useful. NEW marks only for a new ability, or a new rank of one.
2. Overflow: My kit's intro line on an unsupported class runs off the window's right edge. Wrap every text line in every page, and test it.
3. Cut-off lines: row lines are cut with "…". Show the full line, wrapping to two lines, or put our full line at the top of the row tooltip above the game's text.
4. List height: at default size the list shows about 6 rows and leaves half the window empty. The list must fill the available height.
5. Role button tooltips cover the title bar and the My kit tab. Anchor them below the button.
6. Unsupported class rows all repeat "Hover to read what the game says it does." Say it once at the top, and leave the row line empty. The footer's "Sources: game / sim / guide" should list only the sources shown.

Design change (approved): add a Home page.

* Home is the first tab, and `/classintel` always opens on it.
* It shows class, level, what your talents point to, a short "what's here", and buttons to each ready page.
* The Home tab stays visible on every page, so one click goes back.
* The welcome pop-up becomes Home's first-run version (shown once; "Don't show this again" still works; `/classintel welcome` opens Home).

Probe bugs:

* (a) No mob records were saved after targeting 3 mobs on the Warrior. Fix and test.
* (b) E-16 `groupIDs` is still empty (see above). Find the right field from the API and save it.
* (c) Stats records are keyed by form, but a Paladin's "form" is an aura, and my spec change (Prot to Ret) shows up as a form change (melee crit 19.4 vs 25.4). Key stats records by spec or talent loadout too, and note which aura or stance was active.

Release: after this package passes my test and the A-8(f) screenshot review, cut 0.2.3-alpha1 with `--release` for CurseForge (alpha)."

### Claude, within D-011
- **Bug 1:** the book's entries are grouped by name; the row is the highest rank ("Rank N" from the subtext, then the highest spell ID). The tooltip title says "Name (Rank N)" when there is more than one rank. NEW: "NEW" when no rank was known last session, "NEW RANK" when only lower ranks were.
- **Bugs 2-4:** every page line and row line wraps at a set width; each row is as tall as its wrapped line (option one of bug 3: the full line in the row); the list fills the height between the role buttons and "Coming soon", and grows with the window. The role buttons move to a second row on a narrow window. A test checks every shown text on Home and My kit, Paladin and Warrior, at the default and the smallest size: it wraps at a width, or fits in one line.
- **Bug 5:** role and All tooltips, and the Coming soon and spec tooltips, open below their owner (ANCHOR_BOTTOM).
- **Bug 6:** on a class with no data the row line is empty (the page's top line says to hover); supported classes keep the line for an ability not in our table. The footer lists only the sources of the page shown: Home "game"; My kit "game" plus the sources of its rows.
- **Home:** UI/Home.lua replaces UI/Welcome.lua. /classintel opens Home whatever page was last shown; after combat the window comes back on the page it was on. The first-run version adds a welcome line at the top and the "Don't show this again" box; it opens by itself at the first login of a session until ticked, and /classintel welcome opens it. The welcome is no longer a separate window, so its combat rules are the window's.
- **Probe (b):** E-05 reads `n.groupIDs[1]` by index and its first-group counts were filled (the 12835 of D-009), and ClassIntel's spec reads the groups in game. So the API gives them under `groupIDs`; the probe's ipairs / pairs copies came out empty. Now read by index (as E-05), then pairs for any other key, saved under the API's own name `groupIDs`, plus `gs`, `gn`, `gtype` and every field name and type of the first 3 nodes with points (`nodeFields`). After each run a chat line says "E-16: N of M talent nodes have groupIDs saved". If it still says 0, the field list in `nodeFields` names the right one.
- **Probe (a):** cause not found in the code (the fake client saves them). Each target event is now counted in `mobLog` (events, saved, again, no target, player, full, errors, last error), and the first 3 saves print "mob N saved (level L, classification)" in chat, so the test shows at once whether it works. Audit fix: a failed game call no longer puts its error text into a value (C.Target, levels, class, race, combat lockdown now use NS.val).
- **Probe (c):** a stats record's key is class:race:level:spec <name>:cfg<configID>:form<n>; each record saves the spec, config ID, points per spec group, and the form's spell ID and name (a Paladin's aura, a Warrior's stance).
- **D-007 finding 3:** answered: the game does not switch filters off. Nothing to change (ClassIntel's trainer reader already merges every read).
- **Release:** 0.2.3-alpha1 is cut only after the user's test of 0.2.3-m2 passes and the A-8(f) screenshot review is done. Not done in this package.

## D-012 (2026-12-19): 0.2.3-m2 results, bugs for 0.2.4-m2, the Trainer section

User's words:

"0.2.3-m2 tested on Paladin 60 Ret and Warrior 13 Prot (a new Warrior that hadn't visited a trainer, then one trainer visit). SavedVariables read after logout.
Passed: Home opens by default (both classes); welcome on Home, "Don't show this again" + relog, `/classintel welcome`, `/classintel reset` (window only, as documented); one row per ability; full lines that wrap; list fills height and scrolls; all 8 role filters; Warrior intro wraps, no row lines, "Sources: game"; Warrior Coming soon after a trainer visit. E-16 groupCheck 51/51, display groups Holy 11486 / Protection 11541 / Retribution 11559. Stats keyed by spec and loadout (`spec Retribution:cfg812827`, points 16/1/34; Warrior Protection with formName Battle Stance).
Bugs, fix in 0.2.4-m2 with regression tests and a code audit:

1. Mob probe crash. mobLog: events 12, saved 0, noTarget 4, errors 0, lastError `Run.lua:197: invalid value (secret) at index 3 in table for 'concat'`. On Forever the target's max health is a secret value. Check each unit value with `issecretvalue`/`canaccessvalue` (prove they exist on Forever first) and record secret fields as `"secret"`. The concat sits outside the pcall and errors stays 0 while lastError is set, so make the counters agree. Add a test with a secret-value stub. Record in Decisions/API facts that enemy health is secret, so ClassIntel must never base logic on it.
2. The E-16 chat line never appeared at `/reload`, though the file shows a pass. Find out why it didn't print (timing at login?) and fix it.
3. "Ready to learn" lists spells that aren't available (Paladin 60 Ret): "Holy Shield (Rank 2), Holy Shock (Rank 3), Holy Shield (Rank 3) and 6 more". These are talent spells the trainer marks "unavailable" while in Ret, and ranks repeat. Show only spells marked "available", one entry per spell at its highest rank, and refresh after a spec switch.
4. List height: Warrior My kit shows "more below: 1" with about one row of empty space under the last row. Check the row-count maths.

UX change (approved): the trainer lines are too easy to miss. Make "Trainer" its own section at the top of My kit, with a gold heading and rows of icon, name and level split into "Ready now" and "Coming soon". Add a line on Home (e.g. "3 new spells waiting at your trainer") that opens it. Keep the text in Text.lua and the banned-words test.
Note: most of Home is empty space. Fine for now; M3–M5 will fill it.
Not tested: a dual-spec switch on 0.2.3. Include it in the 0.2.4 test steps.
Don't cut 0.2.3-alpha1. Send 0.2.4-m2 as a test package with the usual package block. Write a compact report to ClassIntel_Docs/Reports/ and reply in one line."

### API facts (D-012)
- **Enemy health is a secret value on Forever** [user, 0.2.3-m2 file]: `UnitHealthMax('target')` gave a value that `table.concat` refused ("invalid value (secret)"). ClassIntel must never base any logic, text or saved value on a unit's health. ClassIntel reads no unit health today (checked: no `UnitHealth` call in ClassIntel/).
- Whether the client has `issecretvalue` and `canaccessvalue` is **not proven yet**: 0.2.4-m2 records their type with every run (`discover.globals`) and with every target event (`mobLog.secretAPI`).
- Forever's Paladin display groups [user]: Holy 11486, Protection 11541, Retribution 11559.

### Claude, within D-012
- **Bug 1:** every target value goes through `NS.plain`: a value is "secret" when `issecretvalue` says so, or `canaccessvalue` says false, or (without them) `tostring(v) .. ''` fails. It is saved as the string `"secret"`, and `mobs[n].secret` says which field and how it was found. `NS.raw` and `NS.orNA` never return a secret either, and E-17's stats go through `NS.plain`. The whole record runs under one pcall: a failure adds 1 to `errors` and sets `lastError` together. The first 3 mob chat lines name the secret fields.
- **Bug 2:** the likely cause is that at login the talent config is not ready when the run starts. Then E-16 stopped early with no `groupCheck`, and the line printed only when `groupCheck` existed, so nothing was printed. A later run (talents or /cicheck) then saved the pass. Not proven: the user's chat would show it. Now an E-16 line is printed after every run, after "run N saved", saying either the count or why the groups were not read. When they were not read, E-16 alone is read again into the same run every 5 s, at most 3 times.
- **Bug 3:** "Ready now" holds the spells the trainer marked **available**, plus an "unavailable" one whose level is above the level at the visit and now reached (level was its only reason, D-006). An "unavailable" spell at or below the visit's level, a talent spell, is never ready. Each spell has one row: the highest rank for Ready now, the next rank for Coming soon (the next 5 by level). Each visit saves what the talents pointed to. After a spec switch, Ready now is replaced by "visit your trainer again", because the trainer's available list depends on talents. The page and Home redraw by themselves on the talent change.
- **Bug 4:** the list kept 18 px for the "more below" line even when only one row was left to show. Now, when every line fits in the list plus that room (16 px), all are shown and the line is empty. The list also fills down to the footer now that the two bottom lines are gone. A test checks every window height from 300 to 760 px.
- **UX:** the Trainer section is the top of My kit under "All": a gold TRAINER heading, then "Ready now" and "Coming soon" rows with the trainer's icon, the name (with rank) and "level N", source game, and the game's spell tooltip on hover. With no visit yet it shows one line asking for a visit. Home has a gold line under the spec ("2 new spells waiting at your trainer", the next spell, or what to do) that opens My kit at the top on "All".
- **Not done:** 0.2.3-alpha1 is not cut (the user's word). The dual-spec switch test is in the 0.2.4-m2 steps.

## D-013 (2026-12-19): 0.2.4-m2 approved, PR #3 merged, M3 started

User's words:

"0.2.4-m2 tested on the Paladin 60 Ret and the Tauren Warrior 13 Prot. File read after logout. Approved. Merge PR #3 into main and start M3 (How to play).
Passed:

* Mob log: 5 saved, maxHealth = "secret" via issecretvalue. `issecretvalue` and `canaccessvalue` both exist on Forever (discover.globals = function). Record that as proven in the API facts.
* E-16: "N of N talent nodes have groupIDs saved" printed after "run N saved", pass on all 4 runs (Paladin 51/51, Warrior 53/53).
* TRAINER section and Home trainer line:
   * Warrior Coming soon matched the trainer: Demoralizing Shout, Revenge and Tactical Mastery at 14, then Heroic Strike R3 and Mocking Blow at 16.
   * Home showed "Next at your trainer: Demoralizing Shout (Rank 1) at level 14".
   * Paladin showed "Nothing new" on both.
* Runs 9–12: 0 fails (Warrior E-07 fallback as expected). Stats keyed by spec and loadout.

Not tested; carry these into the M3 test steps:

* Paladin trainer visit: Ready now should show no Holy Shield or Holy Shock, and each spell once.
* Dual-spec switch with My kit open: the "talents changed, visit again" line on My kit and Home.
* Row-count fix ("more below: 1" with room for the row).

Nits, fold into M3 (no separate package):

1. `mobLog.lastError` still holds the 0.2.3 crash text while errors = 0. Clear mobLog on a version change, or stamp lastError with the version.
2. When Ready now and Coming soon are both empty (e.g. at 60), TRAINER takes four rows to say nothing. Collapse it to one line.
3. Most of Home is still empty space. Let the M3 entry fill it (a How to play button and line).

M3 rules as before: phase gate, all text in Text.lua under the banned-words test, sources labelled game, sim or guide, our own words (no copied guide text), regression tests and a code audit, a test package with a package block, a compact report in ClassIntel_Docs/Reports/, and a one-line reply. No CurseForge alpha until M3 is tested."

### API facts (proven, D-013)
- `issecretvalue` and `canaccessvalue` exist on Forever (both `function` in discover.globals) [user, 0.2.4-m2 file]; the target's max health is secret, found by `issecretvalue` [user]. ClassIntel never uses unit health (D-012).
- E-16 groupIDs are readable at every run (Paladin 51/51, Warrior 53/53) [user].

### Claude, within D-013
- **Merge:** PR #3 merged by the REST command at `345b552`; the work branch moved forward to it (fast-forward, no force).
- **WoWSims pin:** the newest commit on 2026-12-19, `784897e1083b0a2cb0cc1bba9c969c92bdd29cf6` (the user had checked `23a4e1e`). Paladin files there: Retribution `apls/default`, `holy_shock`, `uw_sor_sof` (`.apl.siml`); Protection `apls/default.apl.siml`; Holy only `builds/holy_testing.build.json`. As D-002 says: Retribution default, Protection default, Holy "test build". `CharacterLevel = 60` checked in `sim/core/constants.go`.
- **Importer:** `tools/import_wowsims.py`, ours, writes `Data/Rotations.lua` (spell names in order, opener and priority, file path and sha256 per spec). Conditions are not taken. Holy's two Forever spell IDs are named from the sim's own test file (1328548 Oath of Light, 1311595 Light's Vigil).
- **Steps:** `Data/PaladinPlay.lua`, our words. A sim step keeps the list's order; a guide step names Method or Warcraft Tavern (the WoW Forever Paladin leveling guides, read 2026-12-19). Icy Veins and Mobalytics refused automated reads (HTTP 403) and are not used. Neither guide gives a mana number to drink at, so the step gives none. Left out while leveling, with reasons: Seal of Fury for Retribution (an item swap at 60; its Judgement taunts), Seal of the Crusader (a raid seal).
- **Holy:** the toggle is Alone / In a group. Alone shows the melee steps (Method's levels 1-10 steps); In a group shows the sim's heals.
- **BiSIntel:** at 60 with BiSIntel loaded, the button runs BiSIntel's own `/bisintel` handler (it has no documented interface yet, Q-02b). Read from BiSIntel's Core.lua at `5677e98`, no code copied.
- **Nits:** 1. the mob log starts again when the probe's version changes, and `lastErrorVersion` stamps each error. 2. TRAINER with nothing to learn and nothing on the list is one line. 3. Home shows the How to play button and line, lit from level 10 with a spec.

## D-014 (2026-12-20): talents pick the rotation, for all classes; 0.3.1-m3 Paladin part; Phase 0 Leveling sim

User's words:

"0.3.0-m3 tested so far: Paladin 60 Ret with Unsealed Wrath, BiSIntel off. How to play shows 7 steps, labelled sim and guide. Two bugs below. The other 0.3.0 checks (BiSIntel button, Several enemies, tooltips, spec switch, trainer, row count) carry into the 0.3.1-m3 test steps.
Bug 1: the steps ignore talents. Step 2, "Keep a Seal on: Seal of Command if you have it, else Seal of Righteousness", is wrong for an Unsealed Wrath build. `retribution/apls/default.apl.siml` at `784897e` branches on `talent_is_known(unsealed_wrath)`: it twists Seal of Command and Seal of Righteousness off the Echo stacks (`echo_of_command` ≥ 3 → Righteousness, once Judgement's cooldown outlasts the next swing plus a GCD; `echo_of_righteousness` ≥ 1 → Command). The importer drops all conditions, so the branch is lost.
Bug 2: Exorcism (checked in game) only works on Undead and Demons. The Ret and Prot step says "Exorcism when it is ready and you have mana to spare". Change it to "Exorcism when the enemy is Undead or a Demon and it is ready." The sim lists it because of its target type (see the `target_is_mob_type` checks in `holy_shock.apl.siml`). Add a test. Check every class for spells limited by target type and say so in their steps (check tooltips).
My scan of the 36 rotation files at `784897e`:
* In-list talent checks: Ret `default` (unsealed_wrath, seal_of_command_rank1), Ret `holy_shock` (seal_of_command_rank1), Prot Paladin `default` (consecrated_ground), Feral Cat `adaptive` (blood_frenzy, predatory_discipline, shifting_power, shredding_attacks), Rogue `default` (15 talentIsKnown checks: 13877, 14079, 14082 r2, 14171, 14177, 14183, 14278, 16511, 399956, 1310711, 1316709, 1329256, 1329286 r2–5), Warrior `arms` (12862), `fury` and `fury_2h` (20500). Spell-known checks too (Rogue 42, Cat 33, Bear 27, Ret 19).
* One list per build: Mage (arcane, arcaneFireFill, deepFire, ffb, frost), Warlock (aff_wrack, demo_fire_brand, demo_shadow_brand, destro, sm_ruin), Hunter (11), Ret (default, holy_shock, uw_sor_sof).
* No list in ui/specs: Elemental and Enhancement Shaman (check `defaults.siml` and the Go code). Testing builds only for Holy Paladin and Disc/Holy Priest.
D-014: talents pick the rotation, for all classes. Approved now.
1. Table first, then build without waiting for me. For every class and spec, list:
   * the WoWSims file(s);
   * the talents and spells each list branches on;
   * which talents pick which file;
   * how ClassIntel reads each on Forever (spell ID; C_Traits node or IsPlayerSpell);
   * what isn't proven (add probe checks);
   * what has no list (guide steps, with the guide named).
Our own words, sources labelled game, sim or guide.
2. Importer: keep the talent and spell-known conditions, and write one variant per combination the list actually branches on (not every combination). Gear conditions (e.g. Manual Crowd Pummeler, item swaps) are left out of leveling, each with a reason. A test fails if a list gains a check the data doesn't cover.
3. Play: choose the file and variant from the current talents; re-choose on a talent or spec change. Show the variant on the page ("Unsealed Wrath build"), and say when it changes ("You picked up Unsealed Wrath: your steps changed"). Check the twist wording against the Unsealed Wrath tooltip in game.
4. Packages: one branch, delivered in parts I can test:
   * 0.3.1-m3: Paladin (Ret normal / Unsealed Wrath; Prot with and without Consecrated Ground; Holy), plus the Exorcism fix and the 0.3.0 checks carried over.
   * Then the other classes, in later parts.
Each part needs regression tests, a code audit, a package block, a compact report in ClassIntel_Docs/Reports/ and a one-line reply. Keep going between parts unless a test fails. No CurseForge alpha until a part is tested.
Then Phase 0 "Leveling sim" (docs and prototype only; no fork code until I approve):
1. Fork feasibility: what in WoWSims is tied to level 60 (CharacterLevel used 28 times), and what a level 10–59 fork needs:
   * per-level base stats (our CMaNGOS + Forever racials model);
   * spell ranks by level;
   * CreatureStatsByLevel;
   * talent points by level;
   * leveling gear (the M5 estimate);
   * a leveling fight model: short kills, rest to drink, one enemy and several enemies.
2. A leveling-speed score: time to kill + time to rest + a survival check, not DPS alone.
3. Rotation prototype: Ret at levels 10/20/30/40/50/60, with and without Unsealed Wrath, one enemy and several enemies. Measure seconds per sim.
4. Talent-order search prototype: beam search, one point per level, keep the best 50, for Ret levels 10–30, one enemy and several enemies. Measure the run time and estimate the full run for every spec on an 8-core PC. Flag any result that disagrees with the guides, and list talents the fork doesn't model (they would score zero).
5. Probe check: record real kill time, rest time and deaths while leveling, to calibrate the sim.
The sims run on my PC, not in your session. Write the run script and instructions for that."

### Claude, within D-014
- **Table:** `Talent_Branches.md`, generated in part by `tools/wowsims_scan.py` (ours) from the pinned files; it agrees with the user's scan.
- **Importer:** `Data/Rotations.lua` now lists, per spec, the talents, spells known, mob types and gear its list tests. Conditions stay untranslated: `Data/PaladinPlay.lua` holds one variant per talent combination the list branches on. Retribution: `uw` (Unsealed Wrath and Seal of Command: the twist), `soc` (Seal of Command: keep it on), base (Seal of Righteousness: keep it on); Unsealed Wrath without Seal of Command keeps Righteousness on, as the list does. Protection: `cg` (Holy Shock while Consecration is on the enemy), base. Holy: no talent check; its three mana items are listed as left out.
- **Seal of Command is a talent** on Forever (sim/paladin/talents.go `Talents.SealOfCommand`), so it is read as a bought talent like Unsealed Wrath.
- **Reading:** by the bought talent's English name from the talent tree (the E-06 path); new probe check E-18 finds each name in the tree, its spell ID and ranks, and compares with IsPlayerSpell. Not proven on Forever until the user's E-18 run.
- **Change line:** the variant is saved per character per spec; on a change the page says "You picked up <talent>: your steps changed." or "You no longer have <talent>: your steps changed." for the rest of the session.
- **Exorcism:** the user's wording in Retribution and Protection; a test also fails when a step's spell has "Undead" in its My kit line and the step does not say so. Target-type spells of other classes are listed in Talent_Branches.md section 3, to be checked against tooltips when their part is built.
- **Step length:** the cap a step may have is now 160 characters (was 140), for the twist step.

## D-015 (2026-12-20): class order approved; part 2 (Warrior) started without waiting for the part 1 test; grow our own leveling model

User's words:

"0.3.1-m3 received and verified: zip sha256 matches, 213 tests pass on 5.1 and 5.3. In-game test is in progress; the results come with the next reply. Your class order is approved (Warrior, Rogue, Druid, then Mage, Warlock, Hunter, then Priest, Shaman). Start part 2 (Warrior) now; don't wait for my part 1 results. D-014 said keep going between parts unless a test fails, so build its My kit data and How to play together, as one part. If my part 1 test finds a bug, I'll send it, and you fix it before the next part. I'll run run_phase0.ps1 on my PC and send the results file. Grow our own model as you recommend; no fork code."

### Claude, within D-015
- **Part 2 = 0.3.2-m3:** Warrior My kit (`Data/Warrior.lua`: 45 abilities, 5 glossary words) and How to play (`Data/WarriorPlay.lua`), on the same branch and PR as part 1.
- **Lists:** the importer reads `.apl.json` lists too. Arms `dps/apls/arms.apl.json`, Fury `dps/apls/fury.apl.json`, Protection `protection/apls/default.apl.json`. `fury_2h.apl.json` gives the same spell order at the pin, so one Fury list serves both weapons; D-014's "weapon picks the file" is not needed at this pin. Entries the file hides, constant-false entries, racials and trinkets are skipped (`Tests/test_import.py`).
- **Variants:** Arms "Improved Slam build" (Slam whenever) or base (Slam right after the swing); Fury "Improved Berserker Rage build" (Berserker Rage for rage). Protection has none.
- **Target type:** Spearing Strike says Giants and Dragonkin (the sim's bonus); a test checks every class's steps for Undead and Giant spells.
- **Guides:** Method's WoW Forever Warrior guide (updated 14 Nov 2026) read in full, Warcraft Tavern's read in part (no date shown). Our words; the facts used are listed at the top of `Data/WarriorPlay.lua`.
- **Unsupported text:** "ClassIntel supports Paladin and Warrior for now". Tests that used Warrior as the class with no data now use Mage.
- **Leveling sim:** grow our own model (D-015); no fork code. It waits for the user's `run_phase0.ps1` file.

## D-016 (2026-12-20): leveling sim fixes before any full run; pause and resume; levelstats; grow the Ret model

User's words:

"0.3.1-m3: received and verified (zip sha256 matches, 213 tests pass on 5.1 and 5.3), and installed. The in-game test is in progress; the results come in the next reply.
Classes: your order is approved: Warrior, Rogue, Druid, then Mage, Warlock, Hunter, then Priest, Shaman. Start part 2 (Warrior) now; don't wait for my part 1 results. D-014 said keep going between parts unless a test fails, so build its My kit data and How to play together as one part. If my part 1 test finds a bug, fix it before the next part.
Leveling sim Phase 0, run on my PC (12 cores, 10 workers, low priority, Windows PowerShell 5.1):
Two script bugs in `run_phase0.ps1`:

1. `$ErrorActionPreference = "Stop"` plus `2>&1` turns Python's stderr note ("no --levelstats file…") into a terminating NativeCommandError, so the script quit after step 1 and the window closed. Don't treat native stderr as fatal (`Continue`, check `$LASTEXITCODE`), print notes to stdout, and keep the window open at the end.
2. `Measure-Command { … | Out-File $out -Append } | Select … | Out-File $out -Append` opens the results file twice at once ("being used by another process"), so steps 2–4 lost their output.

I ran a fixed copy, `tools/levelsim/run_phase0_fixed.ps1` (local only, not committed): each step collects its output, times it with a Stopwatch, and writes once with Add-Content. Fold that into the real script, with tests for both bugs under PowerShell 5.1 rules.
Results (with the fixed copy):

* selftest 0.9 s; rotation 6.8 s.
* beam 10–30: one enemy 55,640 sims in 74.0 s (1.33 ms/sim); three enemies 57,820 sims in 224.4 s (3.88 ms/sim); 299 s in all. The same search on 2 Linux cores took 123 s (0.52 and 1.63 ms/sim), so Windows with low priority is about 2.5× slower per sim.
* Your 1.5 h full-run estimate is about 5× low. Re-estimate from these numbers for levels 10–60 and every spec (my rough guess is 7–9 hours).
* Step 4 failed: `go test` → "no required module provides package github.com/wowsims/forever/sim/core/proto". The WoWSims protos need generating first. Add that step (or document the prerequisites, e.g. protoc), or drop the step, since we're growing our own model.
* Results are placeholders: no levelstats file; with three enemies, 12 deaths per run from level 30; not modelled (scored zero): championOfTheLight, eyeForAnEye, pursuitOfJustice, repentance, sacredArbiter, turnEvil, unyieldingFaith, vindication.

Before the full run (no full run until I approve):

1. Pause and resume:
   * Save a checkpoint after each level, per spec and fight setting (beam state, scores, RNG seed), in a results folder.
   * `--resume` continues from the last checkpoint, so a restart, crash or Ctrl+C loses at most the level in progress.
   * A `pause` file in the results folder makes it finish the current level, save and wait; deleting the file continues.
   * Low priority by default (Idle on Windows, nice on Linux), with workers = cores − 2 and a `--workers` option.
   * A one-line start command and a "how to pause and resume" section in the instructions.
   * Tests: kill it mid-run, resume, and get the same result as an unbroken run with the same seed.
2. A levelstats CSV built from our CMaNGOS + Forever racials model, and calibrated mob damage, so that three-enemy pulls aren't always deaths.
3. Model the talents that scored zero, or list why each can't be modelled.
4. Grow our own model for Ret first, as you recommended. Check it against WoWSims at 60 (same gear, within about 10%) and, later, against the E-19 probe data (real kill time, rest time and deaths). No fork code.

Usual rules: regression tests, code audit, package blocks for add-on parts, compact reports in ClassIntel_Docs/Reports/, one-line replies."

### Claude, within D-016
- **Where this and the repo disagree:** part 2 (Warrior) was already built and sent as 0.3.2-m3 (D-015); this message repeats D-015's go-ahead, so nothing was rebuilt. The Rogue part (part 3), started on the user's later "Start Rogue part", was paused for this work and goes on next.
- **Script:** `run_phase0.ps1` uses `Continue` and `$LASTEXITCODE`; each step collects its output, times it with a Stopwatch and writes once with `Add-Content`; the window waits for Enter. The `go test` step is dropped (our own model, no fork). `Tests/test_levelsim.py` reads the script for both bugs and for PowerShell 7-only syntax (PowerShell isn't installed where the tests run). In 0.3.2's levelsim.py that note was already a print to stdout, so the stderr line that stopped the run was probably another one (git's progress lines, or a Python warning); not proven. Either way, no stderr line is fatal now.
- **Pause and resume:** `--out DIR` saves `beam_ret_<n>e.json` after every level (beam, scores, sims, seed, settings), written whole through a temporary file. `--resume` goes on from it and refuses one made with other settings; without `--resume` an old checkpoint is never overwritten. `DIR/PAUSE` makes it save and wait. Low priority by default (Idle on Windows, nice 10 elsewhere; `--normal-priority` turns it off); workers default to cores − 2. One process pool serves the whole run. Each candidate's dice come from (seed, level, enemies), so the result is the same with any number of workers and after a resume (tested: a crash mid-level, and a kill while paused).
- **levelstats:** `tools/levelsim/make_levelstats.py` downloads CMaNGOS's `mangos.sql` at a pinned commit on the user's PC and writes the CSV there; CMaNGOS is GPL-2.0, so neither file is committed. Rows CMaNGOS has are used as they are, with Classic's Human Spirit and Gnome Intellect ×1.05 taken out; Skyborne and pairs Classic didn't allow are the class row + a race offset. The offset model alone reproduces 2,179 of 2,400 CMaNGOS rows (the rest are off by one), which is why the real rows are used. Forever racials are multipliers (Human Spirit 1.10, Gnome mana 1.05, Tauren health 1.05). Paladin 60's base mana, 1,512, matches WoWSims's `ExtraClassBaseStats`.
- **Model v2:** seals, judgements, Holy Strike, Consecration, Hammer of Wrath, Holy Light and Flash of Light now use each rank's own numbers from the WoWSims spell rows (base points, points per level, spell power coefficient, cost, cast time, cooldown), as `sim/paladin/*.go` uses them. Added: self-heals under 35% health, Divine Protection (stops your attacks) or Divine Shield, Lay on Hands, a mob miss chance, and travel between pulls.
- **Talents that scored zero:** Vindication, Eye for an Eye, Pursuit of Justice, Repentance, Sacred Arbiter and Champion of the Light are modelled. Unyielding Faith (no mob that fears is modelled) and Turn Evil (no WoWSims Retribution list casts Turn Undead) still score zero, each with its reason printed.
- **Mob damage:** not calibrated: there is no real data to calibrate it against until E-19. WoWSims's mob damage is kept, and `--mob-dps-mult` scales it. With the better gear guess and the defences above, three-enemy pulls are survived most of the time at 10, 30 and 40; at 20, 50 and 60 they still end in death most of the time.
- **Level 60 check:** `levelsim.py check60` reads WoWSims's default Retribution gear (`assets/database/db.json`, `sim/siml/names.json`), its Unsealed Wrath talents and its own test result (`TestRetribution.results`, Human, no buffs, 180 s single target: 355.1 DPS). Ours is 207.8 DPS, **41.5% low**: not within 10%. What's missing is printed and listed in the report.
- **Estimate:** `levelsim.py estimate` times the full search at iterations 1 and prices it at the real run's ms per sim: about 0.16 h per spec for levels 10–60 at the user's measured 1.33 and 3.88 ms per sim, so **about 4.2 h for 27 specs with one tree searched each**; searching all three trees multiplies the candidates by about 2 to 3, so **about 8 to 13 h**. That only applies once each class has a model; only Retribution has one.

## D-017 (2026-12-20): fix 1 run on the user's PC; gate for the full run

User's words:

"New run_phase0.ps1, run on my PC (12 cores, 10 workers, low priority): every step exited 0. PAUSE and resume worked mid-beam ("paused: level saved" / "going on"). Levelstats: 4,860 rows; the offset model reproduces 2,179 of 2,400 CMaNGOS rows (Gnome Intellect ±1 and similar). Level 60: 207.8 vs 355.1 DPS (−41.5%). Beam 10–30: one enemy 48,060 sims in 104.2 s (2.17 ms/sim); three enemies 53,160 sims in 566.6 s (10.66 ms/sim). Full estimate 4.9 h for 27 specs, one tree each. Both orders take Deflection ×5 first, which is likely a survival artifact of the uncalibrated mob damage. Check this when you close the level 60 gap. No full run until the gap is within 10% and E-19 data has calibrated the mob damage."

### Claude, within D-017
- **Gate:** no full run (`-Full`, or every spec) until `check60` is within 10% of WoWSims and E-19 data has calibrated the mob damage.
- **To check with the 60 gap:** whether Deflection ×5 first still wins once mob damage is calibrated; if it does, check it against the guides.
- **Timing:** the user's PC is slower per sim than fix 0's run (2.17 and 10.66 ms against 1.33 and 3.88): model v2 does more per pull (heals, ticks, travel). The 4.9 h estimate is the script's own, from these numbers.

## D-018 (2026-12-20): go on with Rogue (part 3); after it, the level 60 gap, Deflection and E-19

User's words:

"Yes, go on with Rogue (part 3) now. I hadn't seen 0.3.2-m3 before. It's verified (zip sha256 `10415f13…940b`, 227 Lua tests and the 35 sim checks pass); the in-game tests of 0.3.1 and 0.3.2 are pending.
Leveling sim: your fixed script ran on my PC with every step passing, and pause/resume worked (results in my last message). No full run yet. After Rogue:

1. Close the Ret level 60 gap (now −41.5%): weapon and enchant procs, Seal of the Crusader and Seal of Fury, the Libram, Judgement of Command on a target that isn't stunned, Echo timing, in-fight mana, and flasks and elixirs matched or removed on both sides. Show each fix's effect in the report, and stop once you're within 10%.
2. Recheck the Deflection-first result after the gap is closed; it looks like a survival artifact.
3. Add probe check E-19 (real kill time, rest time and deaths while leveling) to the next probe package, so the mob damage can be calibrated.

Usual rules: regression tests, code audit, package blocks, compact reports, one-line replies."

### Claude, within D-018
- **Part 3 (Rogue) is 0.3.3-m3**, on PR #4 with parts 1 and 2. WoWSims has one Rogue list for all three specs; each spec keeps its order and picks a variant from the talents the list tests (Talent_Branches.md). A talent the list tests may now be covered three ways: it picks a variant, it teaches a step's spell (that step shows only once it is known), or it has a reason it changes no step in that spec; a spell known may be covered by a step or a reason. The test still fails on any talent or spell the data doesn't cover.
- **The list's settings** switch off Slice and Dice, Backstab, the Ambush opener and Expose Armor (raid choices at 60). The leveling guides use them, so Slice and Dice, Backstab and the opener come back as guide steps; Expose Armor, Vanish (for damage) and Preparation are skipped with reasons.
- **Order after Rogue:** the level 60 gap, then the Deflection recheck, then E-19, as listed. The D-017 gate stands.

## D-019 (2026-12-20): every remaining class; "your rotation now, and the ideal one"

User's words:

"Approved: build every remaining class and spec, in your order: Druid, then Mage, Warlock, Hunter, then Priest, Shaman. One part per class, each with My kit and How to play, package blocks and compact reports, without waiting for me between parts. Fix my in-game test results for 0.3.1–0.3.3 as they come in, before the next part.
New feature (D-019), for every class including the three done: "your rotation now, and the ideal one".
1. Availability check: a step is shown only if its spell is known (spellbook or IsPlayerSpell) and, for a talent, the point is bought. Check the right rank where it matters. Never recommend something the player can't use yet.
2. The ideal for the level: work out the best variant the player could have at their current level: trainer spells available at their level, plus talents reachable with their points (tier gates and points by level, in their current spec's tree).
3. When the current steps differ from that ideal, show a short gold note above the steps, in our words. For example:
"Your best rotation at this level uses Seal of Command (talent, Retribution tier 3). You don't have it yet, so these steps use Seal of Righteousness. Get Seal of Command for the better rotation."
• For a trainer spell: "Learn Y from your class trainer (available now)."
• For one not yet available: "Y comes at level N; until then, use these steps."
• Name at most the 2 most important missing pieces. Rank them by how much they change the rotation: earlier in the sim order, or what picks a variant.
• Tooltip on the note: what Y does, how to get it, the source (game, sim or guide).
4. Optional view: a "Show the ideal rotation" toggle that lists the ideal steps, with the missing ones marked "not learned yet".
5. Data: each spell's learn level by rank (trainer data and WoWSims spell rows), and each talent's tier, max rank and tree position (the WoWSims talent trees at 784897e). Record unproven ones as probe checks.
6. Respect the build: recommend only talents in the player's current main tree, unless no tree has points yet. Never say a build is wrong; say what the steps would gain.
7. Tests: for each class, a level-15 character without the key talent gets the note, the right fallback steps and the level text; a level-60 character with everything gets no note; a spell learnable now says "from your class trainer"; one above the player's level says "at level N"; a talent in another tree isn't recommended; at most 2 items are named.
Usual rules: our own words, sources labelled, regression tests, code audit, compact reports, one-line replies."

### Claude, within D-019
- **Order:** D-019 is built first (0.3.4-m3), because every later class part uses it; then Druid, Mage, Warlock, Hunter, Priest, Shaman. D-018's other items (the Ret level 60 gap, the Deflection recheck) are not in this message; they wait until the user says when. E-19, which D-018 put in "the next probe package", is in 0.3.4-m3 with E-20.
- **The ideal:** a spec's variants are already in best-first order (Data/<Class>Play.lua). The ideal for the level is the first variant whose talents are all in the main tree and bought or open now (tier t opens at level 10 + 5 x (t - 1): a point a level from 10, 5 per tier). A variant from another tree is never recommended; a build that already beats the ideal is left alone and gets no note.
- **The note's items, most important first:** the ideal variant's missing talents (now), the next better variant's talents (at level N), then the ideal steps' spells not known: a trainer spell learnable now (or a talent spell of the main tree), and last the soonest one to come. At most 2. The note's words do not name the fallback spell (the user's example "so these steps use Seal of Righteousness") because a variant can fall back to several steps; it says "so these steps go without it".
- **"Unless no tree has points yet":** below 10, or with no spec found, the page shows the starter steps; no note is shown there (there is no tree to recommend in yet).
- **Availability:** the spellbook lists a talent's spell only once bought, so a name there is enough; IsPlayerSpell (on any rank from Data/Learn.lua) is asked only for a spell not in the book, and for a talent's spell only with the point bought. A step may carry `minRank`, shown only from that rank (no step needs it yet).
- **Data:** Data/Learn.lua (generated by tools/import_learn.py, all nine classes, label sim); the trainer's saved levels (game) win.

## D-020 (2026-12-20): How to play by situation

User's words:

"New feature (D-020): How to play by situation, for every class including Paladin, Warrior and Rogue. It replaces One enemy / Several enemies and Holy's Alone / In a group.

1. Situations (chips at the top): Questing (one normal mob, solo), Tough enemy (elite, rare, or 3+ levels above, solo), Several enemies (solo), Dungeon: trash, Dungeon: boss. Tanks and healers get role-specific steps in the dungeon situations.
2. Auto-pick, out of combat only: IsInInstance and IsInGroup decide solo or dungeon; the target's classification (elite, rare, worldboss) and level difference decide Tough enemy or Dungeon: boss. Never use unit health (secret). Show why it picked ("Picked for you: you're in a dungeon"); the player can override, and the override holds until the situation changes. Prove each call on Forever first with a probe check.
3. Steps: tag each step with the situations it applies to. Add a fight-length test from the sim: run the level-60 list (and later our leveling model) at 25 s and at 180 s; a spell whose value only shows in the long fight (damage over time, stacking debuffs, long cooldowns) is dropped from Questing and Dungeon: trash, labelled "sim". Group behaviour (wait for the tank, threat, interrupts, the healer's mana) comes from guide steps, with the guide named.
4. Works with D-019: the availability check and the "ideal rotation if you had Y" note apply in every situation.
5. Order: add this to Paladin, Warrior and Rogue first (one part, 0.3.4-m3), then build each remaining class with situations from the start.
6. Tests: each situation's auto-pick (fake instance, group, elite and boss targets); the override holds and resets; a damage-over-time step is in Dungeon: boss but not Questing; every step has at least one situation; no situation is empty for any spec at level 10, 30 or 60.

Usual rules: our own words, sources labelled, regression tests, code audit, package blocks, compact reports, one-line replies."

### Claude, within D-020
- **Bane of Agony (0.3.8-m3):** the long-fight rule (a damage over time past 22 s; Agony lasts 24 s and its damage grows) leaves it out of Questing and Dungeon: trash, labelled sim. Both Warlock guides use it on ordinary quest mobs (Warcraft Tavern pulls with it). The rule is followed; the user is asked whether the guides should win here.
- **Scorch (0.3.8-m3):** its long-fight value comes from Improved Scorch's Fire Vulnerability (5 stacks), a talent's trigger, not Scorch's own row; `tools/import_learn.py` reads that debuff's row for Scorch (TRIGGERED), still the sim's numbers.
- **Version:** 0.3.4-m3 is already the D-019 package, so the Paladin, Warrior and Rogue situations part is 0.3.7-m3. Druid (0.3.5-m3) and Mage (0.3.6-m3) were built before D-020; they get situations next, then Warlock (paused, its importer work kept aside) and the other classes are built with situations from the start.
- **Fight-length test:** running the level 60 lists at 25 s and 180 s needs the WoWSims Go sim, which runs on the user's PC. It ships as a script for that PC. Until its results come back, the "long fight only" mark comes from the lists themselves: a spell the list casts only while the fight has more than a set time left (its `remainingTime` conditions). That is sim data, labelled sim, and the PC run checks it.

## D-021 (2026-12-20): the long-fight rule judged by class fight length; guides win when two agree

The user's words:

"Bane of Agony: the guides win. Refine the D-020 long-fight rule instead of following it blindly:
1. Judge a spell by its value per mana and per global cooldown over this class's expected fight length in that situation and level, not a flat 25 s. Take fight lengths from our leveling model (kill_s), and from E-19 data when it exists. Confirm Bane of Agony's tick pattern from WoWSims and state the share of its damage that lands in the class's Questing fight.
2. When two independent guides agree on a step and the rule disagrees, keep the guides' step, mark it in the report, and recheck the rule's input for that class. Apply this to Bane of Agony and recheck Siphon Life and Corruption the same way.
3. Re-run the rule for Druid, Mage and Warlock with class fight lengths; report any step that moves.
Warlock group steps: Dungeon: boss uses the sim list. Add group behaviour (wait for the tank, don't pull aggro, Fear alone only, Soulstone) from a sourced general dungeon guide. If none is usable, say so in the step's reason rather than leaving the situation thin. No invented advice.
Hold Hunter until I've tested 0.3.8 in game; I'll send results for Paladin, Warrior, Rogue and Druid first. Fix those before part 7. Usual rules: regression tests, code audit, package blocks, compact reports, one-line replies."

### Claude, within D-021
- **Fight length:** the existing leveling model covers only Retribution, so `tools/levelsim/fightlen.py` adds a small caster model of our own for Druid (Balance), Mage and Warlock. The Questing fight is a normal mob of your level (WoWSims CreatureStatsByLevel health) killed by the class's filler (base damage at the trained rank, cast time, 96% hit), with no spell power, pet, wand or talents. It is an upper bound on real fight length; E-19's measured fight seconds per level replace it when given (`--e19`).
- **Dungeon: trash** uses the Questing fight length until there is dungeon data.

## D-022 (2026-12-20): wands for casters

The user's words:

"Wands (casters):
1. Steps: keep the Mage and Warlock wand steps. Priest must have them from the start: Shadow Word: Pain, then wand while mana lasts, the early-level pattern the guides describe (cite them). Each wand step says when (after the opening spells, or below a mana level the guides give). No numbers that no source gives.
2. Talents: Wand Specialization (Mage and Priest trees, WoWSims 784897e) becomes a variant. With it, the wand step moves up, and the D-019 note can recommend it.
3. D-019: when a class that can use a wand has none equipped (read the ranged slot, proven by a probe check), the note says "You don't have a wand yet; your steps would use one to save mana. Get one." No item names unless a guide gives them.
4. Leveling sim: add a wand as a no-mana filler (wand DPS by level from the M5 gear estimate; Wand Specialization's bonus from WoWSims). The rotation decides between spells and the wand on mana per kill, so rest time drops. Show Mage and Warlock before and after.
5. Tests: a Priest at 10 gets the wand step; a caster without a wand gets the "get one" note; a Druid or Shaman never gets a wand step; Wand Specialization picks its variant."

### Claude, within D-022
- **Priest:** Priest is not built yet (D-015 order: Hunter, then Priest; D-021 holds Hunter). Its wand steps, its Wand Specialization variant and the Priest test are written into the Priest part from the start. This part builds the wand reader, the note, the variant for Mage and the sim side.
- **Wand DPS by level:** M5 (the gear estimate) is not built. Its first piece is added here: a typical wand's DPS by level, from the wands in WoWSims' item database (`assets/database/db.json`, MIT; required level and DPS only), labelled sim.

## D-023 (2026-12-20): build the rest of the add-on without waiting for tests

The user's words:

"Correction: building the full add-on is approved. Go on with Hunter, then Priest and Shaman, without waiting for my tests. I'll send in-game results as they come; fix them before the next part you start."

### Claude, within D-023
- This replaces D-021's "Hold Hunter until I've tested 0.3.8 in game". Each part still gets its package block, compact report, regression tests and code audit. When in-game results arrive, they are fixed before the next part starts.

## D-024 (2026-12-20): Flame Shock and Earth Shock share a cooldown

The user's words:

"Flame shock is good for enhancement, it shares a cooldown with earth shock though so if a mob that's being fought casts spells that need to be interrupted it should be left off, and earth shock used to interrupt"

### Claude, within D-024
- Flame Shock stays in every Shaman situation, and the Shaman stays out of the fight-length model (the 0.3.12-m3 question).
- The Flame Shock steps (Enhancement and Elemental) say to leave it off an enemy that casts spells and keep Earth Shock ready. The Earth Shock steps say to save it for each spell, because the Shocks share one wait. This applies to Elemental too, because the shared wait is the same for every spec.
- ClassIntel can't tell in advance whether an enemy casts spells, so the steps say it in words; nothing is auto-picked from it.

## D-025 (2026-12-20): the leveling model for every class, by level band

The user's words:

"Build the leveling model for every class, by level band (D-025). Start with levels 1–9 for all 9 classes: no talents, few spells.
1. Shared core plus one kit per class: spells and ranks by level (from Learn.lua and WoWSims spell rows), the resource (mana, rage, energy, combo points), shared cooldowns (e.g. Shocks), and a simple pet model (Warlock Imp now; Hunter pet from 10).
2. Ways of playing compared per class, scored by seconds per mob (kill, rest, travel, deaths), for 1 and 3 mobs, with gear as an input (weak, typical and good weapon or wand). Use the wand rules from D-022. Include your three Enhancement options when Shaman reaches the bands where they apply.
3. Into the steps: a way of playing goes into a step (labelled sim) only if it wins at every gear level; if the winner changes with gear, say so in plain words. Until a band is calibrated, its sim steps stay off, and the guide steps (and the D-024 rule) stand.
4. Calibration per band: E-19 records kill time, rest time and deaths. I'll level new characters of each class through 1–9 and send the file. Fit mob damage and drink rates to that data, and report the model's error per class before using it.
5. Then expand: 10–19 (talents start; search only within the band), then 20–29 and so on, each band calibrated before the next. The Ret level 60 check becomes the 50–60 band's check.
6. Compute: the runs happen on my PC with the pause and resume script. Give me a per-band run command and a time estimate.
Usual rules: regression tests, code audit, compact reports, one-line replies. Keep building the add-on classes alongside this."

Added while it was being built (the user's words):

"Are we going to see what weapon imbues work best for shaman, based on weapon speed I think there's a difference right?"

"Well windfury isn't available in the 10-19 band so don't do that"

"what imbues are available in the 1-9 band"

"For warrior can we tell how many stacks of sunder (when they get it) is ideal? For mage whether they should use frostbolt or fireball (maybe depends on cast speed at lower levels?) Just want to make sure we're covering all the scenarios. Druid 1-9 they're caster so how much they should wrath and moonfire, vs just thorns and melee, etc. Hunters if we should assume their playstyle will be to kite and use shot timers to know when to stop and shoot until they get a pet. Priests probably need to just smite and shadow word pain until they get a wand, because they can't melee very well."

"Oh and what each ranged class should do if a mob gets into melee range should be discussed in the how to play"

### Claude, within D-025
- **E-19 fix:** the leveling log was account-wide and was wiped on every probe version. Schema 2 keeps it per class and across versions (the old rows move to `legacy`), and adds travel time, tough fights and the spells cast per level, so the fit can tell which way the character was played.
- **Band 1 has no talents:** talent names in Learn.lua are left out of the kit below level 10.
- **Imbues:** in 1–9 the Shaman has only Rockbiter Weapon (Rank 1 at 1, Rank 2 at 8; on Forever it adds flat attack power). Band 2 compares Rockbiter with Flametongue Weapon (from 10) at three weapon speeds; Frostbrand joins at 20 and Windfury at 30. No imbue is ever offered before its learn level.
- **Scenarios in band 1:** Mage Fireball only against Frostbolt (its slow is modelled) and Fire Blast mixes; Druid Wrath, Moonfire then Wrath, two Wraths then melee, Thorns then melee; Hunter with and without kiting (Concussive Shot from 8); Priest Smite, Shadow Word: Pain then the wand, Smite with Pain, with Power Word: Shield. Warrior Sunder stacks (Sunder Armor at 10) and the Hunter pet come in band 2.
- **Ranged classes in melee:** a "when an enemy reaches you" step per ranged class (Mage, Warlock, Priest, Hunter, caster Druid), sourced from the guides or the sim; queued as the next add-on part.
- **No step from the model yet:** no band is calibrated, so nothing is exported to the add-on; a test checks this.

## D-025 follow-up (2026-12-20): verdict wording and shared calibration

The user's words:

"Band 1 script run on my PC (0.3.14-m3, 12 cores): every step exited 0; 81 class levels in 81.0 s. No E-19 fights yet (expected; the leveling characters aren't played yet). Wording nit: when all three gear levels give the same winner, the verdict still says "it depends on your weapon" and repeats it (Paladin and Mage one enemy, Warlock three enemies). Say the winner once and "at every gear level" instead, and when only one gear level differs, name just that one. Add a test.
Band calibration question: which fitted settings are shared across classes (mob damage by level, drink and food rates, travel time) and which are per class? Fit the shared ones from every class's fights in a band, so later bands can be calibrated from the characters I actually play, not a full set of nine. Per band, report how many fights each setting needs before it counts as calibrated, and which classes still lack enough data."

### Claude, within the D-025 follow-up
- **Shared** (fitted from every class's fights together): enemy damage by level, drink rate, food rate, travel time. **Per class:** its way of playing and its spell and weapon math (`dmg_mult`).
- **Enemy damage** is fitted from the health lost in each fight. Rest time alone can't tell enemy damage from food speed, so E-19 now also records health lost and mana used per fight (0.3.15-m3).
- **Food rate:** until a Warrior or Rogue has rested 20 times in a band, food is taken as fast as drink, and the report says so.
- **Needs per band:** 30 trips, 40 fights with health readings, 20 rests by classes with mana, 20 by Warrior or Rogue, and 30 fights per class.

## D-026 (2026-12-20): how talents get validated (Phase 0, docs only)

The user's words:

"D-026: how talents get validated (Phase 0, docs only; no code until I approve).
1. Split calibration from talents: state which settings calibration fits per band (shared: mob damage by level, drink and food rates, travel time; per class: spell and weapon math) and confirm that a talent build is scored only through those. Say what talent effects can't be checked that way.
2. Per band, after calibration: run the talent-order search on my PC (overnight, pause and resume). Compare the winners with the Method and Warcraft Tavern builds for that band. Write a table per spec: agree / disagree, and for each disagreement, whether it's a model gap or a likely real find, with the reason. Propose up to 3 in-game A/B tests per band for the disagreements (two builds, a few levels each, what E-19 must show).
3. Community data (design only): opt-in, off by default. What E-19 records for it: class, level band, talent build, kill time, rest time, deaths, situation; no names, GUIDs, account or realm. How players submit: add-ons can't send data, so a manual upload of the saved file (web page, Discord channel or a small uploader). A stripping step run before anything is kept, with a test. A plain privacy note for the in-game opt-in and the CurseForge description. How submissions are checked for junk or tampering, and how the fit weighs them. Note any Blizzard add-on policy limits that apply.
4. Effort and order: what's needed for band 2 (talents start at 10) and what can wait until after a public release.
Usual rules: compact report, one-line reply."

### Claude, within D-026
- The plan is in Talent_Validation_Phase0.md. No talent-search or community-data code is written.
- The Blizzard policy notes are from memory, not checked against the current texts; they are marked so.

## D-027 (2026-12-20): D-026 approved, with limits

The user's words:

"D-026 plan approved, with two limits:
1. Band 2 work is approved now: E-19 records the talent loadout per level, plus the model and comparison steps for 10–19. The community upload stays design-only until after a public release; nothing that collects or accepts other players' data gets built before then.
2. Policy, checked: Blizzard's UI Add-On Development Policy (us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) has 8 rules (free, visible code, no harm to realm or game performance, no ads, no in-game donation requests, "T" rating, Terms of Use apply, Blizzard may disable functionality) and nothing on data collection or privacy, so a manual export of the player's own saved file is consistent with it. Replace the "as far as I know" line with that and the link. Still open before any public opt-in: WoW Forever's own terms and Blizzard's privacy terms.
3. Performance: add a test or measurement of E-19's cost per fight (memory and CPU at combat end), and keep its saved data bounded (a cap per class and band, with the oldest dropped).
Usual rules: regression tests, code audit, package blocks, compact reports, one-line replies."

### Claude, within D-027
- **Build per fight:** each fight is counted under its talent build: node IDs and ranks only, read on login, on a talent event and on level up. A fight's start and end make no talent calls.
- **Bounds:** at most 8 builds per class and band; the build used longest ago goes, with its rows. Level rows are fixed counters, the recent-fights log is capped at 30, and spells cast are capped at 60 IDs per level.
- **Cost:** in the test client, a fight costs about 0.05 ms, and 3,000 more fights at one level and build add nothing to the saved data. Both are tests. A test client is not the game, so the in-game cost is not measured.
- **Order:** part 1 is this probe change (0.3.16-m3). Part 2 is the band 2 model and the comparison steps.

## D-028 (2026-12-20): sim first, play data later; movement in the leveling model

The user's words:

"Change to D-025 point 3: sim first, play data later. Band results may reach How to play now, labelled "sim", under these rules:

1. Source what the game data gives: water and food restore rates by level from item data (the WoWSims item DB or CMaNGOS item and spell rows), replacing the placeholder `drink_per_sec` and `eat_per_sec`. Mob damage stays on CreatureStatsByLevel with multiplier 1.0 until E-19 says otherwise.
2. Assumptions get a sensitivity check: travel time per mob and pull size. Run each band at low, middle and high values. A winner counts only if it wins across that range and at every gear level; otherwise "no clear winner", and the guide steps stand.
3. Guide check before showing: per D-026, compare each sim winner with Method and Warcraft Tavern for that band. Agree: show it as sim. Disagree: keep the guide step, and list the disagreement for my in-game check.
4. E-19 stays the refinement: when play data arrives for a band, fit the multipliers, re-run, and report what moved.
5. Run band 1 this way now and give me the run command. Then band 2 with talents (search within the band).

Usual rules: regression tests, code audit, package blocks, compact reports, one-line replies.
Your steps when Code is done"

Then, in the same turn:

"6. Movement (travel time per mob): travel = distance between pulls ÷ run speed, so movement effects lower seconds per mob. Model, from WoWSims spell and talent data (or game data where WoWSims has none; record the source):

* Passive speed: Pursuit of Justice, Feline Swiftness, and any Forever speed talents.
* Forms and aspects used between pulls: Aspect of the Cheetah (count the daze risk, e.g. off when travelling near mobs), Ghost Wolf, Travel Form, Cat Form, with the cast's mana and global cooldown.
* Cooldowns: Sprint, Dash, Blink, and their improving talents, as distance saved spread over the pulls between uses.
* Mount level on Forever: check it (game data, or a probe check of the riding trainer), and apply mount speed from that level for every class.

Score them through the travel sensitivity range (low, middle, high distance per pull); a speed talent is recommended only if it wins across the range. The talent search must include movement talents so they no longer score zero. Add a probe check (E-23): record time spent moving out of combat and the speed buffs active, to calibrate distance per pull from play later. Tests: a speed talent lowers seconds per mob only through travel; Cheetah's daze case; mount level switches travel for all classes.
7. Availability: a movement effect counts only from the level the player can actually have it:

* Trainer spells (Sprint, Dash, Blink, Aspect of the Cheetah, Ghost Wolf, Travel Form) from their learn level in Learn.lua, rank by rank.
* Talents (Pursuit of Justice, Feline Swiftness, the improved-cooldown talents) only once the tier is reachable with the points available at that level (points = level − 9, tier gates).
* Mounts from the Forever riding level only.
* Test: none of them lowers seconds per mob a level before it's available.

8. Talents compete on one score: a movement talent costs a point that could go into damage, survival or regen. The talent search scores every build on the same total, seconds per mob (kill + rest + travel + deaths), so Pursuit of Justice wins only if its travel saving beats what that point would save elsewhere at that level. It must also hold across the low, middle and high travel range. Report per band: where a movement talent was picked, what it beat, and by how many seconds per mob. If the pick flips within the travel range, say "depends on how far you travel between pulls", and don't recommend either."

### Claude, within D-028
- **Food and water:** from WoWSims's Drink and Food spell rows (base points restored every 5 s). A tier counts from its Drink row's SpellLevel, which may run behind the item's own level; that is flagged in the report.
- **Ranges:** travel 42 / 84 / 168 yards between pulls (6 / 12 / 24 s at 7 yards a second), pull sizes 2, 3 and 4 for several enemies. Both PLACEHOLDER until E-19 and E-23.
- **Movement sources:** speed, duration, cooldown, cast and cost from the WoWSims rows (sim). Travel Form's 40% is from its tooltip (game), because its row holds no speed aura. Cat Form gives no speed. Feline Swiftness and Improved Blink are not in Forever's trees. Improved Sprint only removes snares, so it saves no travel. The mount at 40 and 60% is the classic rule, PLACEHOLDER until E-23 sees the first level on a mount and the riding trainer's level.
- **Not stacking:** speed effects take the highest, as in the game; Pursuit of Justice also adds to a mount.
- **Talent search (point 8):** the one-score search is band 2 work. Band 1 has no talents, so it has no movement talent to report.

## D-029 (2026-12-20): band 2 (10–19), and guide claims tested at their thresholds

The user's words:

"Bug fix 49eda54 verified (all Python and Lua tests pass). Note: my PC has 0.3.16-m3 installed, not 0.3.17; I'll install 0.3.17 next. Now build band 2 (10–19), sized for an overnight run on my PC: the talent search on seconds per mob with movement talents included (availability by level and tier, competing with every other talent on the one score), the Warrior's Sunder stacks, the Hunter pet, and the Shaman's Rockbiter against Flametongue at three weapon speeds, then the guide comparison per spec. Give me a run estimate (12 cores, 10 workers, low priority), and an -All option that runs every built band in order with pause and resume. If band 2 for all 9 classes takes well under 5 hours, use the spare time for sensitivity (more travel and gear points), and say which. Usual rules: regression tests, code audit, package blocks, compact reports, one-line replies."

"D-029: test guide claims at their thresholds.
1. Shaman imbues first (from Forever and Classic guides; claims and quotes are in my notes):
• Icy Veins Forever: Rockbiter before 30, Windfury after (Forever Windfury: 20% chance per swing for two extra hits).
• Method Forever: Rockbiter with 2H or 1H+shield.
• Mobalytics Forever: Rockbiter on 2H, Flametongue on 1H+shield.
• Classic player tests: Rockbiter beats Windfury at 2.9 speed and above; Frostbrand beats Flametongue at 2.7 and under; Flametongue's DPS is about flat across speeds; Windfury overkills on slow 2H while leveling.
• Sweep weapon speed 1.5–3.8 in 0.1 steps, 1H+shield and 2H, at levels 10, 20, 30, 40, 50 and 60 (each imbue only from its learn level), with and without Elemental Weapons (Forever values from WoWSims data), one enemy and several, scored on seconds per mob (so overkill counts).
• Report the crossover speeds with ±0.1 detail, and each guide claim as agrees / disagrees / depends, with numbers.
2. Then every class: search the Forever and Classic guides (Method, Warcraft Tavern, Icy Veins, Mobalytics; our own words, no copied text) for stated thresholds: weapon speed or type, a level where a spell overtakes another, a mana or health point to switch. List them, test each at its stated value ±0.1 (or ±1 level), and sweep where the guides disagree.
3. Use it to fill the overnight run if band 2 alone is well under 5 hours. Say how long each part takes.
Results reach How to play only under D-028: wins across gear, travel and pull size, and agrees with the guides; otherwise the disagreement goes on my in-game check list."

### Claude, within D-029
- **Spare time:** band 2 is about 2 h on the user's PC, well under 5 h. The spare time goes to 5 gear points (poor to great) and 5 travel points (21 to 252 yards), 8 search iterations a build instead of 2, rescoring the 5 finalists of each search over every gear × travel × pull-size point at 16 iterations, the imbue sweep at 16 iterations × 20 pulls, and the threshold checks.
- **Bug found:** Heroic Strike was paid twice (when queued and when the swing landed). Fixed; band 1 Warrior scores moved about 1–2%, every other class is unchanged (checked score by score against the old code).
- **Talent effects** are read from WoWSims's talent rows (spell-mod ops, matched by class flags within one spell family). Scripted talents (A_DUMMY and the like) are listed as not modelled, with the reason, and score exactly as if not bought.
- **PLACEHOLDERs:** pets (Hunter pet and Voidwalker damage, health, revive), the one-hand-and-shield weapon (77% of a two-hander's DPS, shield armor 20 × level, half of blocks counted), and Furor's rage (guide). All wait on E-19.
- **Frostbrand** uses 9 procs a minute from its top rank for every rank, as WoWSims does (label sim).
- **Guides:** Icy Veins and Mobalytics refused automated reads (403), so their claims are tested only as the user quoted them; no text from them was read. Method and Warcraft Tavern Forever give no weapon-speed numbers and no mana or health switch point.
- **No movement talent** is open in 10–19 (Pursuit of Justice tier 3 and Improved Ghost Wolf tier 4 open from 20), so band 2 reports none picked; they are in the search from 20.
- **Imbue sweep:** every imbue at one level, weapon and pull size shares the same random draws (common random numbers), so a gap is the imbue, not the dice; the first run without that flipped winners every 0.1 s. Speeds within the tie margin are reported as a tie. The sweep now keeps one worker pool for the whole run (it was reloading the WoWSims data, about 13 s a worker, at every chunk).

## D-030 (2026-12-20): the fight model's missing pieces, and Windfury against Rockbiter

The user's words:

"Band 2 verified (`47345e9`; all Python and Lua tests pass). Before more overnight runs:
1. The three-enemy deaths look like a model gap, not calibration. Mob damage is game data (CreatureStatsByLevel, multiplier 1.0). Check the model has, from game data: player armor reducing melee, mob miss and the player's dodge, parry and block by level, self-heals (Paladin, Shaman, Druid, Priest) and their mana, crowd control and slows (Frost Nova, Fear, Hamstring, Earthbind), staggered mob arrival, and health or mana potions as an option.
   * Sanity check: a level 15 Warrior, Paladin and Mage against 2 and 3 same-level mobs. The guides treat 2-mob pulls as normal for several classes. Report health over the fight and what kills them.
   * Report which of these were missing.
2. Shaman Rockbiter beating Windfury at 40–60: list what the model's Windfury lacks against WoWSims' Forever implementation (proc chance, extra attacks, Elemental Weapons +40%, attack power per weapon speed) and fix it before it goes on my in-game list.
3. Keep the three in-game A/B tests (Hunter pet, Druid Bear Form, Warrior Deflection first). I'll do them as I level.
Usual rules: regression tests, code audit, compact reports, one-line replies."

### Claude, within D-030
- **Missing:** the enemy's hit table (miss, crit, your dodge, parry and block), cast heals with their cast time, crowd control, enemy debuffs, staggered arrival and potions. Armor was there, with placeholder values per level. Hamstring, Earthbind, Wing Clip and Entangling Roots stay unmodelled, because the model's enemies stand and fight; each has its reason listed.
- **PLACEHOLDERs:** base dodge 5%; the parry levels (Warrior 6, Paladin and Hunter 8, Rogue 12); the share of a blocked hit stopped (half); the root and fear caps (5 s and 8 s); enemies arriving 3 s apart; gear Strength. All wait on E-17 and E-19, or on M5 for gear.
- **Potions** are an option, off by default, so scores stay comparable until the user says leveling should count them.
- **Windfury:** no bug in the imbue math; it matches WoWSims. What was missing: procs from melee abilities, Stormstrike, Flurry, and gear Strength. With those, Windfury overtakes Rockbiter at about 900–1,300 attack power at 50–60, so the guide claim reads "depends on gear". The sweep's Enhancement build is our own order (MODEL), not a guide build.
- **Old quirk kept:** after the last kill the old loop could start one wasted cast. It is kept so band 1 still matches the d028 scores exactly with the d030 options off, and is noted for its own fix.

## D-031 (2026-12-20): the enemy damage source, the Mage's casts, and player health

The user's words:

"D-030 sanity check, run with my levelstats (8492dfd, WoWSims 784897e, level 15, 60 fights a case). With two enemies 3 s apart: Warrior (329 HP) dies 100% with 0 kills, survives half up to ×0.58; Paladin (311 HP) dies 38% (15% with a potion), ×0.97; Mage (252 HP) dies 100% with 0 kills even with Frost Nova holding both for 10 s, ×0.35. With three enemies, all die 100%.
Check the mob damage source before more runs: WoWSims uses CreatureStatsByLevel as the base for Hunter pets, summoned guardians and the Onyxia adds (hunter/pets.go, common/shared/item_guardians.go, encounters/onyxia_ai.go), not as average quest-mob melee. Compare its level 10–20 AutoAttackDps with normal, non-elite quest mobs' melee damage from CMaNGOS creature_template (min/max damage, attack time, damage multiplier, armor; median by level), used locally like the levelstats file and never committed. If it's a guardian base, switch the mob damage to the quest-mob figures (label the source), rerun the sanity check, and report both.
Also check the Mage: 0 kills in 17 s at level 15 against 385-health mobs. List its casts and damage per cast for one fight, and compare them with the spell rows."

"Bigger than mob damage: player health is about 2–3× too low. My probe recorded real max health: Human Warrior 13 Prot 783 and Tauren Warrior 13 586 (stats, reason "trainer"), and Undead Priest 19 882. The model gives a Human Warrior at 13 288 (basehp 118 + Stamina 35, Classic formula, no gear). Gear Stamina can't explain +495 at 13, so Forever's base health or the health per Stamina likely differs from Classic.
• Add to the probe: UnitStat Stamina (base and from gear separately), UnitArmor (base and effective), UnitHealthMax with no gear, if one test character can strip their gear, and the same for mana and Intellect.
• Fit base health and health per Stamina by class and level from those records. Use the recorded values as the check until then.
• Then rerun the sanity check at 13, 15 and 19 with health matched to my characters, and report how much of the deaths health explains before touching mob damage. Armor stays a placeholder until M5; say how sensitive the deaths are to it (±50%)"

### Claude, within D-031
- **Not a guardian base:** WoWSims treats CreatureStatsByLevel as the game's per-level creature base, with a class mod from ExpectedStatMod (Warrior-class creatures 1.0, Paladin-class 0.93; EV-0303). 84% of CMaNGOS's normal level 10–20 spawns are Warrior-class, so mob damage stays on it at 1.0. Both CMaNGOS readings are reported for comparison only. CMaNGOS data is read in a scratch folder and never committed.
- **CMaNGOS's swing formula** (BaseDamage + AP/14, no attack-time factor in UpdateDamagePhysical) is ambiguous between per swing and per second, so it can't be the source until E-19 says which.
- **Health:** the user's 3 records are kept in the sim tools as `RECORDED_HP` (class, level, health: no names). The model uses them where it has one and otherwise scales by their ratio, as PLACEHOLDERs (`hp_at`, `hp_mult`), until the new E-17 fields allow the fit. `armor_mult` is the ±50% check.
- **Gear Stamina** is read from the worn items' stats, because UnitStat's base includes gear. A record with `noGear` gives health and mana with no gear.

## D-032 (2026-12-21): the probe crash on secret stats (0.3.19-m3)

The user's words:

"Probe crash on login (0.3.17; the same code is in 0.3.18): `Run.lua:225: attempt to perform arithmetic on a string value` in `RecordStats` (from `RunAll`, on login). Paladin 60 Ret, form 2 (Retribution Aura). The saved no-form record `PALADIN:Scourge:60:spec Retribution:cfg812827:form0` (v 0.3.1-m3, reason "form") holds `"secret"` for every UnitStat field, meleeCrit and dodge. So `vsNoForm` subtracts a string.

* Fix: in `vsNoForm`, and anywhere else that does arithmetic on saved or live values, check that both sides are numbers, and record "secret" otherwise.
* Never save a record whose stats are secret, or mark it and don't use it as a base; on the next safe read (out of combat), replace it.
* Audit: find every arithmetic on probe values or saved values in the probe and in ClassIntel, and test each with secret strings and secret-value stubs.
* Note in the API facts: UnitStat, crit and dodge calls can return secret values on Forever (seen in a 0.3.1 record, reason "form"); find out when (in combat?) with a probe check.
* Put the fix in 0.3.19-m3, which replaces 0.3.18. Add a test with the old record shape above."

### API facts (D-032)
- `UnitStat`, `GetCritChance` and `GetDodgeChance` can return secret values on Forever: a 0.3.1-m3 no-form Paladin 60 record, reason "form", held "secret" for every UnitStat field, melee crit and dodge [user]. When it happens (in combat, or on a form change) is not proven: E-24 logs it.

### Claude, within D-032
- **Mark, don't drop:** a read with secret stats is saved only where no record stands yet, marked `statsSecret` with `secretFields` and `inCombat`, so E-24 has evidence. It is never the no-form base and never replaces a plain record; the next plain read replaces it. "Plain" is the test rather than "out of combat", because a plain read is what is safe to use, wherever it happens.
- **One guard per add-on:** `NS.num` (probe) and `P.Num` (ClassIntel) give a plain number or nil; `NS.diff` gives a difference, "secret" or "n/a". Every `tonumber` on a game or saved value now goes through them (28 in the probe, 11 in ClassIntel), and the game clock in the leveling log too. ClassIntel's saved values are written only from guarded numbers.
- **The stats record runs under pcall:** if it fails, the run is still saved and `E17.recordError` holds the error.

## D-033 (2026-12-21): Forever's health formula, buffs on stats records, the no-gear key, 1.60.2 PTR readiness (0.3.20-m3)

The user's words:

"Health formula settled from my records (0.3.19 stats): Forever max health = basehp + 20 + 15 × (Stamina − 20), × racial (Tauren 1.05), + flat buffs. It fits exactly:

* Tauren Warrior 13 (Stamina 48): 585.9 → 586.
* Paladin 60 Ret, Stamina 244 / 268 / 363: 4,761 / 5,121 / 6,546 (basehp 1,381).
* Human Warrior 13: 723 no gear and 783 geared (Stamina 39 and 43), each including +300 from Might of Stormwind, a Forever world buff (+300 health, 15% haste, 10 mana per 5 s) the player had. The 4 extra Stamina on the naked reading is Power Word: Fortitude.
* Basehp values are the CMaNGOS Classic ones; only the per-Stamina value differs (15, not 10).

1. Use this in the model (replace the recorded-health scaling) and rerun the sanity check at 13, 15 and 19.
2. Add a probe field listing the player's active buffs (name and spell ID; world buffs flagged) with each stats record, and mark readings taken with health or Stamina buffs, so fits can strip them.
3. Check mana the same way: basemana + Intellect, likely 15 per Intellect above 20 in Classic; verify against my Paladin and Priest records and report the fit.
4. Still fix the record key so no-gear readings aren't overwritten.
5. 1.60.2 PTR readiness (D-033). I have the 1.60.2 PTR client. It installs to `C:\Program Files (x86)\World of Warcraft\_classic_beta_` (flavor file: `wow_classic_beta`; executable `WowT.exe`), not `_forever_`. ClassIntel isn't installed there yet, and it has no WTF folder until my first login.
6. Change both tocs to `## Interface: 16001, 16002`, so one file loads on live and the PTR. Make sure the build tool and tests accept a multi-version Interface line. Package it as 0.3.20-m3, together with the health formula, buff recording and record-key fixes from my last message.
7. Check the 1.60.2 patch notes, and whether WoWSims Forever has a 1.60.2 commit. List every spell, talent, rank or API change that touches ClassIntel's data (My kit lines, Learn.lua, How to play steps, talent branches, imbue and movement data), and add a probe check for any API change you can't confirm from sources.
8. Give me PTR test steps: a probe run (`/cicheck`), and a click-through of Home, My kit, How to play and Trainer on two classes. Add the PTR folder to the install docs.
9. No CurseForge release until the PTR test passes and 1.60.2 goes live.

Usual rules: regression tests, code audit, package block, compact report, one-line reply."

The user's second message (sent while this was built):

"PTR 1.60.2: I tested 1.19.3 on the 1.60.2 PTR client (interface 16002) and everything worked: set toc to "## Interface: 16001, 16002". Also diff the 1.60.2 API docs against 1.60.1 for every API the addon calls, and list any that changed or were removed, with the guard used. No sims."

### API facts (D-033)
- Forever max health = (basehp + min(Stamina, 20) + 15 × (Stamina − 20)) × race share + flat buffs [user, 0.3.19-m3 records]. basehp is CMaNGOS Classic's. Might of Stormwind (Forever world buff) gives +300 health.
- Mana: the Classic rule (basemana + min(Int, 20) + 15 × (Int − 20)) × race share is **not checked on Forever yet**: this session has no Paladin or Priest mana record. `tools/levelsim/fit_stats.py` checks it from the user's file.
- 1.60.2 API: the Warcraft Wiki's Patch 1.60.2/API changes page (community summary, 1.60.1.71139 against 1.60.2.71567) changes or removes none of the 87 functions and 17 events ClassIntel and ClassIntelCheck use. `UnitFullName` and `UnitNameUnmodified` now return secret values; neither is used.
- 1.60.2: Blizzard's PTR post (15 December) gives no change list. A datamined list (foreverchanges.pro, PTR build 1.60.2.71567, 19 December) reports Sunder Armor and Expose Armor sharing one effect, "Sundered Armor", and Bastion limited to physical damage. **Not confirmed**: E-25 checks the debuff in game. No add-on API change is reported anywhere. WoWSims Forever has no 1.60.2 commit (its game data is 1.60.1.71542 as of 21 December).

### Claude, within D-033
- **Mark, don't drop, buffed readings:** each stats record keeps its buff list and `buffed` (a health, Stamina or world buff on). Buffs are matched by spell ID where known, else by English name; Might of Stormwind's ID is not in our sources, so it is matched by name until a record shows its ID.
- **The no-gear key:** `:gearnone` / `:gearworn` ends every stats key. A secret record under the old key goes on the next plain read; a plain one stays under its old key.
- **Sanity grid gear:** +4 Stamina from gear (the user's Warrior 13: 43 against 39), not a per-level guess.
- **No data change for 1.60.2 yet:** our Sunder Armor and Expose Armor lines state no numbers, and Bastion has no line. The Expose Armor dungeon step will need a note ("not when a Warrior keeps 5 Sunder Armor up") once the shared effect is confirmed and 1.60.2 is live: queued in TODO.md.

## D-034 (2026-12-21): WoWSims re-pin to fd91935; the damage side at level 15

The user's words:

"0.3.20 verified (9fe25e7, 430 Lua tests pass, both tocs list 16001 and 16002). There was no earlier PTR test; ignore "1.19.3". I ran `fit_stats.py` on my live file:

* Mana: 15 per Intellect above 20 fits exactly on all 8 Paladin records, so it's unchanged from Classic.
* Health fits exactly, apart from +300 (Might of Stormwind) on four records.
* Priest 19 (0.3.1 record, no buff list): +310 health and −60 mana against the formula. I'll take a fresh reading.

Move the WoWSims pin to its newest commit: re-run the importer and the talent-branch scan, report every rotation change against `784897e` (e.g. Arms Cleave at 30 rage, Fury Whirlwind before Execute) and which How to play steps move, and record it in THIRD_PARTY.md.
Next, the damage side: with health and mana right, find why the Warrior and Mage at 15 still die to two same-level mobs. Armor is still a placeholder; the probe now records real armor (Human Warrior 13: 630, of which 572 from gear). Use those records as the armor input, and list what else on the damage side is a placeholder.
Usual rules: regression tests, code audit, compact reports, one-line replies."

Claude, within:
- Pin `fd919354c16973308ebd32ae94fc11916dead020` (WoWSims master, 2026-12-21; licence unchanged). By file content, the only rotation change since `784897e` is Arms Cleave with 2+ enemies at 30 rage (was 40). Fury Whirlwind before Execute and the Paladin judgement swap are commits merged after the pin whose content was already in `784897e`; the D-033 report's list came from commit titles and overstated it. The talent-branch scan gives the same table. No How to play step moves: our Cleave step names no rage figure.
- Mana rule recorded as fitted on Forever (the user's 8 Paladin records). The Priest 19 0.3.1 record is left out of every fit until the fresh reading.
- Armor: gear armor per level fitted from the user's record (mail 572 / 13 a level), plus 2 x Agility (the record's other 58 = 2 x 29). Cloth and leather keep a third and two thirds of mail: PLACEHOLDER until a record exists. Model d034-1.
- No new package: the add-on's data changed only in the pin text and the Arms file's sha256; the next package carries it.

## D-035 (2026-12-22): the tied Warrior ways, 0.3.21-m3, and BiSIntel's lessons

The user's words:

"Re-pin verified (c5da4f6, 430 Lua tests pass). Three things:
1. The Warrior bug you found isn't in the report: "every Warrior way takes exactly 22.9 s against one enemy, including Heroic Strike, Rend and Thunder Clap". Find the cause and fix it before more sanity-grid work, since identical times mean the Warrior's abilities aren't changing its damage. Check every class for the same symptom (identical kill times across ways), with a test that fails if all of a class's ways tie exactly.
2. Version: the repo now builds a different zip (sha256 3c7f14a1…) under the same name 0.3.20-m3 as the one you sent (848f2c86…). Any change to a shipped file needs a new version: make it 0.3.21-m3, together with the Warrior fix. My PC still has 0.3.19 installed; I'll install 0.3.21 on live and the PTR.
3. Data: I'll /cicheck my Priest 19 (cloth), Rogue 19 and Druid 11 (leather), play the 10–19 characters to give you fights, and do the PTR test with 0.3.21.
Usual rules: regression tests, code audit, package block, compact report, one-line reply.

Lessons from BiSIntel to adopt now (its Docs/LESSONS.md and retros). Keep them light, no gate framework:
1. Input fingerprint per result: a hash of the levelstats CSV, the WoWSims pin, the model and the setup (gear, armor, enemies, travel), not just the model version. run_band refuses or re-sims any result whose fingerprint doesn't match.
2. Noise margin: measure the spread at 8 iterations. Any "way A beats way B" under twice that margin counts as a tie. Re-run the finalists at higher iterations before claiming a winner.
3. Common-sense checks before using results: ways with different abilities can't all tie exactly (the 22.9 s bug); a buff or talent with no effect in that situation shows about 0 difference; the default enemy's type triggers nothing (no Undead or Demon for Exorcism, no Beast bonuses).
4. Known-answer tests: each bug fixed becomes a permanent test with the right answer. Never move a failing test to make it pass.
5. Proof for "unchanged": a byte diff or a search of every file that reads it. (0.3.20 said no new package, but the zip changed.)
6. No overnight -All on placeholders: count first, pilot about 5%, and check the pilot makes sense.
7. No copying between races without proof (e.g. Tauren +5% health).
8. ClassIntel_Docs/LESSONS.md: for every miss, log its cause and the rule or test that now prevents that whole kind of miss.
Report which of these were already covered and what each one cost to add."

Claude, within:
- The 22.9 s: measured again, the Warrior's ways were not exactly equal; at 15 they were 22.88-22.93 s (0-0.2% apart), shown as 22.9 by my rounding. The cause is real: the model had no weapon damage range, so every swing hit for the same amount and kill time moved in whole swings, so most of what Heroic Strike or Rend added never showed. Fix: each weapon hit lands in 1 -/+ 0.30 of its average (the median half-range of WoWSims' 455 weapons up to required level 30, label sim).
- The check across every class found two more model bugs: Lightning Shield hit for Rank 7's 178 damage at every level (the first row of WoWSims' rank list), and the Shaman "Lightning Bolt to pull" way never cast Lightning Bolt. Both fixed with known-answer tests. Every Shaman sim result before D-035 is wrong.
- The band 2 golden test leaves out the two Shaman Bolt values: they were the bug's. Two tests changed setup, not their check: the Stormstrike exact-damage test runs with no weapon range (a new test checks the range), and test_d034's version check accepts later versions.
- 0.3.21-m3. The build now refuses a different zip under a version that was sent (Release/shipped.json), and `--diff` gives the byte proof.

## D-036 (2026-12-23): first 0.3.21 results, cloth armor, the Priest's missing fights

The user's words:

"First 0.3.21 results. PTR (1.60.2): 0.3.21-m3 loads and saves its login record on a Paladin 60 (4761 health, 3602 mana, same as live). Live: I didn't /reload after the install, so today's live data is 0.3.19. It includes one cloth reading: Dwarf Priest 11, armor 110 (74 gear + 2 × 18 Agility), health 342 (Stamina 32), mana 430 (Intellect 33). Use it to check the cloth armor rule. The Priest's 38 minutes of play saved no fights in leveling.recent (all 30 entries are older Paladin 60 fights); check whether low-level fights are recorded or being pushed out. The Priest 19, Rogue 19 and Druid 11 /cicheck readings are coming next."

Claude, within:
- PTR: 0.3.21-m3 loads on 1.60.2 and its health and mana match live (proven, game).
- Cloth armor: the d034 rule (MAIL / 3, 14.7 a level) gave 161 at 11 against the record's 74. Cloth is now 74 / 11 a level (game, one record). The 2 x Agility part fits. Leather stays a placeholder.
- The record against the health and mana formula: health 342 against 332 (+10), mana 430 against 490 (-60). The old Priest 19 record was +310 health (Might of Stormwind's +300, so +10) and -60 mana. Two Priest levels give the same offset: noted, not fitted; the Priest 19 reading will test it.
- The missing fights: `leveling.recent` was one list of 30 for every class on the account, so a level 60's fights push out a new character's. It is now kept per class (`byClass.<CLASS>.recent`), each fight names the probe version. The per-level counts (`byClass.PRIEST.byLevel`) were always per class, so they show whether the Priest's fights were recorded at all.
- Each fight-log handler ran inside a bare pcall, so an error left no trace. Errors are now counted with the last one and the version (`leveling.errors`), and E-19 says fail when the log has errors and no fights.
- 0.3.22-m3 (a shipped file changed).

## D-037 (2026-12-24): a weapon master's window, and "nothing to learn" with spells due

The user's words:

"Installed: 0.3.21-m3 on live and the PTR; 0.3.22-m3 not installed yet. Tests are underway.
On 0.3.21, live, a Dwarf Priest at 12 now records fights (`byLevel[11]` 3 fights, `[12]` 5 fights), with no Lua errors.
Bug: the Trainer page says nothing to learn at 12. `ClassIntelCharDB.trainer` holds only Daggers and Staves, both "available", so it was a weapon master's window. It replaced the class trainer list saved 21 seconds earlier.
But `Learn.lua` lists 7 spells due by 12 that aren't in `knownSpells`: Fade 586 (8), Lesser Heal 2053, Resurrection 2006, Desperate Prayer 13908 (Dwarf) (10), Inner Fire 588, Power Word: Fortitude 1244, Power Word: Shield 592 (12).
Fix both:

1. Only a class trainer's window may replace the saved trainer list (ignore weapon masters and other trainers).
2. "Nothing to learn" must never show while `Learn.lua` lists unknown spells at or below my level for my race.

Add regression tests for both. Ship it as 0.3.23-m3 with the D-036 changes.
Answers: the D-036 question is still no (the old missing fights were never recorded). The fights recorded fine on 0.3.21 today.
Apart from this fix, don't start anything new; wait for the in-game results.
Once 0.3.23 is ready, I'll put its test steps on the OneNote page. That includes a check that the Trainer page lists the Priest's spells before you visit the class trainer."

Claude, within:
- A class trainer is a window with at least one spell of the player's class (any rank, by spell ID or name, in Data/Learn.lua). No new game call is needed. A list saved before D-037 with no class spell counts as no visit.
- The spells due come from Data/Learn.lua: the highest rank at or below the player's level, not a talent, and for the player's race. Race spells are from WoWSims' Priest race table (label sim): Desperate Prayer and Chastise for Dwarves; Night Elf, Troll and Undead each have their own. They are shown before any visit, and added to a class trainer's list where the trainer didn't list them; the trainer's own row wins.
- The old missing fights were never recorded (the user's answer), so `leveling.errors` in 0.3.22+ is what will show a cause if it happens again.
- Tests: the test character knows only a few spells, so the tests written before D-037 turn the spells-due part off; the 5 D-037 tests use the real one.

## D-038 (2026-12-24): race and quest spells from the Forever pages; the class trainer's list wins

The user's words:

"0.3.23-m3 test on live (Dwarf Priest 12, Priest class trainer open). Screenshot result:

* The trainer offers 6: Fade 1, Lesser Heal 3, Resurrection 1, Inner Fire 1, Power Word: Fortitude 2, Power Word: Shield 2.
* ClassIntel's Ready now shows 10: those 6 plus Shadowfiend (level 1), Confounding Flash (10), Desperate Prayer (10) and Divine Grace (10). All 10 are labelled "game".

Bugs:

1. Race spells are incomplete. Confounding Flash and Contingency Plan are Gnome Priest spells, and Divine Grace and Feedback are Human ones; both showed for a Dwarf. WoWSims' race table missed them. Check every class's race spells against a Forever primary source (warcraft.wiki.gg "Priest abilities (Forever)" and the other classes' pages), not WoWSims alone.
2. Quest spells aren't trainer spells. Desperate Prayer, Confounding Flash, Divine Grace and Touch of Weakness come from quests at 10. Show them as "From a quest", never under Ready now at the trainer.
3. Shadowfiend 401977 at level 1 isn't a Forever trainer spell. Audit `Learn.lua` for IDs from other game versions and remove them.
4. The class trainer's list wins. After a class trainer window is seen, Ready now shows exactly what that trainer offers. Spell-list rows the trainer didn't show must not stay under Ready now.
5. Label rows by their real source: "game" only for what the trainer window showed, "sim" or "guide" for the spell list.

Add regression tests for each, including this exact Dwarf Priest 12 case (expect 6 Ready now plus Desperate Prayer as a quest spell), and ship it as 0.3.24-m3. The other 0.3.23 tests are still underway.
Apart from these fixes, don't start anything new; wait for the in-game results."

Claude, within:
- The nine Forever ability pages on warcraft.wiki.gg (read 2026-12-24) are now the source for races and how each spell is learned: `tools/data/forever_abilities.txt`, our own list of name, first level and source (no page text), imported into Learn.lua as `races`, `how`, `howRace` (one race learns it another way: Undead Paladins' Holy Light and Redemption by quest) and `from` (the pages give a later first level: Ferocious Bite at 32, not 24). Label guide. Race-only spells are on the Priest and Paladin pages only.
- The pages give no spell IDs, so IDs and rank levels stay WoWSims' (label sim).
- A spell the pages don't list is never shown as due. A spell from another game version's ID range (40,000 to 999,999, below Forever's own 1,000,000+) that the pages and talents don't list is left out of Learn.lua: 18 spells, Shadowfiend among them. Spells the pages list keep their ranks, even in that range (Victory Rush, Frostfire Bolt, Fire Nova): Forever uses those IDs.
- A spell known from the start (Lesser Heal, Smite) has its later ranks at the trainer, so only rank 1 is skipped.
- D-038 changes what two D-037 tests expected, by the user's decision: quest spells left Ready now, and after a class trainer visit Ready now no longer adds spell-list rows.
- Audit: the ideal-rotation note (D-019) also said "from your class trainer" for every spell, and could name another race's spell (a Dwarf Shadow Priest could be told to learn Shadowguard, Dark Sacrifice or Starshards). It now says "from a quest" or "from a book" and skips spells the player's race can't have.

## D-039 (2026-12-24): text review instead of screenshots; release 0.3.25

The user's words:

"Approved, in my words: "We don't need screenshots anymore if we can read things from logs. Cut a release unless there's important missing features."

1. Rules: replace A-8(f) with a text review. The test build saves every visible page's text, for my class, to ClassIntelCheck's saved file, and my Claude chat reviews that instead of screenshots. Record it with my words in Decisions.md and the standing orders. Also drop the "1.60.2 goes live" condition from D-033 (the toc already declares 16001, 16002).
2. Release now from PR #4 at `a27f26d` or later: choose the next release version (not `-mN`) and build it with `tools/build_package.py --release` (ClassIntel only). Run every test and every release check first. Roles and Gear stay hidden, listed as coming later under known issues. Don't merge to main; that still waits for my word.
3. Deliver: the release zip and its sha256, the changelog, the CurseForge description (features, how to use, what it does, known issues, the Discord link https://discord.gg/SzYfxM6sgV, no version history, no reload or restart talk), and a ready-to-paste Forever Intel Discord announcement.

The 0.3.24 on-screen checks all passed. Tell me only if something important is missing; otherwise go ahead."

Claude, within:
- The text review: `ClassIntel/UI/Review.lua` reads each ready page as shown (Home's lines, every line of My kit's list with its source, How to play once per situation, the footer) and puts the window back as it was; out of combat only. The probe saves it on `/cicheck` (and `/cicheck review`) as `ClassIntelCheckDB.review[CLASS]`, the newest per class, with version, race, level and spec, no names or GUIDs. The release zip holds the reader but not the probe, so it is never called there.
- Version 0.3.25 for both add-ons: 0.3.24-m3 (the build whose on-screen checks passed) plus the review reader. The release zip is `ClassIntel_v0.3.25.zip`; the test package `ClassIntel_pkg_v0.3.25.zip`.
- Nothing important is missing for a first release: every class has My kit, How to play and the Trainer section; Roles and Gear stay hidden (known issues). The CurseForge file type (alpha or beta) is the user's choice.

## D-040 (2026-12-24): owner role and lean docs

The user's words (plan request): "Release: 0.3.25 verified (both shas match, 453 tests pass). It goes to CurseForge as Beta; I upload it. The full release (1.0.0) comes after: the text review on one character per class, the PTR test of 0.3.25, and my approval to merge PR #4. The 0.3.25 test package is installed on live and the PTR.
Owner role and lean docs (owner, Dec 24). Plan first, apply after the current release is packaged.
Owner role: I give requirements, rulings and test results. You decide how to meet them, in the most efficient way, and prove it with tests. Don't ask me how to build something; ask only for requirements, rulings, approvals (merges, releases, new features, anything past an approved budget) and in-game tests.
Docs are for you, not for me: write them for machine use, terse, no narrative.
1. Rules become code: every rule a tool can enforce lives in tests, gates, registries or config (owner rulings in one machine-readable file, each with a test). Delete the prose copy once it's enforced.
2. One spec, ClassIntel_Docs/SPEC.md: my requirements, each with its acceptance test id; bullets/tables, no history, target <= 15 KB. Fold Requirements_v1.md into it.
3. LESSONS.md as a table: mistake class -> guard -> test, one line each.
4. Session_Handoff.md holds only current state (version, branch, running work, open owner questions, what's installed where), <= 3 KB, overwritten each session, never appended.
5. History (old releases, reports, Decisions.md's narrative, logs) moves to ClassIntel_Docs/archive/, never read at session start. Git keeps the rest.
6. Must-read set (standing orders + SPEC + LESSONS + Session_Handoff) stays under 30 KB; a check fails if it grows past that. Today it's about 154 KB, because NEXT_SESSION_PROMPT.md makes sessions read Decisions.md (129 KB). Fix that prompt; it also still says "do not start M1".
7. Reports: compact, in a repo file; reply to me in one line pointing to it.
Working rules:
• Design and tests before code; a new tool gets a known-answer test before its first real use.
• Fail loud: no silent drops, skips or fallbacks; a missing input stops with an error.
• No new scope mid-release; new asks go to the next version.
• Each fix goes into the code that made the mistake, not into a new check after it.
Also: rewrite the standing orders as ClassIntel's own (no EmpireIntel text with name swaps), and drop prose for rules already enforced (shipped.json, banned words, ready flags, fingerprints, noise margin).
Deliver: a short plan (current must-read size, what moves to code, what's deleted or archived, the new sizes) and ask me once before applying it. Then wait for the text-review and PTR results."

The user's words (approval): "Approved: apply the D-040 plan as written, with two additions:
1. Rulings that no test can enforce (approvals, merge and release decisions, Beta now / 1.0.0 later) stay in rulings.json with "test": "manual". test_rulings.py accepts that value, but only for rulings marked manual; no ruling gets dropped.
2. The new Session_Handoff records: 0.3.25 cut as Beta; the 0.3.25 test package installed on live and the PTR (verified Dec 24); 1.0.0 waits for the text review on one character per class, the PTR test of 0.3.25, and my approval to merge PR #4.
No add-on file changes. Reply in one line when it's done, then wait for the text-review and PTR results."

Claude, within: must-read set now 19.6 KB; rulings.json holds 61 rulings (every D-001..D-040 has one); history in archive/; no file under ClassIntel/ or ClassIntelCheck/ changed.

## D-041 (2026-12-25): text review results for 0.3.25; fixes for 0.3.26; situation audit; pet skills plan

The user's words: "Text review results for 0.3.25 (test package cffaf511…, installed on live and PTR): all nine classes captured on live (ClassIntelCheckDB.review), PTR level 1 Shaman loaded all three pages; no new ClassIntel errors in BugSack (live).
Fix as 0.3.26, each with a regression test, plus a code audit for the same pattern elsewhere:
1. A step is shown when any of its spells is known, but its text names all of them. Examples: Druid 24 "Prowl… (Dash to close in), then Ravage" (Dash 26, Ravage 32 in Learn.lua); Rogue 21 "Gouge or Cheap Shot" (26) and "…Vanish and get away" (22); Mage 13 "Frost Nova, then Ice Lance" (talent not taken). Show only the spells the player has, or hide the step.
2. Druid 24: How to play says "Learn Ferocious Bite from your class trainer (available now)", but Ferocious Bite (1328618, level 24) is missing from Ready now's 7 rows. Check whether the other-game-version ID filter drops it.
3. Priest 13 Dungeon trash: "Left out for a short fight: Shadow Word: Pain" while step 3 still lists Shadow Word: Pain.
4. Priest 13 (trainer visited): Coming soon says "Nothing more on your trainer's list" while How to play says Psychic Scream comes at 14.
5. Mage 13: "You don't have a wand yet" note, yet Questing still shows "finish the enemy with your wand".
6. Ready now rows before the first trainer visit carry "sim"/"guide" as the source; use a label that says it's ClassIntel's list.
Ruling: when talents point to tanking, Dungeon trash and Dungeon boss open in Bear Form steps for Druids (the toggle still works).
Not now: hover-only text for Revive and Call Bird of Prey; Warrior Tough enemy matching Questing.
When the tests pass, build the test package and report. I'll install it on live and PTR and repeat the text review for Druid, Rogue, Mage and Priest. After that the only thing left for 1.0.0 is my approval to merge PR #4. Don't start anything else.
Two additions from Shawn:
A) Situation audit, before 1.0.0, report first (no code yet). Write ClassIntel_Docs/Reports/D041_Situations.md: a table of every class x spec x situation (Questing, Tough enemy, Several enemies, Dungeon trash, Dungeon boss) with the current steps, what named guides recommend for that situation, the gaps, and your proposed step text with its source. Check each step against Forever's spells (not Classic). Known gap: Warlock Tough enemy should include Fear plus damage over time (fear-dot), with a warning that a feared enemy can run into others. Also check Priest Psychic Scream and Mage Polymorph for tough enemies or adds. Steps with risk say so. Reply with one line; I'll approve the changes, then you build them once, together with the 0.3.26 fixes.
B) Hunter pet skills, design only, after 1.0.0. Write ClassIntel_Docs/Reports/D042_PetSkills_Plan.md: how pet skills are learned on Forever (primary source; don't assume Classic), what the API can read (pet family, known skills and ranks, training points; propose a probe if unknown), a data source for which beasts teach which skill rank and where, with a license that fits a public MIT repo (not Questie's GPL data). Rules: never suggest rares, elites or quest beasts; beast level at or below the player's; prefer the current zone, then same-continent zones in level range, then the faction's side; skip true distance for now. Display only. Include effort, test plan and open questions. No code until approved."

Claude, within: fix 2's cause was not the ID filter: Ferocious Bite's Forever first level is 32 (the Forever pages; WoWSims has a rank row at 24), and the ideal note read the rank row while Ready now used the pages. 0.3.26 is built as a test package now; the situation changes wait for approval and go into the next build with these fixes.

## D-041 rulings (2026-12-25): situation steps approved; build 0.3.27

The user's words: "0.3.26 installed on live and PTR (all 12 changed files verified byte-for-byte; sha256 aa981dd1…6e197b matches my rebuild; 464/464 tests). Not testing it in game: the D-041 steps change How to play for every class, so I'll run one nine-class text review on the combined build.
D-041 rulings:
- Approved as proposed, with these changes:
- Warlock single tough enemy Fear + damage over time: keep it, with both warnings (it can run into others; a big hit breaks Fear). It's my requirement, so label it as the owner's rule plus [WT], not as an inference.
- Fear in a dungeon group: leave it out.
- Priest Renew on a tough enemy: keep it, labelled as a ClassIntel inference.
- Paladin: reword. It's Judgement of Command that hits a stunned enemy harder, not the Seal. Check it against Forever's data first, and drop the clause if it isn't so.
- Consecration: one threshold across specs (pick from the guide and say which).
Build D-041 together with the 0.3.26 fixes as 0.3.27, tests as in your section 4, then report. Don't merge.
D-042: approved as a plan for after 1.0.0. Ruling on Q6: the player's own faction zones plus contested zones; never the other faction's zones. No code until 1.0.0 is out."

Claude, within: Judgement of Command's double damage on a stunned enemy is confirmed in WoWSims Forever (sim/paladin/seal_of_command.go at fd91935; the game halves it otherwise), so the clause stays, gated on the Seal of Command talent. Consecration threshold: Warcraft Tavern's "about 4", written "4 or more", in Retribution and Protection.

## D-043 (2026-12-28): 0.3.27 text review results; fixes for 0.3.28

The user's words: "0.3.27 text review done on all nine classes (live): all six 0.3.25 fixes and the D-041 steps confirmed in game; no ClassIntel errors. PTR: accepted as passed.
Fix as 0.3.28, each with a regression test, and audit for the same pattern:
1. Druid 27 has Ferocious Bite in the spellbook, so its first level is at most 27 (likely 24, per Learn.lua 1328618 and the WoWSims rank row). The 0.3.26 "first level 32" change is wrong; take the level from Forever's own data and fix the trainer list and the ideal note together.
2. Warlock 16: "Before a dungeon: a Soulstone on your healer" shows without Create Soulstone (level 18, in Coming soon). The fix-1 name check misses spell names used in another form (Soulstone vs Create Soulstone). Gate on the spell, and audit all step texts for the same.
3. Druid: "Shred when Clearcasting is up" shows without Omen of Clarity; gate the Clearcasting clause on it.
4. Hunter Tough enemy: Mend Pet appears twice (step 2 and "On a tough enemy: keep your pet alive with Mend Pet"); keep one.
5. Priest: the Renew step shows "own" as its source on screen; label it ClassIntel, and include it in the page's Sources footer.
6. Druid: "leave your form and heal; this also clears slows". Verify against Forever's data that leaving a form clears slows; if not, drop the clause.
Build 0.3.28 and report. I'll re-check Druid and Warlock in game, then approve the PR #4 merge for 1.0.0."

Claude, within: fix 1: the page level (32) was the only override in all nine classes; the generator now keeps the game's spell row and prints disagreements. Fix 6: no Forever data has the effect (leaving a form has no spell row; WoWSims Forever has none), so the clause is dropped. The fix 4 audit removed five more repeats (Protection Warrior Thunder Clap in trash, Frost Mage Blizzard, Priest Shield + Pain, Shaman Searing/Earthbind, Shaman Fire Nova) and kept the form-heal step off Restoration.

## D-044 (2026-12-29): merge PR #4 and cut 1.0.0

The user's words: "Approved: merge PR #4 into main and cut 1.0.0 from main.
Basis: 0.3.28 is installed on live and PTR and played on live with no ClassIntel errors; all six D-043 fixes are covered by tests and deliberate breaks. The Druid/Warlock /cicheck review moves to after release; anything it finds ships as 1.0.1.
For 1.0.0:
- Release zip built from main, with sha256, file list and the version in both TOCs.
- CHANGELOG for 1.0.0 (changes since 0.3.25 beta), player-facing, no reload/restart wording.
- CURSEFORGE_DESCRIPTION updated from Beta to Release: features, how to use, known issues only; keep the Forever Intel Discord link.
- DISCORD_1.0.0.md with a #classintel-releases post and an #announcements post.
- Handoff updated: 1.0.0 released; next up is D-042 pet skills (plan approved, no code until I say go).
Report in one line pointing to the report file."

## D-045 (2026-12-29): Warlock demon spells (1.0.1); D-042 to say whether the pet page serves demons

The user's words: "1.0.0 verified (release zip sha256 b196dc6d… matches; test package installed on live and PTR). CurseForge upload is mine.
Next, as 1.0.1 (bug fix, approved scope): Warlock demon spells in My kit, Trainer. Today they're mixed into the Warlock's own lists (e.g. Firebolt Rank 3 in Coming soon next to Bane of Agony; Fire Shield and Sacrifice under "From a book") with no demon named and no word on where to get them. Confirm against Forever's own data how demon spells are learned (Classic: books from the demon trainer); then show them under their own heading per demon, with where to get them, and keep them out of the Warlock's own Ready now and Coming soon and out of the Home count. Regression tests, audit, report.
D-042 (Hunter pet skills) stays after 1.0.1; in its design, say whether the pet page can also serve Warlock demons. No code for D-042 until I say go."

Claude, within: warcraft.wiki.gg Warlock abilities (Forever) has a table per minion with a Source column: "Default" (Firebolt, Torment, Lash of Pain, Devour Magic) or a Grimoire (the other 12). It names no vendor and says nothing on later ranks; the Grimoire item pages list demon-trainer vendors in the capital cities. The Succubus and Incubus share one table ("Sayaad").

## D-046 (2026-12-30): the situations audit, built as 1.0.2

The user's words (audit): "New audit, D-046, report first, no code: every class x spec x situation (Questing, Tough enemy, Several enemies, Dungeon trash, Dungeon boss) at levels 10, 20, 30, 40, 50 and 60. ... Keep PR #5 (1.0.1) as it is; the Warlock test is underway."

The user's words (build): "D-046: Mobalytics and Icy Veins Forever were read on my side; facts (paraphrased) with URLs. Re-check any you build on: ... Rulings: Shaman CL: quest/tough follow WT (Clearcasting only), multi/dungeon follow sim. Mage multi: drop Ice Block, add Frost Nova + Arcane Explosion. No-guide steps (Paladin group blessings, Judgement of Wisdom, Cower, Frostfire Bolt): leave out. Demon-spell steps: gate on the demon being known, via D-045 tags. Hunter: Growl-off yes; Immolation Trap all specs; Aspect of the Beast out until its Forever tooltip is checked; add a Survival melee branch; make a talent dump. Warrior: Victory Rush yes; Slam per Forever sim data (drop swing-timer text); find the Recklessness/Death Wish cause; Shield Bash and Challenging Shout now sourced. Druid: open Bear below 20; tank step yes as a labelled inference; drop Cower. Rogue: make the dungeon steps tac, Sap/group basics free; use the sourced SnD and Sap steps. Priest: one Fade step. Warlock: drop DoTs on short trash; add Torment off. Paladin: check blessing target count in Forever spell data; hold Judgement of Wisdom. Fix the 8 confirmed bugs plus the approved steps as 1.0.2 on top of PR #5, with regression tests, the audit and deliberate breaks, then one test package. Report in one line."

Claude, within: the guide facts are the owner's reading (Mobalytics and Icy Veins return 403 here); each was checked against Forever's spell data only. Blessings: WoWSims Forever rows 19740, 19742 and 20217 target one friend (Greater Blessings from 52), so no group-blessing step. Recklessness/Death Wish: the name check hid the step without the Death Wish talent; it now has a Recklessness-only form. The fits demon gate duplicated the name check and was removed (deliberate break: no test could tell them apart).

## D-047 (2026-12-30): weapons plan approved; probe E-27 first

The user's words: "D-047 approved. Start with probe E-27 (ClassIntelCheck only) and send the package; I'll install it and test on Rogue, Warrior, Shaman and Hunter.
Answers:
1. Rogue dagger swap (icy-veins.com/wow-forever/subtlety-rogue-leveling): an Ambush macro puts a dagger in the main hand (slot 16) and a slow weapon in the off hand (17), then casts Ambush; a Sinister Strike macro reverses it. Ambush needs a main-hand dagger, from 18. A swap costs a GCD and resets auto-attack. Prefer slow weapons: instant attacks scale with weapon damage (2.8 speed at 14 DPS beats 1.9 at 15). Mobalytics Forever Rogue leveling: slow main hand, faster off hand.
2. Poisons per hand: Mobalytics Forever Rogue leveling (mobalytics.gg/wow-forever/classes/rogue-leveling-guide): leveling/short fights Instant on both; dungeons/elites/rares Instant MH + Deadly OH. Icy Veins: highest Instant on both while leveling. games.gg Forever: add Deadly at 30. Rule: 20+ Instant both; 30+ elites/rares/dungeons Instant MH, Deadly OH. Known issue (games.gg): since the 25 Nov hotfix poisons are bind on pickup, so they can't be bought from another Rogue.
3. Item names: leave out.
4. Stones: the type rule only (sharpening for blades, weightstones for blunt), no levels.
5. Fury below 20: "a two-hander until you learn Dual Wield" as a labelled inference.
Order: finish 1.0.2 (D-046 + the Subtlety fixes) first; E-27 can ship in the same test package if that's cheaper. No D-047 display code until E-27 results are in."

Claude, within: 1.0.2 was already sent (shipped.json), so E-27 ships as 1.0.3 with 1.0.2's content. No other Subtlety fix was on record; the one found from answer 1 is in 1.0.3: the Rogue opener now says Ambush needs a dagger in the main hand. Answer 1's "2.8 speed at 14 DPS beats 1.9 at 15" holds for the unnormalized Shank and white hits; Forever's Sinister Strike, Backstab and Ambush are normalized (WoWSims fd91935), so the plan keeps that distinction.

## D-048 (2026-12-30): Macros tab, design only

The user's words: "New feature, design only (D-048), after 1.0.2; no code until I approve. A "Macros" tab per class x spec: macros a new player would use, each with what it does, the spell(s) it needs and the level it becomes usable (from Learn.lua, e.g. the Rogue Ambush/Sinister Strike weapon-swap pair from 18, when Ambush is learned), the source guide, and plain setup steps. Write our own macro text from the guides' ideas (credit the guide); verify each works in Forever's macro system (#showtooltip, /castsequence, /startattack, /equipslot, modifiers). Candidate sources: Icy Veins Forever Subtlety (Ambush/Sinister Strike swap; their general swap macro is garbled, so don't copy it), Mobalytics Forever Hunter (one-button melee: /startattack, Raptor Strike, Mongoose Bite), and the other Forever class guides. Two ways to get a macro, decided by a probe: 1. Copy box (always): a selectable text box, "Click, then Ctrl+C", plus "/macro > New > paste > pick an icon". 2. "Create macro" button: CreateMacro + PickupMacro so the player drags it onto a bar; out of combat only, player-clicked, never overwrites an existing macro, and respects the account/character macro limits. Probe E-28 (ClassIntelCheck): are CreateMacro/PickupMacro/GetNumMacros usable by add-ons on Forever, and what are the limits? Report ClassIntel_Docs/Reports/D048_Macros_Plan.md: the macro list per spec with levels and sources, the probe, the display, tests and effort, and open questions. Reply in one line."

## D-049 (2026-12-30): D-048 approved with probe E-28; Subtlety builder fixes; spec picker plan

The user's words: "1.0.3 (7ea87b8) installed on live and PTR, verified against the package. The build being tested is 1.0.3: E-27 weapon checks on Rogue/Warrior/Shaman/Hunter, plus the Warlock 1.0.1 and Druid review leftovers. Results come with "logged out, check".
D-048 approved, start with probe E-28. Answers:
1. Macros from the Forever guides only (Icy Veins, Mobalytics), each with its source. No ClassIntel-written macros yet.
2. Rogue swap: keep the <your dagger> placeholder plus a "replace with your weapon's name" note. Revisit after E-27.
3. E-28 write test OK on one character: never overwrite an existing macro, report clearly if slots are full, delete CICHECK afterward.
4. Druid travel: show each form line from the level that form is learned (gate per form), not only from 30.
Subtlety fixes (never reached you; still present in 7ea87b8, level 30 shows both "Hemorrhage to build" and "Sinister Strike to build"):
a. With Hemorrhage known (30+), Subtlety drops the Sinister Strike and Backstab builder steps; Hemorrhage is the only builder.
b. Add a note for Subtlety under 30: "Subtlety plays like Combat until Hemorrhage (30)."
c. Audit every class for the same pattern (a talent builder that should replace the base builder) and fix any found, with regression tests.
Then a short plan for a spec picker: auto-detect as now, plus a player override that shows on a 'split'/'below10' state; plan only, no code until I approve."

Claude, within: answer 1 names Icy Veins and Mobalytics; the plan's list also had Method and Warcraft Tavern Forever macros (the guides I could read). Kept as Forever guides with their source, none written by ClassIntel; open to the owner. Audit c: only Assassination had the same pattern, and Mutilate needs a dagger in each hand, so Sinister Strike stays there as "Without a dagger in each hand: ...". Druid Claw/Shred are by position, not a talent builder.

## D-049b / D-050 (2026-12-31): spec picker revised; gear upgrade advice planned

The user's words: "Spec picker: approved in principle, with UX changes and a talent plan added. Revise D049_SpecPicker_Plan.md (plan only, no code):
1. Each spec button gets one plain line (role, weapons, playstyle) and a "Recommended for leveling" tag taken from the Forever guides, with the source shown. "Spec" gets a tooltip.
2. Show the picker at all levels (1-9 too) and keep a small "Change spec" link always visible.
3. Never clear a pick silently: when talents disagree, ask "Your talents point to X. Keep Y or switch?" with two buttons.
4. Leveling talent plan per spec from the Forever guides (Mobalytics, Icy Veins, Method, Warcraft Tavern; Forever pages only, each linked): "Next point: <talent> (rank n/m)" with a one-line why, the next 3 points, a full list on demand, and a calm note if they spent a point elsewhere. No sims for this now; later the levelsim may test each guide build against 1-2 alternatives, only after E-19 calibration and my approval (S-6).
5. Macro sources: Method/Warcraft Tavern OK only from Forever pages; each macro links its source URL.
New feature, separate plan after the picker (D-050, plan only): gear upgrade advice for levels 1-59. [...] Stat weights per spec and level band [...] Item tooltip [...] "Made for someone else" warning [...] Never scold or say "you can't". At 60 hand off to BiSIntel; never two addons writing upgrade lines on the same tooltip. Fold in G-1 (Gear page). List open questions."

## D-049c / D-042 go (2027-01-01)

The user's words: "Both plans approved (D-049 v2 and D-050, 71bcb03). Build D-049 first, then D-050 starting with probe E-29; each as its own test package after my 1.0.4 results (1.0.4 testing in progress).
Icy Veins/Mobalytics: Claude read Icy Veins Forever Subtlety leveling; it gives the order in prose only (Subtlety until Hemorrhage at 30, then the rest of Subtlety, then Combat, then Assassination), no point-by-point ranks. Don't wait on me for orders.
D-049 answers:
1. Warrior and Priest: no "Recommended" tag; show the guide's own line with its source (Method: Priest "Shadow from 40"; Warrior "Arms for groups, Protection solo").
2. Rogue, Warrior, Druid, Shaman, Priest: key-talents mode only, no made-up point order. You may add Icy Veins' optional tip as a labelled option: early Improved Sinister Strike and Remorseless Attacks, reset at 30 (source: icy-veins.com/wow-forever/subtlety-rogue-leveling).
3. Per-spec plans only for now; dungeon tank/healer plans later as their own item.
D-050 answers:
1. 5% threshold OK to start; one constant, edge-tested.
2. Shaman Enhancement: show only the shared part, mark the rest "guides differ", link both.
3. Name only classes that match both the armor type and the stats (leather + Int: Druid; leather + Agility: Rogue/Druid).
4. Solo: a neutral "Made for cloth wearers" line only; the "most groups expect you to pass" wording only in a group."

Then: "D-042 Hunter pets: go.
- Ship probe E-26 in the next test package (with the D-049 build) so pet data comes in early.
- Build order: D-049, then D-042, then D-050.
- Add a "Choose a pet" part: best families for leveling/dungeons from Forever guides (Warcraft Tavern best-hunter-pets, Icy Veins hunter-pets-guide), our own words, source linked; family unique ability and diet shown.
- Teacher table: facts may be looked up on Petopia/Wowhead/ConquestCapped Forever pages, never copied; our own rows with date and how checked, as the plan says. Claude can read pages you get 403 on; list the rows you need and Claude fills them.
- Open Q1 evidence: ConquestCapped Forever says the new family abilities cost no TP; confirm with E-26."

Claude, within: the Icy Veins Subtlety option is left out because Improved Sinister Strike is not a Forever talent (WoWSims Forever talent trees at the pin); Remorseless Attacks alone would not be the guide's tip. Guide talents from another tree (Method: Pursuit of Justice for Protection Paladin; Puncturing Wounds, Blade Flurry, Riposte for Assassination) are left out of key-mode plans (D-019 rule 6: the spec's own tree). Druid Feline Swiftness and Warrior Tactical Mastery (Method) are not Forever talents.

## D-042b (2027-01-01)

The user's words: "Icy Veins Forever pet picks (hunter-pets-guide, read by Claude 2026-12-31):
- Leveling: Cat, Raptor or Bear (Bite + Claw, two Focus spenders), depending on starting zone. Bear strong early because Swipe is a low-cooldown AoE. Advises against Boar (Bite only).
- No dungeon-specific families; raids: max the pet's resistance for the fight (e.g. Fire).
- PvP: fast-attacking pets (1.0-1.2 speed) push back casts.
Add these to "Choose a pet" with source, our words.
Cower: ConquestCapped Forever says every family learns it from wild beasts; the pet trainer doesn't sell it. Add Cower rows to the teacher table (ranks at pet 5/15/25/35/45/55).
Teacher rows: Claude fills them in batches. Batch 1: Bite, Claw, Cower, Dash, Dive, Swipe, Prowl, Savage Rend, both sides. Make npc ID optional in Data/PetTeachers.lua (name + level + zone + side + flags required); E-26/in-game can fill IDs later. Don't block the Choose-a-pet part on the table.
Talent plan cuts (Improved Sinister Strike not a Forever talent): agreed."

Claude, within: each leveling pick names its guide (Warcraft Tavern: Cat, Boar; Icy Veins: Cat, Raptor, Bear), and the Boar disagreement is shown, not merged. PvP picks are left out (ClassIntel is for leveling and dungeons). Cower pet ranks from WoWSims spelldata (1742, 1753-1756, 16697) match the owner's levels.
