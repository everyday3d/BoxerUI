-- Made from Cubbyhole\Box.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The button box: one button that holds every addon's minimap button. The same box BoxerUI has (LazyMap.lua).
local ADDON, host = ...
if host.B.ModuleSkip('Cubbyhole', 'cubbyhole') then return end
host.mods = host.mods or {}
host.mods.Cubbyhole = host.mods.Cubbyhole or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Cubbyhole
local addon = ns.addon

local function DB() return addon.GetDB() end

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\cubbyhole\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local STEP = 36

-- the button picture (media\mm_box_<key>) and the colours of the box that opens
addon.SKINS = {
    { key = "gold", name = "Gem box", back = { 0.06, 0.07, 0.1 }, edge = { 0.9, 0.72, 0.3 } },
    { key = "capsule", name = "Liquid capsule", back = { 0.05, 0.08, 0.17 }, edge = { 0.82, 0.87, 0.95 } },
    { key = "royal", name = "Royal gryphon", back = { 0.25, 0.03, 0.07 }, edge = { 1, 0.82, 0.35 } },
    { key = "dragon", name = "Dragonfire", back = { 0.1, 0.04, 0.03 }, edge = { 1, 0.45, 0.1 } },
    { key = "frost", name = "Frostbound", back = { 0.04, 0.13, 0.22 }, edge = { 0.72, 0.92, 1 } },
    { key = "arcane", name = "Arcane", back = { 0.1, 0.04, 0.19 }, edge = { 0.75, 0.5, 1 } },
    { key = "tavern", name = "Tavern oak", back = { 0.18, 0.11, 0.06 }, edge = { 0.72, 0.5, 0.3 } },
    { key = "kinison", name = "Sam Kinison", back = { 0.1, 0.02, 0.03 }, edge = { 0.95, 0.2, 0.18 } },
}

function addon.SkinPick()
    local key = DB() and DB().skin
    for _, s in ipairs(addon.SKINS) do if s.key == key then return s end end
    return addon.SKINS[1]
end

local box
local seating = false
local told = false
local PINS = { "^HandyNotes", "^TomTom", "^HereBeDragons", "^Questie", "^GatherMate", "^EasyFind", "^[Pp]in", "Pin%d*$" }

function addon.IsAddonButton(name)
    if not name then return false end
    if name:find("^LibDBIcon10_") then return true end            -- made by the usual library, whatever it is called
    if name:find("%d$") then return false end                     -- numbered frames are map pins
    for _, p in ipairs(PINS) do if name:find(p) then return false end end
    return (name:find("MinimapButton") or name:find("MinimapIcon") or name:find("MinimapFrame") or name:find("[-_]Minimap[-_]") or name:find("Minimap$")) and true or false
end

local function Seat1(b)
    if seating or not b.boxX then return end
    seating = true
    b:ClearAllPoints()
    b:SetPoint("CENTER", box.panel, "TOPLEFT", b.boxX, b.boxY)
    seating = false
end

local function Seat()
    if not box then return end
    local shown = {}
    for _, b in ipairs(box.buttons) do if b:IsShown() then shown[#shown + 1] = b end end
    local perRow = DB().row or 5
    local columns = math.max(1, math.min(#shown, perRow))
    local rows = math.max(1, math.ceil(#shown / perRow))
    if #shown == 0 then
        box.panel:SetSize(170, 30)
        box.panel.empty:Show()
    else
        box.panel:SetSize(columns * STEP + 8, rows * STEP + 8)
        box.panel.empty:Hide()
    end
    for i, b in ipairs(shown) do
        b.boxX = 22 + ((i - 1) % perRow) * STEP
        b.boxY = -(22 + math.floor((i - 1) / perRow) * STEP)
        if b.fadeOut and b.fadeOut.Stop then b.fadeOut:Stop() end
        b:SetAlpha(1)
        Seat1(b)
    end
end
addon.Seat = Seat

local function Take(b)
    if box.has[b] or b == box.button then return false end
    if (b.IsForbidden and b:IsForbidden()) or (b.IsProtected and b:IsProtected()) then return false end
    box.has[b] = true
    box.buttons[#box.buttons + 1] = b
    b:SetParent(box.panel)
    -- the usual library pins its buttons to one layer, which would leave them behind the box
    if b.SetFixedFrameStrata then b:SetFixedFrameStrata(false) end
    if b.SetFixedFrameLevel then b:SetFixedFrameLevel(false) end
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(15)
    b:SetScript("OnDragStart", nil)
    b:SetScript("OnDragStop", nil)
    if hooksecurefunc then
        -- addons keep putting their buttons back on the rim: put them back in the box
        hooksecurefunc(b, "SetPoint", Seat1)
        local function Reflow() if box.panel:IsShown() then Seat() end end
        hooksecurefunc(b, "Show", Reflow)
        hooksecurefunc(b, "Hide", Reflow)
    end
    return true
end

local function IconLibrary() return LibStub and LibStub("LibDBIcon-1.0", true) end

-- let go of the buttons we hold (another box has them now)
local function Release()
    for _, b in ipairs(box.buttons) do b.boxX, b.boxY = nil, nil end
    box.buttons, box.has = {}, {}
end

local function Collect()
    if not box then return end
    if addon.Elsewhere() then
        -- OneForAll makes its bar a moment after login: when it shows up, give the buttons to it and step aside
        Release()
        box.panel:Hide()
        box.button:Hide()
        if not told then told = true; addon.Print(addon.QUIET) end
        return
    end
    box.button:Show()
    local found = false
    local lib = IconLibrary()
    if lib and lib.GetButtonList then
        for _, id in ipairs(lib:GetButtonList()) do
            local b = lib:GetMinimapButton(id)
            if b and Take(b) then found = true end
        end
    end
    for _, parent in ipairs({ Minimap, _G.MinimapBackdrop }) do
        for _, b in ipairs({ parent:GetChildren() }) do
            local name = b.GetName and b:GetName()
            -- the game's own buttons stay where they are
            if addon.IsAddonButton(name) and not (issecurevariable and issecurevariable(name)) and Take(b) then found = true end
        end
    end
    if found then table.sort(box.buttons, function(a, b) return (a:GetName() or "") < (b:GetName() or "") end) end
    Seat()
end
addon.Collect = Collect

-- the box opens towards the middle of the screen, wherever the button has been put
function addon.Corner(x, y, width, height)
    local right, top = x > width / 2, y > height / 2
    local v = top and "TOP" or "BOTTOM"
    return v .. (right and "RIGHT" or "LEFT"), v .. (right and "LEFT" or "RIGHT"), right and -3 or 3
end

local function Place()
    local b = box.button
    b:ClearAllPoints()
    local pos = DB().pos
    if pos then
        b:SetPoint("CENTER", UIParent, "BOTTOMLEFT", pos[1], pos[2])
    else
        local d = Minimap:GetWidth()
        if not d or d <= 0 then d = 198 end
        b:SetPoint("CENTER", Minimap, "CENTER", d * 0.49, -d * 0.49)
    end
end

local function Open(open)
    if open then
        Collect()
        local x, y = box.button:GetCenter()
        local point, relative, gap = addon.Corner(x or 0, y or 0, UIParent:GetWidth(), UIParent:GetHeight())
        box.panel:ClearAllPoints()
        box.panel:SetPoint(point, box.button, relative, gap, 0)
    end
    box.away = 0
    box.panel:SetShown(open)
end

-- the right-click menu: the settings, without opening the game's Options
local menu
local function MenuItems()
    local db = DB()
    local function Tick(on) return on and "|cff6bd16b[x]|r " or "[ ] " end
    local items = {
        { text = Tick(db.lock) .. "Lock the button in place", fn = function() db.lock = not db.lock or nil end },
        { text = Tick(db.close) .. "Close when the mouse leaves", fn = function() db.close = not db.close or nil end },
        { text = "More buttons per row (" .. (db.row or 5) .. ")", fn = function() db.row = math.min(12, (db.row or 5) + 1); Seat() end },
        { text = "Fewer buttons per row", fn = function() db.row = math.max(1, (db.row or 5) - 1); Seat() end },
    }
    for _, s in ipairs(addon.SKINS) do
        items[#items + 1] = { text = Tick(addon.SkinPick().key == s.key) .. s.name, fn = function() addon.SetSkin(s.key) end }
    end
    items[#items + 1] = { text = "Put the button back by the minimap", fn = function() addon.Reset() end }
    items[#items + 1] = { text = "All options...", fn = function() menu:Hide(); if addon.OpenOptions then addon.OpenOptions() end end }
    items[#items + 1] = { text = "Close this menu", fn = function() menu:Hide() end }
    return items
end
addon.MenuItems = MenuItems

local function DrawMenu()
    local items = MenuItems()
    for i, item in ipairs(items) do
        local row = menu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, menu)
            row:SetSize(224, 18)
            row:SetPoint("TOPLEFT", 8, -26 - (i - 1) * 18)
            row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.text:SetPoint("LEFT", 4, 0)
            row:SetScript("OnClick", function(self)
                self.fn()
                if menu:IsShown() then DrawMenu() end      -- show the new ticks
            end)
            menu.rows[i] = row
        end
        row.fn = item.fn
        row.text:SetText(item.text)
    end
    menu:SetSize(240, 34 + #items * 18)
end

local function ToggleMenu()
    if not menu then
        menu = CreateFrame("Frame", "CubbyholeMenu", UIParent, "BackdropTemplate")
        menu:SetFrameStrata("DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        menu:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        menu:SetBackdropColor(0.06 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.1 * BoxerUITint[3], 0.96)
        local title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", 12, -9)
        title:SetText("Cubbyhole")
        menu.rows = {}
        menu:Hide()
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "CubbyholeMenu" end      -- Escape closes it
    end
    if menu:IsShown() then menu:Hide(); return end
    local x, y = box.button:GetCenter()
    local point, relative, gap = addon.Corner(x or 0, y or 0, UIParent:GetWidth(), UIParent:GetHeight())
    menu:ClearAllPoints()
    menu:SetPoint(point, box.button, relative, gap, 0)
    DrawMenu()
    menu:Show()
end

local function Make()
    local button = CreateFrame("Button", "CubbyholeButton", UIParent)
    button:SetSize(34, 34)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(10)
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    button:RegisterForDrag("LeftButton")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    local panel = CreateFrame("Frame", "CubbyholePanel", button, "BackdropTemplate")
    panel:SetFrameStrata("MEDIUM")
    panel:SetFrameLevel(5)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.empty:SetPoint("CENTER")
    panel.empty:SetText("No addon buttons yet")
    panel:Hide()
    box = { button = button, panel = panel, buttons = {}, has = {}, away = 0 }
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(_, which)
        if which == "RightButton" then
            Open(false)
            if GameTooltip then GameTooltip:Hide() end
            ToggleMenu()
        else
            if menu then menu:Hide() end
            Open(not panel:IsShown())
        end
    end)
    button:SetScript("OnDragStart", function(self)
        if DB().lock then return end
        Open(false)
        self.moving = true
        self:StartMoving()
    end)
    button:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = false
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        local x, y = self:GetCenter()
        if x then DB().pos = { x, y } end
        Place()
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Addon buttons")
        GameTooltip:AddLine(DB().lock and "Click to open or close. Right-click for the menu." or "Click to open or close. Right-click for the menu. Drag to move.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    -- close by itself shortly after the mouse leaves, if asked for
    panel:SetScript("OnUpdate", function(self, elapsed)
        if not DB().close or self:IsMouseOver() or button:IsMouseOver() then box.away = 0; return end
        box.away = box.away + elapsed
        if box.away >= 1 then self:Hide() end
    end)
    local lib = IconLibrary()
    if lib and lib.RegisterCallback then
        pcall(lib.RegisterCallback, "Cubbyhole", "LibDBIcon_IconCreated", function() Collect() end)
    end
end

local function Dress()
    local skin = addon.SkinPick()
    box.button.icon:SetTexture(MEDIA .. "mm_box_" .. skin.key)
    box.panel:SetBackdropColor(skin.back[1], skin.back[2], skin.back[3], 0.95)
    box.panel:SetBackdropBorderColor(skin.edge[1], skin.edge[2], skin.edge[3], 1)
end

function addon.SetSkin(key)
    DB().skin = key ~= "gold" and key or nil
    if box then Dress() end
end

function addon.Reset()
    DB().pos = nil
    if box then Place() end
end

function addon.Toggle()
    if box then Open(not box.panel:IsShown()) end
end

local function Start()
    if box then Collect(); return end
    if not Minimap then return end
    if addon.Elsewhere() then
        if not told then told = true; addon.Print(addon.QUIET) end
        return
    end
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("MinimapButtonButton") then
        if not told then told = true; addon.Print("staying out of the way while MinimapButtonButton is on.") end
        return
    end
    Make()
    Dress()
    Place()
    box.button:Show()
    Collect()
end
addon.Start = Start

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    addon.InitDB()
    if not (C_Timer and C_Timer.After) then Start(); return end
    -- after BoxerUI has put its box up (1s), if it is going to; other addons make their buttons late too
    C_Timer.After(2, Start)
    C_Timer.After(4, Collect)
    C_Timer.After(9, Collect)
end)
