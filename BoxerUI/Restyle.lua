-- BoxerUI: the built-in modules were written as separate addons, so some of their windows still carry the game's old gold and
-- stone borders and red push buttons. This file gives them the glass look without touching the modules themselves:
--  1. a thin teal edge instead of the tooltip / dialog border art, for any frame a module makes a backdrop for
--  2. glass pills instead of the red push buttons in the modules' windows (done by Glass Skin when it is built in)
-- It only looks at frames the modules make (found by the file the call comes from) and by the modules' window names.
local ADDON, host = ...

local OLD_EDGES = {
    ["interface\\tooltips\\ui-tooltip-border"] = true,
    ["interface\\dialogframe\\ui-dialogbox-gold-border"] = true,
    ["interface\\dialogframe\\ui-dialogbox-border"] = true,
}
local busy = false

local function FromModule()
    local ok, s = pcall(debugstack, 2, 8, 0)
    if not ok or type(s) ~= "string" then return false end
    s = s:lower():gsub("/", "\\")
    return s:find("boxerui\\modules\\", 1, true) ~= nil
end

local function Restyle(frame, info)
    if busy or type(info) ~= "table" then return end
    local edge = info.edgeFile
    if type(edge) ~= "string" or not OLD_EDGES[edge:lower():gsub("/", "\\")] then return end
    if not FromModule() then return end
    busy = true
    pcall(function()
        local ins = info.insets or {}
        frame:SetBackdrop({
            bgFile = info.bgFile or "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
            insets = { left = ins.left or 2, right = ins.right or 2, top = ins.top or 2, bottom = ins.bottom or 2 },
        })
        frame:SetBackdropBorderColor(0.27, 0.80, 0.75, 0.60)
    end)
    busy = false
end

-- BackdropTemplateMixin is copied onto each frame when it is made, so this has to be in place before the modules load
if _G.BackdropTemplateMixin and _G.BackdropTemplateMixin.SetBackdrop then
    hooksecurefunc(_G.BackdropTemplateMixin, "SetBackdrop", Restyle)
end

-- red push buttons in the modules' windows -> glass pills (same pills Glass Skin gives the game's windows)
local PREFIX = { "Bagtastic", "ForeverBagtastic", "ForeverLazy", "Cubbyhole", "Deepster", "Gabby", "Heyo", "LazyRider", "LazyShaman",
    "Pallyative", "PillboxUF", "Skillbench", "Tipple", "TrueNorth", "BragBook", "BoxerUI" }
local function Ours(name)
    if type(name) ~= "string" then return false end
    for _, p in ipairs(PREFIX) do if name:sub(1, #p) == p then return true end end
    return false
end
local acc = 0
local tick = CreateFrame("Frame")
tick:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 1 then return end
    acc = 0
    local G = host.G
    if not (G and G.PillButtons and G.On and G.On("menus")) then return end
    for _, f in ipairs({ UIParent:GetChildren() }) do
        local ok = pcall(function()
            if f.IsForbidden and f:IsForbidden() then return end
            if f:IsShown() and Ours(f:GetName()) then G.PillButtons(f) end
        end)
    end
end)
