-- Made from Tipple\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('Tipple', 'tipple') then return end
host.mods = host.mods or {}
host.mods.Tipple = host.mods.Tipple or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Tipple
local addon = ns.addon

local panel = CreateFrame("Frame", "Tipple_Options", UIParent)
panel.name = "Tipple"
panel:Hide()

-- words, setting, on when unset
local CHECKS = {
    { "Glass tooltips", "look" },
    { "Edges in the colour of the item's quality, or the player's class", "edges" },
    { "Show how many I have in bags, bank, mail and worn", "itemTooltip", true },
    { "... and on my other characters and in guild banks", "itemTooltipAlts", true },
    { "Show a player's spec when I point at them", "tipSpec" },
    { "... and with Shift, the talents they took", "tipTalents", true },
    { "Say what a locked chest or door needs, and whether I have it", "keyTips" },
    { "List the pieces on an item that combines into something", "combineTips" },
    { "Say what drops an item and who sells it", "factSources", true },
    { "Say which quests want an item", "factQuests", true },
    { "Say keep or sell: a quest or recipe uses it, or it is safe to sell", "keepSell", true },
    { "Show what a vendor pays for an item", "sellPrice", true },
    { "Show what this character can craft with an item", "factRecipes", true },
    { "... and what my other characters can craft", "craftAlts" },
}
-- only worth showing with BoxerUI installed
if addon.besideLazy then table.insert(CHECKS, 1, { "Override: use Tipple even though Another of our addons is installed", "override" }) end
local boxes, built, note = {}, false, nil

function addon.OptionsRefresh()
    if not (built and addon.GetDB()) then return end
    for i, box in ipairs(boxes) do
        local row = CHECKS[i]
        box:SetChecked(addon.IsOn(row[2], row[3]))
        if addon.Quiet() and row[2] ~= "override" then box:Disable() else box:Enable() end
    end
    if addon.Quiet() then note:SetText("Another of our addons is installed, so Tipple is standing aside. Tick the override to use it anyway.")
    elseif addon.LookTaken and addon.LookTaken() then note:SetText("GlassSkin is dressing the tooltips, so Tipple's glass is resting.")
    else note:SetText("/tipple opens this page.") end
end

local function Build()
    if built then return end
    built = true
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Tipple")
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
            addon.Set(row[2], self:GetChecked() and true or false)
            addon.OptionsRefresh()
        end)
        boxes[i] = box
        y = y - 26
    end
    local family = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    family:SetPoint("TOPLEFT", 16, y - 16)
    family:SetText("")
    if addon.UpdateRow then addon.UpdateRow(panel, 16, y - 44, 440) end
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Tipple")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
