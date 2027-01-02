-- Campfire mode: stop and stand a moment somewhere restful and the screen edges warm, a small fire burns in the corner
-- and a card tells what happened since the last rest. Move, or get into a fight, and it goes. /boxer campfire.
-- Our own frames only; the pictures are painted by tools\make_campfire_art.py.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\fire_"
local SETTLE, AGAIN = 6, 600          -- seconds still before it comes; seconds before it comes by itself again

function B.CampfireOn() return B.DB().campfire ~= false end
function B.SetCampfire(on) B.DB().campfire = on and true or false; if not on and B.CampfireHide then B.CampfireHide() end end

local function Now() return time and time() or 0 end

-- the count since the last rest, kept in this character's journal
function B.RestTally()
    local book = B.JournalBook()
    book.rest = book.rest or { since = Now(), level = 0, quests = 0, death = 0, zone = 0 }
    return book.rest
end

local function Long(seconds)
    local m = math.floor(seconds / 60)
    if m < 60 then return m .. "m" end
    if m < 60 * 24 then return math.floor(m / 60) .. "h " .. (m % 60) .. "m" end
    return math.floor(m / 1440) .. "d"
end

local card, edges, shownAt
local asked = false

local function Build()
    edges = CreateFrame("Frame", nil, UIParent)
    edges.tile = true
    edges:SetAllPoints(); edges:SetFrameStrata("BACKGROUND")
    local glow = edges:CreateTexture(nil, "BACKGROUND")
    glow:SetAllPoints(); glow:SetTexture(MEDIA .. "edge")

    card = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    card.tile = true
    card:SetSize(420, 150)
    card:SetPoint("BOTTOM", 0, 210)
    card:SetFrameStrata("MEDIUM")
    card:EnableMouse(true)
    if card.SetBackdrop then
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                           insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        card:SetBackdropColor(0.07, 0.05, 0.06, 0.92)
        card:SetBackdropBorderColor(0.91, 0.67, 0.35, 1)
        if EverydayRound then EverydayRound(card, 16) end
    end
    local logs = card:CreateTexture(nil, "ARTWORK", nil, 1)
    logs:SetTexture(MEDIA .. "logs"); logs:SetSize(110, 55); logs:SetPoint("BOTTOMLEFT", -34, 112)
    local flames = card:CreateTexture(nil, "ARTWORK", nil, 2)
    flames:SetTexture(MEDIA .. "flames"); flames:SetSize(92, 92); flames:SetPoint("BOTTOM", logs, "CENTER", 0, -14)
    flames:SetBlendMode("ADD")
    card.flames = flames

    local function Words(font, y, colour)
        local s = card:CreateFontString(nil, "OVERLAY", font)
        s:SetPoint("TOP", 0, -y)
        s:SetTextColor(colour[1], colour[2], colour[3])
        return s
    end
    card.title = Words("GameFontNormalLarge", 12, { 1, 0.85, 0.63 })
    card.cells = {}
    for i = 1, 4 do
        local cell = {}
        local x = (i - 2.5) * 98
        cell.n = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        cell.n:SetPoint("TOP", x, -40); cell.n:SetTextColor(1, 0.96, 0.89)
        cell.what = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cell.what:SetPoint("TOP", x, -64); cell.what:SetTextColor(0.75, 0.67, 0.59)
        card.cells[i] = cell
    end
    card.with = Words("GameFontHighlightSmall", 86, { 0.91, 0.67, 0.35 })
    local open = CreateFrame("Button", nil, card)
    open.tile = true
    open:SetSize(160, 22); open:SetPoint("BOTTOM", 0, 10)
    local t = open:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("CENTER"); t:SetText("Open the journal")
    open:SetScript("OnClick", function() B.CampfireHide(); if B.Journal then B.Journal() end end)
    open:SetScript("OnEnter", function() t:SetTextColor(1, 1, 1) end)
    open:SetScript("OnLeave", function() t:SetTextColor(1, 0.82, 0) end)
    card.open = open
    local close = CreateFrame("Button", nil, card, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() B.CampfireHide() end)

    local age = 0
    card:SetScript("OnUpdate", function(_, gone)
        age = age + gone
        local n = math.floor(age * 14) % 16
        flames:SetTexCoord((n % 4) / 4, (n % 4 + 1) / 4, math.floor(n / 4) / 4, (math.floor(n / 4) + 1) / 4)
        local in_ = math.min(1, (age - (card.from or 0)) / 1.2)
        card:SetAlpha(in_); edges:SetAlpha(in_ * (0.85 + math.sin(age * 5) * 0.05 + math.sin(age * 13) * 0.03))
    end)
    card:SetScript("OnShow", function() card.from = age end)
    card:Hide(); edges:Hide()
end

-- who is sitting by it with me
local function Company()
    local names = {}
    for i = 1, 4 do
        local n = UnitName and UnitExists and UnitExists("party" .. i) and UnitName("party" .. i)
        if n and not (issecretvalue and issecretvalue(n)) then
            names[#names + 1] = n
            if B.JournalMoment then B.JournalMoment(n, "Sat by the fire with me.") end
        end
    end
    return #names > 0 and ("By the fire with you: " .. table.concat(names, ", ")) or "Rested XP is building. Sit a while."
end

function B.Campfire(byHand)
    if not card then Build() end
    local r = B.RestTally()
    local place = GetSubZoneText and GetSubZoneText()
    if not place or place == "" or (issecretvalue and issecretvalue(place)) then place = "By the fire" end
    card.title:SetText(place)
    local cells = { { r.level, r.level == 1 and "level" or "levels" }, { r.quests, r.quests == 1 and "quest" or "quests" },
                    { r.death, r.death == 1 and "death" or "deaths" }, { Long(Now() - r.since), "since you rested" } }
    for i, c in ipairs(cells) do card.cells[i].n:SetText(tostring(c[1])); card.cells[i].what:SetText(c[2]) end
    card.with:SetText(Company())
    asked = byHand and true or false
    shownAt = Now()
    card:Show(); edges:Show()
end

-- put away; a card that had been up a few seconds counts as read, and the tally starts again
function B.CampfireHide()
    if not (card and card:IsShown()) then return end
    card:Hide(); edges:Hide()
    if Now() - (shownAt or 0) >= 3 then B.JournalBook().rest = nil; B.RestTally() end
end

local still, last = 0, nil
function B.CampfireTick(gone)
    local resting = IsResting and IsResting()
    local moving = GetUnitSpeed and GetUnitSpeed("player")
    if issecretvalue and issecretvalue(moving) then moving = 0 end
    moving = (moving or 0) > 0
    local busy = moving or (InCombatLockdown and InCombatLockdown()) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
        or (UnitOnTaxi and UnitOnTaxi("player"))
    if card and card:IsShown() then
        if busy or (not asked and not resting) then B.CampfireHide() end
        return
    end
    if not (B.CampfireOn() and B.JournalOn()) then return end
    if busy or not resting then still = 0; return end
    still = still + gone
    if still >= SETTLE and (not last or Now() - last >= AGAIN) then
        last, still = Now(), 0
        B.Campfire()
    end
end

if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(0.5, function() pcall(B.CampfireTick, 0.5) end) end
