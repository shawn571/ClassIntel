# M1 note 3 (2026-12-19): 0.1.2-m1 on the level 60 Paladin, folded in, no package

- Recorded as D-005: E-07, E-10, E-12, E-15 pass; the four notes, with your words.
- No blocker, so no package: the branch code is still the installed 0.1.2-m1. Queued for the next probe package (TODO.md): name the trainer fields as observed (name / service type / icon ID), skip headers by the service type, save the rank via `C_Spell.GetSpellSubtext`, keep every raw return.
- **Reading the Druid file:** 0.1.2-m1 saves header rows too (it checks the wrong field for "header"); skip rows whose `sub` is `header`.
- Requirements NFR-11: events are hints; ClassIntel re-reads and compares.
- "Unavailable" and "Coming soon": decided after the Druid run (TODO.md).

Package block: version 0.1.2-m1 (unchanged) | matches main? no, PR #2 | `/reload` | nothing to install | rollback: none needed | file: none new.
