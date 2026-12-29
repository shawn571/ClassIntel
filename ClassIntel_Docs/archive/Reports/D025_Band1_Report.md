# D-025 band 1 (levels 1-9): leveling model for every class, and probe 0.3.14-m3

## What is built
- `tools/levelsim/bandsim.py` (ours, MIT, standard library). Shared core plus one kit per class, reading Learn.lua (learn levels) and WoWSims rows at 784897e (costs, casts, cooldowns, effects, CreatureStatsByLevel).
- Resources: mana, rage (classic formula), energy and combo points. The Shocks share one cooldown (D-024). Warlock Imp (Firebolt). Long buffs (Thorns, Lightning Shield, Rockbiter) carry from pull to pull. Frostbolt's slow keeps a mob off longer. Rockbiter adds the attack power its Forever passive gives.
- Band 1 has no talents: talents in Learn.lua are left out of the kit.
- Scored by seconds per mob: kill + rest + travel + deaths. Run for 1 and 3 mobs at 3 gear levels (weak, typical, good; PLACEHOLDER multipliers). Wands only for Mage, Warlock and Priest (D-022).
- Ways compared (2-4 per class):

| Class | Ways |
|---|---|
| Warrior | Heroic Strike only; Rend + Heroic Strike; Thunder Clap + Rend + Heroic Strike |
| Paladin | Seal; Seal + Judgement; + Holy Strike |
| Rogue | Eviscerate at 5 or at 3 points |
| Hunter | Auto; Arcane; Sting + Arcane; kiting with Concussive Shot (8) |
| Mage | Fireball; Frostbolt (slow); two bolts then wand; Fire Blast mix |
| Warlock | Shadow Bolt; dots then wand; dots then Shadow Bolt |
| Priest | Smite; Pain then wand; Smite + Pain (all with Shield) |
| Druid | Wrath; Moonfire + Wrath; two Wraths then melee; Thorns then melee |
| Shaman | Rockbiter + Lightning Shield + melee; + Earth Shock; Lightning Bolt pull + Earth Shock |

- Commands: `run` (checkpoint per class and level, `--resume`, PAUSE, low priority, cores - 2 workers, refuses a full folder without `--resume`); `verdict` (wins at every gear / depends on gear / tie under 3%, in plain words); `fit` (E-19 schema 2, per class: damage, mob damage and drink multipliers, kill and rest error; calibrated only at 30+ fights and both errors within 20%); `estimate`; `selftest`.
- `run_band.ps1` (PowerShell 5.1 rules of D-016) and `run_band.sh`.

## Probe (0.3.14-m3): E-19 schema 2
- E-19 is kept per class and across probe versions; schema 1 rows are kept under `legacy`.
- New fields: travel time (capped at 120 s), tough fights, and spell IDs cast per level (UNIT_SPELLCAST_SUCCEEDED; the cast GUID is never saved).

## Results here (placeholders, not findings)
- Uncalibrated: every class reads "NOT calibrated: no sim step". Nothing is exported to the add-on; a test checks this.
- Placeholder verdicts at typical gear show the shape only. For example: Mage with one enemy, the Fire Blast mix; Druid with three enemies, Thorns and melee; Hunter with three, kiting.

## Time
- 1,566 scores, 0.34 s each here: about 53 s on 10 workers here, about **2-3 min on your PC** (x2.5, D-017).

## Checks
- `Tests/test_bandsim.py`: all checks pass, among them crash then resume equals an unbroken run, `--resume` runs only what is missing, PAUSE, verdict, fit recovery and the PowerShell 5.1 rules.
- Lua: 388 pass on 5.1 and 5.3. Python suites pass; both importers' `--check` pass.
- Deliberate breaks: 21 in bandsim, all caught (3 slipped through at first; each now has its own test) plus 3 in Leveling.lua, all caught.

## Not done / next
- The fit needs your 1-9 leveling file. Band 2 (10-19) is planned in the code comments: talents in the band, Sunder stacks, the Hunter pet, Shaman Rockbiter against Flametongue at three weapon speeds, and the three Enhancement Flame Shock options.
- The add-on's "when an enemy reaches you" step per ranged class is queued as the next add-on part.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. Make a new character of each class and level it to 10 with ClassIntelCheck installed. Play as you normally would; a mix of ways is fine.
3. Log out, then run, from the ClassIntel folder:
   `powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -Band 1 -E19 <path>\WTF\Account\<account>\SavedVariables\ClassIntelCheck.lua`
4. Send `ClassIntel_band_results.txt` and `ClassIntelCheck.lua`.

Reply to send:
> 0.3.14-m3 tested. Leveled 1-9: <classes>. Files attached. Errors: <none / text>.

## Package block
- **Version:** 0.3.14-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.13-m3 (commit `b3aafac`), then `/reload`. The E-19 data stays in its new form.
- **File:** `ClassIntel_M3_v0.3.14-m3.zip`, sha256 `da0424918ea368b57387a6e304357ec3429cfc498d671df0e657c79b10a198bb`
