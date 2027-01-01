local ADDON, CI = ...
-- ClassIntel / Core / Text.lua                                                             (M2 fix 2)
--
-- PURPOSE
--   Every piece of text a player can see, in one file (release rule A-8a, D-009): window and page text, the
--   welcome, chat lines, tooltips, the glossary, role and source labels. Class facts (ability lines, class
--   words) live in Data/<Class>.lua and are checked by the same banned-word test (Tests/test_release.lua).
--   Rules for this file (release rule A-8b): no class name (text here is shown to every class; a class name
--   comes in through %s from the game or from Data), no test-package, probe, milestone, TODO or client-command
--   debug wording, and never "group N".
--   Strings with %s are filled with string.format by the caller.

CI = CI or {}
local L = {}
CI.L = L

-- the window
L.TITLE = 'ClassIntel'
L.CLOSE = 'Close'
L.CLOSE_HINT = 'Open again with /classintel.'
L.OPENS_AFTER_COMBAT = 'the window opens when combat ends.'
L.WINDOW_BACK = 'window put back to its normal size and place.'
L.WINDOW_PROBLEM = 'window: %s'
L.FOOTER_SOURCES = 'Sources: %s'
L.FOOTER_CLASS = 'Your class'
L.FOOTER_LEVEL = ' - level %s'
L.PAGE_NOT_READY = 'that page is not in this version yet.'
L.SAVED_NEWER = 'saved data is from a newer ClassIntel (format %s); it is kept as it is and not changed.'
L.SAVED_READONLY = 'saved data is read-only'

-- pages: label and the one plain sentence at the top (Requirements section 2)
L.PAGES = {
  home = { label = 'Home', line = 'Your character at a glance, and where to go next.' },
  kit = { label = 'My kit', line = 'What each of your abilities is for.' },
  play = { label = 'How to play', line = 'Do the first thing on this list you can. Then start again from the top.' },
  roles = { label = 'Roles', line = 'Can you tank or heal with this character?' },
  gear = { label = 'Gear', line = 'What to look for in new gear while leveling.' },
}

-- chat commands
L.HELP = {
  '/classintel - open or close the window on Home%s',
  '/classintel %s - open that page',
  '/classintel welcome - open Home with the welcome',
  '/classintel reset - put the window back in the middle at its normal size',
  '/classintel version - which version you have',
}
L.HELP_SHORT = ' (or %s)'
L.VERSION = 'version %s'

-- My kit
L.KIT_ALL = 'All'
L.KIT_ALL_TIP = 'Every ability, grouped by what it is for.'
L.KIT_GROUP_SHORT = 'Group'
L.KIT_UNKNOWN_LINE = 'Hover to read what the game says it does.'
L.KIT_NO_BOOK = 'ClassIntel cannot read your spellbook on this client.'
L.KIT_EMPTY = 'No abilities found in your spellbook yet.'
L.KIT_UNSUPPORTED = 'ClassIntel supports %s for now. Your abilities are listed; hover one to read what the game says it does.'
L.KIT_MORE = 'more below: %s (scroll)'
L.KIT_TOP = 'top: scroll up'
L.KIT_TIP_OURS = 'ClassIntel: %s'
L.KIT_TIP_SOURCE = 'Source: %s'
L.KIT_TIP_NEW = 'NEW: you learned this since you last played this character.'
L.KIT_NEW = 'NEW'
L.KIT_NEW_RANK = 'NEW RANK'
L.KIT_TIP_NEW_RANK = 'NEW RANK: you learned a higher rank of this since you last played this character.'
L.KIT_RANK = '%s (Rank %s)'
-- How to play right now (M3, FR-NOW)
L.PLAY_BASED = 'Based on: the WoWSims level 60 list for %s, trimmed to what you know at level %s, changed for leveling (guide).'
L.PLAY_BASED_GUIDE = 'Based on: the leveling guides (WoWSims has no list for %s), trimmed to what you know at level %s.'
L.PLAY_BASED_TEST = 'WoWSims has only a test list for %s, so this one may be weaker.'
L.PLAY_BAND_SIM = 'Fastest at your level in our leveling model (sim): %s.'
L.PLAY_STARTER = 'You get talents at level 10. Until then, these steps are for you (guide).'
L.PLAY_NOSPEC = 'Your talents do not point to one spec yet, so these are the first steps (guide).'
L.PLAY_UNSUPPORTED = 'ClassIntel supports %s for now. How to play for your class comes later.'
L.PLAY_MODE = { cat = 'Cat Form (damage)', bear = 'Bear Form (tanking)' }
L.PLAY_MODE_TIP = {
  cat = 'The steps in Cat Form, for dealing damage.',
  bear = 'The steps in Bear Form, for tanking a group or surviving a hard fight.',
}
-- D-020: How to play by situation
L.SIT = { quest = 'Questing', tough = 'Tough enemy', multi = 'Several enemies', trash = 'Dungeon: trash', boss = 'Dungeon: boss' }
L.SIT_TIP = {
  quest = 'One normal enemy at a time, on your own.',
  tough = 'An elite, a rare, or an enemy 3 or more levels above you, on your own.',
  multi = 'Two or more enemies on you at once, on your own.',
  trash = 'The groups of enemies between the bosses of a dungeon.',
  boss = 'A boss in a dungeon.',
}
L.SIT_WHY = {
  quest = 'Picked for you: your target is not a tough enemy, so Questing.',
  elite = 'Picked for you: your target is elite.',
  rare = 'Picked for you: your target is rare.',
  skull = 'Picked for you: your target is far above your level.',
  higher = 'Picked for you: your target is 3 or more levels above you.',
  dungeon = 'Picked for you: you are in a dungeon.',
  dungeon_boss = 'Picked for you: you are in a dungeon and your target is a boss.',
}
L.SIT_OVER = 'You picked %s. ClassIntel goes back to picking for you when your situation changes.'
L.SIT_PICK_TIP = 'ClassIntel picks one for you when you are out of combat. Click another to see its steps.'
L.SIT_DROPPED = 'Left out for a short fight: %s. It only pays off in a long fight (sim).'
L.PLAY_MISSING_ONE = '1 spell of the level 60 list comes later. See My kit, Trainer.'
L.PLAY_MISSING = '%s spells of the level 60 list come later. See My kit, Trainer.'
L.PLAY_VARIANT = 'These steps are for your %s (your talents).'
L.PLAY_WITH = '%s, with %s'                 -- D-022: a talent on top of the build (Wand Specialization)
L.PLAY_WITH_ONLY = 'build with %s'
L.PLAY_CHANGE_GAINED = 'You picked up %s: your steps changed.'
L.PLAY_CHANGE_LOST = 'You no longer have %s: your steps changed.'
-- D-019: your rotation now, and the ideal one
L.IDEAL_TALENT_NOW = 'Your best rotation at this level uses %s (talent, %s tier %d). You do not have it yet, so these steps go without it. Get %s for the better rotation.'
L.IDEAL_TALENT_LATER = '%s (talent, %s tier %d) comes at level %d; until then, use these steps.'
L.IDEAL_SPELL_NOW = 'Learn %s from your class trainer (available now).'
L.IDEAL_SPELL_FROM = { quest = 'Get %s from a quest (available now).', book = 'Get %s from a book (available now).',
  other = 'Get %s (available now; not from your class trainer).' }
L.IDEAL_SPELL_LATER = '%s comes at level %d; until then, use these steps.'
L.IDEAL_TIP_TALENT_WHAT = 'A talent in your %s tree, tier %d.'
L.IDEAL_TIP_TALENT_HOW = 'How to get it: spend talent points in your %s tree. Tier %d opens once %d points are in that tree (level %d).'
L.IDEAL_TIP_TRAINER_HOW = 'How to get it: your class trainer, from level %d.'
L.IDEAL_NO_WAND = "You don't have a wand yet; your steps would use one to save mana. Get one."   -- D-022, the user's words
L.IDEAL_TIP_WAND_WHAT = 'A wand goes in your ranged slot and shoots without mana. Your ranged slot is empty or holds something else.'
L.IDEAL_TIP_SRC_WAND = 'Source: game (your ranged slot).'
L.IDEAL_TIP_SRC = { game = 'Source: game (your class trainer).', sim = 'Source: sim (the WoWSims Forever talent trees and spell levels).',
  guide = 'Source: guide (the Forever ability pages on warcraft.wiki.gg).',
  list = "Source: ClassIntel's own spell list (levels from WoWSims Forever and the WoW Forever ability pages)." }
L.PLAY_IDEAL_SHOW = 'Show the ideal rotation'
L.PLAY_IDEAL_HIDE = 'Show my rotation'
L.PLAY_IDEAL_TIP = 'The best steps at your level, with the spells and talents you could have now. Steps you cannot use yet are marked.'
L.PLAY_IDEAL_HEAD = 'The ideal rotation at your level. Steps marked "not learned yet" need a spell or talent you do not have.'
L.PLAY_NOT_LEARNED = '(not learned yet)'
L.PLAY_NONE = 'No step fits yet: you do not know the spells for it.'
L.PLAY_BIS = 'At level 60, BiSIntel shows the full rotation for your spec.'
L.PLAY_BIS_BUTTON = 'Open BiSIntel'
L.PLAY_BIS_TYPE = 'Type /bisintel to open it.'
L.PLAY_TIP_SIM = 'This step is in the WoWSims level 60 list for your spec. The words are ours.'
L.PLAY_TIP_GUIDE = 'A leveling change, from %s (%s). The words are ours.'
L.PLAY_TIP_GUIDE_GROUP = 'Group advice, from %s (%s). The words are ours.'
-- D-021: group advice no guide we use gives yet; said in the step's tooltip, not guessed
L.PLAY_GAP_WARLOCK = 'Not covered: when to Fear in a group. No guide we use gives advice on it, so we say nothing rather than guess.'
L.PLAY_RULE_OWNER = 'ClassIntel\'s own rule, set by its author, with Warcraft Tavern\'s advice on Fear and its warnings.'
L.PLAY_INFERENCE = 'ClassIntel\'s own step: no guide we use says when to do this.'

-- the Trainer section at the top of My kit (D-012 UX change), and its line on Home
L.TRAINER_HEAD = 'TRAINER'
L.TRAINER_READY = 'Ready now'
L.TRAINER_SOON = 'Coming soon'
L.TRAINER_LEVEL = 'level %s'
L.TRAINER_VISIT = 'Visit your class trainer once, and ClassIntel lists here what you can learn now and next.'
L.TRAINER_NOTHING_READY = 'Nothing new to learn at your trainer right now.'
L.TRAINER_NOTHING_SOON = 'Nothing more on your trainer\'s list.'
L.TRAINER_NOTHING = 'Nothing new to learn now, and nothing more on the list.'
L.TRAINER_CHANGED = 'Your talents changed since your last trainer visit. Visit your trainer again to see what you can learn now.'
L.TRAINER_TIP_READY = 'Your class trainer teaches this now.'
L.TRAINER_TIP_DATA = 'ClassIntel\'s spell list says your class trainer teaches this from level %s, and you don\'t know it yet.'
L.TRAINER_VISIT_CHECK = 'From ClassIntel\'s spell list. Visit your class trainer once to check it and to see what comes next.'
L.TRAINER_FROM = { quest = 'From a quest', book = 'From a book', other = 'Not from your trainer' }
L.TRAINER_TIP_FROM = {
  quest = 'You learn this from a quest from level %s, not from your class trainer.',
  book = 'You learn this from a book from level %s, not from your class trainer.',
  other = 'You learn this outside your class trainer, from level %s.',
}
L.TRAINER_TIP_SOON = 'Your class trainer teaches this at level %s.'
-- D-045: a Warlock's demons' own spells (warcraft.wiki.gg, Warlock abilities (Forever): "Default" or a Grimoire)
L.DEMON_NAME = { Imp = 'Imp', Voidwalker = 'Voidwalker', Sayaad = 'Succubus or Incubus', Felhunter = 'Felhunter' }
L.DEMON_HEAD = '%s spells'
L.DEMON_NOTE = 'Your demons learn the spells below, not you, so they are not in your trainer lists.'
L.DEMON_TIP_START = 'Your %s knows this as soon as you have it (level %s).'
L.DEMON_TIP_BOOK = 'Your %s learns this from a Grimoire book, from level %s. Demon trainers in the main cities sell them.'
L.DEMON_TIP_RANKS = 'How its later ranks are learned on WoW Forever isn\'t confirmed yet.'
L.HOME_TRAINER_ONE = '1 new spell waiting at your trainer'
L.HOME_TRAINER_MANY = '%s new spells waiting at your trainer'
L.HOME_TRAINER_NEXT = 'Next at your trainer: %s at level %s'
L.HOME_TRAINER_NOTHING = 'Nothing new at your trainer for now'
L.HOME_TRAINER_VISIT = 'Visit your class trainer once to see what you can learn'
L.HOME_TRAINER_CHANGED = 'Your talents changed: visit your trainer to see what you can learn'
L.HOME_TRAINER_TIP = 'Click to see the list at the top of My kit.'
L.SOON_TIP_TITLE = 'From your class trainer'
L.SOON_TIP = 'The list is saved each time you close a class trainer\'s window. Tick "Unavailable" in its filter to see the later spells too.'

-- the welcome
L.WELCOME_WHO = 'You are a level %s %s.'
L.WELCOME_SPEC_FOUND = 'Your talents point to: %s (%s).'
L.WELCOME_SPEC_SETUP = 'Your talents point to: %s, set up for %s.'
L.WELCOME_BELOW10 = 'You get talents at level 10. Until then, here is what your abilities do.'
L.WELCOME_NONE = 'You have talent points to spend. Open your talents to choose what you get better at.'
L.WELCOME_SPLIT = 'Your talent points are split evenly (%s), so you have no main spec yet.'
L.WELCOME_UNREADABLE = 'ClassIntel cannot read your talents on this client.'
L.WELCOME_START = 'Start here: what each of your abilities is for.'
L.WELCOME_START_PLAY = 'Start here: what to do, in order, at your level.'
L.WELCOME_UNSUPPORTED = 'ClassIntel supports %s for now. More classes come later.'
L.WELCOME_UNSUPPORTED_KIT = 'You can still open My kit to see your abilities with the game\'s own text.'
L.WELCOME_HINT = 'Open ClassIntel any time with /classintel.'
L.WELCOME_TICK = "Don't show this again"
-- D-049: the spec picker
L.PICK_TITLE = 'Pick the spec you mean to play:'
L.PICK_SPEC_TIP = 'Your spec is the talent tree you put the most points in. It decides which steps ClassIntel shows. Picking one here changes only what ClassIntel shows; your talents stay as they are.'
L.PICK_CHANGE = 'Change spec'
L.PICK_REC = 'Recommended for leveling (%s).'
L.PICK_REC_SOLO = 'Recommended for leveling alone (%s).'
L.PICK_REC_GROUP = 'Recommended for leveling in a group (%s).'
L.PICK_GUIDE_SAYS = '%s suggests: %s'
L.PICK_ASK = 'Your talents point to %s. Keep %s or switch?'
L.PICK_KEEP = 'Keep %s'
L.PICK_SWITCH = 'Switch to %s'
L.PICK_RESET = 'the spec you picked is cleared: ClassIntel follows your talents again.'
L.PICK_KEEP_TIP = 'ClassIntel keeps showing the steps for the spec you picked, until your talents change again.'
L.PICK_SWITCH_TIP = 'ClassIntel shows the steps for the spec your talents point to.'
L.TP_HEAD = 'Talents, from the %s leveling guide:'
L.TP_NEXT = 'Next point: %s (rank %d/%d).'
L.TP_KEY_NEXT = 'Key talent to aim for: %s (rank %d/%d).'
L.TP_WHY = 'Why: %s.'
L.TP_OPENS = 'It opens at level %d.'
L.TP_NO_POINT = 'Your next talent point comes at level %d.'
L.TP_THEN = 'Then: %s.'
L.TP_KEY_ONLY = 'The guide names key talents, not a point-by-point order.'
L.TP_OFF = 'You put points in %s. That is fine: the plan goes on from where you are.'
L.TP_DONE = 'You have every talent in this plan.'
L.TP_SHOW = 'Show the whole plan'
L.TP_HIDE = 'Hide the whole plan'
L.TP_ALL_LINE = '%d. %s, rank %d/%d%s'
L.TP_ALL_DONE = ' (taken)'
L.TP_ALL_OPENS = ' (opens at level %d)'
L.TP_FULL_TIP = 'The guide gives no rank count for this talent, so the plan takes it to its last rank (%d).'
L.TP_HOVER = 'Hover a talent to read what the game says it does.'
-- D-042: Choose a pet (Hunters, My kit)
L.PET_HEAD = 'CHOOSE A PET'
L.PET_FOR = { leveling = 'For leveling', dungeons = 'For dungeons' }
L.PET_FOR_LINE = '%s (%s): %s.'
L.PET_LINE = '%s: %s. Its own ability: %s. Eats %s.'
L.PET_AGAINST = '%s advises against it: %s.'
L.PET_RAID = 'In a raid: train your pet\'s resistance to the fight\'s main damage, such as Fire (%s).'
L.PET_NOTE = 'Tame a beast of that family with Tame Beast. There is no single best pet, and the guides differ.'
L.PET_TIP = 'Pet picks from the Forever guides, in ClassIntel\'s words. The guides differ, so each pick names its guide.'
L.WELCOME_SPEC_PICKED = 'Your spec: %s (picked by you).'
L.PLAY_PICKED = '(Spec picked by you.)'
L.WELCOME_SPEC_TIP = 'Your spec'
L.HOME_FIRST = 'Welcome to ClassIntel. It explains your class in plain words, from your own spellbook and talents.'
L.HOME_WHATS_HERE = "What's here:"
L.TERM_LINE = '%s: %s'
L.ROLE_WORD = { damage = 'damage', tanking = 'tanking', healing = 'healing' }

-- role tags (FR-KIT-2) and source labels (NFR-02), shown as tooltips everywhere
L.ROLES = {
  { key = 'damage', label = 'Damage', text = 'Hurting enemies. This is how you win most fights.' },
  { key = 'survival', label = 'Survival', text = 'Keeping yourself alive when a fight goes badly.' },
  { key = 'cc', label = 'Crowd control', text = 'Stopping an enemy from fighting for a while: a stun, a sleep or a fear. Handy when more than one enemy comes.' },
  { key = 'healing', label = 'Healing', text = 'Giving health back to you or a friend.' },
  { key = 'tanking', label = 'Tanking', text = 'Making enemies attack you, so they leave your friends alone. Only in a group.' },
  { key = 'group', label = 'Helps the group', text = 'Buffs and auras: they make you, or you and your friends, stronger for a while.' },
  { key = 'other', label = 'Other', text = 'Travel, bringing friends back to life, and other things you do outside a fight.' },
}
L.SOURCES = {
  game = 'game: read from the game itself, on your character.',
  guide = 'guide: our short summary of what the leveling guides say. The game\'s own text comes first.',
  sim = 'sim: from WoWSims, a tool that tests rotations at level 60. The game\'s own text comes first.',
  list = "ClassIntel: ClassIntel's own spell list, until you visit your class trainer. After a visit, the trainer's own list is shown.",
  own = "ClassIntel: ClassIntel's own step, where no guide we use says when to do it.",
}
L.SOURCE_SHORT = { list = 'ClassIntel', own = 'ClassIntel' }      -- D-041 fix 6: the row's source column; other sources show their key

-- glossary words for every class (class words are in Data/<Class>.lua, `terms`)
L.TERMS = {
  { 'Holy', 'A kind of magic damage. Armor does not lower it.' },
  { 'mana', 'The blue bar. Spells cost mana. It comes back when you stop casting for a few seconds, or when you drink.' },
  { 'stun', 'The enemy cannot move or attack for a short time.' },
  { 'taunt', 'Makes an enemy attack you for a short time.' },
  { 'absorb', 'A shield that soaks up damage before your health goes down.' },
  { 'critical', 'A critical hit or heal is about twice as big as usual. It happens by chance.' },
  { 'cooldown', 'The wait before you can use an ability again.' },
  { 'Undead', 'A kind of enemy: skeletons, ghosts, zombies. Some spells work only on Undead.' },
  { 'Demons', 'A kind of enemy: imps, felhounds and the like. Some spells work only on them.' },
  { 'humanoid', 'A kind of enemy: people such as humans, orcs, trolls, bandits.' },
  { 'roots', 'A root holds you in place; a slow makes you move slower.' },
  { 'party', 'Your group of up to five players.' },
  { 'talents', 'Points you spend from level 10 to make your character better at one thing. Where most of them go is your spec.' },
  { 'spec', 'Short for specialisation: what your talent points make you best at (damage, tanking or healing).' },
  { 'trainer', 'Your class trainer, found in the big cities and some towns. You learn new abilities there.' },
  { 'rank', 'A stronger version of an ability you already have. Learn it at your trainer.' },
  { 'wipe', 'When the whole group dies.' },
}
