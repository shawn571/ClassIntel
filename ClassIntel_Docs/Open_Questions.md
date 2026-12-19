# ClassIntel - Open questions for the user

DATE: 2026-12-18. **All answered by the user in D-002 (Decisions.md).** Kept for the record.

| ID | Question | Why it matters | Recommended |
|---|---|---|---|
| Q-01 | Approve Phase 0 docs and start M1 (probe add-on + skeleton)? | Gate: no code before approval | Yes |
| Q-02 | **Licences differ: BiSIntel is GPL-3.0, ClassIntel is MIT.** BiSIntel also has no published interface for other add-ons (only its internal `_G.BiSIntel` functions). OK to (a) never copy BiSIntel code or data, and (b) ask the BiSIntel session to add a small documented `BiSIntel.API` (version, "is there a list for spec X", "open your window on spec X")? | "Read the BiSIntel API if available" - none exists yet; calling internal functions would break when BiSIntel changes | (a) yes; (b) yes, tiny API, one BiSIntel milestone; until then a text-only handoff |
| Q-03 | At level 60, BiSIntel already shows a WoWSims rotation per spec. Should ClassIntel's "How to play" at 60 still show its own short list, or hand over to BiSIntel's Rotation page? | "Never duplicate it" | Keep ClassIntel's short plain list (it's the same sim, trimmed and plain), add "Full rotation: BiSIntel" link; no consumables, no gear |
| Q-04 | Guide sites may describe Classic Era, not Forever (Forever changed Paladin: Seal of Fury, Holy Shock...). Add Blizzard's Forever notes as a 5th source, and label tips "classic guide" where the guide isn't Forever-specific? | Wrong tips for a new player | Yes to both |
| Q-05 | Talent advice: v1 names the spec only, no "spend your next point here". OK? | Scope; good talent advice per level is a big data job | Yes, later milestone if wanted |
| Q-06 | Gear hint v1: equipped weapon and main stat only; no hover on bag or quest-reward items. OK? | Hover hooks the item tooltip: more risk and work | Yes; hover in a later milestone |
| Q-07 | The repo has no `.github`, tests or issue labels yet. Create the issue labels from standing orders 9a with M1? | Standing orders 9a | Yes |
| Q-08 | Saved data keys characters by "Name-Realm" on your PC (never in the repo). OK, or use a counter? | Saved-data format needs your approval | Name-Realm (standard; the repo never sees it) |
| Q-09 | Class order after Paladin? | Plan M7+ | Druid (most role cards: tank, heal, damage), Warrior, Priest, Shaman, then the rest |
| Q-10 | Docs-only standing approval (EmpireIntel D-049/D-051) for ClassIntel too? | Without it every docs PR waits for you | Yes, same file list as EmpireIntel |
| Q-11 | Slash `/ci` as the short form (only if free)? | Name clash | Yes |
| Q-12 | Your message says WoWSims rotations are `apls/*.apl.json`; BiSIntel's record at WoWSims commit `15200dc` shows Paladin Ret/Prot as `apls/default.apl.siml` and Holy as `holy/builds/holy_testing.build.json`. M3's importer reads whichever the pinned commit has. OK? | Repo record and your message disagree | Yes; the M3 report names the exact files |
