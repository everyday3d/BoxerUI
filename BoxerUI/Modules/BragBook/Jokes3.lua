-- Made from BragBook\Jokes3.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Brag Book: the dungeon and raid numbers, twenty jokes each. Same rules as Jokes2.lua's coin list:
-- the first line is the usual way to say it, one line is one joke, %s is the number (or the name), {s} and {es} drop when there is one.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local C = ns.jokes.coin

C.raids = [[
%s raid{s} entered. Brought snacks, forgot the flask.
%s raid{s}. Still has no idea what the main tank's name is.
%s raid{s} joined. Sat quietly at the back, as is tradition.
%s raid{s} entered. Loot council meets on the third Tuesday.
%s raid{s}. The summoning stone had a queue.
%s raid{s}. Read the guide once, in 2019.
%s raid{s} entered. Died to the trash, mostly.
%s raid{s}. Ready check: yes, definitely, absolutely not.
%s raid{s} attended. Mostly in spirit form.
%s raid{s}. Brought a pet. The pet wiped us.
%s raid{s}. The raid leader has stopped asking.
%s raid{s} entered. Found the exit faster each time.
%s raid{s}. Always one more pull, never one more hour.
%s raid{s}. Standing in the fire builds character.
%s raid{s} joined. The loot was gone before the corpse cooled.
%s raid{s}. Most of them started on time. One did.
%s raid{s}. Learned where the bosses live. Not how to beat them.
%s raid{s} entered. The repair bill arrived before the loot.
%s raid{s}. Made friends with a warlock. Briefly.
%s raid{s}. A true veteran of the waiting room.]]

C.dungeonBosses = [[
%s dungeon boss{es} downed. Mostly by someone else.
%s dungeon boss{es} defeated. The tank pulled early, as planned.
%s dungeon boss{es}. Looted nothing but disappointment.
%s dungeon boss{es} down. The healer nearly kept up.
%s dungeon boss{es} felled. Took the credit, left the repair bill.
%s dungeon boss{es}. Each one had a mother, probably.
%s dungeon boss{es} slain. Greeted with a long speech first.
%s dungeon boss{es} dispatched. Never stood in the bad stuff. Okay, once.
%s dungeon boss{es} down. The hunter's pet did most of it.
%s dungeon boss{es}. Hid behind a pillar for several.
%s dungeon boss{es} defeated. The drops were all for cloth.
%s dungeon boss{es}. Interrupted a few monologues, too.
%s dungeon boss{es} downed. Could do it again. Will do it again.
%s dungeon boss{es}. The mage conjured lunch halfway through.
%s dungeon boss{es} defeated. Looks very smug about it.
%s dungeon boss{es} down. Please hold your applause until the loot.
%s dungeon boss{es}. Great at sharing the blame.
%s dungeon boss{es} felled. All of them undead, all of them sorry.
%s dungeon boss{es}. The room looked much bigger when empty.
%s dungeon boss{es} downed. Every one of them was somebody's final exam.]]

C.raidBosses = [[
%s raid boss{es} downed. The guild chat went wild. Briefly.
%s raid boss{es} defeated. Loot was shared. Friendships weren't.
%s raid boss{es}. It took a whole evening and most of the mana.
%s raid boss{es} felled. Somebody screamed in voice chat.
%s raid boss{es} downed. Top of the damage meter: not me, but close.
%s raid boss{es}. Stood in the right place twice.
%s raid boss{es} slain. Most of the raid was alive for it.
%s raid boss{es} defeated. The healers took a long nap after.
%s raid boss{es}. Each one took more tries than anyone admits.
%s raid boss{es} down. Screenshot taken, guild notified.
%s raid boss{es} felled. The raid leader finally exhaled.
%s raid boss{es} downed. Even the offtank felt useful.
%s raid boss{es}. Looted a helm that nobody could use.
%s raid boss{es} defeated. Wiped less than last time.
%s raid boss{es} down. The achievement popped. Nobody noticed.
%s raid boss{es}. Dodged the big swing nearly every time.
%s raid boss{es} slain. The poor thing never stood a chance. We did.
%s raid boss{es} downed. Buffs were still on for once.
%s raid boss{es}. Scale of the loot: tiny. Scale of the joy: huge.
%s raid boss{es} felled. The trash before it was the harder fight.]]

C.dungeonWipes = [[
%s dungeon wipe{s}. Blamed the healer. Then the tank. Then lag.
%s dungeon wipe{s}. The graveyard is not a good place to chat.
%s dungeon wipe{s}. Pulled two packs. Meant to pull one.
%s dungeon wipe{s}. Everyone ran back. Everyone ran back again.
%s dungeon wipe{s}. 'Skip it' was said too late.
%s dungeon wipe{s}. The mage blinked into more trouble.
%s dungeon wipe{s}. Free repairs were not included.
%s dungeon wipe{s}. Somebody stood in everything.
%s dungeon wipe{s}. The healer had gone for a snack.
%s dungeon wipe{s}. The tank was still reading the quest text.
%s dungeon wipe{s}. Pull timer: ignored.
%s dungeon wipe{s}. The hunter's pet was in charge.
%s dungeon wipe{s}. 'Easy boss', they said.
%s dungeon wipe{s}. The party chat got quiet and then loud.
%s dungeon wipe{s}. A stirring display of everyone dying at once.
%s dungeon wipe{s}. Strategy: forgotten, then invented, then abandoned.
%s dungeon wipe{s}. The corpse run was a team-building exercise.
%s dungeon wipe{s}. Ran past the boss just to say hello.
%s dungeon wipe{s}. Somebody blamed the wiki.
%s dungeon wipe{s}. Died with honour, died with dignity, died a lot.]]

C.raidWipes = [[
%s raid wipe{s}. The raid leader has opened a new bottle.
%s raid wipe{s}. Thirty seconds of silence, then a sigh.
%s raid wipe{s}. 'One more try' is a lifestyle.
%s raid wipe{s}. The repair bill could fund a small kingdom.
%s raid wipe{s}. We found a new way to die. Again.
%s raid wipe{s}. 'That was the practice run', said the guild.
%s raid wipe{s}. Wiped on a mechanic that was explained. Twice.
%s raid wipe{s}. Spirit healer is on first-name terms with everyone.
%s raid wipe{s}. The loot table remained a rumour.
%s raid wipe{s}. Dozens of people died to one swirl.
%s raid wipe{s}. 'We almost had it' was said every time.
%s raid wipe{s}. The healers blamed the tanks. The tanks blamed the stars.
%s raid wipe{s}. Bring back the flasks, please.
%s raid wipe{s}. The ready check was a bluff.
%s raid wipe{s}. Everyone's life flashed before their eyes. Boring.
%s raid wipe{s}. Spent a lot of time looking at a green ghost.
%s raid wipe{s}. At least the raid was consistent.
%s raid wipe{s}. Died with weapons drawn and buffs expired.
%s raid wipe{s}. The boss has started to feel sorry for us.
%s raid wipe{s}. Progress is a lot of failing in a row.]]

C.inDeaths = [[
%s death{s} inside a dungeon or raid. The floor is very cold.
%s death{s} inside. Always the first to go.
%s death{s} inside. Started a graveyard collection.
%s death{s} while grouped. At least there were witnesses.
%s death{s} in dungeons and raids. Standing in the fire, again.
%s death{s} inside. The healer is not paid enough.
%s death{s} in instances. 'It was the lag.'
%s death{s} inside. The tank looked back, then shrugged.
%s death{s}. Pulled the next room with a crooked smile.
%s death{s} inside. The group has a pool on the next one.
%s death{s} in a group. Ghosts have fewer opinions.
%s death{s} inside. Died heroically. Died quickly.
%s death{s}. The chat wished me a peaceful afterlife.
%s death{s} inside. Resurrected, then promptly re-died.
%s death{s} in dungeons and raids. Tries hard, falls over often.
%s death{s} inside. Found every trap the hard way.
%s death{s} in instances. 'I thought it was friendly.'
%s death{s} inside. Spirit healer sends a Christmas card.
%s death{s}. The loot waited on the floor, then so did I.
%s death{s} inside. Heroes are remembered. This is a hobby.]]

C.cleanRuns = [[
%s dungeon{s} cleared without a wipe. Spotless. Suspiciously so.
%s clean run{s}. Nobody died. Nobody believed it.
%s dungeon{s} with no wipes. The healer is glowing.
%s flawless dungeon{s}. Take a screenshot, quick.
%s clean run{s}. The tank did not need a hug.
%s dungeon{s} with no wipes. Everybody did their homework.
%s run{s} without a wipe. Please tell the guild.
%s dungeon{s} cleared. The graveyard sat empty.
%s perfect-ish run{s}. We do not discuss the one death.
%s dungeon{s} without a wipe. The mage's water was enough.
%s clean run{s}. Pulled carefully, looted greedily.
%s dungeon{s} done in one go. Legends in the making.
%s smooth run{s}. The chat said gg at the end.
%s dungeon{s} cleared with no wipes. Take the rest of the day off.
%s run{s} where nothing went wrong. Frame it.
%s dungeon{s}. Stayed alive, stayed polite.
%s clean sweep{s}. The repair bill was a rounding error.
%s dungeon{s} done properly. Grand achievement. Small loot.
%s run{s} with a perfect record. Until the next one.
%s dungeon{s} cleared. Somebody forgot to die. Well done.]]

C.inTime = [[
%s inside dungeons and raids. The sun is a rumour.
%s spent inside. The bags are heavy, the eyes are tired.
%s in dungeons and raids. Home is where the instance is.
%s inside. Could have taken up knitting.
%s in instances. One more pull, honestly.
%s inside. The tavern thought we had moved.
%s in dungeons and raids. Sunlight is mostly decorative.
%s inside. The corpse run counts as sightseeing.
%s in instances. Time well spent, loot well missed.
%s spent in dungeons and raids. Worth every minute. Probably.
%s inside. Went in for ten minutes.
%s in instances. The torches have started to recognise me.
%s inside. The raid leader has seen things.
%s in dungeons and raids. Most of it waiting for the healer.
%s inside. The mailbox misses me.
%s in instances. Learned the way, not the plan.
%s spent in the dark. Mostly looking for the exit.
%s inside. The wipe-and-run cardio is real.
%s in dungeons and raids. And what a view it is.
%s inside. Rest is for the weak. Resting is also nice.]]

C.longRun = [[
Longest stay inside: %s. Did anyone remember to leave?
Longest stay inside: %s. The group needs a vacation.
Longest stay inside: %s. A real endurance run.
Longest stay inside: %s. The dungeon felt homely.
Longest stay inside: %s. Snacks were involved.
Longest stay inside: %s. The tank won't say a word about it.
Longest stay inside: %s. Weeping in the corner for some of it.
Longest stay inside: %s. That was a Tuesday.
Longest stay inside: %s. We should have gone home sooner.
Longest stay inside: %s. A marathon with swords.
Longest stay inside: %s. The healer's tea went cold.
Longest stay inside: %s. We found every shortcut, then forgot them.
Longest stay inside: %s. The doors were practically our own.
Longest stay inside: %s. The floor knew us by name.
Longest stay inside: %s. Hope somebody fed the cat.
Longest stay inside: %s. One more boss, they said.
Longest stay inside: %s. A bathroom break was voted down.
Longest stay inside: %s. Even the trash packs got bored.
Longest stay inside: %s. A record held proudly, if tiredly.
Longest stay inside: %s. Nobody is allowed to say 'quick one'.]]

C.longFight = [[
Longest boss fight: %s. The boss had a lot to say.
Longest boss fight: %s. Everyone was out of mana by the end.
Longest boss fight: %s. The healers earned their potions.
Longest boss fight: %s. An epic that dragged on.
Longest boss fight: %s. Somebody checked their phone twice.
Longest boss fight: %s. The tank stopped counting.
Longest boss fight: %s. A very long and very slow victory.
Longest boss fight: %s. The enrage timer was a suggestion.
Longest boss fight: %s. A real test of patience.
Longest boss fight: %s. The poor thing had many lives.
Longest boss fight: %s. A true war of attrition.
Longest boss fight: %s. Wore out two flasks and a warlock.
Longest boss fight: %s. The chat needed a snack break.
Longest boss fight: %s. Sat through every phase, twice.
Longest boss fight: %s. The mechanics were the hard part.
Longest boss fight: %s. Everybody forgot the original plan.
Longest boss fight: %s. Time flies when you're dying.
Longest boss fight: %s. Not a fight, a relationship.
Longest boss fight: %s. The loot better be good.
Longest boss fight: %s. They fought for it. We fought longer.]]

C.fastKill = [[
Fastest boss kill: %s. It barely had time to monologue.
Fastest boss kill: %s. Blink and the boss was gone.
Fastest boss kill: %s. The tank did not even sit down.
Fastest boss kill: %s. The loot hardly landed.
Fastest boss kill: %s. A speedrun in a very cheap hat.
Fastest boss kill: %s. The healer did not get to heal.
Fastest boss kill: %s. The boss was still saying hello.
Fastest boss kill: %s. Everyone was over-geared, nobody was sorry.
Fastest boss kill: %s. A minor inconvenience for the boss.
Fastest boss kill: %s. Like lightning, but with more cursing.
Fastest boss kill: %s. The boss filed a complaint.
Fastest boss kill: %s. Do not tell the others it was this easy.
Fastest boss kill: %s. The record is lovingly screenshotted.
Fastest boss kill: %s. Done before the chat finished typing.
Fastest boss kill: %s. A world record, in the right mood.
Fastest boss kill: %s. We were just practising, honest.
Fastest boss kill: %s. The room is still catching up.
Fastest boss kill: %s. A kill so fast the corpse was confused.
Fastest boss kill: %s. The boss never saw it coming.
Fastest boss kill: %s. Not even a wipe in the way.]]

C.favDungeon = [[
Favourite dungeon: %s. A regular, with a loyalty card.
Favourite dungeon: %s. The innkeeper knows where to find us.
Favourite dungeon: %s. Practically a second home.
Favourite dungeon: %s. The mobs know the way to us.
Favourite dungeon: %s. Every corridor has a memory.
Favourite dungeon: %s. The loot is mostly sentimental.
Favourite dungeon: %s. The entrance has a welcome mat.
Favourite dungeon: %s. Knows the shortcut. Does not tell.
Favourite dungeon: %s. Been through here more often than the mail.
Favourite dungeon: %s. Could walk it blindfolded. Has.
Favourite dungeon: %s. Still hoping for that one drop.
Favourite dungeon: %s. Never gets old, never stops dying.
Favourite dungeon: %s. The bosses ask about the kids.
Favourite dungeon: %s. Home is where the instance portal is.
Favourite dungeon: %s. The torches are lit for us.
Favourite dungeon: %s. Some of us have a favourite pillar.
Favourite dungeon: %s. Doing it just one more time.
Favourite dungeon: %s. A beloved place of mild suffering.
Favourite dungeon: %s. The loot table has a restraining order.
Favourite dungeon: %s. The bosses send holiday cards.]]

C.nemesis = [[
Nemesis boss: %s. We should talk.
Nemesis boss: %s. Has our number, and our corpses.
Nemesis boss: %s. We keep losing, it keeps winning.
Nemesis boss: %s. An old rivalry, mostly one-sided.
Nemesis boss: %s. Has taken more than enough of our repair money.
Nemesis boss: %s. We will have the last laugh. Someday.
Nemesis boss: %s. Please do not stand in that.
Nemesis boss: %s. The guild chat will not stop discussing it.
Nemesis boss: %s. Beaten us in a way that was personal.
Nemesis boss: %s. We know all its moves. We die to them anyway.
Nemesis boss: %s. The graveyard knows us by this one.
Nemesis boss: %s. Gave us a lot of character. And ghosts.
Nemesis boss: %s. Not giving up. Not giving the loot either.
Nemesis boss: %s. We shall return. With flasks.
Nemesis boss: %s. This is not over. It is, however, repairing.
Nemesis boss: %s. The ghost of every wipe stands there.
Nemesis boss: %s. Respect. Also, revenge.
Nemesis boss: %s. Whispers are spreading about its prowess.
Nemesis boss: %s. We came, we saw, we kept dying.
Nemesis boss: %s. A tough guy, and not even a great hat.]]

C.bossesMet = [[
%s different boss{es} downed. Collecting them like trading cards.
%s different boss{es} beaten. Each one has been introduced to the floor.
%s boss{es}, all different. Variety is the spice of death.
%s different boss{es} felled. The bestiary is filling up nicely.
%s boss{es} downed, no repeats counted. Fussy, but fair.
%s unique boss{es} beaten. The trophy wall needs a bigger room.
%s different boss{es}. Has met them all, briefly.
%s boss{es} on the list. Each one had a speech prepared.
%s different boss{es} defeated. Autographs are available on request.
%s boss{es} down. Not all were pleasant introductions.
%s unique boss{es} slain. Their mothers have been notified.
%s different boss{es}. The tank still can't pronounce half of them.
%s boss{es} checked off the list. The list keeps growing.
%s different boss{es} beaten. A career in pest control beckons.
%s unique boss{es} downed. Most of them dropped a grey.
%s different boss{es}. The loot tables are weeping.
%s boss{es} beaten once and bragged about forever.
%s different boss{es} down. The dungeon directory is impressed.
%s unique boss{es}. Each one a small, noisy victory.
%s different boss{es} felled. The graveyard keeps a separate book.]]

C.cleared = [[
%s dungeon{s} beaten end to end. Every boss, none spared.
%s dungeon{s} cleared completely. The last boss did not see it coming.
%s dungeon{s} finished properly. Not a boss left standing.
%s full clear{s}. The rooms are very quiet now.
%s dungeon{s} wiped off the map. Every single boss.
%s dungeon{s} beaten start to finish. Took the long way, as always.
%s complete dungeon{s}. Left no skeleton unturned.
%s dungeon{s} cleared out. The landlord is delighted.
%s full run{s}, every boss down. A very thorough tourist.
%s dungeon{s} fully done. Even the hidden ones.
%s dungeon{s} cleaned out. Mop and bucket sold separately.
%s dungeon{s} beaten in full. A completionist in the wild.
%s dungeon{s} with every boss dead. Ticks that box.
%s dungeon{s} finished. The bosses are filing a joint complaint.
%s total clear{s}. The mobs have started respawning out of spite.
%s dungeon{s} done properly, down to the last boss.
%s dungeon{s} cleared from top to bottom. The chests are empty.
%s dungeon{s} beaten. Every corridor visited, every corpse looted.
%s full clear{s}. The achievement is mostly pride.
%s dungeon{s} polished off. Nothing left but the echo.]]

C.nextUp = [[
Closest to beating: %s. So near, and yet so many bosses.
Next dungeon to finish: %s. Almost there, probably.
Closest to a full clear: %s. Just one more pull.
Nearly done with %s. The final boss is getting nervous.
Halfway to glory in %s. Maybe more than halfway.
%s is next on the list. The bosses have noticed.
Closest to finishing: %s. The tank has already booked the day off.
%s is almost beaten. A few stubborn bosses remain.
Next to be conquered: %s. Pack a lunch.
Working on %s. The checklist is nearly full.
Nearly through %s. Do not stop now.
%s is the next full clear. Bring snacks and patience.
So close in %s. The last boss is in a mood.
Closest to a full clear: %s. A few more corpses to go.
%s is next. Everything but the hard bits is done.
Almost finished with %s. The finish line is just past the boss.
%s is nearly done. The dungeon is bracing itself.
Next full clear: %s. It knows what's coming.
%s is almost complete. Somebody pass the flasks.
Closest to complete: %s. One or two stragglers left.]]

C.bisLooted = [[
%s best in slot item{s} looted. The luck is suspicious.
%s item{s} on the best in slot list. Somebody called it.
%s best in slot drop{s}. The guild needs a word.
%s item{s} straight from the top of the list. Smug but justified.
%s best in slot piece{s} found. Everyone else rolled a 3.
%s item{s} the guides would approve of. The rest is a bonus.
%s best in slot drop{s}. The loot gods owe somebody.
%s item{s} that every guide agrees on. Equipped on the spot.
%s best in slot item{s}. Checked three times, to be sure.
%s item{s} worth getting out of bed for.
%s best in slot find{s}. The vendor was not offered these.
%s top-tier item{s} looted. The gear score blushes.
%s best in slot drop{s}. Never let the raid know.
%s item{s} that made the list. Did not even have to ask.
%s best in slot piece{s}. A rare day, repeated.
%s item{s} on the wish list, actually received. Wow.
%s best in slot item{s}. The rest of the bag is jealous.
%s drop{s} from the top of the list. Perfect timing.
%s best in slot item{s}. Time for a quiet victory dance.
%s item{s} that were meant to be. Equipped, admired, kept.]]
