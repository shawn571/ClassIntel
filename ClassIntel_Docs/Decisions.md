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
