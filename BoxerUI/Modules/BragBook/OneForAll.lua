-- Made from BragBook\OneForAll.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Brag Book inside OneForAll (by Smoergi): a page in its "3rd party plugins" tab and an element on its info bar.
-- Both only exist when OneForAll is installed; without it this file does nothing.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local addon = ns.addon
local api = _G.OneForAll_API
if not (api and api.version and api.version >= 1 and api.RegisterPanel) then return end

local ICON = "Interface\\AddOns\\BoxerUI\\media\\bragbook\\art\\scroll"

-- the numbers that have something to say, in the book's own order
local function Lines(limit)
    local out = {}
    for _, page in ipairs(addon.PAGES) do
        for _, row in ipairs(page[2]) do
            if addon.Shown(row) then
                local value = addon.Value(row[1], row[3])
                if value ~= "-" and not (row[3] ~= "text" and (addon.Get(row[1]) or 0) == 0) then
                    out[#out + 1] = row[2] .. ": " .. value
                    if limit and #out >= limit then return out end
                end
            end
        end
    end
    return out
end

pcall(api.RegisterPanel, {
    addon = "Brag Book",
    key = "bragbook_numbers",
    label = "Brag Book",
    desc = "Your numbers: kills, gold, bosses, wipes and more.",
    icon = ICON,
    create = function(panel)
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("Brag Book")
        local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        open:SetSize(150, 24)
        open:SetPoint("TOPRIGHT", -16, -14)
        open:SetText("Open the book")
        open:SetScript("OnClick", function() if addon.Toggle then addon.Toggle() end end)
        local list = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        list:SetPoint("TOPLEFT", 16, -52)
        list:SetPoint("BOTTOMRIGHT", -16, 16)
        list:SetJustifyH("LEFT"); list:SetJustifyV("TOP")
        local function Fill()
            local lines = Lines(28)
            list:SetText(#lines > 0 and table.concat(lines, "\n") or "Nothing to brag about yet. Go and do something.")
        end
        panel:SetScript("OnShow", Fill)
        Fill()
    end,
})

if api.RegisterInfoBarElement then
    pcall(api.RegisterInfoBarElement, {
        addon = "Brag Book",
        key = "bragbook_brag",
        label = "Brag Book",
        icon = ICON,
        text = function()
            local kills = addon.Get("kills") or 0
            return kills > 0 and (tostring(kills) .. " kills") or "Brag Book"
        end,
        tooltip = function(tip)
            tip:AddLine("Brag Book")
            for _, line in ipairs(Lines(8)) do tip:AddLine(line, 1, 1, 1) end
            tip:AddLine("Click to open the book.", 0.5, 0.8, 0.75)
        end,
        onClick = function() if addon.Toggle then addon.Toggle() end end,
    })
end
