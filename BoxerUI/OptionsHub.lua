BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- One entry in the game's Options > AddOns list for the whole set. Each built-in module used to add its own entry; while they load
-- (between this file and OptionsHubEnd.lua) their entries are tucked under BoxerUI as sub-pages instead.
local ADDON, ns = ...
local B = ns.B

local S = _G.Settings
if not (S and S.RegisterCanvasLayoutCategory and S.RegisterCanvasLayoutSubcategory and S.RegisterAddOnCategory) then return end

-- the pages are named for what they do, not for the addon they came from
local NAMES = {
    glassskin = "Window look", deepster = "Damage meter", pillboxuf = "Unit frames", gabby = "Chat", bagtastic = "Bags",
    tipple = "Tooltips", cubbyhole = "Minimap buttons", truenorth = "Compass & quests", bragbook = "Bragging numbers",
    lazyrider = "Riding set", skillbench = "Tradeskills", heyo = "Whispers", lazyshaman = "Shaman totems",
}
local function Nice(name)
    local key = tostring(name or ""):lower():gsub("[^%a]", "")
    if NAMES[key] then return NAMES[key] end
    if key:find("blessing") or key:find("pallyative") then return "Paladin blessings" end
    if key:find("extras") then return "Extras" end
    return name
end

local panel = CreateFrame("Frame")
panel.name = "BoxerUI"
-- the same artwork as the BoxerUI window
local banner = panel:CreateTexture(nil, "BACKGROUND")
banner:SetTexture("Interface\\AddOns\\BoxerUI\\media\\banner")
banner:SetPoint("TOPLEFT", 8, -8); banner:SetSize(640, 640 * 70 / 880)
local mark = panel:CreateTexture(nil, "BACKGROUND")
mark:SetTexture("Interface\\AddOns\\BoxerUI\\media\\watermark")
mark:SetSize(200, 200); mark:SetPoint("BOTTOMRIGHT", -20, 20); mark:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.08)
local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
title:SetPoint("TOPLEFT", 16, -78); title:SetText("BoxerUI")
local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10); note:SetWidth(520); note:SetJustifyH("LEFT")
note:SetText("Everything is grouped by what it does. The pages under BoxerUI in the list are the same ones you find as tiles in the BoxerUI window (the button below, or /boxer). Pick a section here to open it in that window.")
local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
open:SetSize(200, 26); open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -16)
open:SetText("Open the BoxerUI window")
open:SetScript("OnClick", function()
    if HideUIPanel and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
    if B.Toggle then B.Toggle() end
end)

-- the theme: its own page in the BoxerUI window
local theme = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
theme:SetSize(200, 26); theme:SetPoint("LEFT", open, "RIGHT", 10, 0)
theme:SetText("Pick a theme")
theme:SetScript("OnClick", function()
    if HideUIPanel and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
    if B.Toggle then
        local w = _G.BoxerUIWindow
        if not (w and w:IsShown()) then B.Toggle() end
        if _G.BoxerUIWindow and _G.BoxerUIWindow.GoTab then _G.BoxerUIWindow.GoTab({ key = "theme" }) end
    end
end)

-- the sections, as buttons that open the BoxerUI window on that page
local GROUPS = {
    { "Look & layout", { "glass" } }, { "Screen", { "pillbox" } }, { "Chat & people", { "gabby", "heyo" } },
    { "Items & crafting", { "bagtastic", "tipple", "skillbench" } },
    { "Combat", { "deepster", "pallyative", "lazyshaman" } }, { "Map & world", { "cubbyhole", "truenorth", "lazyrider" } },
    { "More", { "bragbook", "extras" } },
}
local headings = {}
local prev = open
local labelled = {}
for _, g in ipairs(GROUPS) do
    local h = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    h:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -14); h:SetText(g[1]:upper()); h:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    headings[#headings + 1] = h
    prev = h
    local x = 0
    for _, key in ipairs(g[2]) do
        local m
        for _, mm in ipairs(B.MODULES or {}) do if mm.key == key then m = mm end end
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(150, 22); b:SetText(m and m.name or key)
        labelled[#labelled + 1] = { b = b, m = m }
        b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", x, -4)
        b:SetScript("OnClick", function()
            if HideUIPanel and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
            if B.Toggle then
                local w = _G.BoxerUIWindow
                if not (w and w:IsShown()) then B.Toggle() end
                if m and _G.BoxerUIWindow and _G.BoxerUIWindow.GoTab then _G.BoxerUIWindow.GoTab(m) end
            end
        end)
        x = x + 156
        if key == g[2][1] then prev = b end          -- the next heading hangs under the FIRST button, or the page walks off right
    end
end

-- the names come from the BoxerUI window, which loads after this file: filled in when the page is shown
panel:SetScript("OnShow", function()
    mark:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.08)
    for _, h in ipairs(headings) do h:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]) end
    for _, e in ipairs(labelled) do
        if e.m and B.ModuleLabel then e.b:SetText(B.ModuleLabel(e.m)) end
        if e.m then e.b:SetEnabled(B.Loaded(e.m)) end
    end
end)

local parent = S.RegisterCanvasLayoutCategory(panel, "BoxerUI")
S.RegisterAddOnCategory(parent)
B.optionsCategory = parent

local origCategory, origAdd, origLegacy = S.RegisterCanvasLayoutCategory, S.RegisterAddOnCategory, _G.InterfaceOptions_AddCategory
local mine = setmetatable({}, { __mode = "k" })

S.RegisterCanvasLayoutCategory = function(p, name, ...)
    local ok, sub = pcall(S.RegisterCanvasLayoutSubcategory, parent, p, Nice(name))
    if ok and sub then mine[sub] = true; return sub end
    return origCategory(p, name, ...)
end
S.RegisterAddOnCategory = function(cat, ...)
    if mine[cat] then return end          -- already listed under BoxerUI
    return origAdd(cat, ...)
end
if origLegacy then _G.InterfaceOptions_AddCategory = function() end end

function B.OptionsHubEnd()
    S.RegisterCanvasLayoutCategory, S.RegisterAddOnCategory = origCategory, origAdd
    if origLegacy then _G.InterfaceOptions_AddCategory = origLegacy end
end