BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's dog tags: silly badges for the things that happen to you. Counted per character from the day BoxerUI has them
-- (levels and money count what you already have). A tag pops up with a woof when you earn it, the newest shows on the
-- level-up card, and /boxer tags lists them all.
--   /boxer tags            the list
--   /boxer tags on|off     pop one up when it is earned, or not (on to start with; counting carries on either way)
local ADDON, ns = ...
local B = ns.B

local ART = "Interface\\AddOns\\" .. ADDON .. "\\media\\dogtag"
local WOOF = "Interface\\AddOns\\" .. ADDON .. "\\media\\woof.ogg"

-- { id, name, what it is for, stat, goal }
B.TAGS = {
    { "bonk", "Bonk", "Fall to your death", "falls", 1 },
    { "flyer", "Can't Fly", "Fall to your death 10 times", "falls", 10 },
    { "nap", "Lie Down", "Die 10 times", "deaths", 10 },
    { "nine", "Nine Lives", "Die 50 times", "deaths", 50 },
    { "paddle", "Doggy Paddle", "Drown", "drowned", 1 },
    { "catch", "First Catch", "Fish something up", "fish", 1 },
    { "fisher", "Wet Nose", "Fish up 100 things", "fish", 100 },
    { "zoom", "Zoomies", "Jump 1,000 times", "jumps", 1000 },
    { "roo", "Part Kangaroo", "Jump 10,000 times", "jumps", 10000 },
    { "good", "Good Boy", "Hand in 50 quests", "quests", 50 },
    { "best", "Very Good Boy", "Hand in 500 quests", "quests", 500 },
    { "sniff", "Sniffing Around", "Visit 20 zones", "zones", 20 },
    { "digger", "Digger", "Loot 500 times", "loots", 500 },
    { "bone", "Big Bone", "Hold 100 gold", "gold", 100 },
    { "hoard", "Treat Hoarder", "Hold 1,000 gold", "gold", 1000 },
    { "alpha", "Alpha", "Bring down 25 dungeon bosses", "bosses", 25 },
    { "home", "Homesick", "Use your hearthstone 25 times", "hearths", 25 },
    { "ride", "Car Ride!", "Take 25 flights", "flights", 25 },
    { "snooze", "Nap Time", "Go away 10 times", "afk", 10 },
    { "dance", "Tail Wagger", "Dance 25 times", "dances", 25 },
    { "leash", "Off the Leash", "Reach level 40", "level", 40 },
    { "grown", "All Grown Up", "Reach level 60", "level", 60 },
}

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

function B.TagPopupOn() return B.DB().tagPopup ~= false end

function B.TagData()
    local db = B.DB()
    db.tags = db.tags or {}
    local key = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
    local c = db.tags[key]
    if not c then c = { stats = {}, got = {}, zones = {} }; db.tags[key] = c end
    return c
end

function B.TagCount()
    local c, n = B.TagData(), 0
    for _, t in ipairs(B.TAGS) do if c.got[t[1]] then n = n + 1 end end
    return n, #B.TAGS
end

--------------------------------------------------------------------------------
-- The popup: one at a time, the rest wait their turn
--------------------------------------------------------------------------------
local queue, pop = {}, nil
local STAY, FADE = 5, 1

local function Panel(f)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.95)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local e = f:CreateTexture(nil, "BORDER")
        e:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        e:SetPoint(side[1]); e:SetPoint(side[2])
        if side[1]:sub(1, 3) == side[2]:sub(1, 3) then e:SetHeight(1.5) else e:SetWidth(1.5) end
    end
end

local function Next()
    local tag = table.remove(queue, 1)
    if not tag then return end
    if not pop then
        pop = CreateFrame("Frame", "BoxerUITagPop", UIParent)
        pop:SetSize(280, 60)
        pop:SetPoint("TOP", UIParent, "TOP", 0, -90)
        pop:SetFrameStrata("HIGH")
        Panel(pop)
        local icon = pop:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(ART); icon:SetSize(44, 44); icon:SetPoint("LEFT", 8, 0)
        pop.title = pop:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        pop.title:SetPoint("TOPLEFT", 62, -12)
        pop.what = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pop.what:SetPoint("TOPLEFT", 62, -34)
        pop:SetScript("OnUpdate", function(self, dt)
            self.age = self.age + dt
            if self.age >= STAY + FADE then self:Hide(); Next(); return end
            self:SetAlpha(self.age < 0.4 and self.age / 0.4 or (self.age > STAY and (STAY + FADE - self.age) / FADE or 1))
        end)
    end
    pop.title:SetText("Dog tag: " .. tag[2])
    pop.what:SetText(tag[3])
    pop.age = 0
    pop:SetAlpha(0)
    pop:Show()
    if PlaySoundFile then pcall(PlaySoundFile, WOOF, "Master") end
end

local function Check(stat)
    local c = B.TagData()
    local have = c.stats[stat] or 0
    for _, t in ipairs(B.TAGS) do
        if t[4] == stat and have >= t[5] and not c.got[t[1]] then
            c.got[t[1]] = time and time() or 1
            c.last = t[1]
            B.Print("dog tag earned: " .. t[2] .. " (" .. t[3]:lower() .. ")")
            if B.TagPopupOn() then
                queue[#queue + 1] = t
                if not (pop and pop:IsShown()) then Next() end
            end
        end
    end
end

function B.TagAdd(stat, n)
    local c = B.TagData()
    c.stats[stat] = (c.stats[stat] or 0) + (n or 1)
    Check(stat)
end

-- a number that is what it is now (level, gold): the highest seen counts
function B.TagHigh(stat, value)
    local c = B.TagData()
    if type(value) ~= "number" or Secret(value) then return end
    if value > (c.stats[stat] or 0) then c.stats[stat] = value end
    Check(stat)
end

-- the line on the level-up card: { label, value, picture }
function B.TagRow()
    local c = B.TagData()
    local have, all = B.TagCount()
    local value = have .. " of " .. all
    for _, t in ipairs(B.TAGS) do if t[1] == c.last then value = value .. ", " .. t[2] end end
    return { "Dog tags", value, ART }
end

--------------------------------------------------------------------------------
-- The list
--------------------------------------------------------------------------------
local win

local function Build()
    win = CreateFrame("Frame", "BoxerUITags", UIParent)
    local per = math.ceil(#B.TAGS / 2)
    win:SetSize(560, 56 + per * 36)
    win:SetPoint("CENTER")
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    win:EnableMouse(true); win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Panel(win)
    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    win.title:SetPoint("TOPLEFT", 14, -14)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    win.rows = {}
    for i, t in ipairs(B.TAGS) do
        local col, row = math.floor((i - 1) / per), (i - 1) % per
        local x, y = 14 + col * 272, -44 - row * 36
        local icon = win:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(ART); icon:SetSize(30, 30); icon:SetPoint("TOPLEFT", x, y)
        local name = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        name:SetPoint("TOPLEFT", x + 36, y - 2)
        local what = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        what:SetPoint("TOPLEFT", x + 36, y - 17)
        win.rows[i] = { icon, name, what }
    end
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUITags") end
    win:Hide()
end

local function Fill()
    local c = B.TagData()
    local have, all = B.TagCount()
    win.title:SetText("Dog tags: " .. have .. " of " .. all)
    for i, t in ipairs(B.TAGS) do
        local icon, name, what = win.rows[i][1], win.rows[i][2], win.rows[i][3]
        local got = c.got[t[1]] ~= nil
        local at = math.min(c.stats[t[4]] or 0, t[5])
        icon:SetDesaturated(not got); icon:SetAlpha(got and 1 or 0.35)
        name:SetText(t[2])
        if got then name:SetTextColor(1, 0.82, 0.25) else name:SetTextColor(0.6, 0.65, 0.72) end
        what:SetText(t[3] .. ((not got and t[5] > 1 and t[4] ~= "level") and ("  " .. math.floor(at) .. "/" .. t[5]) or ""))
    end
end

function B.ShowTags()
    if not win then Build() end
    if win:IsShown() then win:Hide(); return end
    Fill()
    win:Show()
end

function B.TagCommand(arg)
    if arg == "on" or arg == "off" then
        B.DB().tagPopup = arg == "on"
        B.Print("dog tag popups " .. arg)
    else
        B.ShowTags()
    end
end

function B.SetTagPopup(on) B.DB().tagPopup = on and true or false end

--------------------------------------------------------------------------------
-- Counting
--------------------------------------------------------------------------------
local fallFrom, lastFall, fallFor = nil, 0, 0
local breathEnds, onTaxi, wasAway

function B.TagWatchFall(now)
    if IsFalling and IsFalling() then
        fallFrom = fallFrom or now
        lastFall, fallFor = now, now - fallFrom
    else
        fallFrom = nil
    end
end

local function Died()
    local now = GetTime()
    B.TagAdd("deaths")
    -- a fall long enough to kill, that ended just now
    if now - lastFall < 1 and fallFor > 1.2 then B.TagAdd("falls")
    elseif breathEnds and now >= breathEnds then B.TagAdd("drowned") end
    breathEnds, fallFor = nil, 0
end

local function Now()
    B.TagHigh("level", UnitLevel and UnitLevel("player"))
    local money = GetMoney and GetMoney()
    if type(money) == "number" and not Secret(money) then B.TagHigh("gold", math.floor(money / 10000)) end
end

local function Zone()
    local z = GetRealZoneText and GetRealZoneText()
    if type(z) ~= "string" or Secret(z) or z == "" then return end
    local c = B.TagData()
    if not c.zones[z] then c.zones[z] = true; B.TagAdd("zones") end
end

local ev = CreateFrame("Frame")
B.tagEvents = ev
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5)
    if event == "PLAYER_LOGIN" or event == "PLAYER_MONEY" or event == "PLAYER_LEVEL_UP" then
        Now()
        if event == "PLAYER_LEVEL_UP" then B.TagHigh("level", tonumber(a1)) end
        if event == "PLAYER_LOGIN" then Zone() end
    elseif event == "PLAYER_DEAD" then Died()
    elseif event == "QUEST_TURNED_IN" then B.TagAdd("quests")
    elseif event == "ZONE_CHANGED_NEW_AREA" then Zone()
    elseif event == "LOOT_OPENED" then
        if IsFishingLoot and IsFishingLoot() then B.TagAdd("fish") else B.TagAdd("loots") end
    elseif event == "ENCOUNTER_END" then
        local _, kind = (IsInInstance or function() end)()
        if a5 == 1 and kind == "party" then B.TagAdd("bosses") end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 == "player" and not Secret(a3) and a3 == 8690 then B.TagAdd("hearths") end
    elseif event == "PLAYER_FLAGS_CHANGED" then
        if a1 ~= "player" then return end
        local v = UnitIsAFK and UnitIsAFK("player")
        if Secret(v) then return end
        if v and not wasAway then B.TagAdd("afk") end
        wasAway = v and true or false
    elseif event == "MIRROR_TIMER_START" then
        -- breath: what is left (ms) and how fast it runs down
        if a1 == "BREATH" and type(a2) == "number" and type(a4) == "number" and not Secret(a2) and a4 < 0 then
            breathEnds = GetTime() + a2 / 1000 / -a4
        elseif a1 == "BREATH" then
            breathEnds = nil
        end
    elseif event == "MIRROR_TIMER_STOP" then
        if a1 == "BREATH" then breathEnds = nil end
    end
end)

function B.TagsStart()
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_MONEY", "PLAYER_LEVEL_UP", "PLAYER_DEAD", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA",
                         "LOOT_OPENED", "ENCOUNTER_END", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_FLAGS_CHANGED", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    if hooksecurefunc then
        if _G.JumpOrAscendStart then
            hooksecurefunc("JumpOrAscendStart", function()
                if not (IsFalling and IsFalling()) and not (IsSwimming and IsSwimming()) and not (IsFlying and IsFlying()) then B.TagAdd("jumps") end
            end)
        end
        local function Emote(token) if type(token) == "string" and token:upper() == "DANCE" then B.TagAdd("dances") end end
        if C_ChatInfo and C_ChatInfo.PerformEmote then hooksecurefunc(C_ChatInfo, "PerformEmote", Emote)
        elseif _G.DoEmote then hooksecurefunc("DoEmote", Emote) end
    end
    local acc = 0
    local watch = CreateFrame("Frame")
    watch:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        B.TagWatchFall(GetTime())
        local taxi = UnitOnTaxi and UnitOnTaxi("player")
        if Secret(taxi) then return end
        if taxi and not onTaxi then B.TagAdd("flights") end
        onTaxi = taxi and true or false
    end)
    Now()
end
