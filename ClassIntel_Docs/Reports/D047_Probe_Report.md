# D-047 report: 1.0.3 test package (probe E-27, weapons)
- **Why 1.0.3:** 1.0.2 was already sent, and a sent version never changes. 1.0.3 = 1.0.2 (D-046) + E-27 + one Rogue fix.
- **Rogue fix:** the opener now says "then Ambush with a dagger in your main hand" (your answer 1; WoWSims `ambush.go` checks for a main-hand dagger). No other Subtlety fix was on record, so this is the one in the package.
- **Probe E-27** (ClassIntelCheck only), at every run and on each weapon change out of combat (`UNIT_INVENTORY_CHANGED`):
  - main hand, off hand, ranged: item ID, weapon type (class and subclass IDs, the game's type text), one-hand or two-hand (equip location), DPS;
  - speed per hand (`UnitAttackSpeed`, `UnitRangedDamage`);
  - poison or imbue per hand: on or off, charges, time left, enchant ID (`GetWeaponEnchantInfo`);
  - dual wield (`CanDualWield`, `IsPlayerSpell(674)`);
  - the skill list: name, rank, max (`GetNumSkillLines` / `GetSkillLineInfo`).
  - Each part records the call that worked, or "missing". A secret value is saved as "secret". No item links, names or GUIDs.
  - Saved: `runs[n].weapons`, and `weapons[CLASS]` (the newest, plus up to 20 weapon setups seen, the oldest dropped).
- **Checks:** Lua 516/516 on 5.1 and 5.3; every Python suite; check_docs; release check. 7 of 7 deliberate breaks caught (1 slipped at first: a secret dual-wield flag read as true; its test is added). Two builds give the same sha256.
- **D-048 (Macros):** the plan is in `D048_Macros_Plan.md`; no code.

## Test steps (live: Rogue, Warrior, Shaman, Hunter)
1. Update your local copy of the branch, in your ClassIntel folder:
   ```bash
   git fetch origin claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git checkout claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git pull
   ```
2. Replace both folders in `_forever_\Interface\AddOns\`, then type `/reload`.
3. On each character: `/cicheck`. Then, out of combat, swap a weapon (or take one off and put it back) and put a poison or imbue on if you have one, then `/cicheck` again.
4. Rogue: one run with a dagger in the main hand and one without. Warrior: two-hander, then one-hander and shield (or two one-handers). Hunter: with a melee weapon and a ranged weapon.
5. Log out, and say "logged out, check".

## Reply to send
> 1.0.3 E-27 on <Rogue/Warrior/Shaman/Hunter, levels>. Weapon swaps: <done>. Errors: <none / text>. Logged out, check.

## Package block
- **Version:** 1.0.3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `20739d1` (1.0.0); this is PR #5 (1.0.1 to 1.0.3)
- **Reload or restart:** `/reload`
- **Install:** replace both folders, then `/reload`
- **Rollback:** 1.0.2 (`ClassIntel_pkg_v1.0.2.zip`, `d997377a…`), then `/reload`
- **File:** `ClassIntel_pkg_v1.0.3.zip`, sha256 `8667828679a905bca3322191a39b28b1d8ee6230a06695f69717716acae66551`
