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
        if cx then
            local x, y = At(info, cx, cy)
            Mark(info, x, y, 18, B.DeathArtOn and B.DeathArtOn() and "Interface\\AddOns\\BoxerUI\\media\\death_grave" or RAID .. "8", "Your corpse", nil, true)
        end
        if B.HealerMarks then B.HealerMarks(info, At, Mark) end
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
        menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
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

-- the corner panel, or the map's tab on the lower right panel when that is where the minimap lives
function B.RoutesDock()
    local mini = _G.ForeverDungeonRoutesMini
    local low = B.MapLowOn and B.MapLowOn() or false
    local panel, k
    if low then panel = B.MapTabOpen() and _G.BoxerUIRightPanel
    else k = B.MinimapPanelScale(); panel = k and _G.BoxerUIMinimapPanel end
    local want = B.RoutesOn() and panel and panel:IsShown() and mini and mini:IsShown() and true or false
    -- the meter has the lower panel: their map waits off the screen with the minimap, not in the middle of it. It is moved
    -- and not hidden, so showing and closing it stays theirs
    local away = low and not B.MapTabOpen() and B.RoutesOn() and mini and mini:IsShown() and true or false
    if B.RoutesParked and not (want or away) then
        B.RoutesParked = false
        if mini then
            if mini.SetClampedToScreen then mini:SetClampedToScreen(true) end
            PutBack(mini)
        end
    end
    if away then
        if B.RoutesDocked then
            B.RoutesDocked = false
            if _G.Minimap then _G.Minimap:SetAlpha(1) end
        end
        B.RoutesParked = true
        -- their own place for it is on the screen too, so what it hangs from says nothing: they put it back on entering
        -- a dungeon, and it stood in the middle of the screen
        local _, to, corner, x = mini:GetPoint(1)
        if to ~= UIParent or corner ~= "BOTTOMRIGHT" or x ~= 2000 then
            if mini.SetClampedToScreen then mini:SetClampedToScreen(false) end
            mini:ClearAllPoints()
            mini:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 2000, -2000)
        end
    elseif want then
        B.RoutesParked = false
        B.RoutesDocked, B.RoutesLow = true, low
        if mini.SetClampedToScreen then mini:SetClampedToScreen(false) end
        local tall
        if low then local _, _, w = B.PanelRect("right"); tall = math.floor((w - 20) * 0.39) end
        local size = low and ("low" .. tall) or k
        local _, to = mini:GetPoint(1)
        if to ~= panel or mini.boxerK ~= size then
            mini.boxerK = size
            mini:ClearAllPoints()
            if low then
                -- over the map's picture, above the zone's name and the buttons
                mini:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -42)
                mini:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -8, 52)
            else
                -- under the zone's name and clock, over the button row
                mini:SetPoint("TOPLEFT", panel, "TOPLEFT", 30 * k, -48 * k)
                mini:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -6 * k, -250 * k)
            end
        end
        if not low then B.MinimapBlank(true)
        elseif _G.Minimap then _G.Minimap:SetAlpha(0) end
    elseif B.RoutesDocked then
        B.RoutesDocked = false
        if mini and mini.SetClampedToScreen then mini:SetClampedToScreen(true) end
        -- off the lower panel back to where you had it
        if mini and (B.RoutesLow or not B.RoutesOn()) then PutBack(mini) end
        if not B.RoutesLow then B.MinimapBlank(false)
        elseif _G.Minimap then _G.Minimap:SetAlpha(1) end
    end
end

--------------------------------------------------------------------------------
-- Tucking the panel away: it slides off the right edge and comes out when the mouse goes to that corner. A small tab stays
-- at the edge; click it to keep the panel out, click again to let it tuck.
--------------------------------------------------------------------------------
local off, away, handle = 0, 0, nil        -- off: how far out of sight, in screen units
function B.MapTuckOn() return B.DB().mapTuck == true end
function B.MapTuckOffset() return off end
function B.SetMapTuck(on)
    B.DB().mapTuck = on and true or false
    if on then B.DB().mapPinned = false; if not B.MapPanelOn() then B.SetMapPanel(true) end end
    away = 0
end

local function Near(k, out)
    if not GetCursorPosition then return false end
    local x, y = GetCursorPosition()
    local es = UIParent:GetEffectiveScale()
    x, y = x / es, y / es
    local wide = out and (324 * k + 30) or 26
    return x >= UIParent:GetRight() - wide and y >= UIParent:GetTop() - (327 * k + (out and 30 or 0))
end

local function Handle(panel, k, shown)
    if not shown then if handle then handle:Hide() end return end
    if not handle then
        handle = CreateFrame("Button", "BoxerUIMapTab", UIParent)
        B.UnderWindows(handle)
        local back = handle:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints(); if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back) end back:SetColorTexture(0.04, 0.05, 0.09, 0.93)
        handle.line = handle:CreateTexture(nil, "OVERLAY")
        handle.line:SetPoint("TOPLEFT"); handle.line:SetPoint("BOTTOMLEFT"); handle.line:SetWidth(2)
        handle:SetScript("OnClick", function() B.DB().mapPinned = not B.DB().mapPinned; away = 0 end)
    end
    local c = BoxerUIAccent
    handle.line:SetColorTexture(c[1], c[2], c[3], B.DB().mapPinned and 1 or 0.55)
    handle:SetSize(9, 48)
    handle:ClearAllPoints()
    handle:SetPoint("RIGHT", panel, "LEFT", 0, 40 * k)        -- rides on the panel, so tucked it sits at the screen's edge
    handle:Show()
end

function B.MapTuckStep(dt)
    local panel = _G.BoxerUIMinimapPanel
    local k = B.MinimapPanelScale()
    local live = panel and k and panel:IsShown() and true or false
    local tuck = live and B.MapTuckOn()
    Handle(panel, k, tuck)
    local want = 0
    if tuck and not B.DB().mapPinned then
        local menu = _G.BoxerUIMapMenu
        if Near(k, off < 324 * k - 1) or (menu and menu.IsShown and menu:IsShown()) then away = 0 else away = away + (dt or 0) end
        if away > 1.2 then want = 324 * k end
    end
    if off == want then return end
    -- never the panel without its map: if the game will not let the map move in this fight, both stay where they are
    local box = _G.MinimapCluster and _G.MinimapCluster.MinimapContainer
    if InCombatLockdown and InCombatLockdown() and box and box.IsProtected and box:IsProtected() then return end
    local step = (dt or 0) * 1600
    off = want > off and math.min(want, off + step) or math.max(want, off - step)
    if not panel then return end
    panel:ClearAllPoints(); panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", off, 0)
    if B.MinimapCorner then B.MinimapCorner() end
end

--------------------------------------------------------------------------------
-- The lower right panel (meter or map tab) tucks off the right edge the same way. Everything on it is placed from the
-- panel or from B.PanelRect("right"), which carries the offset. In a fight it is out and stays out: the hearthstone on it
-- is a locked button, so nothing it hangs from may move then.
--------------------------------------------------------------------------------
local roff, raway, grip = 0, 0, nil
local ON_ROW = { "BoxerUIMenuButton", "BoxerUIBagButton", "BoxerUI_Button", "BoxerUISettingsButton", "BoxerUIFriendsButton",
    "BoxerUIDurabilityButton", "BoxerUIFeedButton", "BoxerUIThreatButton", "CubbyholeButton" }
-- Two ways out of the way, one at a time: slide off the edge, or stay put and go faint (Fade.lua does that). Either switch
-- puts the small tab on the panel, and the tab overrides them: pinned it fades, not pinned it slides. The switches follow.
function B.RightTuckOn() return B.DB().rightTuck == true end
function B.RightTuckOffset() return roff end
function B.SetRightTuck(on)
    B.DB().rightTuck = on and true or false
    if on then B.DB().rightDim = false end
    raway = 0
end
function B.RightDimOn() return B.DB().rightDim == true end
function B.SetRightDim(on)
    B.DB().rightDim = on and true or false
    if on then B.DB().rightTuck = false end
    raway = 0
end
-- the mouse on the panel where it is, or at the edge it went into
local function AtRight(w, h)
    if not GetCursorPosition then return false end
    local x, y = GetCursorPosition()
    local es = UIParent:GetEffectiveScale()
    x, y = x / es, y / es
    local out = roff < w / 2
    return x >= UIParent:GetRight() - (out and w + 24 or 14) and y <= h + (out and 50 or 8)
end

local function Move(panel)
    local x, y = B.PanelRect("right")
    local function Free(f) if f and f.SetClampedToScreen then f:SetClampedToScreen(false) end end
    for _, n in ipairs(ON_ROW) do Free(_G[n]) end
    panel:ClearAllPoints(); panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    if B.meterWindow and B.PlaceMeter then Free(B.meterWindow); B.PlaceMeter(B.meterWindow) end
    if B.detailsDocked and B.PinDetails then Free(_G.DetailsBaseFrame1); Free(_G.DetailsRowFrame1); pcall(B.PinDetails) end
    if B.MapLowOn and B.MapLowOn() and B.MapTabStep then pcall(B.MapTabStep) end
end

-- the handle's look: a glass pill with a thin lit edge and an arrow (a dot once pinned)
local function Pill(f, layer, w, h, inset)
    local parts = {}
    for i, point in ipairs({ "TOP", "BOTTOM" }) do
        local t = f:CreateTexture(nil, layer)
        t:SetSize(w - inset * 2, w - inset * 2)
        t:SetPoint(point, f, point, 0, i == 1 and -inset or inset)
        if f.CreateMaskTexture then
            local m = f:CreateMaskTexture()
            m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(t)
            t:AddMaskTexture(m)
        end
        parts[i] = t
    end
    local mid = f:CreateTexture(nil, layer)
    mid:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -w / 2)
    mid:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, w / 2)
    parts[3] = mid
    return function(r, g, b, a) for _, t in ipairs(parts) do t:SetColorTexture(r, g, b, a) end end
end

local function Dress(f)
    local edge = Pill(f, "BACKGROUND", 16, 64, 0)
    local glass = Pill(f, "BORDER", 16, 64, 1.5)
    local arrow = {}
    for i, turn in ipairs({ -0.75, 0.75 }) do                    -- two strokes that meet on the right: >
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetSize(8, 2)
        t:SetPoint("CENTER", f, "CENTER", 0, i == 1 and 2.5 or -2.5)
        if t.SetRotation then t:SetRotation(turn) end
        arrow[i] = t
    end
    local dot = f:CreateTexture(nil, "OVERLAY")
    dot:SetSize(7, 7); dot:SetPoint("CENTER")
    if f.CreateMaskTexture then
        local m = f:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints(dot); dot:AddMaskTexture(m)
    end
    function f.Paint(pinned, hover)
        local c = BoxerUIAccent
        edge(c[1], c[2], c[3], (hover and 1) or (pinned and 0.9) or 0.45)
        glass(0.05, 0.08, 0.13, 0.96)
        for _, t in ipairs(arrow) do t:SetColorTexture(c[1], c[2], c[3], hover and 1 or 0.85); t:SetShown(not pinned) end
        dot:SetColorTexture(c[1], c[2], c[3], 1); dot:SetShown(pinned and true or false)
    end
end

local function Grip(panel, shown)
    if not shown then if grip then grip:Hide() end return end
    if not grip then
        grip = CreateFrame("Button", "BoxerUIRightTuckTab", UIParent)
        B.UnderWindows(grip)
        Dress(grip)
        -- the mouse counts a good way round it, so it need not be hit dead on
        if grip.SetHitRectInsets then grip:SetHitRectInsets(-10, -4, -10, -10) end
        grip:SetScript("OnClick", function(self)
            if B.RightDimOn() then B.SetRightTuck(true) else B.SetRightDim(true) end
            self.Paint(B.RightDimOn(), self.over)
        end)
        grip:SetScript("OnEnter", function(self)
            self.over = true
            self.Paint(B.RightDimOn(), true)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(B.RightDimOn() and "Pinned: it stays and fades. Click to let it slide away." or "Click to pin it. Pinned, it stays put and fades.")
            GameTooltip:Show()
        end)
        grip:SetScript("OnLeave", function(self)
            self.over = false
            self.Paint(B.RightDimOn(), false)
            if GameTooltip then GameTooltip:Hide() end
        end)
    end
    grip.Paint(B.RightDimOn(), grip.over)
    grip:SetSize(16, 64)
    grip:ClearAllPoints()
    grip:SetPoint("RIGHT", panel, "LEFT", 0, 0)
    grip:Show()
end

function B.RightTuckStep(dt)
    local panel = _G.BoxerUIRightPanel
    local live = panel and panel.IsShown and panel:IsShown() and B.PanelRect and true or false
    local tuck = live and B.RightTuckOn()
    -- gone with the panel once that has slid away (the corner itself brings it back)
    Grip(panel, (tuck and roff < 20) or (live and B.RightDimOn()))
    if not live or (not tuck and roff == 0) then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local _, _, w, h = B.PanelRect("right")
    local far = w + 20          -- past the edge, glow and all
    local want = 0
    if tuck and not B.touring then
        if AtRight(w, h) then
            raway = 0
            if B.PanelWake then B.PanelWake("right") end
        else raway = raway + (dt or 0) end
        if raway > 1.2 then want = far end
    end
    if roff == want then return end
    local step = (dt or 0) * 1600
    roff = want > roff and math.min(want, roff + step) or math.max(want, roff - step)
    Move(panel)
end

-- a fight is starting: the last moment it can be moved
local bell = CreateFrame("Frame")
if bell.RegisterEvent then bell:RegisterEvent("PLAYER_REGEN_DISABLED") end
bell:SetScript("OnEvent", function()
    local panel = _G.BoxerUIRightPanel
    raway = 0
    if roff ~= 0 and panel then roff = 0; Move(panel) end
end)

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
    if B.MapFadeOn() and B.MapPanelOn() and not (B.MapLowOn and B.MapLowOn()) and not (panel.IsMouseOver and panel:IsMouseOver()) then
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
    B.MapTuckStep(dt)
    B.RightTuckStep(dt)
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

--------------------------------------------------------------------------------
-- The minimap as a tab of the lower right panel, instead of the corner. With the tab chosen the panel stands taller, the
-- map sits in it under the icons and the meter is put away; the map never fades. Chosen again, the meter is back and the map
-- is gone. The panel carries the hearthstone button, so it is not resized in a fight.
--------------------------------------------------------------------------------
local tabButton, keep, hidden = nil, nil, {}      -- keep: the map as we found it; hidden: meter frames we put away
function B.MapLowOn() return B.DB().mapLow == true end
function B.MapTabOpen() return B.MapLowOn() and B.DB().mapTabOpen ~= false end
function B.SetMapLow(on)
    B.DB().mapLow = on and true or false
    if on then
        B.DB().mapTabOpen = true
        if B.PanelsOn and not B.PanelsOn() and B.SetPanels then B.SetPanels(true) end
    end
    B.MapTabStep()
end

local function Box() return _G.MinimapCluster and _G.MinimapCluster.MinimapContainer end
local function Calm() return not (InCombatLockdown and InCombatLockdown()) end

local function Meters()
    local out = {}
    for _, n in ipairs({ "Deepster_MeterButtons", "BoxerUI_DetailsButtons" }) do if _G[n] then out[#out + 1] = _G[n] end end
    if B.meterWindow then out[#out + 1] = B.meterWindow end
    if B.detailsDocked then
        if _G.DetailsBaseFrame1 then out[#out + 1] = _G.DetailsBaseFrame1 end
        if _G.DetailsRowFrame1 then out[#out + 1] = _G.DetailsRowFrame1 end
        -- an unseen button over the whole window, not its child: right-clicking the map opened Details' bookmarks
        if _G.Details_SwitchButtonFrame1 then out[#out + 1] = _G.Details_SwitchButtonFrame1 end
    end
    return out
end
local function Strays(list)
    local mm, c = _G.Minimap, _G.MinimapCluster
    if not (mm and mm.GetCenter and keep) then return end
    local x, y, w, h = B.PanelRect("right")
    local ui = UIParent:GetEffectiveScale()
    for _, parent in ipairs({ mm, Box() or false, c or false, _G.MinimapBackdrop or false }) do
        for _, f in ipairs(parent and parent.GetChildren and { parent:GetChildren() } or {}) do
            if f ~= mm and f ~= Box() and f.GetCenter and f.IsShown and f:IsShown() then
                local cx, cy = f:GetCenter()
                local size = f.GetWidth and f:GetWidth()
                if type(cx) == "number" and type(size) == "number" and size > 0 and size < 100 then
                    local s = f:GetEffectiveScale() / ui
                    cx, cy = cx * s, cy * s
                    if cx >= x and cx <= x + w and cy > y + h - 20 and cy < y + h + 200 then list[#list + 1] = f end
                end
            end
        end
    end
end
local function PutAway()
    local list = Meters()
    if Calm() then Strays(list) end
    for _, f in ipairs(list) do
        if f.IsShown and f:IsShown() then hidden[f] = true; f:Hide() end
    end
    -- bookmarks already open: closed for good, not brought back with the meter
    local marks = _G.DetailsSwitchPanel
    if B.detailsDocked and marks and marks.IsShown and marks:IsShown() then marks:Hide() end
end
local function BringBack() for f in pairs(hidden) do f:Show(); hidden[f] = nil end end

local function Height(side)          -- side is the map's width: the panel keeps its own width, and takes the band's height
    local p, db = B.PanelDB("right"), B.DB()
    if side then
        local want = math.floor(side * 0.39) + 88
        if p.h == want then return end
        db.mapRightWas = db.mapRightWas or p.h
        p.h = want
    elseif db.mapRightWas then
        p.h, db.mapRightWas = db.mapRightWas, nil
    else return end
    B.PlacePanels()
end

local function Ring(alpha)
    for _, n in ipairs({ "MinimapCompassTexture", "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag" }) do
        local f = _G[n]
        if f and f.SetAlpha then f:SetAlpha(alpha) end
    end
end

local function Restore()
    local box, mm = Box(), _G.Minimap
    if not (keep and box and mm) then return end
    if keep.tall then mm:SetSize(keep.wide, keep.tall) end
    box:SetScale(keep.scale)
    box:ClearAllPoints()
    for _, p in ipairs(keep.points) do box:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    box:Show()
    if mm.SetHitRectInsets then mm:SetHitRectInsets(0, 0, 0, 0) end
    for f in pairs(keep.clamped or {}) do f:SetClampedToScreen(true) end
    if mm.SetMaskTexture then
        mm:SetMaskTexture(B.MapPanelOn() and ("Interface\\AddOns\\" .. ADDON .. "\\media\\minimap_fill") or "Textures\\MinimapMask")
    end
    if not B.MapPanelOn() then Ring(1) end
    keep = nil
end

local function Place(side)
    local box, mm = Box(), _G.Minimap
    if not (box and mm and mm.GetCenter and box.GetNumPoints) then return end
    if not keep then
        local points = {}
        for i = 1, box:GetNumPoints() do points[i] = { box:GetPoint(i) } end
        if #points == 0 then return end
        keep = { scale = box:GetScale(), points = points }
        if mm.SetMaskTexture then mm:SetMaskTexture("Interface\\AddOns\\" .. ADDON .. "\\media\\minimap_band") end
    end
    box:Show()
    Ring(0)
    -- the game's quest-area circles are not cut by the mask: they spilled far past the strip
    for _, ring in ipairs({ "SetQuestBlobRingAlpha", "SetTaskBlobRingAlpha", "SetArchBlobRingAlpha" }) do
        if mm[ring] then pcall(mm[ring], mm, 0) end
    end
    local wide, tall = mm:GetWidth(), mm.GetHeight and mm:GetHeight()
    if mm.SetSize and type(wide) == "number" and type(tall) == "number" and math.abs(wide - tall) > 1 then
        keep.wide, keep.tall = keep.wide or wide, keep.tall or tall
        mm:SetSize(wide, wide)
    end
    for _, f in ipairs({ box, mm }) do
        if f.IsClampedToScreen and f:IsClampedToScreen() then keep.clamped = keep.clamped or {}; keep.clamped[f] = true; f:SetClampedToScreen(false) end
    end
    if mm.SetHitRectInsets and mm.GetHeight then
        local cut = mm:GetHeight() / 4
        mm:SetHitRectInsets(0, 0, cut, cut)
    end
    local ui = UIParent:GetEffectiveScale()
    local have = mm:GetWidth() * mm:GetEffectiveScale() / ui
    if have > 0 and math.abs(side - have) > 1 then box:SetScale(box:GetScale() * side / have) end
    local x, y, w, h = B.PanelRect("right")
    local cx, cy = mm:GetCenter()
    if not (cx and x) then return end
    local scale = box:GetEffectiveScale()
    local dx = ((x + w / 2) * ui - cx * mm:GetEffectiveScale()) / scale
    local dy = ((y + h - 6 - side * 0.327) * ui - cy * mm:GetEffectiveScale()) / scale
    if math.abs(dx) < 1 and math.abs(dy) < 1 then return end
    local points = {}
    for i = 1, box:GetNumPoints() do points[i] = { box:GetPoint(i) } end
    box:ClearAllPoints()
    for _, p in ipairs(points) do box:SetPoint(p[1], p[2], p[3], (p[4] or 0) + dx, (p[5] or 0) + dy) end
end

-- an icon in the panel's own row, dressed like its neighbours and fading with them: lit while the map is up
local function Tab(panel, on)
    if not on then if tabButton then tabButton:Hide() end return end
    local row = panel.boxerStrip or panel
    if not tabButton then
        tabButton = CreateFrame("Button", "BoxerUIMapLowTab", row)
        tabButton:SetSize(26, 26)
        tabButton:SetFrameStrata("MEDIUM")      -- the row itself lies under the map
        tabButton.edge = tabButton:CreateTexture(nil, "BACKGROUND")
        tabButton.edge:SetAllPoints()
        tabButton.art = tabButton:CreateTexture(nil, "ARTWORK")
        tabButton.art:SetPoint("TOPLEFT", 2, -2); tabButton.art:SetPoint("BOTTOMRIGHT", -2, 2)
        tabButton.art:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
        tabButton.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        tabButton:SetScript("OnClick", function()
            if not Calm() then if B.Print then B.Print("the map and the meter change over when the fight ends") end return end
            B.DB().mapTabOpen = not B.MapTabOpen()
            B.MapTabStep()
        end)
        tabButton:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(B.MapTabOpen() and "Back to the meter" or "Show the map")
            GameTooltip:Show()
        end)
        tabButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local c, lit = BoxerUIAccent, B.MapTabOpen()
    tabButton.edge:SetColorTexture(c[1], c[2], c[3], lit and 1 or 0.45)
    -- left of where the hearthstone, the bags and the menu stand
    tabButton:ClearAllPoints()
    tabButton:SetPoint("RIGHT", row, "RIGHT", -100, 0)
    tabButton:Show()
end

-- the zone, the time and where you stand go down with the map: written along its lower left, and off the top of the screen
local words, footer
-- A solid bar from the panel's foot up to where the map's picture ends. The game draws its own blips (mail, boats, quest
-- givers) past that edge and they cannot be moved, so they go under it; the words and buttons stand on it.
local function Footer(panel, open)
    local mm = _G.Minimap
    if not (open and keep and mm and mm.GetCenter) then if footer then footer:Hide() end return end
    local tall = 46          -- just the zone's name and where you stand
    if not footer then
        footer = CreateFrame("Frame", "BoxerUIMapLowFooter", UIParent)
        -- just over the map and under everything that stands on it
        footer:SetFrameStrata(mm.GetFrameStrata and mm:GetFrameStrata() or "LOW")
        footer:SetFrameLevel((tonumber(mm:GetFrameLevel()) or 1) + 2)
        footer.fill = footer:CreateTexture(nil, "BACKGROUND")
        footer.fill:SetAllPoints()
        footer.line = footer:CreateTexture(nil, "BORDER")
        footer.line:SetPoint("TOPLEFT"); footer.line:SetPoint("TOPRIGHT"); footer.line:SetHeight(1)
    end
    local t, c = BoxerUITint or { 1, 1, 1 }, BoxerUIAccent
    footer.fill:SetColorTexture(0.039 * t[1], 0.051 * t[2], 0.086 * t[3], 1)
    footer.line:SetColorTexture(c[1], c[2], c[3], 0.35)
    footer:ClearAllPoints()
    footer:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 6, 4)
    footer:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -6, 4)
    footer:SetHeight(tall)
    footer:SetAlpha(panel.GetAlpha and panel:GetAlpha() or 1)
    footer:Show()
end
local hushed = false      -- the game's zone header and clock over the map are put out of sight
local function Words(panel, open, low)          -- low: the map lives down here, so nothing of it belongs in the corner
    local c = _G.MinimapCluster
    for _, f in pairs({ a = c and c.BorderTop, b = (c and c.ZoneTextButton) or _G.MinimapZoneTextButton, d = _G.TimeManagerClockButton }) do
        if f.SetAlpha then
            if low then f:SetAlpha(0) elseif hushed and not B.MapPanelOn() then f:SetAlpha(1) end
        end
    end
    hushed = low and true or false
    Footer(panel, open)
    if not open then if words then words:Hide() end return end
    -- the bar: the zone's name on the left and the time on the right, where you stand underneath, and word of new mail
    -- beside it. The map's buttons take the lower right.
    if not words then
        words = CreateFrame("Frame", "BoxerUIMapLowWords", UIParent)
        B.UnderWindows(words)
        local function Line(size)
            local s = words:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            if STANDARD_TEXT_FONT and s.SetFont then s:SetFont(STANDARD_TEXT_FONT, size, "") end
            if s.SetShadowOffset then s:SetShadowOffset(1, -1) end
            if s.SetWordWrap then s:SetWordWrap(false) end
            return s
        end
        words.zone, words.spot = Line(15), Line(12)
        words.zone:SetPoint("TOPLEFT", 0, 0); words.zone:SetPoint("TOPRIGHT", 0, 0); words.zone:SetJustifyH("CENTER")
        words.spot:SetPoint("BOTTOMLEFT", 0, 0); words.spot:SetPoint("BOTTOMRIGHT", 0, 0); words.spot:SetJustifyH("CENTER")
    end
    local c = BoxerUIAccent
    local _, _, w, h = B.PanelRect("right")
    words:ClearAllPoints()
    words:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 15, 10)
    words:SetSize(w - 30, 34)
    local name = GetMinimapZoneText and GetMinimapZoneText() or ""
    -- at a dock the boat times take the zone's place (Transport.lua)
    local boat, second
    if B.DockLines then boat, second = B.DockLines() end
    name = boat or name
    for size = 15, 11, -1 do
        if STANDARD_TEXT_FONT and words.zone.SetFont then words.zone:SetFont(STANDARD_TEXT_FONT, size, "") end
        words.zone:SetText(name)
        local long = words.zone.GetUnboundedStringWidth and words.zone:GetUnboundedStringWidth()
        if type(long) ~= "number" or long <= w - 30 then break end
    end
    local at = ""
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
        local map = C_Map.GetBestMapForUnit("player")
        local pos = map and C_Map.GetPlayerMapPosition(map, "player")
        if pos then at = string.format("%.1f, %.1f", pos.x * 100, pos.y * 100) end
    end
    local now = date and (date("%I:%M"):gsub("^0", "")) or ""
    local line = string.format("|cff%s%s|r   %s", c.hex or "4fd1c4", now, at)
    local count = (B.MailCount and B.MailCount()) or (HasNewMail and HasNewMail() and 1) or 0
    if count > 0 then
        line = line .. "   |TInterface\\Icons\\INV_Letter_15:14|t |cff59ff73New mail" .. (count > 1 and (" (" .. count .. ")") or "") .. "|r"
    end
    words.spot:SetText(second or line)                  -- a dock with two routes: the second one under the first
    words.spot:SetTextColor(0.75, 0.8, 0.85)
    words:Show()
end

-- is the zone's name up down here, and in sight (not tucked off the edge of the screen)?
function B.ZoneSpot()
    return words and words.IsShown and words:IsShown() and (B.RightTuckOffset() or 0) < 5 and true or false
end

-- over the map and the meter, but never over one of the game's windows: the same layer as those, not the one above.
-- A window that opens comes to the front of that layer by itself
function B.UnderWindows(f)
    if not f then return end
    if f.SetFrameStrata then f:SetFrameStrata("MEDIUM") end
    if f.SetFrameLevel then f:SetFrameLevel(40) end
end

local rowDown = false
local ROW = { "BoxerUIMenuButton", "BoxerUIBagButton", "BoxerUI_Button", "BoxerUISettingsButton", "BoxerUIFriendsButton",
    "BoxerUIDurabilityButton", "BoxerUIFeedButton", "BoxerUIThreatButton", "CubbyholeButton" }
local function IconRow(panel, down)
    local row = panel and panel.boxerStrip
    if not (row and Calm()) then return end
    if down then
        for _, n in ipairs(ROW) do if _G[n] and _G[n].SetFrameStrata then _G[n]:SetFrameStrata("MEDIUM"); B.UnderWindows(_G[n]) end end
    end
    if down == rowDown then return end
    rowDown = down
    if not down then
        for _, n in ipairs(ROW) do if _G[n] and _G[n].SetFrameStrata then _G[n]:SetFrameStrata("MEDIUM") end end
    end
    -- the row keeps its place at the top, over the map, so the map gets the room under it
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -8)
    row:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -8)
    if row.line then row.line:SetShown(not down) end
end

function B.MapTabStep()
    local panel = _G.BoxerUIRightPanel
    local live = B.MapLowOn() and panel and panel:IsShown() and B.PanelRect and true or false
    if not live then
        Tab(panel, false)
        Words(panel, false)
        IconRow(panel, false)
        if Calm() then
            BringBack(); Restore()
            if B.DB().mapRightWas and B.PanelDB then Height(nil) end
        end
        return
    end
    if B.DB().mapRightWide then B.PanelDB("right").w, B.DB().mapRightWide = B.DB().mapRightWide, nil; B.PlacePanels() end
    local _, _, w = B.PanelRect("right")
    local side = math.floor(w - 20)          -- the map is square: drawn as wide as the panel, its top and bottom masked off
    if B.MapTabOpen() then
        if Calm() then Height(side) end
        PutAway()
        if B.PanelDB("right").h == math.floor(side * 0.39) + 88 then Place(side) end
    else
        if Calm() then Height(nil) end
        BringBack()
        local box = Box()
        if box then
            if not keep then Place(side) end      -- remember it first, so it can be given back
            box:Hide()
        end
    end
    Tab(panel, true)
    Words(panel, B.MapTabOpen(), true)
    IconRow(panel, B.MapTabOpen())
    B.DB().mapDiag = nil
    if B.MapLowButtons then B.MapLowButtons() end
    local key = tostring(B.MapTabOpen()) .. B.PanelDB("right").h
    if key ~= B.mapTabWas and Calm() then
        B.mapTabWas = key
        if B.TrackerDraw then B.TrackerDraw() end
    end
end

local low, waited = CreateFrame("Frame"), 0
low:SetScript("OnUpdate", function(_, dt)
    waited = waited + (dt or 0)
    if waited < 0.2 then return end
    waited = 0
    if B.MapLowOn() or keep or next(hidden) or B.DB().mapRightWas then pcall(B.MapTabStep) end
end)

--------------------------------------------------------------------------------
-- Asked once, on the first login with this: where the minimap should be. The corner is then offered tucked away.
--------------------------------------------------------------------------------
-- where: "corner", "low" (a tab on the lower right panel) or "game" (left as the game has it)
function B.MapChoose(where, tuck)
    B.DB().mapAsked = true
    if where == "corner" then
        B.SetMapLow(false)
        B.SetMapPanel(true)
        B.SetMapTuck(tuck and true or false)
    else
        B.DB().mapTuck = false
        if where == "game" and B.MapPanelOn() then B.SetMapPanel(false) end
        B.SetMapLow(where == "low")
    end
end

local ask
local function Paint(t, r, g, b, a) t:SetColorTexture(r, g, b, a or 1); return t end
local function Press(parent, label, w, h)
    local c = BoxerUIAccent
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 28)
    b.edge = Paint(b:CreateTexture(nil, "BACKGROUND"), c[1], c[2], c[3], 0.5); b.edge:SetAllPoints()
    b.back = Paint(b:CreateTexture(nil, "BORDER"), 0.06, 0.11, 0.15); b.back:SetPoint("TOPLEFT", 1, -1); b.back:SetPoint("BOTTOMRIGHT", -1, 1)
    if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(b.back, b.edge) end b.back:SetColorTexture(0.06, 0.11, 0.15, 1); b.edge:SetColorTexture(c[1], c[2], c[3], 0.5)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetPoint("BOTTOM", 0, 8); b.text:SetText(label)
    b:SetScript("OnEnter", function() b.edge:SetColorTexture(c[1], c[2], c[3], 1) end)
    b:SetScript("OnLeave", function() b.edge:SetColorTexture(c[1], c[2], c[3], 0.5) end)
    return b
end
-- a little screen with the map's place lit on it
local function Picture(b, spot)
    local c = BoxerUIAccent
    local screen = Paint(b:CreateTexture(nil, "ARTWORK"), 0.14, 0.18, 0.24); screen:SetSize(136, 82); screen:SetPoint("TOP", 0, -10)
    local function Box(point, x, y, w, h, bright)
        local t = Paint(b:CreateTexture(nil, "OVERLAY"), c[1], c[2], c[3], bright and 0.95 or 0.22)
        t:SetSize(w, h); t:SetPoint(point, screen, point, x, y)
    end
    Box("BOTTOMLEFT", 3, 3, 40, 16)
    Box("BOTTOMRIGHT", -3, 3, 40, spot == "low" and 40 or 16, spot == "low")
    if spot == "low" then Box("BOTTOMRIGHT", -3, 45, 16, 6, true)
    else Box("TOPRIGHT", spot == "game" and -8 or 0, spot == "game" and -8 or 0, 34, 34, true) end
end

function B.MapAsk()
    if not ask then
        local c = BoxerUIAccent
        ask = CreateFrame("Frame", "BoxerUIMapAsk", UIParent)
        ask:SetSize(520, 250); ask:SetPoint("CENTER", 0, 60)
        ask:SetFrameStrata("FULLSCREEN_DIALOG"); ask:EnableMouse(true)
        local edge = Paint(ask:CreateTexture(nil, "BACKGROUND", nil, -8), c[1], c[2], c[3], 0.7); edge:SetAllPoints()
        local back = Paint(ask:CreateTexture(nil, "BACKGROUND", nil, -7), 0.05, 0.07, 0.11, 0.98); back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1)
        if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back, edge) end back:SetColorTexture(0.05, 0.07, 0.11, 0.98); edge:SetColorTexture(c[1], c[2], c[3], 0.7)
        local icon = ask:CreateTexture(nil, "ARTWORK"); icon:SetSize(44, 44); icon:SetPoint("TOPLEFT", 16, -14)
        icon:SetTexture("Interface\\AddOns\\BoxerUI\\media\\icon")
        ask.head = ask:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); ask.head:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -4)
        ask.sub = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ask.sub:SetPoint("TOPLEFT", ask.head, "BOTTOMLEFT", 0, -6)
        ask.sub:SetText("Change your mind any time in /boxer.")
        ask.where, ask.tuck = {}, {}
        local function Choice(list, i, label, spot, run)
            local b = Press(ask, label, 156, 126)
            b:SetPoint("BOTTOMLEFT", 16 + (i - 1) * 166, 44)
            Picture(b, spot)
            b:SetScript("OnClick", run)
            list[#list + 1] = b
        end
        local function Done(where, tuck) ask:Hide(); B.MapChoose(where, tuck) end
        local function Page(tucking)
            ask.head:SetText(tucking and "Shall I tuck it away?" or "Where do you want your map?")
            for _, b in ipairs(ask.where) do b:SetShown(not tucking) end
            for _, b in ipairs(ask.tuck) do b:SetShown(tucking) end
        end
        ask.Page = Page
        Choice(ask.where, 1, "Top right corner", "corner", function() Page(true) end)
        Choice(ask.where, 2, "Lower right tab", "low", function() Done("low") end)
        Choice(ask.where, 3, "As the game has it", "game", function() Done("game") end)
        local yes = Press(ask, "Yes, tuck it away", 240, 126)
        yes:SetPoint("BOTTOMLEFT", 16, 44)
        yes.note = yes:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); yes.note:SetPoint("TOPLEFT", 12, -22); yes.note:SetPoint("TOPRIGHT", -12, -22)
        yes.note:SetText("It slides off the edge. Take the mouse to that corner and I bring it back.")
        yes:SetScript("OnClick", function() Done("corner", true) end)
        local no = Press(ask, "No, keep it out", 240, 126)
        no:SetPoint("BOTTOMRIGHT", -16, 44)
        no.note = no:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); no.note:SetPoint("TOPLEFT", 12, -22); no.note:SetPoint("TOPRIGHT", -12, -22)
        no.note:SetText("Always showing in the corner, where you can see it.")
        no:SetScript("OnClick", function() Done("corner", false) end)
        ask.tuck = { yes, no }
        local later = Press(ask, "Not now", 90, 24)
        later.text:ClearAllPoints(); later.text:SetPoint("CENTER")
        later:SetPoint("BOTTOMRIGHT", -16, 12)
        later:SetScript("OnClick", function() B.DB().mapAsked = true; ask:Hide() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIMapAsk") end
    end
    ask.Page(false)
    ask:Show()
end

-- waits its turn: after the welcome tour and What's new, and never in a fight
local function AskWhenClear(tries)
    if B.DB().mapAsked then return end
    local news = _G.BoxerUIWhatsNew
    if B.touring or (news and news.IsShown and news:IsShown()) or (InCombatLockdown and InCombatLockdown()) then
        if tries < 200 then C_Timer.After(3, function() AskWhenClear(tries + 1) end) end
        return
    end
    B.MapAsk()
end
local first = CreateFrame("Frame")
first:RegisterEvent("PLAYER_LOGIN")
first:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if C_Timer and C_Timer.After then C_Timer.After(10, function() AskWhenClear(1) end) end
end)

-- /boxer lag: BoxerUI's own repeating jobs are timed too, so the report can name one
local timing = CreateFrame("Frame")
timing:RegisterEvent("PLAYER_LOGIN")
timing:SetScript("OnEvent", function()
    local extras = ns.mods and ns.mods.BoxerExtras
    local timed = extras and extras.addon and extras.addon.Timed
    if not timed then return end
    for name, what in pairs({ MapTabStep = "map tab", MapTuckStep = "tucked panel", MapFadeStep = "panel fade",
        MapHoldMarks = "keeping marks on the map", MinimapPanelUpdate = "minimap panel", MinimapCorner = "minimap corner",
        TrackerDraw = "quest tracker", GameBuffsUpdate = "game buffs", MailUpdate = "mail helper", BuffCheck = "buff reminder",
        StanceUpdate = "stance bar", InfoDraw = "info bar", UpdateBars = "action bars", XPRefresh = "XP bar",
        DockCheck = "boat timers", RankUpdate = "spell ranks", ZoneMapUpdate = "zone map", RefreshPlates = "nameplates" }) do
        local fn = B[name]
        if type(fn) == "function" then B[name] = function(...) return timed(what, fn, ...) end end
    end
end)

--------------------------------------------------------------------------------
-- Group members past the edge of the lower right map: the strip is short, and the game's own arrows sit on a round edge
-- that is outside it. An arrow of ours waits on the strip's edge, pointing their way, with how far they are.
-- Only things are read here, and only our own frames are touched. Dungeons give no positions.
--------------------------------------------------------------------------------
local mates = {}

-- where on the edge a point outside the box goes, keeping its direction; nil while it is inside
function B.MapEdge(x, y, halfW, halfH)
    if math.abs(x) <= halfW and math.abs(y) <= halfH then return nil end
    local s = math.min(halfW / math.max(0.001, math.abs(x)), halfH / math.max(0.001, math.abs(y)))
    return x * s, y * s, (math.atan2 or math.atan)(-x, y)
end

local function Number(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) and type(v) == "number" end

-- how far east and north of you, in yards, turned with the map when it turns
function B.MapOffset(unit)
    if not UnitPosition then return nil end
    local py, px, _, here = UnitPosition("player")
    local uy, ux, _, there = UnitPosition(unit)
    if not (Number(py) and Number(px) and Number(uy) and Number(ux)) or here ~= there then return nil end
    local east, north = px - ux, uy - py
    local facing = GetCVar and GetCVar("rotateMinimap") == "1" and GetPlayerFacing and GetPlayerFacing()
    if Number(facing) then
        local c, s, x, down = math.cos(facing), math.sin(facing), east, -north
        east, north = x * c - down * s, -(x * s + down * c)
    end
    return east, north
end

local function Mate(i)
    local m = mates[i]
    if m then return m end
    m = CreateFrame("Frame", nil, UIParent)
    m:SetSize(20, 20)
    B.UnderWindows(m)
    m:EnableMouse(true)
    m.art = m:CreateTexture(nil, "OVERLAY")
    m.art:SetAllPoints()
    m.art:SetTexture("Interface\\Minimap\\ROTATING-MINIMAPGROUPARROW")
    m.far = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if STANDARD_TEXT_FONT and m.far.SetFont then m.far:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE") end
    m:SetScript("OnEnter", function(self)
        if not (GameTooltip and self.unit) then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(UnitName(self.unit))
        GameTooltip:AddLine(self.yards .. " yards away", 1, 1, 1)
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    mates[i] = m
    return m
end

function B.MapMatesStep()
    local mm, n = _G.Minimap, 0
    local panel = _G.BoxerUIRightPanel
    local radius = C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
    if B.MapTabOpen() and keep and not B.RoutesDocked and mm and mm:IsShown() and panel and panel:IsShown() and Number(radius) and radius > 0 then
        local _, y, _, h = B.PanelRect("right")
        local _, cy = mm:GetCenter()
        local ui, own = UIParent:GetEffectiveScale(), mm:GetEffectiveScale()
        if cy then
            local k = own / ui                              -- the map's units in ours
            local tall = (h - 44 - 50)                      -- between the button row and the bar at the foot
            local up = (y + h - 44 - tall / 2) - cy * k     -- the middle of the picture, above the map frame's own
            local wide = mm:GetWidth() * k
            local raid = IsInRaid and IsInRaid()
            for i = 1, raid and 40 or 4 do
                local unit = (raid and "raid" or "party") .. i
                if UnitExists and UnitExists(unit) and not UnitIsUnit(unit, "player") and UnitIsConnected(unit) then
                    local east, north = B.MapOffset(unit)
                    local x, z, turn
                    if east then x, z, turn = B.MapEdge(east / radius * wide / 2, north / radius * wide / 2, wide / 2 - 11, tall / 2 - 11) end
                    if x then
                        n = n + 1
                        local m = Mate(n)
                        m.unit, m.yards = unit, math.floor(math.sqrt(east * east + north * north) + 0.5)
                        m:ClearAllPoints()
                        m:SetPoint("CENTER", mm, "CENTER", x, z + up)
                        m.art:SetRotation(turn)
                        local _, class = UnitClass(unit)
                        local c = RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
                        if UnitIsDeadOrGhost(unit) then m.art:SetVertexColor(0.5, 0.5, 0.5)
                        else m.art:SetVertexColor(c and c.r or 0.4, c and c.g or 0.7, c and c.b or 1) end
                        -- the distance sits on the inner side of the arrow
                        m.far:ClearAllPoints()
                        if z > 0 then m.far:SetPoint("TOP", m, "BOTTOM", 0, 2) else m.far:SetPoint("BOTTOM", m, "TOP", 0, -2) end
                        m.far:SetText(m.yards)
                        m:SetAlpha(panel:GetAlpha())
                        m:Show()
                    end
                end
            end
        end
    end
    for i = n + 1, #mates do mates[i]:Hide() end
    return n
end

local watch, since = CreateFrame("Frame"), 0
local broke = false
watch:SetScript("OnUpdate", function(_, dt)
    since = since + (dt or 0)
    if since < 0.1 then return end
    since = 0
    local ok, why = pcall(B.MapMatesStep)
    if not ok and not broke and geterrorhandler then broke = true; geterrorhandler()(why) end
end)
