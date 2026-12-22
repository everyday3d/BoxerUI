-- Made from BragBook\Extra.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The rest of the book. Everything is counted from the start; most of it is only shown once ticked in the options,
-- so a page turned on later already has its history. Things known by spell name are read from an English game.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local addon = ns.addon

local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) or false end
local function Plain(v, kind) if v == nil or Secret(v) or type(v) ~= kind then return nil end return v end

-- rows: key, words, how it reads, best, off until ticked
local function Page(title, rows) addon.PAGES[#addon.PAGES + 1] = { title, rows } end
Page("Embarrassing", {
    { "perfect", "Perfect 100 rolls" },
    { "falls", "Deaths by falling" },
    { "ones", "Rolls of 1", nil, false, true },
    { "drowned", "Deaths by drowning", nil, false, true },
    { "deathZone", "Favourite place to die", "text", false, true },
    { "afk", "Time spent away (AFK)", "time", false, true },
    { "deadTime", "Time spent dead", "time", false, true },
})
-- where the gold comes from and where it goes, told apart by what was open (or just done) as it moved
table.insert(addon.PAGES, 4, { "Earning", {
    { "lootMoney", "Gold looted", "money" },
    { "questMoney", "Gold from quests", "money" },
    { "vendorMoney", "Gold from vendors", "money" },
    { "greys", "Grey junk sold", nil, false, true },
    { "greyGold", "Gold from grey junk", "money" },
    { "mailMoney", "Gold from mail and auctions", "money" },
    { "tradeMoney", "Gold from trades", "money" },
    { "otherMoney", "Gold from elsewhere", "money" },
    { "auctionsSold", "Auctions sold" },
    { "bestSale", "Best auction sale", "money", true },
    { "moneyMaker", "Best money maker", "text" },
} })
table.insert(addon.PAGES, 5, { "Spending", {
    { "shopping", "Spent at vendors", "money" },
    { "repairs", "Repair bills paid", "money" },
    { "training", "Spent at trainers", "money" },
    { "flightFare", "Spent on flights", "money" },
    { "auctionSpent", "Spent at the auction house", "money" },
    { "mailSpent", "Posted away", "money" },
    { "tradeSpent", "Given away in trades", "money" },
    { "otherSpent", "Spent elsewhere", "money" },
    { "bestBuy", "Biggest single purchase", "money", true },
    { "bestRepair", "Biggest repair bill", "money", true },
    { "moneyPit", "Biggest money pit", "text" },
} })
-- the game's own red error messages
table.insert(addon.PAGES, 6, { "Oops", {
    { "outOfRange", "Out of range" },
    { "facing", "Facing the wrong way" },
    { "noPower", "Not enough mana or rage" },
    { "bagsFull", "Bags were full" },
    { "helpless", "Tried it dead or stunned" },
} })
Page("Social", {
    { "duelsWon", "Duels won" },
    { "duelsLost", "Duels lost", nil, false, true },
    { "groups", "Groups joined", nil, false, true },
    { "dungeons", "Dungeons entered", nil, false, true },
    { "raised", "Resurrections accepted", nil, false, true },
    { "summoned", "Summons accepted", nil, false, true },
    { "lols", "Times I said lol", nil, false, true },
    { "emotes", "Emotes", nil, false, true },
    { "dances", "Dances", nil, false, true },
    { "bosses", "Bosses downed" },
    { "wipes", "Wipes" },
    { "notReady", "Said not ready" },
    { "ooms", "Times I said oom" },
    { "brbs", "Times I said brb" },
    { "gzs", "Times I said gz" },
    { "rollsWon", "Loot rolls won", nil, false, true },
    { "whispersOut", "Whispers sent" },
    { "whispersIn", "Whispers received" },
})
-- dungeons and raids: what happened while inside, counted from this version on
Page("Dungeons and raids", {
    { "raids", "Raids entered" },
    { "dungeonBosses", "Dungeon bosses downed" },
    { "raidBosses", "Raid bosses downed" },
    { "dungeonWipes", "Dungeon wipes" },
    { "raidWipes", "Raid wipes" },
    { "inDeaths", "Deaths inside" },
    { "cleanRuns", "Dungeons with no wipe" },
    { "inTime", "Time inside", "time" },
    { "longRun", "Longest stay inside", "time", true },
    { "longFight", "Longest boss fight", "time", true },
    { "fastKill", "Fastest boss kill", "time" },
    { "bossesMet", "Different bosses downed" },
    { "cleared", "Dungeons beaten end to end" },
    { "nextUp", "Closest to beating", "text" },
    { "favDungeon", "Favourite dungeon", "text" },
    { "nemesis", "Nemesis boss", "text" },
})
Page("Habits", {
    { "meals", "Meals eaten", nil, false, true },
    { "drinks", "Drinks", nil, false, true },
    { "potions", "Potions", nil, false, true },
    { "bandages", "Bandages", nil, false, true },
    { "resting", "Time in inns and cities", "time", false, true },
    { "spell", "Most used spell", "text", false, true },
    { "longFlight", "Longest flight", "time", true, true },
    { "zone", "Favourite zone", "text", false, true },
    { "longSession", "Longest session", "time", true },
    { "bisLooted", "Best in slot items looted", nil, false, true },
    { "mounts", "Times mounted up" },
    { "petDeaths", "Pet deaths" },
    { "broken", "Gear broken" },
    { "destroyed", "Items destroyed" },
    { "shots", "Screenshots taken" },
})
Page("Professions", {
    { "herbs", "Herbs picked", nil, false, true },
    { "ore", "Veins mined", nil, false, true },
    { "skins", "Hides skinned", nil, false, true },
    { "crafted", "Things crafted", nil, false, true },
    { "cooked", "Food and drink made", nil, false, true },
})

local function Name() return UnitName("player") end

local function Zone()
    local z = GetZoneText and Plain(GetZoneText(), "string")
    return z ~= "" and z or nil
end

--------------------------------------------------------------------------------
-- Once a second, and the watch kept for falling
--------------------------------------------------------------------------------
local fellAt, breathing, flight = -100, false, 0
-- the stay inside a dungeon or raid: how long, and what happened (addon.runKind is "party" or "raid" while inside)
local stay, stayBosses, stayWipes, fightAt = 0, 0, 0, nil
function addon.Falling() if IsFalling and IsFalling() then fellAt = GetTime() end end

local tick = addon.Tick
function addon.Tick(elapsed)
    tick(elapsed)
    if UnitIsAFK then
        local away = UnitIsAFK("player")
        if not Secret(away) and away then addon.Add("afk", elapsed) end
    end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then addon.Add("deadTime", elapsed) end
    if IsResting and IsResting() then addon.Add("resting", elapsed) end
    if UnitOnTaxi and UnitOnTaxi("player") then
        flight = flight + elapsed
        addon.Best("longFlight", flight)
    else
        flight = 0
    end
    local zone = Zone()
    if zone then addon.Tally("zone", zone, elapsed) end
end

function addon.Died()
    if breathing and IsSwimming and IsSwimming() then addon.Add("drowned", 1)
    elseif GetTime() - fellAt < 1.5 then addon.Add("falls", 1) end
    local zone = Zone()
    if zone then addon.Tally("deathZone", zone, 1) end
    if addon.runKind then addon.Add("inDeaths", 1) end
end

--------------------------------------------------------------------------------
-- Money: what it was for, by what was open when it moved
--------------------------------------------------------------------------------
local repairAt, last = -100, nil
local function Open(frame) return frame and frame.IsShown and frame:IsShown() end

local fareAt, trainAt, tradeAt, lootAt, questAt = -100, -100, -100, -100, -100
local unsure, unsureAt = 0, -100          -- the last money nobody had claimed: coin shared by the group says so late
-- what a payment was for: the count it goes on, and the name it has as a money pit
local function PaidFor()
    local t = GetTime()
    if t - repairAt < 2 then repairAt = -100; return "repairs", "repairs" end
    if t - fareAt < 3 then fareAt = -100; return "flightFare", "flights" end
    if Open(_G.MerchantFrame) then return "shopping", "vendors" end
    if t - trainAt < 2 or Open(_G.ClassTrainerFrame) then return "training", "trainers" end
    if Open(_G.AuctionFrame) or Open(_G.AuctionHouseFrame) then return "auctionSpent", "the auction house" end
    if Open(_G.MailFrame) then return "mailSpent", "the mailbox" end
    if Open(_G.TradeFrame) or t - tradeAt < 2 then return "tradeSpent", "trades" end
    return "otherSpent"
end
-- and where money came from. Quest money is counted as the quest is handed in, so here it is only named
local function CameFrom()
    local t = GetTime()
    if Open(_G.MerchantFrame) then return "vendorMoney", "vendors" end
    if Open(_G.MailFrame) then return "mailMoney", "the mail" end
    if Open(_G.QuestFrame) or t - questAt < 2 then return nil, "quests" end
    if Open(_G.LootFrame) or t - lootAt < 3 then return "lootMoney", "looting" end
    if Open(_G.TradeFrame) or t - tradeAt < 2 then return "tradeMoney", "trades" end
    return "otherMoney"
end

local moneyWas = addon.Money
function addon.Money(now)
    if now and not Secret(now) then
        local change = last and (now - last) or 0
        if change < 0 then
            local key, pit = PaidFor()
            addon.Add(key, -change)
            if key == "repairs" then addon.Best("bestRepair", -change)
            elseif key == "shopping" or key == "auctionSpent" then addon.Best("bestBuy", -change) end
            if pit then addon.Tally("moneyPit", pit, -change) end
        elseif change > 0 then
            local key, maker = CameFrom()
            if key then addon.Add(key, change) end
            if maker then addon.Tally("moneyMaker", maker, change) end
            if key == "otherMoney" then unsure, unsureAt = change, GetTime() end
        end
        last = now
    end
    moneyWas(now)
end

-- "your share of the loot": no loot window, and the line can come after the money
function addon.SharedCoin()
    lootAt = GetTime()
    if unsure > 0 and GetTime() - unsureAt < 1 then
        addon.Move("otherMoney", "lootMoney", unsure)
        addon.Tally("moneyMaker", "looting", unsure)
        unsure = 0
    end
end

--------------------------------------------------------------------------------
-- What I cast, say in the chat log, and click
--------------------------------------------------------------------------------
local BY_SPELL = { Food = "meals", Drink = "drinks", ["First Aid"] = "bandages", ["Herb Gathering"] = "herbs",
                   Herbalism = "herbs", Mining = "ore", Skinning = "skins" }
local lastCast, lastCastAt
function addon.Cast(name)
    name = Plain(name, "string")
    if not name then return end
    -- a channelled cast is told twice: count it once
    if name == lastCast and GetTime() - lastCastAt < 1 then return end
    lastCast, lastCastAt = name, GetTime()
    local key = BY_SPELL[name]
    if not key and (name:find("Potion") or name == "Restore Mana" or name == "Restore Health") then key = "potions" end
    if key then addon.Add(key, 1) else addon.Tally("spell", name, 1) end
end

-- a game message format turned into a pattern; the captures come back in the order of the numbered holes
local function Match(message, format)
    if not format then return nil end
    local order = {}
    local pattern = format:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%(%d?)%%?%$?([sd])", function(n, kind)
        order[#order + 1] = tonumber(n) or (#order + 1)
        return kind == "d" and "(%d+)" or "(.-)"
    end)
    local found = { message:match("^" .. pattern .. "$") }
    if #found == 0 then return nil end
    local out = {}
    for i, value in ipairs(found) do out[order[i]] = value end
    return out
end
addon.Match = Match

function addon.System(message)
    message = Plain(message, "string")
    if not message then return end
    local me = Name()
    local roll = Match(message, _G.RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)")
    if roll then
        if roll[1] == me and roll[4] == "100" then
            if roll[2] == "100" then addon.Add("perfect", 1) elseif roll[2] == "1" then addon.Add("ones", 1) end
        end
        return
    end
    if Match(message, _G.ERR_AUCTION_SOLD_S or "A buyer has been found for your auction of %s.") then
        addon.Add("auctionsSold", 1)
        return
    end
    -- %1$s is the winner in both of these
    local duel = Match(message, _G.DUEL_WINNER_KNOCKOUT or "%1$s has defeated %2$s in a duel")
        or Match(message, _G.DUEL_WINNER_RETREAT or "%2$s has fled from %1$s in a duel")
    if duel then
        if duel[1] == me then addon.Add("duelsWon", 1) elseif duel[2] == me then addon.Add("duelsLost", 1) end
    end
end

local function Quality(id)
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    if not quality and GetItemInfo then quality = select(3, GetItemInfo(id)) end
    return quality
end

function addon.LootLine(message)
    message = Plain(message, "string")
    if not message then return end
    local made = (_G.LOOT_ITEM_CREATED_SELF or "You create: %s."):match("^(.-)%%s")
    local won = (_G.LOOT_ROLL_YOU_WON or "You won: %s"):match("^(.-)%%s")
    local id = tonumber(message:match("item:(%d+)"))
    if won and won ~= "" and message:sub(1, #won) == won then addon.Add("rollsWon", 1)
    elseif made and made ~= "" and message:sub(1, #made) == made then
        addon.Add("crafted", 1)
        local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        if id and instant then
            local class, sub = select(6, instant(id))
            if class == 0 and sub == 5 then addon.Add("cooked", 1) end
        end
    end
end

local SAID = { lols = { "%Wlo+l%W" }, ooms = { "%Woom%W" }, brbs = { "%Wbrb%W" }, gzs = { "%Wgz%W", "%Wgratz?%W", "%Wgrats%W" } }
function addon.Said(message)
    message = Plain(message, "string")
    if not message or addon.bragging then return end          -- my own brags do not count
    local words = " " .. message:lower() .. " "
    for key, patterns in pairs(SAID) do
        for _, p in ipairs(patterns) do
            if words:find(p) then addon.Add(key, 1); break end
        end
    end
end

-- using a bag slot while a vendor is open sells what is in it
function addon.Used(bag, slot)
    if not Open(_G.MerchantFrame) then return end
    local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(bag, slot)
    if not (info and info.itemID) or Quality(info.itemID) ~= 0 then return end
    local price = GetItemInfo and select(11, GetItemInfo(info.itemID))
    if not price or Secret(price) or price <= 0 then return end
    addon.Add("greys", info.stackCount or 1)
    addon.Add("greyGold", price * (info.stackCount or 1))
end

--------------------------------------------------------------------------------
-- Oops, group life, and odds and ends
--------------------------------------------------------------------------------
local ERRORS = {
    outOfRange = { "ERR_OUT_OF_RANGE", "SPELL_FAILED_OUT_OF_RANGE", "ERR_BADATTACKPOS" },
    facing = { "ERR_BADATTACKFACING", "SPELL_FAILED_UNIT_NOT_INFRONT" },
    noPower = { "ERR_OUT_OF_MANA", "ERR_OUT_OF_RAGE", "ERR_OUT_OF_ENERGY", "ERR_OUT_OF_FOCUS" },
    bagsFull = { "ERR_INV_FULL", "ERR_BAG_FULL" },
    helpless = { "ERR_PLAYER_DEAD", "SPELL_FAILED_CASTER_DEAD", "SPELL_FAILED_STUNNED", "ERR_GENERIC_STUNNED" },
}
local errorAt = {}
function addon.Oops(message)
    message = Plain(message, "string")
    if not message then return end
    for key, names in pairs(ERRORS) do
        for _, name in ipairs(names) do
            -- a mashed button says it many times over: once a second is plenty
            if _G[name] == message then
                if GetTime() - (errorAt[key] or -100) >= 1 then errorAt[key] = GetTime(); addon.Add(key, 1) end
                return
            end
        end
    end
end

function addon.EncounterStart() fightAt = GetTime() end

-- every boss the book has met: { kills, wipes, fastest (seconds), where }
function addon.BossBook() return addon.InitDB().bossBook or {} end
function addon.Encounter(success, name, id)
    success = Plain(success, "number")
    name = Plain(name, "string")
    if not success then return end
    local won = success == 1
    addon.Add(won and "bosses" or "wipes", 1)
    local kind = addon.runKind
    if kind then
        addon.Add((kind == "raid" and "raid" or "dungeon") .. (won and "Bosses" or "Wipes"), 1)
        if won then stayBosses = stayBosses + 1 else stayWipes = stayWipes + 1 end
    end
    local seconds = fightAt and (GetTime() - fightAt) or nil
    fightAt = nil
    if seconds and seconds > 0 then addon.Best("longFight", seconds) end
    if not name or name == "" then return end
    local mine = addon.InitDB()
    mine.bossBook = mine.bossBook or {}
    local boss = mine.bossBook[name] or { kills = 0, wipes = 0 }
    mine.bossBook[name] = boss
    local known = ns.encounters and Plain(id, "number") and ns.encounters[id]
    boss.where = Plain((GetInstanceInfo and GetInstanceInfo()), "string") or (known and known[1]) or boss.where
    if won then
        boss.kills = boss.kills + 1
        addon.Beaten(known, id, name)
        if seconds and seconds > 0 and (not boss.fastest or seconds < boss.fastest) then boss.fastest = seconds end
        if seconds and seconds > 0 and (not mine.fastKill or seconds < mine.fastKill) then
            mine.fastKill, mine.fastKillBoss = seconds, name
        end
    else
        boss.wipes = boss.wipes + 1
        addon.Tally("nemesis", name, 1)
    end
end

-- every different boss fight beaten, and the dungeons beaten from end to end (their fights come from Bosses.lua)
addon.Describe = addon.Describe or {}
local totals
local function Totals()
    if totals then return totals end
    totals = {}
    for _, fight in pairs(ns.encounters or {}) do totals[fight[1]] = (totals[fight[1]] or 0) + 1 end
    return totals
end
function addon.Beaten(known, id, name)
    local mine = addon.InitDB()
    mine.beaten = mine.beaten or {}
    local key = known and id or ("n:" .. name)
    if mine.beaten[key] then return end
    mine.beaten[key] = true
    addon.Add("bossesMet", 1)
    if not known then return end
    mine.fullClears = mine.fullClears or {}
    local dungeon, done = known[1], 0
    for fight, info in pairs(ns.encounters) do
        if info[1] == dungeon and mine.beaten[fight] then done = done + 1 end
    end
    if done >= Totals()[dungeon] and not mine.fullClears[dungeon] then
        mine.fullClears[dungeon] = true
        addon.Add("cleared", 1)
    end
end

-- the dungeon closest to being beaten end to end, started but not finished
function addon.Describe.nextUp()
    local mine = addon.InitDB()
    local seen = {}
    for fight, info in pairs(ns.encounters or {}) do
        if mine.beaten and mine.beaten[fight] then seen[info[1]] = (seen[info[1]] or 0) + 1 end
    end
    local best, bestRatio
    for dungeon, n in pairs(seen) do
        local total = Totals()[dungeon]
        if total and n < total and (not bestRatio or n / total > bestRatio) then best, bestRatio = dungeon, n / total end
    end
    if not best then return "-" end
    return best .. " (" .. seen[best] .. " of " .. Totals()[best] .. ")"
end

-- the numbers that name the boss they were against
addon.Describe = addon.Describe or {}
function addon.Describe.fastKill(value, now)
    local mine = addon.InitDB()
    if now or not mine.fastKill then return nil end
    return addon.Format(mine.fastKill, "time") .. " against " .. (mine.fastKillBoss or "a boss")
end
function addon.Describe.nemesis(value)
    local top = addon.Top(value)
    if not top then return "-" end
    local n = value[top]
    return top .. " (" .. n .. " wipe" .. (n == 1 and "" or "s") .. ")"
end

-- /brag bosses: each boss, how often it fell, how often it won, and the quickest kill
function addon.ListBosses()
    local names = {}
    for name in pairs(addon.BossBook()) do names[#names + 1] = name end
    table.sort(names)
    if #names == 0 then addon.Print("No bosses met yet. Go and meet some."); return end
    for _, name in ipairs(names) do
        local b = addon.BossBook()[name]
        addon.Print(name .. (b.where and (" (" .. b.where .. ")") or "") .. ": down " .. b.kills .. ", wiped " .. b.wipes
            .. (b.fastest and (", quickest " .. addon.Format(b.fastest, "time")) or ""))
    end
end

-- loot that OneForAll's lists call best in slot for some class and spec (only when OneForAll is installed)
local lootedBefore = addon.Looted
function addon.Looted(message)
    lootedBefore(message)
    local api = _G.OneForAll_API
    if not (api and api.GetBisRank) then return end
    message = Plain(message, "string")
    if not message then return end
    local mineFormat = (_G.LOOT_ITEM_SELF or "You receive loot: %s."):match("^(.-)%%s")
    if not mineFormat or message:sub(1, #mineFormat) ~= mineFormat then return end
    local id = tonumber(message:match("item:(%d+)"))
    local ok, ranks = pcall(api.GetBisRank, id)
    if id and ok and type(ranks) == "table" and #ranks > 0 then addon.Add("bisLooted", 1) end
end

-- a piece of gear counts when it goes to nothing, not for being there already broken
local wear = {}
function addon.Wear()
    if not GetInventoryItemDurability then return end
    for slot = 1, 18 do
        local now = Plain((GetInventoryItemDurability(slot)), "number")
        if now == 0 and (wear[slot] or 0) > 0 then addon.Add("broken", 1) end
        wear[slot] = now
    end
end

-- what a sold auction paid, read as I take it out of the mail
function addon.Invoice(index)
    if not GetInboxInvoiceInfo then return end
    local kind, _, _, bid = GetInboxInvoiceInfo(index)
    if kind == "seller" then addon.Best("bestSale", Plain(bid, "number")) end
end

local mountedWas, petWas
local tickMore = addon.Tick
function addon.Tick(elapsed)
    tickMore(elapsed)
    local mounted = IsMounted and IsMounted() and not (UnitOnTaxi and UnitOnTaxi("player")) and true or false
    if mounted and mountedWas == false then addon.Add("mounts", 1) end
    mountedWas = mounted
    local dead = UnitExists and UnitExists("pet") and UnitIsDead and UnitIsDead("pet") and true or false
    if dead and petWas == false then addon.Add("petDeaths", 1) end
    petWas = dead
    if addon.runKind then
        addon.Add("inTime", elapsed)
        stay = stay + elapsed
        addon.Best("longRun", stay)
    end
    -- a session runs from login to logout, a /reload in the middle does not end it
    local mine = addon.InitDB()
    if time and mine.loginAt then addon.Best("longSession", time() - mine.loginAt) end
end
function addon.Entered(isLogin)
    local mine = addon.InitDB()
    if time and (isLogin or not mine.loginAt) then mine.loginAt = time() end
    addon.Wear()
end

--------------------------------------------------------------------------------
-- Listening
--------------------------------------------------------------------------------
local inGroup, inside
local function Where()
    local is, kind = false, nil
    if IsInInstance then is, kind = IsInInstance() end
    local dungeon = is and (kind == "party" or kind == "raid") or false
    if dungeon and inside == false then
        addon.Add("dungeons", 1)
        if kind == "raid" then addon.Add("raids", 1) end
        local name = GetInstanceInfo and Plain((GetInstanceInfo()), "string")
        if name and name ~= "" then addon.Tally("favDungeon", name, 1) end
        stay, stayBosses, stayWipes = 0, 0, 0
    end
    -- leaving a dungeon where the bosses fell and nobody wiped
    if not dungeon and inside and addon.runKind == "party" and stayBosses > 0 and stayWipes == 0 then addon.Add("cleanRuns", 1) end
    addon.runKind = dungeon and kind or nil
    inside = dungeon
end

local function Grouped()
    local now = IsInGroup and IsInGroup() and true or false
    if now and inGroup == false then addon.Add("groups", 1) end
    inGroup = now
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT", "PLAYER_DEAD", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD",
                     "GROUP_ROSTER_UPDATE", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP", "UNIT_SPELLCAST_SUCCEEDED",
                     "UNIT_SPELLCAST_CHANNEL_START", "TRADE_CLOSED", "LOOT_OPENED", "LOOT_CLOSED", "CHAT_MSG_MONEY", "UI_ERROR_MESSAGE", "ENCOUNTER_START", "ENCOUNTER_END",
                     "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM",
                     "UPDATE_INVENTORY_DURABILITY", "SCREENSHOT_SUCCEEDED" }) do
    pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, a, b, c, d, e)
    if event == "UI_ERROR_MESSAGE" then addon.Oops(type(b) == "string" and b or a)
    elseif event == "ENCOUNTER_START" then addon.EncounterStart()
    elseif event == "ENCOUNTER_END" then addon.Encounter(e, b, a)
    elseif event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_BN_WHISPER" then addon.Add("whispersIn", 1)
    elseif event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_BN_WHISPER_INFORM" then addon.Add("whispersOut", 1)
    elseif event == "UPDATE_INVENTORY_DURABILITY" then addon.Wear()
    elseif event == "SCREENSHOT_SUCCEEDED" then addon.Add("shots", 1)
    elseif event == "CHAT_MSG_SYSTEM" then addon.System(a)
    elseif event == "CHAT_MSG_LOOT" then addon.LootLine(a)
    elseif event == "PLAYER_DEAD" then addon.Died()
    elseif event == "TRADE_CLOSED" then tradeAt = GetTime()
    elseif event == "LOOT_OPENED" or event == "LOOT_CLOSED" then lootAt = GetTime()
    elseif event == "CHAT_MSG_MONEY" then addon.SharedCoin()
    elseif event == "QUEST_TURNED_IN" then questAt = GetTime(); addon.Add("questMoney", Plain(c, "number"))
    elseif event == "PLAYER_ENTERING_WORLD" then Where(); Grouped(); addon.Entered(a)
    elseif event == "GROUP_ROSTER_UPDATE" then Grouped()
    elseif event == "MIRROR_TIMER_START" then if a == "BREATH" then breathing = true end
    elseif event == "MIRROR_TIMER_STOP" then if a == "BREATH" then breathing = false end
    elseif a == "player" and Plain(c, "number") then
        local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(c)) or (GetSpellInfo and GetSpellInfo(c))
        addon.Cast(name)
    end
end)
events:SetScript("OnUpdate", function() addon.Falling() end)

if hooksecurefunc then
    local function Hook(name, fn, holder)
        if holder then
            if holder[name] then hooksecurefunc(holder, name, fn) end
        elseif _G[name] then hooksecurefunc(name, fn) end
    end
    Hook("RepairAllItems", function(guild) if not guild then repairAt = GetTime() end end)
    Hook("TakeTaxiNode", function() fareAt = GetTime() end)
    Hook("BuyTrainerService", function() trainAt = GetTime() end)
    Hook("ConfirmReadyCheck", function(ready) if not ready or ready == 0 then addon.Add("notReady", 1) end end)
    Hook("DeleteCursorItem", function() addon.Add("destroyed", 1) end)
    Hook("TakeInboxMoney", addon.Invoice)
    Hook("AutoLootMailItem", addon.Invoice)
    Hook("AcceptResurrect", function() addon.Add("raised", 1) end)
    Hook("ConfirmSummon", function() addon.Add("summoned", 1) end)
    if C_SummonInfo then Hook("ConfirmSummon", function() addon.Add("summoned", 1) end, C_SummonInfo) end
    Hook("DoEmote", function(token)
        addon.Add("emotes", 1)
        if type(token) == "string" and token:upper() == "DANCE" then addon.Add("dances", 1) end
    end)
    if C_ChatInfo and C_ChatInfo.SendChatMessage then Hook("SendChatMessage", function(m) addon.Said(m) end, C_ChatInfo)
    else Hook("SendChatMessage", function(m) addon.Said(m) end) end
    if C_Container and C_Container.UseContainerItem then Hook("UseContainerItem", function(bag, slot) addon.Used(bag, slot) end, C_Container)
    else Hook("UseContainerItem", function(bag, slot) addon.Used(bag, slot) end) end
end
