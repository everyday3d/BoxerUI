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
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("LazyRider")
    local words = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    words:SetPoint("TOPLEFT", 16, -44)
    words:SetWidth(440)
    words:SetJustifyH("LEFT")
    words:SetText("Changes into your riding set when you mount, and back when you get off. Gear cannot be changed in a fight, so then it waits.")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetPoint("TOPLEFT", 16, -90)
    open:SetSize(220, 24)
    open:SetText("Open my riding set")
    open:SetScript("OnClick", function() addon.Command("") end)
    local tips = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    tips:SetPoint("TOPLEFT", 12, -126)
    local tipsText = tips.Text or tips.text or panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    if not (tips.Text or tips.text) then tipsText:SetPoint("LEFT", tips, "RIGHT", 2, 0) end
    tipsText:SetText("Tell me when my class mount quest opens (paladins and warlocks, levels 40 and 60)")
    tips:SetChecked((addon.GetDB() or addon.InitDB()).mountTips ~= false)
    tips:SetScript("OnClick", function(self) addon.GetDB().mountTips = self:GetChecked() and true or false end)
    if addon.UpdateRow then addon.UpdateRow(panel, 16, -168, 440) end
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
