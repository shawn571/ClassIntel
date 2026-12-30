# D-046 situations audit (report only, no code)
Every class x spec x situation at levels 10, 20, 30, 40, 50 and 60. Steps come from the add-on's own data (1.0.1, PR #5 unchanged), printed for a character with every trainer spell up to that level.

## How this was checked
- **Current steps:** printed by the add-on's step code at each level; the copies used are kept outside the repo.
  - **Limit:** that character has only one first-tier talent, so steps that need a talent (Mortal Strike, Shield Slam, Seal of Command, Blade Flurry, Mind Flay, Ice Block and others) aren't in the copies. The build step re-checks them with full talent builds.
- **Forever data:** spell levels come from `Data/Learn.lua` (the game's own spell rows). Cooldowns, cast times and durations come from WoWSims Forever at `fd91935`. Your Hunter facts are confirmed: Multi-Shot 18 with a 6 s cooldown, Immolation Trap 16, Summon Hawk a talent at 25, Feign Death 30.
- **Guides read:**
  - Method's and Warcraft Tavern's WoW Forever pages for each class (`method.gg/wow-forever/...`, `warcrafttavern.com/forever/...`). These are Forever guides, not Classic ones.
  - warcraft.wiki.gg, for the Forever ability pages and the Multi-Shot and Victory Rush pages.
- **Not read: Mobalytics and Icy Veins.** Both refuse automated reads (403). Auto mode also blocked reading archived copies, so I didn't try any other way around the refusal.
  - Where a web search result showed part of their text, the row says "snip" with the URL.
  - A claim that rests only on those two guides is marked "guide not read" and listed as an open question.
- **Labels:** each proposed step is in our own words and carries its source. "INF" means a ClassIntel inference with no guide behind it.

## Confirmed bugs (each checked in the step copies; fix with tests in the build step)
| # | Class | Bug | Levels | Cause |
|---|---|---|---|---|
| 1 | Druid Feral | How to play shows only "Between fights: drink" | 10-19 | The page always opens in Cat Form, which comes at 20. Fix: Bear Form steps until Cat Form is known. |
| 2 | Warlock (all) | "Before you pull: your armor spell, your demon out" never shows | 10-19 | Its only short form names Demon Armor (20), so the spell check hides it while you have only Demon Skin. |
| 3 | Rogue (all) | Boss loses its combo-point builder; Tough loses Evasion | 30+ | Kick, Feint, Gouge/Cheap Shot and Expose Armor are rotation steps tagged with situations, so they count toward the 7-step limit. Fix: make them situation steps. |
| 4 | Priest (all) | "Let the tank pull" missing on Dungeon trash | 10 | Shows on Boss at 10 and on Trash from 20; cause to confirm in code (likely the level 10 short-fight rule). |
| 5 | Shaman | Several enemies says Fire Nova but drops Searing Totem | 12-25 | In the sim, Fire Nova needs a Fire totem out; Searing is tagged single-target. Magma Totem covers it from 26. |
| 6 | Druid Bear | Dungeon tabs opened in Bear Form get no situation step | 10-60 | `SituationSteps.lua` has no rows for the Bear Form steps. |
| 7 | Warrior (all) | Victory Rush (trainer, 20; 30 s cooldown, used after a kill) is in no step | 20-60 | Missing data. |
| 8 | Rogue (all) | "Keep poison on your weapons" before poisons exist | 10-19 | Forever's poisons come from a level 20 quest. |

Checks, not yet changes: Forever's Slam has a 1.5 s cast and a 15 s cooldown in the sim, so the Arms "Slam right after your weapon swings" step may be Classic advice. Recklessness and Death Wish don't show at 50-60; the cause (the 7-step limit or a talent check) is to be found.

## Tabs that are the same as Questing (or only a subset of it, "s")
Levels where the tab adds nothing of its own. Every row gets a proposed step or a stated reason in the class sections below.

| Class | Spec | Tab | Levels |
|---|---|---|---|
| Druid | balance | Dungeon boss | 10 20 30 40 50 60 |
| Druid | balance | Dungeon trash | 10 20 30 |
| Druid | feral | Dungeon boss | 10 20 30 40 50 60 |
| Druid | feral | Dungeon trash | 10 20 30 40 50 60 |
| Druid | restoration | Dungeon boss | 10s 20s 30s 40s 50s 60s |
| Druid | restoration | Several enemies | 10 20 30 40 50 60 |
| Druid | restoration | Tough enemy | 10 20 30 40 50 60 |
| Druid | restoration | Dungeon trash | 10s 20s 30s 40s 50s 60s |
| Hunter | beastmastery | Several enemies | 10s |
| Hunter | beastmastery | Tough enemy | 10 |
| Hunter | marksmanship | Several enemies | 10s |
| Hunter | marksmanship | Tough enemy | 10 |
| Hunter | survival | Several enemies | 10s |
| Hunter | survival | Tough enemy | 10 |
| Mage | arcane | Dungeon boss | 10s 20s 30s |
| Mage | arcane | Tough enemy | 10 |
| Mage | arcane | Dungeon trash | 10s |
| Mage | fire | Dungeon boss | 10s 20s 30s |
| Mage | fire | Tough enemy | 10 |
| Mage | fire | Dungeon trash | 10s |
| Mage | frost | Dungeon boss | 10s 20s 30s |
| Mage | frost | Tough enemy | 10 |
| Mage | frost | Dungeon trash | 10s |
| Paladin | holy | Several enemies | 10 20 30 40 50 60 |
| Paladin | protection | Several enemies | 10 |
| Paladin | retribution | Dungeon boss | 10 20 30 40 50 60 |
| Paladin | retribution | Several enemies | 10 |
| Paladin | retribution | Dungeon trash | 10 |
| Priest | discipline | Several enemies | 10s |
| Priest | holy | Several enemies | 10s |
| Rogue | assassination | Dungeon boss | 10 |
| Rogue | assassination | Dungeon trash | 10s |
| Rogue | combat | Dungeon boss | 10 |
| Rogue | combat | Dungeon trash | 10s |
| Rogue | subtlety | Dungeon boss | 10 |
| Rogue | subtlety | Dungeon trash | 10s |
| Shaman | elemental | Several enemies | 10s |
| Shaman | enhancement | Several enemies | 10s |
| Shaman | restoration | Several enemies | 10s 20s 30s 40s 50s 60s |
| Warrior | arms | Dungeon boss | 10 20 30 40 50 60 |
| Warrior | arms | Several enemies | 10s |
| Warrior | arms | Dungeon trash | 10s |
| Warrior | fury | Dungeon boss | 10 20 30 40 50 60 |
| Warrior | fury | Several enemies | 10s |
| Warrior | fury | Dungeon trash | 10s |
| Warrior | protection | Dungeon boss | 10 20 30 40 50 60 |

## Across all classes
- **Group basics:** every damage spec's dungeon tabs get one group step where none exists: let the tank pull, don't hit a crowd-controlled enemy, back off if an enemy turns on you. Method and Warcraft Tavern back this for some classes only; the rest is labelled INF.
- **3-step limit:** several tabs already hold 3 situation steps (some Hunter tabs have 4 candidates), so new steps need a priority order: the step specific to that situation first, then risk, then group basics.
- **Hunter add handling (your idea, checked):**
  - Concussive Shot (8) and Wing Clip (12) are confirmed for the second enemy before 16.
  - Immolation Trap and Mongoose Bite come at 16. Tavern uses them in Survival's melee play only, and in the sim Mongoose Bite needs a dodge first.
  - Freezing Trap comes at 20, Multi-Shot at 18 (it shares Aimed Shot's 6 s wait and costs a lot of mana), Explosive Trap at 34 and Feign Death at 30.
  - Raptor Strike on the second enemy isn't proposed: Method says it's worth little after 10.
  - "Pet Growl off in dungeons" isn't confirmed. No Mobalytics snippet shows that line, and Method says only to manage your pet so it doesn't pull more enemies.

## Open questions for you
1. **Mobalytics and Icy Veins:** they block automated reads. To use them as sources, can you paste the relevant parts, or allow the archive route that auto mode blocked? The specific claims waiting on them include the Hunter Growl-off line.
2. **Shaman Chain Lightning on one enemy:** the sim casts it whenever it's ready, while Warcraft Tavern saves it for Clearcasting. Which should the step follow?
3. **Mage Several enemies is full** (Polymorph, Blizzard, Ice Block). Adding Frost Nova plus Arcane Explosion means dropping one. Which one goes?
4. **Steps with no guide behind them:** for Paladin Blessings in a group, Judgement of Wisdom, Druid Cower, Mage Frostfire Bolt, Priest Shackle Undead and Warlock Banish and Seduction, the guides read give no Forever advice. Should these be labelled ClassIntel inferences, or left out?
5. **Warlock demon spells in steps** (Spell Lock from 36, Seduction): the spell check reads the Warlock's spellbook, which doesn't have them. Should these steps check the summon spell instead?

## Class sections
The three parts below were checked against the step copies (bugs 1-3 and 7 re-checked by hand). Codes in them:
- **Source:** M = Method WoW Forever; WT = Warcraft Tavern Forever; snip = a search result only; INF = ClassIntel inference.
- **Action:** keep / change / add / drop.

**Inputs.** The step dumps d046_10..60, d046_same, Learn.lua (Forever SpellLevel), and WoWSims spells_auto_gen.go (cd = cooldown). Guides were read with WebFetch on 2026-12-30: Method WoW Forever Hunter/Warrior/Paladin leveling guides [M], Warcraft Tavern Forever Hunter leveling [WT], and warcraft.wiki.gg (Multi-Shot, Victory Rush). mobalytics.gg and icy-veins.com return 403, so for those two I have **search snippets only** (marked "snip: URL"). **Guide not read** means the claim is open. Inferences are marked **INF**. The dumps carry only the first talent tier, so Mortal Strike, Bloodthirst, Shield Slam, Holy Shield, Holy Shock, Seal of Command, Summon Hawk, Bestial Wrath, Deterrence, Counterattack, Scatter Shot and Death Wish never show in them. Rows that depend on those are marked (talent).

Note: the task text says Method and Tavern are Classic-era guides. Their URLs in the Play files and the pages read today are WoW Forever guides (method.gg/wow-forever/..., warcrafttavern.com/forever/...).

## HUNTER (all three specs get the same steps today; only Bestial Wrath differs)
Forever data: Raptor Strike lvl 1, cd 6 s; Concussive Shot 8 (cd 12 s, 4 s slow); Wing Clip 12; Mend Pet 12; Distracting Shot 12 (cd 8 s); Immolation Trap 16 and Mongoose Bite 16 (cd 5 s; sim: usable only after you dodge, or with Expose Prey); Multi-Shot 18 (cd 6 s, **shares category 2 with Aimed Shot**, sim, and the wiki's Forever section says the same); Aimed Shot 20; Freezing Trap 20; Disengage 20; Rapid Fire 26 (cd 5 min); Frost Trap 28; Feign Death 30 (cd 30 s); Explosive Trap 34; Volley 40 (cd 30 s). Each trap has a 30 s category cooldown. The sim notes that Forever lets you place traps in combat.

| Spec | Sit | Levels | Current (short) | Mark | Proposed step (our words) | Source | Forever check |
|---|---|---|---|---|---|---|---|
| all | tough | 10-11 | = Questing (Mend Pet comes at 12) | add or reason | "Tough enemy: pull it alone, away from others, so your pet can hold it the whole fight." Or the stated reason "Mend Pet comes at 12". | INF (from [M]: the pet tanks from 10) | Mend Pet 12 |
| all | multi | 10-17 | subset of Questing (only drops the fleeing step) | add | "Two enemies: send your pet at one; shoot the other and slow it with Concussive Shot. If it reaches you: Wing Clip (12) and step back." | INF from [M] (pet tanks from 10; Concussive Shot slows from 8). Owner idea. Guides read do not cover two enemies before 20 ([M], [WT]: "not covered") | Concussive 8, cd 12 s; Wing Clip 12 |
| all | multi | 10-15 | (owner idea) Raptor Strike on the add | drop idea | Not proposed. [M] says Raptor Strike is worth little after 10 and is only for melee you can't avoid. | [M] read | Raptor 1, cd 6 s |
| survival | multi, tough | 16+ | none | add | "In melee: Immolation Trap under you, Raptor Strike, and Mongoose Bite when it lights up (after you dodge)." | [WT] read (Survival melee rotation from 16: Raptor Strike, Mongoose Bite when available, Immolation Trap); snip: mobalytics.gg/wow-forever/classes/beast-mastery-leveling-guide (Immolation Trap in the melee weave from 16) | Imm. Trap 16, trap cd 30 s; Mongoose 16, cd 5 s, needs a dodge (sim) |
| bm, mm | multi | 16-17 | none | add (INF) | "Second enemy coming: Immolation Trap where you stand; it burns the one that steps on it." | INF. [WT] places it in Survival only; Mobalytics BM is snippet only (open) | Imm. Trap 16; in-combat traps (sim note) |
| all | multi | 18+ | "Multi-Shot first" | change | "With two or more enemies: Multi-Shot first. It shares its cooldown with Aimed Shot and costs a lot of mana." | [M] read (shared cd, high mana); wiki Multi-Shot (Forever) | 18, cd 6 s, category 2 = Aimed Shot |
| all | multi | 20+ | Freezing Trap the second | keep, add text | "...Damage breaks it, so don't hit it." | [M] read (Freezing Trap: 10 s, breaks on damage) | 20 |
| all | multi, tough | 30+ | Feign Death | keep | | [M][WT] read | 30, cd 30 s |
| all | multi | 34+ | none | add | "Pack of enemies: Explosive Trap at your feet before they reach you." | snip: icy-veins.com/wow-forever/survival-hunter-leveling (Explosive Trap at 34; worth using for AoE in Forever) | 34, trap cd 30 s |
| all | trash, boss | 10+ | "let the tank pull and hit first..." | keep | | WT threat guide (current) | |
| all | trash, boss | 10+ | none | add | "In a dungeon: turn your pet's Growl off (right-click it on the pet bar) so it doesn't take enemies from the tank." | [M] read: pet management is required in dungeons so the pet doesn't pull extra enemies. The Mobalytics Survival Growl-off line the owner cites is **guide not read** (search finds no such snippet) | Growl pet spell, lvl 1+ |
| all | trash | 18+ | "Multi-Shot first" | change | "Multi-Shot only once the tank has every enemy, and never near a trapped or sheeped one: it hits 3." | [M] (dungeons: don't pull extra); wiki (3 targets); INF (crowd control) | 3 targets |
| all | trash, boss | 30+ | none | add | "If an enemy turns on you: Feign Death, then shoot again once the tank has it back." | snip: rankedboost.com/world-of-warcraft/forever/abilities/hunter/feign-death (Feign Death in fights to drop threat) | 30, cd 30 s |
| all | boss | 10-25 | let tank pull, Mark, Sting, Arcane | add | "Boss: Hunter's Mark on the boss and keep shooting; let your pet attack only after the tank." | INF ([M] pet management) | Mark 6 |
| all | quest | 18+ | no Multi-Shot in Questing | keep | Correct: tagged multi | | |

**Open questions, Hunter**
1. Growl off in dungeons: please paste the Mobalytics Survival guide line. I can't read the page, and Method only says "pet management".
2. Immolation Trap for BM/MM before 18: Tavern gives it to Survival melee only. Should all specs get it?
3. Aspect of the Beast (30, new in Forever) has no step and no skip reason. What does it do? It isn't in the guides I read.
4. Survival has no melee steps at all today: the dump uses the turret list for every spec. Add a Survival melee branch, or keep ranged?
5. The talent steps (Scatter Shot, Intimidation, Deterrence, Counterattack) need a dump with talents.

## WARRIOR
Forever data: Victory Rush **20, trainer, cd 30 s, usable only within 20 s after a kill, heals 10% of max health** (wiki; [M] read; snip: mobalytics.gg/wow-forever/classes/warrior-leveling-guide: baseline, the biggest downtime cut 1-30). Thunder Clap 6 (cd 6 s); Hamstring 8; Bloodrage 10; Taunt, Sunder Armor and Defensive Stance 10 (quest); Demoralizing Shout 14; Tactical Mastery 14 (trainer); Mocking Blow 16 (cd 2 min); Shield Block 16; Cleave, Retaliation (cd 15 min) and Slam 20; Intimidating Shout 22 (cd 3 min); Execute 24; Challenging Shout 26 (cd 10 min); Shield Wall 28 (cd 15 min); Whirlwind 36 (cd 10 s, [M]: up to 4 targets); Pummel 38; Recklessness 50 (cd 30 min). **Slam: 1.5 s cast and 15 s category cooldown in the sim (every rank).**

| Spec | Sit | Levels | Current (short) | Mark | Proposed step | Source | Forever check |
|---|---|---|---|---|---|---|---|
| all | quest, tough, multi | 20+ | **no Victory Rush anywhere** | add | "Victory Rush right after each kill: it heals you and costs no rage." | [M] read; wiki; snip: Mobalytics leveling | 20, cd 30 s, 20 s after a kill |
| arms, fury | multi, trash | 10-19 | subset (Heroic Strike dropped, nothing added) | add | "Two or more enemies: Thunder Clap (Battle Stance), and Demoralizing Shout (14) so they hit softer." | WarriorPlay header [WT] (Thunder Clap vs several); [M] read (Demoralizing Shout 14) | TC 6, cd 6 s; Demo 14 |
| arms, fury | trash | 10+ | no group step | add | "In a dungeon: let the tank hit first and build anger; hold Cleave, Whirlwind and Thunder Clap until it has the pack." | WT threat guide (current HunterPlay source); INF for warrior | Cleave 20, WW 36 |
| arms, fury | trash | 22+ | none | add | "Don't Intimidating Shout in a dungeon: it scatters the pack into others and breaks crowd control." | INF (no guide read) | 22 |
| arms, fury | boss | 10-49 | = Questing at every level | add | "Boss: shout Battle Shout for the group, let the tank Sunder first, then go; Execute at the end." | INF; [M] (Sunder for groups, read) | |
| arms, fury | boss | 38+ | none | add | "Interrupt the boss's spells: Pummel (Berserker Stance) or Shield Bash." | INF (guide not read). Shield Bash needs a shield | Pummel 38, cd 10 s; Shield Bash 12 |
| arms, fury | boss, tough | 50+ | Death Wish/Recklessness step exists but is **not shown** at 50/60 in the dump | change | Show it in Tough and Boss: "Hard fight or boss: Recklessness (and Death Wish if you have it). You take more damage while it lasts." | sim (on the list) | Reck 50, cd 30 min; DW talent |
| prot | boss | 10+ | = Questing at every level | add | "If the boss turns to someone else: Taunt (Defensive Stance), then Sunder Armor to keep it on you." | [M] read (Taunt with Defensive Stance at 10); snip: icy-veins.com/wow-forever/protection-warrior-tank-pve-rotation-cooldowns-abilities (Sunder gives threat even at 5 stacks) | Taunt 10, cd 8 s |
| prot | boss | 28+ | Last Stand/Shield Wall (quest) | add (boss text) | "Boss hits too hard: Shield Wall. It has a 15 min cooldown, so save it for the boss." | sim cd; INF | 28, cd 15 min |
| prot | trash | 26+ | Thunder Clap + Demo Shout | add | "Pack runs to your healer: Challenging Shout pulls them all back to you." | INF (guide not read) | 26, cd 10 min |
| prot | trash | 16+ | none | add (alt) | "One enemy runs off: Mocking Blow (Battle Stance) or Taunt." | INF | MB 16, cd 2 min |
| arms | all | 20+ | "Slam right after your weapon swings" | **check** | Forever's Slam has a 15 s cooldown and a 1.5 s cast (sim). Method calls it "rage-efficient instant". Reword it to "Slam whenever it is ready" if that is confirmed. | sim vs [M]: conflict | 20; cd 15 s |
| all | tough | 10+ | Hamstring, potion, Retaliation | keep | | [M][WT] | Retal 20, cd 15 min |

**Open questions, Warrior**
1. Victory Rush: the rotation lists don't hold it (it's a leveling spell). Add it as a guide step in quest/tough/multi? Recommendation: yes.
2. Slam's 15 s cooldown in the sim vs the "swing timer" text: which is right in game?
3. Why the Recklessness/Death Wish step doesn't show at 50/60 (7-step cap, or the talent gate on Death Wish?).
4. Interrupt and Challenging Shout: no Forever guide confirms them yet (Icy Veins Prot not readable). OK to label them inference?

## PALADIN
Forever data: Divine Protection 6 (cd 5 min); Holy Strike 6 (cd 10 s); Hammer of Justice 8 (cd 60 s, 6 s stun); Purify 8; Lay on Hands 10 (cd 20 min); Righteous Fury 10; Seal of Fury 10 (its Judgement taunts for 3 s, sim tooltip and [M]); Blessing of Protection 10 (cd 5 min); Retribution Aura 16; Blessing of Kings, **Consecration (trainer, cd 8 s)** and Exorcism 20 (cd 15 s; Undead or Demon only, sim tooltip); Seal of Justice 22; Divine Shield 34; Cleanse 42; Hammer of Wrath 44; Holy Wrath 50 (cd 60 s). Talents (dump lacks them): Seal of Command (ret 3), Repentance (ret 5), Holy Shield (prot 5), Holy Shock (holy 5).

| Spec | Sit | Levels | Current (short) | Mark | Proposed step | Source | Forever check |
|---|---|---|---|---|---|---|---|
| holy, prot, ret | multi | 10-15 | = Questing | add | "Two enemies: Hammer of Justice the second one while you finish the first." Or the stated reason "no area spell before Retribution Aura (16)". | INF ([M]: HoJ stun, read) | HoJ 8, cd 60 s |
| holy, ret | multi | 16-19 | holy = Questing | add | "Several enemies: Retribution Aura on; it hurts each one that hits you." | [M] read (Ret Aura adds a lot of damage) | 16 |
| holy | multi | 20+ | = Questing at every level | add | "Four or more enemies on you: Consecration. It costs a lot of mana." | [M] read (baseline at 20; full damage on the first 4; mana) | 20, cd 8 s |
| holy | tough | 10+ | DP, LoH | add | Holy lacks the HoJ step that Prot/Ret have: "Tough fight: Hammer of Justice stuns it, which gives you time to heal." | [WT] (current step) | 8 |
| ret | trash | 10+ | no group step | add | "In a dungeon: let the tank pull and hit first. Consecration only once the tank has the pack, and never near a crowd-controlled enemy." | WT threat guide; [M] (Consecration); INF (CC) | 20 |
| ret | boss | 10+ | = Questing at every level | add | "Before a boss: a Blessing on each party member (Might for fighters, Wisdom for casters, Kings from 20)." | [M] read (Blessings and levels); INF (who gets which) | Might 4, Wis 14, Kings 20 |
| ret, holy | boss, trash | 10+ | holy: LoH on others | add (ret) | "If a party member is about to die: Blessing of Protection (not on the tank: enemies leave them) or Lay on Hands." | [M] read (BoP on party members); INF (tank warning) | BoP 10, cd 5 min |
| holy | boss | 8+ | same heal list as trash | add | "Boss: Purify (Cleanse from 42) poisons and diseases off your party." | INF (guide not read) | Purify 8, Cleanse 42 |
| holy | trash | 34+ | none | add | "If a pack turns on you: Divine Shield, and let the tank take them back." | INF | 34, cd 5 min |
| prot | multi | 10-19 | = Questing (before Consecration) | add | the HoJ step above, plus "Retribution Aura on (16)" (already in the pull step) | INF | |
| prot | boss | 10+ | only "keep Righteous Fury on" | add | "If the boss turns to someone else: Judgement with Seal of Fury makes it attack you for 3 s." | [M] read; sim tooltip | Judgement cd 10 s |
| prot | boss | 20+ | none | add (alt) | "Before a boss: Blessing of Kings (or Might/Wisdom) on each party member." | [M] read | Kings 20 |
| ret | trash | 22+ | Seal of Justice on a runner | keep | | [WT] | 22 |
| all | quest | 20+ | Exorcism vs Undead/Demon | keep | | sim tooltip | cd 15 s |

**Open questions, Paladin**
1. Do Forever blessings cover one target or the group? [M] doesn't say. That decides the wording of the Blessing step.
2. Judgement of Wisdom/Light on a long boss fight for the group's mana: Forever behaviour unread. Holding it back.
3. Holy's trash and boss tabs are identical to each other; the owner didn't flag it. Is the Purify/Divine Shield split OK?
4. Retribution Aura stacking with Devotion: one aura per paladin. Is the "Ret Aura on" step for Holy OK vs Holy's own aura choice?

## Cross-class
- Rule check: every proposed step is ≤160 chars, but tabs with 4 extras today (Hunter tough/multi 30+) already exceed the 3-tactic cap if all are tactics. The adds above need priorities (Growl off > Feign Death > Explosive Trap).
- A talent-on dump (all tiers) is needed before the talent rows can be checked against what shows.

**Sources.** Mobalytics and Icy Veins answer 403, so they were not read. I used only search snippets from them, and those carry no step-level facts, so every guide claim below comes from these Forever guides, read 2026-12-30:
- **[WT-D]** Warcraft Tavern, Druid leveling (Forever): https://www.warcrafttavern.com/forever/guides/druid-leveling/
- **[WT-M]** Warcraft Tavern, Mage leveling (Forever): https://www.warcrafttavern.com/forever/guides/mage-leveling/
- **[WT-AoE]** Warcraft Tavern, Mage AoE (Forever): https://www.warcrafttavern.com/forever/guides/mage-aoe/
- **[WT-S]** Warcraft Tavern, Shaman leveling (Forever): https://www.warcrafttavern.com/forever/guides/shaman-leveling/
- **[MD-RD]** Method, Restoration Druid rotation (Forever): https://www.method.gg/wow-forever/class-guides/restoration-druid/rotation-and-playstyle
- **[MD-RS]** Method, Restoration Shaman rotation (Forever): https://www.method.gg/wow-forever/class-guides/restoration-shaman/rotation-and-playstyle
- **[snip-F]** search snippet, https://www.icy-veins.com/wow-forever/feral-druid-leveling and the Mobalytics druid pages: "levels 10-19 are the Bear Form phase, 20-30 the Cat Form phase".

**Checks.** Spell levels come from Learn.lua (L). Cooldowns come from spells_auto_gen.go (CD: CooldownMs or CategoryCooldownMs). **Inf** means ClassIntel inference.

**Dump caveat.** The dump has tier-1 talents only. These steps are talent-gated and missing from it: Ice Block, Ice Lance, Arcane Blast, Arcane Wrath, Pyroblast, Ice Barrier, Insect Swarm, Moonkin Form, Swiftmend, Wild Growth, Riptide, Water Shield, Mana Tide Totem, Stormstrike, Lacerate (talent form) and Primal Bite. Bear Form pages (`feral_bear`) are not in the dump.

## Druid
| Spec | Sit | Lv | Current | Proposed | Source | Forever check | Mark |
|---|---|---|---|---|---|---|---|
| Feral | all | 10-19 | Cat page holds only "drink between fights": every Cat step needs Prowl, Claw or Shred (20) | Until Cat Form is known, open the Bear Form steps (Maul, Demoralizing Roar, Enrage) | [WT-D] Bear at 10; [snip-F] 10-19 Bear phase | Bear Form, Maul, Growl 10 (quest); Cat Form 20 (quest). Play.lua defaults to Cat at every level | change (bug) |
| Bal, Feral | trash | 10-60 | = Questing (Balance 40+ has Hurricane only) | In a group: let the tank pull and hit first. Don't hit an enemy someone has put to sleep or turned into a sheep. | Inf (group basic, as Shaman's step) | n/a | add |
| Bal, Feral, Resto | trash | 18-60 | none | Crowd control: Hibernate puts one Beast or Dragonkin to sleep; any damage wakes it. | [WT-D]; [MD-RD] | Hibernate 18, 20 s, no CD | add |
| Bal | trash | 40-60 | Hurricane with many enemies | In a group: Hurricane only once the tank holds them all; it can pull them onto you. | [MD-RD] Hurricane can draw aggro | Hurricane 40, no CD in Forever | change |
| Bal, Feral | boss | 10-60 | = Questing | In a group: let the tank hold the boss a few seconds before you start. | Inf | n/a | add |
| all | boss | 20-60 | none | If a friend dies in the fight: Rebirth brings them back (it needs a reagent; carry some). | [WT-D] reagent; [MD-RD] | Rebirth 20, CD 1800 s | add |
| Bal, Feral | boss | 18-60 | Faerie Fire in Tough/Questing only | Keep Faerie Fire on the boss: your melee friends hit it harder. | [MD-RD] | Faerie Fire 18 | add |
| Feral (Cat) | trash, boss | 28-60 | none | If an enemy turns on you: Cower lowers your threat. | Spell data only; no guide read names it | Cower 28 | add (open) |
| Bal, Feral | tough | 36-60 | Bear step names Enrage, Roar, Maul | Add to Bear step: Frenzied Regeneration (36) when your health is low. | [WT-D] Bear survival | Frenzied Regeneration 36, CD 180 s | change |
| Bal, Feral, Resto | tough | 44-60 | none | Barkskin when it hits hard: less damage, and your heals are not pushed back. | [WT-D] Barkskin solo; [MD-RD] | Barkskin 44, CD 60 s, 15 s | add |
| Resto | tough | 10-60 | = Questing | Tough enemy alone: Bear Form if it hits hard; leave it to heal. | [WT-D] Bear makes you tough | Bear Form 10 | add (Balance/Feral step, extended) |
| Resto | multi | 8-60 | = Questing | Two enemies: Entangling Roots on one, and kill the other. | [WT-D] | Roots 8, castable indoors on Forever [WT-D] | add (extend) |
| Resto | trash | 24-60 | subset (drops solo step) | Remove Curse and Abolish Poison on friends who get one; it saves you healing. | [WT-D]; [MD-RD] | Remove Curse 24; Abolish Poison 26; Cure Poison 14 (quest) | add |
| Resto | trash | 10-60 | subset | Low on mana: rank 1 Rejuvenation still gives the last heal (Bloom) for little mana. | [MD-RD] | Bloom: Forever talent (Resto tier 3); text must gate on it | add (talent) |
| Resto | boss | 30-60 | subset | Whole group hurt at once: Tranquility. | [MD-RD] | Tranquility 30, CD 300 s | add |
| Resto | boss | 40-60 | Innervate (Questing step) | keep: Innervate on yourself in the fight, not saved for later. | [WT-D] "use it often" | Innervate 40, CD 360 s | keep |
| Feral (Bear) | trash, boss | 10-60 | Bear page gets no situation step (SituationSteps skips `feral_bear`) | If an enemy leaves you for a friend: Growl it back. Big pull loose: Challenging Roar (28). | Inf + spell data; [WT-D] gives Bear only rage advice | Growl 10, CD 8 s; Challenging Roar 28, CD 600 s | add |

## Mage
| Spec | Sit | Lv | Current | Proposed | Source | Forever check | Mark |
|---|---|---|---|---|---|---|---|
| all | tough | 10-19 | = Questing (Blink is 20) | Tough enemy: keep enough mana for Frost Nova and a step back; Frostbolt slows it as it comes. | [WT-M] | Frost Nova 10, CD 25 s; Frostbolt 4 | add |
| all | tough | 20-60 | Blink step | keep | [WT-M] | Blink 20, CD 15 s | keep |
| all | tough | 24-60 | none | If it casts spells: Counterspell stops the cast. | [WT-M] | Counterspell 24, CD 30 s | add |
| all | tough, boss | 28-60 | none | Hard fight: use your mana gem when your mana gets low (make it between fights). | [WT-M] | Conjure Mana Agate 28 | add |
| all | trash | 8-60 | subset (AE is 14) | In a group: Polymorph the enemy the group marks before the pull, and don't hit it. | [WT-M] Polymorph isolates pack members | Polymorph 8, 20 s | add |
| all | trash | 14-60 | hold Blizzard/AE step | keep. 20+: Blizzard from range if being close is unsafe. | [WT-AoE] | AE 14; Blizzard 20, no CD | keep |
| all | boss | 10-33 | subset (drops wand) | In a group: let the tank hold the boss first. If it turns on you, stop casting and Frost Nova. | [WT-M] hold if aggro unstable; escape list | n/a | add |
| all | trash, boss | 18-60 | none | Remove Lesser Curse on a friend with a curse, quickly. | [WT-M] key utility | Remove Lesser Curse 18 | add |
| all | boss | 34-60 | Mage Armor | keep | [WT-M] | Mage Armor 34 | keep |
| all | multi | 14-60 | AE only in trash | Enemies close: Frost Nova, then Arcane Explosion while they are frozen. | [WT-AoE] | AE 14; Nova CD 25 s | add (the 3-tactic cap is reached with Ice Block: Polymorph, Blizzard and Ice Block already fill it; owner to choose) |
| all | multi, trash | all | none | Don't use Mana Shield as a habit: it drains mana. Keep it with Evocation for emergencies. | [WT-AoE] | Mana Shield 20; Evocation 20, CD 480 s | open (a "don't" step) |
| Arcane | quest | 20-60 | "Frostbolt the rest of the time, until you have Arcane Blast" | "...until you take the Arcane Blast talent" | Learn: Arcane Blast is talent 1/3 (data level 20) | talent, not trainer | change (wording) |
| Fire | quest | 20-60 | "When your mana is low: Evocation" (Arcane and Frost say "nearly gone") | Use the Arcane/Frost wording | Inf (consistency; same spell, 480 s CD) | | change |
| all | all | 40-60 | Frostfire Bolt (trainer 40) in no step | Open: no guide read says when to cast it | [WT-M] lists it, no use given | Frostfire Bolt 40/50/60, 9 s DoT | open |

## Shaman
| Spec | Sit | Lv | Current | Proposed | Source | Forever check | Mark |
|---|---|---|---|---|---|---|---|
| all | multi | 12-25 | Fire Nova step shown, but the Searing Totem step is single-target only, so the tab has no Fire totem | Several enemies: Searing Totem down first; Fire Nova needs a Fire totem out. | WoWSims Forever fire_totems.go: Fire Nova is castable only while a Fire totem is up | Fire Nova 12, CD 10 s; Searing 10 (quest) | change (bug) |
| all | multi | 10-60 | subset at 10 (Elemental, Enhancement, Restoration) | Two enemies: Stoneclaw Totem draws them off you for a few seconds. | [WT-S] Stoneclaw taunts nearby enemies | Stoneclaw 8, CD 30 s | add |
| Resto | multi | 10-60 | subset at every level | As above (Stoneclaw). 26+: Magma Totem down among them. | [WT-S] Magma for groups | Magma 26 | add |
| Ele, Enh | trash | 12-60 | let-tank-pull, totems, Earth Shock | Purge takes a buff off an enemy (look for a shield or a speed buff). | [WT-S] | Purge 12 | add |
| all | trash, boss | 18-60 | none | Enemy that fears: Tremor Totem down near the group before the pull. | [WT-S] | Tremor 18; replaces your other Earth totem (Inf) | add |
| all | boss | 30-60 | none | Boss that casts at the group: Grounding Totem takes one spell, then put your Air totem back. | [WT-S] | Grounding 30, CD 15 s | add |
| Resto | trash, boss | 20-60 | Healing Wave on one friend (+ Chain Heal 40) | Someone about to die: Lesser Healing Wave; Healing Wave the rest of the time. | [WT-S]; [MD-RS] | LHW 20 | add |
| Resto | trash, boss | 20-60 | none | Healing Stream Totem when the group needs healing, Mana Spring when you need mana. | [WT-S] | HST 20 (not a trainer spell); Mana Spring 26 | add |
| Resto | trash, boss | 40-60 | Chain Heal "for the rest" | keep; add "best with 3 or more friends close together". | [WT-S] | Chain Heal 40 | change |
| Resto | trash | 10-60 | drink step present | keep (drink between pulls) | [WT-S] | | keep |
| Ele | quest | 32-60 | "Chain Lightning whenever it is ready" (sim) | Open: [WT-S] says cast it outside Lightning Mastery only when Clearcasting is up, because of its mana cost | sim vs [WT-S] | CL 32 (L; dump shows it from 40), CD 6 s | open |
| Ele | quest | 40-60 | 7-step cap drops "drink between fights" | keep (cap) | | | keep |
| Enh | trash, boss | 10-60 | "let the tank pull" and "Tanking with a shield" both show | Show the tanking step only with a shield on, or say "If you tank" | Inf | | change (open) |

## Open questions
**Druid**
1. Below 20, should Feral open Bear automatically, or keep Cat with a pointer to the Bear button? Today the Cat page is empty below 20.
2. Situation tactics skip `feral_bear`, so with tanking talents the dungeon tabs show no tank step. Should the Growl and Challenging Roar step go in? No guide read times them; it is an inference.
3. Learn says Ferocious Bite 24; warcraft.wiki.gg Forever lists it at 32. D-043 says the spell rows win, so no change. Flagging it only.
4. Cower has no guide source. Drop it, or keep it labelled as an inference?

**Mage**
1. The multi tab is full (3 tactics) for Frost Mages with Ice Block. Swap Ice Block for the Frost Nova + Arcane Explosion step in multi?
2. Frostfire Bolt: no guide read and no sim list use it. Leave it out with a reason?

**Shaman**
1. Chain Lightning on single targets: sim says "whenever ready"; [WT-S] says save it for Clearcasting. Owner ruling needed.
2. Tremor and Grounding replace your Earth and Air totems. Is that worth saying in the step?
3. Restoration dungeon positioning and threat: no guide read covers it, so no step is proposed.

Sources: mobalytics.gg and icy-veins.com give 403, so they were not read (search snippets only, labelled). Forever guides read 2026-12-30: Warcraft Tavern Forever spec guides **WT-Ass** (warcrafttavern.com/forever/guides/assassination-rogue), **WT-Cbt** (…/combat-rogue), **WT-Disc** (…/discipline-priest), **WT-Sh** (…/shadow-priest), **WT-Aff** (…/affliction-warlock). Levels come from Learn.lua and cooldowns/durations from WoWSims Forever spells_auto_gen.go. The dump only has trainer spells plus tier-1 talents, so talent steps (Blade Flurry, Mutilate, Hemorrhage, Mind Flay, Vampiric Embrace, Inner Focus, Holy Nova, Siphon Life) are missing from it. That's an artifact of the dump, not an addon bug.

## Cross-class findings (engine)
- **F1 (bug): Rogue dungeon steps count toward the 7-step cap.** KICK, FEINT, STOP and EXPOSE are plain guide steps with `sits`, not `tac`. At 30+ the Boss tab therefore loses its builder (**no Sinister Strike, no Backstab**: you can't make combo points) and Evasion. The Tough tab loses Evasion. Fix: make them `tac` (max 3) or `free`.
- **F2 (bug): the Warlock BUFF step is hidden at 10–19 on Quest, Tough and Multi.** Its only short form, in WarlockPlay.lua `BUFF.alts`, names Demon Armor ("from 20"). StepTexts.lua has no WARLOCK entry for BUFF, so the D-041 name check hides it. Fix: a StepTexts alt "Before you pull: Demon Skin on, your demon out; send it in first."
- **F3 (bug?): the Priest GROUP step ("let the tank pull") is missing on Trash at 10** for all 3 specs but shows on Boss at 10 and on Trash at 20. GROUP gates on {Shadow Word: Pain, Smite}. Suspect the D-021 "SW:P doesn't pay at band 10" rule is hiding it on the multi-type tab. Needs a code check.

## Rogue (all 3 specs give identical output in the dump; Forever levels: Stealth 1, Evasion 8 (cd 300 s), Slice and Dice 10, Sprint 10, Sap 10 (25 s), Kick 12 (10 s), Garrote/Expose Armor 14, Feint 16 (10 s), Ambush 18, Rupture 20, Vanish 22 (300 s), Shank 24, Cheap Shot 26, Kidney Shot 30 (20 s), Blind 34 (300 s); Instant Poison 20 by quest)
| Spec | Situation | Levels | Current (short) | Proposed (our words) | Source | Forever check |
|---|---|---|---|---|---|---|
| all | quest | 10–17 | no opener step (OPEN needs Ambush or Garrote) | **add** alt: "Before you pull: Stealth and get behind the enemy, then start with Backstab (dagger) or Sinister Strike." | Method (Stealth before a pull, already cited in RoguePlay.lua); WT-Ass ("use Stealth as much as possible") | Stealth 1; Garrote 14; Ambush 18 |
| all | all | 10–19 | REST: "…keep poison on your weapons" | **change** 10–19: "Between fights: eat food or use a bandage." Poison part from 20 only. | game data; search snippet games.gg/world-of-warcraft/guides/wow-forever-rogue-leveling-guide-1-60 (poisons from a level-20 class quest) | Instant Poison 20 (quest), Crippling 20 |
| all | tough | 10–25 | Gouge (STOP alt) + Sprint | **keep** | WT (D-041) | Gouge 6, Sprint 10 |
| all | tough | 30–60 | Kidney tac + STOP (both say Cheap Shot); Evasion pushed out | **drop** STOP at 30+ (Kidney step covers it), **keep** Evasion (F1) | WT-Cbt ("Cheap Shot, then Kidney Shot" for tough fights) | Cheap Shot 26, Kidney 30 |
| all | tough | 26–29 | STOP alt Gouge or Cheap Shot | **keep** | Method | Cheap Shot 26 |
| all | multi | 10–60 | Gouge/Blind tac + Sprint; Backstab dropped | **add**: "Several enemies: stay on one until it dies; switching loses your combo points. Sap one first if you can." | WT-Ass (no AoE, one at a time, never swap while building; Sap to isolate) | Sap 10 (needs an enemy not yet in combat) |
| combat | multi | ~30+ (talent) | FLURRY not in the dump (tier 5 talent) | **keep** (shows with the talent) | WT-Cbt ("only AoE is Blade Flurry") | Blade Flurry combat tier 5 |
| all | trash | 10–60 | 10: subset of Quest; 20+: Kick, Feint | **add** group basics (free): "In a dungeon: let the tank pull and hit first, then attack its enemy from behind. Don't hit an enemy that is sapped or sheeped." | ClassIntel inference (owner item 2). WT-Cbt/WT-Ass don't cover the tank pull (checked) | — |
| all | trash | 10–60 | none | **add**: "Before the pull, if the tank asks: Sap one enemy (a caster first) from Stealth so it stays out of the fight." | WT-Ass, WT-Cbt (Sap from Stealth, casters first) | Sap 10, 25 s |
| all | trash/boss | 12–60 | KICK | **keep**, as tac (F1) | WT-Cbt, WT-Ass ("Kick almost every cast; always casters") | Kick 12, cd 10 s |
| all | trash/boss | 16–21 | FEINT | **keep** | WT-Ass (Feint if threat is too high) | Feint 16, cd 10 s |
| all | trash/boss | 22–60 | FEINT | **change**: "In a dungeon: if an enemy turns on you, Feint (or Vanish if Feint isn't ready), so it goes back to the tank." | WT-Ass (Feint for threat; Vanish makes the target drop combat) | Vanish 22, cd 300 s |
| all | boss | 10–13 | same as Quest | **add**: "On a boss: keep Slice and Dice up the whole fight; renew it just before it runs out." | WT-Ass (keep SnD up in almost all fights) | SnD 10 |
| all | boss | 14–60 | EXPOSE; builder pushed out at 30+ | **change**: "On a boss: Expose Armor at 5 combo points, so the group hits it harder." Restore the builder (F1) | WT-Ass (Expose as soon as you reach 5 points on bosses); WT-Cbt | Expose 14, 30 s |
| all | boss | 30–60 | — | **add** (optional): "If the boss can be stunned: spend extra combo points on Kidney Shot." | WT-Ass | Kidney 30, cd 20 s |

Rogue open questions: (R1) Should F1 be fixed by making the dungeon steps `tac` (which puts them under the max-3 cap: Kick, Feint/Vanish and Expose already fill it, so Sap and group basics would need `free`)? (R2) Can level 10–13 dungeon tabs stay thin with a stated reason ("no dungeon spells before Kick at 12")? I recommend the sourced SnD and Sap steps instead. (R3) Mobalytics Combat leveling and Icy Veins Forever Rogue pages were not read.

## Priest (levels: SW:P 4, PW:S 6, Renew 8, Fade 8 (10 s, cd 30 s), Mind Blast 10, Desperate Prayer 10 (Dwarf only), Psychic Scream 14 (cd 30 s), Cure Disease 14, Heal 16, Dispel Magic 18, Flash Heal/Holy Fire/Shackle Undead/Devouring Plague 20, Prayer of Healing 30, Shadow Word: Death 32, Abolish Disease 32, Greater Heal 40; talents: Mind Flay shadow t3, Holy Nova holy t3, Inner Focus disc t3, Vampiric Embrace)
| Spec | Situation | Levels | Current (short) | Proposed (our words) | Source | Forever check |
|---|---|---|---|---|---|---|
| all | tough | 10–60 | Renew on yourself (inference, owner ruling) | **keep** | ClassIntel inference | Renew 8 |
| all | multi | 10–13 | subset of Quest (Scream is 14) | **add**: "Several enemies: Shadow Word: Pain on each, keep your Shield up, and kill them one at a time." | WT-Sh ("keep SW:P on all targets"); Method (no Priest AoE) | SW:P 4, PW:S 6 |
| all | multi | 14–60 | SCREAM | **keep**, and add the SW:P step above | WT (risk); Method | Scream 14, cd 30 s |
| all | trash | 10 | GROUP missing (F3) | **fix** F3 | WT threat guide (Classic-era, existing) | — |
| all | trash | 10–60 | no threat step | **add**: "In a dungeon: if an enemy turns on you, Fade, so it goes back to the tank." | WT-Disc (Fade before you pull aggro); search snippet icy-veins.com/wow-forever/shadow-priest-ranged-dps-pve-rotation-cooldowns-abilities (Fade when you pull aggro in a dungeon) | Fade 8, 10 s, cd 30 s |
| disc/holy | trash | 14–60 | none | **add**: "A friend has a harmful spell on them: Dispel Magic (or Cure Disease for a disease)." | WT-Disc (dispel; Abolish Disease for diseases) | Cure Disease 14, Dispel 18, Abolish 32 |
| holy, disc | trash/boss | 10–15 | only Renew (Holy) or Shield+Renew (Disc): no direct heal before Heal at 16 | **add** alt: "Lesser Heal for the rest of the healing, until you learn Heal." | WT priest leveling (Lesser Heal, already cited) | Lesser Heal 1–10, Heal 16 |
| holy | boss | 10–60 | = Trash | **add**: "On a boss: Power Word: Shield on the tank just before its big hits." | WT-Disc (shield the tank for hard-hitting mechanics) | PW:S 6 |
| disc | boss | 10–60 | = Trash (Shield on tank before the pull and when it can) | **change** boss text: "On a boss: Power Word: Shield on the tank just before its big hits, and on a caster being hit so their casts aren't pushed back." | WT-Disc | PW:S 6 |
| disc | boss | talent | — | **add** (with talent): "Inner Focus, then Greater Heal, for a big heal that costs no mana." | WT-Disc | Inner Focus disc t3 (talent); Greater Heal 40 |
| shadow | trash | 10–60 | group + "you can also heal" | **add**: "Several enemies: Shadow Word: Pain on each; Mind Blast and Shadow Word: Death only on the tank's target." | WT-Sh (SW:P on all; SW:D/MB only on fewer than 4) | SW:D 32 |
| shadow | boss | 10–60 | = Trash | **add**: "Just before the tank pulls a boss: Fade, so your first big spells draw less threat." | WT-Sh (pre-cast Fade before the pull) | Fade 10 s, cd 30 s |
| shadow | boss | 30+ talent | — | **add** (with talent): "Vampiric Embrace on the boss: your Shadow damage heals the group." | WT-Sh (keep it up nearly 100%) | VE 30 s, cd 30 s (talent) |
| all | trash | 20–60 | none | **open**: "Undead in the pack: Shackle Undead one if the tank asks; don't hit it." | guide not read (only search snippet rankedboost.com/world-of-warcraft/forever/macros/priest) | Shackle 20, 30 s |

Priest open questions: (P1) The Fade wording "if an enemy turns on you" is WT-Disc's advice; WT-Sh uses Fade before the pull. Is it one step or two? (P2) Prayer of Healing (30) and Holy Nova (talent) have no Forever guide line read, so they're left out. (P3) The Shackle Undead step needs a Forever guide. (P4) Desperate Prayer is Dwarf only (races), so no step. (P5) Holy Fire 20 is a trainer spell in Forever, but no guide we read uses it for leveling: open.

## Warlock (levels: Immolate 1, Corruption 4, Life Tap 6, Bane of Agony 8, Fear 8 (10 s), Healthstone 10, Voidwalker 10, Drain Life 14, Soulstone 18, Curse of the Elements/Rain of Fire/Demon Armor/Succubus 20, Seduction 26 (Sayaad book), Banish 28 (20 s), Hellfire 30, Felhunter 30, Spell Lock 36 (Felhunter book, cd 30 s), Howl of Terror 40 (cd 40 s), Death Coil 42 (cd 120 s), Bane of Doom 60)
| Spec | Situation | Levels | Current (short) | Proposed (our words) | Source | Forever check |
|---|---|---|---|---|---|---|
| all | quest/tough/multi | 10–19 | BUFF missing (F2) | **fix** F2: "Before you pull: Demon Skin on, your demon out; send it in first." | Method/WT (existing step) | Demon Skin 1, Demon Armor 20 |
| all | tough | 10–60 | Fear+DoT (owner ruling), Healthstone/Death Coil, Drain Life | **keep** | owner + WT; Method | Death Coil 42, Drain Life 14 |
| all | multi | 10–60 | FEAR second enemy, Voidwalker, Howl 40 | **keep** | WT | Howl 40 |
| all | multi | 60 | DOOM shows ("will live a minute") | **drop** on Multi (show on Tough/Boss only) | sim (needs 60 s) | Bane of Doom 60 |
| all | trash | 10–60 | group step + Healthstones; Aff and Destro have no trash-only step at 10–29 | **add**: "Dungeon trash dies fast: Corruption on each; Bane of Agony only on the tougher ones." | WT-Aff (Corruption on fast-dying mobs, Agony on tougher; skip DoTs that won't tick) | Corruption 4, Agony 8 |
| all | trash | 20–60 | Hellfire (Demo/Destro 30+) only | **add**: "Big pack: only once the tank holds them all, Rain of Fire from range (Hellfire burns you and can pull them off the tank)." | WT-Aff (Hellfire on 3+ next to tank; RoF from range if risky) | RoF 20, Hellfire 30 |
| all | trash | 36–60 | none | **add**: "Dangerous casters: Felhunter out, and Spell Lock to stop a big spell." | WT-Aff (Felhunter Spell Lock for dangerous dungeon casters) | Spell Lock 36, demon book (D-045) |
| all | boss | 10–19 | = Trash | **add**: "On a boss: Corruption and Bane of Agony on it and kept up: it lives long enough for them to tick." | WT-Aff (Agony on tougher mobs); sim (long-fight DoT) | Agony 8 |
| all | boss | 20–60 | Curse of the Elements | **keep** | WT-Aff ("default for groups with casters") | CoE 20 (Classic 32) |
| all | trash/boss | 10–60 | no Fear in a group | **keep** (owner ruling) | owner | — |
| all | trash | 28+ / 26+ | none | **open**: Banish a demon/elemental; Seduction a humanoid, if the tank asks | guide not read (WT-Aff doesn't cover them; only search snippet warcraft.wiki.gg/wiki/Warlock_abilities_(Forever)) | Banish 28, Seduction 26 |

Warlock open questions: (W1) Is a step that names a demon spell (Spell Lock) gated on the demon being out or on the book being learned (D-045 tags)? It needs a rule before it's built. (W2) Demonology's sim step "Immolate on each" on Trash conflicts with WT-Aff's "skip DoTs on fast-dying mobs". Keep the sim step on Multi and drop it from Trash? (W3) Banish and Seduction need a Forever guide. (W4) Mobalytics (Whiter Affliction, Kargoz Demonology) and Icy Veins Forever Warlock pages were not read.
