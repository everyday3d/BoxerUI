-- Made from Pallyative\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Pallyative: what the shared files stand on (settings, printing, /fb).
-- Blessings.lua and Report.lua are shared with BoxerUI and expect ns.addon and ns.L.
-- With BoxerUI installed, its own blessing panel is in charge and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('Pallyative', 'pallyative') then return end
host.mods = host.mods or {}
host.mods.Pallyative = host.mods.Pallyative or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Pallyative
local addon = {}
ns.addon = addon

-- the shared files talk about BoxerUI and its command: say mine instead
local SWAPS = {
    { "/boxer blessings", "/fb" },
    { "BoxerUI: ", "Pallyative: " },
    { "who have BoxerUI", "who have Pallyative or BoxerUI" },
    { "they need BoxerUI too", "they need Pallyative or BoxerUI" },
    { "or the options, My class", "or its options page" },
}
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

function addon.Print(msg)
    local line = "|cfff58cbaPallyative:|r " .. addon.Reword(tostring(msg))
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end

function addon.InitDB()
    -- settings from when this add-on was ForeverLazy Blessings (the stand-in in that folder has loaded them by now)
    if PallyativeDB == nil and type(ForeverLazyBlessingsDB) == "table" then PallyativeDB = ForeverLazyBlessingsDB end
    PallyativeDB = PallyativeDB or {}
    local db = PallyativeDB
    if db.blessPanel == nil then db.blessPanel = true end       -- installing this addon is asking for the panel
    db.pos = db.pos or {}
    addon.db = db
    return db
end
function addon.GetDB() return addon.db end

function addon.ForeverLazyHere()
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded ~= nil and false and true or false
end
addon.blessQuiet = addon.ForeverLazyHere
addon.blessPlayersOption = true             -- a blessing for each player, if I like (the shared panel offers it only when set)
addon.blessFrameNames = { panel = "ForeverLazyBlessings_Panel", button = "ForeverLazyBlessingsButton" }

-- the same messages BoxerUI sends, so paladins with either addon share their choices
local AceComm = LibStub and LibStub("AceComm-3.0", true)
if AceComm then AceComm:Embed(addon) end

local QUIET = "Another of our addons is installed, so its own blessing panel is in charge (/boxer blessings on). Pallyative is staying out of the way."
local HELP = "/fb shows or hides the panel. Also: /fb players, on, off, solo, lock, split, team, share on, share off, pp on, pp off, pill, reset, options, debug"
local PASSED_ON = { [""] = true, on = true, off = true, solo = true, split = true, team = true, share = true,
    ["share on"] = true, ["share off"] = true, pp = true, ["pp on"] = true, ["pp off"] = true, pill = true, ["pill on"] = true, ["pill off"] = true, reset = true, debug = true, players = true }

local function Command(msg)
    local a = ((msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
    if addon.ForeverLazyHere() then
        -- not through Reword: this one really does mean BoxerUI's command
        local line = "|cfff58cbaPallyative:|r " .. QUIET
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
        return
    end
    local db = addon.GetDB() or addon.InitDB()
    if PASSED_ON[a] then
        addon:HandleExtraCommand("blessings", a)
        if addon.OptionsRefresh then addon.OptionsRefresh() end
    elseif a == "lock" then
        db.locked = not db.locked or nil
        addon.Print(db.locked and "panel locked" or "panel unlocked: drag it by its title")
        if addon.OptionsRefresh then addon.OptionsRefresh() end
    elseif a == "options" or a == "settings" then
        if addon.OpenOptions then addon.OpenOptions() end
    else
        addon.Print(HELP)
    end
end
addon.Command = Command
addon.RefreshOptions = function() if addon.OptionsRefresh then addon.OptionsRefresh() end end

SLASH_FOREVERLAZYBLESSINGS1 = "/fb"
SLASH_FOREVERLAZYBLESSINGS2 = "/pallyative"
if SlashCmdList then SlashCmdList["FOREVERLAZYBLESSINGS"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local db = addon.GetDB() or addon.InitDB()
    local _, class = UnitClass("player")
    if class == "PALADIN" and addon.ForeverLazyHere() and not db.toldQuiet then
        db.toldQuiet = true
        local line = "|cfff58cbaPallyative:|r " .. QUIET
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
    end
end)

-- the report window (/fb debug and /fb team) says my name too
local pendingWindow
function addon.WrapReportWindow()
    local show = addon.ReportWindow
    if not show or pendingWindow then return end
    pendingWindow = true
    addon.ReportWindow = function(title, lines)
        local out = {}
        for i, l in ipairs(lines) do out[i] = addon.Reword(l) end
        return show(addon.Reword(title), out)
    end
end
