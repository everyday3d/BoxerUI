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
    local e = { k = kind, a = a, b = b, zone = Zone() }
    if B.JournalWhere then e.m, e.x, e.y = B.JournalWhere() end
    d.events[#d.events + 1] = e
    if B.RestTally then local rest = B.RestTally(); if rest[kind] then rest[kind] = rest[kind] + 1 end end
    if B.JournalDraw then B.JournalDraw() end
end

--------------------------------------------------------------------------------
-- The words. An event keeps only what happened; the line is picked when the page is read, the same one every time.
--------------------------------------------------------------------------------
local LINES = {
    level = { "Reached level %s. Stood a bit taller.", "Level %s! Celebrated with a good shake.", "Made it to level %s in %z." },
    zone = { "First paws in %s. Sniffed everything.", "Came to %s for the first time.", "Found %s. It smelled of trouble." },
    death = { "Came to grief in %z. Walked it off as a ghost.", "Lost an argument in %z.", "Took an unplanned nap in %z." },
    close = { "Nearly a goner in %z. Nearly.", "Got out of %z by a whisker." },
    dungeon = { "Went below into %s.", "Braved %s with friends.", "%s. Brought a stick, just in case." },
    rare = { "Ran down %s in %z. Good find!", "%s won't be bothering anyone again." },
    blue = { "Fetched a first blue treasure: %s.", "Dug up %s. The first blue one!" },
    epic = { "AN EPIC. %s. Tail has not stopped.", "First purple thing ever: %s." },
    duelwon = { "Won a duel against %s. Was humble for a moment.", "%s asked for a duel and got one." },
    green = { "First green find: %s. Wagged.", "Picked up %s, my first green." },
    bag = { "Found a bag: %s. Room for more sticks.", "My first bag: %s." },
    shoulders = { "Shoulders at last: %s. Looking broad.", "First shoulders: %s." },
    cap = { "Topped out %s. Good dog.", "%s, as high as it goes." },
    chain = { "Saw a long tale through: %s.", "The end of a long road: %s." },
    wife = { "Found Mankrik's wife. She had been there all along.", "Mankrik's wife. Found. Finally." },
    stitches = { "Met %s. %s won.", "%s came up the road. I should have moved." },
    drop = { "%s finally dropped.", "At long last, %s." },
    ganked = { "%s had me in their sights when I fell in %z.", "Jumped by %s in %z." },
    kill = { "Beat %s in %z.", "%s fell to me in %z." },
    recap = { "%s.", "Dungeon done: %s." },
    duellost = { "Lost a duel to %s. The sun was in my eyes.", "%s won the duel. This round." },
}

function B.JournalLine(e, seed)
    local set = LINES[e.k]
    if not set then return "" end
    local line = set[(seed or 0) % #set + 1]
    local s, z = tostring(e.a or ""), tostring(e.zone or "parts unknown")
    return (line:gsub("%%s", function() return s end):gsub("%%z", function() return z end))
end

function B.JournalDay(d)
    local out = {}
    for i, e in ipairs(d.events) do out[#out + 1] = B.JournalLine(e, d.n + i) end
    if d.quests > 0 then out[#out + 1] = d.quests == 1 and "Handed in one quest." or ("Handed in " .. d.quests .. " quests.") end
    if #out == 0 then out[1] = "A quiet day. Naps were had." end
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
