-- Made from Deepster\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Deepster: what the shared file stands on (settings, printing, /deeps).
-- Meter.lua is shared with BoxerUI and expects ns.addon, ns.L and ns.api.
-- With BoxerUI installed, its own meter is in charge and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('Deepster', 'deepster') then return end
host.mods = host.mods or {}
host.mods.Deepster = host.mods.Deepster or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Deepster
local addon = {}
ns.addon = addon
ns.api = {}

-- the shared file talks about BoxerUI and its command: say mine instead
local SWAPS = { { "/boxer meter", "/deeps" }, { "BoxerUI meter", "Deepster" }, { "BoxerUI", "Deepster" } }
function addon.Reword(s)
    if type(s) ~= "string" then return s end
    for _, swap in ipairs(SWAPS) do
        local from, to = swap[1], swap[2]
        local at = s:find(from, 1, true)
        while at do
            s = s:sub(1, at - 1) .. to .. s:sub(at + #from)
            at = s:find(from, at + #to, true)
        end
    end
    return s
end
ns.L = addon.Reword

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say("|cff33d6c0Deepster:|r " .. addon.Reword(tostring(msg))) end

local function Loaded(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded ~= nil and loaded(name) and true or false
end
-- decided now, before the shared file runs: it does nothing at all when this is set (BoxerUI loads first, see the .toc)
addon.meterQuiet = false or nil
addon.meterNames = "Deepster_"          -- my own frame names

local db
function addon.InitDB()
    DeepsterDB = DeepsterDB or {}
    db = DeepsterDB
    if not db.setUp then
        db.setUp = true
        db.meterOn = true          -- installing this addon is asking for the meter
    end
    return db
end
function addon.GetDB() return db end
function addon.RefreshOptions() if addon.OptionsRefresh then addon.OptionsRefresh() end end

local QUIET = "Another of our addons is installed, so its own meter is in charge (/boxer meter). Deepster is staying out of the way."

local function Command(msg)
    -- not through Reword: this one really does mean BoxerUI's command
    if addon.meterQuiet then Say("|cff33d6c0Deepster:|r " .. QUIET); return end
    if not db then addon.InitDB() end
    local a = ((msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
    if a == "options" or a == "settings" or a == "config" then
        if addon.OpenOptions then addon.OpenOptions() end
    else
        addon:HandleExtraCommand("meter", a)
    end
end
addon.Command = Command

SLASH_DEEPSTER1 = "/deeps"
SLASH_DEEPSTER2 = "/deepster"
if SlashCmdList then SlashCmdList["DEEPSTER"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local settings = db or addon.InitDB()
    if addon.meterQuiet and not settings.toldQuiet then
        settings.toldQuiet = true
        Say("|cff33d6c0Deepster:|r " .. QUIET)
    end
end)
