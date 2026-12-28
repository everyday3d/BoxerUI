-- A flight path you haven't learned, in the zone you're in: a small box says so, and "Show me" puts it on the compass.
-- This client lists every flight path as found, learned or not, so what you know is taken from the flight masters'
-- own maps: until this character has opened one on a continent, I say nothing about that continent.
local ADDON, ns = ...
local B = ns.B

local LEARNED = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }
local told = {}      -- zones already spoken about since logging in
local box

function B.FlightAlertOn() return B.DB().flightAlert ~= false end
function B.SetFlightAlert(on)
    B.DB().flightAlert = on and true or false
    if not on and box then box:Hide() end
    if on then told = {}; B.FlightCheck() end
end

local function Mine()
    local db = B.DB()
    db.flights = db.flights or {}
    local who = tostring(UnitName and UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName())
    db.flights[who] = db.flights[who] or { known = {}, seen = {} }
    return db.flights[who]
end

-- the zone itself, never the continent: just after a loading screen the game can answer with the whole continent, and
-- that lists every flight path there is
local function Zone()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    for _ = 1, 8 do
        local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        if not info or (info.mapType or 0) < 3 then return nil end
        if info.mapType == 3 then return map, info.name end
        map = info.parentMapID
    end
end

-- a zone's map is a rectangle that takes in some of its neighbours: the flight path's own name says where it is
-- ("Morgan's Vigil, Burning Steppes"; a city by its own name, "Stormwind, Elwynn")
local function InZone(name, zone)
    local place, land = name:match("^(.-), (.+)$")
    if not (place and zone) then return true end
    return zone:find(land, 1, true) == 1 or zone:find(place, 1, true) == 1
end

local function Continent(map)
    for _ = 1, 8 do
        local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        if not info then return nil end
        if info.mapType == 2 then return map end
        map = info.parentMapID
    end
end

-- the flight masters of my side standing in this zone: { name, x, y }
local function Here(map)
    local out = {}
    if not (map and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return out end
    local ok, list = pcall(C_TaxiMap.GetTaxiNodesForMap, map)
    if not (ok and type(list) == "table") then return out end
    local side = UnitFactionGroup and UnitFactionGroup("player")
    local theirs = side == "Alliance" and 1 or side == "Horde" and 2 or nil       -- the game: 0 both, 1 Horde, 2 Alliance
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    for _, n in ipairs(list) do
        local x, y
        if n.position then x, y = n.position:GetXY() end
        if n.name and x and x > 0 and x < 1 and y > 0 and y < 1 and n.faction ~= theirs
            and not n.name:find("^Transport") and not n.name:find("^Quest") and InZone(n.name, info and info.name) then
            out[#out + 1] = { name = n.name, x = x, y = y }
        end
    end
    return out
end

local function Away(map, f)
    local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return 0 end
    local x, y = pos:GetXY()
    return (f.x - x) ^ 2 + (f.y - y) ^ 2
end

-- those not learned yet, the nearest first; nothing while I don't know what you have on this continent
function B.FlightMissing()
    local map = Zone()
    local out = {}
    local land = map and Continent(map)
    local mine = Mine()
    if not (land and mine.seen[land]) then return out, map end
    for _, f in ipairs(Here(map)) do
        if not mine.known[f.name] then out[#out + 1] = f end
    end
    table.sort(out, function(a, b) return Away(map, a) < Away(map, b) end)
    return out, map
end

-- a flight path's pin on the compass is for its own zone: gone once you are in another, or have learned it. A city is a
-- zone of its own inside the one the path is named for, so the name counts too
local PIN = "^Flight path: (.+)$"
function B.FlightUnpin()
    local map, zone = Zone()
    local tn = ns.mods and ns.mods.TrueNorth
    local addon = tn and tn.addon
    if not (map and addon and addon.Pins and addon.GetDB) then return end
    local known, gone = Mine().known, {}
    for _, pin in ipairs(addon.GetDB().pins or {}) do
        local name = type(pin.name) == "string" and pin.name:match(PIN)
        if name then
            local here = pin.map == map or (name:find(", ", 1, true) and InZone(name, zone))
            if known[name] or not here then gone[#gone + 1] = pin end
        end
    end
    for _, pin in ipairs(gone) do addon.Pins.Remove(pin, true) end
end

-- a flight master's map is up: what it lets me fly to is what I know
function B.FlightScan()
    if not (NumTaxiNodes and TaxiNodeName and TaxiNodeGetType) then return end
    local mine, any = Mine(), false
    for i = 1, NumTaxiNodes() do
        local name = TaxiNodeName(i)
        if name and LEARNED[TaxiNodeGetType(i)] then mine.known[name], any = true, true end
    end
    local land = Continent(Zone())
    if any and land then mine.seen[land] = true end
    if box and box:IsShown() and #B.FlightMissing() == 0 then box:Hide() end
    B.FlightUnpin()
end

-- "New flight path discovered!": it is the one I'm standing next to
function B.FlightLearned()
    local map = Zone()
    local best, d
    for _, f in ipairs(Here(map)) do
        local away = Away(map, f)
        if not d or away < d then best, d = f, away end
    end
    if best then Mine().known[best.name] = true end
    if box then box:Hide() end
    B.FlightUnpin()
end

local function Box()
    if box then return box end
    local c = BoxerUIAccent
    box = CreateFrame("Frame", "BoxerUIFlightAlert", UIParent)
    box:SetSize(360, 96); box:SetPoint("TOP", 0, -140)
    box:SetFrameStrata("HIGH"); box:EnableMouse(true)
    local edge = box:CreateTexture(nil, "BACKGROUND", nil, -8)
    edge:SetAllPoints(); edge:SetColorTexture(c[1], c[2], c[3], 0.7)
    local back = box:CreateTexture(nil, "BACKGROUND", nil, -7)
    back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1); back:SetColorTexture(0.05, 0.07, 0.11, 0.95)
    if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back, edge) end
    edge:SetColorTexture(c[1], c[2], c[3], 0.7)
    back:SetColorTexture(0.05, 0.07, 0.11, 0.95)
    box.words = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    box.words:SetPoint("TOP", 0, -14); box.words:SetWidth(336)
    local show = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    show:SetSize(120, 24); show:SetPoint("BOTTOMLEFT", 40, 12); show:SetText("Show me")
    show:SetScript("OnClick", function()
        local f = box.path
        if f and B.MapWaypoint then
            B.MapWaypoint(box.map, f.x, f.y, "Flight path: " .. f.name)
            if B.Print then B.Print("flight path " .. f.name .. " is on your compass") end
        end
        box:Hide()
    end)
    local no = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    no:SetSize(120, 24); no:SetPoint("BOTTOMRIGHT", -40, 12); no:SetText("Not now")
    no:SetScript("OnClick", function() box:Hide() end)
    box:Hide()
    return box
end

function B.FlightCheck()
    B.FlightUnpin()
    if not B.FlightAlertOn() then return end
    if (InCombatLockdown and InCombatLockdown()) or (IsInInstance and IsInInstance())
        or (UnitOnTaxi and UnitOnTaxi("player")) then return end
    local missing, map = B.FlightMissing()
    if #missing == 0 then if box then box:Hide() end return end
    if told[map] then return end
    told[map] = true
    local f = Box()
    f.path, f.map = missing[1], map
    f.words:SetText("A flight path here you haven't learned:\n|cff59ff73" .. missing[1].name .. "|r"
        .. (#missing > 1 and ("  (and " .. (#missing - 1) .. " more)") or ""))
    f:Show()
end

-- only once you have stayed: passing through a corner of a zone says nothing
local function Settle(was, tries)
    C_Timer.After(6, function()
        local now = Zone()
        if now and now == was then B.FlightCheck()
        elseif tries > 0 then Settle(now, tries - 1) end
    end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "TAXIMAP_OPENED", "UI_INFO_MESSAGE", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, _, message)
    if event == "TAXIMAP_OPENED" then B.FlightScan()
    elseif event == "UI_INFO_MESSAGE" then
        if ERR_NEWTAXIPATH and message == ERR_NEWTAXIPATH then B.FlightLearned() end
    else
        -- a box about the zone you just left goes at once, in a dungeon or on a flight path too
        if box and box:IsShown() and box.map ~= Zone() then box:Hide() end
        if C_Timer and C_Timer.After then Settle(Zone(), 2) end
    end
end)
