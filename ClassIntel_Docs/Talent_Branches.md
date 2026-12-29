# Talent branches in the WoWSims Forever lists (D-014)

WoWSims Forever `fd91935` (D-034; the scan gives the same table as at `784897e`). The first table was made by `python3 tools/wowsims_scan.py <checkout>` (ours) and is regenerated on each new pin. Sources: **sim** = the WoWSims file; **game** = read in game; **guide** = a named guide, in our words.

## 1. What each list branches on (generated)

| File | Talents | Spells known | Auras known | Mob type | Gear |
|---|---|---|---|---|---|
| druid/feralbear/apls/adaptive.apl.siml | - | elunes_light, faerie_fire, jom_gabbar, lacerate, other.defensive_potion, other.offensive_potion, primal_bite | vindication | - | adaptive_combat_assistant, arena_grand_master, badge_of_the_swarmguard, defilers_talisman, earthstrike, flamebreak_talisman, goblin_sapper_charge, item_swap, kiss_of_the_spider, major_healthstone, manual_crowd_pummeler, molten_heart_of_the_mountain, slayers_crest, smoking_heart_of_the_mountain, talisman_of_arathor, vigilance_charm |
| druid/feralcat/apls/adaptive.apl.siml | blood_frenzy, predatory_discipline, shifting_power, shredding_attacks | elunes_light, faerie_fire, other.offensive_potion, other.resource_potion | energized, faerie_fire_external, reduced_claw_and_rake_cost | - | dark_rune, demonic_rune, item_swap, manual_crowd_pummeler, thistle_tea |
| hunter/dps/apls/clean_weave.apl.siml | - | strider_kick | - | - | - |
| hunter/dps/apls/common.apl.siml | - | - | - | - | - |
| hunter/dps/apls/default.apl.siml | - | strider_kick | - | - | - |
| hunter/dps/apls/melee.apl.siml | - | - | - | - | - |
| hunter/dps/apls/normal_weave.apl.siml | - | - | - | - | - |
| hunter/dps/apls/pull.apl.siml | - | - | - | - | - |
| hunter/dps/apls/track.apl.siml | - | - | - | - | - |
| hunter/dps/apls/turret.apl.siml | - | - | - | - | - |
| hunter/dps/apls/turret_hawk.apl.siml | - | - | - | - | - |
| hunter/dps/apls/turret_multi.apl.siml | - | - | - | - | - |
| hunter/dps/apls/walk_in.apl.siml | - | - | - | - | - |
| hunter/dps/apls/weave_common.apl.siml | - | strider_kick | - | - | - |
| mage/dps/apls/arcane.apl.json | - | 1259705 | - | - | item 13937 |
| mage/dps/apls/arcaneFireFill.apl.json | - | 1259705 | - | - | item 13937 |
| mage/dps/apls/deepFire.apl.json | - | 1259705 | - | - | item 13937 |
| mage/dps/apls/ffb.apl.json | - | 1259705 | - | - | item 13937 |
| mage/dps/apls/frost.apl.json | - | - | - | - | item 13937 |
| paladin/holy/builds/holy_testing.build.json | - | - | - | - | item 12662, item 13444, item 20520 |
| paladin/protection/apls/default.apl.siml | consecrated_ground | - | - | - | - |
| paladin/retribution/apls/default.apl.siml | seal_of_command_rank1, unsealed_wrath | - | - | - | item_swap, manual_crowd_pummeler |
| paladin/retribution/apls/holy_shock.apl.siml | seal_of_command_rank1 | - | - | demon, undead | item_swap, manual_crowd_pummeler |
| paladin/retribution/apls/uw_sor_sof.apl.siml | - | - | - | - | - |
| priest/healer/builds/disc_testing.build.json | - | - | - | - | - |
| priest/healer/builds/holy_testing.build.json | - | - | - | - | item 12662, item 13444, item 20520 |
| rogue/dps/apls/default.apl.json | 1310711, 1316709, 1316709 r1, 1329256, 1329286, 1329286 r2, 1329286 r3, 1329286 r4, 1329286 r5, 13877, 14079, 14082 r2, 14171, 14177, 14183, 14278, 16511, 399956 | 1241584, 1259799, 1259812, 13750, 13877, 16511, 20572 | - | - | item 7676 |
| shaman/restoration/rotations/chain_heal.apl.json | - | - | - | - | item 12662 |
| shaman/restoration/rotations/mana_first.apl.json | - | - | - | - | item 12662 |
| warlock/dps/builds/aff_wrack.build.json | - | 18881 | 17794, 17941, 20572 | - | item 13937, item 249469, item 272438 |
| warlock/dps/builds/demo_fire_brand.build.json | - | - | - | - | item 13937, item 18820 |
| warlock/dps/builds/demo_shadow_brand.build.json | - | - | 1323392, 17794 | - | item 272438 |
| warlock/dps/builds/destro.build.json | - | - | - | - | item 13937, item 249469 |
| warlock/dps/builds/sm_ruin.build.json | - | - | - | - | item 13937 |
| warrior/dps/apls/arms.apl.json | 12862 r1 | - | 10612, 11551, 25289 | - | item 10646, item 10725, item 11566, item 13442, item 13965, item 18588, item 21670, item 21891, item 22954, item 23041, item 260814, item 274759, item 5631, item 5633 |
| warrior/dps/apls/fury.apl.json | 20500 r1 | 1310222 | 10612, 11551, 25289 | - | item 10646, item 10725, item 11566, item 13442, item 13965, item 18588, item 21670, item 21891, item 22954, item 23041, item 260814, item 274759, item 5631, item 5633 |
| warrior/dps/apls/fury_2h.apl.json | 20500 r1 | 1310222 | 10612, 11551, 25289 | MobTypeDragonkin, MobTypeGiant | item 10646, item 10725, item 11566, item 13442, item 13965, item 18588, item 21670, item 21891, item 22954, item 23041, item 260814, item 274759, item 5631, item 5633 |
| warrior/protection/apls/default.apl.json | - | - | 11551, 25289 | - | item 10646, item 10725, item 10830, item 11566, item 13965, item 15993, item 16005, item 18588, item 21670, item 22954, item 23041, item 260814, item 260816, item 260817, item 272437, item 272440, item 276145, item 284868, item 9421, item_swap |

## 2. Per class: files, what picks them, how ClassIntel reads it, what is unproven

| Class / spec | WoWSims file(s) | Branches on (sim) | What picks the file or variant | How ClassIntel reads it on Forever | Not proven yet (probe) | No list: guide steps |
|---|---|---|---|---|---|---|
| Paladin Retribution | `apls/default` (also `holy_shock`, `uw_sor_sof`) | talents Unsealed Wrath, Seal of Command (`seal_of_command_rank1`); gear: Manual Crowd Pummeler, item swap | default only (D-002 Q-12). Variant: Unsealed Wrath, else Seal of Command, else neither | bought talent names from the trait tree (C_Traits node, entry, definition, spell name; E-06 pass) | that Forever names them exactly "Unsealed Wrath" and "Seal of Command" (E-18, 0.3.1) | Method, Warcraft Tavern (0.3.0) |
| Paladin Protection | `apls/default` | talent Consecrated Ground | variant: Consecrated Ground or not | as above | "Consecrated Ground" (E-18) | as above |
| Paladin Holy | `builds/holy_testing.build.json` (test build) | items only (mana potions, runes) | one list | n/a | n/a | as above |
| Warrior Arms | `dps/apls/arms.apl.json` | talent Improved Slam (12862 r1); auras known Windfury Totem 10612 and Battle Shout 11551 / 25289 (raid buffs); items | one list. Variant: Improved Slam or not (0.3.2) | bought talent name (E-18) | "Improved Slam" (E-18, 0.3.2) | Method, Warcraft Tavern (0.3.2) |
| Warrior Fury | `dps/apls/fury.apl.json` (`fury_2h.apl.json` gives the same order of spells at `784897e`, only rage numbers differ, so one list for either weapon) | talent Improved Berserker Rage (20500 r1); spell known Spearing Strike (1310222, an Arms talent: much more damage to Giants and Dragonkin, sim/warrior/talents_arms.go); raid buffs; items | one list. Variant: Improved Berserker Rage or not (0.3.2); the Spearing Strike step shows when you know it | bought talent name; spellbook | "Improved Berserker Rage", "Spearing Strike" (E-18) | as above |
| Warrior Protection | `protection/apls/default.apl.json` | raid Battle Shout; items; item swap (Execute weapon) | one list | n/a | n/a | as above |
| Rogue (all) | `apls/default.apl.json` | 15 talents: Blade Flurry 13877, Improved Ambush 14079, Dirty Deeds 14082 r2, Serrated Blades 14171, Cold Blood 14177, Premeditation 14183, Ghostly Strike 14278, Hemorrhage 16511, Mutilate 399956, Flawless Execution 1310711, Death Mark 1316709, Blood Splatter 1329256, Boot Knife 1329286 r2-5; spells known Adrenaline Rush 13750, Mutilate 1241584, racials | one list for all three specs (0.3.3). Assassination: Mutilate and Blood Splatter, Mutilate, Blood Splatter, or neither. Combat: Flawless Execution or not. Subtlety: Hemorrhage and Boot Knife, Boot Knife, Hemorrhage, or neither. Other talents teach a step's spell or have a reason | bought talent names; spellbook | "Mutilate", "Blood Splatter", "Flawless Execution", "Boot Knife", "Hemorrhage" (E-18, 0.3.3) | Method, Warcraft Tavern (0.3.3) |
| Druid Feral (cat) | `feralcat/apls/adaptive.apl.siml` | talents Blood Frenzy, Predatory Discipline, Shifting Power, Shredding Attacks; gear | one list, variant Shredding Attacks; Blood Frenzy and Predatory Discipline covered by reasons | trait tree names | names | written (0.3.5-m3) |
| Druid Feral (bear) | `feralbear/apls/adaptive.apl.siml` | spells known (Lacerate, Faerie Fire...), many trinkets | one list; the Bear Form button on Feral | spellbook | n/a | written (0.3.5-m3) |
| Druid Balance | `balance/defaults.siml` (not under ui/specs) | talent Eclipse; racial | variant Eclipse | trait tree names | names | written (0.3.5-m3) |
| Druid Restoration | none | - | - | - | - | guide only (Method, Warcraft Tavern) |
| Hunter (all) | 11 lists: `default`, `clean_weave`, `normal_weave`, `melee`, `turret*`, `track`, `walk_in`, `pull`, `common`, `weave_common`; builds bm, mm, sv | spell known Strider Kick; the build files pick a list | the build (spec) picks the list | spec (game) | one ranged list for every spec: `turret.apl.siml` (the MM and SV builds; BM uses `turret_hawk`, the same list with its Summon Hawk toggle on). The toggles are variables, not talent checks: no variants. Summon Hawk, Sniper Shot and Bestial Wrath are talent spells, shown once known. The weave and melee lists are level 60 two-hander builds, not used | written (0.3.10-m3) |
| Mage (all) | `arcane`, `arcaneFireFill`, `deepFire`, `ffb`, `frost` | spell 1259705 (a Skyborne racial); item 13937 | one list per build: Arcane -> `arcane`, Fire -> `deepFire`, Frost -> `frost` (presets.ts); `ffb` and `arcaneFireFill` are two-tree level 60 builds, not used. The lists' proc auras pick our variants: Arcane Blast and Missile Barrage; Heating Up and Improved Scorch; Fingers of Frost and Winter's Chill. On top of any of them (D-022, not in the lists): Wand Specialization (Arcane tier 1) moves the wand step up | spec (game); talents by name | names | written (0.3.6-m3; wand 0.3.9-m3) |
| Warlock (all) | builds `aff_wrack`, `demo_fire_brand`, `demo_shadow_brand`, `destro`, `sm_ruin` | Siphon Life 18881; auras Shadow Trance 17941 (Nightfall's proc), Shadow Vulnerability 17794 (Improved Shadow Bolt), Revelation 1323392 (a weapon enchant), Blood Fury 20572 (Orc racial); the number of enemies; the fight's time left; items | one list per spec, from the build whose points sit in its tree: Affliction -> `aff_wrack`, Demonology -> `demo_shadow_brand` (`demo_fire_brand` is its Imp variant), Destruction -> `destro`; `sm_ruin` is a two-tree build, not used. Variants: Nightfall (an instant Shadow Bolt on Shadow Trance), Demonic Brand (Searing Pain to brand the enemy). Conflagrate, Shadowburn, Incinerate: talent spells, shown once known. Time left: the D-020 situations, judged by the class's fight length (D-021): Bane of Doom left out of short fights; Bane of Agony and Siphon Life pay and stay. Revelation, Blood Fury and items left out, with reasons | spec (game); talents by name (E-18); Demonic Brand on the enemy is not read (display only) | E-18 and E-20 for Nightfall and Demonic Brand | written (0.3.8-m3) |
| Priest Disc / Holy | `healer/builds/disc_testing`, `holy_testing` (test builds) | items (mana runes and potion) | one list per spec | spec (game) | healing steps only, in a group; the solo steps are the guides' (Method; Warcraft Tavern for Discipline). No talent checks: Penance and Prayer of Mending shown once known. Wand Specialization is an extra (D-022) | written (0.3.11-m3) |
| Priest Shadow | `dps/defaults.siml` (its `apl:` block) | spell known Shadowguard, Elune's Light, Eureka! (race spells); items | one list | spec (game) | sim order; Shadowguard's step shows once known, the other two are another race's. Inner Focus sits in a strict sequence the importer does not read (left out). Mind Flay and Shadowform are talent spells, shown once known. Wand Specialization is an extra (D-022) | written (0.3.11-m3) |
| Shaman Restoration | `rotations/chain_heal` (the UI's default), `mana_first` | items | the default list | spec (game) | healing steps in a group: Mana Tide Totem, Riptide, Chain Heal; the solo steps are the guides'. `mana_first` (rank 1 Riptide) left out | written (0.3.12-m3) |
| Shaman Elemental, Enhancement | `elemental/defaults.siml`, `enhancement/defaults.siml` (their `apl:` blocks) | Enhancement: aura known Maelstrom Weapon; talent rank Elemental Alacrity; items (MCP swap, runes) | one list per spec | Maelstrom Weapon (C_Traits) picks Enhancement's variant | Maelstrom Weapon: its Lightning Bolt step. Elemental Alacrity (an Elemental talent, 3 points, before Chain Lightning in a big pull): left out with a reason. `elemental_mastery` is Forever's Lightning Mastery (16166) | written (0.3.12-m3) |

## 3. Spells that work only on some enemies (D-014 bug 2)

Checked in the sim's quoted tooltips (sim) or to check in game (tooltip): every step that uses one says so.

| Class | Spell | Works on | Source |
|---|---|---|---|
| Paladin | Exorcism | Undead or Demon | sim `exorcism.go` tooltip; user, in game |
| Paladin | Holy Wrath | Undead and Demon | sim `holy_wrath.go` tooltip |
| Paladin | Turn Undead | Undead | game (My kit line; to check) |
| Priest | Shackle Undead | Undead | to check in game |
| Mage | Polymorph | Beasts, Humanoids, Critters (classic) | to check in game |
| Hunter | Scare Beast | Beasts | to check in game |
| Warlock | Banish; Subjugate Demon | Demons and Elementals; Demons | in My kit's lines (0.3.8); not a step; to check in game |
| Druid | Hibernate; Soothe Animal | Beasts and Dragonkin; Beasts | to check in game |
| Rogue | Sap | Humanoids, out of combat | in My kit's line (0.3.3); not a step; tooltip to check in game |
| Warrior | Spearing Strike | much more damage to Giants and Dragonkin (works on all) | sim `talents_arms.go` (VersusBonus Giant, Dragonkin); in the Arms and Fury steps (0.3.2); tooltip to check in game |

Each class's part adds these to its steps after the tooltip check.
