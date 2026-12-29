local ADDON, CI = ...
-- ClassIntel / Data / Hunter.lua                                                   (D-014 part 7, D-023)
--
-- PURPOSE
--   What each Hunter ability is for: a role tag and one plain line, in our own words (NFR-03), keyed by the
--   ability's English name (NFR-09), as Data/Paladin.lua. The game's tooltip is shown above our line on hover and
--   wins: a line that disagrees with it is a bug to report.
--   source 'guide': what the WoW Forever leveling guides (Method; Warcraft Tavern; read 2026-12-20) say an ability
--   is for. 'sim': read from WoWSims Forever's Hunter code and spell rows at the pinned commit (sim/hunter/*.go,
--   MIT), used for the Forever-only spells and talents: Sniper Shot (a slow 4 s shot, 8 to 45 yards, every 15 s;
--   sniper_shot.go), Summon Hawk (an instant call: a hawk dives at the enemy and stays to fight for 18 s;
--   summon_hawk.go), Strider Kick (a melee kick that makes you faster for 3 s; talents_survival.go) and the
--   aspects' procs (Aspect of the Hawk: quicker shots now and then; Aspect of the Beast: quicker melee; aspects.go).
--   Aspect of the Viper, Aspect of the Falcon and Trickster's Dance are Forever spells the sim does not explain:
--   their lines only say what kind of spell they are, and send you to the game's tooltip.
--   Pet spells (Bite, Claw, Growl...) are in your pet's own spellbook, not yours: My kit does not list them.

CI = CI or {}
CI.Data = CI.Data or {}

CI.Data.HUNTER = {
  class = 'HUNTER',
  terms = {
    { 'Pet', 'The beast you tame. It fights at your side and holds enemies on itself while you shoot.' },
    { 'Aspect', 'A Hunter stance you keep on. Only one at a time: the Hawk for damage, the Cheetah to run.' },
    { 'Sting', 'A shot that poisons the enemy. One sting of yours at a time on an enemy.' },
    { 'Dead zone', 'Too close to shoot, too far to hit in melee: step back to shoot, or close in to strike.' },
    { 'Trap', 'You set it at your feet; the first enemy to walk on it sets it off.' },
  },
  abilities = {
    -- damage: shots
    ['Auto Shot'] = { 'damage', 'Your bow or gun shoots on its own while you have a target in range.', 'guide' },
    ['Arcane Shot'] = { 'damage', 'An instant shot. Use it while the enemy runs at you and whenever it is ready.', 'guide' },
    ['Serpent Sting'] = { 'damage', 'Poison that hurts the enemy over time. Put it on as you pull.', 'guide' },
    ['Aimed Shot'] = { 'damage', 'A slow, hard-hitting shot: start it before the pull, or when the enemy is held by your pet.', 'guide' },
    ['Multi-Shot'] = { 'damage', 'Hits your target and two enemies near it.', 'guide' },
    ['Volley'] = { 'damage', 'Arrows rain on an area while you channel: for many enemies.', 'guide' },
    ['Sniper Shot'] = { 'damage', 'A slow 4 second shot from far away, ready every 15 seconds.', 'sim' },
    ['Summon Hawk'] = { 'damage', 'A hawk dives at the enemy and stays to fight for 18 seconds.', 'sim' },
    ['Rapid Fire'] = { 'damage', 'You shoot much faster for a while. Save it for a tough enemy.', 'guide' },
    ['Black Arrow'] = { 'damage', 'A shot that hurts the enemy over time.', 'guide' },
    ['Hunter\'s Mark'] = { 'damage', 'Marks the enemy: your shots and your group\'s hit it harder, and you can see it.', 'guide' },
    -- damage: melee
    ['Raptor Strike'] = { 'damage', 'A strong melee hit, for when the enemy reaches you.', 'guide' },
    ['Mongoose Bite'] = { 'damage', 'A melee hit you can use after you dodge an attack.', 'guide' },
    ['Lacerate'] = { 'damage', 'A melee wound that bleeds the enemy.', 'guide' },
    ['Counterattack'] = { 'damage', 'A melee hit after you parry; it holds the enemy in place.', 'guide' },
    ['Strider Kick'] = { 'other', 'A melee kick that makes you run faster for 3 seconds, to get back out to shooting range.', 'sim' },
    -- crowd control
    ['Wing Clip'] = { 'cc', 'Slows the enemy in melee, so you can step back out and shoot.', 'guide' },
    ['Concussive Shot'] = { 'cc', 'Dazes the enemy: it runs slowly for a few seconds.', 'guide' },
    ['Scatter Shot'] = { 'cc', 'Stuns the enemy for a few seconds, from close range.', 'guide' },
    ['Scare Beast'] = { 'cc', 'A beast runs away in fear for a while.', 'guide' },
    ['Freezing Trap'] = { 'cc', 'Freezes the first enemy that walks on it, for a long time. Good for a second enemy.', 'guide' },
    ['Frost Trap'] = { 'cc', 'Makes an icy patch: enemies in it are slowed.', 'guide' },
    ['Intimidation'] = { 'cc', 'Your pet stuns its enemy for a moment.', 'guide' },
    ['Distracting Shot'] = { 'cc', 'Makes the enemy turn to you for a few seconds.', 'guide' },
    ['Tranquilizing Shot'] = { 'cc', 'Calms an enemy that has gone into a rage.', 'guide' },
    ['Scorpid Sting'] = { 'cc', 'A sting that makes the enemy hit less often.', 'guide' },
    ['Viper Sting'] = { 'cc', 'A sting that drains the enemy\'s mana: for casters.', 'guide' },
    -- damage traps
    ['Immolation Trap'] = { 'damage', 'Sets the enemy that walks on it on fire for a while.', 'guide' },
    ['Explosive Trap'] = { 'damage', 'Bursts into fire when an enemy walks on it, hurting every enemy near it.', 'guide' },
    -- survival
    ['Feign Death'] = { 'survival', 'You pretend to be dead and enemies stop attacking you. Your way out of a bad pull.', 'guide' },
    ['Disengage'] = { 'survival', 'Makes the enemy less angry at you, so it turns to your pet.', 'guide' },
    ['Deterrence'] = { 'survival', 'For a few seconds you dodge and parry far more often.', 'guide' },
    ['Aspect of the Monkey'] = { 'survival', 'An aspect: you dodge more often. Good in melee early on.', 'guide' },
    ['Aspect of the Hawk'] = { 'damage', 'An aspect: your shots hit harder, and now and then shoot faster. Your main aspect.', 'sim' },
    ['Aspect of the Beast'] = { 'damage', 'An aspect: your melee attacks now and then swing faster.', 'sim' },
    ['Aspect of the Viper'] = { 'other', 'An aspect from level 1 on Forever. Hover to read what the game says it does.', 'game' },
    ['Aspect of the Falcon'] = { 'other', 'An aspect on Forever. Hover to read what the game says it does.', 'game' },
    ['Trickster\'s Dance'] = { 'other', 'A Forever Hunter spell. Hover to read what the game says it does.', 'game' },
    -- the pet
    ['Call Pet'] = { 'tanking', 'Calls your pet to you. It holds the enemy on itself while you shoot.', 'guide' },
    ['Dismiss Pet'] = { 'other', 'Sends your pet away for now.', 'guide' },
    ['Revive Pet'] = { 'healing', 'Brings your pet back to life.', 'guide' },
    ['Mend Pet'] = { 'healing', 'Heals your pet over a few seconds while you channel. Keep your pet alive.', 'guide' },
    ['Feed Pet'] = { 'other', 'Feeds your pet. A fed pet is happy and fights better.', 'guide' },
    ['Tame Beast'] = { 'other', 'Tames a beast to be your pet.', 'guide' },
    ['Beast Training'] = { 'other', 'Teaches your pet new abilities.', 'guide' },
    ['Beast Lore'] = { 'other', 'Tells you about a beast: what it eats and which abilities it can teach.', 'guide' },
    ['Eyes of the Beast'] = { 'other', 'You see through your pet\'s eyes and move it yourself.', 'guide' },
    ['Bestial Wrath'] = { 'damage', 'Your pet goes into a rage: it hits much harder for a while.', 'guide' },
    -- the group
    ['Aspect of the Pack'] = { 'group', 'An aspect: you and your group run faster, but are dazed when hit. For travel only.', 'guide' },
    ['Aspect of the Wild'] = { 'group', 'An aspect: you and your group resist nature damage.', 'guide' },
    ['Trueshot Aura'] = { 'group', 'Gives you and your group more attack power.', 'guide' },
    -- other
    ['Aspect of the Cheetah'] = { 'other', 'An aspect: you run much faster, but are dazed when hit. For travel only.', 'guide' },
    ['Eagle Eye'] = { 'other', 'Lets you look far ahead to scout.', 'guide' },
    ['Flare'] = { 'other', 'Lights up an area and shows hidden enemies in it.', 'guide' },
    ['Track Beasts'] = { 'other', 'Shows beasts near you on your minimap.', 'guide' },
    ['Track Humanoids'] = { 'other', 'Shows humanoids near you on your minimap.', 'guide' },
    ['Track Undead'] = { 'other', 'Shows undead near you on your minimap.', 'guide' },
    ['Track Hidden'] = { 'other', 'Shows hidden enemies near you on your minimap.', 'guide' },
    ['Track Elementals'] = { 'other', 'Shows elementals near you on your minimap.', 'guide' },
    ['Track Demons'] = { 'other', 'Shows demons near you on your minimap.', 'guide' },
    ['Track Giants'] = { 'other', 'Shows giants near you on your minimap.', 'guide' },
    ['Track Dragonkin'] = { 'other', 'Shows dragonkin near you on your minimap.', 'guide' },
  },
}
