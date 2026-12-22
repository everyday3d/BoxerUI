-- Made from Cubbyhole\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('Cubbyhole', 'cubbyhole') then return end
host.mods = host.mods or {}
host.mods.Cubbyhole = host.mods.Cubbyhole or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Cubbyhole
local addon = ns.addon

local panel = CreateFrame("Frame", "Cubbyhole_Options", UIParent)
panel.name = "Cubbyhole"
panel:Hide()

local built, checks, skins, rowText = false, {}, {}, nil

local function Refresh()
    local db = addon.GetDB() or addon.InitDB()
    for key, box in pairs(checks) do box:SetChecked(db[key] == true) end
    for key, box in pairs(skins) do box:SetChecked((db.skin or "gold") == key) end
    if rowText then rowText:SetText("Buttons per row: " .. (db.row or 5)) end
end

local function Build()
    if built then return end
    built = true
    local function Text(font, x, y, words)
        local fs = panel:CreateFontString(nil, "ARTWORK", font)
        fs:SetPoint("TOPLEFT", x, y)
        fs:SetText(words)
        return fs
    end
    local function Tick(template, x, y, words, click)
        local box = CreateFrame("CheckButton", nil, panel, template)
        box:SetPoint("TOPLEFT", x, y)
        local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("LEFT", box, "RIGHT", 4, 0)
        fs:SetText(words)
        box:SetScript("OnClick", function(self) click(self:GetChecked() and true or false); Refresh() end)
        return box
    end
    Text("GameFontNormalLarge", 16, -16, "Cubbyhole")
    Text("GameFontHighlightSmall", 16, -40, "One button that holds every addon's minimap button. /cubby opens it.")
    checks.lock = Tick("UICheckButtonTemplate", 16, -58, "Lock the button in place", function(v) addon.GetDB().lock = v or nil end)
    checks.close = Tick("UICheckButtonTemplate", 16, -84, "Close the box when the mouse leaves it", function(v) addon.GetDB().close = v or nil end)

    rowText = Text("GameFontHighlight", 20, -122, "")
    local function Step(words, x, by)
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT", x, -117)
        b:SetSize(28, 22)
        b:SetText(words)
        b:SetScript("OnClick", function()
            local db = addon.GetDB()
            db.row = math.max(1, math.min(12, (db.row or 5) + by))
            addon.Seat()
            Refresh()
        end)
    end
    Step("-", 190, -1)
    Step("+", 222, 1)

    Text("GameFontNormal", 16, -152, "Skin")
    local y = -170
    for _, s in ipairs(addon.SKINS) do
        skins[s.key] = Tick("UIRadioButtonTemplate", 20, y, s.name, function() addon.SetSkin(s.key) end)
        y = y - 20
    end

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT", 16, y - 10)
    reset:SetSize(240, 24)
    reset:SetText("Put the button back by the minimap")
    reset:SetScript("OnClick", function() addon.Reset() end)

    Text("GameFontHighlightSmall", 16, y - 48, "Want the whole package? BoxerUI has this box built in.")
    if addon.UpdateRow then addon.UpdateRow(panel, 16, y - 74, 440) end
end

panel:SetScript("OnShow", function() Build(); Refresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Cubbyhole")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
