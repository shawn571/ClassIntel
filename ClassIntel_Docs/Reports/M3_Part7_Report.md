# M3 part 7 report: Hunter (0.3.10-m3)

**Status:** built and tested here. Nothing has been tried in game, and no Hunter line is checked against the tooltips yet. This part was built without waiting for your tests (D-023, recorded with your words).

## What's in it
- **My kit** (`Data/Hunter.lua`): 66 Hunter abilities, each with a role and our own line, plus five terms: Pet, Aspect, Sting, Dead zone, Trap.
  - Labelled sim, from WoWSims' Hunter code: Sniper Shot (4 s cast, 8–45 yards, every 15 s), Summon Hawk (a hawk fights for 18 s), Strider Kick (3 s faster run) and the Hawk and Beast aspects' procs.
  - Aspect of the Viper, Aspect of the Falcon and Trickster's Dance are Forever spells that no source explains. Their line only says to hover for the game's text (label game).
  - Pet spells are in the pet's own spellbook, so My kit doesn't list them.
- **How to play** (`Data/HunterPlay.lua`): WoWSims has one ranged list, `turret.apl.siml`, which the MM and SV builds use. The BM build uses the same list with its Summon Hawk toggle on.
  - Its toggles are variables, not talent checks, so there are no variants. The steps for the talent spells (Summon Hawk, Sniper Shot, Bestial Wrath) show once you know them.
  - Steps:
    - **Before the pull:** Aspect of the Hawk (Method), and send your pet in first (Method).
    - **Sim order:** Hunter's Mark, Volley at 4+ enemies, Multi-Shot first at 2+ enemies, Serpent Sting, Summon Hawk, Arcane Shot, Aimed Shot, Sniper Shot.
    - **Guide steps:** Rapid Fire and Bestial Wrath when ready (Tavern); Freezing Trap a second enemy (Method); Mend Pet on a tough enemy (Method); Wing Clip or Concussive Shot if the enemy turns on you (Tavern).
    - **Dungeon:** let the tank pull (Tavern threat guide).
  - **Starter (below 10):** Aspect of the Monkey, Auto Shot, Serpent Sting, Arcane Shot, Concussive Shot to slow, and Raptor Strike only if the enemy reaches you.
- **Importer:** now reads `channel` casts and folds a cheaper `_rankN` into its spell (`serpent_sting_rank4` is Serpent Sting). Hunter's Mark and Multi-Shot use the game's spelling. The other classes' lists are unchanged (`--check` passes).
- **Probe:** E-18 now checks Summon Hawk, Bestial Wrath and Sniper Shot; E-20 checks Aspect of the Monkey 4, Concussive Shot 8, Call Pet 10 and Multi-Shot 18.
- **Tests:** a "class with no data" test now drops that class's data files in the fake client (`noData`), so these tests keep working after the last class is built.

## Guides and gaps
- Method (updated 28 Nov 2026) and Warcraft Tavern (no date; only its first part was read word for word). The facts used are listed at the top of `Data/HunterPlay.lua`.
- Tavern's Survival section, a melee weave with Raptor Strike, Mongoose Bite and Strider Kick, was read only from a summary. WoWSims' SV build shoots from range anyway. So Survival gets the ranged steps; I wrote no melee steps.
- No source says when to Feed Pet, or what the pet should do in a dungeon (Growl). I wrote no step for either.

## Checks
- Lua tests: 361 pass on 5.1 and 5.3 (12 new). test_import 5/5 (1 new), test_fightlen 21/21, test_levelsim 35/35, and both importer `--check`s pass.
- All 11 deliberate breaks were caught.
- Two builds give the same sha256, and so does a fresh clone.
- **Audit:** I found a `goto` in the new fake-client code. Lua 5.1 has none, so it is now a plain `if`.

## Test steps (in game)
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. **Hunter at 10+:** type `/classintel`, then open My kit. Hover 5 abilities and check our line against the game's tooltip. Note anything under **Other** that belongs elsewhere.
3. **How to play, Questing:** the steps should start with Aspect of the Hawk, then your pet in first, then Hunter's Mark and Serpent Sting. Click **Several enemies**: Multi-Shot first and Freezing Trap should show. Click **Dungeon: trash**: "let the tank pull" should show, with no pet-first step.
4. **Hunter at 25+ with Summon Hawk:** its step should come before Arcane Shot. Without it, the gold note should name Summon Hawk (Beast Mastery).
5. **Hunter below 10:** the starter steps should show.
6. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`.

**Reply to send:**
> 0.3.10-m3 tested on a level <N> Hunter. File attached. My kit: <ok / lines wrong>. Steps: <ok / problems>. Errors: <none / text>.

## Package block
- **Version:** 0.3.10-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.9-m3 (commit `752c79b`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.10-m3.zip`, sha256 `fe547803cc1bdbb761a8a8afc639cb4d7c26dd801c3812bf4db8e358e522255c`
