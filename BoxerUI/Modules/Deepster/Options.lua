-- Made from Deepster\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('Deepster', 'deepster') then return end
host.mods = host.mods or {}
host.mods.Deepster = host.mods.Deepster or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Deepster
local addon = ns.addon

local panel = CreateFrame("Frame", "Deepster_Options", UIParent)
panel.name = "Deepster"
panel:Hide()

local METRICS = { { "dps", "Damage per second" }, { "damage", "Damage done" }, { "hps", "Healing per second" }, { "healing", "Healing done" },
    { "taken", "Damage taken" }, { "interrupts", "Interrupts" }, { "dispels", "Dispels" }, { "deaths", "Deaths" } }
local boxes, built, page = {}, false, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for _, b in ipairs(boxes) do b.box:SetChecked(b.get(db) and true or false) end
    page.note:SetText(addon.meterQuiet and "Another of our addons is installed, so its meter is in charge and these settings are resting."
        or "The meter is the Meter tab of your chat window. In a fight the game hides the numbers, so it fills in when the fight ends.")
end

local function Check(col, text, desc, get, set)
    local box = page:Switch(col, text, desc, function(self)
        local db = addon.GetDB()
        if db and not addon.meterQuiet then set(db, self:GetChecked() and true or false) end
        addon.OptionsRefresh()
    end)
    boxes[#boxes + 1] = { box = box, get = get }
end

-- a choice goes through the /deeps command, so the meter redraws the same way
local function Choice(col, text, word, get)
    Check(col, text, nil, get, function() addon.Command(word) end)
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "Deepster")
    page:Heading(1, "The meter")
    Check(1, "Damage meter on", "A Meter tab on your chat window.", function(db) return db.meterOn == true end,
        function(_, v) addon.MeterSet(v) end)
    Check(1, "Live bars while I fight", "Bars move during the fight.", function(db) return db.meterLive ~= false end,
        function(_, v) addon.Command(v and "live on" or "live off") end)
    Check(1, "Start fresh in a new dungeon or raid", "Clears the old numbers as you enter.", function(db) return db.meterAutoReset ~= false end,
        function(_, v) addon.Command(v and "autoreset on" or "autoreset off") end)
    page:Heading(1, "Fight")
    Choice(1, "This fight", "current", function(db) return db.meterSegment ~= "overall" end)
    Choice(1, "Everything since the last reset", "overall", function(db) return db.meterSegment == "overall" end)
    page:Button(1, "Clear the data", 150, function() addon.Command("reset") end)
    page:Heading(2, "Show")
    for _, m in ipairs(METRICS) do
        Choice(2, m[2], m[1], function(db) return (db.meterMetric or "dps") == m[1] end)
    end
    page:Finish(addon.UpdateRow)
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Deepster")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
