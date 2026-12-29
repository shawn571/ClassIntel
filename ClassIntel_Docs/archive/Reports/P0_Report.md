# P0 report - Phase 0 docs (2026-12-18)

**Done (docs only, no add-on code):** CODE_STANDING_ORDERS.md (EmpireIntel's v1.5.0 copied word for word as Part B, with a Part A for ClassIntel), Requirements_v1.md, Plan.md (M0-M6, Paladin x3 first), Sources.md, Evidence_Plan.md (14 checks, probe add-on `ClassIntelCheck`), UI_Mockups.md (frame, welcome, 4 pages, 10-second check), Open_Questions.md (Q-01..Q-12), Decisions.md (D-001), Session_Handoff.md, NEXT_SESSION_PROMPT.md.

**Read first:** EmpireIntel standing orders (cfaa3eb), GoldIntel UI/Window.lua (b2d11ee; itself copies EmpireIntel's look), EmpireIntel UI/Theme, Window, Table; BiSIntel (5677e98) standing orders, handoff, Core.lua spec detection, WoWSims rotation record.

**Where repos and your message disagree:**
1. BiSIntel is **GPL-3.0**, ClassIntel is MIT, and BiSIntel has **no published API** for other add-ons (Q-02).
2. WoWSims rotation files: you said `apls/*.apl.json`; BiSIntel's record shows `.apl.siml` for Ret/Prot and a Holy **"testing"** build file (Q-12, risk R-1).
3. BiSIntel already shows a level 60 rotation (Q-03, "never duplicate").
4. EmpireIntel's docs-only standing approval is per repo; not assumed here (Q-10).

**Key inherited evidence:** `C_SpellBook.IsSpellKnown` proven on 1.60.1 (EI-E-44); Forever talents = one trait tree in groups; `C_SpecializationInfo.GetTalentInfo` errors and taints (BiSIntel). [inherited]

**What you test:** nothing (docs only).

**Package block**
- version: none (docs only)
- matches main? no: main has only README and LICENSE; this PR adds ClassIntel_Docs/
- reload or restart: not applicable
- install steps: none
- rollback: close the PR
- file: none
