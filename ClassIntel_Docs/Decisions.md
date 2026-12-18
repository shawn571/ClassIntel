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
