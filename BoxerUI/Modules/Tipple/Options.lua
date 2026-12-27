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

-- words, setting, on when unset, what it does, column
local CHECKS = {
    { "Glass tooltips", "look", nil, "Gives tooltips a glass look.", 1, "The look" },
    { "Edges in the colour of the item's quality, or the player's class", "edges", nil, "A coloured rim tells you at a glance.", 1 },
    { "Show how many I have in bags, bank, mail and worn", "itemTooltip", true, "A count on every item's tooltip.", 1, "Counting" },
    { "... and on my other characters and in guild banks", "itemTooltipAlts", true, "Adds your alts and guild banks to the count.", 1 },
    { "Show a player's spec when I point at them", "tipSpec", nil, "Which talent tree they went down.", 1, "Players" },
    { "... and with Shift, the talents they took", "tipTalents", true, "Hold Shift for the full list.", 1 },
    { "Say what a locked chest or door needs, and whether I have it", "keyTips", nil, "Names the key or the lockpicking level.", 2, "Items" },
    { "List the pieces on an item that combines into something", "combineTips", nil, "What it makes and which parts you hold.", 2 },
    { "Say what drops an item and who sells it", "factSources", true, "Where to go to get one.", 2 },
    { "Say which quests want an item", "factQuests", true, "So you do not throw it away too soon.", 2 },
    { "Say keep or sell: a quest or recipe uses it, or it is safe to sell", "keepSell", true, "A plain answer under the item.", 2 },
    { "Show what a vendor pays for an item", "sellPrice", true, "The sell price, away from a vendor too.", 2 },
    { "Show what this character can craft with an item", "factRecipes", true, "Recipes of yours that use it.", 2 },
    { "... and what my other characters can craft", "craftAlts", nil, "Recipes your alts know that use it.", 2 },
}
-- only worth showing with BoxerUI installed
if addon.besideLazy then
    table.insert(CHECKS, 1, { "Override: use Tipple even though Another of our addons is installed", "override", nil, "Otherwise Tipple stands aside.", 1 })
end
local boxes, built, page = {}, false, nil

function addon.OptionsRefresh()
    if not (built and addon.GetDB()) then return end
    for i, box in ipairs(boxes) do
        local row = CHECKS[i]
        box:SetChecked(addon.IsOn(row[2], row[3]))
        if addon.Quiet() and row[2] ~= "override" then box:Disable() else box:Enable() end
    end
    local note = page.note
    if addon.Quiet() then note:SetText("Another of our addons is installed, so Tipple is standing aside. Tick the override to use it anyway.")
    elseif addon.LookTaken and addon.LookTaken() then note:SetText("GlassSkin is dressing the tooltips, so Tipple's glass is resting.")
    else note:SetText("/tipple opens this page.") end
end

local function Build()
    if built then return end
    built = true
    page = EverydayKit.Page(panel, "Tipple")
    for i, row in ipairs(CHECKS) do
        if row[6] then page:Heading(row[5], row[6]) end
        boxes[i] = page:Switch(row[5], row[1], row[4], function(self)
            addon.Set(row[2], self:GetChecked() and true or false)
            addon.OptionsRefresh()
        end)
    end
    page:Text(1, "")
    page:Finish(addon.UpdateRow)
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
