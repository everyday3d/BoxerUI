-- What goes on top of the zone map: your waypoint and corpse, flight masters, docks, rares and townsfolk, zone levels on the
-- continent, a right-click list of the nearest places, the slide back to you, and the fade while you move or fight.
-- Every mark and label claims its own spot (B.MapClaim, in MinimapPanel.lua), so none is drawn over another.
-- Townsfolk and rares come from Questie's data; without Questie those are simply not there.
local ADDON, ns = ...
local B = ns.B

local ICON = "Interface\\Minimap\\Tracking\\"
local RAID = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local KINDS = {   -- in the order they get room
    { key = "Flight Master", icon = ICON .. "FlightMaster" },
    { key = "Dock", icon = "Interface\\Icons\\INV_Misc_Spyglass_02" },
    { key = "Rare", icon = RAID .. "1" },
    { key = "Innkeeper", icon = ICON .. "Innkeeper" },
    { key = "Repair", icon = ICON .. "Repair" },
    { key = "Mailbox", icon = ICON .. "Mailbox", object = true },
    { key = "Class Trainer", icon = ICON .. "Class" },
    { key = "Stable Master", icon = ICON .. "StableMaster" },
    { key = "Banker", icon = ICON .. "Banker" },
    { key = "Auctioneer", icon = ICON .. "Auctioneer" },
}
local LEVELS = {  -- by map, for when the game does not say
    [1411] = { 1, 10 }, [1412] = { 1, 10 }, [1413] = { 10, 25 }, [1416] = { 30, 40 }, [1417] = { 30, 40 }, [1418] = { 35, 45 },
    [1419] = { 45, 55 }, [1420] = { 1, 10 }, [1421] = { 10, 20 }, [1422] = { 51, 58 }, [1423] = { 53, 60 }, [1424] = { 20, 30 },
    [1425] = { 40, 50 }, [1426] = { 1, 10 }, [1427] = { 43, 50 }, [1428] = { 50, 58 }, [1429] = { 1, 10 }, [1430] = { 55, 60 },
    [1431] = { 18, 30 }, [1432] = { 10, 20 }, [1433] = { 15, 25 }, [1434] = { 30, 45 }, [1435] = { 35, 45 }, [1436] = { 10, 20 },
    [1437] = { 20, 30 }, [1438] = { 1, 10 }, [1439] = { 10, 20 }, [1440] = { 18, 30 }, [1441] = { 25, 35 }, [1442] = { 15, 27 },
    [1443] = { 30, 40 }, [1444] = { 40, 50 }, [1445] = { 35, 45 }, [1446] = { 40, 50 }, [1447] = { 45, 55 }, [1448] = { 48, 55 },
    [1449] = { 48, 55 }, [1451] = { 55, 60 }, [1452] = { 53, 60 },
}

function B.MapMarksOn() return B.DB().mapMarks ~= false end
function B.SetMapMarks(on) B.DB().mapMarks = on and true or false; B.ZoneMapUpdate() end
function B.MapFadeOn() return B.DB().mapFade ~= false end
function B.SetMapFade(on) B.DB().mapFade = on and true or false end

--------------------------------------------------------------------------------
-- Where things are
--------------------------------------------------------------------------------
local function Questie(name)
    local q = _G.QuestieLoader
    if not (q and q.ImportModule) then return nil end
    local ok, m = pcall(q.ImportModule, q, name)
    return ok and m or nil
end

local function Ids(key)
    local t = Questie("Townsfolk")
    local own = _G.Questie and _G.Questie.db and _G.Questie.db.char and _G.Questie.db.char.townsfolk
    return (t and t.townsfolk and t.townsfolk[key]) or (own and own[key])
end

-- every place one npc or object stands: fn(map, x, y, name) with x, y from 0 to 1
local function Spawns(id, object, fn)
    local db, zones = Questie("QuestieDB"), Questie("ZoneDB")
    if not (db and zones) then return end
    local query = object and db.QueryObjectSingle or db.QueryNPCSingle
    if not query then return end
    if not object then
        local friend = query(id, "friendlyToFaction")
        local mine = UnitFactionGroup and UnitFactionGroup("player") == "Horde" and "H" or "A"
        if friend and friend ~= "AH" and friend ~= mine then return end
    end
    local name = query(id, "name")
    for area, list in pairs(query(id, "spawns") or {}) do
        local map = zones:GetUiMapIdByAreaId(area)
        if map then
            for _, c in ipairs(list) do
                if c[1] and c[1] > 0 and c[2] and c[2] > 0 then fn(map, c[1] / 100, c[2] / 100, name); break end
            end
        end
    end
end

-- rares: a slow walk through Questie's creatures, once, a few hundred at a time
local rares, scanning = {}, false
local found = {}           -- map -> its points, built once
local function Scan()
    local db, zones = Questie("QuestieDB"), Questie("ZoneDB")
    if scanning or not (db and zones and db.NPCPointers and db.QueryNPCSingle and C_Timer and C_Timer.NewTicker) then return end
    scanning = true
    local ids = {}
    for id in pairs(db.NPCPointers) do ids[#ids + 1] = id end
    local at, ticker = 1, nil
    ticker = C_Timer.NewTicker(0.1, function()
        for i = at, math.min(#ids, at + 199) do
            pcall(function()
                local rank = db.QueryNPCSingle(ids[i], "rank")
                if rank == 2 or rank == 4 then
                    Spawns(ids[i], false, function(map, x, y, name)
                        rares[map] = rares[map] or {}
                        table.insert(rares[map], { x = x, y = y, name = (name or "Rare") .. " (rare)" })
                    end)
                end
            end)
        end
        at = at + 200
        if at > #ids then
            ticker:Cancel()
            for k in pairs(found) do found[k] = nil end
        end
    end)
end

local function Docks(map, out)
    local side = UnitFactionGroup and UnitFactionGroup("player") == "Horde" and "H" or "A"
    for _, d in ipairs(B.DOCKS or {}) do
        if d[1] == map and d[4]:find(side, 1, true) then
            local to = {}
            for i = 5, #d do to[#to + 1] = d[i]:match("^([^,]+)") end
            out[#out + 1] = { x = d[2] / 100, y = d[3] / 100, name = "To " .. table.concat(to, " and "), dock = d }
        end
    end
end

local function Points(map)
    if found[map] then return found[map] end
    local out, whole = {}, true
    for _, kind in ipairs(KINDS) do
        local list = {}
        if kind.key == "Dock" then Docks(map, list)
        elseif kind.key == "Rare" then for _, p in ipairs(rares[map] or {}) do list[#list + 1] = p end
        else
            local ids = Ids(kind.key)
            if not ids then whole = false end
            for _, id in pairs(ids or {}) do
                pcall(Spawns, id, kind.object, function(m, x, y, name)
                    if m == map then list[#list + 1] = { x = x, y = y, name = (name and name .. " - " or "") .. kind.key } end
                end)
            end
        end
        for _, p in ipairs(list) do p.icon = kind.icon; p.kind = kind.key; out[#out + 1] = p end
    end
    if whole then found[map] = out end       -- Questie still loading: ask again next time
    return out
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------
local marks, labels, used, written = {}, {}, 0, 0
local shown = {}           -- what can be pointed at: { x, y, r, text, dock }
local now = nil            -- the picture as last drawn
local waypoint             -- { map, x, y, name }

local function Mark(info, x, y, size, icon, text, dock, always)
    if x < 0 or x > info.vw or y < 0 or y > info.vh then return false end
    if not B.MapClaim(x, y, size, size) and not always then return false end
    used = used + 1
    local m = marks[used]
    if not m then
        m = info.view:CreateTexture(nil, "OVERLAY", nil, 4)
        m:AddMaskTexture(info.view.mask)
        marks[used] = m
    end
    m:SetTexture(icon)
    m:SetSize(size, size)
    m:ClearAllPoints()
    m:SetPoint("CENTER", info.view, "TOPLEFT", x, -y)
    m:Show()
    shown[#shown + 1] = { x = x, y = y, r = size / 2 + 2, text = text, dock = dock }
    return true
end

local function At(info, px, py) return px * info.spanW - info.ox, py * info.spanH - info.oy end

local function Corpse(map)
    local get = C_DeathInfo and C_DeathInfo.GetCorpseMapPosition
    local pos = get and UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") and get(map)
    if pos then return pos:GetXY() end
end

local function Continent(map)
    local i = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    return i and i.mapType == 2
end

local function Range(map)
    if C_Map.GetMapLevels then
        local ok, low, high = pcall(C_Map.GetMapLevels, map)
        if ok and low and low > 0 then return low, high end
    end
    local r = LEVELS[map]
    if r then return r[1], r[2] end
end

local function Levels(info)
    if not (C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap) then return end
    local mine = UnitLevel and UnitLevel("player") or 1
    for _, child in ipairs(C_Map.GetMapChildrenInfo(info.map, 3) or {}) do
        local low, high = Range(child.mapID)
        local l, r, t, b = C_Map.GetMapRectOnMap(child.mapID, info.map)
        if low and l then
            local x, y = At(info, (l + r) / 2, (t + b) / 2)
            local text = low .. "-" .. high
            local w, h = #text * 6 + 2, 11
            if x - w / 2 >= 0 and x + w / 2 <= info.vw and y >= 0 and y <= info.vh and B.MapClaim(x, y, w, h) then
                written = written + 1
                local f = labels[written]
                if not f then
                    f = info.view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    if f.SetFont and STANDARD_TEXT_FONT then f:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE") end
                    labels[written] = f
                end
                f:SetText(text)
                if low > mine + 4 then f:SetTextColor(1, 0.25, 0.2)            -- well above you
                elseif low > mine then f:SetTextColor(1, 0.6, 0.2)
                elseif high >= mine - 4 then f:SetTextColor(1, 0.9, 0.3)
                else f:SetTextColor(0.6, 0.6, 0.6) end
                f:ClearAllPoints(); f:SetPoint("CENTER", info.view, "TOPLEFT", x, -y)
                f:Show()
                shown[#shown + 1] = { x = x, y = y, r = w / 2, text = child.name .. " (" .. text .. ")" }
            end
        end
    end
end

-- first: what must be seen (waypoint, corpse). Then MinimapPanel places the addon marks, then the rest come.
function B.MapExtras(info, rest)
    now = info
    if not rest then
        used, written = 0, 0
        for i = #shown, 1, -1 do shown[i] = nil end
        if waypoint and waypoint.map == info.map then
            local x, y = At(info, waypoint.x, waypoint.y)
            -- off the picture: it waits at the edge, on the side it lies
            x, y = math.max(10, math.min(info.vw - 10, x)), math.max(10, math.min(info.vh - 10, y))
            Mark(info, x, y, 16, RAID .. "4", waypoint.name, nil, true)
        end
        local cx, cy = Corpse(info.map)
        if cx then local x, y = At(info, cx, cy); Mark(info, x, y, 16, RAID .. "8", "Your corpse", nil, true) end
        return
    end
    if B.MapMarksOn() then
        if Continent(info.map) then
            Levels(info)
        else
            Scan()
            for _, p in ipairs(Points(info.map)) do
                local x, y = At(info, p.x, p.y)
                Mark(info, x, y, 13, p.icon, p.name, p.dock)
            end
        end
    end
    for i = used + 1, #marks do marks[i]:Hide() end
    for i = written + 1, #labels do labels[i]:Hide() end
end

--------------------------------------------------------------------------------
-- Waypoints and the nearest places
--------------------------------------------------------------------------------
function B.MapWaypoint(map, x, y, name)
    waypoint = { map = map, x = x, y = y, name = name }
    local c = _G.ForeverLazyCompass
    if c and c.AddPin then c.AddPin(map, x, y, name)
    elseif C_Map.SetUserWaypoint and UiMapPoint then pcall(function() C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y)) end) end
    B.ZoneMapUpdate()
end

local function World(map, x, y)
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if ok and pos then return continent, pos.x, pos.y end
end

function B.MapNearest(kind)
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local here, mx, my = World(map, pos:GetXY())
    if not here then return end
    local best
    for _, id in pairs(Ids(kind.key) or {}) do
        pcall(Spawns, id, kind.object, function(m, x, y, name)
            local c, wx, wy = World(m, x, y)
            if c == here then
                local d = math.sqrt((wx - mx) ^ 2 + (wy - my) ^ 2)
                if not best or d < best.d then best = { d = d, map = m, x = x, y = y, name = name or kind.key } end
            end
        end)
    end
    if not best then
        if B.Print then B.Print("no " .. kind.key:lower() .. " found on this continent (this needs Questie)") end
        return
    end
    B.MapWaypoint(best.map, best.x, best.y, best.name)
    local s = math.floor(best.d / 7 + 0.5)
    if B.Print then B.Print(string.format("%s: %s, %d yards, about %d:%02d on foot. It is on your compass.", kind.key, best.name, best.d, math.floor(s / 60), s % 60)) end
    return best
end

local menu
local function Menu()
    if not menu then
        menu = CreateFrame("Frame", "BoxerUIMapMenu", UIParent, "BackdropTemplate")
        menu:SetFrameStrata("DIALOG")
        menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        menu:SetBackdropColor(0.04, 0.04, 0.06, 0.95)
        menu:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        menu:EnableMouse(true)
        menu:SetClampedToScreen(true)
        local rows = { { text = "Back to me", run = function() B.ZoneRecentre() end } }
        for _, kind in ipairs(KINDS) do
            if kind.key ~= "Dock" and kind.key ~= "Rare" then
                rows[#rows + 1] = { text = "Nearest " .. kind.key:lower(), run = function() B.MapNearest(kind) end }
            end
        end
        for i, row in ipairs(rows) do
            local b = CreateFrame("Button", nil, menu)
            b:SetSize(160, 17)
            b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 17)
            local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            t:SetPoint("LEFT", 4, 0); t:SetText(row.text)
            b:SetScript("OnEnter", function() t:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]) end)
            b:SetScript("OnLeave", function() t:SetTextColor(1, 1, 1) end)
            b:SetScript("OnClick", function() menu:Hide(); row.run() end)
        end
        menu:SetSize(168, #rows * 17 + 8)
        -- goes by itself once the mouse has been off it for a moment
        local away = 0
        menu:SetScript("OnUpdate", function(self, dt)
            if self.IsMouseOver and self:IsMouseOver() then away = 0 else away = away + (dt or 0) end
            if away > 1.2 then away = 0; self:Hide() end
        end)
    end
    local x, y = GetCursorPosition()
    local es = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x / es + 6, y / es + 6)
    menu:Show()
end

local function CursorIn(view)
    local x, y = GetCursorPosition()
    local es = view:GetEffectiveScale()
    local l, t = view:GetLeft(), view:GetTop()
    if not (l and t) then return end
    return x / es - l, t - y / es
end

function B.ZoneClick(button)
    if button == "RightButton" then Menu(); return end
    if button == "LeftButton" and IsControlKeyDown and IsControlKeyDown() and now then
        local x, y = CursorIn(now.view)
        if x then B.MapWaypoint(now.map, (x + now.ox) / now.spanW, (y + now.oy) / now.spanH, "Waypoint") end
    end
end

--------------------------------------------------------------------------------
-- Dungeon routes: in a dungeon, Forever Dungeon Routes (by Checkov23) shows a small map with its routes, bosses and floors.
-- With the corner panel on, that small map stands where the minimap was. Nothing of theirs is copied or changed: only
-- where their window sits, and it goes back to where you had it when this is unticked.
--------------------------------------------------------------------------------
function B.RoutesOn() return B.DB().mapRoutes ~= false end
function B.SetMapRoutes(on) B.DB().mapRoutes = on and true or false; B.RoutesDock() end

local function PutBack(mini)
    local g = _G.ForeverDungeonRoutesDB and _G.ForeverDungeonRoutesDB.mini
    mini:ClearAllPoints()
    if g and g.point then mini:SetPoint(g.point, UIParent, g.relativePoint or g.point, g.x or 0, g.y or 0)
    else mini:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -240) end
    mini:SetSize((g and g.width) or 300, (g and g.height) or 220)
end

function B.RoutesDock()
    local mini, panel = _G.ForeverDungeonRoutesMini, _G.BoxerUIMinimapPanel
    local k = B.MinimapPanelScale()
    local want = B.RoutesOn() and k and panel and panel:IsShown() and mini and mini:IsShown() and true or false
    if want then
        B.RoutesDocked = true
        local _, to = mini:GetPoint(1)
        if to ~= panel or mini.boxerK ~= k then
            mini.boxerK = k
            mini:ClearAllPoints()
            -- under the zone's name and clock, over the button row
            mini:SetPoint("TOPLEFT", panel, "TOPLEFT", 30 * k, -48 * k)
            mini:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -6 * k, -250 * k)
        end
        B.MinimapBlank(true)
    elseif B.RoutesDocked then
        B.RoutesDocked = false
        if mini and not B.RoutesOn() then PutBack(mini) end
        B.MinimapBlank(false)
    end
end

--------------------------------------------------------------------------------
-- Pointing, sliding back, fading
--------------------------------------------------------------------------------
local tipped
local function Point(view)
    local over
    if view.IsMouseOver and view:IsMouseOver() and GetCursorPosition then
        local x, y = CursorIn(view)
        if x then
            for _, s in ipairs(shown) do
                if math.abs(s.x - x) <= s.r and math.abs(s.y - y) <= s.r then over = s; break end
            end
        end
    end
    if over and GameTooltip then
        GameTooltip:SetOwner(view, "ANCHOR_LEFT")
        GameTooltip:SetText(over.text or "")
        if over.dock and B.TransportTime then
            for i = 5, #over.dock do
                local state, secs = B.TransportTime(over.dock[1], over.dock[i])
                if state then
                    GameTooltip:AddLine(string.format("%s in %s", state == "dock" and "Leaves" or "Arrives", B.TransportClock(secs)), 1, 1, 1)
                end
            end
        end
        GameTooltip:Show()
        tipped = true
    elseif tipped then
        tipped = false
        if GameTooltip then GameTooltip:Hide() end
    end
end

local RETURN = 8      -- seconds left alone before the picture slides back to you
function B.ZoneSlide(view)
    local look, x, y = B.ZoneLooking()
    if not (look or x) or (view.IsMouseOver and view:IsMouseOver()) then return end
    if not GetTime or GetTime() - B.ZoneTouched() < RETURN then return end
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if look or not pos then
        B.ZoneRecentre()
        if look then B.SetZoneZoom(2) end
        return
    end
    local px, py = pos:GetXY()
    local nx, ny = x + (px - x) * 0.12, y + (py - y) * 0.12
    if math.abs(nx - px) < 0.004 and math.abs(ny - py) < 0.004 then B.ZoneRecentre() else B.ZonePan(nx, ny) end
end

local alpha = 1
function B.MapFadeStep(dt)
    local panel, view, mm = _G.BoxerUIMinimapPanel, _G.BoxerUIZoneMap, _G.Minimap
    if not (panel and mm) then return end
    local want = 1
    if B.MapFadeOn() and B.MapPanelOn() and not (panel.IsMouseOver and panel:IsMouseOver()) then
        if UnitAffectingCombat and UnitAffectingCombat("player") then want = 0.35
        elseif GetUnitSpeed and GetUnitSpeed("player") > 0 then want = 0.55 end
    end
    if alpha == want then return end
    local step = (dt or 0) * 2
    alpha = want > alpha and math.min(want, alpha + step) or math.max(want, alpha - step)
    panel:SetAlpha(alpha)
    local big = view and view.IsShown and view:IsShown()
    if view then view:SetAlpha(alpha) end
    if not (big or B.RoutesDocked) then mm:SetAlpha(alpha) end
end

local f = CreateFrame("Frame")
local since = 0
f:SetScript("OnUpdate", function(_, dt)
    B.MapFadeStep(dt)
    since = since + (dt or 0)
    if since < 0.05 then return end
    since = 0
    B.RoutesDock()
    local view = _G.BoxerUIZoneMap
    if view and view.IsShown and view:IsShown() then
        B.ZoneSlide(view)
        Point(view)
    elseif tipped then tipped = false; if GameTooltip then GameTooltip:Hide() end end
end)

-- a zone well above you says so as you walk in
f:SetScript("OnEvent", function()
    if not (B.ZoneMapOn and B.ZoneMapOn()) then return end
    local map = C_Map.GetBestMapForUnit("player")
    local low, high
    if map then low, high = Range(map) end
    if low and UnitLevel("player") < low - 4 and UIErrorsFrame then
        UIErrorsFrame:AddMessage(string.format("Careful: this zone is level %d-%d", low, high), 1, 0.3, 0.2)
    end
end)
pcall(f.RegisterEvent, f, "ZONE_CHANGED_NEW_AREA")
