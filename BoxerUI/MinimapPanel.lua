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
    if not B.MapPanelOn() then return nil end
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

-- one of the minimap's buttons into its place in the row
function B.MinimapPanelSlot(f)
    local i, k = slots[f], B.MinimapPanelScale()
    if not (i and k and over) then return false end
    local size = f.GetWidth and f:GetWidth()
    if type(size) ~= "number" or size <= 0 then return false end
    local scale = math.max(18, 23 * k) / size * UIParent:GetEffectiveScale() / ((f.GetParent and f:GetParent() and f:GetParent():GetEffectiveScale()) or UIParent:GetEffectiveScale())
    f:SetScale(scale)
    if f.SetFrameStrata then f:SetFrameStrata("MEDIUM") end      -- the map lies under the whole row now
    local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    busy = true
    f:ClearAllPoints()
    f:SetPoint("CENTER", over, "TOPRIGHT", -(20 * k + (i - 1) * math.max(20, 27 * k)) / s, -272 * k / s)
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
    for _, parent in ipairs({ Map() or false, _G.MinimapBackdrop or false, c or false }) do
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
        Tell()
        return false
    end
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
    panel:ClearAllPoints(); panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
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
