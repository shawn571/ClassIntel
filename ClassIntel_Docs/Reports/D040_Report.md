# D-040 applied
| Item | Result |
|---|---|
| Must-read set | 19.6 KB, from 154.5 KB; gate 30 KB (`tools/check_docs.py`) |
| Standing orders | rewritten as ClassIntel's own, 5.7 KB; no Part B, no EmpireIntel text |
| SPEC.md | 9.4 KB; Requirements_v1 folded in; every row has a test id or says manual or not built |
| LESSONS.md | 20 mistake classes, guard → test; old rows in archive/LESSONS_v1.md |
| rulings.json | 61 rulings, one or more for each of D-001..D-040; `manual` only with kind manual (`Tests/test_rulings.py`) |
| Session_Handoff | 1.2 KB, current state, with your two additions |
| NEXT_SESSION_PROMPT | reads the 4 must-read files, runs check_docs |
| Archived | Decisions.md (+ D-040 with your words), Changelog, Reports (42), Plan, UI_Mockups, Leveling_Sim_Phase0, Talent_Validation_Phase0, Requirements_v1, Evidence_Plan, Open_Questions; Sources and TODO rewritten short |
| New checks | `tools/check_docs.py` (sizes, prompt, no EmpireIntel, every SPEC and LESSONS test id exists; `--commits`: trailer, no model ID), `Tests/test_check_docs.py` (12 known answers), `Tests/test_rulings.py` |
| Add-on files | none changed; the release zip still builds to `aa696a9d…` |
| Tests | 453 Lua on 5.1 and 5.3; every fast Python suite; bandsim and band2 not rerun (tools/levelsim code unchanged; only a docstring path) |
