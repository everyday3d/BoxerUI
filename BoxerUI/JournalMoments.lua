-- The journal's finer print: firsts, profession caps, long quest chains, slow drops, world PvP, dungeon recaps, trades,
-- whispers (counted, never copied), what happened with each person and where we keep meeting. The combat log is hidden
-- on this client, so "who got me" is whoever had me targeted when I fell, and "who was there" is who was in my group.
-- Events, names and the game's right-click menu hook only; nothing of the game's is written to.
local ADDON, ns = ...
local B = ns.B

local function Readable(v) if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end end
local function Stamp() return date and date("%Y-%m-%d") or "today" end
local function Now() return time and time() or 0 end

function B.TalkOn() return B.DB().journalTalk == true end          -- off until asked for
function B.SetTalk(on) B.DB().journalTalk = on and true or false end

-- one line on someone's page, the newest kept
function B.JournalMoment(name, text)
    local p = name and B.JournalBook().people[name]
    if not (p and B.JournalOn()) then return end
    if B.JournalTouch and not text:find("^Reached level") then B.JournalTouch(p) end
    p.moments = p.moments or {}
    local last = p.moments[#p.moments]
    if last and last.t == text and last.d == Stamp() then return end
    p.moments[#p.moments + 1] = { d = Stamp(), t = text }
    while #p.moments > 12 do table.remove(p.moments, 1) end
end

-- where we ran into each other
function B.JournalMeet(name)
    local p = name and B.JournalBook().people[name]
    if not (p and B.JournalWhere) then return end
    local map, x, y = B.JournalWhere()
    if not map then return end
    p.spots = p.spots or {}
    for _, s in ipairs(p.spots) do if s.m == map and math.abs(s.x - x) < 0.03 and math.abs(s.y - y) < 0.03 then return end end
    p.spots[#p.spots + 1] = { m = map, x = x, y = y }
    while #p.spots > 40 do table.remove(p.spots, 1) end
end

local function Group()
    local out = {}
    if not (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) then return out end
    for i = 1, 4 do
        local name = B.JournalWho("party" .. i)
        if name then out[#out + 1] = name end
    end
    return out
end

local function Together(text)
    for _, name in ipairs(Group()) do B.JournalMoment(name, text) end
end

-- a thing that only happens the first time
local function First(key, kind, what)
    local firsts = B.JournalBook().firsts
    if firsts[key] or not B.JournalOn() then return end
    firsts[key] = true
    B.JournalAdd(kind, what)
end

local function Zone() return Readable(GetRealZoneText and GetRealZoneText()) or "parts unknown" end

--------------------------------------------------------------------------------
-- Loot, gear, professions, quests
--------------------------------------------------------------------------------
function B.JournalLoot(link, quality)
    local name = link:match("|h%[(.-)%]|h") or "something"
    if quality == 2 then First("green", "green", name) end
    local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if info then
        local _, _, _, _, _, class = info(link)
        if class == 1 then First("bag", "bag", name) end
    end
end

local function Worn(slot)
    if slot ~= 3 then return end
    local link = GetInventoryItemLink and Readable(GetInventoryItemLink("player", 3))
    if link then First("shoulders", "shoulders", link:match("|h%[(.-)%]|h") or "shoulders") end
end

local function Skill(name, rank, max)
    if name and rank and max and max >= 75 and rank >= max then First("cap " .. name .. " " .. max, "cap", name .. " " .. max) end
end

local function Professions()
    if GetProfessions and GetProfessionInfo then
        for _, i in pairs({ GetProfessions() }) do local name, _, rank, max = GetProfessionInfo(i); Skill(name, rank, max) end
    elseif GetNumSkillLines then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank, _, _, max = GetSkillLineInfo(i)
            if not header then Skill(name, rank, max) end
        end
    end
end

-- the end of a long chain, where Questie can say what came before
local function Chain(id)
    local q = _G.QuestieLoader
    if not (q and q.ImportModule) then return end
    local ok, db = pcall(q.ImportModule, q, "QuestieDB")
    if not (ok and db and db.QueryQuestSingle) then return end
    local function Ask(quest, field) local fine, v = pcall(db.QueryQuestSingle, quest, field); if fine then return v end end
    if (tonumber(Ask(id, "nextQuestInChain")) or 0) > 0 then return end
    local length, at = 1, id
    while length < 20 do
        local before = Ask(at, "preQuestSingle")
        at = type(before) == "table" and before[1] or nil
        if not at then break end
        length = length + 1
    end
    if length >= 4 then B.JournalAdd("chain", Ask(id, "name") or "a long tale", length) end
end

-- "Gnoll Paw: 3/8": one that kept us waiting ten minutes or more gets written down
local waiting = {}
local function Progress(message)
    local item, have, need = message:match("^(.-):%s*(%d+)%s*/%s*(%d+)$")
    if not item then return end
    local was = waiting[item]
    if was and tonumber(have) > was.have and Now() - was.at >= 600 then B.JournalAdd("drop", item, math.floor((Now() - was.at) / 60)) end
    if tonumber(have) >= tonumber(need) then waiting[item] = nil else waiting[item] = { have = tonumber(have), at = Now() } end
end

--------------------------------------------------------------------------------
-- Fighting, dying and dungeons
--------------------------------------------------------------------------------
-- enemy players who have me targeted right now
local function After()
    local out, had = {}, {}
    local function Look(unit)
        if not (UnitExists(unit) and Readable(UnitCanAttack("player", unit))) then return end
        local name = Readable(UnitName(unit))
        if name == "Stitches" then First("stitches", "stitches", name) end
        local who = B.JournalWho(unit)
        if who and not had[who] and Readable(UnitIsUnit(unit .. "target", "player")) then had[who] = true; out[#out + 1] = who end
    end
    Look("target")
    for i = 1, 40 do Look("nameplate" .. i) end
    return out
end

local function Died()
    local zone = Zone()
    Together("Was there when I fell in " .. zone .. ".")
    local after = After()
    if #after > 0 then
        B.JournalAdd("ganked", table.concat(after, " and ", 1, math.min(2, #after)))
        for _, name in ipairs(after) do B.JournalPerson(name); B.JournalMoment(name, "Got me in " .. zone .. "."); B.JournalMeet(name) end
    end
end

local function Honor(message)
    local tail = type(COMBATLOG_HONORGAIN) == "string" and COMBATLOG_HONORGAIN:match("^%%s(.-)%%s")
    local at = tail and message:find(tail, 1, true)
    if not at or at < 2 then return end
    local victim = message:sub(1, at - 1)
    B.JournalAdd("kill", victim)
    if B.JournalBook().people[victim] then B.JournalMoment(victim, "Fell to me in " .. Zone() .. ".") end
end

local run
local function Dungeon()
    local inside, kind = IsInInstance()
    if inside and kind == "party" then
        local zone = Readable(GetRealZoneText and GetRealZoneText())
        if not zone or zone == "" then return end
        if not run or run.zone ~= zone then run = { zone = zone, at = Now(), with = {} } end
        for _, name in ipairs(Group()) do run.with[name] = true end
    elseif run and not inside then
        local minutes = math.floor((Now() - run.at) / 60)
        if minutes >= 3 then
            local names = {}
            for name in pairs(run.with) do names[#names + 1] = name end
            table.sort(names)
            B.JournalAdd("recap", run.zone .. " took " .. minutes .. " minutes" .. (#names > 0 and (" with " .. table.concat(names, ", ")) or ""))
            local record = B.Runs and B.Runs()[1]
            for _, name in ipairs(names) do
                B.JournalMoment(name, run.zone .. ", " .. minutes .. " minutes.")
                if record and record.name == run.zone then
                    for _, d in ipairs(record.drops or {}) do
                        if d.who == name then B.JournalMoment(name, "Took " .. (d.link:match("|h%[(.-)%]|h") or "loot") .. " in " .. run.zone .. ".") end
                    end
                end
            end
        end
        run = nil
    end
end

--------------------------------------------------------------------------------
-- Trades and whispers
--------------------------------------------------------------------------------
local offer
local function Items(get)
    local out = {}
    for i = 1, 6 do
        local name = get and Readable((get(i)))
        if name and name ~= "" then out[#out + 1] = name end
    end
    return #out > 0 and table.concat(out, ", ") or nil
end

local function Talk(who)
    if not (B.TalkOn() and B.JournalOn()) or type(who) ~= "string" then return end
    local name = who:gsub("%-$", "")
    local p = B.JournalPerson(name)
    if p.talked ~= Stamp() then p.talked = Stamp(); p.chats = (p.chats or 0) + 1; B.JournalMoment(name, "We had a chat.") end
end

function B.JournalMore(event, a, b)
    if not B.JournalOn() then return end
    if event == "PLAYER_EQUIPMENT_CHANGED" then Worn(a)
    elseif event == "SKILL_LINES_CHANGED" then Professions()
    elseif event == "QUEST_TURNED_IN" then
        if a == 4921 then First("wife", "wife") end
        Chain(a)
    elseif event == "UI_INFO_MESSAGE" then
        if Readable(b) then
            Progress(b)
            if b == ERR_TRADE_COMPLETE and offer then
                local text = "Traded" .. (offer.gave and (", gave " .. offer.gave) or "") .. (offer.got and (", got " .. offer.got) or "") .. "."
                B.JournalMoment(offer.with, text); offer = nil
            end
        end
    elseif event == "TRADE_ACCEPT_UPDATE" then
        local with = B.JournalWho("NPC")
        if with then offer = { with = with, gave = Items(GetTradePlayerItemInfo), got = Items(GetTradeTargetItemInfo) } end
    elseif event == "PLAYER_DEAD" then Died()
    elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then if Readable(a) then Honor(a) end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" then Dungeon()
    elseif event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then Talk(Readable(b))
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "QUEST_TURNED_IN", "UI_INFO_MESSAGE", "TRADE_ACCEPT_UPDATE",
                     "PLAYER_DEAD", "CHAT_MSG_COMBAT_HONOR_GAIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
                     "ZONE_CHANGED_NEW_AREA", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, a, b) pcall(B.JournalMore, event, a, b) end)

-- right-click a player: "remember them". The game's own hook for adding to its menus.
if Menu and Menu.ModifyMenu then
    for _, tag in ipairs({ "MENU_UNIT_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_FRIEND", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_ENEMY_PLAYER" }) do
        pcall(Menu.ModifyMenu, tag, function(_, root, context)
            local name = context and Readable(context.name)
            if not (name and B.JournalOn()) then return end
            root:CreateDivider()
            root:CreateButton("Journal: remember them", function()
                B.JournalKeep(name)
                B.Print(name .. " is in the journal")
            end)
        end)
    end
end

BINDING_HEADER_BOXERUI = "BoxerUI"
BINDING_NAME_BOXERUI_JOURNAL = "Open the adventure journal"
BINDING_NAME_BOXERUI_REMEMBER = "Journal: remember my target"
