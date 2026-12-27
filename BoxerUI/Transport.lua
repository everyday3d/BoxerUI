BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's dock timer: a small glass window that appears by itself when you stand at a ship dock, zeppelin tower or airship
-- dock and says when the vessel of each route arrives and leaves, counting down. It goes when you walk away.
-- Every vessel follows the server's millisecond counter (Unix time in 32 bits, wrapping every 49.7 days), so its place in its
-- loop is the time since the last wrap modulo the loop length. No ride or sync is needed. The times are estimates: q says how
-- many seconds they can be off. Loop data: see TransportData.lua.
local ADDON, ns = ...
local B = ns.B

local WHITE = "Interface\\Buttons\\WHITE8X8"
local WRAP = 4294967.296
local NEAR = 100                         -- yards

function B.TransportDB()
    local db = B.DB()
    db.boats = db.boats or { on = false }
    return db.boats
end
function B.TransportOn() return B.TransportDB().on == true end

-- the docks: { mapID, x, y, side ("A", "H", "AH"), destination, ... } (x, y in percent of the map)
local DOCKS = {
    { 1434, 31.4, 29.9, "H", "Orgrimmar", "Undercity" },
    { 1420, 61.8, 59.2, "H", "Grom'gol, Stranglethorn Vale", "Orgrimmar" },
    { 1411, 50.8, 13.5, "H", "Grom'gol, Stranglethorn Vale", "Undercity" },
    { 1437, 5.0, 63.4, "A", "Theramore Isle, Dustwallow Marsh" },
    { 1437, 4.5, 56.6, "A", "Southshore, Hillsbrad Foothills", "Auberdine, Darkshore" },
    { 1424, 50.7, 70.5, "A", "Auberdine, Darkshore", "Menethil Harbor, Wetlands" },
    { 1439, 32.3, 44.1, "A", "Menethil Harbor, Wetlands", "Southshore, Hillsbrad Foothills" },
    { 1439, 33.2, 40.1, "A", "Rut'theran Village, Teldrassil" },
    { 1439, 30.5, 40.9, "A", "Stormwind Harbor, Stormwind City" },
    { 1453, 21.8, 56.8, "A", "Auberdine, Darkshore" },
    { 1438, 54.9, 96.8, "A", "Auberdine, Darkshore" },
    { 1445, 71.6, 56.4, "A", "Menethil Harbor, Wetlands" },
    { 1444, 31.0, 39.5, "A", "Forgotten Coast, Feralas" },
    { 1444, 43.1, 42.8, "A", "Feathermoon Stronghold, Feralas" },
    { 1434, 25.9, 73.1, "AH", "Ratchet, The Barrens" },
    { 1413, 63.7, 38.6, "AH", "Booty Bay, Stranglethorn Vale" },
    { 1446, 68.6, 23.0, "AH", "Powderfuse Port, Riverglades" },
    { 2548, 80.6, 54.6, "AH", "Steamwheedle Port, Tanaris" },
    { 2521, 65.8, 83.8, "AH", "Dalaran, Alterac Mountains" },
    { 1416, 12.8, 51.2, "AH", "Valanaar, Zephras Isle" },
    { 2521, 57.7, 81.0, "H", "Skywatcher Plateau, Mulgore" },
    { 1412, 34.3, 26.1, "H", "Valanaar, Zephras Isle" },
}
B.DOCKS = DOCKS       -- the zone map marks them too

-- when it leaves: ("dock", seconds until it leaves, q) while it is there, ("away", seconds until it arrives, q) otherwise
function B.TransportTime(mapID, dest, now)
    local T = ns.TRANSPORT_TIMES
    local list = T and mapID and dest and T.at[mapID .. ":" .. dest]
    if not list then return end
    now = now or (GetServerTime and GetServerTime())
    if not now then return end
    local since = now - math.floor((now - 1) / WRAP) * WRAP
    local state, secs, q, best
    for _, h in ipairs(list) do
        local r = T.routes[h[1]]
        local d = r and r[h[2]]
        if d then
            local t = since % r.period
            local stay, into = (d[2] - d[1]) % r.period, (t - d[1]) % r.period
            local leave = into <= stay and (stay - into) or ((d[1] - t) % r.period + stay)
            if not best or leave < best then
                best, q = leave, r.q
                if into <= stay then state, secs = "dock", stay - into else state, secs = "away", (d[1] - t) % r.period end
            end
        end
    end
    return state, secs, q
end

local function Clock(s) s = math.max(0, math.floor(s + 0.5)); return string.format("%d:%02d", math.floor(s / 60), s % 60) end
B.TransportClock = Clock

local function Mine(dock)
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local letter = faction == "Horde" and "H" or faction == "Alliance" and "A" or nil
    return not letter or dock[4]:find(letter, 1, true) ~= nil
end

local sizes = {}
local function MapYards(mapID)
    if sizes[mapID] ~= nil then return sizes[mapID] end
    local sz = false
    if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local ok1, _, a = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
        local ok2, _, b = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 1))
        if ok1 and ok2 and a and b and a.x and b.x then sz = { math.abs(b.y - a.y), math.abs(b.x - a.x) } end
    end
    sizes[mapID] = sz
    return sz
end

-- the dock you are standing at (within NEAR yards), or nil
function B.DockNear()
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not mapID then return end
    local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    if not (pos and pos.x) then return end
    local sz = MapYards(mapID)
    local best, bestD
    for _, d in ipairs(DOCKS) do
        if d[1] == mapID and Mine(d) then
            local dx, dy = d[2] / 100 - pos.x, d[3] / 100 - pos.y
            local dist = sz and ((dx * sz[1]) ^ 2 + (dy * sz[2]) ^ 2) or ((dx * 100) ^ 2 + (dy * 100) ^ 2) * 2500
            if dist <= NEAR * NEAR and (not bestD or dist < bestD) then best, bestD = d, dist end
        end
    end
    return best
end

local win, closedFor
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"

-- the colours of the theme in use, put on again each time so a change of theme shows at once
local function Colours()
    local c, t = BoxerUIAccent, BoxerUITint
    win:SetBackdropColor(0.04 * t[1], 0.05 * t[2], 0.08 * t[3], 0.96)
    win:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    win.bar:SetColorTexture(c[1], c[2], c[3], 0.16)
    win.rule:SetColorTexture(c[1], c[2], c[3], 0.55)
    win.mark:SetVertexColor(c[1], c[2], c[3], 0.09)
end

local function Build()
    win = CreateFrame("Frame", "BoxerUIDockTimer", UIParent, "BackdropTemplate")
    win:SetFrameStrata("MEDIUM")
    win:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    win.bar = win:CreateTexture(nil, "BORDER")
    win.bar:SetPoint("TOPLEFT", 4, -4); win.bar:SetPoint("TOPRIGHT", -4, -4); win.bar:SetHeight(22)
    win.rule = win:CreateTexture(nil, "ARTWORK")
    win.rule:SetPoint("TOPLEFT", 4, -26); win.rule:SetPoint("TOPRIGHT", -4, -26); win.rule:SetHeight(1)
    win.mark = win:CreateTexture(nil, "BORDER")
    win.mark:SetTexture(MEDIA .. "watermark"); win.mark:SetSize(36, 36); win.mark:SetPoint("BOTTOMRIGHT", -8, 6)
    local dog = CreateFrame("Frame", nil, win)          -- the boxer peeks over the corner, as on our other popups
    dog:SetSize(42, 42); dog:SetPoint("CENTER", win, "TOPLEFT", 5, -4)
    local face = dog:CreateTexture(nil, "OVERLAY")
    face:SetAllPoints(); face:SetTexture(MEDIA .. "tile_home")
    Colours()
    win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        B.TransportDB().point = { p, rp, x, y }
    end)
    local pt = B.TransportDB().point
    if pt then win:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else win:SetPoint("TOP", UIParent, "TOP", 0, -140) end
    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    win.title:SetPoint("TOPLEFT", 32, -9)
    win.lines = {}
    local close = CreateFrame("Button", nil, win)
    close:SetSize(18, 18); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = close:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    close.x:SetPoint("CENTER"); close.x:SetText("x")
    close:SetScript("OnClick", function() closedFor = win.dock; win:Hide() end)
    win:Hide()
end

local function Short(name) return name:match("^([^,]+)") or name end

-- the name of the dock you stand at: what the dock at the other end of its route calls this one
local function Here(dock)
    local at = ns.TRANSPORT_TIMES and ns.TRANSPORT_TIMES.at
    if not (at and dock[5]) then return end
    local own = dock[1] .. ":" .. dock[5]
    local there = at[own]
    if not (there and there[1]) then return end
    for key, e in pairs(at) do
        if key ~= own and e.map == dock[1] and e[1] and e[1][1] == there[1][1] then
            return Short(key:match("^%d+:(.*)$"))
        end
    end
end

-- "Theramore Isle to Menethil Harbor"
local function Title(dock)
    local to = {}
    for i = 5, #dock do to[#to + 1] = Short(dock[i]) end
    local from = Here(dock)
    local where = table.concat(to, " and ")
    return from and (from .. " to " .. where) or ("To " .. where)
end

local function Paint(dock)
    win.dock = dock
    win.title:SetText(Title(dock))
    local n = 0
    for i = 5, #dock do
        local state, secs, q = B.TransportTime(dock[1], dock[i])
        if state then
            n = n + 1
            local line = win.lines[n]
            if not line then line = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); line:SetJustifyH("LEFT"); win.lines[n] = line end
            line:ClearAllPoints(); line:SetPoint("TOPLEFT", 14, -18 - 16 * n)
            local where = Short(dock[i])
            if state == "dock" then
                line:SetText(string.format("To %s: |cff8cf299here now|r, leaves in %s (give or take %ds)", where, Clock(secs), q or 0))
            else
                line:SetText(string.format("To %s: arrives in %s (give or take %ds)", where, Clock(secs), q or 0))
            end
            line:Show()
        end
    end
    for i = n + 1, #win.lines do win.lines[i]:Hide() end
    Colours()
    win:SetSize(340, 40 + n * 16)
end

-- the same news cut short, for the spot where the zone's name stands under the lower right map: one line a route, the
-- soonest first. Nothing when there is no dock here, the timer is off, or that spot is not on screen (then the window floats)
function B.DockLines()
    if not (B.TransportOn() and B.ZoneSpot and B.ZoneSpot()) then return end
    local dock = B.DockNear()
    if not dock then return end
    local list = {}
    for i = 5, #dock do
        local state, secs = B.TransportTime(dock[1], dock[i])
        if state then
            local words = state == "dock" and "%s: |cff8cf299here|r, leaves %s" or "%s: arrives %s"
            list[#list + 1] = { secs = secs, text = string.format(words, Short(dock[i]), Clock(secs)) }
        end
    end
    table.sort(list, function(a, b) return a.secs < b.secs end)
    if list[1] then return list[1].text, list[2] and list[2].text end
end

function B.DockCheck()
    if not B.TransportOn() then if win then win:Hide() end; return end
    if not win then Build() end
    local dock = B.DockNear()
    if not dock then closedFor = nil; win:Hide(); return end
    if B.ZoneSpot and B.ZoneSpot() then win:Hide(); return end          -- shown where the zone's name stands instead
    if closedFor == dock then return end
    Paint(dock)
    win:Show()
end

local ticker
function B.SetTransport(on)
    B.TransportDB().on = on and true or false
    if on then
        B.StartTransport()
        B.DockCheck()
    elseif win then
        win:Hide()
    end
    B.Print(on and "dock timer on: it appears by itself at a dock" or "dock timer off")
    if B.Refresh then B.Refresh() end
end

function B.StartTransport()
    if ticker then return end
    ticker = CreateFrame("Frame")
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, dt)
        if not B.TransportOn() then return end
        acc = acc + (dt or 0)
        if acc >= 1 then acc = 0; B.DockCheck() end
    end)
end

function B.TransportStart()
    if B.TransportOn() then B.StartTransport() end
end
