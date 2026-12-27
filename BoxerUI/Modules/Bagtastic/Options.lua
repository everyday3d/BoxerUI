-- Made from Bagtastic\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('Bagtastic', 'bagtastic') then return end
host.mods = host.mods or {}
host.mods.Bagtastic = host.mods.Bagtastic or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Bagtastic
local addon = ns.addon

local panel = CreateFrame("Frame", "Bagtastic_Options", UIParent)
panel.name = "Bagtastic"
panel:Hide()

local CHECKS = {
    { "Use Bagtastic for the bag keys and buttons",
        function(db) return db.bagsReplace == true end,
        function(db, v) db.bagsReplace = v or nil; if addon.BagSyncWrappers then addon.BagSyncWrappers(true) end end,
        "Your usual bag keys open this window." },
    { "New items glow until I have looked at them",
        function(db) return db.bagsNewGlow == true end,
        function(db, v) db.bagsNewGlow = v end,
        "Easy to spot what just dropped." },
    { "A \"New\" section for what came in since I last closed my bags",
        function(db) return db.bagsNewSection ~= false end,
        function(db, v) if v then db.bagsNewSection = nil else db.bagsNewSection = false end end,
        "Fresh loot sits together at the top." },
    { "Item tooltips show how many I have in bags, bank, mail and worn",
        function(db) return db.itemTooltip ~= false end,
        function(db, v) db.itemTooltip = v end,
        "A count on every item's tooltip." },
    { "... and on my other characters and in guild banks",
        function(db) return db.itemTooltipAlts ~= false end,
        function(db, v) db.itemTooltipAlts = v end,
        "Adds your alts and guild banks to the count." },
    { "Keep protected items safe from vendors (/bt keep)",
        function(db) return db.keepOn ~= false end,
        function(db, v) db.keepOn = v end,
        "Protected items cannot be sold by mistake." },
    { "Sell grey items when I open a vendor",
        function(db) return db.sellGray ~= false end,
        function(db, v) db.sellGray = v and true or false end,
        "Junk goes without you lifting a finger." },
    { "Faster auto loot",
        function(db) return db.fastLoot == true end,
        function(db, v) db.fastLoot = v or nil end,
        "Picks everything up in one go." },
    { "When my bags are full, show the cheapest things I could throw away",
        function(db) return db.tossPrompt == true end,
        function(db, v) db.tossPrompt = v or nil end,
        "You choose; nothing goes by itself." },
    { "Bank bag slots under the bank window",
        function(db) return db.bankSlots ~= false end,
        function(db, v) if v then db.bankSlots = nil else db.bankSlots = false end end,
        "Buy and swap bank bags from there." },
}
-- which column each sits in, and the heading over the first of a group
local WHERE = { { 1, "The window" }, { 1 }, { 1 }, { 1, "Counting" }, { 1 }, { 2, "Vendors and loot" }, { 2 }, { 2 }, { 2 }, { 2, "At the bank" } }

local boxes, built, page = {}, false, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for i, box in ipairs(boxes) do box:SetChecked(CHECKS[i][2](db)) end
    page.note:SetText(addon.bagsQuiet
        and "Another of our addons is installed, so its bags are in charge and these settings are resting."
        or "/bt opens your bags. The \"...\" button on the bag window has the look and layout settings.")
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "Bagtastic")
    for i, row in ipairs(CHECKS) do
        local col = WHERE[i][1]
        if WHERE[i][2] then page:Heading(col, WHERE[i][2]) end
        boxes[i] = page:Switch(col, row[1], row[4], function(self)
            local db = addon.GetDB()
            if db and not addon.bagsQuiet then row[3](db, self:GetChecked() and true or false) end
            addon.OptionsRefresh()
        end)
    end
    page:Button(1, "Open my bags", 150, function() addon.Command("") end)
    page:Button(1, "Put the bag window back", 150, function() addon.Command("reset") end)
    page:Finish(addon.UpdateRow)
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Bagtastic")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
