-- Made from BragBook\Jokes2.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Brag Book: a second helping, eight more jokes a stat (twenty in all). Same rules as Jokes.lua.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local J = ns.jokes
local function More(key, block) J[key] = J[key] .. "\n" .. block end

More("kills", [[
%s killing blow{s}. Signs autographs on the corpses.
%s killing blow{s}. Counted twice to be sure.
%s foe{s} felled. Their cousins have been informed.
%s killing blow{s}. Mostly the sneaky kind.
%s last hit{s}. Waited politely until they were weak.
%s killing blow{s}. Posing was compulsory.
%s scalp{s}, metaphorically. The literal ones went to a vendor.
%s killing blow{s}. Somewhere a hunter is crying.]])

More("critters", [[
%s critter{s}. Children in Stormwind hide their pets.
%s critter{s}. The legend of the squirrel butcher grows.
%s critter{s}. They never saw it coming. Too small to look up.
%s critter{s}. Area damage has consequences.
%s critter{s}. A sheep was involved. We do not discuss it.
%s critter{s}. Nature is writing a strongly worded letter.
%s critter{s}. Training for the big leagues.
%s critter{s}. Rats speak of little else.]])

More("deaths", [[
%s death{s}. The graveyard has named a bench.
%s death{s}. It builds character, and there is so much character.
%s death{s}. Released spirit faster than anyone alive.
%s death{s}. 'Totally meant to do that.'
%s death{s}. Lies down for a living.
%s death{s}. Has a preferred corpse pose.
%s death{s}. The angel rolls her eyes.
%s death{s}. Undertakers send flowers.]])

More("life", [[
%s without dying. A miracle witnessed by nobody.
Survived %s. Was in town the entire time.
Record without a corpse run: %s. Treasure it.
%s of life. Pure luck, start to finish.
Made it %s. Then tried something clever.
%s unbeaten by gravity, boars or common sense.
Longest streak of being alive: %s. Adorable.
%s, not one death. Healers took notes.]])

More("bestDamage", [[
%s damage in one fight. The ground is still smoking.
One fight, %s damage. Over one pair of boots.
%s damage in a fight. Please consider talking it out.
%s damage in one bout. The enemy only wanted directions.
%s damage in one fight. Will never be doing that again.
%s damage in one fight. Ask about it. Please ask.
Single fight record: %s damage. Chest duly puffed.
%s damage in one fight. Unwitnessed, naturally.]])

More("bestDps", [[
%s damage a second. Blink and it was over.
%s a second. The keyboard is a write off.
%s damage a second. Everything lined up once.
%s damage per second. Recorded by a totally unbiased meter.
%s a second. The rest of the fight was walking.
%s damage a second. Peaked. It is all downhill now.
%s damage a second. Threat level: oh no.
%s a second. Frankly showing off.]])

More("bestHealing", [[
%s healed in one fight. Somebody pulled three packs.
%s healed in one fight. The tank says it felt fine.
%s healing in one bout. Sweating through the robes.
%s healed in one go. Still got blamed for the wipe.
%s healed in one fight. Heroes do not get loot.
%s in one fight of healing. Coffee was required.
%s healed in one fight. Panic is a valid rotation.
%s healed in a single fight. Fire remains popular.]])

More("damage", [[
%s damage. Insurance premiums have gone up.
%s damage dealt. Diplomacy was not attempted.
%s damage in total. The boars have lawyers now.
%s damage. Swings first, reads the quest later.
%s damage. A one person natural disaster.
%s damage. Sorry about the wall.
%s damage so far. Hobbies include more damage.
%s damage. The weapon has asked for a day off.]])

More("healing", [[
%s healed. The warlock still says it was not enough.
%s healed. Keeps idiots alive as a public service.
%s healing. Runs on water and resentment.
%s healed. Deserves every purple in the raid.
%s healed. Green bars are a love language.
%s healed. Some wounds were their own fault. All of them.
%s healing done. Bedside manner: none.
%s healed. Could let them die. Chooses not to. Mostly.]])

More("interrupts", [[
%s interrupt{s}. Talking over wizards since day one.
%s cast{s} stopped. The mage has lost the train of thought.
%s interrupt{s}. Kicks first, apologises never.
%s cast{s} fizzled. Delicious.
%s interrupt{s}. Somewhere a healer mob is fuming.
%s spell{s} denied. Please try again later.
%s interrupt{s}. Timing of a comedy professional.
%s cast{s} booted into next week.]])

More("foot", [[
%s on foot. Mount money went on snacks.
%s walked. Has seen every rock personally.
%s on foot. Followed the arrow into a cliff.
%s walked and run, mostly in circles.
%s on foot. Forrest has nothing on this.
%s of legwork. Skipped no leg day.
%s on foot. Auto run did the heavy lifting.
%s walked. Sometimes into walls.]])

More("ridden", [[
%s ridden. The mount has filed for custody of its own back.
%s mounted. Got knocked off by a very small kobold.
%s ridden. Bow legged and proud.
%s on the mount. Indicators never used.
%s ridden. Has run over several snakes.
%s ridden. Speeding tickets are pending.
%s in the saddle, humming the whole way.
%s ridden. The mount knows the way better.]])

More("swum", [[
%s swum. Pruney from head to toe.
%s swum. Went the long way round to avoid a bridge.
%s of splashing. Scared off every fish.
%s swum. Claims to have seen a whale.
%s in the drink. Armour is rusting nicely.
%s swum. Lifeguards are on standby.
%s swum. Deep water, shallow plan.
%s of backstroke, admiring the sky.]])

More("flights", [[
%s flight{s}. Never tips the flight master.
%s flight{s}. Sings on board. Badly.
%s flight{s}. Has personally upset every gryphon.
%s flight{s}. Still grips on the turns.
%s flight{s}. Luggage was lost on none of them.
%s flight{s}. Alt tabbed on every single one.
%s flight{s}. Feathers in places.
%s flight{s}. The bird requests hazard pay.]])

More("airtime", [[
%s airborne. Has become part cloud.
%s aloft. Did the washing up in the meantime.
%s of flight. Saw everyone else working below.
%s in the air. Feet have filed a missing report.
%s of flying. No legroom whatsoever.
%s spent up there. Practically a bird.
%s airborne. Jet lag, but with feathers.
%s in the sky, making a sandwich.]])

More("jumps", [[
%s jump{s}. The ground feels rejected.
%s jump{s}. Every doorway must be celebrated.
%s jump{s}. No obstacle was required.
%s jump{s}. Bunnies are filing for copyright.
%s jump{s}. Jumps while talking to the king.
%s jump{s}. Knees of an old kodo.
%s bounce{s}. Cannot queue without them.
%s jump{s}. Somebody please hide the space bar.]])

More("hearths", [[
%s hearth{s}. Abandons parties with a gentle glow.
%s trip{s} home. Forgot something every time.
%s hearth{s}. The bed there is excellent.
%s hearth{s}. Taxi service by rock.
%s hearth{s}. Interrupted halfway far too often.
%s use{s} of the hearthstone. It is getting warm.
%s hearth{s}. Running away, professionally.
%s hearth{s}. Mum said be home for tea.]])

More("earned", [[
%s earned. Counts it at night by candle.
%s earned. Dragons are taking notes on hoarding.
%s earned. Still haggles over five copper.
%s earned. Suddenly has many cousins.
%s earned. Pockets jingle audibly.
%s earned. Not a cent of it from guild dues.
%s earned. The bank has sent a fruit basket.
%s earned. Vulgar amounts, tastefully.]])

More("spent", [[
%s spent. Impulse control not found.
%s spent. The receipt is three zones long.
%s blown on things now sitting in the bank.
%s spent. Goblins toast this name nightly.
%s spent. Some of it on flights to nowhere.
%s gone. Worth it for the tabard.
%s spent. Broke, but fabulous.
%s spent. The wallet echoes.]])

More("richest", [[
Fattest wallet: %s. Walked with a swagger.
%s held at once. Considered buying Ironforge.
The summit of wealth: %s. It was lovely up there.
Once sat on %s like a small dragon.
%s, all in one purse. Seams were tested.
Most ever owned: %s. Never emotionally recovered.
Had %s. The auction house could smell it.
Top balance: %s. Ask to see the ghost of it.]])

More("bestPay", [[
Best single payday: %s. Screamed a little.
%s from one sale. Felt like a criminal.
The big one: %s. Told the flight master.
%s in one transaction. Hands were shaking.
Jackpot of %s. Bought nothing sensible.
%s at once. Someone misread a price.
Finest hour: %s landing in the bag.
%s in one go. Retired for almost an hour.]])

More("rares", [[
%s blue{s}. The wardrobe is getting uppity.
%s blue{s}. Equipped instantly, stats ignored.
%s blue{s}. Cried over half of them.
%s blue{s}. The disenchanter is rubbing their hands.
%s blue{s}. Mother would be impressed.
%s blue{s}. Shinier than the average peasant.
%s blue{s} acquired by standing nearby.
%s blue{s}. None of them match.]])

More("epics", [[
%s epic{s}. Walks slower so people can look.
%s purple{s}. Charges for viewings.
%s epic{s}. Humility has left the building.
%s purple{s}. Sleeps in the armour.
%s epic{s}. Lowbies faint in the street.
%s purple{s}. Has started using a fancy voice.
%s epic{s}. Deserved, says only one person.
%s purple{s}. The grey trousers remain.]])

More("quests", [[
%s quest{s}. Would rob a grave for a belt.
%s quest{s}. Delivered soup across a war zone.
%s quest{s}. The exclamation mark is a siren song.
%s quest{s}. Never wondered why they need so many tusks.
%s quest{s}. Town hero, unpaid intern.
%s quest{s}. Skipped every word of the story.
%s quest{s}. Has escorted the slowest people alive.
%s quest{s}. Somebody has to fetch the pies.]])

More("fish", [[
%s catch{es}. Stares at water for fun.
%s catch{es}. Tells each fish it was special.
%s catch{es}. The wrists are legendary.
%s catch{es}. Dinner for the whole raid.
%s catch{es}. Splash, click, repeat, forever.
%s catch{es}. Has a preferred pond.
%s catch{es}. Swears there was a bigger one.
%s catch{es}. Cats follow everywhere.]])

More("levels", [[
%s level{s}. Older, not wiser.
%s level{s}. Each one earned a single new button, or nothing.
%s level{s}. The trainer took all the money.
%s level{s}. Now dies to bigger things.
%s level{s}. Still wearing the same hat.
%s level{s} climbed. The view is mostly boars.
%s ding{s}. Nobody in guild noticed.
%s level{s}. Practically a grown up.]])

More("played", [[
%s played. Posture has left the chat.
%s played. The family has a photo to remember by.
%s played. Eyes are now square.
%s played. That could have been a marriage.
%s of adventure, all from one chair.
%s played. The dishes have formed a civilisation.
%s played. Blinks occasionally.
%s played. Worth every second, probably.]])

More("perfect", [[
100s rolled: %s. Charm is bought somewhere.
Lucky hundreds: %s. Rub this hero for good fortune.
Perfect rolls: %s. Calls it skill.
%s hundred{s}. Every one on something useless.
Top rolls: %s. The dice are clearly smitten.
100s: %s. Mathematicians are upset.
Count of maximum rolls: %s. Insufferable now.
%s perfect roll{s}. The loot gods blush.]])

More("falls", [[
%s fall{s}. Heights: one. Hero: nil.
%s fall{s}. The scenic route, straight down.
%s fall{s}. Feather fall was in the bag.
%s fall{s}. Screamed the whole way.
%s fall{s}. Ankles are a distant memory.
%s fall{s}. Elevators remain undefeated.
%s splat{s}. Artistic, at least.
%s fall{s}. Said 'watch this' first.]])

More("ones", [[
%s roll{s} of 1. Break a mirror, did we?
%s roll{s} of 1. Statistically a gift.
%s roll{s} of 1. The group cheers every time.
%s roll{s} of 1. Lowest of the low.
%s roll{s} of 1. Stop rolling. Just stop.
%s wooden spoon{s}, one for each 1.
%s roll{s} of 1. A generous loser.
%s roll{s} of 1. Even the grey did not want this hero.]])

More("drowned", [[
%s drowning{s}. Came for the clam, stayed forever.
%s drowning{s}. Looked up too late.
%s drowning{s}. The quest item was RIGHT there.
%s drowning{s}. Water breathing is for the prepared.
%s drowning{s}. Bubbles of regret.
%s drowning{s}. Sank like a plate wearer.
%s drowning{s}. Should never own a boat.
%s drowning{s}. Murlocs laughed. They always do.]])

More("deathZone", [[
%s has seen this corpse more than anyone.
Retirement plan: keep dying in %s.
%s. Nice views from the floor.
The curse of %s is very real and very personal.
%s wins again. %s always wins.
Should be banned from %s for personal safety.
%s locals just step over now.
Most popular deathbed: %s.]])

More("afk", [[
%s AFK. Doorbell, supposedly.
%s gone. Left the character facing a wall.
%s AFK. Snoring was detected.
%s away. The logout timer gave up.
%s AFK. Returned dead.
%s idle. Became a local landmark.
%s AFK. 'One sec,' they lied.
%s away. Pizza does not collect itself.]])

More("deadTime", [[
%s spent dead. Put it on the resume.
%s as a ghost. Knows all the best shortcuts.
%s transparent. Very slimming.
%s deceased. Caught up on emails.
%s dead. Longer than the average boss fight.
%s as a spirit. Walked through several goblins.
%s of being late, permanently.
%s in the afterlife. Two stars, too blue.]])

More("repairs", [[
%s in repairs. Armour is now entirely invoice.
%s on repairs. The smith waves from a new house.
%s to the smithy. Blocking was optional.
%s repairs. Chest piece has trust issues.
%s paid to the anvil. It was not the anvil's fault.
%s in repairs. Falls are expensive too.
%s mending gear broken in exactly the same way.
%s repairs. One more wipe and it is underwear.]])

More("duelsWon", [[
%s duel{s} won. Taunted tastefully afterwards.
%s duel{s} won. Songs are being written, by the winner.
%s duel{s} won. Picked every fight carefully.
%s duel{s} won. The gates of Stormwind tremble.
%s duel{s} won. Flawless, if anyone asks.
%s duel{s} won. Some even by skill.
%s win{s}. Rematches are declined.
%s duel{s} won. Still spams the flag.]])

More("duelsLost", [[
%s duel{s} lost. The mouse slipped.
%s duel{s} lost. Wrong talents, wrong gear, wrong hero.
%s duel{s} lost. A learning experience, unlearned.
%s duel{s} lost. Ran out of range of dignity.
%s duel{s} lost. 'Best of three?'
%s duel{s} lost. Was being nice.
%s duel{s} lost. The crowd left early.
%s duel{s} lost. Blames the class design.]])

More("groups", [[
%s group{s}. Never once read the chat.
%s group{s}. Has been kicked with style.
%s group{s}. Brought nothing to the potluck.
%s group{s}. 'Sorry, was eating.'
%s group{s}. Collects strangers.
%s group{s}. Friendship pending on all of them.
%s group{s}. The one who says 'pull more'.
%s group{s}. Left without a word, like a legend.]])

More("dungeons", [[
%s dungeon{s}. Opened the chest during the fight.
%s dungeon{s}. Got lost at the entrance.
%s dungeon{s}. The stealth pull was not stealthy.
%s dungeon{s}. Collected mostly bruises.
%s dungeon{s}. Always one pat short of safe.
%s dungeon{s}. Ran back further than ran in.
%s dungeon{s}. Every boss was 'easy', after.
%s dungeon{s}. Somebody had to aggro the whole room.]])

More("raised", [[
%s resurrection{s}. Cats are jealous.
%s rez{es}. Accepts before the cast finishes.
Back from the dead %s time{s}, grumbling.
%s revival{s}. Priests keep a tab.
%s rez{es}. Got up, died, repeat.
%s resurrection{s}. Smells faintly of holy light.
Returned %s time{s}. Like a bad copper.
%s rez{es}. No notes, no thanks.]])

More("summoned", [[
%s summon{s}. Waits in town looking busy.
%s summon{s}. Appears, takes credit.
%s summon{s}. Has a warlock on retainer.
%s summon{s}. Declined none, helped with none.
%s summon{s}. Soul shards were harmed.
%s summon{s}. Portal to portal princess, any gender.
%s summon{s}. 'Summ pls' is the family motto.
%s summon{s}. Never seen a road.]])

More("lols", [[
%s lol{s}. A one person laugh track.
%s lol{s}. Nothing was that funny.
%s lol{s}. Used instead of a full stop.
%s lol{s}. Cracks up at wipes.
%s lol{s}. Please do not tickle.
%s lol{s}. Silent ones, mainly.
%s lol{s}. Comedians love this customer.
%s lol{s}. Even at funerals. Especially at funerals.]])

More("emotes", [[
%s emote{s}. Communicates entirely in gestures.
%s emote{s}. Has spat at a camel. Allegedly.
%s emote{s}. Cheers for strangers.
%s emote{s}. Acting classes are paying off.
%s emote{s}. The chat log reads like a soap opera.
%s emote{s}. Kneels far too readily.
%s emote{s}. Roars at sheep.
%s emote{s}. Please, use your words.]])

More("dances", [[
%s dance{s}. Gravity is the only partner.
%s dance{s}. Performed on a boss, deceased.
%s dance{s}. Never invited, always attends.
%s dance{s}. Mailbox roofs will never recover.
%s dance{s}. Moves unchanged since day one.
%s dance{s}. Flight master looked away.
%s dance{s}. Sweating profusely.
%s dance{s}. No music was playing.]])

More("meals", [[
%s meal{s}. Stood up only to regret it.
%s meal{s}. Dines on the battlefield.
%s meal{s}. Crumbs in the chainmail.
%s meal{s}. A bottomless pit with a name.
%s meal{s}. Shares none.
%s meal{s}. Has eaten a lot of spider.
%s picnic{s}, mostly beside dead things.
%s meal{s}. Food coma between pulls.]])

More("drinks", [[
%s drink{s}. A very thirsty hero.
%s drink{s}. The barkeep calls it 'your highness'.
%s drink{s}. Sips loudly and at length.
%s drink{s}. Never enough, never early.
%s drink{s}. Bathroom breaks explained.
%s drink{s}. Water sommelier.
%s drink{s}. Sat down mid ambush.
%s drink{s}. The cup runneth over, repeatedly.]])

More("potions", [[
%s potion{s}. A walking apothecary.
%s potion{s}. Rattles when jumping.
%s potion{s}. Side effects include bragging.
%s potion{s}. Burps glitter.
%s potion{s}. The liver has requested transfer.
%s potion{s}. Panic button of champions.
%s potion{s}. Nobody checked the expiry date.
%s potion{s}. Red ones are a food group.]])

More("bandages", [[
%s bandage{s}. Walking laundry pile.
%s bandage{s}. Plays doctor without a licence.
%s bandage{s}. Plasters over every problem.
%s bandage{s}. Tied a lovely bow each time.
%s bandage{s}. Some went on the right limb.
%s bandage{s}. Too proud to ask for a heal.
%s bandage{s}. Runecloth has never been so busy.
%s bandage{s}. Kissed it better too.]])

More("resting", [[
%s resting. Rested XP by the barrel.
%s in town. Counting pigeons.
%s lounging. Has grown roots by the mailbox.
%s of rest. Professional napper.
%s in inns. Never once paid for a room.
%s of loitering with intent to loiter.
%s rested. Still yawning.
%s by the fire, telling fibs.]])

More("spell", [[
Love letters have been written to %s.
The only button with no paint left: %s.
%s, or as it is known here, The Plan.
Without %s there would be nothing.
Dreams about pressing %s.
Ask anything. The answer is %s.
Has pressed %s in a queue, by habit.
%s. Again. Obviously.]])

More("longFlight", [[
%s in the air at once. Aged a year.
Record haul: %s. Named the gryphon.
%s straight. Ran out of things to think about.
One ride took %s. Missed two birthdays.
%s of nonstop bird. Walking was strange after.
Survived a %s flight. Kiss the ground.
%s on one ticket. Value for money.
A flight lasting %s. Nobody waved.]])

More("zone", [[
%s. Born there, emotionally.
Has a timeshare in %s.
%s has put up a statue. It is just standing there.
Ask about %s. Actually, please do not.
Tourists in %s take pictures of this regular.
%s forever. Change is frightening.
Knows which boar in %s has a limp.
%s: population one very stubborn hero.]])

More("herbs", [[
%s herb{s}. Smells like a granny's drawer.
%s herb{s}. Sneezes pollen.
%s herb{s}. Bouquet available on request.
%s herb{s}. Gathered while being attacked.
%s herb{s}. Rides past nothing green.
%s plant{s} relocated to a bag.
%s herb{s}. The alchemist is in love.
%s herb{s}. Dirt is part of the look.]])

More("ore", [[
%s vein{s}. Swings like it owes rent.
%s vein{s}. Hears rocks calling.
%s vein{s}. Competes with strangers, silently.
%s vein{s}. Spine of a question mark.
%s vein{s}. The minimap is all yellow dots.
%s rock{s} reduced to smaller rocks.
%s vein{s}. Died for copper at least once.
%s vein{s}. Rich in pebbles.]])

More("skins", [[
%s hide{s}. The tanner blushes.
%s hide{s}. No beast leaves dressed.
%s hide{s}. Knife work of a pro, smell of a bog.
%s hide{s}. Wears most of them.
%s hide{s}. Raptors send hate mail.
%s hide{s}. Stoops over every corpse.
%s hide{s}. Ask before borrowing the knife.
%s hide{s}. A fur coat empire.]])

More("crafted", [[
%s item{s}. Signed every one, unprompted.
%s thing{s}. Quality control was on holiday.
%s item{s}. Gifts that keep being returned.
%s craft{s}. The hammer is exhausted.
%s item{s}. Sold to the desperate.
%s thing{s}. Some explode only slightly.
%s craft{s}. Skill points squeezed from every one.
%s item{s}. Enough belts for a continent.]])

More("cooked", [[
%s snack{s}. The fire brigade knows the name.
%s dish{es}. Michelin has stayed away.
%s snack{s}. Crispy on the outside, and inside, and through.
%s dish{es}. Ingredients best left unnamed.
%s snack{s}. Buff included, flavour extra.
%s dish{es}. Cooked on a fire in the bank.
%s snack{s}. Guests were very polite.
%s dish{es}. Salt has never been seen.]])

More("rollsWon", [[
%s roll{s} won. The group chat has notes.
%s roll{s} won. 'It is for my off spec.'
%s roll{s} won. Undeserved, unbothered.
%s roll{s} won. Accused of bribing the dice.
%s roll{s} won. Danced on the loser's feelings.
%s roll{s} won. Need was a strong word.
%s roll{s} won. Never to group with them again.
%s roll{s} won. Kept it in the bank forever.]])

More("greys", [[
%s grey{s}. Nothing left behind, ever.
%s grey{s}. Would loot a sock.
%s grey{s} dragged across two continents.
%s grey{s}. A connoisseur of rubbish.
%s grey{s}. The vendor sighs on sight.
%s piece{s} of junk, each one precious.
%s grey{s}. Cleared the bags, filled them again.
%s grey{s}. Murloc eyes, anyone?]])

More("greyGold", [[
%s from junk. Built an empire on lint.
%s from garbage. Still washing the hands.
%s off grey loot. Laugh now.
%s earned from things with flies on.
%s from rubbish. The dragons are jealous.
%s made selling worn out teeth.
%s from scraps. Waste not.
%s from junk. Tell the family it is trading.]])

More("questMoney", [[
%s from quests. Heroism does not pay rent.
%s for saving several villages. Cheap.
%s in quest coin. Got a thank you once.
%s from quest givers who stand still all day.
%s earned avenging other people's relatives.
%s in quest pay. Danger money not included.
%s for collecting things that were right there.
%s from quests. Saving for a mount, forever.]])

More("vendorMoney", [[
%s from vendors. Buyback regrets were many.
%s from shopkeepers who do not wash the stock.
%s over the counter, no questions asked.
%s from vendors. Accidentally sold the trousers.
%s in trade. A natural salesperson of rubbish.
%s from merchants. They fold under no pressure.
%s from vendors who have never left that spot.
%s earned by clicking very fast on bags.]])

More("mailMoney", [[
%s by mail. It was from an alt. It is always an alt.
%s delivered. No return address.
%s in the post. Suspicious, delicious.
%s by mail. Fans are so generous.
%s received. Checks the box hourly.
%s from the mail. Allowance day.
%s posted. The sender wants nothing, yet.
%s by mail. Prince of somewhere, probably.]])

for _, line in ipairs({
    "Sit down, this may take a while. %s:",
    "The bards refused, so here is %s in person:",
    "Silence in the back! %s is speaking:",
    "Freshly inflated figures from %s:",
    "Your attention, you beautiful peasants. %s:",
    "By royal decree, which was self issued, %s:",
    "Warning: ego incoming. %s:",
    "Once again, against all advice, %s:",
}) do J.openers[#J.openers + 1] = line end
for _, line in ipairs({
    "Weep freely.", "Try to keep up.", "Tell your children.", "No, you may not see proof.",
    "Thank you, you have been a captive audience.", "Bow quietly.", "That is all. Sadly.", "Somebody clap.",
}) do J.closers[#J.closers + 1] = line end

-- the money, Oops, group and odds-and-ends numbers: twenty each, all from Azeroth. The first is the plain one
ns.jokes.coin = {
lootMoney = [[
%s looted. The murlocs never saw it coming.
%s off the Defias. Crime pays, then gets looted.
%s from kobolds, who took no candle with them.
%s looted. Hogger had savings.
%s picked from gnoll pockets. Smells of gnoll.
%s of loot. Master Looter was never consulted.
%s from the Scarlet Crusade's collection plate.
%s looted. Skinning came after, obviously.
%s pulled off ogres who could not count it anyway.
%s of boar money. Where did the boar keep it?
%s looted across Azeroth, one corpse at a time.
%s from troggs. Ironforge sends its thanks.
%s looted. The ghouls had no use for it.
%s of satyr spare change.
%s shaken out of the Syndicate.
%s from whelps with very small hoards.
%s looted. Autoloot did the heavy lifting.
%s off centaur who should have stayed home.
%s gathered from the Barrens floor.
%s looted. A goblin would be proud.]],
tradeMoney = [[
%s from trades. Portals to Ironforge sell themselves.
%s in tips. Conjured water, fresh from the mage.
%s taken in trade. Lockboxes opened while you wait.
%s for summons. The warlock business is booming.
%s through the trade window, wherever it pays.
%s from enchants. Your mats, my fee.
%s received. Somebody wanted a port to Darnassus badly.
%s in trades. WTS everything.
%s from grateful raiders.
%s traded in. Trade chat finally worked.
%s from a run through the Deadmines. Boosting pays.
%s handed over in Booty Bay. No questions.
%s for crafting. Tip appreciated, tip demanded.
%s in gifts from a generous guildmate.
%s of food and water money. Mage life.
%s taken at the Gadgetzan rate.
%s from customers who could not find a portal.
%s in trade. The barkeep of Goldshire is jealous.
%s collected. Rez, buff and a small invoice.
%s through trades. An auction house of one.]],
otherMoney = [[
%s from elsewhere. The Bronze Dragonflight may be involved.
%s from nowhere. Check the timeways.
%s of mystery gold. SI:7 is asking questions.
%s turned up. A goblin engineer denies everything.
%s from the Twisting Nether, probably.
%s of unexplained coin. Definitely not from a gold seller.
%s appeared, as if by arcane magic.
%s from somewhere between here and Winterspring.
%s of odd jobs for odd gnomes.
%s found down the back of a kodo.
%s of windfall. The Titans provide.
%s from sources the Kirin Tor will not discuss.
%s showed up. Old Gods whispering about it.
%s from miscellaneous dungeon business.
%s of side hustle in Booty Bay.
%s arrived. Ravenholdt says nothing.
%s of coin with no paper trail.
%s gained. The Steamwheedle Cartel knows.
%s of bonus gold. Tell no dwarf.
%s from who knows where in Azeroth.]],
moneyMaker = [[
Best money maker: %s. Azeroth's finest.
Most gold comes from %s. The goblins approve.
A fortune built on %s, one copper at a time.
Secret to riches: %s. Keep it out of trade chat.
Funds the epic mount with %s.
Profession that pays: %s.
Top earner: %s. Farming spots are jealous.
Where does the gold come from? From %s.
Owes the mount to %s.
Would be riding a ram on credit without %s.
The Stormwind bank thanks %s.
Business model: %s, and a full hearthstone cooldown.
Made a name in Gadgetzan through %s.
Income of choice: %s.
Lives off %s like a true Steamwheedle.
A dynasty founded on %s.
Trade Prince of %s.
Gets rich slowly through %s. Very Ironforge.
Sponsored this patch by %s.
Number one source of shiny things: %s.]],
moneyPit = [[
Biggest money pit: %s. No surprise in Stormwind.
Most gold goes on %s. The guild bank weeps.
The wallet's raid boss: %s.
Financial wipe caused by %s.
Keeps %s in business, single handed.
Favourite way to delay the epic mount: %s.
Where does the gold go? To %s.
Sworn fealty, and all silver, to %s.
Would have an epic mount by now, if not for %s.
The gold has hearthed. It lives with %s.
Top expense: %s. The quartermaster is delighted.
Sends every copper to %s.
Nemesis identified: %s.
Weakness: %s. Murlocs could exploit this.
In a long-term relationship with %s.
The money trail leads to %s every time.
Exalted with %s, the expensive way.
Farms all day to feed %s.
Bankrupted, lovingly, by %s.
Number one gold sink: %s.]],
shopping = [[
%s spent at vendors. Exalted with shopping.
%s on vendor goods. Arrows, soul bags and regret.
%s to the innkeeper, who wants the hearthstone set there.
%s on Dalaran sharp from a man in Goldshire.
%s handed to vendors from Teldrassil to Tanaris.
%s on reagents. Ankhs and candles add up.
%s at the goblin's stall. All sales final.
%s of Freshly Baked Bread and friends.
%s spent. Limited stock is now unlimited fun.
%s on ammunition. Hunter life.
%s to merchants. Still no bigger bag.
%s on Rough Arrows nobody should be using.
%s in Booty Bay prices. Robbery with a parrot.
%s across the counter, grey items sold right back.
%s on Flash Powder. Sneaking is not cheap.
%s to the pet vendor. Needed that snake.
%s on tabards and other essentials.
%s of vendor shopping, buyback tab untouched.
%s to the Steamwheedle retail empire.
%s spent. Camping the limited recipe was worth it.]],
training = [[
%s paid to trainers. New rank, same button.
%s on spell ranks. Frostbolt, rank expensive.
%s to the class trainer in Ironforge or wherever.
%s on training. The mount fund sobbed.
%s to learn things the raid leader expects already.
%s for new abilities, three of them on the bars.
%s on Riding. Legs are free, sadly.
%s to profession trainers. Artisan of spending.
%s for ranks. Rank 1 was perfectly good.
%s to the trainer, who never says thank you.
%s in Stormwind tuition.
%s to be taught by someone who just stands there.
%s of training. Level up, pay up.
%s on talents' little friends.
%s for skills. Still stands in the fire.
%s to First Aid masters. Bandage scholar.
%s to the warlock trainer. The demon wants a cut.
%s on upgrades, ding after ding.
%s to trainers. Gold sinks have faces.
%s learned the hard way, at the trainer.]],
flightFare = [[
%s spent on flights. The gryphon eats well.
%s in wyvern and gryphon fares.
%s to flight masters. Walking the Barrens is free.
%s on flight paths, AFK for every one.
%s of gryphon tickets and no window seat.
%s for the scenic route over the Searing Gorge.
%s to Dungar Longdrink and colleagues.
%s on bats. Undercity air is not free.
%s on hippogryph fares. Very leafy service.
%s to skip a zeppelin queue.
%s flown. Went for a sandwich somewhere over Arathi.
%s to flight masters who never chat.
%s on birds, to save three minutes of jogging.
%s of fares. Hearthstone was on cooldown.
%s paid to sit on a beast and wait.
%s on travel. The wind rider sends an invoice.
%s in fares to a zone with the wrong quest.
%s to fly over mobs that would have killed.
%s of flying. No mount, no choice.
%s for flights. The gryphon knows the name.]],
auctionSpent = [[
%s spent at the auction house. BiS or bust.
%s on auctions. Could have farmed it. Did not.
%s in bids against one stubborn gnome.
%s to the auction house for one green with stamina.
%s on linen, because First Aid waits for nobody.
%s on a Bind on Equip. No regrets until tomorrow.
%s buying mats at twice the farming price.
%s in deposits for things nobody bought.
%s to sellers in Ironforge. They cheered.
%s on a twink that will rule Warsong Gulch.
%s on a bag. A very big bag.
%s outbidding a bot, probably.
%s at auction. Buyout pressed before reading.
%s on elixirs for a raid that got cancelled.
%s to goblin auctioneers, straight faced.
%s on a recipe already known.
%s for upgrades replaced by the next quest.
%s on a vanity pet. Priorities.
%s of auction house. The farming spot was busy.
%s bid and won. Mostly spent.]],
mailSpent = [[
%s posted away. The bank alt eats first.
%s through the mailbox to a level 1 gnome.
%s mailed. Twink funding is a serious business.
%s to the alt army.
%s sent from the Goldshire mailbox.
%s in the post. Postage extra, love free.
%s mailed to "Bankpally". Sure.
%s sent to a friend who just needs mount money.
%s by gryphon post, or however it works.
%s shipped to an alt that never logs in.
%s posted. The postman retired on this.
%s mailed with a Small Gift.
%s sent. The guild bank wishes it were that lucky.
%s to the enchanter alt, for dust.
%s in envelopes across Azeroth.
%s mailed. COD was not used. Saint.
%s sent to a name with too many accents.
%s posted. An hour's delivery, a lifetime's debt.
%s mailed to the bank alt, secretly the richest.
%s by mail, straight past the Stormwind toll.]],
tradeSpent = [[
%s given in trades. Mages everywhere rejoice.
%s traded away. "Can u spare mount money" worked.
%s in tips for water and portals.
%s to a rogue for one lockbox.
%s for enchants in trade. Crusader glows are not free.
%s handed to summoning warlocks.
%s traded for a dungeon boost.
%s across the trade window in Orgrimmar or Stormwind.
%s to beggars outside the bank.
%s paid to crafters, mats supplied.
%s given away. Paladin levels of charity.
%s for a port to a city five minutes away.
%s traded to a level 5 with a sad story.
%s in trades. Ninja prevention fee.
%s to a guildmate, who promises to pay back.
%s dropped on a duel bet. Never again.
%s traded. The buffs were good though.
%s to the trade window, gone like Vanish.
%s handed over. The gnome ran off giggling.
%s in trades. Generous or gullible.]],
otherSpent = [[
%s spent elsewhere. Lost in the Twisting Nether.
%s on sundries. Ask the Bronze Dragonflight.
%s vanished. A rogue is suspected.
%s unaccounted for. SI:7 is on it.
%s to mystery causes in Azeroth.
%s spent. Talent respecs hide in here somewhere.
%s on things even the Kirin Tor cannot trace.
%s through a hole in the Traveler's Backpack.
%s of petty cash, gnome sized it was not.
%s on undisclosed goblin business.
%s disappeared into Gadgetzan.
%s on "other". Very warlock.
%s gone. Pickpocketed, perhaps.
%s spent where no book can follow.
%s on odds and ends from the far end of Kalimdor.
%s to the Scarlet donation box, by accident.
%s went somewhere nice. Winterspring, maybe.
%s on extras, like every good twink.
%s of spending with no hearthstone home.
%s gone. The Old Gods have it now.]],
auctionsSold = [[
%s auction{s} sold. The goblins take their cut.
%s sale{s} at the auction house. Linen moves fast.
%s auction{s} sold. Undercut everybody by a copper.
%s sale{s}. The mailbox is glowing.
%s auction{s} gone. A baron of Gadgetzan.
%s sale{s}. Someone paid that for a healing potion.
%s auction{s} sold to people too busy to farm.
%s sale{s}. Trade Prince in training.
%s auction{s} sold. The deposit came home safe.
%s sale{s}. Peacebloom empire expanding.
%s auction{s}. Ore baron of Azeroth.
%s sale{s}. The auctioneer knows the name.
%s auction{s} sold without one relist. A miracle.
%s sale{s}. Greens nobody wanted, wanted.
%s auction{s} flipped like a gnoll pancake.
%s sale{s}. Stonks, as the goblins say.
%s auction{s} sold. Enchanting mats are a lifestyle.
%s sale{s}. Rent on the Stormwind mansion covered.
%s auction{s}. The market fears this trader.
%s sale{s} and the bags still are not empty.]],
bestSale = [[
Best auction: %s. The buyer is still crying.
One sale made %s. Somebody misread the zeros.
%s from one auction. Epic day at the mailbox.
A single item fetched %s. Goblins applauded.
%s in one sale. Undercut nobody, got paid anyway.
Sold one thing for %s. Retiring to Booty Bay.
%s for one auction. Mount fund: healthy.
One buyer, %s, no regrets on this side.
%s from a single listing. BoEs are a blessing.
The big one: %s. Framed the mail.
%s in one go. Trade Prince behaviour.
Somebody paid %s. Bless that paladin, whoever it was.
Record sale: %s. Gadgetzan still talks of it.
%s for something that fell off a random boar.
One auction, %s. The auctioneer winked.
%s landed. Better than any raid drop.
A %s sale. Buyout pressed without thinking, thankfully.
%s from one listing. The market is irrational and lovely.
Top sale %s. Epic mount, here we come.
%s. One auction. Zero effort.]],
bestBuy = [[
Biggest purchase: %s. The mount fund never recovered.
Spent %s in one click. Buyout is a dangerous button.
%s on one thing. Epic taste.
One purchase: %s. Trade chat heard the scream.
%s in a single go. Goblins rang a bell.
Dropped %s at once. A whole raid consumable budget.
%s on one item. Better be BiS.
The big splurge: %s. No refunds in Azeroth.
%s gone in one handshake with a vendor.
Record purchase %s. The wallet needs a rez.
Paid %s once. Still farming it back.
%s, one click, confirm, silence.
A %s shopping trip with one item in it.
%s at once. Gadgetzan loves a big spender.
Largest bill: %s. Wiped the savings.
%s on a single thing. It had better glow.
One buy of %s. The bank alt fainted.
%s down in one go, like a warlock's health.
Splashed %s. A kodo could have been had.
%s. One purchase. Zero hesitation.]],
bestRepair = [[
Biggest repair bill: %s. That was some wipe.
%s in one repair. Every boss had a go.
One visit to the smith: %s. Armour was mostly holes.
%s to fix it all. Durability: rumour.
Worst bill %s. Molten Core sends regards.
%s at once. The anvil filed for overtime.
Record repair: %s. The Spirit Healer helped.
%s in one go. All items red.
A %s repair. The little armour man was bright red.
%s to the blacksmith, who kissed the coin.
%s after one very educational evening.
Paid %s to stop looking like a ghoul's lunch.
%s of repairs. Fall damage counts, apparently.
One bill, %s. Stratholme was not kind.
%s. Should have taken the shield off first.
%s to repair. Onyxia breathed on it.
Top repair %s. Tank life in Azeroth.
%s for one patch up. Murlocs, a lot of them.
%s. The smith named an anvil in thanks.
%s in one sitting. Rez sickness for the wallet.]],
outOfRange = [[
%s time{s} out of range. The healer sends regards.
%s "Out of range". Gnome arms are not that long.
%s out of range error{s}. Hunters feel seen.
%s time{s} too far away. Try walking, hero.
%s "Out of range". The murloc was laughing.
%s swing{s} at thin air across Westfall.
%s out of range. Frostbolt is not a postal service.
%s time{s} shouting at a mob in the next zone.
%s range fail{s}. Charge would have helped.
%s "Out of range". The boss moved, honest.
%s time{s} too far. The tank ran off again.
%s out of range. Gnome problems, probably.
%s spell{s} not delivered. Return to sender.
%s time{s} poking a gryphon sized gap.
%s "Out of range". Keybind mashed regardless.
%s range error{s}. Thirty yards is a suggestion, apparently.
%s time{s} too far to claim the glory.
%s out of range, still pressing it.
%s "Out of range". Closer. No, closer.
%s miss{es} by a country mile of the Barrens.]],
facing = [[
%s time{s} facing the wrong way. Spin to win.
%s "wrong way"{s}. The mob is behind you.
%s cast{s} at the scenery. Lovely trees.
%s time{s} turned around by a kobold.
%s wrong way{s}. Keyboard turners unite.
%s time{s} fighting a wall in the Deadmines.
%s facing error{s}. The murloc ran behind. Again.
%s time{s} showing the enemy the cape.
%s wrong way{s}. Mouse turning is free.
%s "wrong way"{s}. Gnomish compass broken.
%s swing{s} at nothing, very gracefully.
%s time{s} admiring Elwynn mid-fight.
%s wrong direction{s}. The boss got a nice back view.
%s time{s} moonwalking through combat.
%s facing fail{s}. A rogue was involved.
%s time{s} backwards. Strafe harder.
%s "wrong way"{s}. Fear does that. So does panic.
%s cast{s} aimed at Stranglethorn in general.
%s time{s} spun like a warrior without a target.
%s wrong way{s}. The target is over there. No, there.]],
noPower = [[
%s time{s} without enough mana or rage. Drink first.
%s empty bar{s}. Conjured water exists.
%s "Not enough mana". The tank pulled anyway.
%s time{s} dry. Innervate, anyone?
%s press{es} on an empty blue bar.
%s "Not enough rage". Calmness is a problem.
%s time{s} out of energy. Tick, tick, tick.
%s empty tank{s}. Evocation was on cooldown.
%s "Not enough mana". Wand time.
%s time{s} OOM. The healer's lament.
%s button{s} pressed with nothing to pay with.
%s time{s} broke, magically speaking.
%s time{s} dry. Spirit is not a dump stat.
%s dry spell{s}. Literally.
%s time{s} begging the bar to fill.
%s "Not enough rage". Go hit something first.
%s empty bar{s}. Mana potions stayed in the bags.
%s time{s} the five second rule was ignored.
%s "OOM" moment{s}. The wipe followed.
%s time{s} out of juice in Azeroth.]],
bagsFull = [[
%s time{s} with full bags. So much linen.
%s "Inventory is full". Grey items forever.
%s full bag{s}. Runecloth has taken over.
%s time{s} unable to loot. Delete the Murloc Eyes.
%s bag crunch{es}. Get a bigger bag, the goblin says.
%s "Inventory is full". Quest items from two zones ago.
%s time{s} choosing between fish and fish.
%s full bag{s}. The hoarder of Ironforge.
%s "Inventory is full". Soul shards did this.
%s time{s} loot was left on a corpse to weep.
%s overflow{s}. The bank is full too.
%s time{s} stuffed. Sixteen slots are not enough.
%s bag{s} full. Those Broken Fangs are not precious.
%s time{s} playing bag Tetris mid dungeon.
%s full bag{s}. Quiver taking a whole slot.
%s "Inventory is full" right as the epic dropped.
%s time{s} carrying Light Feathers for no reason.
%s bag jam{s}. Hearth, vendor, repeat.
%s time{s} too rich in junk.
%s full bag{s}. A walking auction house.]],
helpless = [[
%s thing{s} tried while dead or stunned. Optimism.
%s time{s} mashing buttons as a ghost.
%s attempt{s} from beyond the graveyard.
%s "You're dead" warning{s}. Watch me anyway.
%s time{s} arguing with a Hammer of Justice.
%s stunned button mash{es}. The paladin was smug.
%s time{s} drinking a potion slightly too late.
%s ghostly effort{s}. Spirit Healer unimpressed.
%s time{s} Kidney Shot and still trying.
%s "can't do that" moment{s}. Release, friend.
%s spell{s} cast by a corpse. None landed.
%s time{s} pressing Blink while very dead.
%s attempt{s} to hearth as a ghost.
%s stubborn click{s} on the floor of Molten Core.
%s time{s} denying death. Reincarnation not included.
%s stunned protest{s}. War Stomp got you.
%s effort{s} from a body on the ground.
%s time{s} too dead to bandage.
%s effort{s} while the soulstone sat unclicked.
%s time{s} refusing to accept the wipe.]],
bosses = [[
%s boss{es} downed. Loot council is nervous.
%s boss{es} down. Somewhere VanCleef sighs.
%s boss kill{s}. Screenshot or it did not happen.
%s boss{es} felled. DKP well spent.
%s boss{es} sent back to respawn.
%s boss{es} downed. Still no drop.
%s kill{s} on bosses who had lovely speeches.
%s boss{es}. The Scarlet Monastery is hiring again.
%s boss{es} down. Only some stood in the fire.
%s boss{es} flattened before the weekly reset.
%s boss{es} dead. "Ez," said someone on the floor.
%s boss{es} looted of everything but dignity.
%s big bad{s} down. Azeroth is briefly safe.
%s boss{es}. The shaman totems did the work, surely.
%s boss{es} dropped. Roll Need, roll Greed, roll eyes.
%s boss fight{s} won. Threat meter obeyed, mostly.
%s boss{es} retired from active duty.
%s boss{es}. Legend of the Deadmines.
%s boss{es} down. Leeroy would be proud.
%s boss{es} cleared, trash and all.]],
wipes = [[
%s wipe{s}. Run back, it builds character.
%s wipe{s}. Who had the soulstone?
%s full wipe{s}. The Spirit Healer knows the group.
%s wipe{s}. "It was lag."
%s wipe{s}. The repair vendor cheers.
%s wipe{s}. Somebody pulled.
%s wipe{s}. The hunter's pet brought friends.
%s wipe{s}. Ankh up, shaman.
%s wipe{s}. Explaining the fight again, slowly.
%s wipe{s}. One brave mage lived.
%s wipe{s}. The graveyard run record stands.
%s wipe{s}. "One more try," they said.
%s wipe{s}. Fire was stood in, repeatedly.
%s wipe{s}. Healer drinking. Tank pulling.
%s wipe{s}. Loot: none. Memories: many.
%s wipe{s}. Divine Intervention saved nobody.
%s wipe{s}. Fear Ward was somewhere else.
%s wipe{s}. Onyxia has more whelps for you.
%s wipe{s}. Guild chat is very quiet.
%s wipe{s}. Release spirit, release pride.]],
notReady = [[
%s time{s} not ready. Bio break.
%s "Not ready"{s}. Still drinking.
%s not ready{s}. Forgot to repair.
%s time{s} holding up the whole raid.
%s "Not ready"{s}. Stuck on the flight path.
%s not ready{s}. Buffs expired, naturally.
%s time{s} clicking the red one.
%s "Not ready"{s}. Out of reagents again.
%s not ready{s}. The kettle outranks Ragnaros.
%s time{s} still at the auction house.
%s "Not ready"{s}. Summon me please.
%s not ready{s}. Looking for the Deadmines entrance.
%s time{s} eating. Well Fed takes commitment.
%s "Not ready"{s}. Wrong spec, wrong gear, wrong zone.
%s not ready{s}. The raid leader has noted it.
%s time{s} making healthstones at the last second.
%s "Not ready"{s}. The dog needed walking.
%s not ready{s}. Fishing was going well.
%s time{s} dead at the ready check.
%s "Not ready"{s}. Honest, at least.]],
ooms = [[
Said oom %s time{s}. Nobody read it.
%s oom call{s}. The tank pulled anyway.
%s time{s} announcing an empty blue bar.
%s "oom"{s}. Three letters, one wipe.
%s oom warning{s}. Drinking now, leave me be.
%s time{s} crying oom in party chat.
%s "oom"{s}. The healer's mating call.
%s oom report{s}. Water vendor on speed dial.
%s time{s} too thirsty to carry on.
%s "oom"{s}. Mage, more water please.
%s oom message{s} between sips.
%s time{s} oom before the second pack.
%s "oom"{s}. Should have used rank 1.
%s oom shout{s}. Wanding with dignity.
%s time{s} dry as Tanaris.
%s "oom"{s}. Mana Tide was not coming.
%s oom alert{s}. Sit, drink, pray.
%s time{s} begging for Blessing of Wisdom.
%s "oom"{s}. Spirit Tap, do your thing.
%s oom confession{s} this adventure.]],
brbs = [[
Said brb %s time{s}. Some of them were true.
%s brb{s}. The group waited. And waited.
%s time{s} stepping out mid dungeon.
%s "brb"{s}. Kettle, door, cat.
%s brb{s}. Back in minutes, give or take an hour.
%s time{s} left standing in the Deadmines doorway.
%s "brb"{s}. Follow was not on.
%s brb{s}. Came back to a graveyard.
%s time{s} promising to be right back.
%s "brb"{s}. Auto attack held the fort.
%s brb{s}. A mob found the body.
%s time{s} AFK with a polite note.
%s "brb"{s}. Snack quest accepted.
%s brb{s}. The warlock kept the summon warm.
%s time{s} vanishing without being a rogue.
%s "brb"{s}. Right back, in patch day time.
%s brb{s}. Bio breaks of legend.
%s time{s} brb on the zeppelin.
%s "brb"{s}. The raid aged.
%s brb{s}. Mostly came back.]],
gzs = [[
Said gz %s time{s}. A pillar of the guild.
%s gz{s}. Every ding deserves one.
%s time{s} cheering a stranger's level.
%s "gz"{s}. Guild chat's finest.
%s gz{s}, some of them even meant.
%s time{s} congratulating an epic drop through tears.
%s "gz"{s}. Typed without looking.
%s gz{s}. Morale officer of Azeroth.
%s time{s} saying grats to a new level 60.
%s "gz"{s}. Two letters of pure support.
%s gz{s}. Jealousy well hidden.
%s time{s} clapping for a new mount.
%s "gz"{s}. Never missed a ding.
%s gz{s}. Exalted with politeness.
%s time{s} hyping the guild.
%s "gz"{s} while silently wanting that sword.
%s gz{s}. Friend to every levelling alt.
%s time{s} first to say grats.
%s "gz"{s}. A generous soul in Ironforge.
%s gz{s} delivered, no questions asked.]],
whispersOut = [[
%s whisper{s} sent. Some were answered.
%s whisper{s}. "Can I get a port?"
%s secret{s} sent across Azeroth.
%s whisper{s}. Recruiting, gossiping or begging.
%s whisper{s} sent. Checked the name twice, sometimes.
%s message{s} in purple.
%s whisper{s}. "inv pls"
%s whisper{s} to enchanters who were AFK.
%s whisper{s}. Haggling is an art.
%s whisper{s} about that auction price.
%s hush hush note{s}. SI:7 has copies.
%s whisper{s}. "Still looking for a tank?"
%s whisper{s}. At least one to the wrong person.
%s whisper{s} sent. Trade chat was too loud.
%s private word{s} with the guild gossip.
%s whisper{s}. Very popular or very needy.
%s whisper{s} asking where Mankrik's wife is.
%s whisper{s} flung into the void.
%s whisper{s}. A diplomat of the Barrens.
%s whisper{s} sent with love.]],
whispersIn = [[
%s whisper{s} received. So popular.
%s whisper{s}. Half wanted a port.
%s purple line{s} of attention.
%s whisper{s}. Gold sellers included, probably.
%s ping{s} from across Azeroth.
%s whisper{s}. "u there?"
%s whisper{s} mid boss fight, every time.
%s whisper{s}. Fans, mostly.
%s whisper{s} asking for a summon.
%s whisper{s}. The tank is in demand.
%s whisper{s}, some even read.
%s secret{s} delivered.
%s whisper{s}. "can u open lockbox"
%s whisper{s}. Guild drama arrives privately.
%s whisper{s}. Somebody always needs water.
%s whisper{s}. Invite requests and compliments.
%s knock{s} on the chat window.
%s whisper{s}. Famous in Goldshire.
%s whisper{s} from strangers with plans.
%s whisper{s}. Inbox of a hero.]],
longSession = [[
Longest session: %s. The hearthstone is worried.
%s in one sitting. Well rested it was not.
%s without logging off. Elwynn has grown.
One session of %s. Drink some real water.
%s straight. Even the gryphons sleep.
A %s stint in Azeroth. Legendary.
%s at the keyboard. "One more quest."
%s nonstop. A Game Master is concerned.
%s in one go. That was one long Stratholme.
Record sitting: %s. The chair surrendered.
%s without a break. Rest XP weeps.
%s online. The innkeeper sent soup.
%s solid. Sun? Never heard of it.
A %s marathon across Kalimdor.
%s in one login. Murlocs respect that.
%s unbroken. Ding, ding, ding.
%s of pure commitment to the grind.
%s. Could have walked the Barrens twice.
%s on. The real world filed a missing report.
%s in one session. Exalted with the chair.]],
mounts = [[
Mounted up %s time{s}. Giddy up.
%s mount{s}. The steed wants a sit down.
%s time{s} into the saddle.
%s mount up{s}. Dazed in between.
%s time{s} climbing onto the same poor beast.
%s summon{s} of the faithful steed.
%s mount{s}. Kodo, ram or saber, all tired.
%s time{s} riding off dramatically.
%s saddle up{s}. Indoors excluded.
%s time{s} mounted, then aggroed something.
%s mount{s}. The Felsteed charges by the hour.
%s hop{s} into the saddle across Azeroth.
%s time{s} on horseback or thereabouts.
%s mount{s}. Legs are for low levels.
%s time{s} knocked off and straight back on.
%s ride{s} started. Carrot optional.
%s mount up{s}. Very dashing.
%s time{s} saying whoa.
%s mount{s}. The stable master approves.
%s departure{s} at sixty percent speed.]],
petDeaths = [[
%s pet death{s}. Mend Pet was right there.
%s fallen companion{s}. Revive Pet, again.
%s time{s} the pet took one for the team.
%s pet death{s}. The boar deserved better.
%s demon{s} sent home early. Soul shard spent.
%s pet funeral{s} in the Deadmines.
%s time{s} Fluffy tanked too hard.
%s pet death{s}. Growl was left on.
%s goodbye{s} to a very good boy.
%s pet death{s}. Loyalty level: forgiving.
%s time{s} the Voidwalker gave everything.
%s pet wipe{s}. Feed it something nice.
%s pet death{s}. It pulled, it paid.
%s lost friend{s}, temporarily.
%s time{s} the cat met an elite.
%s pet death{s}. Feign Death did not cover them.
%s loss{es} among the menagerie.
%s pet death{s}. The Imp complained throughout.
%s time{s} the pet was left on a ledge.
%s pet death{s}. Stable it next time.]],
broken = [[
%s piece{s} of gear broken. Visit a smith.
%s item{s} turned red. Very festive.
%s broken bit{s}. Fighting in pyjamas.
%s time{s} durability hit zero. Hero.
%s piece{s} smashed. The little armour man is crying.
%s item{s} broken. Hit them with the hilt.
%s gear failure{s} in the field.
%s piece{s} of armour now decorative.
%s break{s}. Repair is a button, you know.
%s item{s} run into the ground.
%s broken thing{s}. Stratholme chewed them up.
%s piece{s} gone to zero. Spirit Healer's handiwork.
%s time{s} the weapon gave up first.
%s gear snap{s}. Thorium is not forever.
%s broken item{s}. Blacksmiths rejoice.
%s piece{s} of kit reduced to rumour.
%s time{s} wearing scrap into battle.
%s item{s} wrecked beyond pride.
%s broken slot{s}. An armoured nudist.
%s piece{s} broken. Onyxia sends no apology.]],
destroyed = [[
%s item{s} destroyed. Gone forever.
%s item{s} deleted. Type DELETE, feel powerful.
%s thing{s} thrown into the Twisting Nether.
%s item{s} binned. Bag space is bag space.
%s piece{s} of clutter destroyed.
%s item{s} obliterated. Vendors never got a chance.
%s thing{s} dumped somewhere in the Barrens.
%s item{s} gone. Hope none were quest items.
%s bit{s} of junk vanquished.
%s item{s} destroyed. Clean bags, clear mind.
%s deletion{s}. No GM can save them.
%s item{s} sacrificed for a better drop.
%s thing{s} tossed. The murlocs can have it.
%s item{s} removed from existence.
%s ruthless cleanup{s}.
%s item{s} binned mid dungeon.
%s thing{s} unmade, Titan style.
%s item{s} gone. Restoration ticket pending, maybe.
%s delete{s}. Grey never stood a chance.
%s item{s} returned to the void.]],
shots = [[
%s screenshot{s}. Pics or it did not happen.
%s screenshot{s} of Azeroth.
%s Print Screen{s}. A photographer.
%s snap{s} for the guild website.
%s screenshot{s}. Mostly sunsets over Westfall.
%s moment{s} captured. Ding shots included.
%s screenshot{s}. The boss posed nicely.
%s picture{s} of a gnome standing somewhere odd.
%s screenshot{s}. Evidence for the loot drama.
%s holiday photo{s} from Winterspring.
%s click{s} of the camera.
%s screenshot{s}. Proof of the epic.
%s postcard{s} from Stranglethorn.
%s screenshot{s}, UI still on.
%s snap{s} of a mount from every angle.
%s screenshot{s}. The folder is enormous.
%s shot{s} of Teldrassil looking pretty.
%s screenshot{s}. One day they will be sorted.
%s picture{s}, a thousand words each.
%s screenshot{s}. Azeroth's paparazzi.]],
}
