local ADDON, CI = ...
-- ClassIntel / Data / Pets.lua                                                             (D-042)
--
-- PURPOSE
--   "Choose a pet" for Hunters (My kit): the families the Forever guides recommend, in our own words, with each
--   family's own ability and what it eats. Sources:
--     families and their abilities: WoWSims Forever sim/hunter/pet_families_auto_gen.go at the pin (MIT; labelled sim)
--     recommendations, diets: Warcraft Tavern Forever, best-hunter-pets and hunter-pet-families (read 2027-01-01;
--       facts only, our words; labelled guide). The second page says the Forever pet system is still in beta.
--   own: the abilities every family of that kind shares (Bite, Claw, Dash, Dive) are not listed as "its own".

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.PETS = {
  GUIDES = {
    best = { name = 'Warcraft Tavern (best pets)', url = 'warcrafttavern.com/forever/guides/best-hunter-pets' },
    families = { name = 'Warcraft Tavern (pet families)', url = 'warcrafttavern.com/forever/guides/hunter-pet-families' },
    icyveins = { name = 'Icy Veins (pets)', url = 'icy-veins.com/wow-forever/hunter-pets-guide' },
  },
  -- which guide recommends which family for what (owner's reading of Icy Veins, 2026-12-31; Warcraft Tavern read
  -- 2027-01-01). The two differ on Boar: shown side by side, never merged.
  FOR = {
    { use = 'leveling', guide = 'best', families = { 'Cat', 'Boar' } },
    { use = 'leveling', guide = 'icyveins', families = { 'Cat', 'Raptor', 'Bear' } },
    { use = 'dungeons', guide = 'best', families = { 'Cat', 'Wolf' } },
  },
  -- line: our few words of the guide's reason; against: a guide that advises against it, and why (our words)
  PICKS = {
    { family = 'Cat', own = { 'Prowl' }, eats = { 'meat', 'fish' },
      line = 'fast attacks and strong damage, but it can\'t take many hits' },
    { family = 'Raptor', own = { 'Savage Rend' }, eats = { 'meat' },
      line = 'two main attacks (Bite and Claw) to spend its Focus on' },
    { family = 'Bear', own = { 'Swipe' }, eats = { 'meat', 'fish', 'bread', 'cheese', 'fruit', 'mushrooms' },
      line = 'strong early on: Swipe hits several enemies and is ready again quickly' },
    { family = 'Boar', own = { 'Charge' }, eats = { 'meat', 'fish', 'bread', 'cheese', 'fruit', 'mushrooms' },
      line = 'sturdy, and Charge gets it to the enemy fast so it holds the enemy\'s attention',
      against = { guide = 'icyveins', why = 'it has only one main attack (Bite)' } },
    { family = 'Wolf', own = { 'Furious Howl' }, eats = { 'meat' },
      line = 'Furious Howl makes your group hit harder' },
  },
  RAID = { guide = 'icyveins' },   -- raids: train the pet's resistance for the fight (e.g. Fire)
}
