# M1 report - evidence probe + skeleton (2026-12-18)

**Done:** D-002 recorded; PR #1 merged (efeea4a). Branch `claude/eloquent-pasteur-ijq1le`, PR #2 (not merged; waits for your test and approval).
- `ClassIntelCheck/` 0.1.0-m1: passive probe, checks E-01..E-14 (Evidence_Plan.md), runs 5 s after login, after a level up, after a talent change and on `/cicheck`; saves up to 12 runs in one account-wide file with class, level, spell/talent IDs and call results only (no name, GUID, realm, account, loadout name: tested).
- `ClassIntel/` 0.1.0-m1: the window (Intel look copied from EmpireIntel, MIT), tabs My kit / How to play / Roles / Gear with their one plain sentence (pages filled from M2), `/classintel` and `/ci` (only if free), per-character saved data (`ClassIntelCharDB`, format 1), hides in combat and comes back.
- Tests: 39 on Lua 5.1 and 5.3, all pass; 4 mutations all caught. Static rules: display only (no cast/target/buy/macro/bind call), never `C_SpecializationInfo.GetTalentInfo`, no templates, ASCII/LF, no GUID text, per-character SavedVariables only.
- Bug found and fixed while testing (regression test fails on the old code): the probe turned a "false" answer into "n/a" (`ok and v or 'n/a'`), which would have hidden "not known" spells.
- Issue labels created (standing orders 9a, `route` -> `rotation`).

**Not proven yet (your file proves it):** every API shape the probe uses is [assumed] until your file comes back.

## What you do
1. Quit the game fully. Unzip `ClassIntel_M1_v0.1.0-m1.zip` into `_forever_\Interface\AddOns\` (two folders: ClassIntel, ClassIntelCheck). Start the game.
2. Log in on a **Paladin**. Within about 5 s chat says `ClassIntelCheck: run 1 saved (Paladin, level N): ...`. Write down the numbers.
3. Open your talent window and write down the points in Holy / Protection / Retribution.
4. Type `/classintel`: the window opens on **My kit**; the bottom-left says `Paladin - level N`. Click the 4 tabs (each shows one sentence). Drag it, resize it from the bottom-right corner, press Escape (it closes). Type `/ci` (it opens; if not, another add-on owns `/ci`: say so).
5. With the window open, fight a mob: the window hides, and comes back after combat. Any red error: copy its text.
6. Type `/cicheck` (chat: `run 2 saved ...`), then `/reload`, then `/classintel` once more (it should still open).
7. If you can: repeat steps 2 and 6 on a Paladin below level 10, and on any level 60. Spending a talent point also saves a run.
8. Send: `WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua`, your talent points per tree for each Paladin, and any error text.

## Reply to send
> M1 tested. File attached. Talent points: <Holy/Prot/Ret per character>. Window: <ok / problems>. Errors: <none / text>.

## Package block
- version: 0.1.0-m1 (ClassIntel and ClassIntelCheck)
- matches main? no: main is efeea4a (Phase 0 docs); this is PR #2
- reload or restart: **full client restart** (new add-on folders)
- install steps: quit the game; unzip into `_forever_\Interface\AddOns\`; start the game
- rollback: delete the `ClassIntel` and `ClassIntelCheck` folders
- file: `ClassIntel_M1_v0.1.0-m1.zip`, sha256 in the chat reply (built by `python3 tools/build_package.py`)
