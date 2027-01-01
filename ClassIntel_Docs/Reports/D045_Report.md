# D-045 report: 1.0.1 test package (Warlock demon spells)
- **Forever data:** the warcraft.wiki.gg page Warlock abilities (Forever) has a table per demon, and its Source column says either "Default" or a Grimoire:
  - **Default:** Firebolt (Imp), Torment (Voidwalker), Lash of Pain (Succubus or Incubus, "Sayaad" on the page) and Devour Magic (Felhunter).
  - **Grimoire:** the other 12 spells.
  - **Vendors:** the page names none. The Grimoire item pages list demon trainers in the main cities.
  - **Later ranks:** the page doesn't say how they're learned. That stays "not confirmed" until probe check E-26 shows them.
  - **Same as Classic,** where it says anything.
- **Data:** `tools/data/forever_abilities.txt` tags the 16 demon spells with their demon and lists the four demons with their summon spells (`@demon`). `import_learn.py` writes `demon` and `demons` into Learn.lua, and stops with an error if a summon spell is missing. It prints any demon spell that isn't in the spell data; none is missing.
- **Fix** (`Core/Trainer.lua`): a demon spell never goes into the Warlock's Ready now (before or after a trainer visit), Coming soon, the From a book list or the Home count.
  - The old bug came from a rule meant for the Warlock's own spells: a "known from the start" spell's later ranks were sent to the trainer, which put Firebolt Rank 3 in Coming soon.
- **New:** in the Trainer section, after the Warlock's own lists, one line ("Your demons learn the spells below, not you…"), then a heading per demon you can summon ("Imp spells", "Voidwalker spells", "Succubus or Incubus spells", "Felhunter spells").
  - Each row shows the spell at its first level, dimmed if it's above your level, labelled guide.
  - Its tooltip says either "Your Imp knows this as soon as you have it" or "…learns this from a Grimoire book, from level N. Demon trainers in the main cities sell them." Spells with more ranks add that how later ranks are learned isn't confirmed yet.
- **Probe E-26** (ClassIntelCheck): with a pet out, `/cicheck` saves its family, its level, and each spell's name and rank, plus which API call worked. It saves no pet name and no GUIDs.
- **Audit:** no How to play step, note or tooltip names a demon spell. Hunter pet skills aren't in the Hunter's lists (the Forever pages don't list them there), so only the trainer lists were affected.
- **D-042:** a new section 8 answers your question. One "Your pet" section can serve both classes, but the beast search stays Hunter-only; the Warlock part reuses the 1.0.1 rows. No code.
- **Checks:**
  - Lua 488/488 on 5.1 and 5.3, every Python suite, check_docs, both importer --check runs, and the release check (1.0.1 release zip `887e35f3…`, built but not sent).
  - 10 of 10 new deliberate breaks are caught. One slipped through at first (the demon section after a trainer visit wasn't checked); its test is added. The 10 D-043 breaks are still caught.

## Test steps (live, a Warlock)
1. Update your local copy of the branch, in your ClassIntel folder:
   ```bash
   git fetch origin claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git checkout claude/eloquent-pasteur-ijq1le
   ```
   ```bash
   git pull
   ```
2. Replace both folders in `_forever_\Interface\AddOns\` (and `_classic_beta_` if you want), then type `/reload`.
3. On a Warlock, open My kit. Check that Ready now and Coming soon have no Firebolt, Fire Shield or Sacrifice and no "From a book" demon spells, and that the Home count matches Ready now.
4. Below the Warlock's lists, check for one heading per demon you have, with its spells. Hover one start spell (Firebolt) and one book spell (Fire Shield).
5. Summon a demon, type `/cicheck`, then `/cicheck review`, then log out.

## Reply to send
> 1.0.1 tested on a Warlock <level>. Demon headings: <ok / problems>. Warlock lists without demon spells: <yes / no>. Errors: <none / text>.

## Package block
- **Version:** 1.0.1 (ClassIntel and ClassIntelCheck)
- **Matches main?** No: main is `20739d1` (1.0.0); this is PR #5
- **Reload or restart:** `/reload`
- **Install:** replace both folders, then `/reload`
- **Rollback:** 1.0.0 (`ClassIntel_v1.0.0.zip`, `b196dc6d…`), then `/reload`
- **File:** `ClassIntel_pkg_v1.0.1.zip`, sha256 `8ce343c89c988632e66960dfd4110e3a0b6b3b956fb184e3c013d0f708e02607`
