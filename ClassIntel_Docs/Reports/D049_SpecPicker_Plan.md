# D-049 plan: a spec picker (design only, no code)
## Today (`Core/Kit.lua` K.Spec)
- States: `found` (one tree has the most points), `split` (two trees tie), `none` (10+, no points), `below10` (1-9), `unreadable` (no talent data).
- Only `found` gets spec steps; `split`, `none` and `below10` get the class starter steps (`Play.lua`: kind `starter` / `nospec`), so a level 5 Rogue who means to play Subtlety sees no Subtlety steps.

## Proposal
- **Auto stays first:** `found` always uses the tree with the most points. The picker never overrides real talent points.
- **Picker shows only on** `split`, `none` and `below10`: a row of spec buttons above How to play and on Home ("Pick the spec you mean to play: Assassination / Combat / Subtlety"), with a tooltip saying it changes only the steps ClassIntel shows.
- **What a pick changes:** How to play uses that spec's steps (the availability check still hides every spell you don't have, and the D-019 note names the talents to aim for); My kit's role filter and Home's spec line say "you picked". The page says "Picked by you" next to the spec name, so it is never shown as what the talents say.
- **When the pick ends:** as soon as K.Spec reads `found` (the talents now point somewhere), the talents win; if they point to the same spec, nothing changes; if not, one line: "Your talents now point to Combat; your pick (Subtlety) is cleared." Talent re-reads compare, as today (PLAYER_TALENT_UPDATE is never proof).
- **Saved:** per character (`ClassIntelCharDB.pickedSpec`, the spec key only), cleared by `/classintel reset`.
- **Display only:** nothing is learned, bought or respecced.

## Tests
- Picker shown on split, none, below10; never on found or unreadable.
- A pick switches How to play to that spec's steps, with the availability check (a level 5 Subtlety pick shows no Hemorrhage step).
- `found` clears a pick that disagrees, with the one-line note; agrees: no note.
- Saved per character, cleared by reset; text in Text.lua under the banned-words test.
- Deliberate breaks for each rule.

## Effort
- One part (about half a session), on its own package after your E-27 and E-28 results.

## Open questions
1. Show the picker at `below10` at all levels 1-9, or only from some level (spec steps before 10 are mostly the starter steps anyway)?
2. On `split`, preselect one of the tied trees, or leave all unpicked until the player clicks?
