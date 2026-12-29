# M3 part 6 report: Warlock, plus the Druid and Mage situation review (0.3.8-m3)

## What changed
- **Warlock My kit** (`Data/Warlock.lua`): 56 abilities, each with a role and our own line.
  - Forever-only spells are labelled sim, from WoWSims code: Bane of Agony, Bane of Doom, Bane of Havoc, Wrack, Conflagrate, Incinerate and Shadowburn.
  - Five terms: Soul Shard, Demon, Damage over time, Bane, Drain tanking.
- **How to play** (`Data/WarlockPlay.lua`), with WoWSims build files `aff_wrack`, `demo_shadow_brand` and `destro` (the build's `player.rotation`):
  - **Affliction:** Corruption, Bane of Agony and Siphon Life; Wrack; Life Tap. With Nightfall, the Nightfall build adds an instant Shadow Bolt on Shadow Trance.
  - **Demonology:** with Demonic Brand, the Demonic Brand build adds Searing Pain to brand the enemy for your demon. Immolate on each enemy and Hellfire when there are several.
  - **Destruction:** pull with Immolate. Conflagrate, Shadowburn and Incinerate show once you have them. Bane of Havoc with several enemies.
  - **Every spec:** a buff step (with the demon sent in first) and Fear for a second enemy, alone only. The wand step is for Questing and Tough enemy; Life Tap is used between fights.
  - **Starter steps** below level 10 come from the guides.
- **Left out of leveling, each with its reason:**
  - Revelation, a weapon enchant.
  - Blood Fury, an Orc racial.
  - Level 60 items.
  - Death Coil: the list uses it only in a fight's last second. My kit lists it as crowd control.
  - Soul Fire: it uses a Soul Shard.
  - Destruction's Searing Pain.
  - Amplify Curse, which is folded into the Bane of Agony step.
- **Situations (D-020):** Bane of Doom, Bane of Agony and Siphon Life are left out of Questing and Dungeon: trash, and named under the steps (sim).
- **Druid and Mage review:**
  - Fire's Scorch is now a long-fight step (sim). Its 5-stack Fire Vulnerability comes from Improved Scorch's trigger, so `tools/import_learn.py` reads that debuff's row.
  - Bear Swipe is for Several enemies and Dungeon: trash only.
  - The Mage starter's Polymorph step is for alone only.
  - Resto's leftover Alone / In a group toggle is removed.
- **Probe:** E-18 and E-20 now cover Nightfall and Demonic Brand.
- **Tests:** the "class with no data" tests now use Hunter.

## Your call
- **Bane of Agony:** the long-fight rule leaves it out of Questing. Both guides use it on quest mobs, and Warcraft Tavern pulls with it. I followed your rule. Say if the guides should win for this spell.

## Gaps
- Neither guide gives Warlock advice on dungeons, threat or tough enemies that we could use, so no such steps are written.
- The guides disagree on the Felhunter (Method: skip it; Tavern: useful). No step names it.
- No Warlock line is checked against the game's tooltips yet.

## Checks
- 331 Lua tests pass on 5.1 and 5.3.
  - 12 new: 8 Warlock, 4 Druid/Mage situation.
  - Also Warlock ideal-rotation cases for Nightfall and Demonic Brand.
- Both importers' `--check` pass; test_import 4/4; test_levelsim 35/35.
- 9 deliberate breaks, all caught.
- Two builds give the same sha256.

## What you do
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`. The zip has parts 1 to 5 and the D-020 package too.
2. On a Warlock, type `/classintel`. Check that Home shows your spec, then open My kit. Hover Bane of Agony, Wrack (if you have it) and Fear, and compare our line with the game's tooltip. Note any ability under Other that belongs elsewhere.
3. Open How to play. Check the steps while questing, and the line naming what is left out. Click Several enemies (Fear should show), then Dungeon: boss (Bane of Agony should show).
4. Check the gold note, then click "Show the ideal rotation".
5. On a Mage with Fire talents, check that Questing names Scorch as left out and Dungeon: boss lists it.
6. Type `/cicheck`, then `/reload`, and send `ClassIntelCheck.lua`.

## Reply to send
> 0.3.8-m3 tested on Warlock <level/spec>. File attached. My kit lines vs tooltips: <ok / list>. Under Other: <list>. How to play: <ok / ..>. Situations: <ok / ..>. Bane of Agony in Questing: <rule / guide>. Errors: <none / text>.

## Package block
- **Version:** 0.3.8-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.7-m3 (commit `80e9fae`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.8-m3.zip`, sha256 `80400b4231dc6a864cdb328e7d2b4900f195d96943dafa1d2d894f760feda2c0`
