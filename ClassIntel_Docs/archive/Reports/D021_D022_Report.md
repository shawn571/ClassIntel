# D-021 / D-022 report: fight length by class, Warlock dungeon step, wands (0.3.9-m3)

**Status:** built and tested here; nothing tried in game. Hunter (part 7) held for the user's 0.3.8 results (D-021).

## D-021: the long-fight rule by class fight length (sim)
- Our model, `tools/levelsim/fightlen.py`: Questing fight = a same-level normal mob's health (WoWSims CreatureStatsByLevel) ÷ the class filler's damage per second at 96% hit. No spell power, talents, pet or wand, so it is an upper bound. E-19 replaces it (`--e19 FILE --e19-class CLASS`). Dungeon trash uses the same length for now.
- A spell pays when the damage it lands inside that fight beats the filler both per global cooldown and per mana. The verdict for each level band (10..60) is written into `Data/Learn.lua` (`long[...].pays`). A band with no verdict keeps the D-020 rule.
- Fight length (s), filler only:

  | Class (filler) | L10 | L20 | L30 | L40 | L50 | L60 |
  |---|---|---|---|---|---|---|
  | Warlock (Shadow Bolt) | 17.7 | 31.8 | 45.3 | 55.2 | 58.1 | 48.2 |
  | Mage (Frostbolt) | 12.4 | 23.1 | 34.0 | 32.1 | 28.4 | 27.7 |
  | Druid (Wrath) | 15.4 | 36.7 | 54.0 | 69.7 | 80.2 | 88.8 |

- **Bane of Agony's ticks** (`sim/warlock/agony.go`, baneOfAgonyRamp): 12 ticks over 24 s, every 2 s. The first 4 tick at 0.5× the average, the next 4 at 1×, the last 4 at 1.5×.
  - Share landed in the Warlock's Questing fight: 50% at L10, 100% from L20.
  - Against Shadow Bolt it is still 1.96× per GCD and 2.13× per mana at L10, and 3.5–5× later, so the rule now agrees with the guides.
- **Verdicts.** Ratios are per GCD / per mana against the filler:

  | Spell | Result | Ratios |
  |---|---|---|
  | Corruption | pays at every band | 1.6–2.3 / 1.7–2.5 |
  | Immolate | pays | |
  | Siphon Life (30+) | pays | 2.6–3.7 / 1.4–1.7 |
  | Bane of Doom (60) | 0% lands in the fight: does not pay | |
  | Scorch (30+, 5 stacks then Fireball, against Fireball) | pays | 1.07–1.13 / 1.11–1.12 |
  | Moonfire | does not pay at 10 and 20 (per mana 0.65, 0.97); pays from 30 | |
  | Insect Swarm | pays | |

- **Steps that moved:**
  - Warlock: Bane of Agony is back in Questing and trash at every level, and Siphon Life from 30.
  - Mage: Scorch is back in Questing and trash from 30 (22–29 keeps the D-020 drop).
  - Unchanged: Bane of Doom (long fights only), Corruption, Immolate, Insect Swarm; cooldowns keep the D-020 rule.
- **Guides over the rule** (D-021 point 2: two guides agree): Druid Moonfire, in the starter and Balance steps. The rule says no below 30, but Method and Warcraft Tavern both keep it up, so it stays.
  - The Bane of Agony step also carries Method and Warcraft Tavern, though the rule now agrees anyway.
  - One guide twice, or an unknown guide, does not count (tested).
- **Sensitivity (half the fight length):**
  - At L10, Corruption, Agony, Immolate and Moonfire would not pay; so would Siphon Life at 30 and Scorch at 60.
  - The model's lengths are upper bounds, so these verdicts can change once E-19 sends real fight lengths.
- **Cooldowns** (Arcane Power and the like): unchanged. The argument there is how often one is ready (once every cooldown ÷ (kill + rest)), not its value within one fight.

## D-021: Warlock in a dungeon
- New dungeon step (trash and boss) for all three specs: "In a dungeon: Demon Armor … on and your demon out. Let the tank pull and hit first, and slow down if an enemy turns on you."
  - Sources: Warcraft Tavern's Classic threat guide (keep your threat below the tank's) and its healing guide (the tank pulls). The tooltip says "Group advice".
  - The solo buff step ("send it in first") no longer shows in a dungeon.
- Not covered: Fear in a group and Soulstone. No guide we use gives advice on them, and the step's tooltip says so (`PLAY_GAP_WARLOCK`). Nothing was invented.
- Dungeon: boss uses the sim list (Bane of Doom included).
- The dungeon step and Mage's "between fights" step don't count toward the 7 steps (`free`); otherwise Hellfire would be cut on trash.

## D-022: wands
- **Steps:**
  - Mage (all specs): "When your mana is low: finish the enemy with your wand" (Warcraft Tavern), alone only.
  - Mage with Wand Specialization: a step before the filler, "Once your opening spells are on: finish the enemy with your wand…". The label reads "…, with Wand Specialization", and the change line names it.
  - Warlock: "Once your damage over time spells are on: finish the enemy with your wand…" (Method: Affliction puts its damage over time spells on "and then" uses the wand).
  - No numbers are used.
- **Note:** a Mage or Warlock whose shown steps use a wand and whose ranged slot holds no wand is told, in your words: "You don't have a wand yet; your steps would use one to save mana. Get one."
  - Something else in the slot (a bow) counts as no wand. An item whose data hasn't loaded says nothing.
  - Druid and Shaman never get a wand step or this note.
- **Ideal note:** recommends Wand Specialization to an Arcane Mage who can take it now, after the build's own talents (at most 2 items). It is never recommended to Fire or Frost (another tree).
- **Probe E-22:** ranged slot item ID, and the item's class and subclass from both GetItemInfoInstant paths. A wand is class 2, subclass 19. Not proven yet.
- **Leveling model** (`fightlen.py --wand`):
  - Wand DPS is a green wand of item level L, fitted from WoWSims' green wands (0.85 × L).
  - The rotation picks the wand's share of each kill to minimise kill + rest.
  - Rest is the longer of drinking and eating. The mob reach time and cloth hit share are placeholders.
  - Time per normal mob (kill + rest, seconds):

    | Level | Warlock: no wand | Warlock: wand | Mage: no wand | Mage: wand | Mage: Wand Specialization 2/2 |
    |---|---|---|---|---|---|
    | 10 | 28.4 | 27.2 (40% wand) | 20.5 | 20.5 (wand unused) | 20.4 (40% wand) |
    | 20 | 53.4 | 47.5 | 33.9 | 33.9 | 33.6 |
    | 30 | 76.3 | 66.0 | 48.5 | 48.5 | 47.7 |
    | 40 | 93.1 | 80.1 | 48.9 | 48.9 | 48.8 |
    | 50 | 98.8 | 91.9 | 45.2 | 45.2 | 45.2 |
    | 60 | 89.0 | 89.0 (wand unused) | 45.5 | 45.5 | 45.5 |

  - Warlock rest drops by about 40% from L10 to L40 and 27% at L50; at 60 the wand is not used.
  - The Mage barely changes, because Frostbolt kills fast per mana in this model. Without spell power, this flatters the wand at high level.
- **Priest:** the wand steps and the "Priest at 10" test come with the Priest part.

## Checks
- Lua tests: 349 pass on 5.1 and 5.3 (+18). `Tests/test_fightlen.py`: 21 pass (new). test_import 4/4, test_levelsim 35/35, both importer `--check`s pass.
- 19 deliberate breaks, all caught.
- Two builds give the same sha256; a fresh clone does too.
- **Audit:**
  - `Si.Dropped` without a level falls back to the D-020 rule, so the page must pass the level (it does; tested through Affliction at 30).
  - The saved build key is now the variant plus extras (`base+wandspec`). An old saved key still matches.

## Test steps (in game)
1. Replace both folders in `_forever_\Interface\AddOns\` with the ones in the zip, then type `/reload`.
2. **Warlock at 20+:** How to play, Questing. Bane of Agony and Corruption should be in the steps. Click **Dungeon: trash**: the "Let the tank pull" step should show. Hover it and read the Fear and Soulstone line.
3. **Warlock or Mage with an empty ranged slot:** the gold note should open with "You don't have a wand yet…". Put a wand on: the line should go.
4. **Arcane Mage with Wand Specialization:** the wand step should come before the filler, and the line above the steps should name Wand Specialization.
5. **Druid at 10–29:** Moonfire should still be in Questing.
6. Type `/cicheck`, then `/reload`. Send `ClassIntelCheck.lua`; E-22 should show your ranged slot.

**Reply to send:**
> 0.3.9-m3 tested. File attached. Warlock steps: <..>. Wand note: <ok / problems>. Wand Specialization: <..>. E-22: <..>. Errors: <none / text>.

## Package block
- **Version:** 0.3.9-m3 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `345b552` (M2); this is PR #4
- **Reload or restart:** `/reload`
- **Install:** replace both folders in `_forever_\Interface\AddOns\`, then `/reload`
- **Rollback:** put back 0.3.8-m3 (commit `ba4fdc5`), then `/reload`
- **File:** `ClassIntel_M3_v0.3.9-m3.zip`, sha256 `6355dca72fec868be91c06cfad1ae79d4dcdb9b27a7f520de200500cf34760c9`
