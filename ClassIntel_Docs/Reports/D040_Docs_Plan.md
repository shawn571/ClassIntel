# D-040 plan: owner role, lean docs (not applied; waits for one owner yes)

## Must-read today: 154.5 KB
NEXT_SESSION_PROMPT.md makes a new session read four files, and Decisions.md is most of that.

| File | Size |
|---|---|
| CODE_STANDING_ORDERS.md (half is EmpireIntel's text with a name-swap rule) | 19.8 KB |
| Session_Handoff.md | 3.0 KB |
| Decisions.md | 128.7 KB |
| Open_Questions.md | 3.0 KB |

LESSONS.md (7.3 KB) is not in the set but should be. The prompt still says "Do not start M1".

## Target set: about 26 KB, gate at 30 KB
| File | Content | Size |
|---|---|---|
| CODE_STANDING_ORDERS.md | ClassIntel's own rules only: roles (owner role), gates, package block, working rules (design and tests first, fail loud, no new scope mid-release, fix at the source), licences and clean room, public-repo privacy. No Part B. Each rule a tool can check names its test. | ~7 KB |
| SPEC.md | FR/NFR from Requirements_v1.md plus the owner's requirements from D-001..D-039, one line each with its acceptance test id; tables, no history | ≤15 KB |
| LESSONS.md | table: mistake class → guard → test, one line each; the 25 rows today fold into about 15 classes | ~3 KB |
| Session_Handoff.md | current state only: version, branch/PR, running work, open owner questions, installed where; overwritten each session | ≤3 KB |
| NEXT_SESSION_PROMPT.md | read the 4 files above, run `python3 tools/check_docs.py`, then follow Session_Handoff | <0.5 KB |

## Moves to code (then the prose copy is deleted)
| Rule | Where it's enforced |
|---|---|
| Owner rulings | new `ClassIntel_Docs/rulings.json`: id, date, the owner's words in short, enforcing test id. New `Tests/test_rulings.py` fails when a ruling has no test, or names a test that doesn't exist. |
| Already enforced, prose dropped | sent version never changes (`shipped.json`, build); banned words and player text in Text.lua (test_release); ready flags (Window + `--release`); release zip ClassIntel only, no probe names (`--release`); fingerprints, noise margin, sense checks, pilot (bandsim, test_d035); reproducible zip (`--check`); `/reload` only (test_static); TOC Interface 16001, 16002 (test_build) |
| New checks in `tools/check_docs.py` (with a known-answer test) | must-read set ≤30 KB; Session_Handoff ≤3 KB; SPEC ≤15 KB; every SPEC acceptance test id exists; no "EmpireIntel" in the standing orders; no Part B; NEXT_SESSION_PROMPT names only the must-read set |
| Commit trailer, no model ID, no names or GUIDs in commits | a pre-push check in `tools/check_docs.py --commits` (trailer present; no character names or GUID patterns in the diff) |

## Archived to `ClassIntel_Docs/archive/` (never read at start; git keeps everything)
- Decisions.md (128.7 KB): the owner's words stay there; rulings.json points to them by id.
- Reports/ (42 files, 194 KB) and Changelog.md (18.6 KB). The player changelogs stay in Release/.
- Phase 0 docs: Plan.md, UI_Mockups.md, Leveling_Sim_Phase0.md, Talent_Validation_Phase0.md, Requirements_v1.md (folded into SPEC).
- Evidence_Plan.md: proven checks go to SPEC as facts with their probe ids; open checks go to Session_Handoff.
- Open_Questions.md: all answered; open ones live in Session_Handoff.

## Kept as reference, not must-read
- Sources.md, trimmed to a table: fact → source → label → refresh.
- Talent_Branches.md: generated.
- TODO.md: queued next-version asks only, one line each.
- THIRD_PARTY.md and README.md: unchanged (README is for players).

## Size after
- Must-read: ~26 KB (from 154.5).
- Docs outside archive/: ~45 KB (from ~280).

## Order and cost
1. tools/check_docs.py and test_rulings.py, each with a known-answer test.
2. Write SPEC.md, rulings.json and the new standing orders, LESSONS and Session_Handoff.
3. `git mv` history into archive/.
4. All checks pass, then commit and push.

- About one session; no add-on file changes, so no new package.
- Applied only after your yes.
