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

local function Card(i)
    local c = ui.cards[i]
    if c then return c end
    c = B.Card(ui.page, 704, 78)
    c.art = c:CreateTexture(nil, "BACKGROUND", nil, 1); c.art:SetPoint("TOPRIGHT", -1, -1); c.art:SetPoint("BOTTOMRIGHT", -1, 1); c.art:SetWidth(300); c.art:SetAlpha(0.35)
    c.name = B.Text(c, "GameFontNormalLarge", 14, 8, 380)
    c.when = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.when:SetPoint("TOPRIGHT", -10, -10)
    c.stats = B.Text(c, "GameFontHighlight", 14, 29, 672)
    c.bosses = B.Text(c, "GameFontHighlightSmall", 14, 46, 672)
    c.loot = B.Text(c, "GameFontHighlightSmall", 14, 61, 672)
    ui.cards[i] = c
    return c
end

local function Show()
    if not ui then return end
    local list = B.Runs()
    local deaths, spent = 0, 0
    for i, r in ipairs(list) do
        local took = (r.done and r.ended or r.left or time()) - r.start
        deaths, spent = deaths + r.deaths, spent + math.max(0, took)
        local c = Card(i)
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -48 - (i - 1) * 82); c:Show()
        local art = B.PrepArt and B.PrepArt(r.name)
        if art then c.art:SetTexture(art); c.art:SetTexCoord(0.04, 0.96, 0.32, 0.72); c.art:Show() else c.art:Hide() end
        c.name:SetText(r.name)
        c.when:SetText((date and date("%d %b  %H:%M", r.start) or "") .. (r.done and "" or "   |cffffd35astill going|r"))
        c.stats:SetText(string.format("|cff" .. BoxerUIAccent.hex .. "%s|r     |cff%s%d %s|r", Span(took), r.deaths == 0 and "7ce38b" or "d98080", r.deaths, r.deaths == 1 and "death" or "deaths"))
        c.bosses:SetText(#r.bosses > 0 and ("|cff9fb0bdBosses:|r " .. table.concat(r.bosses, ", ")) or "|cff6f7b86No bosses down|r")
        c.loot:SetText(#r.loot > 0 and ("|cff9fb0bdLoot:|r " .. table.concat(r.loot, " ")) or "")
        if (r.gold or 0) + (r.xp or 0) > 0 and B.ShortMoney then
            c.stats:SetText(c.stats:GetText() .. "     " .. B.ShortMoney(r.gold or 0) .. "     " .. (r.xp or 0) .. " XP")
        end
        if r.deaths == 0 then c.stripe:SetColorTexture(0.49, 0.89, 0.55, 0.95) else c.stripe:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.95) end
    end
    for i = #list + 1, #ui.cards do ui.cards[i]:Hide() end
    ui.top:SetShown(#list > 0)
    ui.sum:SetText(string.format("%d %s     %s inside     %d %s", #list, #list == 1 and "run" or "runs", Span(spent), deaths, deaths == 1 and "death" or "deaths"))
    ui.empty:SetShown(#list == 0)
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "runs", label = "Run history", icon = "runs",
    about = "Your dungeon and raid runs: time, deaths, bosses and loot.",
    build = function(f)
        ui = { page = f, cards = {} }
        ui.top = B.Card(f, 704, 40); ui.top:SetPoint("TOPLEFT", 0, 0)
        ui.sum = B.Text(ui.top, "GameFontNormalLarge", 14, 12, 672)
        ui.empty = B.Empty(f, 30)
        ui.empty.words:SetText("No runs yet. Walk into a dungeon and I'll keep notes. Woof!")
    end,
    refresh = Show,
}

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, a, b, c, d, e)
    if event == "PLAYER_DEAD" then B.RunDeath()
    elseif event == "ENCOUNTER_END" then B.RunBoss(b, e, a)
    elseif event == "BOSS_KILL" then B.RunBoss(b, 1, a)
    elseif event == "CHAT_MSG_LOOT" then B.RunLoot(a)
    elseif event == "PLAYER_MONEY" or event == "PLAYER_XP_UPDATE" then B.RunCounted()
    else B.RunCounted(); B.RunZone() end
    if B.DungeonWindow then B.DungeonWindow() end
end)

function B.RunsStart()
    for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "ENCOUNTER_END", "CHAT_MSG_LOOT", "BOSS_KILL", "PLAYER_MONEY", "PLAYER_XP_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, name)
    end
end
