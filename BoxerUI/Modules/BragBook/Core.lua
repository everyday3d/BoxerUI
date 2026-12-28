-- Made from BragBook\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Brag Book: the numbers worth showing off, counted from the day it is installed, for each character.
--   /brag                  open the book
--   /brag say|party|raid|guild     tell them the highlights (only when I ask)
--   /brag reset yes        tear the pages out and start again
-- Fight records come from the game's own damage meter: this game does not hand addons the combat log.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local addon = {}
ns.addon = addon
_G.BragBookAPI = addon

local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) or false end
local function Plain(v, kind) if v == nil or Secret(v) or type(v) ~= kind then return nil end return v end

local PREFIX = "|cff33d6c0Brag Book:|r "
local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say(PREFIX .. tostring(msg)) end

--------------------------------------------------------------------------------
-- The pages: { section, { key, words, how it reads, best } }. "best" keeps the highest instead of adding up
--------------------------------------------------------------------------------
addon.PAGES = {
    { "Fighting", {
        { "kills", "Killing blows" }, { "critters", "Critters murdered" }, { "deaths", "Deaths" },
        { "life", "Longest life", "time", true }, { "bestDamage", "Most damage in a fight", nil, true },
        { "bestDps", "Best damage per second", nil, true }, { "bestHealing", "Most healing in a fight", nil, true },
        { "bestMove", "Biggest move in a fight", nil, true },
        { "damage", "Damage done" }, { "healing", "Healing done" }, { "interrupts", "Interrupts" },
    } },
    { "Getting about", {
        { "foot", "Walked and ran", "yards" }, { "ridden", "Ridden", "yards" }, { "swum", "Swam", "yards" },
        { "flights", "Flights taken" }, { "airtime", "Time in the air", "time" }, { "jumps", "Jumps" }, { "hearths", "Hearthed home" },
    } },
    { "Riches", {
        { "earned", "Gold earned", "money" }, { "spent", "Gold spent", "money" }, { "richest", "Richest ever", "money", true },
        { "bestPay", "Biggest single payday", "money", true }, { "rares", "Blue items looted" }, { "epics", "Purple items looted" },
    } },
    { "Deeds", {
        { "quests", "Quests handed in" }, { "fish", "Fish and junk reeled in" }, { "levels", "Levels gained" }, { "played", "Time played", "time" },
    } },
}
local BEST = {}
for _, page in ipairs(addon.PAGES) do for _, row in ipairs(page[2]) do if row[4] then BEST[row[1]] = true end end end

local db, mine
local session = {}

local function Key()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "")
end

function addon.InitDB()
    BragBookDB = BragBookDB or {}
    db = BragBookDB
    db.characters = db.characters or {}
    local k = Key()
    db.characters[k] = db.characters[k] or { since = time and time() or 0 }
    mine = db.characters[k]
    -- the first tries at the hit and move records are wiped once, on every character
    if db.hitReset ~= 1 then
        for _, c in pairs(db.characters) do c.bestHit, c.bestMove, c.bestMoveName = nil, nil, nil end
        db.hitReset = 1
    end
    -- a character still carrying the trial hit counter starts its move record over (the counter goes, so this runs once)
    for _, c in pairs(db.characters) do
        if c.hitsHidden or c.hitsRead then c.bestMove, c.bestMoveName, c.hitsHidden, c.hitsRead = nil, nil, nil, nil end
    end
    return mine
end
local function Mine() return mine or addon.InitDB() end

-- the game keeps lifetime statistics of its own, from the character's first day. Where it has one I use it; my own
-- count stays for the rest, and for any the game leaves blank ("--" does not always mean none)
local STATS = {
    kills = 1487, critters = 108, deaths = 60, falls = 114, drowned = 112, duelsWon = 319, duelsLost = 320,
    flights = 349, hearths = 353, quests = 98, fish = 1456, dungeons = 932, summoned = 2277, lols = 1066,
    meals = 347, drinks = 346, bandages = 344, richest = 334, earned = 328, questMoney = 326, vendorMoney = 921,
}
local COIN = { Gold = 10000, Silver = 100, Copper = 1 }
function addon.FromGame(key)
    local id = STATS[key]
    if not (id and GetStatistic) then return nil end
    local ok, words = pcall(GetStatistic, id)
    if not ok or type(words) ~= "string" then return nil end
    words = words:gsub(",", "")
    local money
    for n, coin in words:gmatch("(%d+)|T[^|]-(%a+)Icon[^|]*|t") do money = (money or 0) + tonumber(n) * (COIN[coin] or 0) end
    local n = money or tonumber(words:match("^%d+"))
    if n and n > 0 then return n end
end

function addon.Get(key) return addon.FromGame(key) or Mine()[key] or 0 end

-- time played over the whole account: the game does not tell addons, so I add up the characters the book has met
function addon.Account()
    Mine()
    local total, count = 0, 0
    for _, book in pairs((db and db.characters) or {}) do
        if (book.played or 0) > 0 then total, count = total + book.played, count + 1 end
    end
    return total, count
end
function addon.Session(key) return session[key] or 0 end

function addon.Add(key, n)
    if not n or n <= 0 then return end
    local m = Mine()
    m[key] = (m[key] or 0) + n
    session[key] = (session[key] or 0) + n
end

-- what was counted in the wrong place goes to the right one
function addon.Move(from, to, n)
    local m = Mine()
    n = math.min(n, m[from] or 0)
    if n <= 0 then return end
    m[from], session[from] = m[from] - n, math.max(0, (session[from] or 0) - n)
    addon.Add(to, n)
end

-- the name of the move that holds the record
function addon.MoveName(name) Mine().bestMoveName = name end
addon.Describe = addon.Describe or {}
function addon.Describe.bestMove(value, now)
    local name = not now and Mine().bestMoveName
    if name and (value or 0) > 0 then return addon.Format(value) .. " (" .. name .. ")" end
end

-- true when it beats the book
function addon.Best(key, value)
    if not value or value <= 0 then return false end
    if value > (session[key] or 0) then session[key] = value end
    local m = Mine()
    if value > (m[key] or 0) then m[key] = value; return true end
    return false
end

-- a tally keeps a count for each name (zones, spells); what is shown is whichever leads
local function Bump(book, key, name, n)
    book[key] = book[key] or {}
    book[key][name] = (book[key][name] or 0) + n
end
function addon.Tally(key, name, n)
    Bump(Mine(), key, name, n or 1)
    Bump(session, key, name, n or 1)
end
function addon.Top(tally)
    local best, most = nil, 0
    for name, n in pairs(tally or {}) do
        if n > most or (n == most and best and name < best) then best, most = name, n end
    end
    return best
end

-- the words for a row: this login's when "now" is set
function addon.Value(key, how, now)
    local value
    if now then value = session[key] else value = addon.FromGame(key) or Mine()[key] end
    -- a few numbers say more than their count: the boss they were against (set in Extra.lua)
    if addon.Describe and addon.Describe[key] then
        local words = addon.Describe[key](value, now)
        if words then return words end
    end
    if how == "text" then return addon.Top(value) or "-" end
    return addon.Format(value or 0, how)
end

-- is a row shown? My tick, else the row's own start
function addon.Shown(row)
    local show = db and db.show
    if show and show[row[1]] ~= nil then return show[row[1]] end
    return not row[5]
end
function addon.SetShown(key, on)
    if not db then addon.InitDB() end
    db.show = db.show or {}
    db.show[key] = on and true or false
    if addon.Redraw then addon.Redraw() end
end

function addon.Reset()
    local k = Key()
    addon.InitDB()
    db.characters[k] = { since = time and time() or 0 }
    mine, session = db.characters[k], {}
end

--------------------------------------------------------------------------------
-- How a number reads
--------------------------------------------------------------------------------
local function Commas(n)
    local s = tostring(math.floor(n + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

function addon.Format(value, how)
    value = value or 0
    if how == "yards" then
        if value >= 1760 then return string.format("%.1f miles", value / 1760) end
        return Commas(value) .. " yards"
    elseif how == "time" then
        local s = math.floor(value)
        if s >= 86400 then return string.format("%dd %dh", math.floor(s / 86400), math.floor(s / 3600) % 24) end
        if s >= 3600 then return string.format("%dh %dm", math.floor(s / 3600), math.floor(s / 60) % 60) end
        return string.format("%dm %ds", math.floor(s / 60), s % 60)
    elseif how == "money" then
        local g, s, c = math.floor(value / 10000), math.floor(value / 100) % 100, math.floor(value) % 100
        if g > 0 then return string.format("%sg %ds %dc", Commas(g), s, c) end
        if s > 0 then return string.format("%ds %dc", s, c) end
        return c .. "c"
    end
    return Commas(value)
end

-- What I picked to brag about, by clicking it in the book
function addon.Picked(key)
    return db ~= nil and db.brag ~= nil and db.brag[key] == true
end
local MOST = 12             -- enough to show off, not enough to flood the chat
function addon.TogglePick(key)
    if not db then addon.InitDB() end
    db.brag = db.brag or {}
    if db.brag[key] then db.brag[key] = nil; return false end
    local count = 0
    for _ in pairs(db.brag) do count = count + 1 end
    if count >= MOST then addon.Print("That is " .. MOST .. " brags already. Click one again to drop it."); return false end
    db.brag[key] = true
    return true
end

-- how each number is announced; {s} is dropped when there is only one. No "he" or "she": it has to fit anyone
local PHRASES = {
    kills = "%s killing blow{s} landed. Next of kin would like a word.",
    critters = "%s critter{s} murdered. Squirrels everywhere are in hiding.",
    deaths = "%s death{s}. The Spirit Healer now asks for 'the usual?'",
    life = "Once survived a whole %s. Scholars are still baffled.",
    bestDamage = "%s damage in one fight. Somebody's mother has complained.",
    bestDps = "%s damage a second. Please stand well back.",
    bestHealing = "%s healed in one fight. Somebody kept standing in the fire.",
    damage = "%s damage dealt. Most of it on purpose.",
    healing = "%s healed. You're welcome, you ungrateful lot.",
    interrupts = "%s cast{s} shut right up. Rude, and proud of it.",
    foot = "%s on foot. The boots have filed a complaint.",
    ridden = "%s ridden. The mount wants a union.",
    swum = "%s swum, mostly looking for the way out.",
    flights = "%s flight{s} taken. Still no peanuts.",
    airtime = "%s in the air, clinging to a very tired bird.",
    jumps = "%s jump{s}. Reason: none whatsoever.",
    hearths = "%s trip{s} home by hearthstone. Misses the bed.",
    earned = "%s earned. Form an orderly queue to borrow some.",
    spent = "%s blown. No regrets. Some regrets.",
    richest = "Once held %s at the same time. Witnesses wept.",
    bestPay = "Best payday: %s. Spent it immediately.",
    rares = "%s blue{s} looted. Fancy.",
    epics = "%s purple{s} looted. Autographs at the mailbox.",
    quests = "%s quest{s} handed in, without reading a single one.",
    fish = "%s catch{es} reeled in. The smell follows.",
    levels = "%s level{s} gained. Grass remains untouched.",
    played = "%s played. Send snacks and sunlight.",
    perfect = "Perfect 100s rolled: %s. The dice are being investigated.",
    falls = "%s fatal fall{s}. Gravity remains undefeated.",
    ones = "%s roll{s} of exactly 1. A true talent.",
    drowned = "Drowned %s time{s}. Breathing is apparently optional.",
    deathZone = "Favourite place to die: %s. Five stars, would perish again.",
    afk = "%s AFK. Probably a sandwich.",
    deadTime = "%s spent dead. It's very restful, apparently.",
    repairs = "%s paid in repairs. The blacksmith bought a boat.",
    duelsWon = "%s duel{s} won. The losers claim lag.",
    duelsLost = "%s duel{s} lost. Definitely lag.",
    groups = "%s group{s} joined. Some even said hello.",
    dungeons = "%s dungeon{s} entered. Not all were escaped with dignity.",
    raised = "Raised from the dead %s time{s}. Basically a zombie.",
    summoned = "Summoned %s time{s}. Walking is for peasants.",
    lols = "Said lol %s time{s}. Actually laughed: unconfirmed.",
    emotes = "%s emote{s}. Such drama.",
    dances = "%s dance{s}. Nobody asked for a single one.",
    meals = "%s meal{s} eaten, sitting on the floor like an animal.",
    drinks = "%s drink{s} sat down for. Hydration champion.",
    potions = "%s potion{s} chugged. Ingredients unknown.",
    bandages = "%s bandage{s} used. Basically a doctor.",
    resting = "%s lounging in inns and cities. Elite loitering.",
    spell = "Favourite button: %s. The others feel left out.",
    longFlight = "Longest flight: %s. No movie was shown.",
    zone = "Practically lives in %s. The neighbours have noticed.",
    herbs = "%s herb{s} picked. For medicinal reasons.",
    ore = "%s vein{s} mined. Somebody else was walking to that one.",
    skins = "%s hide{s} skinned. Do not ask.",
    crafted = "%s thing{s} crafted. Quality not guaranteed.",
    cooked = "%s snack{s} cooked. No survivors reported yet.",
    rollsWon = "%s loot roll{s} won. The group is still upset.",
    greys = "%s piece{s} of grey junk sold. A business mogul.",
    greyGold = "%s made from grey junk. Trash tycoon.",
    questMoney = "Quests have paid out %s. Still calls it volunteering.",
    vendorMoney = "Vendors have paid out %s for things found on corpses.",
    mailMoney = "The mail has delivered %s. No questions, please.",
}
-- two more ways to say each one, so a brag is not the same joke every time
local MORE = {
    kills = { "%s killing blow{s}. Stole most of them at the last second.", "%s foe{s} finished off. The healer did all the work." },
    critters = { "%s critter{s} slain. A true hero of the meadow.", "%s critter{s} down. The bunnies have put up wanted posters." },
    deaths = { "%s death{s}. Owns a loyalty card at the graveyard.", "Died %s time{s}. All part of the plan. What plan? Shh." },
    life = { "Longest life: %s. A personal miracle.", "Stayed alive for %s. Mostly by hiding." },
    bestDamage = { "%s damage in one fight. The target was level 1.", "%s damage in one fight. Calm down, it's only a boar." },
    bestDps = { "%s damage a second. Threat? Never heard of it.", "%s damage a second, with eyes closed." },
    bestHealing = { "%s healed in one fight. Nobody said thank you.", "%s healed in one fight. The warlock kept tapping." },
    damage = { "%s total damage. The furniture was not spared.", "%s damage dealt. Violence was, in fact, the answer." },
    healing = { "%s healed. Running a free clinic, apparently.", "%s healed. Out of mana and out of patience." },
    interrupts = { "%s cast{s} stopped mid-sentence. How rude.", "%s interrupt{s}. Also does this in real conversations." },
    foot = { "%s on foot. Could have taken a flight.", "%s travelled on foot, a good chunk of it the wrong way." },
    ridden = { "%s in the saddle. Walking funny now.", "%s ridden. Never once washed the mount." },
    swum = { "%s swum. Still smells of murloc.", "%s of swimming, fully dressed in plate." },
    flights = { "%s flight{s}. Screamed on every one.", "%s flight{s}. The gryphon asks for a lighter passenger." },
    airtime = { "%s airborne. Basically a pilot now.", "%s of flying, mostly spent making tea." },
    jumps = { "%s jump{s}. The knees have resigned.", "%s jump{s}. Still can't get over that fence." },
    hearths = { "Hearthed %s time{s}. Homesick is an understatement.", "%s hearthstone escape{s}. A brave retreat." },
    earned = { "%s earned. Still won't pay for a mount upgrade.", "%s earned, honestly. Mostly honestly." },
    spent = { "%s spent. The vendors send birthday cards.", "%s gone. It was a very nice hat." },
    richest = { "Peak wealth: %s. Briefly royalty.", "Had %s once. Tells everyone, constantly." },
    bestPay = { "Biggest payday: %s. Don't ask where it came from.", "%s in one go. The auction house is investigating." },
    rares = { "%s blue{s} looted. Vendored the lot.", "%s blue{s} looted. Somebody else needed those." },
    epics = { "%s purple{s}. Stands by the mailbox to show them off.", "%s purple{s}. Gear score has gone to the head." },
    quests = { "%s quest{s} done. Still just an errand runner.", "%s quest{s}. Has delivered more mail than the postman." },
    fish = { "%s catch{es}. Catch of the day, every day, sadly.", "%s catch{es}. One of them was a boot." },
    levels = { "%s level{s} gained. Still stands in fire.", "%s level{s} up. Mum is so proud. Probably." },
    played = { "%s played. The chair has moulded to shape.", "%s played. 'One more quest' was a lie." },
    perfect = { "Rolls of 100: %s. Spent all the luck on a grey.", "Perfect rolls: %s. Accusations are flying." },
    falls = { "%s fall{s} to certain death. That shortcut was not short.", "%s fall{s}. Believed in flying. Was wrong." },
    ones = { "Rolled a 1 %s time{s}. Even the dice feel bad.", "%s roll{s} of 1. Please nobody stand nearby." },
    drowned = { "%s drowning{s}. The murlocs sold tickets.", "Drowned %s time{s}. Forgot about the little blue bar." },
    deathZone = { "Dies mostly in %s. Has a parking space there.", "%s: come for the scenery, stay because of the corpse run." },
    afk = { "%s AFK. The character has started a new life.", "%s away. 'Back in one minute', they said." },
    deadTime = { "%s as a ghost. Very peaceful. Great view.", "%s dead. Longer than some relationships." },
    repairs = { "%s in repairs. The armour is mostly patches now.", "%s on repairs. Stop face-tanking the floor." },
    duelsWon = { "%s duel{s} won, all against lower levels.", "%s win{s} outside the city gates. Such glory." },
    duelsLost = { "%s duel{s} lost. 'Was not even trying.'", "%s duel{s} lost. Keyboard unplugged, obviously." },
    groups = { "%s group{s} joined. Left some before the wipe.", "%s group{s}. 'Can you summon?' every single time." },
    dungeons = { "%s dungeon{s}. Pulled something extra in each.", "%s dungeon run{s}. Need-rolled on everything." },
    raised = { "%s resurrection{s}. Priests have started charging.", "Brought back %s time{s}. The afterlife keeps sending returns." },
    summoned = { "%s summon{s}. Has never found a meeting stone.", "Summoned %s time{s}, like a very lazy demon." },
    lols = { "%s lol{s}, delivered with a completely straight face.", "Typed lol %s time{s}. Comedy is alive." },
    emotes = { "%s emote{s}. Should be on the stage.", "%s emote{s}. Mostly pointing and laughing." },
    dances = { "%s dance{s}, on mailboxes, naturally.", "%s dance{s}. Has exactly one move." },
    meals = { "%s meal{s}. Mostly conjured bread.", "%s meal{s} eaten mid-dungeon while everyone waited." },
    drinks = { "%s drink{s}. 'Mana break' is a lifestyle.", "%s drink{s} while the tank ran ahead anyway." },
    potions = { "%s potion{s}. Glows faintly in the dark.", "%s potion{s}, all saved too long and drunk too late." },
    bandages = { "%s bandage{s}. Holding together with linen.", "%s bandage{s}, each one interrupted at least once." },
    resting = { "%s resting in town. Professional bench warmer.", "%s in inns. The innkeeper wants rent." },
    spell = { "Presses %s like it owes money.", "Has one button, and it is %s." },
    longFlight = { "A %s flight, and not one snack.", "Longest flight: %s. Aged visibly." },
    zone = { "%s is home now. Forwarding the mail there.", "Spends all day in %s. Claims to be leaving soon." },
    herbs = { "%s herb{s}. The bags smell like a salad.", "%s herb{s} snatched from under other people." },
    ore = { "%s vein{s}. Covered in dust and very pleased.", "%s vein{s}. Ninja miner at large." },
    skins = { "%s hide{s}. The wildlife has concerns.", "%s hide{s}. Smells exactly how you'd think." },
    crafted = { "%s thing{s} made. Some of them even work.", "%s creation{s}. All listed at triple the price." },
    cooked = { "%s dish{es}. Chef of the year, self awarded.", "%s snack{s} cooked over an open fire indoors." },
    rollsWon = { "%s roll{s} won. 'Sorry, misclicked.'", "%s loot roll{s} won. Friendships lost: several." },
    greys = { "%s grey{s} sold. Vendor of the month.", "%s piece{s} of junk hauled across the world." },
    greyGold = { "%s from junk. One orc's trash.", "%s earned selling broken teeth. A real career." },
    questMoney = { "%s in quest pay. Below minimum wage.", "Quest givers have coughed up %s. Cheapskates." },
    vendorMoney = { "%s from vendors, who have seen things.", "%s from selling pocket lint and wolf paws." },
    mailMoney = { "%s by mail. Definitely not a scam.", "The mailbox has coughed up %s. Favourite box in town." },
}
-- the town crier: each brag takes the next pair, so the same opening is not shouted twice running
local OPENERS = {
    "HEAR YE, HEAR YE! News of the mighty %s:",
    "ATTENTION, AZEROTH! An announcement about %s:",
    "BREAKING NEWS! %s has done some things:",
    "Ladies, gentlemen and murlocs... presenting %s:",
    "STOP EVERYTHING. %s would like to be admired:",
    "The town crier, paid in cheese, reports that %s:",
    "URGENT RAID WARNING! %s is feeling impressive:",
    "From the people who brought you standing in fire, it's %s:",
}
local CLOSERS = { "Beat that.", "No autographs, please.", "Applause is mandatory.", "This has been a public service.",
    "Statues may be built at your convenience.", "Questions? Too bad.", "Tips accepted in gold.", "Back to standing in fire." }
local turn = 1
-- Jokes.lua holds one joke a line
local JOKES = {}
for key, block in pairs(ns.jokes) do
    if type(block) == "string" then
        JOKES[key] = {}
        for line in block:gmatch("[^\r\n]+") do JOKES[key][#JOKES[key] + 1] = line end
    end
end
for key, block in pairs(ns.jokes.coin) do
    local lines = {}
    for line in block:gmatch("[^\r\n]+") do lines[#lines + 1] = line end
    PHRASES[key], MORE[key], JOKES[key] = table.remove(lines, 1), {}, lines
end
for _, line in ipairs(ns.jokes.openers) do OPENERS[#OPENERS + 1] = line end
for _, line in ipairs(ns.jokes.closers) do CLOSERS[#CLOSERS + 1] = line end
addon.jokes = { first = PHRASES, more = MORE, extra = JOKES, openers = OPENERS, closers = CLOSERS }
-- the raid icon a brag starts with, where one suits it. The game draws {rt1} to {rt8} in chat in any language
local STAR, COIN, GEM, CROSS, SKULL = "{rt1}", "{rt2}", "{rt3}", "{rt7}", "{rt8}"
local ICONS = {
    kills = SKULL, critters = SKULL, bestDamage = SKULL, bestDps = SKULL,
    deaths = CROSS, falls = CROSS, drowned = CROSS, deathZone = CROSS, deadTime = CROSS, duelsLost = CROSS,
    perfect = STAR, duelsWon = STAR, life = STAR,
    earned = COIN, spent = COIN, richest = COIN, bestPay = COIN, repairs = COIN, greyGold = COIN,
    questMoney = COIN, vendorMoney = COIN, mailMoney = COIN,
    lootMoney = COIN, tradeMoney = COIN, otherMoney = COIN, moneyMaker = COIN,
    shopping = COIN, training = COIN, flightFare = COIN, auctionSpent = COIN, mailSpent = COIN, tradeSpent = COIN, otherSpent = COIN, moneyPit = COIN, bestSale = COIN, bestBuy = COIN, bestRepair = COIN,
    rares = GEM, epics = GEM,
}
-- with nothing picked, the first few of these that have anything to say
local USUAL = { "falls", "perfect", "kills", "duelsWon", "bestDamage", "foot", "jumps", "earned", "quests", "deaths", "epics" }
local HANDFUL = 5

-- one row as a sentence; nil when there is nothing to say yet
local function Sentence(row)
    local key, how = row[1], row[3]
    if how ~= "text" and (addon.Get(key) or 0) == 0 then return nil end
    local value = addon.Value(key, how)
    if value == "-" then return nil end
    local words = PHRASES[key] or (row[2] .. ": %s.")
    local pick = turn - 1       -- 0 to 19: Jokes2.lua too; two ways here and in MORE, nine more in Jokes.lua
    if pick > 0 and MORE[key] then words = MORE[key][pick] or JOKES[key][pick - #MORE[key]] or words end
    local one = how ~= "text" and addon.Get(key) == 1
    words = words:gsub("{(%a+)}", function(ending) return one and "" or ending end)
    words = words:gsub("%%s", function() return value end)
    return ICONS[key] and (ICONS[key] .. " " .. words) or words
end

addon.Sentence = Sentence
function addon.Since() return Mine().since end

-- the lines worth saying out loud: what I picked, or a handful when I have picked nothing
function addon.Highlights()
    if db and db.turn then turn = db.turn end
    local byKey, chosen, any = {}, {}, false
    for _, page in ipairs(addon.PAGES) do
        for _, row in ipairs(page[2]) do
            byKey[row[1]] = row
            if addon.Picked(row[1]) and addon.Shown(row) then
                any = true
                chosen[#chosen + 1] = Sentence(row)
            end
        end
    end
    if not any then
        for _, key in ipairs(USUAL) do
            local row = byKey[key]
            if row and addon.Shown(row) and #chosen < HANDFUL then chosen[#chosen + 1] = Sentence(row) end
        end
    end
    if #chosen == 0 then return {} end
    chosen[#chosen + 1] = CLOSERS[(turn - 1) % #CLOSERS + 1]
    -- as few chat messages as they fit in
    local name = UnitName and UnitName("player") or "this hero"
    local lines, line = {}, (OPENERS[(turn - 1) % #OPENERS + 1]:gsub("%%s", function() return name end))
    for _, part in ipairs(chosen) do
        if #line + #part + 1 > 240 then lines[#lines + 1] = line; line = part
        else line = line .. " " .. part end
    end
    lines[#lines + 1] = line
    return lines
end
local CHANNELS = { say = "SAY", party = "PARTY", raid = "RAID", guild = "GUILD" }
-- one line on its own, for the brag on the front page
function addon.SendLine(line, where)
    local channel = CHANNELS[where or ""]
    if not (channel and line) then return end
    addon.bragging = true
    if C_ChatInfo and C_ChatInfo.SendChatMessage then C_ChatInfo.SendChatMessage(line, channel)
    elseif SendChatMessage then SendChatMessage(line, channel) end
    addon.bragging = false
end
function addon.Brag(where)
    local channel = CHANNELS[where or ""]
    if not channel then return end
    local lines = addon.Highlights()
    if #lines == 0 then addon.Print("Nothing to brag about yet. Go and do something."); return end
    addon.bragging = true
    for _, line in ipairs(lines) do
        if C_ChatInfo and C_ChatInfo.SendChatMessage then C_ChatInfo.SendChatMessage(line, channel)
        elseif SendChatMessage then SendChatMessage(line, channel) end
    end
    addon.bragging = false
    turn = turn % 20 + 1
    if db then db.turn = turn end       -- carry on where I left off, not at the first joke every login
end

--------------------------------------------------------------------------------
-- Counting
--------------------------------------------------------------------------------
local lastDeath          -- seconds played when I last died, kept in the book as aliveSince

local function Alive()
    local m = Mine()
    m.aliveSince = m.aliveSince or (m.played or 0)
    addon.Best("life", (m.played or 0) - m.aliveSince)
end

-- once a second or so: distance by my speed, time played, time in the air
-- levels need no counting from the day of install: my level says how many I have gained
function addon.Levels()
    local level = UnitLevel and Plain(UnitLevel("player"), "number")
    if level and level > 1 then Mine().levels = level - 1 end
end

-- time played: the game knows it from the character's first day, so I ask it rather than count from my own
function addon.Played(total)
    total = Plain(total, "number")
    if not total or total <= 0 then return end
    local m = Mine()
    -- the life I am timing moves along with the clock, or the jump would look like one very long life
    if m.aliveSince then m.aliveSince = m.aliveSince + (total - (m.played or 0)) end
    m.played = total
end

-- ask, without the answer being written into chat
local quiet = {}
local function Unquiet()
    for _, chat in ipairs(quiet) do chat:RegisterEvent("TIME_PLAYED_MSG") end
    quiet = {}
end
function addon.AskPlayed()
    if not RequestTimePlayed then return end
    for i = 1, _G.NUM_CHAT_WINDOWS or 10 do
        local chat = _G["ChatFrame" .. i]
        if chat and chat.IsEventRegistered and chat:IsEventRegistered("TIME_PLAYED_MSG") then
            chat:UnregisterEvent("TIME_PLAYED_MSG")
            quiet[#quiet + 1] = chat
        end
    end
    RequestTimePlayed()
    -- chat listens again in a moment, so /played still answers me
    if C_Timer then C_Timer.After(3, Unquiet) else Unquiet() end
end

function addon.Tick(elapsed)    addon.Levels()
    addon.Add("played", elapsed)    if UnitOnTaxi and UnitOnTaxi("player") then
        addon.Add("airtime", elapsed)
    else
        local speed = GetUnitSpeed and Plain(GetUnitSpeed("player"), "number") or 0
        if speed > 0 then
            local key = (IsSwimming and IsSwimming() and "swum") or (IsMounted and IsMounted() and "ridden") or "foot"
            addon.Add(key, speed * elapsed)
        end
    end
    if not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then Alive() end
end

local money
function addon.Money(now)
    if not now or Secret(now) then return end
    if money then
        local change = now - money
        if change > 0 then addon.Add("earned", change); addon.Best("bestPay", change)
        else addon.Add("spent", -change) end
    end
    money = now
    addon.Best("richest", now)
end

-- what my line in the damage meter says about the fight that just ended
local function MyRow(kind)
    local DM = _G.C_DamageMeter
    local types, sessions = Enum and Enum.DamageMeterType, Enum and Enum.DamageMeterSessionType
    if not (DM and DM.GetCombatSessionFromType and types and sessions and types[kind]) then return nil end
    local ok, s = pcall(DM.GetCombatSessionFromType, sessions.Current, types[kind])
    if not ok or type(s) ~= "table" then return nil end
    local guid = UnitGUID("player")
    for _, row in ipairs(s.combatSources or {}) do
        local me = row.isLocalPlayer
        if me == nil or Secret(me) then me = Plain(row.sourceGUID, "string") == guid end
        if me then return Plain(row.totalAmount, "number"), Plain(row.amountPerSecond, "number") end
    end
end

-- the game's own pictures in front of the record messages (my chat only: a sent message cannot carry them)
local RECORD_ICONS = {
    bestDamage = "Ability_Warrior_SavageBlow", bestDps = "Spell_Nature_Lightning", bestHealing = "Spell_Holy_Heal",
    bestMove = "Ability_Rogue_Eviscerate",
}
local function Icon(key, texture)
    return "|T" .. (texture or ("Interface\\Icons\\" .. RECORD_ICONS[key])) .. ":16|t "
end

local function Record(key, value, words)
    local before = addon.Get(key)
    if addon.Best(key, value) and before > 0 then addon.Print(Icon(key) .. "New record! " .. words .. ": " .. addon.Format(value)) end
end

-- A toast for a new record: a small glass card near the top of the screen that fades by itself. It takes no clicks.
-- (BoxerUI dresses it like its other pop-ups.)
local toast
addon.TOASTS = false      -- the card and its sound are put away until they have had more testing; chat still tells the record
function addon.Toast(lines)
    if not (CreateFrame and UIParent) then return end
    if not toast then
        toast = CreateFrame("Frame", "BragBookToast", UIParent, "BackdropTemplate")
        toast:SetSize(340, 76)
        toast:SetPoint("TOP", UIParent, "TOP", 0, -170)
        toast:SetFrameStrata("HIGH")
        toast:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        toast:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], 0.96)
        toast:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
        toast.title = toast:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        toast.title:SetPoint("TOP", 0, -12)
        toast.body = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        toast.body:SetPoint("TOP", 0, -36)
        toast.body:SetJustifyH("CENTER")
        toast:SetScript("OnUpdate", function(self, dt)
            self.left = (self.left or 0) - (dt or 0)
            if self.left <= 0 then self:Hide() elseif self.left < 1 then self:SetAlpha(self.left) end
        end)
    end
    toast.title:SetText("NEW RECORD!")
    toast.body:SetText(table.concat(lines, "\n"))
    toast:SetHeight(52 + 20 * #lines)
    if _G.PillboxSparkle then _G.PillboxSparkle(toast, "record") end      -- drifting stars, with Pillbox frames about
    toast.left = 6
    toast:SetAlpha(1)
    toast:Show()
end

-- the move that did the most damage in the fight just ended, from the damage meter's own breakdown of my line
-- the game hides single hits, so this is one move's damage over one fight
local function MoveLine(name, amount)
    return "Biggest " .. (name or "move") .. " yet: " .. addon.Format(amount) .. " in one fight"
end
addon.MoveLine = MoveLine
local function TopMove(told)
    local DM = _G.C_DamageMeter
    local types, sessions = Enum and Enum.DamageMeterType, Enum and Enum.DamageMeterSessionType
    if not (DM and DM.GetCombatSessionSourceFromType and types and sessions) then return end
    local ok, src = pcall(DM.GetCombatSessionSourceFromType, sessions.Current, types.DamageDone, UnitGUID("player"))
    if not ok or type(src) ~= "table" then return end
    local best, id
    for _, spell in ipairs(src.combatSpells or {}) do
        local amount = Plain(spell.totalAmount, "number")
        if amount and amount > (best or 0) then best, id = amount, Plain(spell.spellID, "number") end
    end
    if not best then return end
    local name
    if id and C_Spell and C_Spell.GetSpellName then name = Plain(C_Spell.GetSpellName(id), "string") end
    if not name and id and GetSpellInfo then name = Plain((GetSpellInfo(id)), "string") end
    local texture
    if id and C_Spell and C_Spell.GetSpellTexture then texture = Plain(C_Spell.GetSpellTexture(id), "number") end
    local before, said = addon.Get("bestMove") or 0, nil
    if addon.Best("bestMove", best) then
        addon.MoveName(name)
        if before > 0 then
            local line = MoveLine(name, best)
            addon.Print(Icon("bestMove", texture) .. "New record! " .. line)
            told[#told + 1] = Icon("bestMove", texture) .. line
            said = name
        end
    end
    return src.combatSpells, said
end

function addon.FightOver()
    local told = {}
    local spells, said = TopMove(told)
    if addon.SpellRecords then addon.SpellRecords(spells, told, said) end
    if told[1] and addon.TOASTS then
        addon.Toast(told)
        if addon.RecordSound then addon.RecordSound() end
    end
    local damage, dps = MyRow("DamageDone")
    if damage then addon.Add("damage", damage); Record("bestDamage", damage, "most damage in a fight") end
    if dps and damage and damage > 0 then Record("bestDps", math.floor(dps), "best damage per second") end
    local healing = MyRow("HealingDone")
    if healing then addon.Add("healing", healing); Record("bestHealing", healing, "most healing in a fight") end
    local interrupts = MyRow("Interrupts")
    if interrupts then addon.Add("interrupts", interrupts) end
end

function addon.Killed(attacker, target)
    attacker, target = Plain(attacker, "string"), Plain(target, "string")
    if not attacker or (attacker ~= UnitGUID("player") and attacker ~= UnitGUID("pet")) then return end
    local critter
    for _, unit in ipairs({ "target", "mouseover" }) do
        if target and Plain(UnitGUID(unit), "string") == target and UnitCreatureType then
            critter = Plain(UnitCreatureType(unit), "string") == (_G.BRAGBOOK_CRITTER or "Critter")
            break
        end
    end
    addon.Add(critter and "critters" or "kills", 1)
end

-- only what I loot myself: the chat line says "You receive loot"
function addon.Looted(message)
    message = Plain(message, "string")
    if not message then return end
    local mineFormat = (_G.LOOT_ITEM_SELF or "You receive loot: %s."):match("^(.-)%%s")
    if not mineFormat or message:sub(1, #mineFormat) ~= mineFormat then return end
    local id = message:match("item:(%d+)")
    if not id then return end
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(tonumber(id))
    if not quality and GetItemInfo then quality = select(3, GetItemInfo(tonumber(id))) end
    if quality == 3 then addon.Add("rares", 1) elseif quality == 4 then addon.Add("epics", 1) end
end

local HEARTH = { [8690] = true }
local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_MONEY", "PLAYER_DEAD", "PLAYER_REGEN_ENABLED", "PARTY_KILL", "CHAT_MSG_LOOT",
                     "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "TIME_PLAYED_MSG", "UNIT_SPELLCAST_SUCCEEDED", "LOOT_OPENED" }) do
    pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, a, b, c, d)
    if event == "PLAYER_LOGIN" then
        addon.InitDB()
        if GetMoney then addon.Money(GetMoney()) end
        if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() addon.Tick(1) end) end
        if C_Timer then C_Timer.After(5, function() pcall(addon.AskPlayed) end) end
    elseif event == "TIME_PLAYED_MSG" then addon.Played(a)
    elseif event == "PLAYER_MONEY" then addon.Money(GetMoney())
    elseif event == "PLAYER_DEAD" then
        Alive()
        addon.Add("deaths", 1)
        Mine().aliveSince = Mine().played or 0
    elseif event == "PLAYER_REGEN_ENABLED" then
        if C_Timer then C_Timer.After(1.5, function() pcall(addon.FightOver) end) end
    elseif event == "PARTY_KILL" then addon.Killed(a, b)
    elseif event == "CHAT_MSG_LOOT" then addon.Looted(a)
    elseif event == "QUEST_TURNED_IN" then addon.Add("quests", 1)
    elseif event == "PLAYER_LEVEL_UP" then addon.Add("levels", 1)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a == "player" and Plain(c, "number") and HEARTH[c] then addon.Add("hearths", 1) end
    elseif event == "LOOT_OPENED" then
        if IsFishingLoot and IsFishingLoot() then addon.Add("fish", 1) end
    end
end)

if hooksecurefunc then
    if _G.JumpOrAscendStart then
        hooksecurefunc("JumpOrAscendStart", function()
            if not (IsFalling and IsFalling()) and not (IsSwimming and IsSwimming()) and not (IsFlying and IsFlying()) then addon.Add("jumps", 1) end
        end)
    end
    if _G.TakeTaxiNode then hooksecurefunc("TakeTaxiNode", function() addon.Add("flights", 1) end) end
end

local function Command(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" then
        if addon.Toggle then addon.Toggle() end
    elseif CHANNELS[cmd] then addon.Brag(cmd)
    elseif cmd == "reset" and rest == "yes" then
        addon.Reset()
        addon.Print("The book is empty again.")
    elseif cmd == "reset" then addon.Print("This empties the book for this character. Type /brag reset yes to do it.")
    elseif cmd == "toast" and not addon.TOASTS then
        addon.Print("The new-record card is switched off for now.")
    elseif cmd == "toast" then                                          -- a look at the new-record card
        local m = Mine()
        addon.Toast({ "|TInterface\\Icons\\Ability_Rogue_Eviscerate:16|t " .. addon.MoveLine(m.bestMoveName, m.bestMove or 0) })
    elseif (cmd == "records" or cmd == "spells") and addon.ToggleRecords then addon.ToggleRecords()
    elseif cmd == "bosses" and addon.ListBosses then addon.ListBosses()
    else addon.Print("/brag opens the book. Also: /brag say|party|raid|guild, /brag records, /brag bosses, /brag reset") end
end
addon.Command = Command

SLASH_BRAGBOOK1 = "/brag"
SLASH_BRAGBOOK2 = "/bragbook"
if SlashCmdList then SlashCmdList["BRAGBOOK"] = Command end
