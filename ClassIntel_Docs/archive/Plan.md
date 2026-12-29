# ClassIntel - Plan

DOC VERSION: 1.0.0-draft  |  DATE: 2026-12-18  |  STATUS: **Approved (D-002).** Each milestone needs the user's approval before it starts (standing orders section 2). One class first: **Paladin, all three specs** (Holy, Protection, Retribution) [user].

## Milestones

| # | Milestone | What ships | Gate (user) |
|---|---|---|---|
| **M0** | Phase 0 docs (merged, efeea4a) | Requirements, Plan, Sources, Evidence plan, UI mockups, open questions | Approve docs and answer Open_Questions.md |
| **M1** | Evidence probe + skeleton | `ClassIntelCheck/` probe add-on (EmpireIntelCheck pattern) that runs Evidence_Plan checks E-01..E-14 and writes a name-free report to its SavedVariables; repo skeleton: `ClassIntel/` TOC, Platform/UI + Theme + Window + Table copied from EmpireIntel (MIT, credited), `Tests/run.lua` with a mock client, luacheck. The window opens empty with its tabs. | The user runs the probe on a Paladin at level 1-9, 10+, and 60 if one exists; sends the file. Every E-check is pass / fail / fallback in the M1 report. |
| **M2** (0.2.0-m2, in test) | My kit + first-run welcome (Paladin) | Spellbook and talent read (proven calls only), Paladin ability table (role tag + plain line + source), glossary, welcome, "new since last time" | Live test on a Paladin; 10-second check |
| **M3** | How to play right now (Paladin x3) | Import tool for the WoWSims Paladin rotations (pinned commit, sha256), level trim, leveling adjustments per spec (guide-based), "Several enemies" toggle, below-10 starter list | Live test at several levels; the lists read right to the user |
| **M4** | Role cards (Paladin) | Tanking and Healing cards for each of the 3 specs (a Ret or Holy paladin tanking, a Prot or Ret paladin healing), have / lacks / tips | Live test |
| **M5** | Gear hint + BiSIntel handoff | Weapon DPS and main stat estimate, hit note, level 60 handoff through BiSIntel's interface (or a text line), test with BiSIntel absent | Live test with and without BiSIntel |
| **M6** | Paladin beta | Audit, regression tests, CurseForge text (no reload/restart wording for players), Discord post | Approve release and merge |
| M7+ | Next classes, one per milestone | Order proposed in Q-09 | Each its own approval |

Each milestone: one branch, one PR, one package, one test script (standing orders section 9).

## How "How to play right now" is built (M3)

1. **Import (offline tool, ours, MIT; D-002 Q-12):** pinned at M3: `784897e` (2026-12-19; re-pinned to `fd91935` 2026-12-21, D-034; 7 Paladin rotation files, Retribution `default`, `holy_shock`, `uw_sor_sof`; Protection `default`; Holy `builds/holy_testing.build.json`). Pin the newest WoWSims Forever commit at M3 (the user checked `23a4e1e`: 28 rotation files, 18 `.siml` and 10 `.json`). Our own `.siml` reader. Retribution uses `default` (also present: `holy_shock`, `uw_sor_sof`); Protection `default`; Holy's list is inside `holy_testing.build.json`, labelled **"test build"**. BiSIntel's earlier record at commit `15200dc` names: Retribution `ui/specs/paladin/retribution/apls/default.apl.siml`, Protection `ui/specs/paladin/protection/apls/default.apl.siml`, Holy `ui/specs/paladin/holy/builds/holy_testing.build.json` [file: BiSIntel tools/source/WoWSims/rotations.json]. Store spell IDs, the order and the file's sha256 so a changed file is flagged at refresh.
2. **Trim in game:** keep an action only if its spell is known (`C_SpellBook.IsSpellKnown`/`IsPlayerSpell`, E-03). Map rank-less WoWSims spell IDs to the player's rank (E-02).
3. **Leveling layer (guide-based, our words):** a short rule table per spec, for example "skip spells that only pay off with raid buffs", "open with the cheap pull, save mana between fights", "on 3+ enemies, use the area spell if mana is above half". Each rule names the guide it came from.
4. **Labels** on every line: sim / guide / game.
5. Our own importer is written fresh (BiSIntel's `tools/rotation.py` is GPL-3.0 and is not copied, Q-02).

## Risks

- R-1 WoWSims Holy is a "testing" build [file], so the Holy level 60 list may be weaker; label it.
- R-2 Forever changed Paladin (for example Seal of Fury with a taunting Judgement, Holy Shock changes) [inherited: BiSIntel Specs.lua notes from Blizzard's Forever notes]. Classic-era guides may be wrong on Forever; every guide tip is checked against the game tooltip before it ships.
- R-3 The talent API on 1.60.1: `C_SpecializationInfo.GetTalentInfo` errors and taints [inherited: BiSIntel Core.lua comment]; Forever has one trait tree split into groups [inherited]. Never call the bad function; prove the trait calls first (E-04..E-06).
- R-4 Overlap with BiSIntel's own Rotation page at level 60 (Q-03).
- R-5 Leveling guides may not cover Forever; label "classic guide" where so (Q-04).
