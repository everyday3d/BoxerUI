-- Made from Pallyative\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns. (Which blessing each class gets is chosen on the panel itself.)
local ADDON, host = ...
if host.B.ModuleSkip('Pallyative', 'pallyative') then return end
host.mods = host.mods or {}
host.mods.Pallyative = host.mods.Pallyative or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Pallyative
local addon = ns.addon

addon.WrapReportWindow()          -- Report.lua is loaded by now

local panel = CreateFrame("Frame", "ForeverLazyBlessings_Options", UIParent)
panel.name = "Pallyative"
panel:Hide()

local function Redraw() if addon.BlessingsRefresh then pcall(addon.BlessingsRefresh) end end

local CHECKS = {
    { "Show the blessing panel (for a paladin in a group)",
        function(db) return db.blessPanel == true end,
        function(db, v) db.blessPanel = v end },
    { "Choose a blessing for each player, not each class (a raid still goes by class)",
        function(db) return db.blessByPlayer == true end,
        function(db, v) db.blessByPlayer = v or nil; if addon.BlessSend then addon.BlessSend("U") end end },
    { "Also show it when I am alone",
        function(db) return db.blessSolo == true end,
        function(db, v) db.blessSolo = v or nil end },
    { "Lock the panel (untick to drag it by its title)",
        function(db) return db.locked == true end,
        function(db, v) db.locked = v or nil end },
    { "Share my choices with other paladins",
        function(db) return db.blessShare ~= false end,
        function(db, v)
            if v then db.blessShare = nil; if addon.BlessSend then addon.BlessSend("H") end
            else db.blessShare = false end
        end },
    { "Follow the PallyPower assignments the group's leader sends me",
        function(db) return db.blessFollowPP == true end,
        function(db, v) db.blessFollowPP = v or nil; Redraw() end },
    { "Old look (the plain square panel)",
        function(db) return db.blessPlain == true end,
        function(db, v) db.blessPlain = v or nil; Redraw() end },
}

local boxes, built, note = {}, false, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for i, box in ipairs(boxes) do box:SetChecked(CHECKS[i][2](db)) end
    note:SetText(addon.ForeverLazyHere()
        and "Another of our addons is installed, so its blessing panel is in charge and these settings are resting."
        or "On the panel: right-click a row to choose the blessing, left-click a row to cast it.")
end

local function Button(text, y, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", 16, y)
    b:SetSize(220, 22)
    b:SetText(text)
    b:SetScript("OnClick", fn)
    return b
end

local function Build()
    if built then return end
    built = true
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Pallyative")
    note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 16, -40)
    local y = -62
    for i, row in ipairs(CHECKS) do
        local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        box:SetPoint("TOPLEFT", 16, y)
        box:SetSize(24, 24)
        local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("LEFT", box, "RIGHT", 2, 0)
        fs:SetText(row[1])
        box:SetScript("OnClick", function(self)
            row[3](addon.GetDB(), self:GetChecked() and true or false)
            Redraw()
        end)
        boxes[i] = box
        y = y - 26
    end
    Button("Put the panel back", y - 12, function() addon.GetDB().pos.bless = nil; Redraw() end)
    Button("Back to the usual blessings", y - 40, function() addon.Command("reset") end)
    Button("Show what the addon sees", y - 68, function() addon.Command("debug") end)
    if addon.UpdateRow then addon.UpdateRow(panel, 16, y - 112, 440) end
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Pallyative")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
