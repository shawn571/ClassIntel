# D-032 report: the probe crash on secret stats

Package 0.3.19-m3 replaces 0.3.18-m3. Nothing in it is tried in game yet.

## The cause
`RecordStats` compared a form record with the no-form record at the same level and loadout by subtracting each stat. Your 0.3.1-m3 no-form record held the string "secret" for every stat, so the subtraction raised an error. That call was not guarded, so it stopped the whole login run.

## The fix
- **Differences:** a stat's difference is a number only when both sides are plain numbers; it is "secret" when either side is secret, and "n/a" when one is missing.
- **Secret records:** a read with any secret field is marked (`statsSecret`, `secretFields`, `inCombat`). It is never used as the no-form base: the form record then says so instead of a made-up number. It never replaces a plain record, and the next plain read replaces it (your old record goes on the next plain login read).
- **No crash path:** the stats record runs under pcall; if it fails, the run is saved with `E17.recordError`.

## Audit: arithmetic on game or saved values
| Where | What | Now |
|---|---|---|
| Probe Run.lua | vsNoForm; E-12 talent sums | NS.diff; NS.num |
| Probe Checks.lua | spellbook offsets, talent ranks, levels, gear sums, weapon damage estimate, trainer levels (23 places) | NS.num |
| Probe Leveling.lua | game clock (fight, rest and travel times), levels, XP, health and mana | NS.num (the clock used to pass "secret" on to subtraction) |
| ClassIntel Platform.lua | player level | P.Num |
| ClassIntel Game.lua | spellbook counts and offsets, talent ranks, group order, trainer count and levels, situation levels (11 places) | P.Num |
| ClassIntel Core | levels and ranks from the saved file | already plain: written only from guarded numbers |

## New probe check E-24
Every E-17 read with secret fields is logged in `statsSecretLog` (the last 20): the run's reason, whether you were in combat, form, level and how many fields. That answers whether it's combat only or a form change.

## Tests
- 13 new tests: your old record shape under your exact key, and the same shape on a form-2 login run; replace and keep rules; a live flagged value; a raw secret value; a secret base; a plain base with one secret stat; a failing stats record; a secret game clock; every unit, stat and time call returning a secret, with both a number stub and a stub that errors on any arithmetic; and in ClassIntel, the player level, the situation and a trainer level.
- All of them fail on 0.3.18-m3, with your exact error text where it applies.
- 419 Lua tests pass on 5.1 and 5.3. All 10 deliberate breaks in the new code are caught. Python tests are unchanged and pass.

## Your steps
1. Update your copy of the branch:
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull
```
2. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
3. On the Paladin 60 Ret, log in with Retribution Aura on. Chat should say `run N saved` with no error.
4. Type `/cicheck` out of combat, then once during a fight, then once right after changing aura.
5. Log out and send `ClassIntelCheck.lua`. Check that `statsSecretLog` is there if any read came back secret, and that the old `...:form0` record now holds numbers.

**Reply to send:**
> 0.3.19-m3 tested. File attached. Login error: <none / text>. statsSecretLog: <empty / N entries, in combat yes/no, reasons>. Old form0 record: <numbers / still secret>.

**Package block:**
- **Version:** 0.3.19-m3 (ClassIntelCheck: the crash fix and E-24; ClassIntel: the number guard)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.17-m3 (0.3.18-m3 has the same crash), then `/reload`
- **File:** `ClassIntel_M3_v0.3.19-m3.zip`, sha256 `99600eca4ed014a2b9a6843e9aa632dce7946cde23b4ad2fc25f5d6453314e8f`
