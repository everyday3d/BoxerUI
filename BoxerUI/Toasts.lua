-- Two moments dressed up. A quest handed in: a parchment scroll with what it paid, stamped with a paw in red wax.
-- A rare creature seen (on a nameplate, my target or under the mouse): a wanted poster with the beast on it; click it to
-- set a waypoint where I saw it. Both are our own frames; nothing of the game's is changed.
-- /boxer stamp and /boxer wanted show them; add "off" or "on" to switch either.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\toast_"
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

function B.QuestStampOn() return B.DB().questStamp ~= false end
function B.WantedOn() return B.DB().wanted ~= false end

-- the game's own storybook lettering, the face its quest titles are written in
local STORY = "Fonts\\MORPHEUS.TTF"

local function Ink(f, font, size, point, x, y, width, face)
    local s = f:CreateFontString(nil, "OVERLAY", font)
    s:SetPoint(point, f, "TOPLEFT", x, y)
    if width then s:SetWidth(width); s:SetWordWrap(false) end
    if size and s.SetFont and STANDARD_TEXT_FONT then s:SetFont(face or STANDARD_TEXT_FONT, size, "") end
    s:SetTextColor(0.13, 0.06, 0)
    s:SetShadowColor(0, 0, 0, 0)             -- a shadow only blurred dark ink on light paper
    return s
end

--------------------------------------------------------------------------------
-- Quest complete
--------------------------------------------------------------------------------
local title, reward               -- noted while the hand-in window is open, and as the reward is taken
local scroll

local function BuildScroll()
    local f = CreateFrame("Frame", "BoxerUIQuestStamp", UIParent)
    f:SetSize(420, 240)
    f:SetPoint("TOP", 0, -110)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true)
    f:SetScript("OnMouseUp", function(self) self:Hide() end)
    local art = f:CreateTexture(nil, "BACKGROUND")
    art:SetTexture(MEDIA .. "scroll"); art:SetTexCoord(0, 1, 110 / 512, 402 / 512); art:SetAllPoints()
    f.head = Ink(f, "GameFontNormalHuge", 34, "TOP", 210, -44, nil, STORY)
    f.head:SetText("Quest Complete")
    f.name = Ink(f, "GameFontNormal", 21, "TOP", 210, -81, 310, STORY)
    f.rows = {}
    for i = 1, 3 do
        local y = -108 - (i - 1) * 24
        f.rows[i] = { label = Ink(f, "GameFontNormal", 17, "TOPLEFT", 62, y), value = Ink(f, "GameFontNormal", 17, "TOPRIGHT", 290, y) }
    end
    f.seal = f:CreateTexture(nil, "OVERLAY")
    f.seal:SetTexture(MEDIA .. "seal")
    f.seal:SetPoint("CENTER", f, "TOPLEFT", 348, -162)
    f:SetScript("OnUpdate", function(self, elapsed) B.StampTick(self, elapsed) end)
    f:Hide()
    return f
end

-- the seal comes down, the scroll waits, then fades
function B.StampTick(f, elapsed)
    f.age = (f.age or 0) + elapsed
    local t = f.age
    local down = math.min(1, math.max(0, (t - 0.35) / 0.25))
    f.seal:SetAlpha(down)
    local size = 92 * (2.4 - 1.4 * down)
    f.seal:SetSize(size, size)
    if f.IsMouseOver and f:IsMouseOver() then f.age = math.min(f.age, 4) end
    f:SetAlpha(t < 6 and math.min(1, t / 0.25) or math.max(0, 1 - (t - 6)))
    if t >= 7 then f:Hide() end
end

-- q: { title, xp, money, link }
function B.QuestStamp(q)
    scroll = scroll or BuildScroll()
    scroll.name:SetText(q.title or "")
    local rows = {}
    if q.xp and q.xp > 0 then rows[#rows + 1] = { "Experience", ("+%d"):format(q.xp) } end
    if q.money and q.money > 0 then
        rows[#rows + 1] = { "Coin", B.Coins and B.Coins(q.money) or (math.floor(q.money / 10000) .. "g") }
    end
    if q.link then
        local item = q.link:match("%[(.-)%]") or q.link
        local up
        if B.MyUpgrade then
            local ok, u = pcall(B.MyUpgrade, q.link)
            up = ok and u and not u.later
        end
        rows[#rows + 1] = { item, up and "|cff17691cUpgrade|r" or "" }
    end
    for i, row in ipairs(scroll.rows) do
        row.label:SetText(rows[i] and rows[i][1] or "")
        row.value:SetText(rows[i] and rows[i][2] or "")
    end
    scroll.age = 0
    scroll:Show()
    B.StampTick(scroll, 0)
end

-- the item I took (or the one handed to me)
local function NoteReward(choice)
    reward = nil
    if not GetQuestItemLink then return end
    local n = GetNumQuestChoices and GetNumQuestChoices() or 0
    if n > 0 and choice and choice > 0 then reward = Readable(GetQuestItemLink("choice", choice))
    elseif GetNumQuestRewards and GetNumQuestRewards() > 0 then reward = Readable(GetQuestItemLink("reward", 1)) end
end

--------------------------------------------------------------------------------
-- Wanted: a rare seen
--------------------------------------------------------------------------------
local poster
local seen = {}                   -- name -> when I was last told

local function BuildPoster()
    local f = CreateFrame("Button", "BoxerUIWanted", UIParent)
    f:SetSize(300, 380)
    f:SetScale(0.8)
    f:SetPoint("RIGHT", -280, 60)
    f:SetFrameStrata("HIGH")
    f:SetMovable(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetScript("OnClick", function(self, button)
        local at = self.at
        if button == "LeftButton" and at and at.map and B.MapWaypoint then B.MapWaypoint(at.map, at.x, at.y, at.name) end
        self:Hide()
    end)
    local art = f:CreateTexture(nil, "BACKGROUND")
    art:SetTexture(MEDIA .. "poster"); art:SetTexCoord(54 / 512, 458 / 512, 0, 1); art:SetAllPoints()
    f.head = Ink(f, "GameFontNormalHuge", 40, "TOP", 150, -22, nil, STORY)
    f.head:SetText("WANTED")
    f.sub = Ink(f, "GameFontNormalSmall", 14, "TOP", 150, -60)
    f.sub:SetText("A rare beast has been spotted")
    f.model = CreateFrame("PlayerModel", nil, f)
    f.model:SetPoint("TOPLEFT", 56, -93); f.model:SetSize(188, 146)
    f.name = Ink(f, "GameFontNormalLarge", 24, "TOP", 150, -252, 250, STORY)
    f.kind = Ink(f, "GameFontNormal", 15, "TOP", 150, -280, 250)
    f.where = Ink(f, "GameFontNormal", 15, "TOP", 150, -301, 250)
    f.hint = Ink(f, "GameFontNormalSmall", 12, "TOP", 150, -325, 250)
    f.hint:SetText("Click for a waypoint. Right-click to close.")
    f:SetScript("OnUpdate", function(self, elapsed)
        self.age = (self.age or 0) + elapsed
        if self.IsMouseOver and self:IsMouseOver() then self.age = math.min(self.age, 5) end
        if self.age > 20 then self:Hide() end
    end)
    f:Hide()
    return f
end

-- the battlegrounds' countdown "go"
local function Go()
    if PlaySound and SOUNDKIT and SOUNDKIT.UI_BATTLEGROUND_COUNTDOWN_FINISHED then
        pcall(PlaySound, SOUNDKIT.UI_BATTLEGROUND_COUNTDOWN_FINISHED, "Master")
    end
end

-- the unit, if it is a live rare I can fight: its name, level and whether it is elite
function B.RareOf(unit)
    if not (UnitExists and UnitExists(unit)) then return end
    local kind = Readable(UnitClassification(unit))
    if kind ~= "rare" and kind ~= "rareelite" then return end
    if UnitIsDead and UnitIsDead(unit) then return end
    if UnitCanAttack and not UnitCanAttack("player", unit) then return end
    local name = Readable(UnitName(unit))
    if not name then return end
    return name, Readable(UnitLevel(unit)), kind == "rareelite"
end

function B.Wanted(unit, now)
    local name, level, elite = B.RareOf(unit)
    if not name or (seen[name] and now - seen[name] < 600) then return false end
    seen[name] = now
    poster = poster or BuildPoster()
    local zone = Readable(GetRealZoneText and GetRealZoneText()) or ""
    local sub = Readable(GetSubZoneText and GetSubZoneText())
    poster.name:SetText(name)
    poster.kind:SetText((level and level > 0 and ("Level " .. level) or "Level ??") .. (elite and " rare elite" or " rare") .. "  -  " .. zone)
    poster.where:SetText(sub and sub ~= "" and ("Seen near " .. sub) or "")
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    poster.at = nil
    if pos then
        local x, y = pos:GetXY()
        poster.at = { map = map, x = x, y = y, name = name }
    end
    if poster.model.SetUnit then
        poster.model:ClearModel()
        poster.model:SetUnit(unit)
    end
    poster.age = 0
    poster:Show()
    Go()
    return true
end

--------------------------------------------------------------------------------
-- Commands
--------------------------------------------------------------------------------
function B.StampCommand(rest)
    local a = (rest or ""):lower()
    if a:find("off") then B.DB().questStamp = false; B.Print("quest stamp: off")
    elseif a:find("on") then B.DB().questStamp = true; B.Print("quest stamp: on")
    else B.QuestStamp({ title = "A Good Boy's Errand", xp = 1350, money = 34000 }) end
end

function B.WantedCommand(rest)
    local a = (rest or ""):lower()
    if a:find("off") then B.DB().wanted = false; B.Print("wanted posters: off")
    elseif a:find("on") then B.DB().wanted = true; B.Print("wanted posters: on")
    else
        poster = poster or BuildPoster()
        poster.at = nil
        poster.name:SetText("Old Grizzlefang"); poster.kind:SetText("Level 18 rare  -  Westfall"); poster.where:SetText("Seen near Sentinel Hill")
        if poster.model.SetUnit then poster.model:ClearModel(); poster.model:SetUnit(UnitExists("target") and "target" or "player") end
        poster.age = 0
        poster:Show()
        Go()
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "QUEST_COMPLETE", "QUEST_TURNED_IN", "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }) do
    ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(_, event, a, b, c)
    if event == "PLAYER_LOGIN" then
        if hooksecurefunc and GetQuestReward then hooksecurefunc("GetQuestReward", function(choice) pcall(NoteReward, choice) end) end
    elseif event == "QUEST_COMPLETE" then
        title, reward = Readable(GetTitleText and GetTitleText()), nil
    elseif event == "QUEST_TURNED_IN" then
        if B.QuestStampOn() then
            local name = C_QuestLog and C_QuestLog.GetTitleForQuestID and Readable(C_QuestLog.GetTitleForQuestID(a))
            pcall(B.QuestStamp, { title = name or title, xp = Readable(b), money = Readable(c), link = reward })
        end
        title, reward = nil, nil
    elseif B.WantedOn() then
        local unit = event == "NAME_PLATE_UNIT_ADDED" and a or event == "PLAYER_TARGET_CHANGED" and "target" or "mouseover"
        pcall(B.Wanted, unit, GetTime())
    end
end)
