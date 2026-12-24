# Talent validation: Phase 0 (D-026), approved with limits (D-027)

## 1. Calibration and talents are kept apart

What calibration fits in each band (`bandsim.py fit`, D-025):

| Setting | Shared or per class | Fitted from | Needs before it counts |
|---|---|---|---|
| Enemy damage by level (`mob_dps_mult`, on WoWSims CreatureStatsByLevel) | shared | health lost per fight, every class (E-19 `hpLost`) | 40 fights with health readings |
| Drink rate (`drink_mult`) | shared | rest time of classes with mana | 20 rests |
| Food rate (`eat_mult`) | shared | rest time of Warrior or Rogue | 20 rests. Until then it is tied to the drink rate, and the report says so |
| Travel between pulls (`travel_s`) | shared | E-19 trips, every class | 30 trips |
| Spell and weapon math (`dmg_mult`) | per class | that class's kill time | 30 fights of that class |

- A class you didn't play in a band still runs with the band's shared settings. Its own spell and weapon math stays at the model's value (WoWSims rows), and it is reported as uncalibrated. So you only need to play the classes you actually level; each band's report lists the classes still short of data.
- **A talent build is scored only through these settings.** The talent's effect itself comes from the WoWSims talent rows and our kit code, never from a fit.
- **One risk:** a class's `dmg_mult` is fitted on the build you actually played. If our code gets one of that build's talents wrong, the multiplier hides the error for that build and carries it to every other build.
- **Rules against that:**
  1. E-19 records the talent loadout with each level's fights (a band 2 probe change). The fit uses only fights from builds whose talents are all modelled.
  2. `dmg_mult` must land between 0.8 and 1.25. Outside that range it is a model gap: reported, not calibrated.

**Talent effects this can't check** (each is listed in the band report, and scores zero or carries a flag):
- **Movement speed** (for example Pursuit of Justice, Nature's Grace movement and Aspect talents): travel is measured, not modelled, so these score zero.
- **Threat and tanking talents:** there is no group model; solo they only count through health lost.
- **Crowd control and utility beyond what a way uses:** fears, stuns, silences, traps, dispels.
- **Pet talents** beyond the simple pet model (Imp now, Hunter pet from 10).
- **Group buffs and auras for others.**
- **Long cooldowns** (3 min or more): a pull series is too short to value them fairly; flagged.
- **Procs whose Forever behaviour is unproven:** flagged until a probe check proves the rate.
- **Survival talents** (for example Deflection, Toughness and Shield Specialization): scored through calibrated health lost and deaths only. That is why Deflection-first can't be judged before band calibration (D-017).

## 2. Per band, after calibration

1. **Run:** `run_band.ps1 -Band N -Talents` (to be built): a beam search, one point per level within the band, starting from the band below's best builds. It runs overnight on your PC with pause and resume.
2. **Compare** the winners with the Method and Warcraft Tavern builds for that band, in a table per spec:

   | Point (level) | Sim pick | Method | Warcraft Tavern | Agree? | If not: model gap or likely real find, and why |
   |---|---|---|---|---|---|

   - **Model gap:** a talent from the list above, or a sim margin under 3%.
   - **Likely real find:** the margin is 3% or more, every talent involved is modelled, and the result holds at every gear level.
3. **A/B tests:** up to 3 per band, for the disagreements with the largest margin.
   - **Builds:** build A is the guide's, build B is the sim's.
   - **Play:** each build is played for 3 levels or more, in the same zone band, same way of playing.
   - **What E-19 must show:** seconds per mob (kill + rest + travel + deaths) over at least 60 fights per build; B wins only if it is at least 5% faster and has no more deaths.

## 3. Community data (design only)

- **Opt-in, off by default.** A tick box on ClassIntel's Home page.
- **What is kept:** class, level band, talent build (a loadout export string or the points per talent), and per fight its kill time, rest time, travel, death (yes or no), situation (solo, dungeon, tough) and health lost.
- **Never kept:** character names, GUIDs, account, realm, guild, chat or location.
- **How players send it:** add-ons can't send data out of the game; the only out-of-game output is the SavedVariables file, written at logout. The choices, in order of effort:
  1. **A Discord channel:** players attach the file and a bot or we strip it. This is the least work.
  2. **A web page with an upload form:** it strips the file in the browser before upload, so the raw file never leaves the PC.
  3. **A small uploader program.** This is the most work and needs signing.

  I recommend option 2, with option 1 as a stopgap.
- **Stripping step**, before anything is kept: a whitelist, so only the fields above are copied into a new file and everything else is dropped. It runs in the upload page and again on receipt. Its test feeds a file with names, GUIDs and realm text in every position and checks none of them survive.
- **Privacy note**, in game and on CurseForge (our words):
  > "Off unless you turn it on. When on, ClassIntel saves how long your fights and rests take, your class, level and talents. Nothing leaves your computer unless you upload the file yourself. No names, account or realm are ever saved."
- **Junk and tampering:**
  - **Range checks:** kill time 2–120 s, rest 0–90 s, levels inside the band, talent points no more than the level allows.
  - **Shape checks:** a schema version, and a file of fights must also have matching level rows.
  - **Weighting:** one file counts as at most 200 fights, and the weight drops as an uploader's numbers stray from the median.
  - **Trust:** our own E-19 data is the reference. A band is refitted with and without community data, and the community data is used only when the two fits agree within 10%.
  - **Robust fit:** squared-log error with the worst 5% of fights dropped.
- **Blizzard add-on policy** (checked by the user, D-027): Blizzard's UI Add-On Development Policy (https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) has 8 rules:
  1. add-ons are free;
  2. their code is visible;
  3. no harm to realm or game performance;
  4. no ads;
  5. no in-game donation requests;
  6. a "T" rating;
  7. the Terms of Use apply;
  8. Blizzard may disable functionality.

  It says nothing on data collection or privacy, so a manual export of the player's own saved file is consistent with it. **Still open before any public opt-in:** WoW Forever's own terms, and Blizzard's privacy terms.
- **Not built before a public release** (D-027): nothing that collects or accepts other players' data. This section stays design only.

## 4. Effort and order

**Needed for band 2 (levels 10–19):**
- **Probe:** E-19 records the talent loadout per level (the build the fights belong to).
- **Model:**
  - talents from Learn.lua (tier gates, points by level, our kit code for each talent the band's ways touch);
  - Warrior Sunder stacks;
  - the Hunter pet;
  - Shaman Rockbiter against Flametongue at three weapon speeds, plus the three Enhancement Flame Shock options;
  - the beam search inside a band, starting from band 1's best build (none: band 1 has no talents);
  - the unmodelled-talent list printed per band;
  - the comparison table builder, from the guide builds typed in by hand (our own notes of which talent at which level, with the guide named).
- **Data:** your band 1 file to calibrate band 1, then your 10–19 characters.
- **Sessions:** about 2–3 Code sessions. Your PC run is about 1–2 h for 27 specs (an estimate, from D-017's measured rate).

**Can wait until after a public release:**
- community data (upload page, stripping, weighting);
- the A/B test helper on Home;
- bands 3–6.
