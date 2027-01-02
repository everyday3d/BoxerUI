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

local function Walk()
    if not (B.JournalOn() and B.PathsOn()) then return end
    local map, x, y = B.JournalWhere()
    if map then B.PathAdd(map, x, y) end
end

-- the marks on one map: every event that knows where it happened
function B.JournalMarks(map)
    local out = {}
    for _, d in ipairs(B.JournalBook().days) do
        for i, e in ipairs(d.events) do
            if e.m == map and MARKS[e.k] then out[#out + 1] = { x = e.x, y = e.y, colour = MARKS[e.k], text = B.JournalLine(e, d.n + i), day = d.n } end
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

-- draw one map's ink on a sheet `w` by `h`, `zoom` being how much the map is scaled on screen
function B.PathDraw(map, w, h, zoom)
    local path = (B.JournalBook().paths or {})[map]
    local thin = 2.5 / math.max(0.1, zoom or 1)
    local n = 0
    if B.PathsOn() and path then
        for i = 3, #path, 2 do
            local ax, ay, bx, by = path[i - 2], path[i - 1], path[i], path[i + 1]
            if ax >= 0 and bx >= 0 then
                n = n + 1
                local l = lines[n]
                if not l then l = sheet:CreateLine(nil, "ARTWORK"); lines[n] = l end
                l:SetColorTexture(INK[1], INK[2], INK[3], 0.75)
                l:SetThickness(thin)
                l:SetStartPoint("TOPLEFT", sheet, ax / 1000 * w, -ay / 1000 * h)
                l:SetEndPoint("TOPLEFT", sheet, bx / 1000 * w, -by / 1000 * h)
                l:Show()
            end
        end
    end
    for i = n + 1, #lines do lines[i]:Hide() end
    local marks = (B.PathsOn() or B.mapPerson) and B.JournalMarks(map) or {}
    local size = 10 / math.max(0.1, zoom or 1)
    for i, m in ipairs(marks) do
        local d = Dot(i)
        d.text, d.day = m.text, m.day
        d:SetSize(size, size); d.rim:SetSize(size * 1.35, size * 1.35); d.face:SetSize(size, size)
        d.face:SetVertexColor(m.colour[1], m.colour[2], m.colour[3])
        d:ClearAllPoints(); d:SetPoint("CENTER", sheet, "TOPLEFT", m.x * w, -m.y * h)
        d:Show()
    end
    for i = #marks + 1, #dots do dots[i]:Hide() end
    return n, #marks
end

local function Overlay()
    if sheet then return end
    local map = _G.WorldMapFrame
    local canvas = map and map.ScrollContainer and map.ScrollContainer.Child
    if not (canvas and canvas.GetWidth) then return end
    sheet = CreateFrame("Frame", nil, canvas)
    sheet.tile = true
    sheet:SetAllPoints()
    sheet:SetFrameLevel((canvas:GetFrameLevel() or 1) + 8)
    local wait = 0
    sheet:SetScript("OnShow", function() drawn, wait = nil, 1 end)
    sheet:SetScript("OnUpdate", function(_, gone)
        wait = wait + gone
        local id = map.GetMapID and map:GetMapID()
        local zoom = canvas:GetScale()
        local key = tostring(id) .. " " .. math.floor((zoom or 1) * 100)
        if id and (key ~= drawn or wait >= STEP) then
            drawn, wait = key, 0
            pcall(B.PathDraw, id, sheet:GetWidth(), sheet:GetHeight(), zoom)
        end
    end)
end

if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(STEP, function() pcall(Walk) end) end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function() pcall(Overlay) end)
