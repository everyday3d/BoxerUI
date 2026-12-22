-- Made from Cubbyhole\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Cubbyhole: settings, printing and /cubby. Box.lua is the button and the box itself.
-- With BoxerUI's own button box switched on, or OneForAll collecting minimap buttons, that one holds the buttons and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('Cubbyhole', 'cubbyhole') then return end
host.mods = host.mods or {}
host.mods.Cubbyhole = host.mods.Cubbyhole or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Cubbyhole
local addon = {}
ns.addon = addon

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say("|cffe6b84dCubbyhole:|r " .. tostring(msg)) end

local db
function addon.InitDB()
    CubbyholeDB = CubbyholeDB or {}
    CubbyholeDB.settings = CubbyholeDB.settings or {}
    db = CubbyholeDB.settings
    return db
end
function addon.GetDB() return db end

local QUIET = "Another button box has the buttons (BoxerUI's or OneForAll's), so Cubbyhole is staying out of the way."
local HELP = "/cubby opens or closes the box. Also: /cubby options, /cubby lock, /cubby close, /cubby reset"

-- BoxerUI's box is on the screen, or OneForAll's "Collect minimap buttons" bar is (its button is the "1")
local function Showing(frame) return frame ~= nil and frame.IsShown ~= nil and frame:IsShown() and true or false end
function addon.Elsewhere()
    return Showing(_G.ForeverLazyButtonBox) or Showing(_G.OneForAllMinimapCollector)
end
addon.QUIET = QUIET

local function Command(msg)
    if not db then addon.InitDB() end
    local cmd = (msg or ""):gsub("%s+", ""):lower()
    if cmd == "options" or cmd == "settings" then
        if addon.OpenOptions then addon.OpenOptions() end
    elseif addon.Elsewhere() then
        addon.Print(QUIET)
    elseif cmd == "" then
        if addon.Toggle then addon.Toggle() end
    elseif cmd == "lock" then
        db.lock = not db.lock or nil; addon.Print(db.lock and "locked in place" or "unlocked: drag the button where you want it")
    elseif cmd == "close" then
        db.close = not db.close or nil; addon.Print(db.close and "the box closes when the mouse leaves it" or "the box stays open until you click")
    elseif cmd == "reset" then
        if addon.Reset then addon.Reset() end
    else
        addon.Print(HELP)
    end
end
addon.Command = Command

SLASH_CUBBYHOLE1 = "/cubby"
SLASH_CUBBYHOLE2 = "/cubbyhole"
if SlashCmdList then SlashCmdList["CUBBYHOLE"] = Command end
