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
local boxes, built, note = {}, false, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for _, b in ipairs(boxes) do b.box:SetChecked(b.get(db) and true or false) end
    note:SetText(addon.meterQuiet and "Another of our addons is installed, so its meter is in charge and these settings are resting."
        or "The meter is the Meter tab of your chat window. In a fight the game hides the numbers, so it fills in when the fight ends.")
end

local function Check(text, x, y, get, set)
    local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(24, 24)
    local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", box, "RIGHT", 2, 0)
    fs:SetText(text)
    box:SetScript("OnClick", function(self)
        local db = addon.GetDB()
        if db and not addon.meterQuiet then set(db, self:GetChecked() and true or false) end
        addon.OptionsRefresh()
    end)
    boxes[#boxes + 1] = { box = box, get = get }
end

-- a choice goes through the /deeps command, so the meter redraws the same way
local function Choice(text, x, y, word, get)
    Check(text, x, y, get, function() addon.Command(word) end)
end

local function Button(text, x, y, width, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", fn)
end

local function Heading(text, y)
    local h = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h:SetPoint("TOPLEFT", 16, y)
    h:SetText(text)
end

local function Build()
    if built then return end
    built = true
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Deepster")
    note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 16, -40)
    Check("Damage meter on", 16, -60, function(db) return db.meterOn == true end, function(_, v) addon.MeterSet(v) end)
    Check("Live bars while I fight", 16, -85, function(db) return db.meterLive ~= false end,
        function(_, v) addon.Command(v and "live on" or "live off") end)
    Check("Start fresh in a new dungeon or raid", 16, -110, function(db) return db.meterAutoReset ~= false end,
        function(_, v) addon.Command(v and "autoreset on" or "autoreset off") end)
    Heading("Show", -145)
    for i, m in ipairs(METRICS) do
        Choice(m[2], 16 + ((i - 1) % 2) * 220, -162 - math.floor((i - 1) / 2) * 25, m[1],
            function(db) return (db.meterMetric or "dps") == m[1] end)
    end
    Heading("Fight", -272)
    Choice("This fight", 16, -289, "current", function(db) return db.meterSegment ~= "overall" end)
    Choice("Everything since the last reset", 236, -289, "overall", function(db) return db.meterSegment == "overall" end)
    Button("Clear the data", 16, -325, 180, function() addon.Command("reset") end)
    if addon.UpdateRow then addon.UpdateRow(panel, 16, -365, 440) end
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
