-- Made from TrueNorth\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('TrueNorth', 'truenorth') then return end
host.mods = host.mods or {}
host.mods.TrueNorth = host.mods.TrueNorth or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.TrueNorth
local addon = ns.addon

local panel = CreateFrame("Frame", "ForeverLazyCompass_Options", UIParent)
panel.name = "TrueNorth"
panel:Hide()

local LEFT = {
    { "On the bar" },
    { "compassBar", "Show the compass" },
    { "showQuests", "My quests: targets and hand-ins" },
    { "showPins", "My map pins (Alt + click the world map)" },
    { "showParty", "My group" },
    { "showBody", "My body and spirit healer when I am a ghost" },
    { "guildMap", "See your pack on the map (they see you too)" },
    { "How it looks" },
    { "compassDirections", "Directions N, E, S and W" },
    { "compassDistance", "Distance under each marker" },
    { "compassIcons", "Quest icons instead of blocks" },
    { "compassText", "Next stop in words under the bar" },
    { "compassPill", "Soft pill look (rounded, pointer)" },
    { "compassArrive", "Flash and ding at pins and guard spots" },
    { "compassGlow", "Glow when closing in" },
    { "compassLocked", "Lock it (untick to drag it)" },
}
local RIGHT = {
    { "Quests" },
    { "autoTurnIn", "Hand in finished quests for me (Shift = by hand)" },
    { "Hide the compass" },
    { "compassHideCombat", "In combat" },
    { "compassHideResting", "In cities and inns (resting)" },
    { "compassHideTaxi", "On a flight path" },
    { "compassHideInstance", "Inside a dungeon or raid" },
    { "Riding" },
    { "autoCarrot", "Wear my riding set while riding" },
    { "mountTrinketTwo", "... and a second one in my other slot" },
    { "Questie" },
    { "useQuestie", "Use Questie's quest data" },
    { "questieButtons", "Questie's TomTom buttons make a pin" },
}

local boxes, built, page = {}, false, nil

local function Changed(key)
    if key == "useQuestie" and addon.Quests then addon.Quests.Reset() end
    if key == "questieButtons" and addon.Questie then addon.Questie.Buttons() end
    addon.RefreshOptions()
end

local function Column(rows, col)
    for _, row in ipairs(rows) do
        if not row[2] then
            page:Heading(col, row[1])
        else
            local key = row[1]
            boxes[key] = page:Switch(col, row[2], nil, function(self)
                addon.GetDB()[key] = self:GetChecked() and true or false
                Changed(key)
            end)
        end
    end
end

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for key, box in pairs(boxes) do box:SetChecked(db[key] == true) end
    if panel.size then panel.size:SetText(string.format("Size: %.1f", db.compassScale or 1)) end
    if panel.skin then panel.skin:SetText("Skin: " .. addon.CompassSkinName()) end
    if panel.trinket then panel.trinket:SetText("Mount trinket: " .. addon.MountTrinketName()) end
    if panel.trinket2 then panel.trinket2:SetText("Second: " .. addon.MountTrinketNameTwo()) end
    if panel.units then panel.units:SetText("Distances in " .. (db.units == "m" and "metres" or db.units == "steps" and "steps" or "yards")) end
end

local function Size(delta)
    local db = addon.GetDB()
    db.compassScale = math.max(0.6, math.min(2, math.floor(((db.compassScale or 1) + delta) * 10 + 0.5) / 10))
    addon.RefreshOptions()
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "TrueNorth")
    page.note:SetText("A compass across the top of your screen.")
    Column(LEFT, 1)
    panel.size = page:Line(1, "", { { "Smaller", 70, function() Size(-0.1) end }, { "Bigger", 70, function() Size(0.1) end } })
    panel.units = page:Line(1, "", { { "Change", 80, function()
        local db = addon.GetDB()
        db.units = db.units == "yd" and "m" or db.units == "m" and "steps" or "yd"
        addon.RefreshOptions()
    end } })
    panel.skin = page:Line(1, "", { { "Change", 80, function()
        addon.CompassNextSkin()
        addon.RefreshOptions()
    end } })
    page:Button(1, "Put the bar back at the top", 200, function()
        addon.GetDB().pos.compass = nil
        addon.ApplyLayout()
    end)

    Column(RIGHT, 2)
    panel.trinket = page:Button(2, "Mount trinket", 310, function() addon.MountTrinketMenu(addon.OptionsRefresh) end)
    panel.trinket2 = page:Button(2, "Second mount trinket", 310, function() addon.MountTrinketMenuTwo(addon.OptionsRefresh) end)
    page:Button(2, "Riding set: every slot", 310, function() addon.RideWindow() end)
    page:Button(2, "Remove all my pins", 160, function() addon.Pins.Clear(); addon.Print("all pins removed.") end)
    page:Finish(addon.UpdateRow)
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "TrueNorth")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
