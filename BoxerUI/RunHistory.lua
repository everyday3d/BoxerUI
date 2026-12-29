BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Your dungeon and raid runs, kept by itself: how long, how often you died, which bosses fell and what you looted.
-- Running back after a death is the same run; ten minutes outside ends it. The last 50 are kept. Idea from OneForAll (Smoergi).
--   /boxer runs
local ADDON, ns = ...
local B = ns.B
local AWAY, KEEP = 600, 50

local function Secret(v) return issecretvalue and issecretvalue(v) end

function B.Runs()
    local db = B.DB()
    db.runs = db.runs or {}
    local who = B.Who()
    db.runs[who] = db.runs[who] or {}
    return db.runs[who]                 -- newest first
end

local function Open()
    local r = B.Runs()[1]
    return r and not r.done and r or nil
end

local function Close(r)
    r.done = true
    r.ended = r.left or time()
    -- in and straight out again is not a run
    if r.ended - r.start < 60 and #r.bosses == 0 and r.deaths == 0 then
        local list = B.Runs()
        if list[1] == r then table.remove(list, 1) end
    end
end

-- after a zone change: start, carry on or end
function B.RunZone()
    local inside, kind = IsInInstance()
    local r = Open()
    local now = time()
    if r and r.left and now - r.left > AWAY then Close(r); r = nil end
    if inside and (kind == "party" or kind == "raid") then
        local name = GetInstanceInfo()
        if Secret(name) or not name then return end
        if r and r.name ~= name then Close(r); r = nil end
        if r then r.left = nil return end
        local list = B.Runs()
        table.insert(list, 1, { name = name, start = now, deaths = 0, bosses = {}, loot = {} })
        while #list > KEEP do table.remove(list) end
    elseif r and not r.left then
        r.left = now
    end
end

local function Inside() local r = Open(); return r and not r.left and r or nil end

function B.RunDeath() local r = Inside(); if r then r.deaths = r.deaths + 1 end end

B.RunCurrent = Inside

function B.RunBoss(name, success, id)
    local r = Inside()
    if not (r and success == 1 and name) or Secret(name) then return end
    if id and not Secret(id) then r.ids = r.ids or {}; r.ids[id] = true end
    for _, n in ipairs(r.bosses) do if n == name then return end end    -- the game can say it twice
    r.bosses[#r.bosses + 1] = name
end

-- gold and XP made: what went up since the last look, counted only inside. Spending is not taken off.
local last = {}
function B.RunCounted()
    local money, xp, max = GetMoney and GetMoney(), UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player")
    if Secret(money) then money = nil end
    if Secret(xp) or Secret(max) then xp = nil end
    local r = Inside()
    if r and money and last.money and money > last.money then r.gold = (r.gold or 0) + money - last.money end
    if r and xp and last.xp then
        local gain = xp - last.xp
        if max ~= last.max then gain = (last.max - last.xp) + xp end      -- a level went by
        if gain > 0 then r.xp = (r.xp or 0) + gain end
    end
    last.money, last.xp, last.max = money, xp, max
end

-- quests finished while inside: handed in there, or their last goal met there. What was already finished on the way in
-- is remembered first, so it is not counted
local function Note(r, id, title)
    r.quests = r.quests or {}
    for _, q in ipairs(r.quests) do if q.id == id then return end end
    r.quests[#r.quests + 1] = { id = id, title = title or ("Quest " .. id) }
end

function B.RunQuests()
    local r = Inside()
    local Q = C_QuestLog
    if not (r and Q and Q.GetNumQuestLogEntries and Q.GetInfo and Q.IsComplete) then return end
    local first = not r.had
    r.had = r.had or {}
    for i = 1, (Q.GetNumQuestLogEntries()) or 0 do
        local info = Q.GetInfo(i)
        local id = info and not info.isHeader and info.questID
        if id and not Secret(id) and Q.IsComplete(id) and not r.had[id] then
            r.had[id] = true
            if not first then Note(r, id, not Secret(info.title) and info.title or nil) end
        end
    end
end

function B.RunTurnedIn(id)
    local r = Inside()
    if not r or not id or Secret(id) then return end
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    Note(r, id, not Secret(title) and title or nil)
end

-- blue or better, going by the colour in the link
local function Blue(link)
    local q = tonumber(link:match("|cnIQ(%d)"))
    if q then return q >= 3 end
    return (link:find("|cff0070dd", 1, true) or link:find("|cffa335ee", 1, true) or link:find("|cffff8000", 1, true)) and true or false
end

-- the blues from a run that you actually put on. Once seen on you it stays counted, whatever you wear later
function B.RunWorn(r)
    local out = {}
    for _, link in ipairs(r.loot) do
        local id = Blue(link) and tonumber(link:match("item:(%d+)"))
        if id then
            local on = (r.worn and r.worn[id]) or (IsEquippedItem and IsEquippedItem(id))
            if on then
                r.worn = r.worn or {}
                r.worn[id] = true
                out[#out + 1] = link
            end
        end
    end
    return out
end

-- something was put on: look through the last few runs for it
function B.RunEquipped()
    local list = B.Runs()
    for i = 1, math.min(10, #list) do B.RunWorn(list[i]) end
end

-- A ninja: somebody who rolls Need on something their class can never use. Greed is fair game (to sell or disenchant),
-- so only Need counts. When in doubt a class is allowed the thing: better to miss one than to name someone unfairly
local function Set(...) local s = {} for _, v in ipairs({ ... }) do s[v] = true end return s end
local ARMOUR = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, DRUID = 2, ROGUE = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1 }
local KIND = { "cloth", "leather", "mail", "plate" }
-- shields, librams, idols, totems
local EXTRA = { [6] = { "a shield", Set("WARRIOR", "PALADIN", "SHAMAN") }, [7] = { "a libram", Set("PALADIN") }, [8] = { "an idol", Set("DRUID") }, [9] = { "a totem", Set("SHAMAN") } }
local ARMS = { WARRIOR = Set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18), PALADIN = Set(0, 1, 4, 5, 6, 7, 8),
    HUNTER = Set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18), ROGUE = Set(0, 2, 3, 4, 7, 13, 15, 16, 18), PRIEST = Set(4, 10, 15, 19),
    SHAMAN = Set(0, 1, 4, 5, 10, 13, 15), MAGE = Set(7, 10, 15, 19), WARLOCK = Set(7, 10, 15, 19), DRUID = Set(4, 5, 6, 10, 13, 15) }
local ARM_NAMES = { [0] = "an axe", [1] = "a two-handed axe", [2] = "a bow", [3] = "a gun", [4] = "a mace", [5] = "a two-handed mace", [6] = "a polearm",
    [7] = "a sword", [8] = "a two-handed sword", [10] = "a staff", [13] = "a fist weapon", [15] = "a dagger", [16] = "a thrown weapon", [18] = "a crossbow", [19] = "a wand" }

-- what the thing is, when this class can never use it; nil when it can, or we cannot tell
function B.NeverUses(class, link)
    local info = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
    if not (info and class and ARMOUR[class]) then return nil end
    local _, _, _, slot, _, kind, sub = info(link)
    if kind == 4 then
        if KIND[sub] and slot ~= "INVTYPE_CLOAK" and sub > ARMOUR[class] then return KIND[sub] end
        if EXTRA[sub] and not EXTRA[sub][2][class] then return EXTRA[sub][1] end
    elseif kind == 2 and ARM_NAMES[sub] and not ARMS[class][sub] then
        return ARM_NAMES[sub]
    end
end

-- the game's own sentence, turned into something to read the parts out of
local function Pattern(form)
    if type(form) ~= "string" then return nil end
    local p = form:gsub("%%(%d)%$", "%%"):gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p
end

local function Good(link)
    local q = tonumber(link:match("|cnIQ(%d)"))
    if q then return q >= 3 end
    return (link:find("|cff0070dd", 1, true) or link:find("|cffa335ee", 1, true) or link:find("|cffff8000", 1, true)) and true or false
end

-- somebody rolled Need
function B.RunNeed(who, link, class)
    local r = Inside()
    if not (r and who and link) or Secret(who) or Secret(link) then return end
    if who == YOU then who = UnitName and UnitName("player") end
    if not class and UnitClass then class = select(2, UnitClass(who)) end
    if not class or Secret(class) then return end
    local what = B.NeverUses(class, link)
    if not what then return end
    r.needs = r.needs or {}
    for _, n in ipairs(r.needs) do if n.who == who and n.link == link then return end end      -- said twice by the game
    if #r.needs < 20 then r.needs[#r.needs + 1] = { who = who, link = link, class = class, what = what } end
    if B.TagAdd and UnitName and who == UnitName("player") then B.TagAdd("ninja") end
end

-- a line in the loot chat: who got a good drop, or who rolled Need
function B.RunDrop(msg)
    local r = Inside()
    if not r or Secret(msg) or type(msg) ~= "string" then return end
    local link = msg:match("|c.-|h%[.-%]|h|r")
    if not link then return end
    local mine = UnitName and UnitName("player")
    local p = Pattern(LOOT_ROLL_NEED)                     -- "%s has selected Need for: %s"
    if p then
        local who = msg:match(p)
        if who then return B.RunNeed(who, link) end
    end
    p = Pattern(LOOT_ROLL_NEED_SELF)
    if p and msg:match(p) then return B.RunNeed(mine, link) end
    p = Pattern(LOOT_ROLL_ROLLED_NEED)                    -- "Need Roll - %d for %s by %s"
    if p then
        local _, _, who = msg:match(p)
        if who then return B.RunNeed(who, link) end
    end
    local who
    for _, form in pairs({ LOOT_ITEM_MULTIPLE, LOOT_ITEM, LOOT_ITEM_PUSHED }) do
        local q = Pattern(form)
        if q and not who then who = msg:match(q) end
    end
    if not who then
        for _, form in pairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF }) do
            local head = type(form) == "string" and form:match("^(.-)%%s")
            if head and head ~= "" and msg:sub(1, #head) == head then who = mine end
        end
    end
    if not who or Secret(who) or not Good(link) then return end
    r.drops = r.drops or {}
    if #r.drops < 40 then r.drops[#r.drops + 1] = { who = who, link = link } end
end

-- the newer roll window keeps its own list of who rolled what
function B.RunHistoryRolls(encounter, drop)
    local H = C_LootHistory
    if not (Inside() and H and H.GetSortedInfoForDrop) then return end
    local ok, info = pcall(H.GetSortedInfoForDrop, encounter, drop)
    if not ok or type(info) ~= "table" or Secret(info.itemHyperlink) then return end
    if B.RunWon then B.RunWon(info.itemHyperlink, info.winner) end
    local states = Enum and Enum.EncounterLootDropRollState
    for _, roll in ipairs(info.rollInfos or {}) do
        local state = roll.state
        if not Secret(state) and (state == (states and states.NeedMainSpec or 0) or state == (states and states.NeedOffSpec or 1)) then
            B.RunNeed(roll.playerName, info.itemHyperlink, roll.playerClass)
        end
    end
end

-- { who got how many good drops, in words }, { one line for each ninja roll }
function B.RunGreed(r)
    local got, order, who, flags = {}, {}, {}, {}
    for _, d in ipairs(r.drops or {}) do
        if not got[d.who] then got[d.who] = 0; order[#order + 1] = d.who end
        got[d.who] = got[d.who] + 1
    end
    for _, name in ipairs(order) do who[#who + 1] = name .. " x" .. got[name] end
    for _, n in ipairs(r.needs or {}) do
        flags[#flags + 1] = n.who .. " (" .. n.class:sub(1, 1) .. n.class:sub(2):lower() .. ") rolled Need on " .. n.what .. " they can never use: " .. n.link
    end
    return who, flags
end

-- what one of an item would fetch: the auction price when an auction addon knows it (and it can be sold there), else what a
-- vendor pays; nil when the game does not know the item yet
local function Price(link, id)
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local vendor, bound
    if info then
        local got = { pcall(info, link) }
        if got[1] then vendor, bound = got[12], got[15] == 1 end
    end
    local market
    if not bound then
        local a = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
        if a and a.GetAuctionPriceByItemID then
            local ok, p = pcall(a.GetAuctionPriceByItemID, "BoxerUI", id)
            if ok and type(p) == "number" and p > 0 then market = p end
        end
        local tsm = rawget(_G, "TSM_API")
        if not market and tsm and tsm.GetCustomPriceValue then
            local ok, p = pcall(tsm.GetCustomPriceValue, "DBMarket", "i:" .. id)
            if ok and type(p) == "number" and p > 0 then market = p end
        end
    end
    if market and market > (vendor or 0) then return market, true end
    return vendor, false
end

-- a run's loot in money: how much, and whether any auction price went into it. Runs from before everything was counted
-- only have the good pieces
function B.RunWorth(r)
    local total, auction = 0, false
    local function Add(link, id, n)
        local each, ah = Price(link, id)
        if each then total = total + each * n; auction = auction or ah end
    end
    if r.all then
        for id, one in pairs(r.all) do Add(one.link, id, one.n) end
    else
        for _, link in ipairs(r.loot) do
            local id = tonumber(link:match("item:(%d+)"))
            if id then Add(link, id, 1) end
        end
    end
    return total, auction
end

-- only your own loot, green or better
function B.RunLoot(msg)
    local r = Inside()
    if not r or Secret(msg) or type(msg) ~= "string" then return end
    local mine = false
    for _, form in ipairs({ LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF }) do
        local head = type(form) == "string" and form:match("^(.-)%%s")
        if head and head ~= "" and msg:sub(1, #head) == head then mine = true end
    end
    local link = mine and msg:match("|c.-|h%[.-%]|h|r")
    if not link then return end
    local id = tonumber(link:match("item:(%d+)"))
    if id then
        r.all = r.all or {}
        local have = r.all[id] or { link = link, n = 0 }
        have.n = have.n + (tonumber(msg:match("|h|rx(%d+)")) or 1)
        r.all[id] = have
    end
    local poor = link:find("|cff9d9d9d", 1, true) or link:find("|cffffffff", 1, true) or link:find("|cnIQ0", 1, true) or link:find("|cnIQ1", 1, true)
    if not poor and #r.loot < 40 then r.loot[#r.loot + 1] = link end
end

local function Span(s)
    s = math.max(0, math.floor(s))
    if s >= 3600 then return string.format("%dh %02dm", math.floor(s / 3600), math.floor(s / 60) % 60) end
    return string.format("%dm %02ds", math.floor(s / 60), s % 60)
end

function B.RunLines()
    local out = {}
    local list = B.Runs()
    if #list == 0 then return { "No runs yet. Walk into a dungeon and I'll keep notes. Woof!" } end
    for _, r in ipairs(list) do
        local took = (r.done and r.ended or r.left or time()) - r.start
        out[#out + 1] = string.format("|cff" .. BoxerUIAccent.hex .. "%s|r   %s   %s   %d %s%s", r.name, date and date("%d %b %H:%M", r.start) or "", Span(took),
            r.deaths, r.deaths == 1 and "death" or "deaths", r.done and "" or "   |cffffd35a(still going)|r")
        if #r.bosses > 0 then out[#out + 1] = "    Bosses: " .. table.concat(r.bosses, ", ") end
        if #r.loot > 0 then out[#out + 1] = "    Loot: " .. table.concat(r.loot, " ") end
    end
    return out
end

local ui
local GOLDEN, GREEN = { 1, 0.83, 0.35 }, { 0.49, 0.89, 0.55 }
local SKULLS = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:13:13|t "
local ICONS = { time = "Interface\\Icons\\INV_Misc_PocketWatch_01", gold = "Interface\\Icons\\INV_Misc_Coin_02",
    xp = "Interface\\Icons\\INV_Misc_Book_09", runs = "Interface\\Icons\\INV_Misc_Map_01", bosses = "Interface\\Icons\\INV_Misc_Head_Dragon_01" }
local LOOTS = 19        -- as many as fit on one line

local function Round(f, t)
    if not (f.CreateMaskTexture and t.AddMaskTexture) then return end
    local m = f:CreateMaskTexture()
    if not m then return end
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
end

-- a small rounded box with a picture and a few words
local function Chip(parent, height)
    local c = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    c:SetHeight(height)
    c:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    c:SetBackdropColor(0.03, 0.05, 0.08, 0.9)
    c:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.45)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    return c
end

local function Picture(tex, icon)
    tex:SetTexture(icon)
    if icon == SKULLS then tex:SetTexCoord(0, 1, 0, 1) else tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
end

local function Wide(fs)
    local w = fs.GetStringWidth and fs:GetStringWidth()
    return type(w) == "number" and w or 60
end

-- the colour of an item's quality, read from its link
local function Quality(link)
    local hex = link:match("|cff(%x%x%x%x%x%x)")
    if hex then return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 end
    local q = tonumber(link:match("|cnIQ(%d)"))
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 0.12, 1, 0
end

local function LootButton(c, i)
    local b = c.loots[i]
    if b then return b end
    b = CreateFrame("Button", nil, c)
    b:SetSize(30, 30)
    b.edge = b:CreateTexture(nil, "BORDER"); b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.on = b:CreateTexture(nil, "OVERLAY"); b.on:SetSize(16, 16); b.on:SetPoint("BOTTOMRIGHT", 5, -4)
    b.on:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    b:SetScript("OnEnter", function(self)
        if not (self.link and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(self.link); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function(self) if self.link and HandleModifiedItemClick then HandleModifiedItemClick(self.link) end end)
    c.loots[i] = b
    return b
end

local function Card(i)
    local c = ui.cards[i]
    if c then return c end
    c = B.Card(ui.page, 704, 100)
    -- the place itself behind the whole card, darkened from the left so the words stand clear
    c.art = c:CreateTexture(nil, "BACKGROUND", nil, 1); c.art:SetPoint("TOPLEFT", 3, -3); c.art:SetPoint("BOTTOMRIGHT", -3, 3); c.art:SetAlpha(0.6)
    c.shade = c:CreateTexture(nil, "BACKGROUND", nil, 2); c.shade:SetPoint("TOPLEFT", 3, -3); c.shade:SetPoint("BOTTOMRIGHT", -3, 3)
    if c.shade.SetGradient and CreateColor then
        c.shade:SetColorTexture(1, 1, 1, 1)
        c.shade:SetGradient("HORIZONTAL", CreateColor(0.03, 0.05, 0.09, 0.94), CreateColor(0.03, 0.05, 0.09, 0.3))
    else
        c.shade:SetColorTexture(0.03, 0.05, 0.09, 0.65)
    end
    c.ring = c:CreateTexture(nil, "ARTWORK", nil, 1); c.ring:SetSize(48, 48); c.ring:SetPoint("TOPLEFT", 14, -10); Round(c, c.ring)
    c.face = c:CreateTexture(nil, "ARTWORK", nil, 2); c.face:SetSize(44, 44); c.face:SetPoint("CENTER", c.ring, "CENTER", 0, 0); Round(c, c.face)
    c.name = B.Text(c, "GameFontNormalLarge", 74, 12, 420)
    c.date = Chip(c, 22); c.date:SetPoint("TOPRIGHT", -10, -10)
    c.date.words = c.date:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.date.words:SetPoint("CENTER")
    c.flawless = Chip(c, 22); c.flawless:SetPoint("RIGHT", c.date, "LEFT", -6, 0); c.flawless:SetWidth(92)
    c.flawless:SetBackdropColor(0.20, 0.15, 0.02, 0.95); c.flawless:SetBackdropBorderColor(GOLDEN[1], GOLDEN[2], GOLDEN[3], 1)
    local word = c.flawless:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); word:SetPoint("CENTER"); word:SetText("FLAWLESS")
    c.chips = {}
    for n = 1, 4 do
        local chip = Chip(c, 22)
        chip.icon:SetSize(15, 15); chip.icon:SetPoint("LEFT", 5, 0)
        chip.words = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); chip.words:SetPoint("LEFT", 25, 0)
        c.chips[n] = chip
    end
    c.money = Chip(c, 26); c.money:SetPoint("TOPLEFT", 14, -64); c.money:SetWidth(676)
    c.money:SetBackdropColor(0.12, 0.09, 0.02, 0.92); c.money:SetBackdropBorderColor(GOLDEN[1], GOLDEN[2], GOLDEN[3], 0.55)
    c.money.icon:SetSize(18, 18); c.money.icon:SetPoint("LEFT", 6, 0)
    c.money.words = c.money:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); c.money.words:SetPoint("LEFT", 30, 0)
    c.bosses = B.Text(c, "GameFontHighlightSmall", 16, 98, 672, 2)
    c.quests = B.Text(c, "GameFontHighlightSmall", 16, 98, 672, 2)
    c.worn = B.Text(c, "GameFontHighlightSmall", 16, 98, 672, 2)
    c.who = B.Text(c, "GameFontHighlightSmall", 16, 98, 672, 2)
    c.ninja = B.Text(c, "GameFontHighlightSmall", 16, 98, 672, 4)
    c.loots = {}
    c.more = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ui.cards[i] = c
    return c
end

-- one run on its card; returns how tall it came out
local function Paint(c, run, took)
    local clean = run.deaths == 0
    local edge = (clean and #run.bosses > 0) and GOLDEN or BoxerUIAccent
    local stripe = clean and GREEN or { 0.85, 0.35, 0.30 }
    c.stripe:SetColorTexture(stripe[1], stripe[2], stripe[3], 0.95)
    c:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge == GOLDEN and 0.8 or 0.35)
    local art, screen
    if B.PrepArt then art, screen = B.PrepArt(run.name) end
    if art then
        c.art:SetTexture(art)
        if screen then c.art:SetTexCoord(0.04, 0.96, 0.34, 0.68) else c.art:SetTexCoord(0, 1, 0.2, 0.7) end
        c.face:SetTexture(art)
        if screen then c.face:SetTexCoord(0.30, 0.70, 0.30, 0.74) else c.face:SetTexCoord(0.2, 0.8, 0.1, 0.9) end
    else
        c.face:SetTexture(SKULLS); c.face:SetTexCoord(0, 1, 0, 1)
    end
    c.art:SetShown(art ~= nil)
    c.ring:SetColorTexture(edge[1], edge[2], edge[3], 1)
    c.name:SetText(run.name); c.name:SetTextColor(1, 0.85, 0.4)
    c.date.words:SetText((date and date("%d %b  %H:%M", run.start) or "") .. (run.done and "" or "   |cffffd35astill going|r"))
    c.date:SetWidth(Wide(c.date.words) + 20)
    c.flawless:SetShown(clean and #run.bosses > 0 and true or false)

    local facts = { { ICONS.time, Span(took) }, { SKULLS, run.deaths .. (run.deaths == 1 and " death" or " deaths") } }
    facts[#facts + 1] = { ICONS.xp, (run.xp or 0) .. " XP" }
    local done = run.quests and #run.quests or 0
    facts[#facts + 1] = { "Interface\\GossipFrame\\ActiveQuestIcon", done .. (done == 1 and " quest" or " quests") }
    local x = 74
    for n, chip in ipairs(c.chips) do
        local fact = facts[n]
        if fact then
            Picture(chip.icon, fact[1])
            chip.words:SetText(fact[2])
            local width = Wide(chip.words) + 34
            chip:SetWidth(width); chip:ClearAllPoints(); chip:SetPoint("TOPLEFT", x, -34); chip:Show()
            x = x + width + 6
        else
            chip:Hide()
        end
    end

    local picked, worth, auction = run.gold or 0, 0, false
    if B.RunWorth then worth, auction = B.RunWorth(run) end
    local Coins = B.ShortMoney or tostring
    Picture(c.money.icon, ICONS.gold)
    c.money.words:SetText(string.format("|cff9fb0bdPicked up|r %s      |cff9fb0bdLoot worth about|r %s %s      |cffffd35aAll told about %s|r",
        Coins(picked), Coins(worth), auction and "|cff8a96a0(auction)|r" or "|cff8a96a0(vendor)|r", Coins(picked + worth)))

    local y = 98
    if #run.bosses > 0 then
        local names = {}
        for _, n in ipairs(run.bosses) do names[#names + 1] = TICK .. n end
        c.bosses:SetText(table.concat(names, "    "))
        local tall = c.bosses.GetStringHeight and c.bosses:GetStringHeight()
        y = y + (type(tall) == "number" and math.max(14, tall) or 14) + 8
    else
        c.bosses:SetText("|cff8a96a0No bosses down|r")
        y = y + 20
    end

    if done > 0 then
        local names = {}
        for _, q in ipairs(run.quests) do names[#names + 1] = TICK .. q.title end
        c.quests:ClearAllPoints(); c.quests:SetPoint("TOPLEFT", 16, -y)
        c.quests:SetText("|cffffd35aQuests:|r  " .. table.concat(names, "    ")); c.quests:Show()
        local tall = c.quests.GetStringHeight and c.quests:GetStringHeight()
        y = y + (type(tall) == "number" and math.max(14, tall) or 14) + 8
    else
        c.quests:Hide()
    end

    local worn, wearing = B.RunWorn and B.RunWorn(run) or {}, {}
    for _, link in ipairs(worn) do wearing[link] = true end
    local shown = math.min(LOOTS, #run.loot)
    for n = 1, shown do
        local b, link = LootButton(c, n), run.loot[n]
        local id = tonumber(link:match("item:(%d+)"))
        local icon = id and ((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id)))
        b.link = link
        b.on:SetShown(wearing[link] == true)
        b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark"); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local cr, cg, cb = Quality(link)
        b.edge:SetColorTexture(cr, cg, cb, 0.95)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 16 + (n - 1) * 34, -y); b:Show()
    end
    for n = shown + 1, #c.loots do c.loots[n]:Hide() end
    c.more:ClearAllPoints(); c.more:SetPoint("TOPLEFT", 16 + shown * 34 + 2, -y - 10)
    c.more:SetText(#run.loot > shown and ("+" .. (#run.loot - shown)) or "")
    if shown > 0 then y = y + 34 end
    if #worn > 0 then
        c.worn:ClearAllPoints(); c.worn:SetPoint("TOPLEFT", 16, -y - 4)
        c.worn:SetText(TICK .. "|cff3f9bffBlues you put on:|r  " .. table.concat(worn, "  ")); c.worn:Show()
        local tall = c.worn.GetStringHeight and c.worn:GetStringHeight()
        y = y + (type(tall) == "number" and math.max(14, tall) or 14) + 6
    else
        c.worn:Hide()
    end
    local who, flags = {}, {}
    if B.RunGreed then who, flags = B.RunGreed(run) end
    local function Line(fs, text)
        if not text then fs:Hide() return end
        fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 16, -y - 4); fs:SetText(text); fs:Show()
        local tall = fs.GetStringHeight and fs:GetStringHeight()
        y = y + (type(tall) == "number" and math.max(14, tall) or 14) + 6
    end
    Line(c.who, #who > 0 and ("|cff9fb0bdWho got the good stuff:|r  " .. table.concat(who, "    ")) or nil)
    Line(c.ninja, #flags > 0 and ("|TInterface\\RaidFrame\\ReadyCheck-NotReady:13:13|t |cffff6b5eNinja:|r  " .. table.concat(flags, "\n")) or nil)
    return y + 6
end

local function Show()
    if not ui then return end
    local list = B.Runs()
    local deaths, spent, bosses, gold = 0, 0, 0, 0
    local y = 66
    for i, run in ipairs(list) do
        local took = math.max(0, (run.done and run.ended or run.left or time()) - run.start)
        deaths, spent, bosses, gold = deaths + run.deaths, spent + took, bosses + #run.bosses, gold + (run.gold or 0) + (B.RunWorth and (B.RunWorth(run)) or 0)
        local c = Card(i)
        local tall = Paint(c, run, took)
        c:SetHeight(tall)
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y); c:Show()
        y = y + tall + 6
    end
    for i = #list + 1, #ui.cards do ui.cards[i]:Hide() end
    local totals = { #list, Span(spent), deaths, bosses, (B.ShortMoney and gold > 0) and B.ShortMoney(gold) or "none yet" }
    for n, tile in ipairs(ui.tiles) do tile.value:SetText(totals[n]) end
    ui.top:SetShown(#list > 0)
    ui.empty:SetShown(#list == 0)
end

-- what is behind each of the five totals: a title, then { words, figure } pairs; a lone word is a heading
function B.RunTotals(which)
    local list = B.Runs()
    local lines = {}
    local function Add(a, b) lines[#lines + 1] = { a, b } end
    local Coins = B.ShortMoney or tostring
    local function Took(r) return math.max(0, (r.done and r.ended or r.left or time()) - r.start) end
    -- add up a figure by name, biggest first
    local function Ranked(each, most, show)
        local sum, names = {}, {}
        for _, r in ipairs(list) do
            each(r, function(name, n)
                if not sum[name] then sum[name] = 0; names[#names + 1] = name end
                sum[name] = sum[name] + n
            end)
        end
        table.sort(names, function(a, b) if sum[a] ~= sum[b] then return sum[a] > sum[b] end return a < b end)
        for i = 1, math.min(most, #names) do
            if sum[names[i]] > 0 then Add(names[i], show and show(sum[names[i]]) or sum[names[i]]) end
        end
        if #names > most then Add("and " .. (#names - most) .. " more", "") end
    end
    local spent, deaths, clean, bosses, picked, worth, quests, xp = 0, 0, 0, 0, 0, 0, 0, 0
    local long, short, rich, richest
    for _, r in ipairs(list) do
        local took = Took(r)
        local loot = B.RunWorth and (B.RunWorth(r)) or 0
        spent, deaths, bosses = spent + took, deaths + r.deaths, bosses + #r.bosses
        picked, worth = picked + (r.gold or 0), worth + loot
        quests, xp = quests + (r.quests and #r.quests or 0), xp + (r.xp or 0)
        if r.deaths == 0 and #r.bosses > 0 then clean = clean + 1 end
        if not long or took > Took(long) then long = r end
        if not short or took < Took(short) then short = r end
        if not rich or (r.gold or 0) + loot > richest then rich, richest = r, (r.gold or 0) + loot end
    end
    local n = math.max(1, #list)
    local title
    if which == 1 then
        title = "Runs"
        Add("Flawless (no deaths, bosses down)", clean)
        Add("Quests finished inside", quests)
        Add("XP made inside", xp)
        Add("Where you have been")
        Ranked(function(r, add) add(r.name, 1) end, 8)
    elseif which == 2 then
        title = "Time inside"
        Add("All together", Span(spent))
        Add("A run, on average", Span(spent / n))
        if long then Add("Longest: " .. long.name, Span(Took(long))) end
        if short then Add("Shortest: " .. short.name, Span(Took(short))) end
        Add("Where the time went")
        Ranked(function(r, add) add(r.name, Took(r)) end, 6, Span)
    elseif which == 3 then
        title = "Deaths"
        Add("Runs without one", (function() local c = 0 for _, r in ipairs(list) do if r.deaths == 0 then c = c + 1 end end return c end)())
        Add("A run, on average", string.format("%.1f", deaths / n))
        if deaths > 0 then
            Add("Where you died")
            Ranked(function(r, add) add(r.name, r.deaths) end, 6)
        else
            Add("Not one. Good dog!", "")
        end
    elseif which == 4 then
        title = "Bosses down"
        Add("All together", bosses)
        Add("Who has fallen")
        Ranked(function(r, add) for _, name in ipairs(r.bosses) do add(name, 1) end end, 14, function(v) return "x" .. v end)
    else
        title = "All told, about"
        Add("Money picked up", Coins(picked))
        Add("Loot worth about", Coins(worth))
        Add("Together", Coins(picked + worth))
        if spent > 0 then Add("An hour inside, about", Coins(math.floor((picked + worth) * 3600 / spent))) end
        if rich and richest > 0 then Add("Best run: " .. rich.name, Coins(richest)) end
        Add("Where the money is")
        Ranked(function(r, add) add(r.name, (r.gold or 0) + (B.RunWorth and (B.RunWorth(r)) or 0)) end, 6, Coins)
    end
    return title, lines
end

local function TotalTip(tile, which)
    if not GameTooltip then return end
    local title, lines = B.RunTotals(which)
    GameTooltip:SetOwner(tile, "ANCHOR_BOTTOM")
    GameTooltip:SetText(title, GOLDEN[1], GOLDEN[2], GOLDEN[3])
    for _, l in ipairs(lines) do
        if l[2] == nil then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(l[1], BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        else
            GameTooltip:AddDoubleLine(l[1], tostring(l[2]), 0.85, 0.9, 1, 1, 1, 1)
        end
    end
    GameTooltip:Show()
end

-- the five totals along the top
local function Totals(f)
    local top = CreateFrame("Frame", nil, f)
    top:SetPoint("TOPLEFT", 0, 0); top:SetSize(704, 60)
    ui.tiles = {}
    for n, one in ipairs({ { ICONS.runs, "RUNS" }, { ICONS.time, "TIME INSIDE" }, { SKULLS, "DEATHS" }, { ICONS.bosses, "BOSSES DOWN" }, { ICONS.gold, "ALL TOLD" } }) do
        local tile = Chip(top, 60)
        tile:SetWidth(136); tile:SetPoint("TOPLEFT", (n - 1) * 142, 0)
        tile.icon:SetSize(30, 30); tile.icon:SetPoint("LEFT", 9, 0); Round(tile, tile.icon)
        Picture(tile.icon, one[1])
        tile.value = B.Text(tile, "GameFontNormalLarge", 46, 12, 86)
        tile.label = B.Text(tile, "GameFontDisableSmall", 46, 36, 86)
        tile.label:SetText(one[2])
        tile:EnableMouse(true)
        tile:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(GOLDEN[1], GOLDEN[2], GOLDEN[3], 1)
            TotalTip(self, n)
        end)
        tile:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.45)
            if GameTooltip then GameTooltip:Hide() end
        end)
        tile.total = n
        ui.tiles[n] = tile
    end
    return top
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "runs", label = "Run history", icon = "runs",
    about = "Your dungeon and raid runs: time, deaths, bosses and loot.",
    build = function(f)
        ui = { page = f, cards = {} }
        ui.top = Totals(f)
        ui.empty = B.Empty(f, 30)
        ui.empty.words:SetText("No runs yet. Walk into a dungeon and I'll keep notes. Woof!")
    end,
    refresh = Show,
}
--------------------------------------------------------------------------------
-- DEATH LOG: how I died. When and where, and the last hits from the game's death recap. What the game keeps hidden from
-- addons is left out, never compared or saved
--------------------------------------------------------------------------------
local KEEP, HITS = 50, 5
local ENV = { FALLING = "Falling", DROWNING = "Drowning", FATIGUE = "Fatigue", FIRE = "Fire", LAVA = "Lava", SLIME = "Slime" }

-- a value I may keep: not hidden, and really there
local function Open(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

local function Call(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return Open(v) end
end

-- the recap's number for my newest death, from the damage meter; nil when it does not say
local function RecapID()
    local M, E = C_DamageMeter, Enum
    if not (M and M.GetCombatSessionFromType and E and E.DamageMeterType and E.DamageMeterSessionType) then return nil end
    local session = Call(M.GetCombatSessionFromType, E.DamageMeterSessionType.Current, E.DamageMeterType.Deaths)
    local best
    for _, source in ipairs(session and session.combatSources or {}) do
        local id = Open(source.deathRecapID)
        if Open(source.isLocalPlayer) and id and id > 0 and (not best or id > best) then best = id end
    end
    return best
end

-- the last hits, the killing one first: { { by, spell, amount, over }, ... }
function B.ReadRecap()
    local R = C_DeathRecap
    if not (R and R.GetRecapEvents) then return nil, "this client has no death recap for addons" end
    local events = Call(R.GetRecapEvents, RecapID())
    if type(events) ~= "table" or not events[1] then return nil, "the game gave no recap" end
    local hits = {}
    for _, e in ipairs(events) do
        local env = Open(e.environmentalType)
        env = type(env) == "string" and (ENV[env:upper()] or env) or nil
        local hit = { by = Open(e.sourceName), spell = Open(e.spellName) or env, amount = Open(e.amount), over = Open(e.overkill), id = Open(e.spellId) }
        if not hit.spell and Open(e.event) == "SWING_DAMAGE" then hit.spell = "Melee" end
        if hit.by or hit.spell or hit.amount then hits[#hits + 1] = hit end
        if #hits >= HITS then break end
    end
    if not hits[1] then return nil, "the game keeps the recap hidden from addons" end
    return hits
end

function B.Deaths()
    local db = B.DB()
    db.deathLog = db.deathLog or {}
    return db.deathLog
end

-- "Fireball from Defias Wizard (212)"
function B.HitText(hit)
    local text = hit.spell or "Something"
    if hit.by then text = text .. " from " .. hit.by end
    if hit.amount then text = text .. " (" .. hit.amount .. ")" end
    return text
end

function B.DeathLine(d)
    local how = d.hits and B.HitText(d.hits[1]) or (d.fighting and ("fighting " .. d.fighting)) or "no word on what did it"
    return (date and date("%d %b %H:%M", d.at) or "") .. "  " .. (d.where or "?") .. (d.inside and " (inside)" or "") .. ": " .. how
end

-- what has killed me most, "name  x3", up to three
function B.DeathTop()
    local n, names = {}, {}
    for _, d in ipairs(B.Deaths()) do
        local who = d.hits and (d.hits[1].by or d.hits[1].spell) or d.fighting
        if who then
            if not n[who] then n[who] = 0; names[#names + 1] = who end
            n[who] = n[who] + 1
        end
    end
    table.sort(names, function(a, b) if n[a] ~= n[b] then return n[a] > n[b] end return a < b end)
    local out = {}
    for i = 1, math.min(3, #names) do out[i] = names[i] .. "  x" .. n[names[i]] end
    return out
end

local function Later(seconds, fn) if C_Timer then C_Timer.After(seconds, fn) end end

function B.LogDeath()
    local list = B.Deaths()
    local inside = IsInInstance and Open((IsInInstance())) and true or false
    local d = { at = time and time() or 0, who = Call(UnitName, "player"), where = Call(GetRealZoneText), inside = inside or nil,
        level = Call(UnitLevel, "player"),
        fighting = Call(UnitCanAttack, "player", "target") and Call(UnitName, "target") or nil, boss = B.encounter }
    table.insert(list, 1, d)
    while #list > KEEP do table.remove(list) end
    -- the recap is written a moment after I fall: look twice
    local function Look() if not d.hits then d.hits = B.ReadRecap() end end
    Later(1, Look)
    Later(5, Look)
end

-- /boxer deaths, and /boxer deaths check to see what the game gives
function B.DeathCommand(rest)
    if (rest or ""):match("^%s*check") then
        local hits, why = B.ReadRecap()
        B.Print(hits and ("death recap: " .. B.HitText(hits[1])) or ("death recap: " .. why))
        return
    end
    local list = B.Deaths()
    if not list[1] then B.Print("no deaths logged yet"); return end
    for i = 1, math.min(5, #list) do B.Print(B.DeathLine(list[i])) end
end

-- what one card says: who, what with, where, and what came before
local SKULL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
function B.DeathCard(d)
    local hit = d.hits and d.hits[1]
    local c = { icon = SKULL }
    if hit then
        c.title = hit.by or hit.spell or "Something"
        local how = hit.by and hit.spell or nil
        local hurt = hit.amount and ("|cffff6b5e" .. hit.amount .. " damage|r") or nil
        if hit.amount and hit.over and hit.over > 0 then hurt = hurt .. "  |cff9fb0bd(" .. hit.over .. " more than you had)|r" end
        c.how = (how and ("|cff" .. BoxerUIAccent.hex .. how .. "|r   ") or "") .. (hurt or "")
        local art = hit.id and C_Spell and Call(C_Spell.GetSpellTexture, hit.id)
        if art then c.icon = art end
    else
        c.title = d.fighting or "Unknown"
        c.how = d.fighting and "|cff9fb0bdwhat you had targeted: the game gave no recap|r" or "|cff9fb0bdthe game gave no recap|r"
    end
    c.where = (d.where or "?") .. (d.inside and "  |cffffd35ainside|r" or "")
    local before = {}
    for n = 2, math.min(3, #(d.hits or {})) do before[#before + 1] = B.HitText(d.hits[n]) end
    c.before = before[1] and ("|cff6f7b86Before that:|r " .. table.concat(before, ",  ")) or ""
    return c
end

-- everything kept about one death, a line each, for the opened card
function B.DeathDetail(d)
    local out, total = {}, 0
    local function Label(a, b) out[#out + 1] = "|cff9fb0bd" .. a .. "|r  " .. b end
    if d.hits then
        out[#out + 1] = "|cff" .. BoxerUIAccent.hex .. "What hit you, the last one first|r"
        for n, h in ipairs(d.hits) do
            local line = n .. ".  " .. (h.spell or "Something") .. (h.by and ("  from " .. h.by) or "")
            if h.amount then
                total = total + h.amount
                line = line .. "   |cffff6b5e" .. h.amount .. " damage|r"
            end
            if n == 1 then line = line .. "   |cffffd35athe killing blow" .. ((h.over or 0) > 0 and (", " .. h.over .. " more than you had") or "") .. "|r" end
            out[#out + 1] = line
        end
        if total > 0 then Label("Those hits together:", total .. " damage") end
    else
        out[#out + 1] = "|cff9fb0bdThe game gave no recap, so there are no hits to show.|r"
    end
    out[#out + 1] = " "
    Label("When:", date and date("%A %d %b, %H:%M", d.at) or "?")
    Label("Where:", (d.where or "?") .. (d.inside and ", inside an instance" or ""))
    if d.level then Label("Your level then:", d.level) end
    if d.boss then Label("Boss fight:", d.boss) end
    if d.fighting then Label("You had targeted:", d.fighting) end
    return out
end

-- shown until my first death is logged, so the page is not bare. Never saved, never counted
local SAMPLE = { sample = true, where = "Westfall (sample)", hits = { { by = "Defias Pillager", spell = "Fireball", amount = 212, over = 34 }, { by = "Defias Pillager", spell = "Melee", amount = 61 }, { by = "Defias Looter", spell = "Melee", amount = 38 } } }

local SHOWN = 5
local log

local ShowDeaths

local RED, GOLD = { 0.85, 0.22, 0.18 }, { 1, 0.83, 0.35 }

-- a flat block of colour
local function Block(f, layer, c, a, x, y, w, h)
    local t = f:CreateTexture(nil, layer)
    t:SetPoint("TOPLEFT", x, -y); t:SetSize(w, h)
    t:SetColorTexture(c[1], c[2], c[3], a)
    return t
end

local function HitArt(h)
    local art = h.id and C_Spell and Call(C_Spell.GetSpellTexture, h.id)
    if art then return art end
    return h.spell == "Melee" and "Interface\\Icons\\Ability_MeleeDamage" or "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
end

local function Big()
    local c = log.big
    if c then return c end
    c = B.Card(log.page, 704, 300)
    c:SetPoint("TOPLEFT", 0, -48)
    c.stripe:SetColorTexture(RED[1], RED[2], RED[3], 0.95)
    -- the place where it happened, faded behind the top, with red washing in from the left
    c.art = c:CreateTexture(nil, "BACKGROUND", nil, 1); c.art:SetPoint("TOPLEFT", 4, -4); c.art:SetSize(696, 104)
    local wash = Block(c, "BORDER", RED, 0.22, 4, 4, 696, 104)
    if wash.SetGradient and CreateColor then
        wash:SetColorTexture(1, 1, 1, 1)
        wash:SetGradient("HORIZONTAL", CreateColor(RED[1], RED[2], RED[3], 0.55), CreateColor(RED[1], RED[2], RED[3], 0))
    end
    local ring = Block(c, "ARTWORK", GOLD, 1, 18, 20, 72, 72); Round(c, ring)
    local rim = c:CreateTexture(nil, "ARTWORK", nil, 1); rim:SetSize(68, 68); rim:SetPoint("CENTER", ring, "CENTER", 0, 0)
    rim:SetColorTexture(0.12, 0.02, 0.02, 1); Round(c, rim)
    c.icon = c:CreateTexture(nil, "OVERLAY"); c.icon:SetSize(64, 64); c.icon:SetPoint("CENTER", ring, "CENTER", 0, 0); Round(c, c.icon)
    local gold = CreateFrame("Frame", nil, c, "BackdropTemplate")
    gold.roundKit = true          -- an edge only: never to be given a ground, which would cover the whole card
    gold:SetAllPoints()
    gold:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14 })
    gold:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.85)
    c.star = c:CreateTexture(nil, "BORDER", nil, 2)
    c.star:SetSize(150, 150); c.star:SetPoint("CENTER", ring, "CENTER", 0, 0)
    c.star:SetTexture("Interface\\Cooldown\\star4"); c.star:SetBlendMode("ADD"); c.star:SetVertexColor(1, 0.45, 0.2)
    local ribbon = B.Text(c, "GameFontNormalSmall", 106, 12, 300)
    ribbon:SetText("K N O C K E D   O U T")
    c.title = B.Text(c, "GameFontNormalHuge", 106, 30, 400)
    c.how = B.Text(c, "GameFontNormalLarge", 106, 60, 400)
    c.where = B.Text(c, "GameFontHighlight", 106, 84, 400)
    local function Right(font, y)
        local fs = c:CreateFontString(nil, "OVERLAY", font); fs:SetPoint("TOPRIGHT", -18, -y); fs:SetJustifyH("RIGHT")
        return fs
    end
    c.amount = Right("GameFontNormalHuge", 22)
    c.amount:SetTextColor(1, 0.42, 0.37)
    local path, size, flags = c.amount:GetFont()
    if type(size) == "number" then c.amount:SetFont(path, size + 16, flags or "") end
    c.unit = Right("GameFontHighlight", 62)
    c.over = Right("GameFontDisableSmall", 80)
    Block(c, "ARTWORK", RED, 0.7, 12, 112, 680, 2)
    -- one row for each hit: its picture, who, and a bar as long as it hurt
    B.Text(c, "GameFontNormalSmall", 16, 122, 300):SetText("HOW IT WENT DOWN")
    B.Text(c, "GameFontDisableSmall", 390, 122, 200):SetText("how hard it hit, last one first")
    c.hits, c.full, c.value = {}, {}, {}
    for n = 1, HITS do
        local y = 140 + (n - 1) * 32
        local r = {}
        r.back = Block(c, "BORDER", n == 1 and RED or { 1, 1, 1 }, n == 1 and 0.22 or 0.04, 12, y, 680, 30)
        r.icon = c:CreateTexture(nil, "ARTWORK"); r.icon:SetPoint("TOPLEFT", 16, -(y + 2)); r.icon:SetSize(26, 26)
        r.name = B.Text(c, "GameFontHighlight", 52, y + 8, 320)
        r.track = Block(c, "ARTWORK", { 0, 0, 0 }, 0.45, 390, y + 9, 200, 12)
        r.bar = c:CreateTexture(nil, "OVERLAY"); r.bar:SetPoint("TOPLEFT", 390, -(y + 9)); r.bar:SetHeight(12)
        r.bar:SetColorTexture(RED[1], RED[2], RED[3], n == 1 and 1 or 0.65)
        r.num = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.num:SetPoint("TOPRIGHT", c, "TOPRIGHT", -20, -(y + 8))
        c.hits[n] = r
    end
    c.none = B.Text(c, "GameFontDisable", 18, 146, 660)
    c.facts = {}
    for n = 1, 4 do
        local tile = CreateFrame("Frame", nil, c, "BackdropTemplate")
        tile:SetSize(164, 46)
        tile:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        tile:SetBackdropColor(0.04, 0.05, 0.08, 1); tile:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5)
        tile.label = B.Text(tile, "GameFontDisableSmall", 10, 8, 146)
        tile.value = B.Text(tile, "GameFontHighlight", 10, 24, 146)
        c.facts[n] = tile
    end
    local pup = c:CreateTexture(nil, "OVERLAY"); pup:SetSize(34, 34); pup:SetPoint("BOTTOMLEFT", 14, 5)
    pup:SetTexture("Interface\\AddOns\\BoxerUI\\media\\icon"); Round(c, pup)
    c.foot = c:CreateFontString(nil, "OVERLAY", "GameFontNormal"); c.foot:SetPoint("LEFT", pup, "RIGHT", 10, 0)
    -- the bars grow and the numbers count up as it opens; the burst keeps breathing
    c.t = 0
    function c.Step(dt)
        c.t = c.t + (dt or 0)
        local g = 1 - (1 - math.min(1, c.t / 0.8)) ^ 3
        for n, r in ipairs(c.hits) do
            if c.full[n] then
                r.bar:SetWidth(math.max(1, c.full[n] * g))
                r.num:SetText(c.value[n] and math.floor(c.value[n] * g + 0.5) or "?")
            end
        end
        if c.first then c.amount:SetText(math.floor(c.first * g + 0.5)) end
        c.star:SetAlpha(0.4 + 0.2 * math.sin(c.t * 2.5))
        if c.star.SetRotation then c.star:SetRotation(c.t * 0.25) end
    end
    c:SetScript("OnUpdate", function(_, dt) c.Step(dt) end)
    -- a button you can see; clicking anywhere on the card does the same
    c.back = CreateFrame("Button", nil, c, "BackdropTemplate")
    c.back:SetSize(120, 28); c.back:SetPoint("BOTTOMRIGHT", -12, 6)
    c.back:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    c.back:SetBackdropColor(BoxerUIAccent[1] * 0.28, BoxerUIAccent[2] * 0.28, BoxerUIAccent[3] * 0.28, 1)
    c.back:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    local word = c.back:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); word:SetPoint("CENTER"); word:SetText("<  Back")
    local glow = c.back:CreateTexture(nil, "HIGHLIGHT"); glow:SetPoint("TOPLEFT", 2, -2); glow:SetPoint("BOTTOMRIGHT", -2, 2)
    glow:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.25)
    c.back:SetScript("OnClick", function() log.open = nil; ShowDeaths() end)
    c:EnableMouse(true)
    c:SetScript("OnMouseUp", function() log.open = nil; ShowDeaths() end)
    log.big = c
    return c
end

-- what the dog has to say about it
local QUIPS = { "Shake it off, good dog.", "Walk it off. Treats are waiting.", "Sniff twice next time, pup.",
    "Somebody is going on the chew list.", "Up you get. Zoomies back to your body!" }

local function ShowBig(d)
    local c = Big()
    if c.death ~= d or not c:IsShown() then c.t = 0 end
    c.death = d
    c.first = d.hits and d.hits[1].amount or nil
    local say = B.DeathCard(d)
    local hits = d.hits or {}
    local first = hits[1]
    local art, screen
    if B.PrepArt then art, screen = B.PrepArt((d.where or ""):gsub(" %(sample%)", "")) end
    if art then c.art:SetTexture(art) end
    c.art:SetShown(art ~= nil)
    if art and screen then c.art:SetTexCoord(0.04, 0.96, 0.34, 0.66)
    elseif art then c.art:SetTexCoord(0, 1, 0.25, 0.65) end
    c.art:SetAlpha(0.45)
    c.icon:SetTexture(say.icon)
    if say.icon ~= SKULL then c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) else c.icon:SetTexCoord(0, 1, 0, 1) end
    c.title:SetText(say.title .. (d.sample and "  |cff9fb0bd(sample)|r" or ""))
    c.how:SetText((first and first.by and first.spell) and ("|cff" .. BoxerUIAccent.hex .. first.spell .. "|r") or (first and "got you" or "no recap"))
    c.where:SetText(say.where)
    c.amount:SetText(first and first.amount or "")
    c.unit:SetText((first and first.amount) and "damage" or "")
    c.over:SetText((first and (first.over or 0) > 0) and (first.over .. " more than you had") or "")
    local top, total = 1, 0
    for _, h in ipairs(hits) do top = math.max(top, h.amount or 0); total = total + (h.amount or 0) end
    for n, r in ipairs(c.hits) do
        local h = hits[n]
        for _, part in pairs(r) do part:SetShown(h ~= nil) end
        if h then
            r.icon:SetTexture(HitArt(h)); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.name:SetText((h.spell or "Something") .. (h.by and ("  |cff9fb0bd" .. h.by .. "|r") or "")
                .. (n == 1 and "   |cffffd35akilling blow|r" or ""))
            c.full[n], c.value[n] = 200 * (h.amount or 0) / top, h.amount
            r.bar:SetShown((h.amount or 0) > 0)
        else
            c.full[n], c.value[n] = nil, nil
        end
    end
    c.none:SetText(first and "" or "The game gave no recap, so there are no hits to show.")
    local rows = math.max(1, #hits)
    local y = 140 + rows * 32 + 6
    local facts = {
        { "WHEN", date and date("%d %b, %H:%M", d.at) or "?" },
        { "WHERE", (d.where or "?") .. (d.inside and " (inside)" or "") },
        { "YOUR LEVEL", d.level or "not kept" },
        d.boss and { "BOSS FIGHT", d.boss } or { "YOU HAD TARGETED", d.fighting or "nothing" },
    }
    for n, tile in ipairs(c.facts) do
        tile:ClearAllPoints(); tile:SetPoint("TOPLEFT", 12 + (n - 1) * 172, -y)
        tile.label:SetText(facts[n][1]); tile.value:SetText(facts[n][2])
    end
    local quip = QUIPS[(d.at or 0) % #QUIPS + 1]
    c.foot:SetText(total > 0 and ("|cffff6b5e" .. total .. " damage|r in all.  " .. quip) or quip)
    c.Step(0)
    c:SetHeight(y + 46 + 40)
    c:Show()
end

local function DeathFrame(i)
    local c = log.cards[i]
    if c then return c end
    c = B.Card(log.page, 704, 76)
    c.stripe:SetColorTexture(0.85, 0.22, 0.18, 0.95)
    c.art = c:CreateTexture(nil, "BACKGROUND", nil, 1); c.art:SetPoint("TOPRIGHT", -3, -3); c.art:SetPoint("BOTTOMRIGHT", -3, 3)
    c.art:SetWidth(300); c.art:SetAlpha(0.3)
    local wash = Block(c, "BORDER", RED, 0.12, 4, 4, 300, 68)
    if wash.SetGradient and CreateColor then
        wash:SetColorTexture(1, 1, 1, 1)
        wash:SetGradient("HORIZONTAL", CreateColor(RED[1], RED[2], RED[3], 0.4), CreateColor(RED[1], RED[2], RED[3], 0))
    end
    c.rim = c:CreateTexture(nil, "ARTWORK")
    c.rim:SetSize(48, 48); c.rim:SetPoint("LEFT", 13, 0); c.rim:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1); Round(c, c.rim)
    c.icon = c:CreateTexture(nil, "OVERLAY")
    c.icon:SetSize(44, 44); c.icon:SetPoint("CENTER", c.rim, "CENTER", 0, 0); Round(c, c.icon)
    c.title = B.Text(c, "GameFontNormalLarge", 72, 8, 470)
    c.when = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); c.when:SetPoint("TOPRIGHT", -10, -10)
    c.how = B.Text(c, "GameFontHighlight", 72, 27, 620)
    c.where = B.Text(c, "GameFontHighlightSmall", 72, 45, 620)
    c.before = B.Text(c, "GameFontHighlightSmall", 72, 60, 620)
    c.more = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); c.more:SetPoint("BOTTOMRIGHT", -10, 8)
    -- a click opens a death up; the opened card goes back to the list
    c:EnableMouse(true)
    c:SetScript("OnMouseUp", function() log.open = c.death; ShowDeaths() end)
    c.more:SetText("Click for more")
    log.cards[i] = c
    return c
end

function ShowDeaths()
    if not log then return end
    local list, top = B.Deaths(), B.DeathTop()
    local real = #list
    if real == 0 then SAMPLE.at = time and time() or 0; list = { SAMPLE } end
    -- one death opened up: it has the page to itself
    local open
    for _, d in ipairs(list) do if d == log.open then open = d end end
    log.open = open
    local shown = open and {} or list
    if open then ShowBig(open) elseif log.big then log.big:Hide() end
    for i = 1, math.min(SHOWN, #shown) do
        local d, c = shown[i], DeathFrame(i)
        c.death = d
        local say = B.DeathCard(d)
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -48 - (i - 1) * 80); c:Show()
        c.icon:SetTexture(say.icon)
        if say.icon ~= SKULL then c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) else c.icon:SetTexCoord(0, 1, 0, 1) end
        c.title:SetText(say.title .. (d.sample and "  |cff9fb0bd(sample)|r" or ""))
        c.when:SetText(date and date("%d %b  %H:%M", d.at) or "")
        c.how:SetText(say.how); c.where:SetText(say.where); c.before:SetText(say.before)
        local art, screen
        if B.PrepArt then art, screen = B.PrepArt((d.where or ""):gsub(" %(sample%)", "")) end
        if art then
            c.art:SetTexture(art)
            if screen then c.art:SetTexCoord(0.04, 0.96, 0.32, 0.72) else c.art:SetTexCoord(0, 1, 0.15, 0.75) end
        end
        c.art:SetShown(art ~= nil)
    end
    for i = math.min(SHOWN, #shown) + 1, #log.cards do log.cards[i]:Hide() end
    log.top:SetShown(true)
    if real == 0 then log.sum:SetText("No deaths yet. Good dog. The card below is only a sample.")
    else
        log.sum:SetText(string.format("%d %s", real, real == 1 and "death" or "deaths")
            .. (top[1] and ("      |cff9fb0bdKills you most:|r  " .. table.concat(top, "     ")) or ""))
    end
    log.empty:SetShown(false)
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "deaths", label = "Death log", icon = "deaths",
    about = "How you died: where, and what hit you.",
    build = function(f)
        log = { page = f, cards = {} }
        log.top = B.Card(f, 704, 40); log.top:SetPoint("TOPLEFT", 0, 0)
        log.top.stripe:SetColorTexture(0.85, 0.22, 0.18, 0.95)
        log.sum = B.Text(log.top, "GameFontNormalLarge", 14, 12, 672)
        log.empty = B.Empty(f, 30)
        log.empty.words:SetText("No deaths yet. Good dog.")
    end,
    refresh = ShowDeaths,
}

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, a, b, c, d, e)
    if event == "PLAYER_DEAD" then B.RunDeath(); B.LogDeath()
    elseif event == "ENCOUNTER_START" then B.encounter = not (issecretvalue and issecretvalue(b)) and b or nil
    elseif event == "ENCOUNTER_END" then B.encounter = nil; B.RunBoss(b, e, a)
    elseif event == "BOSS_KILL" then B.RunBoss(b, 1, a)
    elseif event == "CHAT_MSG_LOOT" then B.RunLoot(a); B.RunDrop(a)
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then B.RunHistoryRolls(a, b); return
    elseif event == "QUEST_LOG_UPDATE" then B.RunQuests(); return
    elseif event == "QUEST_TURNED_IN" then B.RunTurnedIn(a)
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then B.RunEquipped(); return
    elseif event == "PLAYER_MONEY" or event == "PLAYER_XP_UPDATE" then B.RunCounted()
    else B.RunCounted(); B.RunZone() end
    if B.DungeonWindow then B.DungeonWindow() end
end)

function B.RunsStart()
    for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "ENCOUNTER_START", "ENCOUNTER_END", "CHAT_MSG_LOOT", "BOSS_KILL", "PLAYER_MONEY", "PLAYER_XP_UPDATE", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_EQUIPMENT_CHANGED", "LOOT_HISTORY_UPDATE_DROP" }) do
        pcall(ev.RegisterEvent, ev, name)
    end
end
