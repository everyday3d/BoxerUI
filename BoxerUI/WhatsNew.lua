BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's What's new: one window, opened once after an update (and with /boxer new, or the button in the BoxerUI window).
-- Newest release first; < Older / Newer > step through them. The modules carried inside BoxerUI have no cards of their own.
local ADDON, ns = ...
local B = ns.B

local NOTES = {
    { version = "1.36.0", title = "I bark when you proc!", lines = {
          "Spell alerts: art round you, a chime and glowing buttons when a proc lands. /boxer alerts picks which.",
          "My own friends window, with groups and tags, plus Who, Guild, Ignore and a drag and drop Raid grid.",
          "/rl reloads the screen, and the mana gem button goes grey when you have no gem.",
      } },

    { version = "1.35.0", title = "Fetched it!", lines = {
          "Search your bags and what matches jumps to the top. Clear the box and it all goes back.",
      } },

    { version = "1.34.0", title = "Seven new coats", lines = {
          "Your health bars can wear dragon scale, cracked ice, molten rock and four more: Unit frames in the frame options.",
          "Share your frame setup as one line of text, and undo if you liked yours better.",
      } },

    { version = "1.33.0", title = "Walk past the growls", lines = {
          "The tour has a card for the threat meter now: open the list and set its warning sound right there.",
      } },

    { version = "1.32.0", title = "I can count the growls", lines = {
          "Threat (beta) now shows each one's threat, and how fast it is climbing.",
          "A Pull aggro bar says how much more gets you pulled, and about how long you have.",
      } },

    { version = "1.31.1", title = "Found my hiding tab", lines = {
          "Threat (beta) is an icon now, in the row at the top of the bottom right window. It was hiding behind Details!",
          "Click it with the map up and the map tucks itself away, so the window goes back to meter size.",
      } },

    { version = "1.31.0", title = "I can sniff out anything", lines = {
          "Smart search in the bags: tell me epic, food, boe, ring or quest, not just a name.",
          "Two words narrow the scent, like rare ring. Hover the search box for more tricks.",
      } },

    { version = "1.30.1", title = "Fresh sniffs", lines = {
          "New quest, creature and item smells from QuestieDB 1.1.20.",
          "Forever Dungeon Routes is back on CurseForge, so the app fetches it along with me again.",
      } },

    { version = "1.30.0", title = "I learned the squeaky controller", lines = {
          "Gamepad support (experimental): type /boxer pad on. D-pad and buttons cast, hold LT or RT for more.",
          "The screen rearranges itself for your thumbs. /boxer pad off puts everything back.",
          "Restart the game all the way for this one. New file, new smell.",
      } },

    { version = "1.29.0", title = "I smell who's in trouble", lines = {
          "New and still a puppy (beta): a Threat tab on the bottom right window, see who the big grumpy thing is looking at.",
          "Big raid? Spin the wheel. Threat and the damage bars both scroll, and you stay in sight.",
          "Restart the game all the way for this one. New file, new smell.",
      } },

    { version = "1.28.0", title = "Nose to the ground", lines = {
          "Keeled over? Release, and my compass sniffs out the spirit healer right beside your tombstone.",
          "While you're away I remember who whispered, and tell you their names when you're back.",
          "Thank you for every walk, treat and bug report. Good friends. The best friends.",
      } },

    { version = "1.27.1", title = "Good dog, fixed it", lines = {
          "Hold Shift and I leave the loot on the corpse for you. I was grabbing it anyway. Sorry. It smelled good.",
          "Tombstone, quest scroll and wanted poster are easy to read now, in proper storybook letters.",
          "Coins look like coins, the credits roll, and the level card stays off your bars.",
          "Your XP shows on the ring again. Restart the game all the way for this one.",
      } },

    { version = "1.27.0", title = "I learned to flip switches", lines = {
          "A whole new walk in glass: every card has switches and choices, plus Move it and Show me. /boxer welcome.",
          "A screen setup for new friends: pick a layout, say what you play, done. /boxer quicksetup.",
          "After an update I only walk you past what's new.",
          "The upgrade arrow is back on loot, and Leftover quest items finds your bags. Restart the game all the way for this one.",
      } },

    { version = "1.26.0", title = "Dressed to the nines", lines = {
          "A loot ledger! A real leather book of who got what in every dungeon. Type /boxer ledger.",
          "If you keel over there's a tombstone now, and the spirit healers show on your map.",
          "Quests get my paw stamp, rares get a wanted poster, and your full bags are one fat satchel.",
          "At the bank: Alike Items and Leftovers. Restart the game all the way for this one.",
      } },

    { version = "1.25.0", title = "Roll the credits", lines = {
          "There's a Credits page now, rolling like the end of a film. Type /boxer credits.",
          "Everyone whose sticks I picked up gets their name up there. Restart the game all the way for this one.",
      } },

    { version = "1.24.0", title = "New tricks, all of them", lines = {
          "Every profession has its own cast bar now. I like the skinning one. Smells great.",
          "Level up and I fetch the new spells you can learn, with the price.",
          "Fancy loot window, a woolly sheep timer, and rested XP you can actually see.",
          "Cracking glass and mana bubbles too! They're off till you switch them on (Bottom panels, Screen dressing).",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.23.2", title = "Stay! Good map.", lines = {
          "No target? Your helpful spells on the bars go on you now, not on whoever you sniffed last.",
          "The dungeon map doesn't jump into the middle of your screen when you walk in with the meter up.",
      } },
    { version = "1.23.1", title = "I chewed those bugs up", lines = {
          "Cast bar pictures show whole now, no more chopped off tops.",
          "Death log card isn't a big white square anymore, and the game's bag doesn't flash when you press B.",
          "Details slides away with the panel, and the zone name stopped hanging about in the corner.",
      } },
    { version = "1.23.0", title = "Party time, you leveled!", lines = {
          "Your level up card throws a party now: rays, confetti, running lights, the works. It shows the money too.",
          "Breath, fatigue, feign death and flights got new bars with moving art.",
          "Bubbles in your mana, embers in your rage, sparks on your energy.",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.22.0", title = "Watch me fetch that spell", lines = {
          "New cast bar! Every spell you cast or channel has its own look, moving art and all. All nine classes.",
          "Drag it off your frame to have it big, on its own, with the spell's picture.",
          "Not your thing? There's a switch for the plain bar.",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.21.2", title = "One meter is plenty", lines = {
          "Got Forever Lazy and Details? Only Details counts the damage now. No more two meters fighting over one stick.",
      } },
    { version = "1.21.1", title = "Fetch that fight", lines = {
          "The Fight and All buttons on the Details panel work again. Good buttons.",
      } },
    { version = "1.21.0", title = "I know the whole pack", lines = {
          "I remember all your characters now: peek in their bags from the Character button, and drag things to any category.",
          "I sniff out upgrades and recipes, for you and for the rest of your pack.",
          "The Skill-Up Planner got a fresh groom and stays on its bed.",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.20.0", title = "Who's a good boy", lines = {
          "85 dog tags to fetch, sorted, with pictures and progress bars. Some are for being a very bad dog (/boxer tags).",
          "I sniff out groups now! My own group finder is on the gear menu (/boxer find).",
          "Run history, quest prep and more got a fresh groom. Tanks get frames and a glow.",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.19.0", title = "Up you go", lines = {
          "A green arrow by your face means your finished quests are enough to level. Go hand them in!",
          "The little handle on the right is fatter and tucks away with its panel.",
          "No more flickering dungeon map, and no more flight path flags following you across the world.",
      } },
    { version = "1.18.0", title = "Buried it", lines = {
          "Errors popping up? I bury them now. A tiny counter tells you there is something to dig up (/bones).",
          "Right-click a friend for the menu, Ctrl + right-click to shake off a curse. Click the food bowl to switch feeding off and on, and I let the pack know.",
          "Restart the game all the way for this one, please.",
      } },
    { version = "1.17.0", title = "Drop it here", lines = {
          "The loot window moves now! Grab it by the title and drag it where you want your treats.",
          "I took the go-home rock off the strip. It still sits beside your bars. No more grumbling in fights either.",
      } },
    { version = "1.16.0", title = "Sit, stay, sail", lines = {
          "Near a dock? The boat timer hops up onto the bottom panel where the zone name sits. Walk off and it floats again.",
          "I dug up some chat tricks I buried: whisper sound, window copy, resizing, class colors and sticky channels.",
      } },
    { version = "1.15.1", title = "Shake it off", lines = {
          "Curse on a packmate? Right-click the button and I shake it right off. Works for poison, disease and magic too.",
          "Sleeping bag? I curl up and count your three cups. Quest words show in the tracker. Dock timer got a new collar.",
          "Talents and friends open ON TOP of my bars now. Restart the game fully for this one.",
      } },
    { version = "1.15.0", title = "New coat", lines = {
          "Whole new coat on my window. Switches instead of tick boxes, on every options page.",
          "New tricks, off till you flip them: take quests, sniff out the best reward, bark when your gear is chewed up.",
          "Restart the game fully for this one.",
      } },
    { version = "1.14.1", title = "Dug up and reburied", lines = {
          "Dungeon routes stay put when you peek at the meter. No more map flopped in the middle of the yard.",
          "Small map buttons scoot out from under the routes. The flight path box leaves when you do.",
          "Got Details? My meter lies down, even if Details is unticked. Fresh quest scents too.",
      } },
    { version = "1.14.0", title = "Sniffed one out", lines = {
          "Missing a flight path where you're standing? I bark. Poke Show me and I pin it on the compass.",
          "Buttons moved to the top of the lower right map. More ground to sniff.",
          "Restart the game fully for this one.",
      } },
    { version = "1.13.0", title = "Heel, tooltip", lines = {
          "Tooltips on your mouse, or wherever you drag them. Tick it in /boxer.",
          "Item comparison waits for Shift now. Want it always? I ask once, and /boxer has the tick.",
          "Restart the game fully for this one.",
      } },
    { version = "1.12.3", title = "Back on the trail", lines = {
          "Keep your map down on the lower right tab? Dungeon routes sit there now, not in the middle of your screen.",
      } },
    { version = "1.12.2", title = "Right dog, right bone", lines = {
          "Battle.net chats stay with the right friend now, even after a restart. Green dot when they're about.",
          "Chats saved the old way sit under Old chat 1, 2 and so on. Keep 'em or bury 'em.",
      } },
    { version = "1.12.1", title = "Tidy paws", lines = {
          "Long names stay out of the health number now.",
          "Right-clicking the map no longer digs up the Details menu.",
          "Psst... I hear something called Azeroth Aglow will make your light strip play along with the game.",
      } },
    { version = "1.12.0", title = "Sort the sticks", lines = {
          "Poke the button on the Quests header: zone, level, nearly done or newest. Timed quests tick down too.",
          "I show the XP on each quest when I can sniff it out.",
          "Like Forever Lazy's tracker better? Tick it in /boxer and I step aside.",
      } },
    { version = "1.11.0", title = "Mail dog", lines = {
          "I fetch your names at the mailbox. Shift + right-click in your bags and I load the whole stack pile.",
          "Want the minimap down in the lower right panel? Tick it in /boxer. Or let the corner one tuck and hide.",
          "Info bar napping? The compass hops into its spot. Restart the game fully for this one.",
      } },
    { version = "1.10.0", title = "Follow my nose", lines = {
          "Tick the zone map (Beta) and wheel out from your minimap: zone, continent, world. Drag it, I trot back.",
          "Right-click it and I sniff out the nearest innkeeper or repairs. Ctrl+click plants a flag.",
          "In a dungeon the route map sits where your minimap was. Restart the game fully for this one.",
      } },
    { version = "1.9.0", title = "Good at fetching", lines = {
          "Got Details switched on? It gets the right panel and its own row of buttons. My meter goes and lies down.",
          "Lost a setting? Type it in the box at the top of /boxer and I dig it up.",
          "The bottom info bar no longer hides under your buttons. Restart the game fully for this one.",
      } },
    { version = "1.8.0", title = "Fewer things in your face", lines = {
          "Tired of the game's buff icons? /boxer buffs, and I bury them.",
          "The minimap panel is napping until you tick it. Restart the game fully for this one.",
          "Point at an item link in Heyo and I sniff out what it is.",
      } },
    { version = "1.7.0", title = "Only your own tricks", lines = {
          "Combat text now sticks to your damage and the heals on you. Want the whole yard back? Untick it in /boxer.",
          "In a pack I let the game bark your numbers, so nobody else's show up as yours.",
          "The new record card is napping for now. Records still land in chat.",
      } },
    { version = "1.6.0", title = "New collars for the whole house", lines = {
          "Pick my colours: Teal, Frost, Royal, Tavern or Horde. It is all in /boxer, then Reload.",
          "The minimap got its own dog bed in the upper right corner: zone, time, where you are and all the buttons.",
          "Somebody buffs you? I can thank them for you. Tick it in Extras.",
      } },
    { version = "1.5.2", title = "One sniff is enough", lines = {
          "Flight times belong to the whole pack now. Once one of you has flown a route, nobody times it again.",
          "Forever Lazy on too? I fetch the routes it already knows.",
      } },
    { version = "1.5.1", title = "Fresh bedding", lines = {
          "A bit of tidying round the house. Restart the game fully for this one.",
      } },
    { version = "1.5.0", title = "Merry Christmas, good human!", lines = {
          "Merry Christmas! I got you drawers. Blessings and totems tuck into the left edge; point at the handle, right-click it to keep it out.",
          "All recipes: a button on the Skill-Up window shows every recipe, the ones you know, and where to sniff out the rest.",
          "Spell records: each spell's best in one fight, a NEW RECORD card, and your best on the tooltip.",
          "The tour no longer points at things that have wandered off.",
          "Restart the game fully for this one: there are new files.",
      } },
    { version = "1.4.1", title = "Good name for a trick", lines = {
          "The new record card names your move: Biggest Frostbolt yet, and how much in one fight.",
      } },
    { version = "1.4.0", title = "Best in show", lines = {
          "Beat your biggest move in a fight and a NEW RECORD card pops up.",
          "The biggest single hit line is gone: the game hides hit amounts, so it stayed empty.",
      } },
    { version = "1.3.0", title = "Who buried the gold", lines = {
          "Hover the money in your bags: every character's gold, and the total.",
          "Your old Bagtastic characters come with you: bags, banks and money.",
          "New chat brags for your biggest hit and your biggest move in a fight.",
          "The meter's per-second view counts properly, and vendors no longer hide behind your bags.",
      } },
    { version = "1.2.0", title = "Share your treats", lines = {
          "Shift-click a stack in the bags: pick how many, and the new stack goes straight into an empty slot.",
          "I leave your split stacks alone until you close the bags.",
      } },
    { version = "1.1.3", title = "Stay!", lines = {
          "Your action bars stay put: hold Shift and use the mouse wheel to turn a page.",
          "The boat and zeppelin window now says where you are going, like Menethil Harbor to Theramore Isle.",
      } },
    { version = "1.1.2", title = "No more barking", lines = {
          "The gear menu opens your windows cleanly now, with a new look and the rest under More...",
          "Fixed a pile of buff errors from the button glows.",
      } },
    { version = "1.1.1", title = "Lights out", lines = {
          "The Restock panel has its dark background again.",
      } },
    { version = "1.1.0", title = "New friends!", lines = {
          "I play nice with Polestar: matching glass, its quest marks on your bags, and its guide window can lead instead of my tracker.",
          "Leatrix Plus windows got a glass coat.",
          "Game windows no longer sit on your buffs.",
      } },
    { version = "1.0.1", title = "Speak up!", lines = {
          "The planner's Craft buttons tell you what happened, in a box of their own.",
      } },
    { version = "1.0.0", title = "One point oh. Good boy.", lines = {
          "A focus frame, and action bars you can size to taste.",
          "Craft buttons for parts in the skill planner, and the flight map is properly glass.",
      } },
    { version = "0.0.26", title = "Count the sheep.", lines = {
          "Starter macros for every class, and a sheep timer for mages.",
          "Our buttons glow, and the flight map wears the glass.",
          "Restart the game after updating.",
      } },
    { version = "0.0.25", title = "Shopping and dungeons!", lines = {
          "A restock panel beside vendors: set how many to keep with - and +.",
          "A dungeon window: time, gold, XP, deaths and boss faces.",
          "The level-up card shows what you spent. Restart the game after updating.",
      } },
    { version = "0.0.24", title = "Right where I left it.", lines = {
          "Scroll a bar to your spells and it stays on that page after a reload or login.",
          "Scroll each bar to your spells once after this update.",
      } },
    { version = "0.0.23", title = "Outta the way.", lines = {
          "With combat text on, two unseen boxes on the screen no longer block your clicks.",
      } },
    { version = "0.0.22", title = "Wait, is that for me?", lines = {
          "Feed the party holds back when someone is offering you an item, and takes the snacks back if they add one later.",
      } },
    { version = "0.0.21", title = "Nose to the ground.", lines = {
          "Drag the fold-out button where you like. Right-click unlocks and locks it, Shift + right-click puts it back.",
          "No more double combat text, and area spell hits show up too.",
          "The minimap ring stays a ring.",
          "We are tracking down the remaining taint errors. If you see one, tell us what it says.",
      } },
    { version = "0.0.20", title = "Sit. Lower.", lines = {
          "Turn on the experience ring and the bottom bar steps aside, and your action bars drop down.",
          "The bottom bar's tooltip says everything the ring does.",
      } },
    { version = "0.0.19", title = "Snack time", lines = {
          "Mages: Feed the party fills your trades with water or food, 1 to 6 stacks. Restart the game after updating.",
          "No more doubled hearthstone, form or aura beside your bars.",
      } },
    { version = "0.0.18", title = "Fetch me a portal", lines = {
          "Mages: hover the button beside your bars for your hearthstone, teleports and portals.",
          "Your 'Use defaults' answer is remembered.",
      } },
    { version = "0.0.17", title = "Mail's here!", lines = {
          "Green envelope with your letter count, and a durability icon that goes from green to red as your gear wears.",
          "The friends tooltip now names who's really on. Restart the game after updating.",
      } },
    { version = "0.0.16", title = "Planted a flag", lines = {
          "Type /way 45 60 and I plant a teal flag on your compass.",
          "Glass zone name above the map, and a close button on the talent planner. Restart the game after updating.",
      } },
    { version = "0.0.15", title = "Room to stretch", lines = {
          "The talent planner now fills your talent window, ready-made builds and all.",
      } },
    { version = "0.0.14", title = "New tricks", lines = {
          "Talent planner! Tab on your talent window: raid or solo builds, export, import, and it fills your free points for you to Apply.",
          "Craft button in the Skill-Up Planner that stops at your target, and it says what you're missing.",
          "Drag the game's windows about, glass buffs, and compass skins from a list. Restart the game after updating.",
      } },
    { version = "0.0.13", title = "Sorted!", lines = {
        "The quest tracker groups quests by zone, yours on top. Click a zone to fold it. Green ticks mean hand it in, and it counts your quests out of 40.",
        "Bags now draw when you open them in a fight, and the combat text error is gone.",
    } },
    { version = "0.0.12", title = "Walkies", lines = {
        "Our own quest tracker! It naps at the right edge and slides out when you hover, with your quest items right in it. Tick it in Extras & timers.",
        "Fresh window with picture tiles, quest prep, keys, run history and search. Click the dog on the icon strip for the menu.",
        "The info bar got a new shape, takes your addons, and tucks itself away. Right-click a bar spell to cast it on yourself.",
        "Small chores done for you: repair, restock, decline duels and more. Restart the game after updating.",
    } },
    { version = "0.0.11", title = "Found my bones", lines = {
        "An action bar could log in blank, because it remembered an empty page the mouse wheel had turned it to. Bars now start on their own page, spells and all.",
    } },
    { version = "0.0.10", title = "Good tags", lines = {
        "Dog tags! Silly badges for the things that happen to you: falling, jumping, fishing, dancing. Type /boxer tags to see them all.",
        "Using OneForAll too? While BoxerUI's info bar is on, it has the top of the screen to itself.",
        "The welcome tour (/boxer welcome) knows the new tricks. Restart the game after updating.",
    } },
    { version = "0.0.9", title = "Nap time", lines = {
        "Go away and a boxer curls up asleep on your screen, watching the clock and counting your whispers. Move or click to wake up. /boxer afk for a peek.",
        "Good boy says yes for you: auto-accept group invites from friends, guildmates, or both. Off until you tick it. Restart the game after updating.",
    } },
    { version = "0.0.8", title = "Quiet, good dog", lines = {
        "Some text is hidden from addons by the game. The glass skin, Skillbench and the tooltips now leave it alone instead of tripping over it.",
    } },
    { version = "0.0.7", title = "Fetch!", lines = {
        "Used our separate addons before? BoxerUI asks whether to fetch your old settings or use its own. /boxer import asks again.",
        "Turning BoxerUI off (the button, or /boxer off) lets you pick which of your addons come back.",
        "Heyo has an Invite button at the top of a chat.",
        "Good boy now stays put: the quest tracker sits in its panel, and the toss-this window no longer throws an error. Restart the game after updating.",
    } },
    { version = "0.0.6", title = "Who's a good level?", lines = {
        "Every level from 2 to 60 gets its own word from the dog, with dog biscuits and a soft woof. The card lists the dungeons you cleared and stays about eight seconds.",
        "Two new bars on the card: how far you are from 60, and your mount fund (about 100g up to level 40, about 1000g from 41).",
        "Levels 40 and 60 are the big ones. 60 has a crown, biscuit rain and fireworks. Peek with /boxer levelcard 40 or 60.",
        "The welcome tour has the dog on it, and nothing fades until it closes. Restart the game after updating.",
    } },
    { version = "0.0.5", title = "Party animal", lines = {
        "The level-up card got a boxer: the dog's face on top, paw prints, a word of praise and a burst of confetti. It shows by itself when you level.",
        "See your pack on the map: guild members show as class-coloured dots with a green ring. Off until you tick it in the TrueNorth options. Guild only, and it works with OpenMap both ways.",
    } },
    { version = "0.0.4", title = "Fresh bones", lines = {
        "Quest, creature and item data updated from QuestieDB 1.1.16.",
    } },
    { version = "0.0.3", title = "Down, errors!", lines = {
        "Combat text has a Blizzard style, on by default: numbers rise off the enemy's nameplate, one per hit, with big crits marked with a !.",
        "Errors about blocked action and stance bars in combat, and about casting from the spellbook.",
        "The sections on BoxerUI's page in the game's Options no longer step off the right side of the window.",
    } },
    { version = "0.0.2", title = "Talk, don't bite", lines = {
        "The compass no longer shows a skull where nothing needs killing: a quest item to use shows that item's picture, and a friendly person to talk to shows a speech bubble.",
    } },
    { version = "0.0.1", title = "BoxerUI, first release", lines = {
        "Glass panels along the bottom: the chat window sits inside the left one, the damage meter in the right one, and the Questie quest tracker hangs under the minimap. Panels fade when nothing is happening and wake with the mouse, a whisper or combat.",
        "A welcome tour the first time you run it, pointing at each part of your screen. /boxer welcome shows it again.",
        "Fifteen of our addons are built in. Tick one in the BoxerUI window and /reload. Each has a tab of options with what it does written at the top, and hovering over any tick box says what it does and whether it is on. In the game's Options, AddOns list there is one BoxerUI entry with a page for each part.",
        "A strip of icons along the top of the right panel: Heyo, BoxerUI's settings, friends online, your hearthstone (a green tick when ready, the time left when not), your bags and the game menu. A durability warning joins them when your gear drops under 50%. Drag them into any order.",
        "The damage meter fills the right panel, with its own tabs above it: Damage, Healing, Total, /sec, Fight, All and Reset. Right-click Damage or Healing for damage taken, interrupts, dispels and deaths. Live bars while you fight.",
        "Chat: a channel button in the input box (Say, Party, Raid, Guild and so on) that remembers where you last spoke, except Yell. Click the Guild or Party tab and it speaks there, any other tab goes back to Say. Scrolling never skips lines.",
        "Player frame: a bigger name, an experience ring with twenty marks, rested XP behind it, and a green +XP with the time left while you have Bonus XP. Hover the ring or the bar for the details, including what your finished quests would give. Buffs sit above the frame with debuffs stacked above them, clear of your action bars.",
        "Our own action bars, using your spells and your key bindings, with stance and form buttons that stay put in combat. Quick keybind mode: /boxer keys.",
        "The buttons on the minimap (tracking, calendar, the sun, group finder and the rest) can be dragged round its rim and stay where you drop them.",
        "More to tick when you want it: a cooldown line, floating combat text, an info bar, a boat and zeppelin timer, and slim nameplates (experimental).",
        "Sell junk on by default, and an experience bar between the panels.",
        "Windows get the glass look, including solid readable tabs on the auction house, bank and mail.",
        "Settings can be kept per character. Your old settings were copied the first time BoxerUI ran: /boxer restore puts them back.",
    } },
}
B.NOTES = NOTES

local gold = { 0.96, 0.78, 0.38 }
local teal = BoxerUIAccent

local card, index = nil, 1

local function Render()
    local coming = card and card.coming     -- a newer release than this one, as another player's copy told it
    local n = coming or NOTES[index]
    if not (card and n) then return end
    card.head:SetText("What's new in BoxerUI")
    card.sub:SetText(coming and ("Not installed yet. Told by " .. coming.from .. "'s copy")
        or string.format("%d change%s in this release", #n.lines, #n.lines == 1 and "" or "s"))
    card.version:SetText("v" .. n.version)
    card.latest:SetShown(coming ~= nil or index == 1)
    card.latest.text:SetText(coming and "Coming" or "Latest")
    local text = {}
    for _, line in ipairs(n.lines) do text[#text + 1] = "-  " .. line end
    card.body:SetText(table.concat(text, "\n\n"))
    card.older:SetEnabled(coming ~= nil or index < #NOTES)
    card.newer:SetEnabled(not coming and index > 1)
    card.scroll:SetVerticalScroll(0)
    card.body:GetParent():SetHeight(math.max(card.body:GetStringHeight() + 20, 10))
end

local function Button(parent, label, w, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 30)
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.back:SetAllPoints()
    if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(b.back) end
    if primary then b.back:SetColorTexture(gold[1], gold[2], gold[3], 1) else b.back:SetColorTexture(0.10, 0.14, 0.20, 1) end
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("CENTER"); b.text:SetText(label)
    if primary then b.text:SetTextColor(0.1, 0.07, 0.02) else b.text:SetTextColor(0.9, 0.95, 0.95) end
    b.SetEnabled = function(self, on)
        self:EnableMouse(on and true or false)
        self.text:SetAlpha(on and 1 or 0.35)
    end
    return b
end

-- The same notes inside the BoxerUI window's right pane, with Back at the top. Gives back the function that shows a release:
-- a number (1 is this one), or a newer one as another player's copy told it.
function B.WhatsNewPage(page, back, refit)
    local at, coming = 1, nil
    local function Btn(label, w, run)
        local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        b:SetSize(w, 24); b:SetText(label); b:SetScript("OnClick", run)
        return b
    end
    local version = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    version:SetPoint("TOPLEFT", 6, -42); version:SetTextColor(teal[1], teal[2], teal[3])
    local body = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetPoint("TOPLEFT", 6, -70); body:SetWidth(660); body:SetJustifyH("LEFT"); body:SetSpacing(3)
    local older, newer
    local function Draw()
        local n = coming or NOTES[at]
        if not n then return end
        local word = coming and ("not installed yet, told by " .. coming.from .. "'s copy") or (at == 1 and "latest" or nil)
        version:SetText("v" .. n.version .. (n.title and ("  " .. n.title) or "") .. (word and ("  (" .. word .. ")") or ""))
        local text = {}
        for _, line in ipairs(n.lines) do text[#text + 1] = "-  " .. line end
        body:SetText(table.concat(text, "\n\n"))
        older:SetEnabled(coming ~= nil or at < #NOTES)
        newer:SetEnabled(not coming and at > 1)
        if refit then refit() end
    end
    local home = Btn("< Back", 90, back)
    home:SetPoint("TOPLEFT", 2, -4)
    newer = Btn("Newer >", 100, function() if at > 1 then at = at - 1; Draw() end end)
    newer:SetPoint("TOPRIGHT", -6, -4)
    older = Btn("< Older", 100, function()
        if coming then coming, at = nil, 1 elseif at < #NOTES then at = at + 1 end
        Draw()
    end)
    older:SetPoint("RIGHT", newer, "LEFT", -6, 0)
    return function(which)
        coming = type(which) == "table" and which or nil
        at = tonumber(which) or 1
        Draw()
    end
end

function B.WhatsNew(which)
    if not NOTES[1] then return end
    if not card then
        card = CreateFrame("Frame", "BoxerUIWhatsNew", UIParent, "BackdropTemplate")
        card:SetSize(640, 440)
        card:SetPoint("CENTER", 0, 40)
        card:SetFrameStrata("FULLSCREEN_DIALOG"); card:SetToplevel(true)
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        card:SetBackdropColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.11 * BoxerUITint[3], 0.98); card:SetBackdropBorderColor(teal[1], teal[2], teal[3], 0.7)
        card:EnableMouse(true); card:SetMovable(true); card:RegisterForDrag("LeftButton")
        card:SetScript("OnDragStart", function(self) self:StartMoving() end)
        card:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIWhatsNew") end

        local close = CreateFrame("Button", nil, card)
        close:SetSize(26, 26); close:SetPoint("TOPRIGHT", -12, -12)
        close.back = close:CreateTexture(nil, "BACKGROUND"); close.back:SetAllPoints(); if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(close.back) end close.back:SetColorTexture(0.10, 0.14, 0.20, 1)
        close.x = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); close.x:SetPoint("CENTER"); close.x:SetText("x")
        close:SetScript("OnClick", function() card:Hide() end)

        card.icon = card:CreateTexture(nil, "ARTWORK")
        card.icon:SetSize(56, 56); card.icon:SetPoint("TOPLEFT", 20, -18)
        card.icon:SetTexture("Interface\\AddOns\\BoxerUI\\media\\icon")
        card.head = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        card.head:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 14, -2)
        card.head:SetTextColor(0.95, 0.97, 0.97)
        card.sub = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.sub:SetPoint("TOPLEFT", card.head, "BOTTOMLEFT", 0, -6)
        card.sub:SetTextColor(teal[1], teal[2], teal[3])

        local rule = card:CreateTexture(nil, "ARTWORK")
        rule:SetPoint("TOPLEFT", 20, -92); rule:SetPoint("TOPRIGHT", -20, -92); rule:SetHeight(1)
        rule:SetColorTexture(teal[1], teal[2], teal[3], 0.4)

        card.version = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        card.version:SetPoint("TOPLEFT", 20, -108)
        card.version:SetTextColor(0.95, 0.97, 0.97)
        card.latest = CreateFrame("Frame", nil, card)
        card.latest:SetSize(56, 22); card.latest:SetPoint("LEFT", card.version, "RIGHT", 12, 0)
        card.latest.back = card.latest:CreateTexture(nil, "BACKGROUND"); card.latest.back:SetAllPoints()
        card.latest.back:SetColorTexture(teal[1] * 0.4, teal[2] * 0.4, teal[3] * 0.4, 1)
        card.latest.text = card.latest:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        card.latest.text:SetPoint("CENTER"); card.latest.text:SetText("Latest"); card.latest.text:SetTextColor(0.9, 1, 1)

        local scroll = CreateFrame("ScrollFrame", "BoxerUIWhatsNewScroll", card, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 20, -142); scroll:SetPoint("BOTTOMRIGHT", -40, 64)
        local child = CreateFrame("Frame", nil, scroll)
        child:SetSize(560, 10)
        scroll:SetScrollChild(child)
        card.scroll = scroll
        card.body = child:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        card.body:SetPoint("TOPLEFT", 0, 0); card.body:SetWidth(556); card.body:SetJustifyH("LEFT"); card.body:SetSpacing(2)

        card.guild = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        card.guild:SetPoint("TOPRIGHT", -50, -20); card.guild:SetTextColor(teal[1], teal[2], teal[3])
        card.guild:SetText("From the guild  <Leave It To Cleaver>")

        card.older = Button(card, "< Older", 110)
        card.older:SetPoint("BOTTOMLEFT", 20, 18)
        card.older:SetScript("OnClick", function()
            if card.coming then card.coming = nil; index = 1; Render() elseif index < #NOTES then index = index + 1; Render() end
        end)
        card.newer = Button(card, "Newer >", 110)
        card.newer:SetPoint("LEFT", card.older, "RIGHT", 8, 0)
        card.newer:SetScript("OnClick", function() if index > 1 then index = index - 1; Render() end end)
        card.done = Button(card, "Done", 120, true)
        card.done:SetPoint("BOTTOMRIGHT", -20, 18)
        card.done:SetScript("OnClick", function() card:Hide() end)
    end
    card.coming = type(which) == "table" and which or nil
    index = tonumber(which) or 1
    Render()
    card:Show()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local d = B.DB()
    local latest = NOTES[1] and NOTES[1].version
    if latest and d.whatsSeen ~= latest then
        B.seenBefore = d.whatsSeen
        local before = B.seenBefore
        d.whatsSeen = latest
        -- a first run gets the screen setup instead; What's new is one click away
        if B.firstRun or (not d.welcomeSeen and B.Welcome) then return end
        -- something to walk through: the short tour of it, with "All changes" on its last card
        if B.NewsTour and B.NewsTour(before) then return end
        if C_Timer and C_Timer.After then C_Timer.After(6, function() B.WhatsNew(1) end) end
    end
end)
