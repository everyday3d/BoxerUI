-- Made from BragBook\Jokes.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Brag Book: more ways to announce every number, so each one has twelve.
-- One line is one joke. %s is the number; {s} and {es} are dropped when there is only one.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local J = {}
ns.jokes = J

J.kills = [[
%s killing blow{s}. Practising the victory pose.
%s killing blow{s}. The tank is still sulking about it.
%s final hit{s}. Calls that carrying the group.
%s killing blow{s}. Kill stealing is an art form.
%s foe{s} defeated. Most were already tired.
%s killing blow{s}. Please hold your applause.
%s enemies sent home early. Count: %s.
%s killing blow{s}. The loot was still terrible.
%s knockout{s}. No licence for any of this.]]

J.critters = [[
%s critter{s}. The druid is not speaking to us.
%s critter{s}. A menace to anything under a foot tall.
%s tiny victim{s}. Rabbits tell stories about this.
%s critter{s} bested. Barely broke a sweat.
%s critter{s}. The frogs have formed a militia.
%s critter{s} squashed. Some of it was on purpose.
%s critter{s}. No experience gained, no lessons learned.
%s small animal{s}. Very brave. Much heroic.
%s critter{s}. The forest has gone quiet.]]

J.deaths = [[
%s death{s}. The Spirit Healer has stopped acting surprised.
%s death{s}. Practice makes perfect.
%s time{s} dead. Each one was the healer's fault.
%s death{s}. Running back keeps one fit.
%s death{s}. Knows every graveyard by smell.
%s death{s}. Lag. All of them. Every single one.
%s death{s}. A committed corpse.
%s trip{s} to the graveyard. Season ticket holder.
%s death{s}. Has a favourite patch of floor.]]

J.life = [[
Survived %s in a row. Call the newspapers.
Personal best for not dying: %s.
%s without a single death. Suspicious.
Lasted %s once. Still talks about it.
%s alive. Spent most of it standing very still.
A whole %s without meeting the floor.
%s of uninterrupted breathing. Elite.
Stayed upright %s. Legs were as shocked as anyone.
Record lifespan: %s. Butterflies are impressed.]]

J.bestDamage = [[
%s damage in one fight. Told the whole server.
%s damage in one fight. Screenshot or it happened anyway.
%s in a single fight. The boar had a family.
%s damage in one go. Frankly unnecessary.
%s damage in one fight. Trees fell over.
Biggest fight: %s damage. Everyone else was just watching.
%s damage in one fight. The healer took the credit.
%s damage in one scrap. Somebody call the guards.
%s damage in a fight. Still did not pull it off the tank.]]

J.bestDps = [[
%s damage a second. Math checks out. Do not check it.
%s a second, for one glorious second.
%s damage per second. The meter needed a lie down.
%s damage a second. Aggro was had.
Peak speed: %s damage a second. Slow down.
%s damage a second. All cooldowns, no plan.
%s a second. Has mentioned it twice today already.
%s damage a second. The tank is filing a report.
%s damage a second. Then died instantly.]]

J.bestHealing = [[
%s healed in one fight. Carried the lot of them.
%s healed in one fight, while being yelled at.
%s healing in a single fight. Mana? Gone.
%s healed in one go. The rogue stood in everything.
%s healed in one fight. Deserves a raise and a nap.
%s healed in one fight. Half of it was overheal.
%s healed in one scrap. Saints are taking notes.
%s healed in one fight. Not one whisper of thanks.
%s healing in one fight. Fingers still smoking.]]

J.damage = [[
%s damage all told. Anger management is booked.
%s damage dealt. None of it was personal. Some was.
%s damage. The training dummy wants a transfer.
%s damage so far. Just getting warmed up.
%s damage dealt. Hits things, asks questions never.
%s damage. A walking health and safety issue.
%s damage. Entire ecosystems have been rearranged.
%s damage dealt, mostly to the wrong target.
%s damage. Peace was never an option.]]

J.healing = [[
%s healed. Stop. Standing. In. It.
%s healing done. A saint with a short temper.
%s healed. Keeps a list of who did not say thanks.
%s healed. The group would be floor without it.
%s health handed out for free. Generous.
%s healed. Some of them even deserved it.
%s healing. Professional babysitter.
%s healed. Has seen things. Mostly health bars.
%s healed. Sends invoices now.]]

J.interrupts = [[
%s interrupt{s}. Nobody finishes a sentence here.
%s cast{s} cancelled. Refunds are not offered.
%s spell{s} stopped. Very smug about it.
%s cast{s} cut off. The boss is deeply offended.
%s interrupt{s}. Shush, said with a weapon.
%s cast{s} silenced. Library rules apply.
%s interrupt{s}. Actually pressed the button. Rare.
%s cast{s} ruined. Some poor caster practised for weeks.
%s interrupt{s}. Manners were not included.]]

J.foot = [[
%s on foot. Mounts are apparently a rumour.
%s walked and run. Calves of pure steel.
%s on foot. Still lost.
%s travelled the hard way. Character building.
%s on foot. Could have been a very good postman.
%s of jogging, in full armour, unprompted.
%s on foot. The road would like some space.
%s walked. Stopped for every shiny thing.
%s on foot. New boots are overdue.]]

J.ridden = [[
%s ridden. The saddle has moulded permanently.
%s on a mount. Legs are now decorative.
%s ridden. Dismounted only to fall off things.
%s in the saddle. The mount wants hazard pay.
%s ridden, straight past everyone who needed help.
%s on mount. Took the scenic route by accident.
%s ridden. Parked it on the quest giver.
%s of riding. The hay bill is frightening.
%s ridden. Yee and also haw.]]

J.swum = [[
%s swum. Part fish now.
%s of swimming. Fingers like raisins.
%s swum in full armour. Physics is a suggestion.
%s paddled. The naga waved.
%s swum. Refuses to use the bridge.
%s in the water. Smells of low tide.
%s swum. Olympic standard doggy paddle.
%s of swimming. Still has not found the island.
%s swum. The fish have asked for some privacy.]]

J.flights = [[
%s flight{s}. Gryphons know the name, and dread it.
%s flight{s}. Has never looked down calmly.
%s flight{s} booked. Always forgets the window seat.
%s flight{s}. Still waiting for the drinks trolley.
%s flight{s}. Hair permanently windswept.
%s flight{s}. Gets off at the wrong stop for fun.
%s bird ride{s}. Frequent flyer status denied.
%s flight{s}. Waved at strangers below every time.
%s flight{s}. One day the bird will say no.]]

J.airtime = [[
%s in the air. Forgot what grass looks like.
%s airborne. Read three books up there.
%s of flight time. Ears still popping.
%s spent flying, pretending to steer.
%s in the sky, doing absolutely nothing. Bliss.
%s airborne. The snacks ran out early.
%s of flying. Qualified to annoy pigeons.
%s aloft. Made lots of tea, spilled all of it.
%s in the air. Head literally in the clouds.]]

J.jumps = [[
%s jump{s}. Scientists can offer no explanation.
%s jump{s}. It helps one think.
%s hop{s}. Definitely part rabbit.
%s jump{s}. The floor is lava, apparently.
%s jump{s}. None of them made travel faster.
%s jump{s}. Space bar has asked for mercy.
%s jump{s}. Mostly in front of important people.
%s leap{s} of no particular faith.
%s jump{s}. Cardio counts.]]

J.hearths = [[
%s hearth{s}. Left the oven on.
%s hearthstone trip{s}. The innkeeper has stopped waving.
%s time{s} home by stone. Commitment issues.
%s hearth{s}. Vanished mid conversation, mostly.
%s trip{s} home. Laundry, probably.
%s hearth{s}. That rock has earned a pension.
%s dramatic exit{s}, each with a ten second wait.
%s hearth{s}. Runs from all responsibility.
%s hearth{s}. There is no place like the inn.]]

J.earned = [[
%s earned. Please stop asking for a loan.
%s earned. Rolling in it. It is mostly copper.
%s earned. A humble tycoon.
%s made. The tax collector has questions.
%s earned. Every coin was licked for luck.
%s earned. Wallet now has its own bag slot.
%s earned. Hard work and many wolf livers.
%s earned. Still sleeps on the floor.
%s earned. Money cannot buy skill, sadly.]]

J.spent = [[
%s spent. Financial advisers weep.
%s blown. Mostly on arrows and regret.
%s gone. The auction house sends its love.
%s spent. It was on sale. It was not.
%s spent. Cannot recall on what.
%s down the drain, with real style.
%s spent. Somebody owns forty cheeses now.
%s handed to strangers for shiny things.
%s spent. Budgeting is for other people.]]

J.richest = [[
Richest ever: %s. Wore a monocle that day.
Once had %s. Lost it by the afternoon.
Record bank balance: %s. Framed the screenshot.
%s at the peak. Suddenly had many friends.
Held %s at once. Fingers still tingle.
Top wealth: %s. Acted unbearable about it.
%s in the purse, once, for a whole minute.
Once worth %s. Do not ask what happened.
High score in coins: %s. Envy away.]]

J.bestPay = [[
Best payday: %s. Danced on a mailbox.
%s in a single go. Had to sit down.
Biggest windfall: %s. Told no one. Told everyone.
%s all at once. Probably sold the wrong thing.
Top payday: %s. Gone by sunset.
One glorious %s. Never to be repeated.
%s in one hit. The buyer may regret it.
Record sale day: %s. Champagne, meaning water.
%s at once. Briefly considered retiring.]]

J.rares = [[
%s blue{s}. Feeling rather special.
%s blue item{s}. None were for this class.
%s blue{s}. Matching is not a priority.
%s rare find{s}. Acted casual, failed.
%s blue{s}. The bags are very smug.
%s blue{s} looted. Linked every one in chat.
%s blue{s}. Outfit looks like a jumble sale.
%s blue{s}. Luck, or bribery. Who can say.
%s blue{s} scooped before anyone blinked.]]

J.epics = [[
%s purple{s}. Too good for this group now.
%s epic{s}. Inspects itself hourly.
%s purple{s}. Please form a queue to inspect.
%s purple{s}. The ego has its own health bar.
%s epic{s} looted. Cried a little.
%s purple{s}. Still dies to murlocs.
%s epic{s}. Peasants may look, not touch.
%s purple{s}. Glows in all the right places.
%s epic{s}. Mentioned it at dinner.]]

J.quests = [[
%s quest{s}. Will fetch anything for a few copper.
%s quest{s}. Clicked Accept, asked nothing.
%s quest{s}. Professional do-gooder, paid badly.
%s quest{s}. Ten boar tongues at a time.
%s quest{s} finished. The town still has problems.
%s quest{s}. Cannot walk past a yellow mark.
%s quest{s}. Has never once said no.
%s quest{s}. Lore knowledge remains zero.
%s quest{s} handed in. Somebody give this hero a chair.]]

J.fish = [[
%s catch{es}. Patience of a statue.
%s catch{es}. The pond is nearly empty.
%s catch{es}. Excitement levels dangerously low.
%s catch{es}. Smells magnificent.
%s catch{es}. The one that got away was bigger.
%s catch{es}. Fish everywhere. Send recipes.
%s catch{es}. Has started talking to the bobber.
%s catch{es}. The bags are flapping.
%s catch{es}. A thrilling life on the edge of a dock.]]

J.levels = [[
%s level{s}. Sunlight remains a mystery.
%s level{s} gained. Ding, and also dong.
%s level{s}. Said gz to oneself.
%s level{s}. Taller, in spirit.
%s level{s}. Still cannot find the trainer.
%s level{s}. Wisdom sold separately.
%s level{s}. The bar filled, the laundry did not.
%s ding{s}. Each celebrated with a dance.
%s level{s}. Somehow none in common sense.]]

J.played = [[
%s played. That is not a number to show family.
%s played. Time well spent. Do not argue.
%s played. The plants did not make it.
%s in Azeroth. Has dual citizenship now.
%s played. Dinner is cold.
%s played. Could have learned the violin.
%s played. No regrets, only snacks.
%s logged in. The sun sends a missing poster.
%s played. Just one more level.]]

J.perfect = [[
Perfect 100s: %s. Sadly never on the good stuff.
Rolled 100 this often: %s. Witchcraft.
Natural 100s: %s. Loaded dice, obviously.
Count of 100s rolled: %s. Bow down.
Flawless rolls: %s. The group is muttering.
100s on the dice: %s. Buy a lottery ticket.
Times the dice said 100: %s. Favouritism.
Perfect rolls so far: %s. Smug level critical.
%s perfect score{s}. Judges are in tears.]]

J.falls = [[
%s fall{s}. The ground came up very fast.
%s fall{s}. Ten out of ten landing, zero survivors.
%s plunge{s}. Parachutes not sold here.
%s fall{s}. Looked smaller from the top.
%s fall{s}. Gravity sends regards.
%s fall{s}. Each one announced with a small yell.
%s fall{s}. Never once looked before leaping.
%s flying lesson{s}, all failed.
%s fall{s}. A pancake with ambition.]]

J.ones = [[
%s roll{s} of 1. Cursed, medically.
%s time{s} rolling a 1. Impressive in its own way.
%s roll{s} of 1. The dice hold a grudge.
%s roll{s} of 1. Never gamble. Please.
%s roll{s} of 1. Worst possible, every possible time.
%s sad little 1{s}. A moment of silence.
%s roll{s} of 1. The loot went elsewhere.
%s roll{s} of 1. Luck has filed for divorce.
%s roll{s} of 1. Consistency is a virtue.]]

J.drowned = [[
%s drowning{s}. Not a fish. Confirmed.
%s drowning{s}. Gills never arrived.
%s soggy death{s}. Should stick to puddles.
%s drowning{s}. The breath bar is not decoration.
%s drowning{s}. One more clam, they said.
%s drowning{s}. Armbands recommended.
%s drowning{s}. The fish tried to warn us.
%s drowning{s}. Sank with great dignity.
%s drowning{s}. Stubbornly breathes water anyway.]]

J.deathZone = [[
%s is where the dying happens.
Favourite graveyard: the one in %s.
%s has claimed this hero again and again.
Do not follow to %s. It ends badly.
%s: lovely place, lethal every time.
Keeps going back to die in %s. Romantic.
The floor in %s is very familiar.
Nemesis: not a person, just %s.
%s should really charge rent for the corpse.]]

J.afk = [[
%s AFK. Cat on the keyboard.
%s away. Kettle situation.
%s AFK. The group waited, then did not.
%s staring into space, officially.
%s AFK. Returned to many confused whispers.
%s idle. A very handsome statue.
%s AFK. 'brb' is a lie.
%s away from keys. Living a whole other life.
%s AFK. Sat down and stayed down.]]

J.deadTime = [[
%s as a ghost. Haunting is a hobby now.
%s spent dead. Great for the skin.
%s as a spirit. Booo.
%s of running back. Scenic in black and white.
%s dead. Accomplished nothing, loved it.
%s ghosting. The living miss this one, slightly.
%s as a wisp of regret.
%s deceased. Still typed in chat.
%s dead. The healer was busy.]]

J.repairs = [[
%s in repairs. The smith calls with birthday wishes.
%s paid to fix the same trousers.
%s in repairs. Armour is held together by hope.
%s on repairs. Perhaps try dodging.
%s of repairs. The anvil knows this gear.
%s spent patching holes. So many holes.
%s in repairs. Funded the smithy's new wing.
%s to mend it all. It broke again at once.
%s repairs. Red armour icons are a lifestyle.]]

J.duelsWon = [[
%s duel{s} won. Undefeated in their own story.
%s duel win{s}. Bowed far too deeply each time.
%s duel{s} won. The flag is scared.
%s victory flex{es} outside town.
%s duel{s} won. Challengers accepted, egos flattened.
%s duel{s} won. Some opponents were even awake.
%s duel{s} won. Will duel anyone eating.
%s duel{s} won. Requests a title and a cape.
%s duel{s} won. Gracious. Briefly.]]

J.duelsLost = [[
%s duel{s} lost. Sun was in the eyes.
%s duel{s} lost. Cooldowns were down. All of them.
%s duel{s} lost. Let them win, obviously.
%s defeat{s}. Character building stuff.
%s duel{s} lost. The other one cheated somehow.
%s duel{s} lost. Never accepting again, until tomorrow.
%s duel{s} lost. Face met floor, floor won.
%s duel{s} lost. Was eating a sandwich.
%s duel{s} lost. Still says gg.]]

J.groups = [[
%s group{s}. A people person, allegedly.
%s party invite{s} accepted. No standards.
%s group{s}. Has met every kind of hunter.
%s group{s}. Some survived the experience.
%s group{s} joined. Remembered by none.
%s group{s}. Always brings the drama.
%s group{s}. Said inv and hoped.
%s group{s}. Trust issues are developing.
%s team{s} joined. Team is a strong word.]]

J.dungeons = [[
%s dungeon{s}. Never once knew the way.
%s dungeon visit{s}. Touched everything.
%s dungeon{s}. The patrol always joins the party.
%s dungeon{s}. Skipped nothing, pulled everything.
%s dungeon{s}. 'Which boss is this?'
%s dungeon{s}. Fell off the only ledge.
%s dungeon{s}. Somebody else read the tactics.
%s dungeon{s}. The bosses send complaints.
%s dungeon{s}. In and, mostly, out.]]

J.raised = [[
%s resurrection{s}. Death does not stick.
Revived %s time{s}. Say thank you to your priest.
%s free revival{s}. Takes advantage, frankly.
Scraped off the floor %s time{s}.
%s rez{es}. Lies there waiting, humming.
%s second chance{s}, all wasted beautifully.
Restored %s time{s}. Warranty voided.
%s resurrection{s}. The healer sighs audibly.
Undead %s time{s}. Practically family with the Forsaken.]]

J.summoned = [[
%s summon{s}. Travels exclusively by warlock.
%s summon{s}. Never once helped click the portal.
%s free ride{s}. Shameless.
%s summon{s}. Delivered like a parcel.
%s summon{s}. Said 'omw' and did not move.
%s summon{s}. Cost a warlock many shards.
%s summon{s}. Walking is beneath this hero.
%s summon{s}. Arrives fashionably late anyway.
%s summon{s}. Lazy, legendary, both.]]

J.lols = [[
%s lol{s}. A very jolly soul.
Said lol %s time{s}. Breathed out of nose twice.
%s lol{s}. Comedy critics are exhausted.
%s lol{s}. Some were even sincere.
%s lol{s} typed with a face like stone.
%s lol{s}. Easily amused.
%s lol{s}. Laughs at own jokes first.
%s lol{s}. Punctuation is dead, long live lol.
%s lol{s}. Please, somebody stop being funny.]]

J.emotes = [[
%s emote{s}. Words are not enough.
%s emote{s}. Waves at guards who never wave back.
%s emote{s}. A master of mime.
%s emote{s}. Has flexed at a cow.
%s emote{s}. Bows to mailboxes.
%s emote{s}. Somewhat too expressive.
%s emote{s}. The fourth wall is nervous.
%s emote{s}. Once cried at a flight master.
%s emote{s}. Theatre kid confirmed.]]

J.dances = [[
%s dance{s}. Hips of legend.
%s dance{s}. None of them on beat.
%s dance{s}. Cleared the whole inn.
%s dance{s}. Cannot be stopped, only unfriended.
%s boogie{s} beside perfectly serious events.
%s dance{s}. On the fresh grave of an enemy.
%s dance{s}. Tips are welcome.
%s dance{s}. The knees are filing a claim.
%s dance{s}. Footloose and pants optional.]]

J.meals = [[
%s meal{s}. Always sat down, never used a table.
%s snack break{s}. The dungeon can wait.
%s meal{s}. Eats like a kodo.
%s meal{s}. No vegetables were involved.
%s meal{s}, mostly found on enemies.
%s feast{s}. Chewed loudly at everyone.
%s meal{s}. Cheese is a personality now.
%s meal{s}. Still peckish.
%s meal{s} eaten in the middle of the road.]]

J.drinks = [[
%s drink{s}. Sip, sit, repeat.
%s drink{s}. Hydrated beyond reason.
%s drink break{s}. The tank did not notice once.
%s drink{s}. Water, allegedly.
%s drink{s}. Bladder of steel.
%s drink{s}. Says 'mana' like a warning.
%s drink{s}. Sponsored by conjured water.
%s drink{s} in quiet defiance of the pull timer.
%s drink{s}. The mage is tired of making them.]]

J.potions = [[
%s potion{s}. Read no labels.
%s potion{s}. The alchemist drives a fancy mount.
%s potion{s} glugged in a mild panic.
%s potion{s}. Tastes of feet, works a treat.
%s potion{s}. Sometimes even at full health.
%s potion{s}. Sloshes while running.
%s potion{s}. Seeing colours that are not there.
%s potion{s} and one very brave stomach.
%s potion{s}. Still died holding one.]]

J.bandages = [[
%s bandage{s}. Mostly mummy now.
%s bandage{s}. The linen industry says thanks.
%s bandage{s}, applied with more hope than skill.
%s bandage{s}. No medical training whatsoever.
%s bandage{s}. Wrapped like a gift.
%s bandage{s}. Healers take it personally.
%s bandage{s}. One small dot ruined most.
%s bandage{s}. First aid, last resort.
%s bandage{s}. Even the bandages have bandages.]]

J.resting = [[
%s of resting. The XP bar is very blue.
%s in town, achieving nothing with style.
%s lounging. Part of the furniture.
%s spent by the bank, looking important.
%s of inn time. Knows all the gossip.
%s idling in cities. Guards are suspicious.
%s of rest. Still tired.
%s resting. An athlete of sitting.
%s in cosy corners. Do not disturb.]]

J.spell = [[
%s, %s, and nothing but.
The rotation is %s and then some more of it.
%s: pressed first, last and always.
Scientists report heavy wear on the %s key.
In a crisis: %s. Out of a crisis: also that.
Would marry %s if the law allowed.
%s solves everything, apparently.
Other spells exist. %s disagrees.
Muscle memory consists entirely of %s.]]

J.longFlight = [[
%s on a single bird. Saddle sores for days.
One flight of %s. Made a full meal.
Longest trip: %s. Knitted half a scarf.
%s in one hop. The gryphon needs therapy.
Sat through a %s flight without complaint. Lie.
%s nonstop. Legs went to sleep first.
A %s journey, narrated to nobody.
Flew for %s straight. Ask about the clouds.
%s airborne in one sitting. Heroic bladder.]]

J.zone = [[
%s: might as well pay council tax there.
Cannot leave %s. Send help.
%s is basically a second mother.
Knows every rock in %s by name.
The mayor of %s, self appointed.
%s again. Always %s.
Has worn a groove into the roads of %s.
The locals of %s wave now.
%s: home, sweet, slightly dangerous home.]]

J.herbs = [[
%s herb{s}. Has a suspicious amount of leaves.
%s herb{s}. Allergic to none of it, yet.
%s herb{s}. Gardener of chaos.
%s herb{s} yanked up by the roots.
%s herb{s}. Fingers permanently green.
%s herb{s}. Picked one mid fight.
%s flower{s} and weeds collected with pride.
%s herb{s}. The meadows are bald.
%s herb{s}. Just for tea, officer.]]

J.ore = [[
%s vein{s}. Back like a question mark.
%s rock{s} hit very hard with a pick.
%s vein{s}. Heard a ding, sprinted.
%s vein{s}. Bags weigh more than the mount.
%s vein{s}. Dwarf blood suspected.
%s vein{s} emptied before others got there.
%s rock{s} personally defeated.
%s vein{s}. Sees sparkles in dreams.
%s vein{s}. Dirt under every nail.]]

J.skins = [[
%s hide{s}. Leave no wolf dressed.
%s hide{s}. The knife never rests.
%s hide{s}. Loot it, please, so it can be skinned.
%s hide{s}. Bags smell ferocious.
%s hide{s}. Fashion has a cost.
%s hide{s}. Waits politely beside other corpses.
%s hide{s}. Not squeamish in the slightest.
%s hide{s}. The bears are holding a meeting.
%s hide{s}. Leather for days.]]

J.crafted = [[
%s item{s} crafted. Nobody asked for them.
%s thing{s} made with love and wrong measurements.
%s creation{s}. Artisan, allegedly.
%s item{s}. Spamming trade chat as we speak.
%s thing{s}. Some still have all their parts.
%s craft{s}. Handmade, hand dropped, hand fixed.
%s item{s} made to skill up, then binned.
%s thing{s}. A one person factory.
%s craft{s}. No refunds.]]

J.cooked = [[
%s snack{s}. Smells like victory and smoke.
%s dish{es}. Some were edible.
%s meal{s} made from questionable meat.
%s snack{s}. Campfire menace.
%s dish{es}. Seasoned with wolf hair.
%s snack{s}. Spider kebabs, anyone?
%s plate{s} served with no plate.
%s snack{s}. Gordon would have words.
%s dish{es}. Burnt is a flavour.]]

J.rollsWon = [[
%s loot roll{s} won. Sorry, not sorry.
%s win{s} on the dice. Hated by many.
%s roll{s} won. Needed it for the outfit.
%s roll{s} won. Celebrated far too loudly.
%s roll{s} won. The loser still remembers.
%s roll{s} won. It went straight to the vendor.
%s roll{s} won. The ninja accusations are baseless.
%s roll{s} won. Luck is a skill.
%s roll{s} won. Thanks for playing.]]

J.greys = [[
%s grey{s}. Recycling hero.
%s junk item{s} sold to a patient vendor.
%s grey{s}. Who buys broken fangs? Someone.
%s grey{s} offloaded. Bags can breathe.
%s piece{s} of rubbish, lovingly carried home.
%s grey{s}. Hoarder in recovery.
%s grey{s}. The vendor has stopped making eye contact.
%s scrap{s} of nothing turned into less than something.
%s grey{s}. Dead bird parts are big business.]]

J.greyGold = [[
%s from rubbish. Who needs a job.
%s squeezed out of pure junk.
%s earned on chipped claws. Entrepreneur.
%s in trash money. Smells rich.
%s from grey items. Bin diving pays.
%s profit on things nobody wants.
%s from junk. Call it antiques.
%s made off the vendor's poor judgement.
%s from grey loot. Every copper counts.]]

J.questMoney = [[
%s in quest rewards. Saving the world pays peanuts.
%s from grateful citizens. Mildly grateful.
%s for all those boar livers. A steal.
%s in quest pay. No sick leave.
%s handed over by people who could do it themselves.
%s from quests. Union talks begin soon.
%s in rewards. Hero rates have not risen in years.
%s for running errands. Tips not included.
%s of quest gold, earned one wolf at a time.]]

J.vendorMoney = [[
%s from vendors. They never ask where it came from.
%s from shopkeepers with very low standards.
%s flogged over the counter.
%s from selling absolutely everything, once by mistake.
%s from vendors. Sold the good hat too.
%s in shop takings. A wandering jumble sale.
%s from merchants who now hide on sight.
%s from the bottomless vendor purse.
%s traded for soggy boots and regret.]]

J.mailMoney = [[
%s through the post. Fan mail, surely.
%s by mail. Somebody loves this hero.
%s delivered. Do not mention the alt.
%s in the mailbox. Pen pals are generous.
%s posted in. Money laundering is a strong phrase.
%s by owl. Or whatever carries it.
%s from the mail. Auctions, or blackmail.
%s received. The postmaster raises an eyebrow.
%s by post. Christmas every day.]]

J.openers = {
    "Drop what you are holding. %s has numbers:",
    "A moment of silence, then loud cheering, for %s:",
    "This just in from the Stormwind rumour mill: %s reports:",
    "Nobody asked, so here is %s:",
}
J.closers = { "Form an orderly queue.", "Jealousy is natural.", "Now back to your own sad numbers.", "The crier needs a drink." }
