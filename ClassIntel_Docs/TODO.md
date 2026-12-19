# TODO

## Next probe package (after the Druid results; no package before, D-005)
- E-15: name the `GetTrainerServiceInfo` returns as observed: 1st name, 2nd service type (available / unavailable / used / header), 3rd icon file ID [reported, D-005]; skip headers by the 2nd return; save every raw return (up to 6) so later fields are seen too.
- E-15: save the rank text from `C_Spell.GetSpellSubtext(spellID)` (the spell ID is already read); say `no rank` when empty.
- Fold in whatever the Druid trainer visit and the level 10 talent point show.

## Design questions to settle from the Druid run (before M2's "Coming soon")
- What "unavailable" means: at 60 all 6 services were "unavailable" (talent or book spells?) [reported]. Compare a low-level trainer: spells for later levels vs spells that can't be learned there.
