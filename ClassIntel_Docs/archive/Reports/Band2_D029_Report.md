# Band 2 (levels 10–19) and D-029 guide thresholds: report

2026-12-20. Tools only: no add-on file changed, so there is no new package and 0.3.17-m3 stays (the build gives its sha256 `a146ab50…de8d` unchanged). Nothing here reaches How to play: no sim result passed D-028.

## What was built
- **`tools/levelsim/band2.py`** (new) and hooks in `bandsim.py`:
  - **Talent search:** one point a level from 10 to 19, best 50 builds kept, scored on seconds per mob (kill + rest + travel + deaths).
    - Every talent competes on that one score, movement talents included; a talent counts only once its tier is open (points = level − 9, 5 points a tier).
    - Talent effects come from WoWSims's talent rows (spell-mod ops matched by class flags within one spell family). Scripted talents are listed as "no modelled effect", with the reason.
    - The 5 finalists of each search are rescored over every gear × travel × pull-size point; "robust" means the best build wins or ties at every point.
  - **New in the model:**
    - Warrior: Sunder Armor per target (1, 2, 3 or 5 stacks).
    - Hunter pet and Voidwalker: they hold the mob, take its hits, can die and be revived.
    - Druid: Bear Form with rage and Maul, plus a Wrath-then-Bear way.
    - Shaman: Rockbiter and Flametongue at 1.8 / 2.7 / 3.6 s weapons.
    - Priest: Mind Blast.
  - **Guide comparison per spec:** Method's 10–19 orders.
- **D-029 point 1:** the imbue sweep. Speeds 1.5–3.8 in 0.1 steps; one-hander and shield, and two-hander; levels 10–60, each imbue from its learn level; with and without Elemental Weapons; 1 and 3 enemies.
- **D-029 point 2:** the guide threshold list, each tested at ±1 level.
- **`run_band.ps1 -All`** and `run_band.sh --all` run band 1, then band 2 with search, report, sweep and thresholds. `-Resume` and the `PAUSE` file work for the run, the search and the sweep.
- **Bugs fixed:**
  - **Heroic Strike** was paid twice. Band 1 Warrior scores move 1–2%; every other class is the same score for score.
  - **Sweep, noise:** imbues didn't share random draws, so winners flipped every 0.1 s. They share draws now.
  - **Sweep, speed:** each worker reloaded the WoWSims data (13 s) every chunk. One pool now.
- **Checks:**
  - All Python tests pass (bandsim, band2, import, levelsim, fightlen), and all 403 Lua tests pass on 5.1 and 5.3.
  - 12 deliberate breaks in band2 and the bandsim hooks: the first pass missed 5, each now has a test, and all 12 are caught.

## Run estimate (12 cores, 10 workers, low priority)
| Part | PC time |
|---|---|
| Band 1 grid (5 gear × 5 travel) | about 6 min |
| Band 2 grid | about 10 min |
| Talent search (54 searches, beam 50, 8 iterations) | about 0.7–0.9 h |
| Rescore of the finalists (16 iterations, every grid point) | about 0.6–0.8 h |
| Imbue sweep (3,840 scores, 16 × 20) | about 6–10 min |
| Threshold checks | under 1 min |
| **All (`-All`)** | **about 2 h** |

That's well under 5 h, so the spare time goes to sensitivity:
- 5 gear points (poor to great) instead of 3, and 5 travel points (21–252 yards) instead of 3.
- 8 search iterations a build instead of 2.
- Every finalist rescored over the whole grid at 16 iterations.
- The sweep at 16 iterations × 20 pulls.

The search times come from the preliminary search here, scaled by its own counts (18,074 candidates and 13,500 rescores in 53 min on 4 cores).

## Preliminary results (run here at beam 20 and 4 iterations, not the overnight settings)
- **Grids:** no clear winner for any class in band 1 or band 2, so How to play is unchanged.
- **Several enemies:** every build of every class dies (about 1,750 s a mob). Mob damage is still uncalibrated, so these searches are "no ranking". This is the main blocker, and E-19 fixes it.
- **One enemy:** every search keeps 20 builds within 3% of the best. Ten talent points at 19 change seconds per mob by less than the tie margin, so there's no ranking either.
- **Guides (Method), first points:**
  - Mage Frost: Improved Frostbolt first, like Method.
  - Warlock Affliction: Improved Corruption first; Method has Suppression first.
  - Paladin Ret: Benediction first, like Method.
  - Druid Feral: Ferocity first, like Method.
  - Hunter BM: Deadly Aspects first, like Method.
  - Warrior Prot: Shield Specialization first, like Method.
  - Warrior Arms: Deflection first. That's the survival artifact again.
  
  All are inside the tie margin, so none of them counts as agree or disagree yet.
- **Movement:** no movement talent can be bought in 10–19. Pursuit of Justice (tier 3) and Improved Ghost Wolf (tier 4) open from 20; Improved Sprint only removes slows; Feral Swiftness needs Cat Form (20). So none was picked; they compete from band 3.

## D-029 point 1: imbue claims (sweep with shared draws, typical gear)
| Claim | Verdict | Numbers |
|---|---|---|
| Icy Veins: Rockbiter before 30, Windfury from 30 | depends | 372 of 576 cases fit. 10–30: Rockbiter ties or leads. 40–60: Rockbiter, not Windfury, leads with one enemy |
| Method: Rockbiter on 2H or 1H+shield (to 30) | depends | 251 of 288 fit (30: 92 of 96) |
| Mobalytics: Rockbiter on 2H, Flametongue on 1H+shield | depends | 236 of 288 fit. With a shield, Flametongue only ties Rockbiter |
| Rockbiter beats Windfury at 2.9 and above | depends | 280 of 384 fit. Rockbiter leads at every speed at 40–60, not only from 2.9 |
| Frostbrand beats Flametongue at 2.7 and below | depends | 374 of 480 fit, mostly ties. No clean crossover: they swap many times within the tie margin |
| Flametongue's damage is flat across speeds | agrees | 3.3 (10) to 28.1 (60) fire damage a second at every speed 1.5–3.8, from the formula |
| Windfury overkills on slow 2H | agrees | kill time 3.3 s and above, one enemy: 39.0 vs 36.2 s at 40, 60.8 vs 53.5 s at 60 (Windfury slower) |

- **Crossovers:** with one enemy, Rockbiter leads clear of the tie margin at most speeds from 40, with ties between. At 10–30 the imbues sit within 3% at most speeds, so there's no crossover speed to report at ±0.1.
- **Several enemies:** every imbue ties, because every build dies.
- **Windfury losing to Rockbiter at 40–60** goes against the guides. It's likely a model gap (Windfury's extra-hit damage, its 1.5 s wait, or Forever's Rockbiter value), so it's an in-game check, not a find.
- **Not shown in How to play:** none of these results passes D-028.

## D-029 point 2: guide thresholds (±1 level)
- **Not found:** no page we could read (Method and Warcraft Tavern, Forever) gives a weapon-speed number or a mana or health switch point.
- **Unread:** Icy Veins and Mobalytics refuse automated reads (403), so their claims are tested only as you quoted them.

| Class | Guide threshold | Result |
|---|---|---|
| Mage | Fireball to 4, then Frostbolt (Tavern) | agrees: Frostbolt faster in 10 of 10 cases at 4 and 5 (26.2 vs 29.7 s a mob) |
| Priest | Mind Blast over Smite from 10 (Method) | disagrees on the count (5 of 10 cases), but 43.0 vs 43.2 s is a tie at 10 |
| Druid | Bear Form from 10 (Method) | disagrees: Bear faster in 3–4 of 10 cases (55.3 vs 52.5 s at 10) |
| Hunter | the pet holds the mob from 10 (Method) | disagrees: pet way 68.2 vs 39.3 s at 10. The pet numbers are placeholders, so this is a model gap |
| Warlock | Voidwalker holds the mob from 10 (Method) | depends: faster in 7 of 10 cases at 10, 10 of 10 at 11 (by 1–3%) |
| Shaman, Paladin, Warlock (drain-tank), Mage (Wand Specialization), Hunter (Arcane Shot), Rogue (Eviscerate) | — | wait for their band, or for the talent search |

## Not modelled (score nothing; each search lists its own)
- **Warrior:** Anticipation, Improved Tactical Mastery, Iron Will, Lingering Rage, Unbridled Wrath.
- **Paladin:** Redoubt, Reverence, Sanctified Judgement, Spiritual Focus.
- **Rogue:** Improved Sprint, Master of Deception, Remorseless Attacks, Ruthlessness, Setup.
- **Hunter:** Careful Aim, Deadly Aspects, Entrapment, Focused Fire, Hawk Eye, Improved Concussive Shot, Improved Wing Clip.
- **Mage:** Arcane Concentration, Arcane Resilience, Arcane Subtlety, Flame Throwing, Frostbite, Ignite, Impact, Improved Channeling, Magic Absorption, Missile Barrage.
- **Warlock:** Demonic Energies, Destructive Reach, Grim Reach, Improved Life Tap, Improved Shadow Bolt, Soul Harvest.
- **Priest:** Blackout, Martyrdom, Power in Light, Shadow Reach, Silent Resolve, Spell Warding, Spirit Tap, Twilight Focus.
- **Druid:** Nature's Focus, Reflection, Thick Hide. Furor is modelled by hand in Bear Form (guide).
- **Shaman:** Elemental Devastation, Mindfulness, Natural Grace.

The reasons are scripted effects (A_DUMMY and similar), procs, range, resistances, or effects the mobs never trigger.

**Placeholders waiting on E-19:** pets, the one-hand and shield weapon, Furor's rage, and mob damage.

## Your in-game check list (3 A/B tests for band 2)
1. **Hunter, 10–12:** pet holding the mob with Auto Shot, against kiting without the pet. Play two levels each. E-19 must show kill time, rest time (yours and the pet's), and pet deaths and revives.
2. **Druid, 10–12:** Bear Form against Wrath and melee. Play two levels each. E-19 must show kill time, rest time, health lost and deaths per form.
3. **Warrior Arms, 10–14:** Deflection first against Improved Rend first. E-19 must show health lost per fight and rest time, to tell whether the survival artifact is real.
- **Later, at 40:** Rockbiter against Windfury on a slow two-hander, for the sweep's Windfury result.

## Run on your PC
First update your local copy of the branch:
```bash
git fetch origin claude/eloquent-pasteur-ijq1le
```
```bash
git checkout claude/eloquent-pasteur-ijq1le
```
```bash
git pull origin claude/eloquent-pasteur-ijq1le
```
Then run from the ClassIntel folder:
```bash
powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -All
```
- **Pause:** create an empty file named `PAUSE` in the results folder. The run finishes the current level or chunk, saves and waits; delete the file to go on.
- **After a restart:** run the same command with `-Resume`.
- **Send back:** `ClassIntel_band_results.txt`.
