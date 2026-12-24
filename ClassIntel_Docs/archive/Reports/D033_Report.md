# D-033 report: health formula, buffs, no-gear key, 1.60.2 PTR readiness

Package 0.3.20-m3 replaces 0.3.19-m3. Nothing in it is tried in game yet.

## 1. Health formula in the sim, and the sanity grid
- `bandsim.py` now computes health as (basehp + min(Sta, 20) + 15 × (Sta − 20)) × race share + flat buffs. The scaling by recorded health is gone. The model version is now `d033-1`, so old band results are kept apart, never mixed in.
- **Your 6 cases all reproduce exactly:** 586; 4,761, 5,121 and 6,546; 723 and 783.
- **Grid, levels 13, 15 and 19, 60 fights each, enemies 3 s apart, no potions, base stats from the local CMaNGOS levelstats (Human):**

| Class, level | No gear | +4 Sta from gear | +4 Sta and +300 world buff | +4 Sta, armor −50% / +50% |
|---|---|---|---|---|
| Warrior 13 | 100% / 100% | 90% / 100% | 0% / 98% | 97% / 80% (2 enemies) |
| Warrior 15 | 100% / 100% | 90% / 100% | 0% / 100% | 98% / 63% |
| Warrior 19 | 100% / 100% | 100% / 100% | 53% / 100% | 100% / 100% |
| Paladin 13 | 33% / 100% | 2% / 100% | 0% / 68% | 17% / 0% |
| Paladin 15 | 28% / 100% | 10% / 100% | 0% / 98% | 45% / 0% |
| Paladin 19 | 98% / 100% | 93% / 100% | 3% / 100% | 100% / 67% |
| Mage 13–19 | 100% / 100% | 100% / 100% | 3–100% / 100% | 100% |

Each cell gives the share of fights that died: 2 enemies / 3 enemies (the last column is 2 enemies only).
- **Correction to D-031:** the recorded 783 included Might of Stormwind's +300. Without it, the Warrior and the Mage still die to 2 enemies almost every time. So health was not the main gap. The cause is still on the damage side: enemy damage, our own damage, or armor (armor alone moves the Warrior 15 from 98% to 63%).

## 2. Buffs on each stats record (probe)
- E-17 saves every helpful aura (name and spell ID, up to 40). It flags world buffs and health or Stamina buffs: Fortitude, Mark and Gift of the Wild, Blood Pact, Elixir of Fortitude, Mol'dar's Moxie and Might of Stormwind.
- The record gets `buffed = true` when any of those are on.
- Buffs are matched by spell ID, so a non-English client works too. Might of Stormwind is matched by name until a record shows its ID.

## 3. Mana
- I can't fit mana yet: this session has no Paladin or Priest mana record.
- The model keeps the Classic rule, 15 mana per Intellect above 20, times the race share.
- `tools/levelsim/fit_stats.py` reads your `ClassIntelCheck.lua` and prints, for each record, the recorded health and mana, the formula's value, and the per-Stamina and per-Intellect value that fits it exactly. It strips Might of Stormwind's +300 health.
- An Undead Paladin has no Classic row, so the tool uses the class's own basehp and basemana.

## 4. No-gear key
Stats keys now end `:gearnone` or `:gearworn`, so a geared reading never overwrites a naked one. An old secret record under the old key goes on the next plain read; an old plain one stays.

## 5–6. One TOC for live and the PTR
- Both TOCs now say `## Interface: 16001, 16002`.
- The build refuses an Interface line that lacks either number, repeats one, or isn't made of 5-digit numbers (`Tests/test_build.py`).
- The static test checks both TOCs carry the same line.

## 7. 1.60.2 and our data
- **Blizzard:** the 15 December PTR post gives no change list ("patch details are coming soon").
- **Datamined, not confirmed** (foreverchanges.pro, PTR build 1.60.2.71567, 19 December):

| Change | Touches | Action |
|---|---|---|
| Sunder Armor now puts on one shared effect, "Sundered Armor" (same numbers, 5 stacks, 30 s) | Warrior My kit and steps (no numbers stated) | None now; E-25 checks the debuff |
| Expose Armor now sets Sundered Armor's stacks, 1 per combo point | Rogue Expose Armor line and its dungeon-boss step | After confirmation and 1.60.2 live: say it adds nothing while a Warrior keeps 5 Sunders up (queued) |
| Bastion (Protection Warrior) only raises physical damage | Learn.lua holds its tree position only | None |
| New mounts; no riding level or speed change | Movement model | None |
| No add-on or Lua API change reported | — | E-25 records the build; `discover` already lists every API we use |

- **WoWSims Forever:** no 1.60.2 commit. Its newest game data is 1.60.1.71542 (21 December). Since our pin `784897e` it changed some live rotations: Warrior Arms Cleave at 30 rage, Fury Whirlwind before Execute, Protection Warrior offensive talents, Protection Paladin Holy Shock, and a new judgement removing the old one. That's a re-pin question for you, not a 1.60.2 one.
- **Live hotfixes since our pin** (Blizzard, 15–21 December), not 1.60.2: Spearing Strike now gains rage and has a 15 s cooldown, Mortal Strike does 150% weapon damage, Holy Shock heals more, and Mage damage goes up on 22 December. Our lines state none of those numbers, but the sim's spell rows are from the pin.
- **New probe check E-25:**
  - Every run saves `GetBuildInfo`, and is marked PTR at interface 16002.
  - After your Sunder Armor or Expose Armor, it saves the debuff it put on the target: name, ID and most stacks.

## Tests
- 430 Lua tests pass on 5.1 and 5.3, including 11 new ones: buffs, the UnitBuff fallback, a non-English Stamina buff, secret auras, the no-gear key, the build, and Sunder and Expose debuffs.
- Python: `test_d030` has 8 new formula checks; `test_fitstats` and `test_build` are new.
- All 16 deliberate breaks in the new code are caught.

## Your steps

**A. Update your copy of the branch**
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull
```

**B. Live (1.60.1)**
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. On the Paladin and a Priest, type `/cicheck` with no buffs on, then again with Fortitude or Might of Stormwind on. Log out.
3. From the ClassIntel folder, run the mana and health fit against your live file:
```bash
python tools\levelsim\fit_stats.py "C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua" --levelstats ClassIntel_levelsim\levelstats.csv
```

**C. 1.60.2 PTR (`_classic_beta_`)**
1. Start the PTR (`WowT.exe`), log in once on any character so the `WTF` folder is made, then log out.
2. Make `C:\Program Files (x86)\World of Warcraft\_classic_beta_\Interface\AddOns\` if it isn't there. Copy both folders from the zip into it, then log in and type `/reload`.
3. Wait for `run N saved`, then type `/cicheck`.
4. On two classes (one of them a Warrior or Rogue if you can), type `/classintel` and click Home, My kit, How to play and Trainer. Note anything blank, cut off or wrong.
5. As a Warrior, use Sunder Armor on a mob; as a Rogue, use Expose Armor. Wait 1 second each time.
6. Log out and send `_classic_beta_\WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua`.

**Reply to send:**
> 0.3.20-m3 tested. Live fit: <paste fit_stats lines>. PTR: loads <yes / no>, build <..>, Home / My kit / How to play / Trainer on <class>, <class>: <ok / problems>. Sunder/Expose debuff: <name>. Errors: <none / text>. File attached.

No CurseForge release until the PTR test passes and 1.60.2 is live (D-033 point 9).

**Package block:**
- **Version:** 0.3.20-m3 (both add-ons: Interface 16001, 16002; ClassIntelCheck: buffs, no-gear key, build, E-25)
- **Matches main?** No: main is `345b552`; this is PR #4
- **Reload or restart:** `/reload`
- **Install:** live: replace both folders in `_forever_\Interface\AddOns\`; PTR: copy both into `_classic_beta_\Interface\AddOns\`; then `/reload`
- **Rollback:** put back 0.3.19-m3, then `/reload`; on the PTR, delete both folders
- **File:** `ClassIntel_M3_v0.3.20-m3.zip`, sha256 `848f2c86cbb2b1d2c85d98f446e86d759f6345668a3eb2dff94d33d50054bcad`

Sources: [Blizzard 1.60.2 PTR post (mirror)](https://classicwowforever.com/blue-tracker/the-wow-forever-patch-1-60-2-public-test-realm/), [ForeverChanges patch notes (datamined)](https://foreverchanges.pro/patch-notes), [1.60.2 PTR forum](https://us.forums.blizzard.com/en/wow/c/in-development/wow-forever-patch-1602-ptr/355).

## 8. API diff, 1.60.1 to 1.60.2 (your second message)
- **Source:** [Warcraft Wiki, Patch 1.60.2/API changes](https://warcraft.wiki.gg/wiki/Patch_1.60.2/API_changes). It's a community summary of 1.60.1 build 71139 against 1.60.2 build 71567, TOC 16002. It isn't a Blizzard publication, and its added/removed split is read from counts. Townlong Yak lists no 1.60.2 build.
- **What we call:** 87 game functions and 17 events. That's the C_AddOns, C_ClassTalents, C_Item, C_SpecializationInfo, C_Spell, C_SpellBook, C_Timer, C_TooltipInfo, C_Traits and C_UnitAuras calls, the Unit*, Get* and trainer globals, and the login, level, talent, trainer, combat, target, form, cast, health and power events.
- **Changed or removed: none of them.** The only change in a namespace we use is an added function, `C_TooltipInfo.GetMawBuff`, which we don't call. The removed functions are `C_Bank.ShouldUsePlayerBagsInBank` and six `C_Navigation` calls; we call neither. The added and removed events (`COMMODITY_PRICE_UNAVAILABLE_SELF_FOUND`, `NAVIGATION_FRAME_DESTROYED`) aren't ours.
- **Behaviour changes in the PTR posts:**
  - `UnitFullName` and `UnitNameUnmodified` now return secret values. We call neither, and no name is ever read.
  - `C_Navigation`, `C_SuperTrack` and `C_QuestLog.GetDistanceSqToQuest` are restricted. We don't use them.

**The guards, should any of it change anyway:**

| What we call | Guard |
|---|---|
| Every game function | Called by name under pcall (`P.Call` / `P.CallIn`, `NS.call` / `NS.callIn`). A missing or changed function gives nil, never an error. |
| Every number from the game | `P.Num` / `NS.num` (D-032): a secret value or a non-number gives nil. |
| Strings and flags | `open()` and `NS.plain`: a secret value is never compared or saved. |
| Spellbook | The modern C_SpellBook path, else the old spell-tab globals. |
| Known spells | `C_SpellBook.IsSpellKnown`, then `IsSpellKnown`, then `IsPlayerSpell`. |
| Spell info | `C_Spell`, else the old `GetSpellInfo`. |
| Auras | `C_UnitAuras`, else `UnitBuff` / `UnitDebuff`. |
| Add-on check | `C_AddOns.IsAddOnLoaded`, else `IsAddOnLoaded`. |
| Events | Registered under pcall; an event the client lacks is skipped. |

- **The probe on the PTR:** each run already saves the list of every function in our namespaces and our globals (`discover`), and now the build (E-25). Your PTR file will show it directly.
