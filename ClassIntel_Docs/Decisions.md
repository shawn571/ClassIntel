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
