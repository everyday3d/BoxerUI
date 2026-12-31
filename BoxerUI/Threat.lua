BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's Threat list: an icon on the bottom right window opens it, and it shows my group's threat on what I am fighting.
-- It is BoxerUI's own and works with or without the damage meter.
--   /boxer threat          show or hide it
--   /boxer threat sound    the warning sound on or off
--   /boxer threat debug    what the game tells addons about threat just now
-- The game may hide the numbers from addons in a fight. A bar can still be handed a hidden number and draw it, so the bars work
-- either way; only sorting and the warnings need numbers that can be read.
local ADDON, ns = ...
local B = ns.B

local ROWH = 16
local view, started, icon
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
        -- the game's own answer: am I tanking, the percentage of the way to pulling (100 = I have it), the same
        -- without the melee or range allowance, and the amount of threat
        local ok, tanking, _, pct, raw, value = pcall(UnitDetailedThreatSituation, unit, mob)
        if ok and (Hidden(pct) or pct ~= nil) then
            local r = { unit = unit, pct = pct, value = value, me = Ask(UnitIsUnit, unit, "player") == true }
            if not Hidden(tanking) then r.tanking = tanking == true or tanking == 1 end
            if Hidden(pct) or Hidden(value) then readable = false
            else
                -- standing out of melee takes 130% of the tank's threat to pull, in melee 110%
                r.far = not Hidden(raw) and raw ~= nil and pct > 0 and raw / pct > 1.2 or false
                if r.tanking then r.pct = 100 end
            end
            rows[#rows + 1] = r
        end
    end
    if readable then
        table.sort(rows, function(a, b)
            if (a.tanking == true) ~= (b.tanking == true) then return a.tanking == true end
            if a.value and b.value and a.value ~= b.value then return a.value > b.value end
            return a.pct > b.pct
        end)
    end
    return rows, readable
end

-- threat a second, worked out the way ThreatClassic2 does it: a running average from the first threat made, over a
-- 4 second window after that; it holds for a global cooldown after the last gain and then fades out to nothing
local WINDOW, GCD = 4, 1.5
local seen = {}         -- per mob, so swapping targets for a moment keeps the numbers
function B.ThreatForget(all)
    if all then seen = {}; return end
    seen.current = nil   -- the mob whose identity is hidden starts fresh
    local now = GetTime and GetTime() or 0
    for key, mob in pairs(seen) do if now - mob.at > WINDOW then seen[key] = nil end end
end
function B.ThreatPerSecond(unit, value, now, key)
    if value == nil or Hidden(value) or not now then return nil end
    key = key or "current"
    local mob = seen[key] or { units = {} }
    seen[key], mob.at = mob, now
    local h = mob.units[unit]
    if not h or value < h.value then       -- new, or threat was wiped
        mob.units[unit] = { value = value, last = now, tps = 0 }
        return 0
    end
    local gained, interval = value - h.value, now - h.last
    if gained > 0 and interval > 0 then
        if h.start and interval >= WINDOW then h.start, h.tps = nil, 0 end
        if not h.start then h.start, h.from = now, h.value end
        local elapsed = now - h.start
        if elapsed < WINDOW then h.tps = (value - h.from) / math.max(1, elapsed)
        else h.tps = h.tps + (gained / interval - h.tps) * math.min(1, interval / WINDOW) end
        h.value, h.last = value, now
    end
    return h.tps * math.max(0, math.min(1, (WINDOW - (now - h.last)) / (WINDOW - GCD)))
end

-- how much more threat it takes me to pull, and in how long at this rate; nothing while I have it
function B.ThreatPull(rows)
    local mine, tank
    for _, r in ipairs(rows) do
        if r.me then mine = r end
        if r.tanking then tank = r end
    end
    if not (tank and Ask(IsInGroup)) or (mine and mine.tanking) then return nil end
    local have = mine and mine.value or 0
    if Hidden(tank.value) or Hidden(have) or not tank.value or tank.value <= 0 then return nil end
    local factor = mine and mine.far and 1.3 or 1.1
    local need = math.max(0, tank.value * factor - have)
    local gain = (mine and mine.tps or 0) - (tank.tps or 0) * factor
    local secs = need > 0 and gain > 0 and math.floor(need / gain + 0.5) or nil
    if secs and secs >= 100 then secs = nil end       -- too far off to mean anything
    return need, secs, math.min(100, have / (tank.value * factor) * 100)
end

-- 940, 12.3k, 1.2m
function B.ThreatShort(n)
    if n >= 1000000 then return string.format("%.1fm", n / 1000000) end
    if n >= 10000 then return string.format("%.1fk", n / 1000) end
    return string.format("%.0f", n)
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
    local now = GetTime and GetTime()
    local key = mob and Ask(UnitGUID, mob)
    for _, r in ipairs(rows) do r.tps = B.ThreatPerSecond(r.unit, r.value, now, key) end
    local need, secs, filled = B.ThreatPull(rows)
    local used = need and 1 or 0          -- the pull bar takes the top line
    local fit = math.max(1, math.floor((height - 30) / (ROWH + 1)) - used)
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
        local data, bar = rows[place], Row(i + used)
        pcall(function()
            bar:SetMinMaxValues(0, 100)
            bar:SetValue(data.pct)
            bar.name:SetFormattedText("%d. %s", place, (UnitName(data.unit)))
            if data.value == nil then bar.val:SetFormattedText("%.0f%%", data.pct)
            elseif Hidden(data.value) then bar.val:SetFormattedText("%.0f  %.0f%%", data.value, data.pct)
            elseif data.tps and data.tps >= 1 then bar.val:SetFormattedText("%s  %s/s  %.0f%%", B.ThreatShort(data.value), B.ThreatShort(data.tps), data.pct)
            else bar.val:SetFormattedText("%s  %.0f%%", B.ThreatShort(data.value), data.pct) end
        end)
        local _, class = UnitClass(data.unit)
        local c = class and not Hidden(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then bar:SetStatusBarColor(c.r, c.g, c.b, 0.9) else bar:SetStatusBarColor(0.35, 0.55, 0.9, 0.9) end
        bar:Show()
    end
    if need then
        local bar = Row(1)
        bar:SetMinMaxValues(0, 100)
        bar:SetValue(filled)
        bar:SetStatusBarColor(0.85, 0.25, 0.2, 0.9)
        bar.name:SetText("Pull aggro at")
        bar.val:SetText("+" .. B.ThreatShort(need) .. (secs and string.format("  %.0fs", secs) or ""))
        bar:Show()
    end
    for i = #order + used + 1, #view.rows do view.rows[i]:Hide() end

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

-- the buttons of whichever meter is in the window: Details, Deepster or Forever Lazy's
local function Strip() return _G.BoxerUI_DetailsButtons or _G.Deepster_MeterButtons or _G.ForeverLazy_MeterButtons end

local function TintSet(set, r, g, b, a) if set then for _, x in ipairs(set) do x:SetVertexColor(r, g, b, a or 1) end end end

local function Paint()
    if icon then icon.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], open and 1 or 0.45) end
    -- while I am showing, the meter's lists are not: the meter repaints its buttons, so put them out again
    local s = open and Strip()
    for _, b in ipairs(s and s.tabs or {}) do
        local key = b.spec and b.spec.key
        if key and key ~= "reset" then TintSet(b.rim, 0.13, 0.42, 0.40); TintSet(b.fill, 0.05, 0.10, 0.13, 0.9) end
    end
end
local function BuildView(panel)
    view = CreateFrame("Frame", "BoxerUIThreat", panel)
    -- under the row of icons, which stays in reach while I am showing
    view:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, panel.boxerStrip and -44 or -10)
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
        -- the map was asked for: it has the window now
        if B.MapTabOpen and B.MapTabOpen() then B.ThreatShow(false) return end
        Paint()
        acc = acc + dt
        if acc < 0.2 then return end
        acc = 0
        Draw()
    end)
end

function B.ThreatShow(on)
    local panel = _G.BoxerUIRightPanel
    if not panel then return end
    if not view then BuildView(panel) end
    -- with the map up the window is tall: put the map away first, so it comes back to the meter's size
    if on and B.MapTabOpen and B.MapTabOpen() then B.DB().mapTabOpen = false; B.MapTabStep() end
    open = on and true or false
    B.DB().threatOpen = open
    scroll = 0
    view:SetShown(open)
    if open then Draw() end
    Paint()
    if B.DetailsButtons then B.DetailsButtons() end
end

function B.ThreatShown() return open end

-- any button of the meter's puts me away
local hooked
local function HookMeter()
    local strip = Strip()
    if hooked == strip or not (strip and strip.tabs) then return end
    hooked = strip
    for _, b in ipairs(strip.tabs) do
        if b.HookScript then b:HookScript("OnClick", function(_, button)
            if button ~= "RightButton" and b.spec.key ~= "reset" then B.ThreatShow(false) end
        end) end
    end
end
-- an icon in the window's own row of icons: there whichever meter the window holds
local function PlaceIcon()
    if icon or not (_G.BoxerUIRightPanel and B.LayoutStrip) then return end
    icon = CreateFrame("Button", "BoxerUIThreatButton", UIParent)
    icon:SetSize(26, 26)
    icon:SetFrameStrata("MEDIUM")
    icon.edge = icon:CreateTexture(nil, "BORDER")
    icon.edge:SetPoint("TOPLEFT", -1, 1); icon.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    local art = icon:CreateTexture(nil, "ARTWORK")
    art:SetAllPoints(); art:SetTexture("Interface\\Icons\\Ability_Physical_Taunt")
    icon:RegisterForClicks("LeftButtonUp")
    icon:SetScript("OnClick", function() B.ThreatShow(not open) end)
    icon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Threat (beta)", 1, 1, 1)
        GameTooltip:AddLine("Who has its attention. Click to show or hide.", 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Paint()
    B.LayoutStrip()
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
        PlaceIcon()
        B.ThreatShow(not open)
    end
end

function B.ThreatStart()
    if started then return end
    started = CreateFrame("Frame")
    -- another mob or another group: the rates start again
    started:RegisterEvent("PLAYER_TARGET_CHANGED")
    started:RegisterEvent("GROUP_ROSTER_UPDATE")
    started:SetScript("OnEvent", function(_, event) B.ThreatForget(event == "GROUP_ROSTER_UPDATE") end)
    local acc = 1
    started:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 1 then return end
        acc = 0
        local fresh = not icon
        PlaceIcon()
        HookMeter()
        if fresh and icon and B.DB().threatOpen then B.ThreatShow(true) end
    end)
    B.threatTicker = started
end
