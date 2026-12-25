# Changelog

## 0.1.0-m1 (test package M1, 2026-12-18)
- ClassIntelCheck: passive probe of the spellbook, talent, tooltip, weapon and stat calls (Evidence_Plan E-01..E-14).
- ClassIntel: the window (My kit, How to play, Roles, Gear; pages filled from M2), /classintel and /ci, per-character saved data.

## 0.1.1-m1 (2026-12-19)
- ClassIntelCheck: E-07 is n/a at the level cap; E-10 waits for the weapon to load and reads again (GET_ITEM_INFO_RECEIVED), saving which call worked; E-05 is n/a below level 10; E-03 is pass when the client can be asked; E-04 at level 10+ without talents is fail.
- Package: the same files now give the same zip on any machine.

## 0.1.2-m1 (2026-12-19)
- ClassIntelCheck: E-07 uses Forever's cap (60) and falls back to the class table (guide) below it; new E-15 reads the trainer window's spells and levels; E-12 gives pass / fail / n/a per event; a level-up run keeps its "level up" reason and lists every event that triggered it.

## 0.1.3-m1 (2026-12-19)
- ClassIntelCheck E-15: stores every trainer row (was cut at 80), header rows included; fields named as observed (name, service type, icon ID) plus rank text and the raw returns; filters read at every read, with when and why; read again when the window changes while open.

## 0.2.0-m2 (2026-12-19)
- ClassIntel My kit: your abilities grouped by what they are for (Damage, Survival, Crowd control, Healing, Tanking, Helps the group, Other), with a plain line, its source and the game's tooltip; filter by role; NEW for abilities learned since last time.
- Coming soon: what you can learn at your class trainer now, and the next three by level, saved from your last trainer visit.
- Welcome: your class, level and spec, and where to start; "Don't show this again"; /classintel welcome.
- ClassIntelCheck: unchanged (version number only).

## 0.2.1-m2 (2026-12-19)
- Your spec is read from the three spec trees only: other talent groups no longer count or show.
- The welcome is a proper ClassIntel window (background, title bar, Close, drag, Escape); its text wraps and the window grows to fit.
- Coming soon lines wrap instead of being cut off.
- ClassIntelCheck: new check E-16 saves the talent groups.

## 0.2.2-m2 (2026-12-19)
- ClassIntel: spec from the 3 display groups only, matched by skill line (then order); every other group ID ignored. The welcome says "Your talents point to:", and "set up for <role>" from key talents. A class with no data is told ClassIntel supports Paladin for now, with nothing lit. Pages that are not ready have no tab, button or command. Six Forever Paladin spells added and ten lines corrected. All player text in Core/Text.lua.
- ClassIntelCheck: E-16 saves each group's skill line and each node's groups three ways; each run saves the race; new E-17 (stats, health, mana, crit, dodge, form) with one stats record per class, race, level and form; target mob records.
- Release rules (standing orders A-8): banned-word tests, ready flags, `tools/build_package.py --release`.

## 0.2.2-alpha1 (2026-12-19)
- First CurseForge alpha (D-010): the 0.2.2-m2 code, built with `--release` (ClassIntel only). Player changelog: Release/CHANGELOG_0.2.2-alpha1.md.

## 0.2.3-m2 (2026-12-19)
- ClassIntel: a Home page, first tab, where /classintel opens; the welcome is Home's first-run version. My kit: one row per ability at its highest rank (NEW / NEW RANK), every line wraps, rows grow to fit, the list fills the window, role tooltips below the buttons, empty row lines and one hover line at the top for a class with no data, the footer lists only the sources shown.
- ClassIntelCheck: E-16 groupIDs read by index and saved under that name, with a chat check and the node field list; a log and chat line for mob records; stats records keyed by talent loadout, with the aura or stance on; a failed call never stores its error text as a value.


## 0.2.4-m2 (2026-12-19)
- ClassIntel My kit: a Trainer section at the top (gold heading; "Ready now" and "Coming soon" rows with icon, name and level). Ready now lists only spells the trainer marks available, once each at the highest rank, and asks for a new visit after a spec switch. Home: a line such as "2 new spells waiting at your trainer" that opens it. The list no longer hides one last row that fits.
- ClassIntelCheck: mob records are safe with secret values (saved as "secret"; issecretvalue / canaccessvalue recorded); errors and lastError always agree; the E-16 line prints after every run, and E-16 is read again when the talents were not ready.

## 0.3.0-m3 (2026-12-19)
- ClassIntel How to play: up to 7 steps for your spec at your level, from the WoWSims level 60 list (sim) trimmed to what you know, with leveling steps from the WoW Forever leveling guides (guide); One enemy / Several enemies (Holy: Alone / In a group); starter steps below 10; at 60 with BiSIntel, a button to open it. Home starts on How to play from level 10 with a spec.
- My kit: TRAINER is one line when there is nothing to learn and nothing more on the list.
- ClassIntelCheck: the mob log starts again on a new version.
- tools/import_wowsims.py: our WoWSims reader, pinned at 784897e.

## 0.3.1-m3 (2026-12-20)
- How to play: your talents pick the steps. Retribution: Unsealed Wrath build (swap Seals by Echoes), Seal of Command build, or Seal of Righteousness. Protection: Holy Shock with Consecration when you have Consecrated Ground. The page names your build and says when a talent changed your steps.
- Exorcism: only when the enemy is Undead or a Demon.
- ClassIntelCheck: new check E-18 finds the talents that pick the steps.

## 0.3.4-m3 (2026-12-20)
- How to play: a gold note says what your steps lack at your level: a talent in your main tree ("Get Seal of Command for the better rotation"), a spell to learn from your class trainer now, or what comes at a later level. At most two, most important first. Hover it for what it does, how to get it and the source.
- How to play: "Show the ideal rotation" lists the best steps at your level; steps you cannot use yet are marked "not learned yet".
- A step shows only when you can use its spell now.
- ClassIntelCheck: E-19 logs your fights and rests while leveling; E-20 checks talent tiers and trainer levels against ClassIntel's data.

## 0.3.3-m3 (2026-12-20)
- Rogue: My kit explains your Rogue abilities, and How to play gives steps for Assassination, Combat and Subtlety at your level (starter steps below 10). Mutilate lowers Cold Blood to 4 combo points; Blood Splatter and Hemorrhage bring Rupture; Flawless Execution makes Eviscerate your only finisher; Boot Knife changes when to Shank.
- ClassIntel now supports Paladin, Warrior and Rogue.
- ClassIntelCheck: E-18 also finds the Rogue talents.

## 0.3.2-m3 (2026-12-20)
- Warrior: My kit explains your Warrior abilities, and How to play gives steps for Arms, Fury and Protection at your level (starter steps below 10). Arms: Improved Slam changes when to Slam. Fury: Improved Berserker Rage adds Berserker Rage for rage. Spearing Strike: much more damage to Giants and Dragonkin.
- ClassIntel now supports Paladin and Warrior.
- ClassIntelCheck: E-18 also finds the Warrior talents.

## 0.3.5-m3 (2026-12-20)
- Druid: My kit explains your Druid abilities, and How to play gives steps for Balance, Feral and Restoration at your level (starter steps below 10). Balance: Eclipse brings Starfire. Feral: Cat Form and Bear Form buttons; Shredding Attacks makes Shred your builder. Restoration: guide steps only (WoWSims has no list), Alone and In a group.
- Your rotation now and the ideal one also cover the Druid.
- ClassIntel now supports Paladin, Warrior, Rogue and Druid.
- ClassIntelCheck: E-18 and E-20 also cover the Druid talents.

## 0.3.6-m3 (2026-12-20)
- Mage: My kit explains your Mage abilities, and How to play gives steps for Arcane, Fire and Frost at your level (starter steps below 10). Arcane: Frostbolt until Arcane Blast; Missile Barrage brings a fast, free Arcane Missiles. Fire: Heating Up brings Pyroblast at 3 stacks; Improved Scorch brings Scorch for Fire Vulnerability. Frost: Fingers of Frost brings Ice Lance; Winter's Chill brings Cone of Cold; Blizzard with several enemies.
- Your rotation now and the ideal one also cover the Mage.
- ClassIntel now supports Paladin, Warrior, Rogue, Druid and Mage.
- ClassIntelCheck: E-18 and E-20 also cover the Mage talents.

## 0.3.7-m3 (2026-12-20)
- How to play by situation (D-020): Questing, Tough enemy, Several enemies, Dungeon: trash and Dungeon: boss replace One enemy / Several enemies and Alone / In a group. ClassIntel picks one for you out of combat (a dungeon group; an elite, rare, skull or 3+ levels higher target) and says why; click another to see its steps. Your pick holds until your situation changes.
- In Questing and Dungeon: trash, damage spells that only pay off in a long fight (long cooldowns, damage over time past 25 s, debuffs that stack) are left out and named under the steps, labelled sim.
- New guide steps: Paladin and Warrior tanks in a dungeon; Holy Paladin's group steps; Divine Protection, Hammer of Justice and Retaliation against a tough enemy; Rogue Kick, Feint, Gouge or Cheap Shot, and Expose Armor on a boss.
- ClassIntelCheck: new check E-21 proves the calls the pick reads (instance, group, target level and classification) and keeps one record per kind of place and target.

## 0.3.8-m3 (2026-12-20)
- Warlock: My kit explains your Warlock abilities, and How to play gives steps for Affliction, Demonology and Destruction at your level (starter steps below 10). Affliction: Nightfall brings an instant Shadow Bolt. Demonology: Demonic Brand brings Searing Pain to brand the enemy for your demon. Destruction: Conflagrate, Shadowburn and Incinerate once you have them. Fear a second enemy when alone; Hellfire in a dungeon pull.
- Druid and Mage steps reviewed by situation: Fire's Scorch (it builds Fire Vulnerability) and the Warlock's Bane of Agony, Siphon Life and Bane of Doom are left out of short fights (sim); Swipe and Polymorph only where they fit.
- Your rotation now and the ideal one also cover the Warlock.
- ClassIntel now supports Paladin, Warrior, Rogue, Druid, Mage and Warlock.
- ClassIntelCheck: E-18 and E-20 also cover the Warlock talents.

## 0.3.9-m3 (2026-12-20)
- How to play judges a damage over time or stacking spell by your class's fight length at your level (sim): Bane of Agony and Siphon Life are back in Questing; Fire's Scorch is back from level 30; Bane of Doom stays for long fights. Moonfire stays in Questing because two leveling guides agree on it.
- Warlock in a dungeon: a "let the tank pull, slow down if an enemy turns on you" step (Warcraft Tavern's threat guide); its tooltip says plainly that no guide we use covers Fear or Soulstone in a group.
- Wands: Mage steps finish with the wand when mana is low; with Wand Specialization the wand step moves up, after your opening spells. A Mage or Warlock with no wand in the ranged slot is told: "You don't have a wand yet; your steps would use one to save mana. Get one." The note can recommend Wand Specialization to an Arcane Mage.
- ClassIntelCheck: new E-22 reads the ranged slot (item ID, item class and subclass).

## 0.3.17-m3 (2026-12-20)
- How to play can now show a step from our leveling model (labelled sim), but only when it wins at every gear level, travel distance and pull size, and agrees with the guides. Levels 1-9: no step passed, so your steps are unchanged.
- ClassIntelCheck: new E-23 records time spent moving out of combat, the yards between fights, your speed buffs, and the first level you ride a mount.

## 0.3.16-m3 (2026-12-20)
- ClassIntelCheck: the leveling log also notes which talents you had for each fight, keeping up to 8 builds per class for each 10 levels.
- No change to ClassIntel's pages.

## 0.3.15-m3 (2026-12-20)
- ClassIntelCheck: the leveling log also records how much health and mana each fight cost you.
- No change to ClassIntel's pages.

## 0.3.14-m3 (2026-12-20)
- ClassIntelCheck: the leveling log (E-19) is now kept for each class and across updates, and also records travel between fights, tough fights and which spells you cast at each level. Level a new character of each class through 1-9 and send the file.
- No change to ClassIntel's pages: steps from the new leveling model stay off until it is checked against your leveling data.

## 0.3.13-m3 (2026-12-20)
- Shaman: Flame Shock stays in your steps, but not on an enemy that casts spells: your Shocks share one wait, so keep Earth Shock ready to stop each spell.

## 0.3.12-m3 (2026-12-20)
- Shaman: My kit explains your Shaman abilities and totems, and How to play gives steps for Elemental, Enhancement and Restoration at your level (starter steps below 10). Enhancement: Windfury Weapon (Rockbiter until 30), Lightning Shield, Searing Totem, Flame Shock to pull, Stormstrike, Earth Shock, and Lightning Bolt at 5 Maelstrom Weapon stacks once you have that talent. Elemental: Searing Totem, Flame Shock, Lightning Bolt, Chain Lightning. Several enemies: Magma Totem and Fire Nova. In a dungeon: let the tank pull, and put your group totems down; Restoration heals with Riptide and Chain Heal.
- ClassIntel now supports every class.
- ClassIntelCheck: E-18 and E-20 also cover the Shaman talents and spells.

## 0.3.11-m3 (2026-12-20)
- Priest: My kit explains your Priest abilities, and How to play gives steps for Shadow, Discipline and Holy at your level (starter steps below 10): Power Word: Shield, Mind Blast to pull, Shadow Word: Pain, then your wand while your mana comes back; Shadow adds Shadowform, Devouring Plague, Shadow Word: Death and Mind Flay; Discipline adds Penance. Healing a dungeon, Discipline and Holy get healing steps.
- With Wand Specialization, the Priest's wand step moves up; the note can recommend it to a Discipline Priest. A Priest with no wand is told to get one.
- ClassIntel now supports Paladin, Warrior, Rogue, Druid, Mage, Warlock, Hunter and Priest.
- ClassIntelCheck: E-18 and E-20 also cover the Priest talents and spells.

## 0.3.10-m3 (2026-12-20)
- Hunter: My kit explains your Hunter abilities, and How to play gives steps for Beast Mastery, Marksmanship and Survival at your level (starter steps below 10): your pet goes in first, Hunter's Mark, Serpent Sting, Arcane Shot and Aimed Shot; Summon Hawk, Sniper Shot and Bestial Wrath once you have them; Multi-Shot and Freezing Trap with several enemies; Mend Pet on a tough enemy; in a dungeon, let the tank pull.
- ClassIntel now supports Paladin, Warrior, Rogue, Druid, Mage, Warlock and Hunter.
- ClassIntelCheck: E-18 and E-20 also cover the Hunter talents and spells.

## 0.3.20-m3 (2026-12-21)
- Both add-ons load on live (1.60.1) and the 1.60.2 Public Test Realm: `## Interface: 16001, 16002`. The build refuses an Interface line without both.
- ClassIntelCheck: each stats record keeps your buffs (name and spell ID; world buffs and health or Stamina buffs flagged) and says whether it was taken buffed. A reading with no gear gets its own record. Each run saves the client build. New check E-25: the debuff your Sunder Armor or Expose Armor puts on a target.
- Sim tools: Forever's health formula (15 health per Stamina above 20, race share, flat buffs) replaces the scaling by recorded health; `tools/levelsim/fit_stats.py` checks health and mana against your saved file.

## 0.3.19-m3 (2026-12-21)
- ClassIntelCheck: fixed the login crash `Run.lua:225: attempt to perform arithmetic on a string value`. A saved stats record whose stats were "secret" is no longer subtracted: a difference is "secret" when either side is. A read with secret stats is marked, never used as the no-form base, never replaces a plain record, and is replaced by the next plain read. The stats record can no longer stop a run.
- ClassIntelCheck: new check E-24 logs when stats come back secret (which fields, in combat or not, the run's reason).
- Both add-ons: every number read from the game or the saved file goes through one guard (NS.num, P.Num), so a secret value never reaches arithmetic.

## 0.3.18-m3 (2026-12-20)
- ClassIntelCheck: E-17 also saves armor (UnitArmor: base and effective), the Stamina, Intellect and armor summed from your worn items, how many items you wear, and whether you wear none, to work out Forever's base health and health per Stamina (and mana per Intellect).
- ClassIntel: only the version number changed.

## 0.3.21-m3 (2026-12-22)
- Same add-on code as 0.3.20-m3. The WoWSims pin moved to `fd91935` (D-034), so two generated data files changed, and a version that was sent never changes (D-035).
- Sim (not shipped): weapon hits now land anywhere in the weapon's damage range; Lightning Shield deals the rank the Shaman has; the Shaman Bolt way casts Lightning Bolt. Input fingerprints, noise margin, sense checks and a 5% pilot before any band run; the build refuses a changed zip under a sent version.

## 0.3.22-m3 (2026-12-23)
- Probe: the last 30 fights are kept per class, so one character's fights never push out another's; each fight names the probe version; errors in the fight log are counted and kept.
- Sim (not shipped): cloth armor from the user's Priest 11 record.

## 0.3.23-m3 (2026-12-24)
- The Trainer list only takes a class trainer's window, so a weapon master's never replaces it.
- My kit and Home list the spells due at your level that you don't know yet (from ClassIntel's spell list), even before a trainer visit; never "nothing to learn" while one is due.
- Includes 0.3.22-m3's changes.

## 0.3.24-m3 (2026-12-24)
- Race-only and quest spells come from the WoW Forever ability pages: a Dwarf Priest no longer sees Gnome or Human spells.
- Spells learned from a quest or a book show under their own heading, never under Ready now.
- After a class trainer visit, Ready now is exactly what that trainer offers.
- Each trainer row shows its real source (game, sim or guide).
- Spells from other game versions (Shadowfiend and 17 others) are gone from the spell list.
- The ideal-rotation note says "from a quest" where that is how you learn a spell, and never names another race's spell.

## 0.3.25 (2026-12-24): release
- Release zip `ClassIntel_v0.3.25.zip` (ClassIntel only, `--release`), from 0.3.24-m3 plus the text review reader (D-039). Player changelog: Release/CHANGELOG_0.3.25.md; CurseForge description: Release/CURSEFORGE_DESCRIPTION.md; Discord post: Release/DISCORD_0.3.25.md.
- Test package `ClassIntel_pkg_v0.3.25.zip`: `/cicheck` also saves every ready page's text per class (`ClassIntelCheckDB.review`), for the text review that replaces screenshots (A-8f).
