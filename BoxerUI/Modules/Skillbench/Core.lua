-- Made from Skillbench\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Skillbench: what the shared files stand on (saved data, printing, finding things, /skillbench).
-- SkillData, SkillUp, SkillSeen and SkillUpUI are shared with BoxerUI and expect ns.addon and ns.api.
-- Beside BoxerUI this addon is the planner: BoxerUI's own copy steps aside (and /boxer skillup hands over to /sb).
local ADDON, host = ...
if host.B.ModuleSkip('Skillbench', 'skillbench') then return end
host.mods = host.mods or {}
host.mods.Skillbench = host.mods.Skillbench or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Skillbench
local addon = {}
ns.addon = addon
ns.L = function(s) return s end

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say("|cffd9a441Skillbench:|r " .. tostring(msg)) end

-- (addon.skillQuiet stays nil here: the shared files only go quiet inside BoxerUI)

local db
function addon.InitDB()
    SkillbenchDB = SkillbenchDB or {}
    db = SkillbenchDB
    return db
end
function addon.GetDB() return db end
function addon.GetRoot() if not db then addon.InitDB() end return db end        -- what the planner remembers is kept here, for the whole account

--------------------------------------------------------------------------------
-- What BoxerUI gives the shared files, done here on the game's own calls
--------------------------------------------------------------------------------
local api = {}
ns.api = api

-- where I stand on this zone's map (0 to 1) and which map it is
api.hbd = {
    GetPlayerZonePosition = function()
        if not (C_Map and C_Map.GetBestMapForUnit) then return end
        local map = C_Map.GetBestMapForUnit("player")
        if not map then return end
        local pos = C_Map.GetPlayerMapPosition(map, "player")
        if not pos then return end
        local x, y = pos:GetXY()
        if not x or (x == 0 and y == 0) then return end
        return x, y, map
    end,
}

-- Questie, when it is installed: who sells and who drops an item
local QDB
local function Questie()
    if QDB then return QDB end
    local loader = _G.QuestieLoader
    if loader and loader.ImportModule then
        local ok, db = pcall(loader.ImportModule, loader, "QuestieDB")
        if ok and db and db.QueryItemSingle and db.QueryNPCSingle then QDB = db end
    end
    return QDB
end
function api.QuestieReady() return Questie() and QDB.ItemPointers and true or false end
function api.GetQuestie() return Questie() end

-- an arrow to a place: TomTom if the player has it, else the game's own map pin
function addon:AddWaypointZone(map, zx, zy, name)
    name = name or "Skillbench"
    if _G.TomTom and TomTom.AddWaypoint then
        pcall(TomTom.AddWaypoint, TomTom, map, zx, zy, { title = name, persistent = false, minimap = true, world = true })
        addon.Print("waypoint set: " .. name .. " (TomTom)")
        return
    end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local ok = pcall(function()
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, zx, zy))
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
        end)
        if ok then addon.Print("map pin set: " .. name); return end
    end
    addon.Print(string.format("%s: open your map, around %.1f, %.1f", name, zx * 100, zy * 100))
end

--------------------------------------------------------------------------------
-- The command
--------------------------------------------------------------------------------
local HELP = "/skillbench (or /sb) opens the planner. Also: find <recipe>, where <number>, list, <profession> [skill goal], debug"

local function Command(msg)
    if not db then addon.InitDB() end
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if msg:lower() == "help" or msg == "?" then addon.Print(HELP); return end
    if addon.HandleExtraCommand and addon:HandleExtraCommand("skillup", msg) then return end
    addon.Print(HELP)
end
addon.Command = Command

SLASH_SKILLBENCH1 = "/skillbench"
SLASH_SKILLBENCH2 = "/skillup"
SLASH_SKILLBENCH3 = "/sb"
if SlashCmdList then SlashCmdList["SKILLBENCH"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" and arg == ADDON then addon.InitDB() end
end)
