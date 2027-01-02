# Changelog

## 1.39.1

Fully quit and restart the game after updating.

### New
- The bag window's four looks are in BoxerUI too: Frosted glass, Leather satchel, Tackle box and Strongbox. Pick one with "Bag look" in the bag settings.

### Changed
- The inked path and its marks on the world map now last for one play session, so the map is clear again when you next log in. A /reload keeps them.
- The Polaroid photos are brighter and clearer.

## 1.39.0

Fully quit and restart the game after updating (there is a new picture).

### New
- The journal's "Places I have been" are old Polaroids now: the game's own map of each zone as the photo, filling in as you explore, with the name written underneath.
- Hundreds of new journal lines: over a hundred just for finding new places, and many more for levels, deaths, loot, duels, dungeons, quests and quiet days.

### Fixed
- A busy day now runs on to the next page instead of being cut off with "...".
- The journal's title fits its plate.

## 1.38.1

### Fixed
- The journal's inked path no longer vanishes from the world map: it draws over OpenMap's seamless world, in the right places, and shows your walks from every zone.
- Questie's quest marks on the lower right map sit on the game's own mark again, so one giver shows one "!".

## 1.38.0

Fully quit and restart the game after updating (there are new files).

### New
- An adventure journal (/boxer journal, the dog menu, or a key of your own): your days written up as you play, with level ups, zones, deaths, close calls, dungeon recaps, rares, firsts and duels.
- People pages: who you grouped, traded and fought with, what you did together, your own note, and friend or foe marks. A Nearby list, a pop-up when you see someone you know, a line on their tooltip, and "remember them" on the right-click menu.
- Your path inked on the world map, and dots where you keep meeting someone.
- Keepsakes: paw print stamps on big days, your first herb, fish and feather pressed in the pages, a ribbon for the best friend of the week and a postcard stamp for each new zone.
- Campfire mode: sit still somewhere restful and a little fire sums up how your session went.
- Switches for all of it, in the options and on two new tour cards. Counting the days you whisper someone starts off, and the words are never kept.

### Changed
- Gear that is an upgrade wears the game's green arrow.

The game hides the combat log, so "who got me" means enemy players who had you targeted when you fell. Long quest chains need Questie.

## 1.37.0

Fully quit and restart the game after updating (there is a new file).

### New
- A Guild tab worth sniffing around: banner, message of the day, guild and officer chat in big easy text, a roster with filters, professions, notes and alts, and a log of who came and went.
- Promote, demote, remove, invite and leave, each behind a confirm button. Your guild key opens my tab (a switch gives it back to the game).
- Share your professions with guild mates who run me (on by default, with a switch).
- Pack members too far away for the lower right map show as arrows on its edge, with the distance. Not in dungeons, where the game gives no positions.

### Fixed
- The game no longer blocks /invite and /ginvite and blames an addon.
- Class colors in chat no longer cause "secret string" errors in dungeons.
- Typing notices, reactions and the rest from other Heyo users arrive again, without an error.
- Auto accept also knows your friends by name, and tells you when it leaves an invite waiting.

## 1.36.0

Fully quit and restart the game after updating (there are new files).

### New
- Spell alerts: when a proc lands or something is ready, art shows round your character, with a chime and a glow on the button. Choose which ones on the Proc alerts page (/boxer alerts). Based on the spell list and art of SpellActivationOverlay by Ennvina (MIT). If you run that addon, mine stay out of its way.
- Ready abilities also glow on the default action bars and the stance bar.
- A friends window of my own, on your social key or /boxer friends:
  - Your own groups with colors, favorites, tags with icons, nicknames and private notes. Drag friends onto a group.
  - Friend requests, recently added, sorting, filters you can write yourself, and search.
  - Your own name and line formats, themes, colors, fonts, compact and simple modes.
  - Who, Guild, Ignore and Raid tabs. The raid tab is a grid of eight groups: drag people to move or swap them, sort by role, split in two, and auto assist.
- /rl reloads the interface.
- The tour has cards for spell alerts and the friends window.

### Fixed
- The mana gem button from the starter macros goes grey when you have no gem in your bags.
- The tabs on the side of the social window have a background.

## 1.35.1

### Fixed
- The map on the lower right tab no longer goes black. With the panel pinned and faded, the game stopped drawing the map and left only your arrow. The map now stays at full strength while the rest of the panel fades.

## 1.35.0

### New
- While you search your bags, what matches moves to the top, with everything else under it, dimmed. Clear the box and every item is back where it was. During a fight the matches light up where they are.

## 1.34.0

Fully quit and restart the game after updating (there are new files).

### New
- Seven health bar textures for your unit frames and squares: liquid glass, brushed steel, dragon scale, cracked ice, stitched leather, oak grain and molten rock. Pick one under Unit frames in the frame options.
- Share your frame setup as one line of text, for a friend or another character. Undo puts yours back.

## 1.33.0

### New
- The tour has a card for the threat meter, with switches to open the list and for its warning sound.

## 1.32.0

### New
- Threat (beta) rows show the amount of threat and threat per second beside the percentage.
- A Pull aggro bar: how much more it takes to pull, and roughly how long at your pace.

## 1.31.1

### Changed
- Threat (beta) is now an icon in the bottom right window's row of icons, instead of a tab. Click it to show or hide the list.

### Fixed
- The Threat button could not be seen when Details was the meter in the window.
- Opening the threat list while the map was up left the window tall. The map is put away first now.

## 1.31.0

### New
- Smart search in the bags: type what a thing is, not just its name, such as epic, food, boe, soulbound, ring or quest. Put words together, such as rare ring.

## 1.30.1

### Changed
- Quest, creature and item data updated from QuestieDB 1.1.20.
- The CurseForge app installs Forever Dungeon Routes along with BoxerUI again.

## 1.30.0

Fully quit and restart the game after updating (there is a new file).

### New
- **Gamepad support (experimental).** Type `/boxer pad on`. Two button clusters for the d-pad and A, B, X, Y; hold LT, RT or both for more spells (your bars 2, 3 and 4). A on its own still jumps.
- A controller layout comes with it: unit frames move above the pad bars and the keyboard bars hide (`/boxer pad keys` keeps them). `/boxer pad off` puts your normal layout and controller settings back.
- While it is on, LT also counts as Shift and RT as Ctrl. If the game's own controller screen is on, BoxerUI's pad bars stay hidden.

## 1.29.0

Fully quit and restart the game after updating (there is a new file).

### New
- **Beta:** a **Threat** tab on the bottom right window shows your group's threat on what you are fighting. The mouse wheel goes through a whole raid.

### Fixed
- The damage meter's bars in a fight now scroll with the mouse wheel, with your own bar kept in sight.

## 1.28.0

### New
- Corpse run helper: release your spirit and the compass shows the spirit healer beside your tombstone, each with its distance.
- The away screen now tells you who whispered, and leaves their names in chat when you come back.

## 1.27.1

Fully quit and restart the game after updating so the new pictures load.

### Fixed
- Holding Shift now turns faster auto loot off for that corpse, as it does for the game's own.
- The tombstone, quest scroll and wanted poster are much easier to read.
- The level up card lifts itself so the new spells under it stay clear of your bars.
- Coins show as gold, silver and copper icons on the quest scroll, the repair message, new spell costs and mail money.
- The Credits page keeps rolling with the mouse over it. Hold the button to pause it.
- The XP ring round your portrait shows your XP on top of your rested XP.
- The NEW badge in the tour no longer covers a switch.

### Changed
- Storybook lettering on the quest scroll, wanted poster and tombstone.

## 1.27.0

Fully quit and restart the game after updating (there are new files).

### New
- A new welcome tour in the glass style: cards with switches and choices (where the map goes, the colour, action bar rows, tooltips and more), with Move it and Show me buttons. Pick just what's new, a short walk or the whole thing. /boxer welcome.
- A screen setup: quick setup or step by step, a layout (Boxer, Clean or Raid) and what you play. It opens on a first run, and /boxer quicksetup brings it back.
- After an update, a short tour of only what is new.
- A new dog tag, Good Listener, for walking the tour to the end.

### Fixed
- The upgrade arrow is back on the loot window, the bags-full satchel, the loot ledger and wanted posters.
- The Leftover quest items button in the BoxerUI window finds your bags.

## 1.26.0

Fully quit and restart the game after updating (there are new files).

### New
- A loot ledger: a leather book of what dropped in each dungeon run, who got it and what they rolled. /boxer ledger, or the dog's menu.
- When you die, a tombstone with your name, where you fell and what killed you, with candles and dressed-up Release and Recap buttons. /boxer tombstone turns it on or off.
- Spirit healers are marked on the maps while you are dead.
- Turning in a quest rolls out a scroll with your XP, coin and reward, stamped with a red paw. /boxer stamp turns it on or off.
- A wanted poster when a rare is spotted; click it for a waypoint. /boxer wanted turns it on or off.
- The bags-full window is now a leather satchel bursting at the seams.
- At the banker: Alike Items puts in everything that matches a stack already in your bank, and Leftovers lists the finished quest items sitting there.

## 1.25.0

Fully quit and restart the game after updating (there is a new file).

### New
- A Credits page that rolls like the end of a film: /boxer credits, the dog's menu, or beside Theme in the window.
- The licence notice for the range colouring code now travels with the addon (media\CREDITS.txt).

## 1.24.0

Fully quit and restart the game after updating (there are new files).

### New
- Every profession has its own cast bar: smithing, alchemy, cooking, tailoring, engineering, mining, herbalism, skinning, leatherworking, enchanting, first aid and fishing.
- The level-up card shows the new class spells that level brings and what they cost. Spell list from What's Training (Sveng) by way of FT - Forever Trainer (Loïc Dupong), both MIT.
- A fancier loot window, on by default (Bottom panels page, Screen dressing).
- Cracking glass at low health and rising bubbles at low mana. Both are off until you switch them on.
- The sheep timer is made of wool and unravels as your Polymorph runs out.

### Changed
- Rested XP on the player frame's XP ring and strip is easier to tell from the XP you have.

## 1.23.2

### Fixed
- With no target, helpful spells on the action bars now go on you.
- The dungeon route map no longer lands in the middle of the screen when you enter a dungeon with the damage meter up.

## 1.23.1

### Fixed
- Cast bar art is no longer cut off at the top and bottom, on every spell. The bar is a little taller.
- The death log card no longer shows as a blank white box.
- The game's own bag no longer flashes on screen before ours when you press B.
- Details! no longer stays on screen when the lower right panel is slid away after a reload.
- The zone name is no longer left in the top corner when your map is in the lower right panel.

## 1.23.0

Fully quit and restart the game after updating (there are new files).

### New
- Breath, fatigue and feign death get their own bars with moving art. Drag them where you like.
- Flights get a sky bar, coloured for the city you are flying to.
- Bubbles drift up your mana, embers rise in rage and sparks crackle on energy.
- The level up card puts on a show: it pops in with light rays, a burst and confetti, lights run round the edge and your numbers arrive one by one.
- The level up card always shows money made and money spent, in gold, silver and copper.
- Switches to turn the new bar art off.

## 1.22.0

Fully quit and restart the game after updating (there are new files).

### New
- A themed cast bar over your mana bar: taller, with moving art, a bright leading edge, and the spell's name and time on top.
- Every spell you cast or channel has its own look, for all nine classes. Anything not listed wears your talent spec's look.
- Drag it off your frame (options open, frames unlocked) to have it on its own, bigger, with the spell's icon.
- Switches to turn it off and get the plain bar back.

## 1.21.2

### Fixed
- With Forever Lazy and Details both installed, Forever Lazy's own damage meter no longer shows up beside Details.

## 1.21.1

### Fixed
- The Fight and All buttons on the Details panel work again, and light up to show which one you are on.
- A panel button that fails now says why in the error log.

## 1.21.0

Fully quit and restart the game after updating (there are new files).

### New
- The Character button opens a list of your characters. Pick one to see their bags, bank or mail, and which library books they have handed in.
- Bags, Bank and Mail tabs on the bag window.
- Drag an item onto any category heading to file it there.
- A Leftovers button opens the list of quest items you no longer need in its own window.
- Recipes and patterns say which of your characters can learn them, which cannot yet and which already know them. Log in on each character once.
- Gear that can be traded says which of your other characters it would be an upgrade for, and by how much.
- Stat weights for every class and spec, from the WoWSims simulator (MIT) and GearSimForever (GPL-3.0).
- Upgrades for the character you are on are marked on tooltips, in the bags, on loot rolls and on quest rewards. No other addon needed.

### Changed
- The bag settings menu is rebuilt, the older windows are restyled and corners are properly round.
- The bank view keeps the window's size, and a saved bank is sorted into categories.
- Characters are listed by their full name.
- The Skill-Up Planner fills the profession window, with item pictures, numbered steps and a skill bar, and no longer drags out of it.

### Fixed
- The Character button could say there were no other characters when there were.

## 1.20.0

Fully quit and restart the game after updating (there are new files).

### New
- Group finder: our own window for finding a dungeon group, with dungeon art, who each group has, what it needs, and its own whisper panel. Open it from the gear menu or with /boxer find. A walkthrough shows you round the first time. Hold Shift for the game's own.
- Dog tags, far more of them: 85 to collect, sorted into Bad dog, Goofing off, Tricks, Quests and levels, Out and about, Loot and money, and With the pack. Every tag has its own picture and progress bar, a long bar at the top counts you toward the full set, and you can show all, earned or still to get. The bad dog ones wear a poop.
- Death log: how you died, kept for later (/boxer deaths).
- The dungeon window marks bosses that have killed you and drops that would be an upgrade (with Forever Dungeon Journal installed).
- Leftover quest items: a list of the ones you no longer need, ready to delete (/boxer leftover).
- Loot roll bar: the need and greed rolls sit on a bar you can drag (/boxer loot).
- Tanks: a nameplate glow for your threat (/boxer glow), main tank frames, a threat line and a tank mode.
- A list of enemy casts to interrupt first, with a warning on the icon (/pb kick).

### Changed
- Run history is rebuilt: dungeon art, money picked up, what the loot is worth, XP, quests finished inside, the blues you put on, who got the good drops, and anyone who rolled Need on something they can never use. Point at the totals along the top for more.
- Quest prep: point at a dungeon to see what is done, chains show a chain icon and their steps, clicking one tells you what to do next, and you can see which of your characters have done it.
- Keys and attunes: a green checkmark on what you have.
- The lower right panel: slide it away or fade it, and its tab switches between the two.
- The add-on cards and more say what they are when you point at them.
- Rounder corners on windows, buttons and panels, and switches where there were still tick boxes.
- Quest tracker: a Ready to hand in group at the top.
- Quest data is brought up to date.

### Fixed
- The restock panel had lost its background.

## 1.19.0

### New
- A green arrow on your portrait when your finished quests hold enough experience for the next level. Switch it off in the unit frame options.

### Changed
- The handle on the lower right panel is bigger, rounded and easier to click. It goes faint with the panel and leaves when the panel slides away.

### Fixed
- A dungeon route map on the lower right panel flickered while the panel was dimmed.
- A flight path pin stayed on the compass after you left its zone. It now goes, and also once you learn the path.
- Bone Stash keeps more of where an error happened when the game hides it.

## 1.18.0

### New
- Bone Stash: errors are saved quietly instead of popping up. A small counter opens the list, and so does /bones. Switch it off on the Bottom panels page. It stands aside if you run BugGrabber or the separate Bone Stash.

### Changed
- On your frame and the party frames, right-click now opens the menu and Ctrl + right-click dispels. Shift + right-click is still your second removal.
- Feed the party: click turns it off and on, right-click changes how many stacks, Shift + click trades your target. Your party gets a short message when it goes on or off.

### Fixed
- The unit menu could not be opened on party frames or your own frame once right-click dispelled.

Fully quit and restart the game after updating.

## 1.17.0

### New
- The loot window can be moved: drag it by its title. Right-click the title to put it back, Ctrl + mouse wheel there to resize it.

### Changed
- The hearthstone icon is gone from the strip on the right panel. Your hearthstone is still on the button beside your action bars.

### Fixed
- "Action blocked" errors when the right panel was redrawn during a fight.

## 1.16.0

### Changed
- The boat and zeppelin timer sits where the zone name is on the bottom panel when the panel is set into it or folded out, while you are near a dock. Otherwise it floats as before.

### Fixed
- Chat: the whisper sound, copying a chat window, resizing chat windows, class-colored names, sticky channels and solid tabs work again.

## 1.15.1

### New
- Dispel buttons for classes that can remove a curse, poison, disease or magic: beside each party member and your own frame. Right-click a square or a button to take it off, Shift + right-click for your second removal.
- A key for dispelling can be set in the party frame options, with a "mouse over only" switch.
- A sleeping bag bar: a napping boxer and three cups that fill one a minute, for all three stacks of Well-Rested.
- The quest tracker shows a quest's written objectives under its name.

### Changed
- The boat and zeppelin timer has a new look.
- The cooldown line leaves out cooldowns over fifteen minutes. A switch brings them back.

### Fixed
- The map panel buttons, its tuck tabs and the top info bar no longer draw over the game's windows, such as talents.

Fully quit and restart the game after updating.

## 1.15.0

### New
- The BoxerUI window has a new look, with a switch for each setting.
- Point at a tile on the home screen and it says what it does.
- What's new opens inside the window, with a back button.
- New switches, all off until you turn them on: accept quests (hold Shift to skip), mark the most valuable quest reward with a coin, show who a unit is targeting in its tooltip, zoom the camera farther out, hide the red error text, warn me when my gear needs repair, and skip small talk with vendors and trainers.
- In a dungeon the little run window docks into the quest tracker drawer.
- The lower right panel can tuck away or dim when the mouse is not on it, after as many seconds as you type.

### Changed
- Every options page has the same new look.
- The flight path alert only shows for the zone you are in.

Fully quit and restart the game after updating.

## 1.14.1

### Changed
- With Details! installed, ticked or not, the built-in damage meter stays out of the way.
- Quest data rebuilt from QuestieDB 1.1.17.

### Fixed
- Lower right map tab in a dungeon: turning to the damage meter no longer throws the dungeon route map into the middle of the screen.
- The small map buttons no longer sit under the dungeon route map.
- The flight path box closes as soon as you leave its zone.

## 1.14.0

### New
- Flight path alert: if the zone you are in has a flight path you have not learned, a box says so. "Show me" pins it on the compass. It starts working on a continent once you have opened a flight map there. In /boxer.

### Changed
- Lower right map tab: the panel's buttons sit at the top over the map, so more of the map shows.
- OpenMap is now installed with BoxerUI by the CurseForge app, along with Forever Dungeon Routes.

### Fixed
- Lower right map tab: the game's quest-area circle no longer spills out past the panel.

## 1.13.0

### New
- Tooltips: keep them where the game puts them (the default), have them follow your mouse, or drag a box to your own spot. In /boxer.
- Item comparison: shows only while you hold Shift, at the auction house too. A box asks once which you want, and "Always compare items with what you wear" in /boxer turns it back on. Gear tooltips say when it is turned off.

## 1.12.3

### Fixed
- Dungeon routes: with the minimap on the lower right panel's Map tab, the Forever Dungeon Routes map now sits there instead of floating in the middle of the screen.

## 1.12.2

### Fixed
- Heyo: Battle.net chats could show up under the wrong friend after restarting the game, and a reply could go to that friend. Chats are now filed by BattleTag.
- Heyo: A Battle.net friend's chat now shows the green online dot.

### Changed
- Heyo: Chats saved the old way are kept as "Old chat 1", "Old chat 2" and so on, with the character they seemed to be with. Delete them if you do not need them.

## 1.12.1

### Fixed
- A long name on the player or target frame no longer runs into the health number.
- With the map tab open, right-clicking the map no longer opens the Details bookmarks menu.

## 1.12.0

### New
- Quest tracker sorting: a button on the header cycles by zone, by level, closest to done and newest first.
- Timed quests count down in the tracker, red in the last minute.
- Each quest shows the XP it pays, when the game or Questie knows it.
- If Forever Lazy is installed, a tick in /boxer uses its quest tracker in place of ours.

## 1.11.0

Fully restart the game after updating (this version adds new files).

### New
- Mail helper: your own characters and trusted contacts in a list beside Send Mail. Click a name to fill it in. Characters Bagtastic already knew are brought across.
- Attach in one click: Shift + right-click a bag item attaches every stack of it, Ctrl + right-click everything of that kind, Alt + right-click the others of that kind.
- Sending gold writes the subject for you, and a first letter to a new name asks "Send?" before it goes.
- Minimap as a tab on the lower right panel: the map, the zone name, time, position and new mail, with the icons underneath.
- The minimap panel can tuck itself away and pop out when the mouse comes near.
- A one-time popup asks where you want the minimap.
- When the info bar tucks away, the compass moves up into its place.

### Changed
- On the lower right map tab, marks pointing outside the shown map are hidden, and all of them indoors.
- /boxer lag now times BoxerUI's own jobs, so its report can name a slow one.

### Fixed
- Addon marks and buttons stay on the minimap instead of spilling beside it.

## 1.10.0

Fully restart the game after updating (this version adds a new file).

### New
- Zone map in the minimap panel (Beta, tick it in /boxer): your minimap up close with its tracking dots; wheel out for the zone, the continent and the world. Drag to look around and it slides back to you.
- Ctrl+click the zoomed-out map for a waypoint on your compass. Right-click it for the nearest flight master, innkeeper, repair, mailbox and more.
- On the zone map: quest marks from your addons, flight masters, docks with boat times, rares and townsfolk (most need Questie), and each zone's level on the continent. Marks never sit on top of each other.
- A warning when you walk into a zone well above your level.
- The corner map goes see-through while you move or fight; point at it to bring it back.
- Dungeon routes: in a dungeon, the route map of Forever Dungeon Routes by Checkov23 takes your minimap's place, with its bosses and floors. The CurseForge app installs it along with BoxerUI.

## 1.9.0

Fully restart the game after updating.

### New
- Details! damage meter: when it is switched on, it takes Deepster's place in the right panel, and Deepster stays out. A row of buttons stands on top of the panel: Damage, Healing, Total, /sec, Fight, All, report, Details options and Reset. BoxerUI puts away Details' own title-bar icons, clears its background and locks the window; Details' options change them back.
- A search box at the top of the /boxer window: type a setting's name, then click it to go to its page.

### Fixed
- An info bar set to the bottom of the screen could not be opened: it was hidden under the action bars.
- Minimap panel: the coordinates sit under the zone name instead of floating over the map.


## 1.8.0

Fully restart the game after updating (this version adds new files).

### New
- Hide the game's buffs: a tick under The rest, or /boxer buffs. The buff icons by the minimap go out of sight; debuffs stay. Off until you tick it.

### Changed
- Minimap panel: off until you tick it, while it is being worked on. When it is on, the map fills the panel and takes its shape.
- Heyo: point at an item link in a message to see its tooltip.
- Heyo: common items show green on incoming messages, so they read as links.


## 1.7.0

### New
- Combat text: an "Only my damage, and heals on me" tick, on to start with. Alone, your damage shows in BoxerUI's numbers. In a group the game's own numbers take over, because they are the only ones it knows are yours. Only heals show on you. Untick it to see everything again.

### Changed
- Brag Book: the new record card and its sound are switched off for now. Records are still told in chat.


## 1.6.0

Fully restart the game after updating (this version adds new files).

### New
- Themes: Teal, Frost, Royal, Tavern and Horde recolour the whole UI. Pick one in /boxer, then press Reload to put it on.
- Minimap panel: the minimap is a soft square in a panel in the upper right corner, with the zone, time, coordinates, the sun and the minimap buttons. It has a Size setting, or untick it and /reload for the round map.
- Thank players who buff you: a /thank, /bow, /cheer or /hello at a player outside your group who gives you a long buff. Off until you tick it, and quiet while OneForAll is on.

### Changed
- The quest tracker starts below the minimap panel.

### Fixed
- The lag report said "BoxerUI BoxerUI" instead of showing the version.


## 1.5.2

### Fixed
- Flight times are shared by all your characters: one that keeps its own Pillbox settings no longer times routes again.
- Routes Forever Lazy has already timed are taken over when both addons are on.


## 1.5.1

Fully restart the game after updating (this version adds new files).

### Changed
- A bit of tidying round the house.


## 1.5.0

Merry Christmas!

Fully restart the game after updating (this version adds new files).

### New
- Paladin blessings and shaman totems live in a drawer on the left edge, like the quest tracker's. Point at the handle and it slides out; right-click the handle to keep it out.
- All recipes: a button on the Skill-Up window lists every recipe of a profession, the ones you know marked, and where the rest come from.
- Spell records: Brag Book keeps each spell's best total in one fight, with a NEW RECORD card, a "Your best" line on the spell's tooltip, and a button under the book.

### Fixed
- The welcome tour no longer points at panels that have faded away.
- The tour now describes the quest tracker drawer as it is.


## 1.4.1

### Changed
- The new record card and chat message now name the move: "Biggest Frostbolt yet: 3,252 in one fight".


## 1.4.0

### New
- A "NEW RECORD!" card pops up when you beat your biggest move in a fight.

### Removed
- The "Biggest single hit" record is gone: the game hides hit amounts from addons, so it could never fill in.


## 1.3.0

### New
- Hover the money in the bags to see what each of your characters has, and the total. A character's amount shows once you have logged in on it.
- Brag Book keeps your biggest single hit (when you are solo) and your biggest move in a fight, and tells you in chat when you beat one, with the game's icons.
- If you had Bagtastic on its own, BoxerUI brings over your characters' bags, banks and money, whichever settings you pick.

### Fixed
- The damage meter's per-second views show damage per second again, not the total.
- A vendor, mailbox, trade or auction window no longer opens underneath your bags.


## 1.2.0

### New
- Shift-click a stack in the bags and a split box opens: 1, 5, 10, half or any amount, and the new stack goes straight into an empty slot.
- After you split a stack, auto sort waits until you close the bags.

## 1.1.3

### Changed
- The action bars only turn their pages when you hold Shift and use the mouse wheel, so a stray scroll no longer swaps your spells.
- The boat and zeppelin window is titled with the route, like Menethil Harbor to Theramore Isle.

## 1.1.2

### Fixed
- Opening the character window and others from the gear menu no longer errors on health and mana numbers. The menu has a new look, with the rest under More...
- The button glows no longer try to read your buffs while the game hides them.

## 1.1.1

### Fixed
- The Restock panel has its dark background again.

## 1.1.0

### New
- Plays nicely with Polestar: an option to put our quest tracker (and the game's and Questie's) away so Polestar's guide window leads, a matching Boxer Glass skin for Polestar, and its quest item marks on our bags.
- Leatrix Plus windows are in glass.

### Fixed
- A game window you have not moved now opens clear of your health bar and buffs.
- The Restock panel draws over the bonus XP icon.

## 1.0.1

### Fixed
- The skill planner's Craft buttons now say what happened in a small box above the planner: what you are missing, or that the game did not start the craft.

## 1.0.0

### New
- Focus frame: a small frame for your focus, with its buffs and debuffs, in place of the game's.
- Action bars can be resized, from 60% to 160%: one bar at a time or all together. While moving the bars, the mouse wheel over a bar sizes it.
- Skill planner: a part you can make from what is in your bags has its own Craft button.

### Fixed
- The flight map now really wears the glass: its frame, title bar and close button.

## 0.0.26

### New
- Starter macros: a page of macros for your class. Add the ones you want, pick one up and drop it on a bar.
- Mages get a Mana gem macro (pick the gem; left click uses it, right click conjures it) and Sheep focus (left sheeps your target and focuses it, right resheeps the focus, Shift-click clears it).
- Sheep timer for mages: a small bar, a warning with a sound ten seconds before it ends, and a party message if it breaks early with the damage type and who had it targeted.
- The level-up card counts how many sheep broke that level.
- Button glows on our bars: gold for a proc, teal for your buff running out, orange for an old spell rank, red for a restock item running low.
- The flight map wears the glass.

### Fixed
- Run history, Keys & attunes and Search fill the whole page.
- BoxerUI no longer moves the game's Cooldown Manager. Move it in Edit Mode if it sits on your bars.

Fully restart the game after updating.

## 0.0.25

### New
- Restock panel beside vendors: your class reagents come first, - and + set how many to keep, and Buy now buys them. Later visits restock by themselves (hold Shift to skip).
- Dungeon window: time, gold, XP, deaths and each boss's portrait, ticked as it falls. Gold and XP are kept in Run history.
- The level-up card shows the money you spent that level next to the money you made.

Fully restart the game after updating.

## 0.0.24

### Fixed
- An action bar you scroll to another page now stays on that page after a reload or login. An empty page is not remembered, so a stray wheel notch cannot leave a bar blank. After updating, scroll each bar to your spells once.

## 0.0.23

### Fixed
- With combat text on, two unseen boxes, one on each side of the screen, no longer block your clicks.

## 0.0.22

### Fixed
- Feed the party holds back when the other person is offering you an item. If they add one after your food or water is in the window, yours goes back to your bags.

## 0.0.21

### New
- The fold-out button for forms, auras and teleports can be dragged. It starts locked: right-click to unlock or lock it, Shift + right-click to put it back.
- BoxerUI's combat text now shows area spell hits on enemies you have not targeted.

### Fixed
- No more double combat text: the game's own numbers are off while BoxerUI's are on.
- The minimap ring no longer turns into a solid circle.
- Item tooltips and window skinning no longer try to read text the game keeps hidden.

### Still tracking
- We are tracking down the remaining taint errors, including one where the game's action buttons refuse to draw a cooldown. If you see one, leave a comment with what it says.

## 0.0.20

### New
- With the experience ring on round your portrait, the bottom experience bar is put away. A tick in the Pillbox settings ("Keep BoxerUI's bottom experience bar as well") brings it back.
- When that bar is put away, the action bars and the frames above them drop into its space.

### Fixed
- The bottom experience bar's tooltip now says the same things as the ring round the portrait: to go, bubbles, rested, finished quests to hand in and bonus XP.

## 0.0.19

### New
- Mages get a "Feed the party" button on the icon strip. Trading a group member fills in conjured water (mana users) or food (warriors and rogues), 1 to 6 stacks, and you press Trade. Right click or scroll on the button to change the number or turn it off.

### Fixed
- The fold-out beside the bars no longer repeats what the button already shows: the hearthstone, or your current form or aura. Clicking the button now takes the form it shows.

## 0.0.18

### New
- Mages get teleport buttons: hover the button beside the action bars for the hearthstone, travel items in your bags, and your teleports and portals.

### Fixed
- The "Use defaults" answer on the settings pop-up is recorded however the game reports the click.

## 0.0.17

### New
- The durability icon is always on the icon strip and shifts from green through yellow and orange to crimson as your gear wears.
- The info bar shows a green envelope with how many letters you have. The game only counts them at a mailbox, so away from one the number is what you left there or the new senders.

### Fixed
- The friends tooltip on the icon strip named your favourites instead of who is online.

## 0.0.16

### New
- `/way 45 60` puts a pin on the compass, and your typed pins show as a teal flag.
- The zone name and clock above the minimap are on a glass plate.

### Fixed
- The talent planner page has a close button in its top right corner.

## 0.0.15

### Fixed
- The talent planner, opened from your talent window, now fills that window with the ready-made builds beside it, instead of sitting in one corner of a black panel.

## 0.0.14

### New
- Talent planner: build any tree, export it as a short string, import a friend's. Open it from the tab on your talent window.
- Ready-made raid/dungeon and solo levelling builds by spec (from talentsforever.com, CC BY 4.0). "Put on my talents" spends your free points; you check them and press Apply.
- Movable game windows: drag a title bar, Ctrl+mouse wheel to resize, right-click to reset.
- Skill-Up Planner: a Craft button that stops at the step's skill, a workbench tab on the Professions window, and a line saying what you are missing.
- Glass buffs and debuffs at the top of the screen.

### Changed
- Skill-Up steps read "make X until skill N".
- Compass skins are picked from a list that shows each one.

### Fixed
- The game menu and other windows open in glass straight away.

## 0.0.13

### New
- Quest tracker: quests are grouped by zone, with the zone you are in always on top. Click a zone name to fold it.
- Quests ready to hand in have a green checkmark.
- The tracker header shows how many quests you have out of 40.

### Fixed
- The bag window now draws when you open it during a fight. Before, you could be left with just the game's backpack.
- An error in combat from the scrolling combat text.

## 0.0.12

Fully restart the game after updating (this version adds new files).

### New
- Quest tracker: BoxerUI's own, in place of Questie's and the game's. It waits tucked into the right edge and slides out when you hover it. Scroll the list, drag the header up or down, right-click the header to keep it out. Items your quests want used sit under the header: left or right click. With Questie installed it also says who to hand in to. Off until you tick it in Extras & timers.
- Quest prep: every dungeon's quests, what you have done, what you carry and what is still to pick up, with a level filter.
- Keys & attunements, Run history and a Search box for settings, bags, recipes, quests and items.
- Handy extras: repair and restock at merchants, decline duels, old spell rank check, buff reminder, and a sparkle on herbs, ore and quest things on the ground (the sparkle is on to start with).
- Info bar: add your addons to it (Bagtastic, Brag Book, Heyo, Deepster, Skillbench, and anything with a data broker feed).
- Click the dog on the icon strip for a menu, no slash commands needed.
- Right-click a spell on BoxerUI's bars to cast it on yourself.
- The window shows the version you run and tells you when a newer one has been seen.

### Changed
- A new window: picture tiles, a Back button, and cards with the game's own art on the pages.
- Every popup has the boxer glass look and opens in front of the other windows.
- The info bar has its own curved shape, slides away after 40 seconds without the mouse, and its menu closes by itself.

### Fixed
- Guild map: your own dot no longer shows on your minimap, and positions update every 4 seconds instead of 15.
- Moving your character now wakes the AFK screen.
## 0.0.11

### Fixed
- An action bar could log in blank. A bar remembered the page the mouse wheel last turned it to, so it kept coming back to an empty page. Bars now always log in on their own page. Your spells were never lost.

## 0.0.10

Fully restart the game after updating (this version adds new files).

### New
- Dog tags: 22 silly badges for things like falling to your death, jumping far too much, fishing, dancing and going home. One pops up with a woof when you earn it, the newest shows on your level-up card, and /boxer tags lists them all. Counted per character from now; levels and gold count what you already have.
- The welcome tour now covers the AFK screen, auto-accept invites and dog tags (/boxer welcome).

### Changed
- With OneForAll installed, BoxerUI's info bar takes the top of the screen: while ours is on, theirs is hidden. Its settings are not touched, and it comes back when ours is off.

## 0.0.9

Fully restart the game after updating (this version adds new files).

### New
- AFK screen: when you go away, the screen dims and a boxer curls up asleep with your name, how long you have been gone and how many whispers came in. Move or click to wake up. On to start with; /boxer afk shows it, /boxer afk off turns it off.
- Auto-accept group invites from friends (Battle.net too), from guildmates, or both. Each has its own tick and both are off to start with.

## 0.0.8

### Fixed
- The glass skin no longer trips over text the game hides from addons while lightening the words in your windows.
- Skillbench and the tooltips skip hidden names too.

## 0.0.7

Fully restart the game after updating (this version adds a new file).

### New
- Bringing your own toys? If you used our separate addons before, BoxerUI asks whether to fetch your old settings or start with its own. Ask again any time with /boxer import.
- Turn BoxerUI off (the button in its window, or /boxer off) and pick which of your addons come back.
- Heyo: an Invite button at the top of a chat brings that person into your group.

### Fixed
- The quest tracker stays in its panel when the minimap is resized.
- An error from the "Bags full? Toss this" window, and missing item names and prices in the built-in helpers.

## 0.0.6

### New
- Level-up card: a different heading and saying from the dog for every level from 2 to 60, dog biscuits, and a soft boxer woof.
- The card lists the dungeons you cleared, with an icon on every line.
- A bar showing how far you are from 60, and a mount fund bar: about 100g up to level 40, about 1000g from 41.
- Levels 40 and 60 get bigger cards. 60 has a crown, biscuits raining down the screen and fireworks. Preview them with /boxer levelcard 40 or 60.

### Changed
- The welcome tour has the dog on it, and the panels stay visible until it closes.
- The level-up card stays about eight seconds, then fades away.
- If the guild map keeps hitting an error, it now switches itself off and tells you.
- Restart the game after updating.

## 0.0.5

### New
- The level-up card got a boxer: the dog's face on top, paw prints, a word of praise and a burst of confetti.
- See your pack on the map: guild members show as class-coloured dots with a green ring on the world map and minimap. Off until you tick it in the TrueNorth options; guild only, and it works with OpenMap both ways.
- Restart the game after updating.

### Changed
- The level-up card now shows by itself when you level.

## 0.0.4

### Changed
- Quest, creature and item data updated from QuestieDB 1.1.16.

## 0.0.3

### New
- Combat text has a Blizzard style, on by default: numbers rise off the enemy's nameplate, one per hit, with big crits marked with a !.

### Fixed
- Errors about blocked action and stance bars in combat, and about casting from the spellbook.
- The sections on BoxerUI's page in the game's Options no longer step off the right side of the window.

## 0.0.2

### Fixed
- The compass no longer shows a skull where nothing needs killing: a quest item to use shows that item's picture, and a friendly person to talk to shows a speech bubble.

## 0.0.1

First release.

- Glass panels along the bottom: the chat window sits inside the left one, the damage meter in the right one, and the Questie quest tracker hangs under the minimap. Panels fade when nothing is happening and wake with the mouse, a whisper or combat.
- A welcome tour the first time you run it, pointing at each part of your screen. /boxer welcome shows it again.
- Fifteen of our addons are built in. Tick one in the BoxerUI window and /reload. Each has a tab of options with what it does written at the top, and hovering over any tick box says what it does and whether it is on. In the game's Options, AddOns list there is one BoxerUI entry with a page for each part.
- A strip of icons along the top of the right panel: Heyo, BoxerUI's settings, friends online, your hearthstone (a green tick when ready, the time left when not), your bags and the game menu. A durability warning joins them when your gear drops under 50%. Drag them into any order.
- The damage meter fills the right panel, with its own tabs above it: Damage, Healing, Total, /sec, Fight, All and Reset. Right-click Damage or Healing for damage taken, interrupts, dispels and deaths. Live bars while you fight.
- Chat: a channel button in the input box (Say, Party, Raid, Guild and so on) that remembers where you last spoke, except Yell. Click the Guild or Party tab and it speaks there, any other tab goes back to Say. Scrolling never skips lines.
- Player frame: a bigger name, an experience ring with twenty marks, rested XP behind it, and a green +XP with the time left while you have Bonus XP. Hover the ring or the bar for the details, including what your finished quests would give. Buffs sit above the frame with debuffs stacked above them, clear of your action bars.
- Our own action bars, using your spells and your key bindings, with stance and form buttons that stay put in combat. Quick keybind mode: /boxer keys.
- The buttons on the minimap (tracking, calendar, the sun, group finder and the rest) can be dragged round its rim and stay where you drop them.
- More to tick when you want it: a cooldown line, floating combat text, an info bar, a boat and zeppelin timer, and slim nameplates (experimental).
- Sell junk on by default, and an experience bar between the panels.
- Windows get the glass look, including solid readable tabs on the auction house, bank and mail.
- Settings can be kept per character. Your old settings were copied the first time BoxerUI ran: /boxer restore puts them back.
