-- The journal's map: where this character has walked, inked onto the world map, with a mark where things happened.
-- Positions are only read (the game gives none inside dungeons), and the ink is drawn on a frame of our own laid over
-- the map; none of the map's own frames, pins or settings are written to.
local ADDON, ns = ...
local B = ns.B

local STEP, APART, BREAK, MOST = 2, 0.006, 0.08, 1500          -- seconds, map widths
local INK = { 0.95, 0.72, 0.28 }
local MARKS = { level = { 0.4, 1, 0.5 }, death = { 0.95, 0.3, 0.3 }, close = { 1, 0.55, 0.2 }, rare = { 0.75, 0.6, 1 },
                blue = { 0.35, 0.65, 1 }, epic = { 0.75, 0.4, 1 }, duelwon = { 1, 0.85, 0.4 }, duellost = { 0.7, 0.7, 0.75 } }

local function Readable(v) if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end end

function B.PathsOn() return B.DB().journalPaths ~= false end
function B.SetPaths(on) B.DB().journalPaths = on and true or false end

-- which map I am on and where, both 0 to 1; nothing where the game will not say
function B.JournalWhere()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local map = Readable(C_Map.GetBestMapForUnit("player"))
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local x, y = pos.x, pos.y
    if pos.GetXY then x, y = pos:GetXY() end
    x, y = Readable(x), Readable(y)
    if x and y and (x > 0 or y > 0) then return map, x, y end
end

-- a map's path is a list of points {x, y, x, y, ...} in thousandths; -1, -1 lifts the pen
function B.PathAdd(map, x, y)
    local book = B.JournalBook()
    book.paths = book.paths or {}
    local p = book.paths[map]
    if not p then p = {}; book.paths[map] = p end
    local px, py = math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5)
    local lx, ly = p[#p - 1], p[#p]
    if lx and lx >= 0 then
        local far = math.sqrt((px - lx) ^ 2 + (py - ly) ^ 2) / 1000
        if far < APART then return end
        if far > BREAK then p[#p + 1] = -1; p[#p + 1] = -1 end          -- a hearthstone or a boat: no line across the map
    end
    p[#p + 1] = px; p[#p + 1] = py
    while #p > MOST * 2 do table.remove(p, 1); table.remove(p, 1) end
    return true
end

-- The ink is for this play session only, so the map is clear again next time. A /reload is the same session.
function B.PathSession(login)
    local book = B.JournalBook()
    if login or not book.session then
        book.session = (book.session or 0) + 1
        book.paths = {}
    end
end

local function Walk()
    if not (B.JournalOn() and B.PathsOn()) then return end
    local map, x, y = B.JournalWhere()
    if map then B.PathAdd(map, x, y) end
end

-- the marks on one map: this session's events that know where they happened
function B.JournalMarks(map)
    local out, now = {}, B.JournalBook().session
    for _, d in ipairs(B.JournalBook().days) do
        for i, e in ipairs(d.events) do
            if e.s == now and e.m == map and MARKS[e.k] then out[#out + 1] = { x = e.x, y = e.y, colour = MARKS[e.k], text = B.JournalLine(e, d.n + i), day = d.n } end
        end
    end
    local p = B.mapPerson and B.JournalBook().people[B.mapPerson]
    for _, s in ipairs(p and p.spots or {}) do
        if s.m == map then out[#out + 1] = { x = s.x, y = s.y, colour = { 0.35, 0.85, 0.95 }, text = "Met " .. B.mapPerson .. " here", day = "" } end
    end
    return out
end

--------------------------------------------------------------------------------
-- The drawing
--------------------------------------------------------------------------------
local sheet, lines, dots, drawn = nil, {}, {}, nil

local function Dot(i)
    local d = dots[i]
    if d then return d end
    d = CreateFrame("Frame", nil, sheet)
    d.tile = true
    d.rim = d:CreateTexture(nil, "ARTWORK"); d.rim:SetPoint("CENTER")
    d.rim:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"); d.rim:SetVertexColor(0.08, 0.05, 0.03)
    d.face = d:CreateTexture(nil, "OVERLAY"); d.face:SetPoint("CENTER")
    d.face:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    d:EnableMouse(true)
    d:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.day == "" and "Where we meet" or ("Day " .. self.day))
        GameTooltip:AddLine(self.text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    d:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    dots[i] = d
    return d
end

local MOSTLINES, MOSTDOTS = 2500, 200

-- OpenMap paints one seamless world over the map and swaps the map underneath as the view moves
local function Stitched()
    local api = _G.OpenMapAPI
    if api and api.IsStitched and api.CanvasFromWorldPos and api.IsStitched() then return api end
end

-- where a map's corner falls on the canvas, asked of OpenMap by way of the game's world position
local function Corner(api, map, x, y)
    local continent, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if not (Readable(continent) and pos) then return end
    local wx, wy = pos.x, pos.y
    if pos.GetXY then wx, wy = pos:GetXY() end
    return api.CanvasFromWorldPos(continent, Readable(wx), Readable(wy))
end

-- how a map's points land on the canvas: offset and size, or nothing when it has no place on it
local function Frame(api, map, host)
    if not api then
        if map == host then return 0, 0, 1, 1 end
        return
    end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ax, ay = Corner(api, map, 0, 0)
    local bx, by = Corner(api, map, 1, 1)
    if ax and ay and bx and by then return ax, ay, bx - ax, by - ay end
end

-- which maps to ink: just the one shown, or all of them on the seamless world, the ones in front of me first
local function Maps(api, host)
    if not api then return { host } end
    local out, had = {}, {}
    local function Add(map) if map and not had[map] then had[map] = true; out[#out + 1] = map end end
    Add(host)
    Add(B.JournalWhere())
    local rest = {}
    for map in pairs(B.JournalBook().paths or {}) do rest[#rest + 1] = map end
    table.sort(rest)
    for _, map in ipairs(rest) do Add(map) end
    return out
end

-- draw the ink on a sheet `w` by `h` laid over the map `host`, `zoom` being how much it is scaled on screen
function B.PathDraw(host, w, h, zoom)
    local api = Stitched()
    local thin = 2.5 / math.max(0.1, zoom or 1)
    local size = 10 / math.max(0.1, zoom or 1)
    local paths = B.JournalBook().paths or {}
    local n, k = 0, 0
    for _, map in ipairs(Maps(api, host)) do
        local left, top, wide, tall = Frame(api, map, host)
        if left then
            local function At(x, y) return (left + wide * x) * w, -(top + tall * y) * h end
            local path = B.PathsOn() and paths[map]
            for i = path and #path - 1 or 0, 3, -2 do                   -- newest first
                if n >= MOSTLINES then break end
                local ax, ay, bx, by = path[i - 2], path[i - 1], path[i], path[i + 1]
                if ax >= 0 and bx >= 0 then
                    n = n + 1
                    local l = lines[n]
                    if not l then l = sheet:CreateLine(nil, "ARTWORK"); lines[n] = l end
                    l:SetColorTexture(INK[1], INK[2], INK[3], 0.75)
                    l:SetThickness(thin)
                    l:SetStartPoint("TOPLEFT", sheet, At(ax / 1000, ay / 1000))
                    l:SetEndPoint("TOPLEFT", sheet, At(bx / 1000, by / 1000))
                    l:Show()
                end
            end
            for _, m in ipairs((B.PathsOn() or B.mapPerson) and B.JournalMarks(map) or {}) do
                if k >= MOSTDOTS then break end
                k = k + 1
                local d = Dot(k)
                d.text, d.day = m.text, m.day
                d:SetSize(size, size); d.rim:SetSize(size * 1.35, size * 1.35); d.face:SetSize(size, size)
                d.face:SetVertexColor(m.colour[1], m.colour[2], m.colour[3])
                d:ClearAllPoints(); d:SetPoint("CENTER", sheet, "TOPLEFT", At(m.x, m.y))
                d:Show()
            end
        end
    end
    for i = n + 1, #lines do lines[i]:Hide() end
    for i = k + 1, #dots do dots[i]:Hide() end
    return n, k
end

local function Overlay()
    if sheet then return end
    local map = _G.WorldMapFrame
    local canvas = map and map.ScrollContainer and map.ScrollContainer.Child
    if not (canvas and canvas.GetWidth) then return end
    sheet = CreateFrame("Frame", nil, canvas)
    sheet.tile = true
    sheet:SetAllPoints()
    local wait = 0
    sheet:SetScript("OnShow", function() drawn, wait = nil, 1 end)
    sheet:SetScript("OnUpdate", function(_, gone)
        wait = wait + gone
        local id = map.GetMapID and map:GetMapID()
        local zoom = canvas:GetScale()
        local api = Stitched()
        local key = tostring(id) .. " " .. math.floor((zoom or 1) * 100) .. (api and " stitched" or "")
        if id and ((key ~= drawn and wait >= 0.1) or wait >= STEP) then
            drawn, wait = key, 0
            -- above the map's own art (its explored ground is a pin layer from 2000 up) and above OpenMap's painting
            local level = (canvas:GetFrameLevel() or 1) + 2100
            local art = api and api.ArtTopLevel and api.ArtTopLevel()
            sheet:SetFrameLevel(math.min(9900, math.max(level, (tonumber(art) or 0) + 5)))
            pcall(B.PathDraw, id, sheet:GetWidth(), sheet:GetHeight(), zoom)
        end
    end)
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(STEP, function() pcall(Walk) end) end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(_, _, login)
    pcall(B.PathSession, login == true)
    drawn = nil
    pcall(Overlay)
end)
