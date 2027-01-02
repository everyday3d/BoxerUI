BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }
-- The minimap, part of a panel that grows out of the upper right corner: the map fills the panel, cut to its shape, with the
-- zone and the time, where you stand and the minimap's buttons written over it. The numbers are the mock-up's
-- (tools\make_boxer_mapcorner.ps1): the panel is 324 x 327 and the map a 290 square in the corner (its whole body), so everything is that,
-- times k, the map's real size over 290.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"
local panel, over, zone, clock, spot
local slots = {}              -- button -> its place in the row, from the right
local lifted = {}             -- button -> the parent it came from, while the zone map has the panel
local shaped, busy = false, false

local function Map() return _G.Minimap end

function B.MapPanelOn() return B.DB().mapPanel == true end      -- off unless ticked, while it is being worked on
function B.MapSize() return B.DB().mapSize or 1 end
function B.SetMapSize(v) B.DB().mapSize = math.max(0.6, math.min(1.5, math.floor(v * 10 + 0.5) / 10)) end
function B.SetMapPanel(on)
    B.DB().mapPanel = on and true or false
    if not on and B.Print then B.Print("type /reload to get the round minimap back") end
end

-- k, or nil while the panel is off (switched off, no map, or the map has been put away from that corner)
function B.MinimapPanelScale()
    if not B.MapPanelOn() or (B.MapLowOn and B.MapLowOn()) then return nil end
    local mm = Map()
    if not (mm and mm.GetWidth and mm.GetRight and mm.GetTop and mm.GetEffectiveScale and UIParent.GetEffectiveScale) then return nil end
    local w, right, top = mm:GetWidth(), mm:GetRight(), mm:GetTop()
    local edge, roof = UIParent:GetRight(), UIParent:GetTop()
    if type(w) ~= "number" or type(right) ~= "number" or type(top) ~= "number" or type(edge) ~= "number" or type(roof) ~= "number" then return nil end
    local s = mm:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if right * s < edge * 0.7 or top * s < roof * 0.6 then return nil end
    return w * s / 290
end
function B.MinimapPanelOn() return panel ~= nil and panel:IsShown() and true or false end
-- how far down from the top of the screen the panel reaches (its flare at the edge included), and the same from the
-- bottom of the screen: whatever else lives on the right starts below it
function B.MinimapPanelFoot()
    local k = B.MinimapPanelOn() and B.MinimapPanelScale()
    if not k then return nil end
    return 327 * k
end
function B.MinimapPanelBottom()
    local foot = B.MinimapPanelFoot()
    if not foot then return nil end
    return UIParent:GetHeight() - foot
end

local was = {}                -- button -> its scale, layer and places before the panel
function B.MinimapPanelRelease()
    if InCombatLockdown and InCombatLockdown() then return end
    for f, o in pairs(was) do
        busy = true
        if f.SetScale then f:SetScale(o.scale) end
        if f.SetFrameStrata and o.strata then f:SetFrameStrata(o.strata) end; if f.SetFrameLevel and o.level then f:SetFrameLevel(o.level) end
        if #o.points > 0 then
            f:ClearAllPoints()
            for _, p in ipairs(o.points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
        end
        busy = false
        was[f], slots[f] = nil, nil
    end
end

-- one of the minimap's buttons into its place in the row
function B.MinimapPanelSlot(f)
    if _G.CubbyholePanel and f.GetParent and f:GetParent() == _G.CubbyholePanel then return false end     -- Cubbyhole's now
    local low = B.MapTabOpen and B.MapTabOpen()
    local i, k = slots[f], B.MinimapPanelScale()
    if low then k = 1 end
    if not (i and k and (low or over)) then return false end
    local size = f.GetWidth and f:GetWidth()
    if type(size) ~= "number" or size <= 0 then return false end
    if not was[f] and f.GetNumPoints then
        local points = {}
        local count = f:GetNumPoints()
        for p = 1, type(count) == "number" and count or 0 do points[p] = { f:GetPoint(p) } end
        was[f] = { scale = f.GetScale and f:GetScale() or 1, strata = f.GetFrameStrata and f:GetFrameStrata(), level = f.GetFrameLevel and f:GetFrameLevel(), points = points }
    end
    local scale = math.max(18, 23 * k) / size * UIParent:GetEffectiveScale() / ((f.GetParent and f:GetParent() and f:GetParent():GetEffectiveScale()) or UIParent:GetEffectiveScale())
    f:SetScale(scale)
    if f.SetFrameStrata then f:SetFrameStrata("MEDIUM") end      -- the map lies under the whole row now
    local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    busy = true
    f:ClearAllPoints()
    if low then
        if B.UnderWindows then B.UnderWindows(f) end
        local x, y, w = B.PanelRect("right")
        f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (x + w - 24 - (i - 1) * 27) / s, (y + 64) / s)
        busy = false
        return true
    end
    local step, row, col = math.max(20, 27 * k), math.floor((i - 1) / 9), (i - 1) % 9
    f:SetPoint("CENTER", over, "TOPRIGHT", -(20 * k + col * step) / s, -(272 * k - row * step) / s)
    busy = false
    return true
end
function B.MinimapPanelBusy() return busy end

-- the game's sun has no name: it is the frame that carries the day-and-night picture
local sun
local function Find(f, depth)
    for _, child in ipairs(f and f.GetChildren and { f:GetChildren() } or {}) do
        for _, r in ipairs(child.GetRegions and { child:GetRegions() } or {}) do
            local art = r.GetAtlas and r:GetAtlas()
            if type(art) == "string" and art:find("Minimap%-DayCycle") then return child end
        end
        local hit = depth < 3 and Find(child, depth + 1)
        if hit then return hit end
    end
end
local function Sun()
    sun = sun or Find(_G.MinimapCluster, 1)
    return sun
end
local function Buttons()
    local c, out, seen = _G.MinimapCluster, {}, {}
    local function Add(f)
        if f and not seen[f] and f.SetPoint and f.IsShown and f:IsShown() then seen[f] = true; out[#out + 1] = f end
    end
    Add(_G.GameTimeFrame)
    Add((c and (c.Tracking or c.TrackingFrame)) or _G.MiniMapTracking)
    Add((c and c.IndicatorFrame and c.IndicatorFrame.MailFrame) or _G.MiniMapMailFrame)
    Add(_G.QueueStatusButton or _G.MiniMapLFGFrame)
    Add(_G.CubbyholeButton)
    Add(_G.AddonCompartmentFrame)          -- the little count of addons
    Add(Sun())
    for _, parent in ipairs({ Map() or false, _G.MinimapBackdrop or false, c or false, over or false }) do
        for _, child in ipairs(parent and parent.GetChildren and { parent:GetChildren() } or {}) do
            local n = child.GetName and child:GetName()
            local w = n and child.GetWidth and child:GetWidth()
            -- a library button, or one of the game's own that can be dragged (the sun): quest marks are too small to be it
            if n and (n:find("^LibDBIcon10_") or (child.boxerKey and type(w) == "number" and w >= 24 and w <= 45
                and not n:find("Questie") and not n:find("Pin"))) then Add(child) end
        end
    end
    return out
end

local function Build()
    panel = CreateFrame("Frame", "BoxerUIMinimapPanel", UIParent)
    panel:SetFrameStrata("BACKGROUND")
    local art = panel:CreateTexture(nil, "BACKGROUND")
    art:SetAllPoints()
    art:SetTexture(BoxerUIArt and BoxerUIArt("boxer_mapcorner") or (MEDIA .. "boxer_mapcorner"))
    over = CreateFrame("Frame", nil, panel)
    over:SetFrameStrata("MEDIUM")
    over:SetAllPoints()
    zone = over:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    zone:SetJustifyH("LEFT"); zone:SetWordWrap(false)
    clock = over:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    spot = over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if spot.SetShadowOffset then spot:SetShadowOffset(1, -1) end
end

local function Words()
    zone:SetText(GetMinimapZoneText and GetMinimapZoneText() or "")
    clock:SetText(date and (date("%I:%M"):gsub("^0", "")) or "")
    clock:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    local at
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
        local map = C_Map.GetBestMapForUnit("player")
        local pos = map and C_Map.GetPlayerMapPosition(map, "player")
        if pos then at = string.format("%.1f, %.1f", pos.x * 100, pos.y * 100) end
    end
    spot:SetText(at or "")
end

-- the game's own dressing of the map goes: the zone box and clock above it, the ring and the compass picture round it,
-- and any line of coordinates it writes under the map (we write our own)
local function Hush(f) if f and f.SetAlpha then f:SetAlpha(0) end end
local function Coords(f, depth)
    if not f then return end
    for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
        if r ~= spot and r.GetObjectType and r:GetObjectType() == "FontString" then
            local text = r:GetText()
            if type(text) == "string" and text:find("^%s*%d+%.%d+%s*,%s*%d+%.%d+%s*$") then r:SetAlpha(0) end
        end
    end
    if depth < 3 then
        for _, child in ipairs(f.GetChildren and { f:GetChildren() } or {}) do Coords(child, depth + 1) end
    end
end
local function Quiet()
    local c = _G.MinimapCluster
    Hush(c and c.BorderTop)
    Hush((c and c.ZoneTextButton) or _G.MinimapZoneTextButton)
    Hush(_G.TimeManagerClockButton)
    Hush(_G.MinimapBorder); Hush(_G.MinimapBorderTop); Hush(_G.MinimapCompassTexture); Hush(_G.MinimapNorthTag)
    Coords(c or Map(), 0)
    local mm = Map()
    for _, ring in ipairs({ "SetQuestBlobRingAlpha", "SetTaskBlobRingAlpha", "SetArchBlobRingAlpha" }) do
        if mm and mm[ring] then pcall(mm[ring], mm, 0) end
    end
end
-- With the map on the lower right panel: Cubbyhole (the box of addon buttons) lives in that panel's icon row on either tab.
-- The map's other buttons stand on the map, and are unseen and deaf while the meter has the panel.
local faded = {}
-- Cubbyhole's pop-out, while its button stands in that row: full size (not shrunk with the button), over the words and
-- icons, and opening straight up from the button.
local flying, flyHooked = false, false
local function Raise(on)
    local box, fly = _G.CubbyholeButton, _G.CubbyholePanel
    if not (box and fly and fly.SetFrameStrata) or (not on and not flying) then return end
    flying = on
    fly:SetFrameStrata(on and "DIALOG" or "MEDIUM")
    fly:SetScale(on and 1 / math.max(0.1, tonumber(box:GetScale()) or 1) or 1)
    for _, b in ipairs(fly.GetChildren and { fly:GetChildren() } or {}) do
        if b.SetFrameStrata then b:SetFrameStrata(on and "DIALOG" or "MEDIUM"); b:SetFrameLevel(on and (fly:GetFrameLevel() or 5) + 10 or 15) end
        -- one we had sized for the row before Cubbyhole took it: full size again, and no longer ours
        was[b], slots[b] = nil, nil
        if b.SetScale then b:SetScale(1) end
        if faded[b] then
            faded[b] = nil
            if b.SetAlpha then b:SetAlpha(1) end
            if b.EnableMouse then b:EnableMouse(true) end
        end
    end
    if on and not flyHooked and hooksecurefunc and fly.SetShown then
        flyHooked = true
        hooksecurefunc(fly, "SetShown", function(_, shown)
            if not (shown and flying) then return end
            Raise(true)
            fly:ClearAllPoints()
            fly:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, 2)
        end)
    end
end
local function Deaf(f, off)
    if not f.SetAlpha then return end
    f:SetAlpha(off and 0 or 1)
    if f.EnableMouse then f:EnableMouse(not off) end
    for _, child in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
        if child.EnableMouse then child:EnableMouse(not off) end
    end
    faded[f] = off or nil
end
function B.MapLowRestore()
    Raise(false)
    for f in pairs(faded) do Deaf(f, false) end
end
function B.MapLowButtons()
    local rp = _G.BoxerUIRightPanel
    if not rp or (InCombatLockdown and InCombatLockdown()) then return end
    local open, box = B.MapTabOpen(), _G.CubbyholeButton
    for f in pairs(slots) do slots[f] = nil end
    local n = 0
    local bare = open and not B.RoutesDocked       -- a dungeon's route map has the place: the small map buttons step aside
    for _, f in ipairs(Buttons()) do
        if f ~= box then
            if bare then
                if faded[f] then Deaf(f, false) end
                n = n + 1; slots[f] = n; B.MinimapPanelSlot(f)
            else Deaf(f, true) end
        end
    end
    if box and box.SetPoint and box.GetWidth then
        slots[box] = 1
        B.MinimapPanelSlot(box)          -- remembers where it was, and sizes it
        slots[box] = nil
        busy = true
        box:ClearAllPoints()
        local row = rp.boxerStrip or rp
        local s = box:GetEffectiveScale() / UIParent:GetEffectiveScale()
        box:SetPoint("RIGHT", row, "RIGHT", -134 / s, 0)
        busy = false
        Raise(true)
    end
end

local elapsed, footWas = 0, nil
-- the tracker is moved out of the way when the panel comes, goes or changes size
local function Tell()
    local foot = B.MinimapPanelFoot()
    if foot ~= footWas and not (InCombatLockdown and InCombatLockdown()) then
        footWas = foot
        if B.TrackerPlace then B.TrackerPlace() end
    end
end
function B.MinimapPanelUpdate()
    local k = B.MinimapPanelScale()
    if not k then
        if panel then panel:Hide() end
        if B.MapLowOn and B.MapLowOn() and _G.BoxerUIRightPanel then B.MapLowButtons()
        else B.MapLowRestore(); B.MinimapPanelRelease() end
        Tell()
        return false
    end
    B.MapLowRestore()
    if not panel then Build() end
    local mm = Map()
    if not shaped and mm.SetMaskTexture then
        mm:SetMaskTexture(MEDIA .. "minimap_fill")
        -- marks another addon pins past the edge of the map are cut off there, not left floating over the world
        if mm.SetClipsChildren then mm:SetClipsChildren(true) end
        -- the usual minimap button library asks this to know how to ride the edge
        _G.GetMinimapShape = function() return "SQUARE" end
        shaped = true
    end
    panel:ClearAllPoints(); panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", B.MapTuckOffset and B.MapTuckOffset() or 0, 0)
    panel:SetSize(324 * k, 327 * k)
    panel:Show()
    local size = math.max(9, math.min(15, math.floor(14 * k + 0.5)))
    if STANDARD_TEXT_FONT and zone.SetFont then zone:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE"); clock:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE"); spot:SetFont(STANDARD_TEXT_FONT, size - 1, "OUTLINE") end
    clock:ClearAllPoints(); clock:SetPoint("TOPRIGHT", over, "TOPRIGHT", -14 * k, -12 * k)
    zone:ClearAllPoints(); zone:SetPoint("TOPLEFT", over, "TOPLEFT", 44 * k, -12 * k); zone:SetPoint("TOPRIGHT", clock, "TOPLEFT", -5, 0)
    spot:ClearAllPoints(); spot:SetPoint("TOPLEFT", zone, "BOTTOMLEFT", 0, -3)      -- under the zone's name
    Words()
    Quiet()
    for f in pairs(slots) do slots[f] = nil end
    for i, f in ipairs(Buttons()) do slots[f] = i; B.MinimapPanelSlot(f) end
    Tell()
    return true
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if not (C_Timer and C_Timer.NewTicker) then return end
    C_Timer.NewTicker(1, function()
        -- the map first (into the corner), then the panel round it
        if B.MinimapCorner then pcall(B.MinimapCorner) end
        local ok, why = pcall(B.MinimapPanelUpdate)
        if not ok and elapsed == 0 then elapsed = 1; if geterrorhandler then geterrorhandler()(why) end end
    end)
end)

-- The game's own buff icons by the minimap, put out of sight when ticked (debuffs stay). Only their look and their mouse are
-- touched: hiding or moving the game's frame would leave it tainted. The mouse goes too, or unseen icons would eat clicks.
local deaf = {}           -- the buttons we took the mouse from
local unseen = false
function B.GameBuffsHidden() return B.DB().hideGameBuffs == true end
local function Deafen(frame, depth)
    for _, child in ipairs(frame.GetChildren and { frame:GetChildren() } or {}) do
        if child.IsMouseEnabled and child:IsMouseEnabled() then deaf[child] = true; child:EnableMouse(false) end
        if depth < 3 then Deafen(child, depth + 1) end
    end
end
function B.GameBuffsUpdate()
    local hide = B.GameBuffsHidden()
    if not (hide or unseen) then return end
    local calm = not (InCombatLockdown and InCombatLockdown())
    for _, name in ipairs({ "BuffFrame", "TemporaryEnchantFrame" }) do
        local frame = _G[name]
        if frame and frame.SetAlpha then
            frame:SetAlpha(hide and 0 or 1)
            if hide and calm then Deafen(frame, 1) end
        end
    end
    if not hide and calm then
        for button in pairs(deaf) do button:EnableMouse(true); deaf[button] = nil end
    end
    unseen = hide or next(deaf) ~= nil
end
function B.SetGameBuffsHidden(on)
    B.DB().hideGameBuffs = on and true or false
    B.GameBuffsUpdate()
end
local buffs = CreateFrame("Frame")
buffs:RegisterEvent("PLAYER_LOGIN")
buffs:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() pcall(B.GameBuffsUpdate) end) end
end)

--------------------------------------------------------------------------------
-- The zone map option: the panel shows the game's zone map (the art of the big map, with what you have explored) with
-- you in the middle, in place of the minimap. Up close it is the game's own minimap, with its tracking dots: wheel out past
-- its furthest to get the zone map, wheel in again to come back. Where the game gives no position (dungeons), and with the
-- option off, the minimap is there as before. The minimap is only made see-through and deaf, never hidden or moved.
--------------------------------------------------------------------------------
local view, arrow, shownMap, drawn
local tiles, dots = {}, {}
local used = 0
local gone = false          -- the minimap is see-through because of us

function B.ZoneMapOn() return B.DB().zoneMap == true end
function B.ZoneZoom() return B.DB().zoneZoom or 2 end
function B.SetZoneZoom(v) B.DB().zoneZoom = math.max(1, math.min(6, v)) end

local function Back()
    if view then view:Hide() end
    if not gone then return end
    gone = false
    local mm = Map()
    if mm then
        mm:SetAlpha(1)
        if mm.EnableMouse then mm:EnableMouse(true) end
        if mm.EnableMouseWheel then mm:EnableMouseWheel(true) end
    end
    for f, parent in pairs(lifted) do f:SetParent(parent); lifted[f] = nil end
end

-- the buttons that live on the minimap would go see-through with it: they stand on the panel's own layer meanwhile
local function Lift(mm)
    for f in pairs(slots) do
        local p, depth = f.GetParent and f:GetParent(), 0
        while p and p ~= mm and depth < 5 do p, depth = p.GetParent and p:GetParent(), depth + 1 end
        if p == mm and not lifted[f] then
            lifted[f] = f:GetParent()
            f:SetParent(over)
            B.MinimapPanelSlot(f)
        end
    end
end

local claims = {}
function B.MapClaim(x, y, w, h)
    local l, r, t, b = x - w / 2, x + w / 2, y - h / 2, y + h / 2
    for _, c in ipairs(claims) do
        if l < c[2] and r > c[1] and t < c[4] and b > c[3] then return false end
    end
    claims[#claims + 1] = { l, r, t, b }
    return true
end
-- the words and buttons written over the map keep their room too
local function Reserve()
    for i = #claims, 1, -1 do claims[i] = nil end
    local vl, vt, es = view:GetLeft(), view:GetTop(), view:GetEffectiveScale()
    if not (vl and vt and es) then return end
    local function Take(f)
        local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
        if not (l and r and t and b) then return end
        local k = ((f.GetEffectiveScale and f:GetEffectiveScale()) or over:GetEffectiveScale()) / es
        claims[#claims + 1] = { l * k - vl, r * k - vl, vt - t * k, vt - b * k }
    end
    Take(zone); Take(clock); Take(spot)
    for f in pairs(slots) do Take(f) end
end

-- The icons addons pin on the minimap (Questie's quest marks and the like) are drawn again on the zone map, each at its
-- own place in the world. The game's own tracking dots cannot be read, so those stay on the minimap only.
local marks = {}
local function Sources()
    local out = {}
    local q = _G.QuestieLoader
    if q and q.ImportModule then
        local ok, pins, hbd = pcall(function() return q:ImportModule("HBDPins"), q:ImportModule("HBD") end)
        if ok and pins and hbd then out[#out + 1] = { pins = pins, hbd = hbd } end
    end
    local stub = _G.LibStub
    if stub then
        local pins, hbd = stub("HereBeDragons-Pins-2.0", true), stub("HereBeDragons-2.0", true)
        if pins and hbd then out[#out + 1] = { pins = pins, hbd = hbd } end
    end
    return out
end

-- Marks that point at things far off ride the map's edge, and the addons that pin them know nothing of its margin or its
-- round corner: they ended up beside the map. Each mark's own placing is followed and pulled back inside.
local held, moving = {}, false
local EDGE, ROUND = 9, 0.16       -- room for the mark itself, and the rounded lower left corner as a part of the width
function B.MapInside(x, y, width, corner, height)
    local half, high = width / 2 - EDGE, (height or width) / 2 - EDGE
    x, y = math.max(-half, math.min(half, x)), math.max(-high, math.min(high, y))
    local r = corner and width * ROUND or 0
    local cx, cy = -half + r, -half + r
    if r > 0 and x < cx and y < cy then
        local far = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
        if far > r then x, y = cx + (x - cx) / far * r, cy + (y - cy) / far * r end
    end
    return x, y
end
-- where each mark was last put by its own addon: every adjustment starts from there, so none adds up
local home, shifted = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
-- on the lower right tab the game draws the map higher than its frame says. Where it puts you was measured on screen,
-- against its own quest mark: 0.24 of the map's width under the panel's top. Marks are laid round that same spot, in a
-- strip that stays clear of the button row. Its middle and height, in the map's own units.
local function Picture(mm)
    local _, y, w, h = B.PanelRect("right")
    local _, cy = mm:GetCenter()
    if type(cy) ~= "number" then return end
    local ui, own = UIParent:GetEffectiveScale(), mm:GetEffectiveScale()
    local middle = y + h - math.floor(w - 20) * 0.24
    return (middle * ui - cy * own) / own, (h - 102) * ui / own
end
local function Keep(icon, point, rel, relPoint, x, y)
    local mm = Map()
    local low = B.MapLowOn and B.MapLowOn()
    if moving or not mm or rel ~= mm or point ~= "CENTER" or relPoint ~= "CENTER" or type(x) ~= "number" or type(y) ~= "number" then return end
    home[icon] = home[icon] or {}
    home[icon].x, home[icon].y = x, y
    local k = mm:GetEffectiveScale() / icon:GetEffectiveScale()       -- the mark's offsets are in its own units
    local nx, ny = x, y
    if low then
        local up, tall = Picture(mm)
        if not up then return end
        nx, ny = B.MapInside(x / k, y / k, mm:GetWidth(), false, tall)
        nx, ny = nx * k, (ny + up) * k
    elseif shaped and B.MinimapPanelScale() then
        nx, ny = B.MapInside(x / k, y / k, mm:GetWidth(), true)
        nx, ny = nx * k, ny * k
    elseif not shifted[icon] then
        return
    end
    shifted[icon] = low and true or nil
    local _, _, _, atX, atY = icon:GetPoint(1)
    if type(atX) == "number" and math.abs(nx - atX) < 0.5 and math.abs(ny - atY) < 0.5 then return end
    moving = true
    icon:SetPoint("CENTER", mm, "CENTER", nx, ny)
    moving = false
end
-- The lower right tab shows a strip of the ground around you: a mark for something outside it is put away, not pinned to
-- the edge. Indoors the game draws only the building, and nothing says which marks are on it, so they all wait outside.
local unseen = setmetatable({}, { __mode = "k" })
local function Unseen(icon, data)
    local mm = Map()
    if not (mm and B.MapTabOpen and B.MapTabOpen()) then return false end
    if IsIndoors and IsIndoors() then return true end
    if type(data) == "table" and data.onEdge then return true end
    local at = home[icon]
    local _, tall = Picture(mm)
    if not (at and tall) then return false end
    local k = mm:GetEffectiveScale() / icon:GetEffectiveScale()
    return math.abs(at.x / k) > mm:GetWidth() / 2 or math.abs(at.y / k) > tall / 2
end
local function Sweep()
    local now = {}
    for _, src in ipairs(Sources()) do
        for icon, data in pairs(src.pins.minimapPins or {}) do
            if icon.SetAlpha and Unseen(icon, data) then now[icon] = true end
        end
    end
    for icon in pairs(now) do
        if not unseen[icon] then
            unseen[icon] = { alpha = icon.GetAlpha and icon:GetAlpha() or 1, mouse = icon.IsMouseEnabled and icon:IsMouseEnabled() }
        end
        icon:SetAlpha(0)
        if icon.EnableMouse then icon:EnableMouse(false) end
    end
    for icon, was in pairs(unseen) do
        if not now[icon] then
            icon:SetAlpha(was.alpha > 0 and was.alpha or 1)
            if was.mouse and icon.EnableMouse then icon:EnableMouse(true) end
            unseen[icon] = nil
        end
    end
end
function B.MapHoldMarks()
    if not hooksecurefunc then return end
    local found = {}
    for _, src in ipairs(Sources()) do
        for icon in pairs(src.pins.minimapPins or {}) do found[#found + 1] = icon end
    end
    local mm = Map()
    for _, child in ipairs(mm and mm.GetChildren and { mm:GetChildren() } or {}) do
        local n = child.GetName and child:GetName()
        if child.boxerKey or (n and (n:find("^LibDBIcon10_") or n == "CubbyholeButton" or n == "GameTimeFrame")) then found[#found + 1] = child end
    end
    for _, icon in ipairs(found) do
        if icon.SetPoint and icon.GetPoint then
            if not held[icon] then
                held[icon] = true
                hooksecurefunc(icon, "SetPoint", function(me, ...) pcall(Keep, me, ...) end)
            end
            local count = icon.GetNumPoints and icon:GetNumPoints()
            local at = home[icon]
            if at then pcall(Keep, icon, "CENTER", mm, "CENTER", at.x, at.y)
            elseif type(count) == "number" and count > 0 then pcall(Keep, icon, icon:GetPoint(1)) end
        end
    end
    Sweep()
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(0.5, function() pcall(B.MapHoldMarks) end) end

local function Art(icon)
    local t = icon.texture or icon.Texture or icon.icon
    if type(t) == "table" and t.GetTexture then return t end
    for _, r in ipairs(icon.GetRegions and { icon:GetRegions() } or {}) do
        if r.GetObjectType and r:GetObjectType() == "Texture" and r:GetTexture() then return r end
    end
end

local function Marks(map, s, ox, oy, vw, vh)
    local n = 0
    for _, src in ipairs(Sources()) do
        local ok, _, _, here = pcall(src.hbd.GetPlayerWorldPosition, src.hbd)
        for icon, at in pairs(ok and src.pins.minimapPins or {}) do
            local art = n < 150 and not icon.hidden and at.instanceID == here and Art(icon)
            local x, y
            if art then
                local fine, mx, my = pcall(src.hbd.GetZoneCoordinatesFromWorld, src.hbd, at.x, at.y, map)
                if fine and mx then x, y = mx * drawn.w * s - ox, my * drawn.h * s - oy end
            end
            local room = icon.GetWidth and tonumber(icon:GetWidth()) or 16
            room = math.max(8, math.min(18, room))
            if x and x >= 0 and x <= vw and y >= 0 and y <= vh and B.MapClaim(x, y, room, room) then
                n = n + 1
                local m = marks[n]
                if not m then
                    m = view:CreateTexture(nil, "OVERLAY", nil, 5)
                    m:AddMaskTexture(view.mask)
                    marks[n] = m
                end
                local atlas = art.GetAtlas and art:GetAtlas()
                if atlas then m:SetAtlas(atlas)
                else
                    m:SetTexture(art:GetTexture())
                    if art.GetTexCoord then m:SetTexCoord(art:GetTexCoord()) end
                end
                if art.GetVertexColor then m:SetVertexColor(art:GetVertexColor()) end
                m:SetSize(room, room)
                m:ClearAllPoints()
                m:SetPoint("CENTER", view, "TOPLEFT", x, -y)
                m:Show()
            end
        end
    end
    for i = n + 1, #marks do marks[i]:Hide() end
end

-- up close: the minimap itself. A frame that takes the wheel and nothing else (clicks and pointing go to the map).
local catch
local IN = 3          -- wheeling in from this far brings the minimap back
function B.ZoneClose() return B.DB().zoneClose ~= false end

-- browsing: another map than the one you are on (look), and a spot you dragged it to (panX, panY, as parts of the map)
local look, panX, panY, drag, home
local touched = 0
local function Touch() touched = GetTime and GetTime() or 0 end
function B.ZoneTouched() return touched end
local function Recentre() look, panX, panY, drag = nil, nil, nil, nil end
function B.ZoneLooking() return look, panX, panY end
function B.ZoneRecentre() Recentre(); B.ZoneMapUpdate() end
function B.ZonePan(x, y) panX, panY = x, y; B.ZoneMapUpdate() end
local function Info(map) return map and C_Map.GetMapInfo and C_Map.GetMapInfo(map) end
local function HasArt(map) local l = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(map); return l and l[1] and true or false end

-- one level out: the continent, then the world
local function Out()
    local at = Info(look or home)
    local parent = at and at.parentMapID
    if not (parent and parent > 0 and HasArt(parent)) then return end
    look, panX, panY = parent, nil, nil
    B.SetZoneZoom(1)
end
-- one level in: to what is in the middle of the picture, or else towards where you are
local function In()
    local child = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(look, panX or 0.5, panY or 0.5)
    child = child and child.mapID
    if not child or child == look then
        local map, steps = home, 0
        while map and steps < 6 do
            local i = Info(map)
            if i and i.parentMapID == look then child = map; break end
            map, steps = i and i.parentMapID, steps + 1
        end
    end
    child = child or home
    look, panX, panY = child ~= home and child or nil, nil, nil
    B.SetZoneZoom(1)
end

function B.ZoneWheel(way)
    local mm = Map()
    Touch()
    if B.ZoneClose() then
        local z = (mm and mm.GetZoom and mm:GetZoom()) or 0
        if way > 0 then
            local most = ((mm and mm.GetZoomLevels and mm:GetZoomLevels()) or 6) - 1
            if mm and mm.SetZoom then mm:SetZoom(math.min(most, z + 1)) end
        elseif z > 0 then mm:SetZoom(z - 1)
        else B.DB().zoneClose = false; Recentre(); B.SetZoneZoom(IN) end
    elseif way > 0 then
        if B.ZoneZoom() < IN then B.SetZoneZoom(B.ZoneZoom() + 0.5)
        elseif look then In()
        else B.DB().zoneClose = true; Recentre(); if mm and mm.SetZoom then mm:SetZoom(0) end end
    elseif B.ZoneZoom() > 1 then B.SetZoneZoom(B.ZoneZoom() - 0.5)
    else Out() end
    B.ZoneMapUpdate()
end
local function Catch(mm, on)
    if not on then if catch then catch:Hide() end return end
    if not catch then
        catch = CreateFrame("Frame", "BoxerUIZoneWheel", UIParent)
        catch:SetFrameStrata("LOW")
        catch:EnableMouse(false)
        catch:EnableMouseWheel(true)
        catch:SetScript("OnMouseWheel", function(_, way) B.ZoneWheel(way) end)
    end
    catch:ClearAllPoints(); catch:SetAllPoints(mm)
    if catch.SetFrameLevel and mm.GetFrameLevel then catch:SetFrameLevel((mm:GetFrameLevel() or 1) + 20) end
    catch:Show()
end

local function BuildView()
    view = CreateFrame("Frame", "BoxerUIZoneMap", UIParent)
    view:SetFrameStrata("LOW")
    view.mask = view:CreateMaskTexture()
    view.mask:SetTexture(MEDIA .. "minimap_fill", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    view.mask:SetAllPoints(view)
    arrow = view:CreateTexture(nil, "OVERLAY", nil, 7)
    arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
    arrow:SetSize(30, 30)
    view:EnableMouse(true)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, way) B.ZoneWheel(way) end)
    -- drag to look around, right-click to come back to yourself
    view:RegisterForDrag("LeftButton")
    view:SetScript("OnDragStart", function() B.ZoneDrag(true) end)
    view:SetScript("OnDragStop", function() B.ZoneDrag(false) end)
    view:SetScript("OnMouseUp", function(_, button)
        if B.ZoneClick then B.ZoneClick(button) elseif button == "RightButton" then B.ZoneRecentre() end
    end)
    view:SetScript("OnUpdate", function() if drag then B.ZoneDragStep() end end)
end

local spanW, spanH, midX, midY = 1, 1, 0.5, 0.5      -- the picture's size on screen, and what part of it is in the middle
local function Cursor()
    local x, y = GetCursorPosition()
    local es = view:GetEffectiveScale()
    return x / es, y / es
end
function B.ZoneDrag(on)
    if not (on and view) then drag = nil; return end
    local x, y = Cursor()
    drag = { x = x, y = y, mx = midX, my = midY }
end
function B.ZoneDragStep()
    if not drag then return end
    local x, y = Cursor()
    Touch()
    panX, panY = drag.mx - (x - drag.x) / spanW, drag.my + (y - drag.y) / spanH
    B.ZoneMapUpdate()
end

-- the pieces of one map, each with its place and size on the map's own picture
local function Pieces(map)
    local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(map)
    local layer = layers and layers[1]
    local files = layer and C_Map.GetMapArtLayerTextures(map, 1)
    if not files then return nil end
    local w, h, tw, th = layer.layerWidth, layer.layerHeight, layer.tileWidth, layer.tileHeight
    local out = { w = w, h = h }
    local cols = math.ceil(w / tw)
    for i, file in ipairs(files) do
        out[#out + 1] = { file = file, x = ((i - 1) % cols) * tw, y = math.floor((i - 1) / cols) * th, w = tw, h = th, r = 1, b = 1, level = 0 }
    end
    -- what has been explored is painted over the parchment
    local found = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures and C_MapExplorationInfo.GetExploredMapTextures(map)
    for _, o in ipairs(found or {}) do
        local wide, tall = math.ceil(o.textureWidth / tw), math.ceil(o.textureHeight / th)
        for j = 1, tall do
            for i = 1, wide do
                local pw = i < wide and tw or (o.textureWidth % tw)
                local ph = j < tall and th or (o.textureHeight % th)
                if pw == 0 then pw = tw end
                if ph == 0 then ph = th end
                -- the file behind an edge piece is the next power of two up
                local fw, fh = 16, 16
                while fw < pw do fw = fw * 2 end
                while fh < ph do fh = fh * 2 end
                local file = o.fileDataIDs[(j - 1) * wide + i]
                if file then
                    out[#out + 1] = { file = file, x = o.offsetX + (i - 1) * tw, y = o.offsetY + (j - 1) * th, w = pw, h = ph,
                        r = pw / fw, b = ph / fh, level = 1 }
                end
            end
        end
    end
    return out
end
B.MapPieces = Pieces

local function Where(map, unit)
    local pos = C_Map.GetPlayerMapPosition(map, unit)
    if not pos then return nil end
    local x, y = pos:GetXY()
    if not x or (x == 0 and y == 0) then return nil end
    return x, y
end

-- the minimap out of sight (or back) while something else stands in its place, its buttons kept
function B.MinimapBlank(on)
    local mm = Map()
    if not on then Back(); return end
    if not (mm and over) then return end
    if view then view:Hide() end
    Lift(mm)
    mm:SetAlpha(0)
    if mm.EnableMouse then mm:EnableMouse(false) end
    if mm.EnableMouseWheel then mm:EnableMouseWheel(false) end
    gone = true
end

function B.ZoneMapUpdate()
    local mm = Map()
    if B.RoutesDocked then Catch(mm, false); return false end
    if not (B.ZoneMapOn() and panel and panel:IsShown() and mm and C_Map and C_Map.GetBestMapForUnit) then Back(); Catch(mm, false); return false end
    local map = C_Map.GetBestMapForUnit("player")
    local px, py
    if map then px, py = Where(map, "player") end
    local inside = map and not px and IsInInstance and IsInInstance()
    if not (px or inside) then Back(); Catch(mm, false); return false end
    if map ~= home then home = map; Recentre() end
    if B.ZoneClose() then Back(); Catch(mm, true); return false end
    Catch(mm, false)
    if not view then BuildView() end
    if look then map = look; px, py = Where(map, "player") end       -- nil on a map you are not on
    local fresh = map ~= shownMap or not drawn
    if fresh then
        drawn = Pieces(map)
        shownMap = map
    end
    if not drawn then Back(); return false end

    view:ClearAllPoints()
    view:SetAllPoints(mm)
    local vw, vh = view:GetWidth(), view:GetHeight()
    local es = view:GetEffectiveScale() / mm:GetEffectiveScale()
    if not (vw and vh and vw > 0 and es > 0) then return false end
    local zoom = B.ZoneZoom()
    local s = math.max(vw / drawn.w, vh / drawn.h) * zoom
    -- you (or where you dragged to) in the middle, but never past the map's own edge
    spanW, spanH = drawn.w * s, drawn.h * s
    local ox = math.max(0, math.min(spanW - vw, (panX or px or 0.5) * spanW - vw / 2))
    local oy = math.max(0, math.min(spanH - vh, (panY or py or 0.5) * spanH - vh / 2))
    midX, midY = (ox + vw / 2) / spanW, (oy + vh / 2) / spanH

    used = #drawn
    for i, p in ipairs(drawn) do
        local t = tiles[i]
        if not t then
            t = view:CreateTexture(nil, "ARTWORK")
            t:AddMaskTexture(view.mask)
            tiles[i] = t
        end
        if fresh or t.file ~= p.file then
            t.file = p.file
            t:SetTexture(p.file)
            t:SetTexCoord(0, p.r, 0, p.b)
            if t.SetDrawLayer then t:SetDrawLayer("ARTWORK", p.level) end
        end
        t:SetSize(p.w * s, p.h * s)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", view, "TOPLEFT", p.x * s - ox, oy - p.y * s)
        t:Show()
    end
    for i = used + 1, #tiles do tiles[i]:Hide() end

    arrow:ClearAllPoints()
    local ax, ay = px and px * spanW - ox, py and py * spanH - oy
    if ax then arrow:SetPoint("CENTER", view, "TOPLEFT", ax, -ay) end
    arrow:SetShown(ax ~= nil and ax >= 0 and ax <= vw and ay >= 0 and ay <= vh)
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing and arrow.SetRotation then arrow:SetRotation(facing) end

    -- the group, as dots
    for i = 1, 4 do
        local x, y
        if UnitExists and UnitExists("party" .. i) then x, y = Where(map, "party" .. i) end
        local d = dots[i]
        if x then
            local at, up = x * drawn.w * s - ox, y * drawn.h * s - oy
            if not d then
                d = view:CreateTexture(nil, "OVERLAY", nil, 6)
                d:SetColorTexture(0.35, 0.65, 1, 1); d:SetSize(7, 7)
                dots[i] = d
            end
            d:ClearAllPoints()
            d:SetPoint("CENTER", view, "TOPLEFT", at, -up)
            d.at, d.up = at, up
            d:SetShown(at >= 0 and at <= vw and up >= 0 and up <= vh)
        elseif d then d:Hide() end
    end

    Reserve()
    if ax then B.MapClaim(ax, ay, 20, 20) end
    for i = 1, 4 do
        local d = dots[i]
        if d and d:IsShown() and d.at then B.MapClaim(d.at, d.up, 9, 9) end
    end
    local info = { view = view, map = map, ox = ox, oy = oy, vw = vw, vh = vh, spanW = spanW, spanH = spanH }
    if B.MapExtras then B.MapExtras(info) end
    Marks(map, s, ox, oy, vw, vh)
    if B.MapExtras then B.MapExtras(info, true) end
    Lift(mm)
    mm:SetAlpha(0)
    if mm.EnableMouse then mm:EnableMouse(false) end
    if mm.EnableMouseWheel then mm:EnableMouseWheel(false) end
    gone = true
    view:Show()
    return true
end

function B.SetZoneMap(on)
    B.DB().zoneMap = on and true or false
    if on and not B.MapPanelOn() then B.SetMapPanel(true) end
    drawn = nil
    if on then B.MinimapPanelUpdate() end
    B.ZoneMapUpdate()
end

local zm = CreateFrame("Frame")
local since, bad = 0, false
zm:SetScript("OnUpdate", function(_, dt)
    since = since + (dt or 0)
    if since < 0.1 then return end
    since = 0
    if not (B.ZoneMapOn() or gone) then return end
    local ok, why = pcall(B.ZoneMapUpdate)
    if not ok then
        pcall(Back)
        if not bad and geterrorhandler then bad = true; geterrorhandler()(why) end
    end
end)
for _, e in ipairs({ "MAP_EXPLORATION_UPDATED", "UI_SCALE_CHANGED" }) do pcall(zm.RegisterEvent, zm, e) end
zm:SetScript("OnEvent", function() drawn = nil end)
