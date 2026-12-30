BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's Threat tab: it sits with the tabs on the bottom right window and shows my group's threat on what I am fighting.
-- It is BoxerUI's own and works with or without the damage meter.
--   /boxer threat          show or hide it
--   /boxer threat sound    the warning sound on or off
--   /boxer threat debug    what the game tells addons about threat just now
-- The game may hide the numbers from addons in a fight. A bar can still be handed a hidden number and draw it, so the bars work
-- either way; only sorting and the warnings need numbers that can be read.
local ADDON, ns = ...
local B = ns.B

local ROWH = 16
local view, tab, started
local open, pulling = false, false
local scroll = 0        -- how many are wheeled past at the top of the list

local function Hidden(v) return issecretvalue and issecretvalue(v) or false end

local function Ask(fn, ...)
    if not fn then return nil end
    local ok, a = pcall(fn, ...)
    if not ok or Hidden(a) then return nil end
    return a
end

-- the mob the numbers are about: my target, or (as a healer) what my friendly target is fighting
function B.ThreatMob()
    for _, unit in ipairs({ "target", "targettarget" }) do
        if Ask(UnitExists, unit) and Ask(UnitCanAttack, "player", unit) then return unit end
    end
end

local function Units()
    local list = {}
    local function Add(u) if Ask(UnitExists, u) then list[#list + 1] = u end end
    if Ask(IsInRaid) then
        for i = 1, 40 do Add("raid" .. i); Add("raidpet" .. i) end
    else
        Add("player"); Add("pet")
        for i = 1, 4 do Add("party" .. i); Add("partypet" .. i) end
    end
    return list
end

-- one row per group member on the mob's list; highest first when every number can be read
function B.ThreatRows(mob)
    local rows, readable = {}, true
    if not (mob and UnitDetailedThreatSituation) then return rows, readable end
    for _, unit in ipairs(Units()) do
        local ok, tanking, status, pct = pcall(UnitDetailedThreatSituation, unit, mob)
        if ok and (Hidden(pct) or pct ~= nil) then
            local r = { unit = unit, pct = pct, me = Ask(UnitIsUnit, unit, "player") == true }
            if not Hidden(tanking) then r.tanking = tanking == true or tanking == 1 end
            if Hidden(pct) then readable = false end
            rows[#rows + 1] = r
        end
    end
    if readable then
        table.sort(rows, function(a, b)
            if (a.tanking == true) ~= (b.tanking == true) then return a.tanking == true end
            return a.pct > b.pct
        end)
    end
    return rows, readable
end

-- what to tell me: "aggro", "close" or nothing (nothing on my own, where the mob has nobody else to hit)
function B.ThreatWarning(rows)
    local mine
    for _, r in ipairs(rows) do if r.me then mine = r end end
    if not mine or not Ask(IsInGroup) or Ask(UnitGroupRolesAssigned, "player") == "TANK" then return nil end
    if mine.tanking then return "aggro" end
    if not Hidden(mine.pct) and mine.pct >= 90 then return "close" end
end

local function Row(i)
    local r = view.rows[i]
    if r then return r end
    r = CreateFrame("StatusBar", nil, view)
    r:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    r:SetHeight(ROWH)
    r:SetPoint("TOPLEFT", view, "TOPLEFT", 8, -24 - (i - 1) * (ROWH + 1))
    r:SetPoint("RIGHT", view, "RIGHT", -8, 0)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(0.2, 0.2, 0.22, 0.8)
    r.val = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.val:SetPoint("RIGHT", -4, 0)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", 4, 0); r.name:SetPoint("RIGHT", r.val, "LEFT", -4, 0)
    r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    view.rows[i] = r
    return r
end

local function Draw()
    local mob = B.ThreatMob()
    local rows = B.ThreatRows(mob)
    local height = view.GetHeight and tonumber(view:GetHeight()) or 130
    local fit = math.max(1, math.floor((height - 30) / (ROWH + 1)))
    scroll = math.max(0, math.min(scroll, #rows - fit))
    local order = {}
    for i = 1, math.min(fit, #rows) do order[i] = scroll + i end
    -- wherever I have wheeled to, my own line stays in sight: at the end I would be past
    for i, r in ipairs(rows) do
        if r.me and i > scroll + #order then order[#order] = i
        elseif r.me and i <= scroll then order[1] = i end
    end
    view.count:SetText(#rows > fit and string.format("%d-%d of %d, scroll", scroll + 1, scroll + #order, #rows) or "")
    for i, place in ipairs(order) do
        local data, bar = rows[place], Row(i)
        pcall(function()
            bar:SetMinMaxValues(0, 100)
            bar:SetValue(data.pct)
            bar.name:SetFormattedText("%d. %s", place, (UnitName(data.unit)))
            bar.val:SetFormattedText("%.0f%%", data.pct)
        end)
        local _, class = UnitClass(data.unit)
        local c = class and not Hidden(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then bar:SetStatusBarColor(c.r, c.g, c.b, 0.9) else bar:SetStatusBarColor(0.35, 0.55, 0.9, 0.9) end
        bar:Show()
    end
    for i = #order + 1, #view.rows do view.rows[i]:Hide() end

    local warning = B.ThreatWarning(rows)
    if warning == "aggro" then view.head:SetText("|cffff4444WOOF! YOU HAVE AGGRO!|r")
    elseif warning == "close" then view.head:SetText("|cffffd100Easy... you're about to pull it.|r")
    else
        local name = mob and UnitName(mob)
        if mob then pcall(view.head.SetFormattedText, view.head, "Threat (beta): %s", name) else view.head:SetText("Threat (beta)") end
    end
    if not mob then view.empty:SetText("Target something to sniff out its threat.")
    elseif #rows == 0 then view.empty:SetText("Nobody on its list yet.")
    else view.empty:SetText("") end

    if warning and not pulling and B.DB().threatSound ~= false and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
    pulling = warning ~= nil
end

-- the meter's own Damage and Healing tabs, when the meter is there
local function Strip() return _G.Deepster_MeterButtons end

local function TintSet(set, r, g, b, a) if set then for _, x in ipairs(set) do x:SetVertexColor(r, g, b, a or 1) end end end

-- the same rounded plate the meter's tabs wear
local ROUND = "Interface\\AddOns\\" .. ADDON .. "\\media\\gabby\\chat_round"
local function Pill(b, inset, layer)
    local set, r = {}, 12 - inset
    local function Piece(l, rt)
        local x = b:CreateTexture(nil, "BACKGROUND", nil, layer)
        x:SetTexture(ROUND); x:SetTexCoord(l, rt, 0, 1); set[#set + 1] = x
        return x
    end
    local left, mid, right = Piece(0, 0.5), Piece(0.5, 0.5), Piece(0.5, 1)
    left:SetPoint("TOPLEFT", inset, -inset); left:SetPoint("BOTTOMLEFT", inset, inset); left:SetWidth(r)
    right:SetPoint("TOPRIGHT", -inset, -inset); right:SetPoint("BOTTOMRIGHT", -inset, inset); right:SetWidth(r)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT"); mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    return set
end

local function PaintTab()
    if not tab then return end
    if open then TintSet(tab.rim, 0.35, 0.96, 0.86); TintSet(tab.fill, 0.07, 0.34, 0.33)
    else TintSet(tab.rim, 0.13, 0.42, 0.40); TintSet(tab.fill, 0.05, 0.10, 0.13, 0.9) end
    -- while I am showing, the list tabs beside me are not: the meter repaints them, so put them out again
    local s = open and Strip()
    for _, b in ipairs(s and s.tabs or {}) do
        local key = b.spec and b.spec.key
        if key and key ~= "reset" then TintSet(b.rim, 0.13, 0.42, 0.40); TintSet(b.fill, 0.05, 0.10, 0.13, 0.9) end
    end
end

local function BuildView(panel)
    view = CreateFrame("Frame", "BoxerUIThreat", panel)
    view:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -10)
    view:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -10, 10)
    view:SetFrameStrata("MEDIUM")
    view:SetFrameLevel(50)
    view:EnableMouse(true)
    local bg = view:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    bg:SetColorTexture(0.03 * BoxerUITint[1], 0.06 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.98)
    view.head = view:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    view.head:SetPoint("TOPLEFT", 10, -6)
    view.empty = view:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    view.empty:SetPoint("CENTER")
    view.count = view:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    view.count:SetPoint("TOPRIGHT", -10, -8)
    view.rows = {}
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, delta)
        scroll = math.max(0, scroll - (delta > 0 and 3 or -3))
        Draw()
    end)
    view:Hide()
    local acc = 0
    view:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.2 then return end
        acc = 0
        Draw()
        PaintTab()
    end)
end

function B.ThreatShow(on)
    local panel = _G.BoxerUIRightPanel
    if not panel then return end
    if not view then BuildView(panel) end
    open = on and true or false
    B.DB().threatOpen = open
    scroll = 0
    view:SetShown(open)
    if open then Draw() end
    PaintTab()
end

function B.ThreatShown() return open end

-- the tab goes in after Healing; the others move along, and the row shrinks if the window is too narrow for it
local joined
local function Join(strip)
    local after
    for i, b in ipairs(strip.tabs) do if b.spec and b.spec.key == "healing" then after = i end end
    if not after then return false end
    local x = 0
    for i, b in ipairs(strip.tabs) do
        x = x + (b.spec.gap or 0)
        b:ClearAllPoints(); b:SetPoint("LEFT", strip, "LEFT", x, 0)
        x = x + (b:GetWidth() or 0) + 3
        if i == after then
            tab:SetParent(strip)
            tab:ClearAllPoints(); tab:SetPoint("LEFT", strip, "LEFT", x, 0)
            x = x + tab:GetWidth() + 3
        end
        if b.HookScript then b:HookScript("OnClick", function(_, button)
            if button ~= "RightButton" and b.spec.key ~= "reset" then B.ThreatShow(false) end
        end) end
    end
    strip:SetWidth(x)
    local wide = (_G.BoxerUIRightPanel and _G.BoxerUIRightPanel:GetWidth()) or 390
    if strip.SetScale then strip:SetScale(math.min(1, (wide - 12) / x)) end
    return true
end

local function Place()
    local panel = _G.BoxerUIRightPanel
    if not panel then return end
    if not tab then
        tab = CreateFrame("Button", "BoxerUIThreatTab", panel)
        tab:SetSize(56, 24)
        tab:SetFrameStrata("MEDIUM")
        tab.rim, tab.fill = Pill(tab, 0, 1), Pill(tab, 1, 2)
        local label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); label:SetPoint("CENTER"); label:SetText("Threat")
        tab:SetScript("OnClick", function() B.ThreatShow(true) end)
        tab:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine("Who has its attention (beta)"); GameTooltip:Show()
        end)
        tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
        tab:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 8, 3)
        PaintTab()
    end
    local strip = Strip()
    if not joined and strip and strip.tabs then joined = Join(strip) end
end

function B.ThreatCommand(arg)
    if arg == "sound" then
        local db = B.DB()
        db.threatSound = db.threatSound == false
        B.Print("Threat warning sound: " .. (db.threatSound and "on" or "off"))
    elseif arg == "debug" then
        local mob = B.ThreatMob()
        if not mob then B.Print("Threat: target something hostile first"); return end
        local ok, tanking, status, pct = pcall(UnitDetailedThreatSituation, "player", mob)
        local function Say(v) if Hidden(v) then return "hidden" end return tostring(v) end
        B.Print(string.format("Threat (%s): tanking %s, status %s, percent %s, in a fight %s", ok and "asked" or "refused",
            Say(tanking), Say(status), Say(pct), tostring(InCombatLockdown and InCombatLockdown() or false)))
    else
        Place()
        B.ThreatShow(not open)
    end
end

function B.ThreatStart()
    if started then return end
    started = CreateFrame("Frame")
    local acc = 1
    started:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 1 then return end
        acc = 0
        local fresh = not tab
        Place()
        if fresh and tab and B.DB().threatOpen then B.ThreatShow(true) end
    end)
    B.threatTicker = started
end
