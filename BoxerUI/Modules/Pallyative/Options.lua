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
        function(db, v) db.blessPanel = v end,
        "Who needs what, one click to cast." },
    { "Choose a blessing for each player, not each class (a raid still goes by class)",
        function(db) return db.blessByPlayer == true end,
        function(db, v) db.blessByPlayer = v or nil; if addon.BlessSend then addon.BlessSend("U") end end,
        "Finer choices in a five-player group." },
    { "Also show it when I am alone",
        function(db) return db.blessSolo == true end,
        function(db, v) db.blessSolo = v or nil end,
        "Handy for keeping your own up." },
    { "Lock the panel (untick to drag it by its title)",
        function(db) return db.locked == true end,
        function(db, v) db.locked = v or nil end,
        "Stops it moving by accident." },
    { "Share my choices with other paladins",
        function(db) return db.blessShare ~= false end,
        function(db, v)
            if v then db.blessShare = nil; if addon.BlessSend then addon.BlessSend("H") end
            else db.blessShare = false end
        end,
        "So two of you do not pick the same one." },
    { "Follow the PallyPower assignments the group's leader sends me",
        function(db) return db.blessFollowPP == true end,
        function(db, v) db.blessFollowPP = v or nil; Redraw() end,
        "Takes your blessings from the leader." },
    { "Old look (the plain square panel)",
        function(db) return db.blessPlain == true end,
        function(db, v) db.blessPlain = v or nil; Redraw() end,
        "The panel as it first was." },
}
local WHERE = { { 1, "The panel" }, { 1 }, { 1 }, { 1 }, { 2, "Other paladins" }, { 2 }, { 2, "The look" } }

local boxes, built, page = {}, false, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for i, box in ipairs(boxes) do box:SetChecked(CHECKS[i][2](db)) end
    page.note:SetText(addon.ForeverLazyHere()
        and "Another of our addons is installed, so its blessing panel is in charge and these settings are resting."
        or "On the panel: right-click a row to choose the blessing, left-click a row to cast it.")
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "Pallyative")
    for i, row in ipairs(CHECKS) do
        local col = WHERE[i][1]
        if WHERE[i][2] then page:Heading(col, WHERE[i][2]) end
        boxes[i] = page:Switch(col, row[1], row[4], function(self)
            row[3](addon.GetDB(), self:GetChecked() and true or false)
            Redraw()
        end)
    end
    page:Button(2, "Put the panel back", 150, function() addon.GetDB().pos.bless = nil; Redraw() end)
    page:Button(2, "Back to the usual blessings", 310, function() addon.Command("reset") end)
    page:Button(2, "Show what the addon sees", 310, function() addon.Command("debug") end)
    page:Finish(addon.UpdateRow)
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
