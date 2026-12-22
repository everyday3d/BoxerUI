-- Made from LazyRider\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- LazyRider: what the shared files stand on (settings, printing, /rider).
-- Carrot.lua (the riding set itself) is shared with BoxerUI and expects ns.addon.
-- With BoxerUI installed, its own riding set is in charge and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('LazyRider', 'lazyrider') then return end
host.mods = host.mods or {}
host.mods.LazyRider = host.mods.LazyRider or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.LazyRider
local addon = {}
ns.addon = addon

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say("|cffd9a441Riding set:|r " .. tostring(msg)) end

local db
function addon.InitDB()
    LazyRiderDB = LazyRiderDB or {}
    LazyRiderDB.settings = LazyRiderDB.settings or {}
    db = LazyRiderDB.settings
    return db
end
function addon.GetDB() return db end

local QUIET = "Another of our addons is installed, so it looks after your riding set (/boxer options, Bags and items, Riding). The riding set is staying out of the way."
local HELP = "/rider opens your riding set. Also: /rider on, /rider off, /rider mount (your class mount quest), /rider options"

local function Command(msg)
    if not db then addon.InitDB() end
    local cmd = (msg or ""):gsub("%s+", ""):lower()
    -- class mount notes are LazyRider's own, so they work beside BoxerUI too
    if cmd == "mount" and addon.MountNotes then addon.MountNotes(true); return end
    if addon.RideElsewhere and addon.RideElsewhere() then addon.Print(QUIET); return end
    if cmd == "" then
        if addon.RideWindow then addon.RideWindow() end
    elseif cmd == "on" then
        db.autoCarrot = true; addon.Print("you will change into your riding set when you mount")
    elseif cmd == "off" then
        db.autoCarrot = false; addon.Print("off: your gear is left as it is")
    elseif (cmd == "options" or cmd == "settings") and addon.OpenOptions then
        addon.OpenOptions()
    else
        addon.Print(HELP)
    end
end
addon.Command = Command

SLASH_LAZYRIDER1 = "/rider"
SLASH_LAZYRIDER2 = "/rider"
if SlashCmdList then SlashCmdList["LAZYRIDER"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local settings = db or addon.InitDB()
    if addon.RideElsewhere and addon.RideElsewhere() and not settings.toldQuiet then
        settings.toldQuiet = true
        addon.Print(QUIET)
    end
end)
