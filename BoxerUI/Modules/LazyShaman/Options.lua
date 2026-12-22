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

-- { words, settings key, indent }
local CHECKS = {
    { "Totem bar: four totems with time left, and a button that drops your set", "shamTotemBar" },
    { "Tell me when I walk out of range of a totem (outdoors only)", "shamTotemRange" },
    { "Hide the game's totem bar while mine is showing", "shamHideGameBar" },
    { "Weapon buff button: lights up when it is missing or about to run out", "shamImbue" },
    { "Shield button: lights up when your shield is missing or about to run out", "shamShield" },
    { "Ankh count and Reincarnation, with a warning when you run low", "shamAnkh" },
    { "Cure buttons for you and your party: they change colour for poison or disease", "shamCure" },
    { "Mark enemy nameplates that have a magic buff you can Purge", "shamPurge" },
    { "Remind me to use Ghost Wolf on a long run", "shamWolf" },
    { "Lock the panel (untick to drag it by its title)", "shamLocked" },
    { "Stand the panel up and down", "shamVertical" },
    { "Open the totem menus the other way", "shamMenuFlip" },
}

local boxes, sliders, built, note, keyButton = {}, {}, false, nil, nil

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
    note:SetText(addon.shamanQuiet and "Another of our addons is installed, so its shaman helpers are in charge and these settings are resting."
        or class ~= "SHAMAN" and "These helpers only work on a shaman."
        or "Point at an element on the bar to pick its totem. The panel is dragged by its title.")
end

local function Button(text, x, y, width, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(width, 22)
    b:SetText(text)
    if fn then b:SetScript("OnClick", fn) end
    return b
end

local function Slider(words, x, y, low, high, step, form, get, set)
    local s = CreateFrame("Slider", nil, panel)
    s:SetPoint("TOPLEFT", x, y - 16)
    s:SetSize(200, 16)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(low, high)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4); track:SetColorTexture(0.3, 0.3, 0.3, 1)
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
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("LazyShaman")
    note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 16, -40)
    local y = -60
    for i, row in ipairs(CHECKS) do
        local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        box:SetPoint("TOPLEFT", 16, y)
        box:SetSize(24, 24)
        local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("LEFT", box, "RIGHT", 2, 0)
        fs:SetText(row[1])
        box:SetScript("OnClick", function(self)
            local db = addon.GetDB()
            if db and not addon.shamanQuiet then db[row[2]] = self:GetChecked() and true or nil; Redraw() end
            addon.OptionsRefresh()
        end)
        boxes[i] = box
        y = y - 25
    end
    Slider("Panel size", 20, y - 6, 0.5, 2, 0.1, "%.1f",
        function(db) return tonumber(db.shamScale) or 1 end, function(db, v) db.shamScale = v end)
    Slider("Warn me below this many ankhs", 260, y - 6, 1, 20, 1, "%d",
        function(db) return tonumber(db.shamAnkhLow) or 3 end, function(db, v) db.shamAnkhLow = v end)
    y = y - 48
    if addon.Shaman and addon.Shaman.KeyCatcher then
        keyButton = Button("", 16, y, 230)
        addon.Shaman.KeyCatcher(keyButton)
        Button("Take the key away", 254, y, 160, function()
            local ok, why = addon.Shaman.SetKey(nil)
            addon.Print(ok and "drop the totem set has no key now" or why)
            addon.OptionsRefresh()
        end)
        y = y - 28
    end
    Button("Put the panel back", 16, y, 230, function() addon.Command("reset") end)
    if addon.UpdateRow then addon.UpdateRow(panel, 16, y - 40, 440) end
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
