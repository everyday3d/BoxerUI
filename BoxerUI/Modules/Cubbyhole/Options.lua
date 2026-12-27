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
    local page = EverydayKit.Page(panel, "Cubbyhole")
    page.note:SetText("One button that holds every addon's minimap button. /cubby opens it.")
    local function Tick(col, name, desc, click)
        return page:Switch(col, name, desc, function(self) click(self:GetChecked() and true or false); Refresh() end)
    end
    page:Heading(1, "The button")
    checks.lock = Tick(1, "Lock the button in place", "Stops it being dragged.", function(v) addon.GetDB().lock = v or nil end)
    checks.close = Tick(1, "Close the box when the mouse leaves it", "No need to click it shut.", function(v) addon.GetDB().close = v or nil end)
    local function Step(by)
        local db = addon.GetDB()
        db.row = math.max(1, math.min(12, (db.row or 5) + by))
        addon.Seat()
        Refresh()
    end
    rowText = page:Line(1, "", { { "-", 30, function() Step(-1) end }, { "+", 30, function() Step(1) end } })
    page:Button(1, "Put the button back by the minimap", 310, function() addon.Reset() end)
    page:Text(1, "Want the whole package? BoxerUI has this box built in.")

    page:Heading(2, "Skin")
    for _, s in ipairs(addon.SKINS) do
        skins[s.key] = Tick(2, s.name, nil, function() addon.SetSkin(s.key) end)
    end
    page:Finish(addon.UpdateRow)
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
