-- The adventure journal: what happened to this character, written up a day at a time, and a page for each player met
-- along the way. /boxer journal. It only listens to events and reads names: nothing of the game's is touched, nothing
-- is sent anywhere, and it stays in BoxerUI's saved settings.
local ADDON, ns = ...
local B = ns.B

local MAX_DAYS, MAX_PEOPLE = 200, 300
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end
local function Stamp() return date and date("%Y-%m-%d") or "today" end
local function Now() return time and time() or 0 end
local function Zone() return Readable(GetRealZoneText and GetRealZoneText()) or "parts unknown" end

function B.JournalOn() return B.DB().journal ~= false end
function B.SetJournal(on) B.DB().journal = on and true or false end

-- this character's own book
function B.JournalBook()
    local db = B.DB()
    db.journalBooks = db.journalBooks or {}
    local key = B.CharKey()
    local j = db.journalBooks[key]
    if not j then j = { days = {}, people = {}, zones = {}, firsts = {} }; db.journalBooks[key] = j end
    return j
end

local function Today()
    local j, stamp = B.JournalBook(), Stamp()
    local d = j.days[#j.days]
    if not d or d.date ~= stamp then
        j.count = (j.count or 0) + 1
        d = { date = stamp, n = j.count, zone = Zone(), events = {}, quests = 0 }
        j.days[#j.days + 1] = d
        while #j.days > MAX_DAYS do table.remove(j.days, 1) end
    end
    return d
end

function B.JournalAdd(kind, a, b)
    if not B.JournalOn() then return end
    local d = Today()
    local e = { k = kind, a = a, b = b, zone = Zone(), s = B.JournalBook().session }
    if B.JournalWhere then e.m, e.x, e.y = B.JournalWhere() end
    d.events[#d.events + 1] = e
    if B.RestTally then local rest = B.RestTally(); if rest[kind] then rest[kind] = rest[kind] + 1 end end
    if B.JournalDraw then B.JournalDraw() end
end

--------------------------------------------------------------------------------
-- The words. An event keeps only what happened; the line is picked when the page is read, the same one every time.
--------------------------------------------------------------------------------
local LINES = {
    level = {
        "Reached level %s. Stood a bit taller.",
        "Level %s! Celebrated with a good shake.",
        "Made it to level %s in %z.",
        "Level %s. Demanded a treat.",
        "Ding! %s. Told everyone, including a squirrel.",
        "Woke up a puppy, going to bed a level %s.",
        "Level %s now. The collar feels tighter.",
        "Hit %s in %z. Did a lap.",
        "Level %s. Practised my serious face.",
        "Another one: %s. I'm basically a legend.",
        "Level %s reached. Nap of honour to follow.",
        "%s! Zoomies all round %z.",
        "%s candles on the cake. Ate the cake.",
        "Level %s. My legs got longer, I checked.",
        "Rose to %s and immediately tripped.",
        "Level %s! Howled it from the nearest rock.",
        "Now a proud level %s. Same ears.",
        "%s! Somebody fetch a ribbon.",
        "Level %s. Feeling beefy.",
        "Grew into level %s overnight. Well, over lunch.",
        "Level %s: still can't catch my tail.",
        "Made %s. Sat very nicely for it.",
        "Level %s in %z. Rolled about to celebrate.",
        "%s at last. The mirror agrees.",
        "Reached %s. Bigger stick, here I come.",
        "Level %s! Wagged until dizzy.",
    },
    zone = {
        "First paws in %s. Sniffed everything.",
        "Came to %s for the first time.",
        "Found %s. Marked it as mine.",
        "Wandered into %s, ears up.",
        "%s! New smells. So many new smells.",
        "Crossed into %s. Pretended I knew the way.",
        "Arrived in %s with muddy feet.",
        "%s. Looks like a good place for a stick.",
        "Discovered %s. Barked at the view.",
        "Trotted into %s like I owned it.",
        "Set foot in %s. Checked for squirrels.",
        "Made it to %s. Only got lost twice.",
        "%s, at last. Nose first.",
        "Poked my snout into %s.",
        "Hello, %s. I brought drool.",
        "%s goes on the map. Tail goes round.",
        "%s! Rolled in something straight away.",
        "Said hello to %s. It did not say hello back.",
        "%s. Found the comfy spot in under a minute.",
        "Nosed around %s until supper.",
        "Reached %s and had a good long stretch.",
        "%s: smells of rain, mud and somebody's lunch.",
        "Padded into %s on quiet paws.",
        "Galloped into %s. Skidded.",
        "%s. Had to stop and scratch first.",
        "Buried a biscuit in %s, for later.",
        "Turned up in %s with twigs in my fur.",
        "%s. Nobody here knows my name. Yet.",
        "Followed my nose all the way to %s.",
        "Chased a butterfly and ended up in %s.",
        "%s! Did three circles before settling in.",
        "Met the air of %s. Approved.",
        "%s. The ground here is very diggable.",
        "Walked into %s tongue first.",
        "First look at %s. Tilted my head.",
        "%s. Heard a noise. Investigated. Was a frog.",
        "Came over the hill and there was %s.",
        "%s. Somewhere in here is a very good stick.",
        "Announced myself to %s with a big sneeze.",
        "%s. Left a paw print by the road.",
        "Found my way to %s. Nobody is more surprised than me.",
        "%s: new rocks to sniff.",
        "Splashed into %s.",
        "%s. I've seen worse. I've slept in worse.",
        "Crept into %s in case of cats.",
        "%s. Wagged so hard I fell over.",
        "Entered %s looking very brave.",
        "%s. Stared at it until it felt familiar.",
        "Got to %s before my ears did.",
        "%s, the land of unsmelled things.",
        "Had a drink from a puddle in %s.",
        "%s. Ten out of ten, would trot again.",
        "Tumbled down a bank into %s.",
        "%s. Rumour has it there are snacks.",
        "Waddled into %s after far too much breakfast.",
        "%s! I have questions, mostly about food.",
        "Arrived in %s and immediately needed a nap.",
        "%s. Every bush needs checking.",
        "Sauntered into %s, very casual.",
        "%s. The locals looked at me funny.",
        "Dragged my bed as far as %s.",
        "%s. Gave it a suspicious boof.",
        "New ground under my paws: %s.",
        "%s. Wind in my jowls the whole way.",
        "Came to %s chasing my own shadow.",
        "%s. Could live here. Won't, but could.",
        "Sniffed the signpost. It said %s.",
        "%s. Lost a slobber rope at the border.",
        "Bounded into %s like a fool.",
        "%s. Kept one ear up, just in case.",
        "Saw %s with my own two squinty eyes.",
        "%s. Filed under: places with squirrels.",
        "Popped into %s to see what the fuss was.",
        "%s. Not a sofa in sight.",
        "Wriggled under a fence and found %s.",
        "%s! Barked once so they'd know.",
        "Reached %s with sore paws and a big grin.",
        "%s. Added it to my rounds.",
        "Marched into %s, chest out, chin up.",
        "%s. The grass here tickles.",
        "Snuffled my way into %s.",
        "%s. A fine place to lose a ball.",
        "Wound up in %s. Meant to do that.",
        "%s. Smelled adventure, and also fish.",
        "Paid %s a visit.",
        "%s. Yawned at the scenery, in a nice way.",
        "Hopped the border into %s.",
        "%s. Somebody here drops food, I can tell.",
        "Leapt into %s before looking.",
        "%s. Looked back once, then carried on.",
        "Took the long way to %s and enjoyed all of it.",
        "%s. My nose may never recover.",
        "Rocked up in %s, fashionably late.",
        "%s. Checked under every rock for treats.",
        "Dug a little hole in %s, just to say hello.",
        "Howdy, %s. Mind the drool.",
        "%s. Got a new favourite tree.",
        "Put the first paw down in %s. Then the other three.",
        "%s. Bigger than it looked from the road.",
        "Scampered into %s.",
        "%s. Felt a zoomie coming on.",
        "Introduced myself to %s, rear end first.",
        "%s. It has potential, and dirt.",
        "Ambled into %s with nowhere to be.",
        "%s. Sat down and took it all in.",
        "Charged into %s. Ran back. Crept in properly.",
        "%s. Somewhere new to shed on.",
        "Found %s hiding behind a big hill.",
        "%s. Heard there was digging. Came at once.",
        "Peeked into %s from behind a rock.",
        "%s. Gave myself the grand tour.",
        "Breezed into %s smelling of the last place.",
        "%s! This calls for a happy dance.",
        "Crossed the line into %s and felt taller.",
        "%s. Made a friend. It was a stump.",
        "Flopped down in %s and called it explored.",
    },
    death = {
        "Came to grief in %z. Walked it off as a ghost.",
        "Lost an argument in %z.",
        "Took an unplanned nap in %z.",
        "Played dead in %z. Too well.",
        "%z bit back.",
        "Flopped in %z. The spirit healer didn't even look up.",
        "Had a lie down in %z, not by choice.",
        "Found out in %z that I am not that tough.",
        "Ran back to my body across %z. Good exercise.",
        "%z: one, me: nil.",
        "Chewed off more than I could chew in %z.",
        "Saw the grey world from %z. No treats there.",
        "Bit the dust in %z. Did not care for the taste.",
        "%z had other plans for me.",
        "Woke up without my body in %z.",
        "Got flattened in %z. Like a pancake, but sadder.",
        "Zigged in %z when I should have zagged.",
        "Poked something in %z that poked back harder.",
        "Rest in pieces, %z.",
        "Made friends with the floor in %z.",
        "That's another repair bill from %z.",
        "Barked at the wrong thing in %z.",
        "Had a long chat with the spirit healer near %z.",
        "%z: ten toes up.",
        "Went floppy in %z.",
        "I meant to lie down in %z. Honest.",
    },
    close = {
        "Nearly a goner in %z. Nearly.",
        "Got out of %z by a whisker.",
        "One sneeze from disaster in %z.",
        "Tail between legs, but alive, in %z.",
        "%z almost had me. Almost.",
        "Survived %z on a sliver and a prayer.",
        "That was close. %z will hear of this.",
        "Legged it out of trouble in %z.",
        "Had about one whisker of health left in %z.",
        "Got home from %z on three paws and a wish.",
        "%z: saw my life flash by. Mostly dinners.",
        "Wobbled out of %z, still breathing.",
        "Held on in %z by a single claw.",
        "Nearly became a rug in %z.",
        "Panted for ages after that one in %z.",
        "%z tried. I was faster. Barely.",
        "Heart still thumping after %z.",
        "Ran away bravely in %z.",
    },
    dungeon = {
        "Went below into %s.",
        "Braved %s with friends.",
        "%s. Brought a stick, just in case.",
        "Down the hole into %s.",
        "%s smelled of old bones. Perfect.",
        "Stuck close to the pack in %s.",
        "Marched into %s, hackles up.",
        "Off to %s. Promised not to pull anything.",
        "Squeezed through the swirly door into %s.",
        "%s! Dibs on nothing, I'm very polite.",
        "Crept into %s with my nose on the floor.",
        "%s awaits. Had a snack first.",
        "Followed the tank into %s, mostly.",
        "Dared the dark of %s.",
        "Trotted into %s whistling.",
        "Padded through the portal to %s.",
        "%s. Dripping, echoing and full of people who want a word.",
        "Rallied the pack for %s.",
    },
    rare = {
        "Ran down %s in %z. Good find!",
        "%s won't be bothering anyone again.",
        "Sniffed out %s. Rare scent, rare catch.",
        "Spotted %s in %z and did not hesitate.",
        "%s thought nobody would find them. I have a nose.",
        "Bagged %s. Strutted about it.",
        "A silver dragon! %s, in %z. Pounced.",
        "Caught %s napping in %z.",
        "Treed %s. Well, cornered.",
        "%s was hiding in %z. Not well enough.",
        "Fetched %s off the rare list.",
        "Met %s once. That was all it took.",
        "Dug %s out of its hole in %z.",
        "Told %s it was nothing personal.",
    },
    blue = {
        "Fetched a first blue treasure: %s.",
        "Dug up %s. The first blue one!",
        "Blue! %s. Carried it around all day.",
        "%s, my first blue thing. Won't drop it.",
        "Found %s and showed everybody.",
        "Got %s. Licked it to make it mine.",
        "%s! Blue as a winter nose.",
        "A blue one: %s. Polished it on my ear.",
        "Won %s and pretended to be calm.",
        "%s, first of the blues. Framed the moment.",
        "Brought home %s like a dead pigeon, proudly.",
        "Pawed at %s until I believed it.",
    },
    epic = {
        "AN EPIC. %s. Tail has not stopped.",
        "First purple thing ever: %s.",
        "%s. Purple. I had to sit down.",
        "Howled the house down over %s.",
        "%s is mine. I will be sleeping on it.",
        "Purple! %s! Ran laps. Many laps.",
        "%s. I may never take it off.",
        "Got %s. Fainted a little.",
        "The heavens opened: %s.",
        "%s, my precious squeaky toy.",
        "Told a stranger about %s. Twice.",
        "%s. Even my fleas are impressed.",
    },
    duelwon = {
        "Won a duel against %s. Was humble for a moment.",
        "%s asked for a duel and got one.",
        "Pinned %s fair and square.",
        "Beat %s. Shook paws after.",
        "%s learned about the famous left paw.",
        "Out-scrapped %s. Still wagging.",
        "Sat %s down on their own tail.",
        "%s tapped out. Good sport.",
        "Bonked %s in a friendly way.",
        "Duel with %s: me, by a nose.",
        "Made %s eat a little dust.",
        "%s challenged. Tucked them in for a nap.",
        "Showed %s the old bark and swing.",
        "Flag up, %s down. Lovely.",
    },
    duellost = {
        "Lost a duel to %s. The sun was in my eyes.",
        "%s won the duel. This round.",
        "%s flattened me. I let them, obviously.",
        "Rolled over for %s. Rematch pending.",
        "%s had better moves today.",
        "Blame the dirt in my nose: %s won.",
        "%s sent me to the floor. Nice floor.",
        "Let %s have that one. Best of three.",
        "%s was very good. Annoyingly good.",
        "Got my ears boxed by %s.",
        "%s won. I was thinking about sausages.",
        "Lost to %s. Telling no one but this book.",
        "Underestimated %s. Noted.",
        "A lesson from %s, free of charge.",
    },
    green = {
        "First green find: %s. Wagged.",
        "Picked up %s, my first green.",
        "%s! Green! Fancy.",
        "Buried my nose in %s, my first green.",
        "%s, and it's green. Sniffed it twice.",
        "A bit of colour in my life: %s.",
        "Turned up %s. Moving up in the world.",
        "Green at last! %s.",
        "%s. No more dull white things for me.",
        "Carried %s home in my mouth.",
    },
    bag = {
        "Found a bag: %s. Room for more sticks.",
        "My first bag: %s.",
        "%s. More pockets, more snacks.",
        "Got %s. Already filled it with rubbish.",
        "A bag! %s! I could fit a cat in that.",
        "%s joins the collection of one.",
        "More room, thanks to %s.",
        "Strapped on %s. Ready to hoard.",
        "%s: new home for old bones.",
        "Fetched %s and filled it with sticks.",
    },
    shoulders = {
        "Shoulders at last: %s. Looking broad.",
        "First shoulders: %s.",
        "%s on. I now have Shoulders.",
        "Strutted about in %s.",
        "%s. Doorways will have to widen.",
        "Got %s. Suddenly very important.",
        "Put on %s and flexed.",
        "%s sits nicely on a boxer.",
        "Shoulder day: %s.",
        "Wore %s backwards first. Fixed it.",
    },
    cap = {
        "Topped out %s. Good dog.",
        "%s, as high as it goes.",
        "%s. Nothing left to learn, so they say.",
        "Mastered it: %s. Treat, please.",
        "Can't get any better at this: %s.",
        "%s. Top dog.",
        "Hit the ceiling with %s.",
        "All done learning: %s. My head is full.",
        "%s, maxed. Took a bow wow.",
        "They ran out of things to teach me: %s.",
    },
    chain = {
        "Saw a long tale through: %s.",
        "The end of a long road: %s.",
        "Finished %s, and all the running about before it.",
        "%s, done and dusted. My legs remember.",
        "Fetched the last piece of %s.",
        "Tied the last knot on %s.",
        "%s: every step of it, all mine.",
        "Followed %s to the very end.",
        "The story of %s closes. Wagged at the ending.",
        "%s finished. Somebody owes me a biscuit.",
        "Ran errands for ages and finally wrapped up %s.",
    },
    wife = {
        "Found Mankrik's wife. She had been there all along.",
        "Mankrik's wife. Found. Finally.",
        "Sniffed out Mankrik's wife. Nobody else could.",
        "Told Mankrik where she was. He took it badly.",
        "One wife, belonging to Mankrik, located.",
        "Barrens mystery solved: there she is.",
    },
    stitches = {
        "Met %s. %s won.",
        "%s came up the road. I should have moved.",
        "Tried to play with %s. Bad idea.",
        "%s wanted a hug. I declined, too late.",
        "Saw what %s is made of. Did not like it.",
        "%s taught me to look both ways on that road.",
    },
    drop = {
        "%s finally dropped.",
        "At long last, %s.",
        "%s! Only took forever.",
        "Dug and dug, and there it was: %s.",
        "%s turned up. I had nearly given up.",
        "Finally! %s. I was going grey.",
        "Shook enough bushes and out fell %s.",
        "%s. About time.",
        "The last one to have %s was the last one I checked.",
        "Got %s at last. Never speak of the wait.",
        "%s! Nearly ate it out of relief.",
        "Patience paid: %s.",
        "Found %s. Nobody move.",
    },
    ganked = {
        "%s had me in their sights when I fell in %z.",
        "Jumped by %s in %z.",
        "%s snuck up on me in %z. Rude.",
        "Remember the name: %s, %z.",
        "%s didn't even sniff first. %z.",
        "Never saw %s coming in %z.",
        "%s caught me mid-scratch in %z.",
        "Ambushed by %s. %z is on my list.",
        "%s pounced while I was busy in %z.",
        "%z: %s started it.",
        "I shall remember the smell of %s. %z.",
        "%s flattened me in %z and didn't even wave.",
    },
    kill = {
        "Beat %s in %z.",
        "%s fell to me in %z.",
        "Saw off %s in %z. My patch now.",
        "%s picked the wrong dog in %z.",
        "Chased %s down in %z.",
        "Stood my ground against %s in %z.",
        "%s started something in %z. I finished it.",
        "Sent %s running back from %z.",
        "%s met my business end in %z.",
        "One growl, one fight, no more %s. %z.",
        "Won a scrap with %s out in %z.",
        "Taught %s some manners in %z.",
    },
    recap = {
        "%s.",
        "Dungeon done: %s.",
        "Back out, tongue hanging: %s.",
        "For the record: %s.",
        "The pack did well. %s.",
        "Home from the deep: %s.",
        "Wrote it down before I forgot: %s.",
        "Everyone still had their tails. %s.",
        "What a run! %s.",
        "Shook off the cobwebs. %s.",
        "Survived to tell it: %s.",
    },
}
local QUIET = {
    "A quiet day. Naps were had.",
    "Nothing much. Chewed a stick, watched the clouds.",
    "Mostly scratched behind the ear.",
    "Slept by the fire. No regrets.",
    "Pottered about. Smelled a few things.",
    "A lazy one. The best kind.",
    "Sat on a warm rock for ages.",
    "Did a bit of this and a bit of that.",
    "No adventures. Excellent nap count.",
    "Watched the fishing, did none.",
    "Had a good scratch and called it a day.",
    "Nothing bit me. A fine day.",
    "Stared out of a window of an inn.",
    "Saved my energy for tomorrow.",
}

local QUESTS = {
    "Handed in %d quests.",
    "Did %d jobs for people. Got no belly rubs.",
    "Fetched things %d times. Good dog.",
    "%d errands run, %d rewards sniffed.",
    "Helped out %d times today.",
    "Ticked %d things off the list.",
    "Delivered on %d promises.",
    "%d quests down. Paws tired.",
}
local ONEQUEST = {
    "Handed in one quest.",
    "Ran one errand. Did it well.",
    "One job done. Earned a sit down.",
    "Helped one person. They seemed pleased.",
    "Fetched one thing for one stranger.",
}

function B.JournalLine(e, seed)
    local set = LINES[e.k]
    if not set then return "" end
    local pick = 0
    for c in (tostring(e.a or "") .. (e.k == "zone" and "" or tostring(e.zone or ""))):gmatch(".") do
        pick = (pick * 31 + c:byte()) % 100003
    end
    if e.k ~= "zone" then pick = pick + (seed or 0) end
    local line = set[pick % #set + 1]
    local s, z = tostring(e.a or ""), tostring(e.zone or "parts unknown")
    return (line:gsub("%%s", function() return s end):gsub("%%z", function() return z end))
end

function B.JournalDay(d)
    local out = {}
    for i, e in ipairs(d.events) do out[#out + 1] = B.JournalLine(e, d.n + i) end
    if d.quests == 1 then out[#out + 1] = ONEQUEST[d.n % #ONEQUEST + 1]
    elseif d.quests > 1 then out[#out + 1] = (QUESTS[(d.n + d.quests) % #QUESTS + 1]:gsub("%%d", tostring(d.quests))) end
    if #out == 0 then out[1] = QUIET[d.n % #QUIET + 1] end
    return out
end

--------------------------------------------------------------------------------
-- People
--------------------------------------------------------------------------------
-- a unit's name, when it is another player and the game lets us read it
local function Who(unit)
    if not (UnitExists and Readable(UnitExists(unit)) and Readable(UnitIsPlayer(unit))) then return end
    if Readable(UnitIsUnit and UnitIsUnit(unit, "player")) then return end
    local name, realm = UnitName(unit)
    name, realm = Readable(name), Readable(realm)
    if not name or name == "Unknown" then return end
    if realm and realm ~= "" then name = name .. "-" .. realm end
    local _, class = UnitClass(unit)
    return name, Readable(class)
end

local function Trim(j)
    local all = {}
    for name, p in pairs(j.people) do if not p.note then all[#all + 1] = { name, p.last or 0 } end end
    local total = 0
    for _ in pairs(j.people) do total = total + 1 end
    table.sort(all, function(a, b) return a[2] < b[2] end)
    for i = 1, math.min(#all, total - MAX_PEOPLE) do j.people[all[i][1]] = nil end
end

function B.JournalPerson(name, class)
    local j = B.JournalBook()
    local p = j.people[name]
    if not p then
        p = { first = Stamp(), zone = Zone(), grouped = 0, dungeons = 0, trades = 0, duels = 0 }
        j.people[name] = p
        p.last = Now()
        Trim(j)
    end
    p.class = class or p.class
    p.last, p.seen = Now(), Stamp()
    return p
end

-- once a day for each thing done with each person
local function Did(name, class, what)
    if not B.JournalOn() then return end
    local old = B.JournalBook().people[name]
    local before = old and old.first ~= Stamp() and old.seen ~= Stamp() and old.seen
    local p = B.JournalPerson(name, class)
    p.on = p.on or {}
    if p.on[what] ~= Stamp() then p.on[what] = Stamp(); p[what] = (p[what] or 0) + 1 end
    if B.JournalMeet then B.JournalMeet(name) end
    if B.JournalTouch then B.JournalTouch(p) end
    if before then B.Print("you've met " .. name .. " before (last on " .. before .. "). /boxer journal") end
    if B.JournalDraw then B.JournalDraw() end
end

local function Group()
    if not (IsInGroup and IsInGroup()) then return end
    local _, kind = IsInInstance()
    local raid = IsInRaid and IsInRaid()
    if raid then return end                              -- forty strangers are not friends yet
    for i = 1, 4 do
        local name, class = Who("party" .. i)
        if name then
            Did(name, class, "grouped")
            if kind == "party" then Did(name, class, "dungeons") end
        end
    end
end

function B.JournalAddTarget()
    local name, class = Who("target")
    if not name then B.Print("target another player first"); return end
    B.JournalPerson(name, class)
    B.Print(name .. " is in the journal")
    return name
end

function B.JournalNote(name, text)
    local p = name and B.JournalBook().people[name]
    if not p then return end
    text = (text or ""):match("^%s*(.-)%s*$")
    p.note = text ~= "" and text:sub(1, 200) or nil
    return true
end

function B.JournalForget(name)
    B.JournalBook().people[name] = nil
end

B.JournalWho = Who

--------------------------------------------------------------------------------
-- Listening
--------------------------------------------------------------------------------
-- a game message's format turned into a pattern: "%s" and "%1$s" both catch a name
local function Pattern(format)
    if type(format) ~= "string" then return end
    local p = format:gsub("%%%d?%$?s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.-)")
    return "^" .. p .. "$"
end

local function Quality(link)
    local n = link:match("|cnIQ(%d)")
    if n then return tonumber(n) end
    if link:find("|cff1eff00", 1, true) then return 2 end
    if link:find("|cff0070dd", 1, true) then return 3 end
    if link:find("|cffa335ee", 1, true) then return 4 end
    return 0
end

local function Loot(message)
    for _, f in ipairs({ LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF }) do
        local pattern = Pattern(f)
        local link = pattern and message:match(pattern)
        if link then
            local q = Quality(link)
            if B.JournalLoot then B.JournalLoot(link, q) end
            if B.JournalKeepLoot then B.JournalKeepLoot(link, q) end
            local kind = q == 4 and "epic" or q == 3 and "blue"
            local firsts = B.JournalBook().firsts
            if kind and not firsts[kind] and B.JournalOn() then
                firsts[kind] = true
                B.JournalAdd(kind, link:match("|h%[(.-)%]|h") or "something shiny")
            end
            return
        end
    end
end

local function Duel(message)
    local me = UnitName("player")
    for _, f in ipairs({ DUEL_WINNER_KNOCKOUT, DUEL_WINNER_RETREAT }) do
        local pattern = Pattern(f)
        if pattern then
            local one, two = message:match(pattern)
            if one and two then
                -- "%2$s has fled from %1$s": the numbers say which catch is the winner
                local first = f:match("%%(%d)%$s")
                local winner, loser = one, two
                if first == "2" then winner, loser = two, one end
                local other = winner == me and loser or loser == me and winner or nil
                if other then
                    B.JournalAdd(winner == me and "duelwon" or "duellost", other)
                    Did(other, nil, "duels")
                    local p = B.JournalBook().people[other]
                    if p then local k = winner == me and "won" or "lost"; p[k] = (p[k] or 0) + 1 end
                end
                return
            end
        end
    end
end

local low, partner, partnerClass = false, nil, nil

function B.JournalEvent(event, a, b)
    if not B.JournalOn() then return end
    if event == "PLAYER_LEVEL_UP" then B.JournalAdd("level", a)
    elseif event == "PLAYER_DEAD" then B.JournalAdd("death")
    elseif event == "QUEST_TURNED_IN" then local d = Today(); d.quests = d.quests + 1
        if B.RestTally then local rest = B.RestTally(); rest.quests = rest.quests + 1 end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        local inside, kind = IsInInstance()
        local zone = Readable(GetRealZoneText and GetRealZoneText())
        if not zone or zone == "" then return end
        local j = B.JournalBook()
        Today()
        if inside and (kind == "party" or kind == "raid") then
            local d = Today()
            d.inside = d.inside or {}
            if not d.inside[zone] then d.inside[zone] = true; B.JournalAdd("dungeon", zone) end
        elseif not inside and not j.zones[zone] then
            j.zones[zone] = true
            B.JournalAdd("zone", zone)
        end
        Group()
    elseif event == "GROUP_ROSTER_UPDATE" then Group()
    elseif event == "CHAT_MSG_LOOT" then if Readable(a) then Loot(a) end
    elseif event == "CHAT_MSG_SYSTEM" then if Readable(a) then Duel(a) end
    elseif event == "UNIT_HEALTH" then
        local hp, max = UnitHealth("player"), UnitHealthMax("player")
        if not (Readable(hp) and Readable(max)) or max <= 0 then return end          -- hidden in some fights
        if hp > 0 and hp / max < 0.08 then low = true
        elseif hp == 0 then low = false
        elseif low and hp / max > 0.35 then low = false; B.JournalAdd("close") end
    elseif event == "LOOT_OPENED" then
        local class = UnitClassification and Readable(UnitClassification("target"))
        if (class == "rare" or class == "rareelite") and Readable(UnitIsDead("target")) then
            local name = Readable(UnitName("target"))
            local d = Today()
            d.rares = d.rares or {}
            if name and not d.rares[name] then
                d.rares[name] = true; B.JournalAdd("rare", name)
                if B.JournalMoment and IsInGroup and IsInGroup() then
                    for i = 1, 4 do local who = Who("party" .. i); if who then B.JournalMoment(who, "Brought down " .. name .. " together.") end end
                end
            end
        end
    elseif event == "TRADE_SHOW" then partner, partnerClass = Who("NPC")
    elseif event == "UI_INFO_MESSAGE" then
        if Readable(b) and b == ERR_TRADE_COMPLETE and partner then Did(partner, partnerClass, "trades"); partner = nil end
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_DEAD", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
                     "GROUP_ROSTER_UPDATE", "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM", "LOOT_OPENED",
                     "TRADE_SHOW", "UI_INFO_MESSAGE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
if ev.RegisterUnitEvent then ev:RegisterUnitEvent("UNIT_HEALTH", "player") end
ev:SetScript("OnEvent", function(_, event, a, b) pcall(B.JournalEvent, event, a, b) end)
