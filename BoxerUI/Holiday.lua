BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Holiday cards: the boxer says Merry Christmas on December 25 and Happy New Year on January 1. Each shows by itself once
-- that day (snow falls on one, fireworks go off on the other; remembered for the whole account), also if midnight arrives while you are playing, and never in a fight or on
-- top of the welcome tour. /boxer xmas and /boxer newyear show them again any time.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local teal = BoxerUIAccent

local DAYS = {
    ["12-25"] = { key = "christmas", title = "Merry Christmas!", colour = { 0.95, 0.36, 0.36 },
        text = "Good human! I got you the best present: me.\nHave a warm one, with good company and great loot." },
    ["01-01"] = { key = "newyear", title = "Happy New Year!", colour = { 0.96, 0.78, 0.38 },
        text = "I stayed up till midnight. Mostly.\nMay this year bring you belly rubs and purple drops." },
}

local card

-- falling snow over the Christmas card: soft dots that drift down and start again at the top
local W, H, FLAKES = 420, 480, 60

local function Place(f, x, y)
    f.x, f.y = x, y
    f:ClearAllPoints()
    f:SetPoint("CENTER", card.snow, "TOPLEFT", x + math.sin(y / 34 + f.sway) * 9, -y)
end

local function Fall(_, elapsed)
    for _, f in ipairs(card.flakes) do
        local y = f.y + f.speed * elapsed
        if y > H - 6 then Place(f, math.random(14, W - 14), 6) else Place(f, f.x, y) end
    end
end

local function Snow(on)
    if on and not card.snow then
        card.snow = CreateFrame("Frame", nil, card)          -- over the picture and words; takes no clicks
        card.snow:SetAllPoints(card)
        card.snow:SetFrameLevel(card:GetFrameLevel() + 5)
        card.flakes = {}
        for i = 1, FLAKES do
            local f = card.snow:CreateTexture(nil, "OVERLAY")
            f:SetTexture(MEDIA .. "flake")
            local size = math.random(4, 11)
            f:SetSize(size, size); f:SetAlpha(0.45 + size / 25)
            f.speed, f.sway = 14 + size * 4, math.random() * 6.28      -- the big ones are nearer, so quicker
            Place(f, math.random(14, W - 14), math.random(6, H - 6))
            card.flakes[i] = f
        end
        card.snow:SetScript("OnUpdate", Fall)
    end
    if card.snow then card.snow:SetShown(on) end
end

-- fireworks over the New Year card: each rocket is a ring of sparks that flies out, sags and fades, then goes off again
-- somewhere else
local ROCKETS, SPARKS, LIFE = 5, 18, 1.6
local COLOURS = { { 0.96, 0.78, 0.38 }, BoxerUIAccent, { 0.93, 0.52, 0.57 }, { 0.62, 0.50, 0.95 }, { 1, 1, 1 } }

local function Launch(r, wait)
    r.age = -wait                                        -- still waiting while this is below nought
    r.x, r.y = math.random(60, W - 60), math.random(50, 270)
    r.reach = math.random(55, 100)
    local c = COLOURS[math.random(#COLOURS)]
    for _, s in ipairs(r.sparks) do s:SetVertexColor(c[1], c[2], c[3]); s:SetAlpha(0) end
end

local function Burst(_, elapsed)
    for _, r in ipairs(card.rockets) do
        r.age = r.age + elapsed
        if r.age >= LIFE then
            Launch(r, math.random() * 0.8)
        elseif r.age >= 0 then
            local part = r.age / LIFE
            local out = r.reach * (1 - (1 - part) * (1 - part))          -- fast at first, then slowing
            for i, s in ipairs(r.sparks) do
                local turn = i / SPARKS * 6.2832
                local far = i % 2 == 0 and out or out * 0.6              -- an inner ring inside the outer one
                s:ClearAllPoints()
                s:SetPoint("CENTER", card.fire, "TOPLEFT", r.x + math.cos(turn) * far, -(r.y + math.sin(turn) * far + part * part * 34))
                s:SetAlpha(1 - part * part)
            end
        end
    end
end

local function Fireworks(on)
    if on and not card.fire then
        card.fire = CreateFrame("Frame", nil, card)          -- over the picture; takes no clicks
        card.fire:SetAllPoints(card)
        card.fire:SetFrameLevel(card:GetFrameLevel() + 5)
        card.rockets = {}
        for n = 1, ROCKETS do
            local r = { sparks = {} }
            for i = 1, SPARKS do
                local s = card.fire:CreateTexture(nil, "OVERLAY")
                s:SetTexture(MEDIA .. "flake"); s:SetBlendMode("ADD")
                s:SetSize(i % 2 == 0 and 9 or 7, i % 2 == 0 and 9 or 7)
                r.sparks[i] = s
            end
            card.rockets[n] = r
        end
        card.fire:SetScript("OnUpdate", Burst)
    end
    if card.fire then
        card.fire:SetShown(on)
        if on then for n, r in ipairs(card.rockets) do Launch(r, (n - 1) * 0.35) end end
    end
end

local function Show(day)
    if not card then
        card = CreateFrame("Frame", "BoxerUIHoliday", UIParent, "BackdropTemplate")
        card:SetSize(W, H)
        card:SetPoint("CENTER", 0, 40)
        card:SetFrameStrata("FULLSCREEN_DIALOG"); card:SetToplevel(true)
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        card:SetBackdropColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.11 * BoxerUITint[3], 0.98); card:SetBackdropBorderColor(teal[1], teal[2], teal[3], 0.7)
        card:EnableMouse(true); card:SetMovable(true); card:RegisterForDrag("LeftButton")
        card:SetScript("OnDragStart", function(self) self:StartMoving() end)
        card:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if UISpecialFrames then     -- Escape closes it
            local sc = securecallfunction or function(fn, ...) return fn(...) end
            sc(table.insert, UISpecialFrames, "BoxerUIHoliday")
        end

        card.art = card:CreateTexture(nil, "ARTWORK")
        card.art:SetSize(280, 280); card.art:SetPoint("TOP", 0, -18)
        card.title = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        card.title:SetPoint("TOP", card.art, "BOTTOM", 0, -12)
        card.body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        card.body:SetPoint("TOP", card.title, "BOTTOM", 0, -12); card.body:SetWidth(380); card.body:SetSpacing(3)

        local done = CreateFrame("Button", nil, card)
        done:SetSize(140, 30); done:SetPoint("BOTTOM", 0, 18)
        done.back = done:CreateTexture(nil, "BACKGROUND"); done.back:SetAllPoints(); if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(done.back) end done.back:SetColorTexture(0.96, 0.78, 0.38, 1)
        done.text = done:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        done.text:SetPoint("CENTER"); done.text:SetText("Good boy"); done.text:SetTextColor(0.1, 0.07, 0.02)
        done:SetScript("OnClick", function() card:Hide() end)
    end
    card.art:SetTexture(MEDIA .. day.key)
    card.title:SetText(day.title); card.title:SetTextColor(day.colour[1], day.colour[2], day.colour[3])
    card.body:SetText(day.text)
    card:Show()
    Snow(day.key == "christmas")
    Fireworks(day.key == "newyear")
    if PlaySoundFile then pcall(PlaySoundFile, MEDIA .. "woof.ogg", "SFX") end
end

-- a preview by name; it does not use up the day's showing
function B.Holiday(key)
    for _, day in pairs(DAYS) do
        if day.key == key then Show(day) return true end
    end
    return false
end

-- shows today's card if today has one and it has not been shown this year
function B.HolidayCheck()
    local day = DAYS[date("%m-%d")]
    if not day then return false end
    if (InCombatLockdown and InCombatLockdown()) or B.touring then return false end      -- asked again in a moment
    local d = B.DB()
    d.holiday = d.holiday or {}
    local year = date("%Y")
    if d.holiday[day.key] == year then return false end
    d.holiday[day.key] = year
    Show(day)
    return true
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if not C_Timer then return end
    C_Timer.After(9, B.HolidayCheck)                -- after the What's new window has had its turn
    C_Timer.NewTicker(30, B.HolidayCheck)           -- midnight while playing, or a fight that was in the way
end)
