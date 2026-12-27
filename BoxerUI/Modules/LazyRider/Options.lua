-- Made from LazyRider\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns.
local ADDON, host = ...
if host.B.ModuleSkip('LazyRider', 'lazyrider') then return end
host.mods = host.mods or {}
host.mods.LazyRider = host.mods.LazyRider or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.LazyRider
local addon = ns.addon

local panel = CreateFrame("Frame", "LazyRider_Options", UIParent)
panel.name = "LazyRider"
panel:Hide()

local built
panel:SetScript("OnShow", function()
    if built then return end
    built = true
    local page = EverydayKit.Page(panel, "LazyRider", true)
    page.note:SetText("Changes into your riding set when you mount, and back when you get off.")
    page:Heading(1, "Riding")
    page:Text(1, "Gear cannot be changed in a fight, so then it waits.")
    page:Button(1, "Open my riding set", 220, function() addon.Command("") end)
    page:Heading(1, "Class mounts")
    local tips = page:Switch(1, "Tell me when my class mount quest opens (paladins and warlocks, levels 40 and 60)", "A word from me when it is time to go and get it.",
        function(self) addon.GetDB().mountTips = self:GetChecked() and true or false end)
    tips:SetChecked((addon.GetDB() or addon.InitDB()).mountTips ~= false)
    page:Finish(addon.UpdateRow)
end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "LazyRider")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
