BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The sleeping bag bar: while the boxer naps in a Cozy Sleeping Bag, three cups of Well-Rested fill up, one a minute.
-- It shows by itself and goes away when you have all three or get up. Own frames only: it reads your buffs and movement.
local ADDON, ns = ...
local B = ns.B

local ART = "Interface\\AddOns\\" .. ADDON .. "\\media\\sleeping"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BUFF, CUPS, EACH, LASTS = 429959, 3, 60, 7200       -- Well-Rested: a stack a minute, three, two hours
local WIDE, SEG = 190, 58

function B.SleepOn() return B.DB().sleepBar ~= false end

local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

-- what my buffs say: the Well-Rested stacks, when they run out, and whether the bag's own "resting" buff is on me
local function Look()
    local stacks, ends, lying = 0, nil, false
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return stacks, ends, lying end
    for i = 1, 40 do
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok or not a then break end
        local name, id = a.name, a.spellId
        if not Hidden(name) and not Hidden(id) and name then
            if id == BUFF or name == "Well-Rested" or name == "Well Rested" then
                stacks = math.max(1, a.applications or 1)
                ends = not Hidden(a.expirationTime) and a.expirationTime or nil
            else
                local low = name:lower()
                if low == "resting" or low:find("sleeping bag", 1, true) then lying = true end
            end
        end
    end
    return stacks, ends, lying
end

-- the story of this nap: seen = the last look, since = when the cup now filling began, gained = the last cup poured
local nap = { seen = nil, since = nil, gained = nil, done = nil, over = false }

local function Moving() local s = GetUnitSpeed and GetUnitSpeed("player") return type(s) == "number" and not Hidden(s) and s > 0 end

local function Wake() nap.since, nap.gained, nap.done, nap.over = nil, nil, nil, false end

-- returns nil (nothing to show), or cups already in, how full the next one is (0-1), and whether that is the lot
function B.SleepState(now)
    local stacks, ends, lying = Look()
    local was = nap.seen
    local poured = was and (stacks > was.stacks or (ends and was.ends and ends > was.ends + 5)) and true or false
    nap.seen = { stacks = stacks, ends = ends }

    if Moving() then
        Wake()
        if not lying then return nil end
    end
    if poured and (not ends or ends - now > LASTS - EACH - 15) then nap.gained, nap.since = now, now end      -- a new cup has nearly two hours
    -- without the bag's buff, a fresh cup is the only sign that I am in it
    local active = lying or (nap.gained ~= nil and now - nap.gained < EACH + 10)
    if not active then
        nap.since, nap.done, nap.over = nil, nil, false
        return nil
    end
    nap.since = nap.since or now

    local fresh = ends and ends - now > LASTS - EACH - 15
    if stacks >= CUPS and fresh then
        nap.done = nap.done or now
        if now - nap.done > 8 then nap.over = true end
        if nap.over then return nil end
        return CUPS, 0, true
    end
    nap.done, nap.over = nil, false
    local part = math.min(0.99, math.max(0, (now - nap.since) / EACH))
    local have = math.min(stacks, CUPS)
    if have == CUPS then have = CUPS - 1 end          -- three old cups: one more minute tops them all up
    return have, part, false
end

local win
local function Build()
    win = CreateFrame("Frame", "BoxerUISleepBar", UIParent, "BackdropTemplate")
    win:SetSize(WIDE + 62, 56)
    win:SetFrameStrata("MEDIUM")
    win:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    win:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], 0.95)
    win:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        B.DB().sleepPoint = { p, rp, x, y }
    end)
    local pt = B.DB().sleepPoint
    if pt then win:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else win:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end

    win.dog = win:CreateTexture(nil, "ARTWORK")
    win.dog:SetTexture(ART)
    win.dog:SetPoint("CENTER", win, "LEFT", 32, 0)
    win.text = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    win.text:SetPoint("TOPLEFT", 62, -10)
    win.cups = {}
    for i = 1, CUPS do
        local back = win:CreateTexture(nil, "BORDER")
        back:SetColorTexture(0.12, 0.16, 0.22, 1)
        back:SetSize(SEG, 14); back:SetPoint("BOTTOMLEFT", 62 + (i - 1) * (SEG + 4), 10)
        local fill = win:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", back, "TOPLEFT"); fill:SetPoint("BOTTOMLEFT", back, "BOTTOMLEFT")
        win.cups[i] = fill
    end
    win.z = {}
    for i = 1, 3 do
        local z = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        z:SetText("z")
        win.z[i] = z
    end
    win:Hide()
end

-- the picture, many times a second: the dog breathes, the z's drift up, the cup being poured glows
local function Paint(now, have, part, done)
    local c = BoxerUIAccent
    local breath = math.sin(now * (done and 6 or 2))
    win.dog:SetSize(48 + breath * 2, 48 + breath * 3)
    for i, z in ipairs(win.z) do
        local t = (now * 0.45 + i / 3) % 1
        z:ClearAllPoints()
        z:SetPoint("CENTER", win, "TOPLEFT", 40 + t * 16 + math.sin(t * 6) * 3, -14 + t * 30)
        z:SetAlpha(done and 0 or (1 - t))
    end
    for i, fill in ipairs(win.cups) do
        local w, a = 0, 1
        if i <= have then w = SEG
        elseif i == have + 1 and not done then w, a = SEG * part, 0.6 + 0.3 * math.sin(now * 5) end
        fill:SetShown(w >= 1)
        fill:SetWidth(math.max(1, w))
        if done then fill:SetColorTexture(1, 0.82, 0.3, 1) else fill:SetColorTexture(c[1], c[2], c[3], a) end
    end
    if done then
        win.text:SetText("Woof! All three cups. Up you get.")
    else
        win.text:SetText(string.format("Napping: cup %d of %d in %ds", have + 1, CUPS, math.max(1, math.ceil(EACH * (1 - part)))))
    end
end

local acc, state = 0, {}
function B.SleepTick(dt, now)
    if not B.SleepOn() or (InCombatLockdown and InCombatLockdown()) then
        if win then win:Hide() end
        return
    end
    acc = acc + (dt or 0)
    if acc >= 0.25 or not state.looked then
        acc, state.looked = 0, true
        state.have, state.part, state.done = B.SleepState(now)
    end
    if not state.have then
        if win then win:Hide() end
        return
    end
    if not win then Build() end
    -- between looks the cup keeps filling smoothly
    local part = state.done and 0 or (nap.since and math.min(0.99, (now - nap.since) / EACH) or state.part)
    Paint(now, state.have, part, state.done)
    win:Show()
end

function B.SetSleepBar(on)
    B.DB().sleepBar = on and true or false
    if not on and win then win:Hide() end
    B.Print(on and "sleeping bag bar on: it shows while you nap" or "sleeping bag bar off")
    if B.Refresh then B.Refresh() end
end

local ticker = CreateFrame("Frame")
ticker:SetScript("OnUpdate", function(_, dt)
    if B.db or BoxerUIDB then B.SleepTick(dt, GetTime()) end
end)
