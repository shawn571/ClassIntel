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
  },
  -- for = what the guide recommends it for; line = our few words of its reason
  PICKS = {
    { family = 'Cat', own = { 'Prowl' }, eats = { 'meat', 'fish' }, uses = { 'leveling', 'dungeons' },
      line = 'fast attacks and strong damage, but it can\'t take many hits' },
    { family = 'Boar', own = { 'Charge' }, eats = { 'meat', 'fish', 'bread', 'cheese', 'fruit', 'mushrooms' }, uses = { 'leveling' },
      line = 'sturdy, and Charge gets it to the enemy fast so it holds the enemy\'s attention' },
    { family = 'Wolf', own = { 'Furious Howl' }, eats = { 'meat' }, uses = { 'dungeons' },
      line = 'Furious Howl makes your group hit harder' },
  },
}
