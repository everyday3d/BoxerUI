BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- One look for every module. Our addons each carry a small "Look" (navy panels, gold for the thing to do). Inside BoxerUI that look
-- takes BoxerUI's glass colours instead: the same frosted dark ground and the accent colour (Glass Skin's, when it is built in,
-- else teal). Windows made after this use the new colours; the game's own windows are dressed by Glass Skin.
-- The first time BoxerUI runs it also gives the modules that have a look of their own one setup (B.Setup), once; /boxer setup
-- does it again.
local ADDON, ns = ...
local B = ns.B

local FILL   = { 0.060, 0.090, 0.140, 0.97 }
local RAISED = { 0.090, 0.130, 0.200, 1 }

function B.SkinModules()
    local G = _G.GlassSkin
    local r, g, b = BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]
    if G and G.Accent then
        local ok, ar, ag, ab = pcall(G.Accent)
        if ok and type(ar) == "number" then r, g, b = ar, ag, ab end
    end
    if G and type(G.FILL) == "table" then FILL = { G.FILL[1], G.FILL[2], G.FILL[3], G.FILL[4] } end
    local n = 0
    for _, mod in pairs(ns.mods or {}) do
        local look = mod.addon and mod.addon.Look
        if type(look) == "table" and look.navy then
            look.navy = { FILL[1], FILL[2], FILL[3], FILL[4] }
            look.raised = { RAISED[1], RAISED[2], RAISED[3], RAISED[4] }
            look.edge = { r, g, b, 0.55 }
            look.gold = { r, g, b }
            look.goldDark = { 0.02, 0.07, 0.07 }
            n = n + 1
        end
    end
    return n
end

B.SkinModules()         -- now, before any module builds a window

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    B.SkinModules()     -- again, with Glass Skin's accent once its settings are loaded
    if C_Timer and C_Timer.After then
        C_Timer.After(3, function()
            local db = B.DB()
            if not db.setup and B.Setup then pcall(B.Setup) end
        end)
    end
end)
