-- Made from LazyShaman\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('LazyShaman', 'lazyshaman') then return end
host.mods = host.mods or {}
host.mods.LazyShaman = host.mods.LazyShaman or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.LazyShaman
local addon = ns.addon

local panel = CreateFrame("Frame", "LazyShaman_Options", UIParent)
panel.name = "LazyShaman"
panel:Hide()

local function Redraw() if addon.ShamanRefresh then pcall(addon.ShamanRefresh) end end

-- { words, settings key, column, heading over it }
local CHECKS = {
    { "Totem bar: four totems with time left, and a button that drops your set", "shamTotemBar", 1, "Totems" },
    { "Tell me when I walk out of range of a totem (outdoors only)", "shamTotemRange", 1 },
    { "Hide the game's totem bar while mine is showing", "shamHideGameBar", 1 },
    { "Weapon buff button: lights up when it is missing or about to run out", "shamImbue", 2, "Buffs and cures" },
    { "Shield button: lights up when your shield is missing or about to run out", "shamShield", 2 },
    { "Ankh count and Reincarnation, with a warning when you run low", "shamAnkh", 2 },
    { "Cure buttons for you and your party: they change colour for poison or disease", "shamCure", 2 },
    { "Mark enemy nameplates that have a magic buff you can Purge", "shamPurge", 2 },
    { "Remind me to use Ghost Wolf on a long run", "shamWolf", 2 },
    { "Lock the panel (untick to drag it by its title)", "shamLocked", 1, "The panel" },
    { "Stand the panel up and down", "shamVertical", 1 },
    { "Open the totem menus the other way", "shamMenuFlip", 1 },
}

local boxes, sliders, built, page, keyButton = {}, {}, false, nil, nil

function addon.OptionsRefresh()
    local db = addon.GetDB()
    if not (built and db) then return end
    for i, box in ipairs(boxes) do box:SetChecked(db[CHECKS[i][2]] == true) end
    for _, s in ipairs(sliders) do
        s:SetValue(s.get(db))
        s.label:SetText(s.words .. ": " .. string.format(s.form, s.get(db)))
    end
    if keyButton and keyButton.Refresh then keyButton.Refresh() end
    local _, class = UnitClass("player")
    page.note:SetText(addon.shamanQuiet and "Another of our addons is installed, so its shaman helpers are in charge and these settings are resting."
        or class ~= "SHAMAN" and "These helpers only work on a shaman."
        or "Point at an element on the bar to pick its totem. The panel is dragged by its title.")
end

local function Slider(words, col, low, high, step, form, get, set)
    local x, y = page:Take(col, 38)
    local s = CreateFrame("Slider", nil, page.body)
    s:SetPoint("TOPLEFT", x + 10, y - 18)
    s:SetSize(280, 16)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(low, high)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4); track:SetColorTexture(1, 1, 1, 0.15)
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s.label = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    s.label:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 1)
    s.words, s.form, s.get = words, form, get
    s:SetScript("OnValueChanged", function(self, value, byUser)
        local db = addon.GetDB()
        if not (byUser and db) or addon.shamanQuiet then return end
        value = math.floor(value / step + 0.5) * step
        set(db, value)
        self.label:SetText(words .. ": " .. string.format(form, value))
        Redraw()
    end)
    sliders[#sliders + 1] = s
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "LazyShaman")
    for i, row in ipairs(CHECKS) do
        if row[4] then page:Heading(row[3], row[4]) end
        boxes[i] = page:Switch(row[3], row[1], nil, function(self)
            local db = addon.GetDB()
            if db and not addon.shamanQuiet then db[row[2]] = self:GetChecked() and true or nil; Redraw() end
            addon.OptionsRefresh()
        end)
    end
    Slider("Panel size", 1, 0.5, 2, 0.1, "%.1f",
        function(db) return tonumber(db.shamScale) or 1 end, function(db, v) db.shamScale = v end)
    Slider("Warn me below this many ankhs", 2, 1, 20, 1, "%d",
        function(db) return tonumber(db.shamAnkhLow) or 3 end, function(db, v) db.shamAnkhLow = v end)
    if addon.Shaman and addon.Shaman.KeyCatcher then
        keyButton = page:Button(1, "", 310)
        addon.Shaman.KeyCatcher(keyButton)
        page:Button(1, "Take the key away", 150, function()
            local ok, why = addon.Shaman.SetKey(nil)
            addon.Print(ok and "drop the totem set has no key now" or why)
            addon.OptionsRefresh()
        end)
    end
    page:Button(1, "Put the panel back", 150, function() addon.Command("reset") end)
    page:Finish(addon.UpdateRow)
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "LazyShaman")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
