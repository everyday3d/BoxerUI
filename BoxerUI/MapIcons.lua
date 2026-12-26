-- The little buttons that go with the minimap (tracking, calendar, the sundial, the group finder eye) can be dragged round
-- the edge of the minimap and stay where you leave them. Tracking and calendar start on the rim (they sat in the game's strip
-- across the top); the others stay where the game put them until you drag them.
--   /boxer mapicons reset   puts them all back
local ADDON, ns = ...
local B = ns.B

local ICONS = {
    { key = "tracking", name = "Tracking", default = 140, onMap = true, frame = function()
        local c = _G.MinimapCluster
        return (c and (c.Tracking or c.TrackingFrame)) or _G.MiniMapTracking or _G.MiniMapTrackingFrame end },
    { key = "calendar", name = "Calendar", default = 112, onMap = true, frame = function() return _G.GameTimeFrame end },
    { key = "landing",  name = "Landing page", frame = function() return _G.ExpansionLandingPageMinimapButton end },
    { key = "queue",    name = "Group finder", frame = function() return _G.QueueStatusButton or _G.MiniMapLFGFrame end },
    { key = "mail",     name = "Mail", default = 165, onMap = true, keepHidden = true, keepParent = true, frame = function()      -- the game shows it when there is mail
        local c = _G.MinimapCluster
        return (c and c.IndicatorFrame and c.IndicatorFrame.MailFrame) or _G.MiniMapMailFrame end },
    { key = "crafting", name = "Crafting orders", frame = function()
        local c = _G.MinimapCluster
        return c and c.IndicatorFrame and c.IndicatorFrame.CraftingOrderFrame end },
    { key = "difficulty", name = "Dungeon difficulty", frame = function()
        local c = _G.MinimapCluster
        return (c and c.InstanceDifficulty) or _G.MiniMapInstanceDifficulty end },
    { key = "zoomin",   name = "Zoom in",  frame = function() return _G.MinimapZoomIn end },
    { key = "zoomout",  name = "Zoom out", frame = function() return _G.MinimapZoomOut end },
    { key = "worldmap", name = "World map", frame = function() return _G.MiniMapWorldMapButton end },
}

local placing = false

local function Saved()
    local d = B.DB()
    d.mapIcons = d.mapIcons or {}
    return d.mapIcons
end

-- put a button on the rim of the minimap at an angle (degrees, 0 = right, 90 = up)
local function Put(f, angle)
    local mm = _G.Minimap
    if not (f and f.SetPoint and mm and mm.GetWidth) then return end
    if (B.MinimapPanelOn and B.MinimapPanelOn()) or (B.MapTabOpen and B.MapTabOpen()) then
        if not B.MinimapPanelBusy() then placing = true; B.MinimapPanelSlot(f); placing = false end
        return
    end
    local r = (mm:GetWidth() or 140) / 2 + 2
    local a = math.rad(angle)
    placing = true
    f:ClearAllPoints()
    f:SetPoint("CENTER", mm, "CENTER", r * math.cos(a), r * math.sin(a))
    placing = false
end

local hooked = {}
local driver = CreateFrame("Frame")      -- follows the mouse while a button is being dragged (the buttons' own OnUpdate is left alone)
local active

local function Follow()
    local f = active
    if not f then return end
    local mm = _G.Minimap
    local mx, my = mm:GetCenter()
    local s = mm:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    if not (mx and cx) then return end
    f.boxerAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
    Put(f, f.boxerAngle)
end

local function Stop()
    local f = active
    active = nil
    driver:SetScript("OnUpdate", nil)
    if f then
        f.boxerDragging = false
        if f.boxerAngle and f.boxerKey then Saved()[f.boxerKey] = f.boxerAngle end
    end
end

-- a press that moves more than a few pixels is a drag; a plain click still works as before
local function Watch(target, f)
    if not (target and target.HookScript) or hooked[target] then return end
    hooked[target] = true
    target:HookScript("OnMouseDown", function(_, btn)
        if btn ~= "LeftButton" then return end
        local sx, sy = GetCursorPosition()
        local armed = CreateFrame and driver
        driver:SetScript("OnUpdate", function()
            if not IsMouseButtonDown("LeftButton") then Stop(); return end
            if active then Follow(); return end
            local cx, cy = GetCursorPosition()
            if math.abs(cx - sx) + math.abs(cy - sy) > 8 then
                active = f; f.boxerDragging = true
                Follow()
            end
        end)
    end)
    target:HookScript("OnMouseUp", function() if not active then driver:SetScript("OnUpdate", nil) else Stop() end end)
end

local function Adopt(f, key, default, onMap, keepHidden, keepParent)
    if not (f and f.SetPoint and f.HookScript) or hooked[f] then return false end
    f.boxerKey = key
    if onMap and _G.Minimap then
        -- on the map itself, not in the game's header strip
        if not keepParent then f:SetParent(_G.Minimap) end   -- the mail icon asks its own parent to lay out: it must stay there
        f:SetFrameStrata("MEDIUM")
        f:SetFrameLevel((_G.Minimap:GetFrameLevel() or 1) + 8)
        f:SetAlpha(1)
        if f.Show and not keepHidden then f:Show() end
    end
    if f.EnableMouse then f:EnableMouse(true) end
    Watch(f, f)
    -- the real clickable part is often a child button (tracking has one)
    for _, c in ipairs({ f:GetChildren() }) do
        if c.IsObjectType and c:IsObjectType("Button") then Watch(c, f) end
    end
    if f.Button then Watch(f.Button, f) end
    -- the game puts these back now and then: keep them where the player left them
    if hooksecurefunc then
        hooksecurefunc(f, "SetPoint", function(self)
            if placing or self.boxerDragging then return end
            local angle = Saved()[key] or default
            if angle then Put(self, angle) end
        end)
    end
    local angle = Saved()[key] or default
    if angle then Put(f, angle) end
    return true
end

local SKIP = { Minimap = true, MinimapBackdrop = true, MinimapCompassTexture = true, CubbyholeButton = true,
    MinimapZoneTextButton = true, MiniMapBattlefieldFrame = false, BoxerUIRightStrip = true }

function B.MapIconsStart()
    local known = {}
    for _, e in ipairs(ICONS) do
        local ok, f = pcall(e.frame)
        if ok and f then
            known[f] = true
            pcall(Adopt, f, e.key, e.default, e.onMap, e.keepHidden, e.keepParent)
        end
    end
    -- every other little button sitting on the minimap (the sun, the clock face, anything the game adds)
    for _, parent in ipairs({ _G.Minimap, _G.MinimapBackdrop, _G.MinimapCluster }) do
        if parent and parent.GetChildren then
            for _, c in ipairs({ parent:GetChildren() }) do
                local n = c.GetName and c:GetName()
                if n and not known[c] and not SKIP[n] and not n:find("^LibDBIcon") and c.IsObjectType and c:IsObjectType("Button")
                    and not n:find("Questie") and not n:find("Pin") and (c:GetWidth() or 99) >= 20 and (c:GetWidth() or 99) <= 45 and (c:GetHeight() or 99) <= 45 then
                    pcall(Adopt, c, "auto_" .. n, nil, false)
                end
            end
        end
    end
end
function B.MapIconsReset()
    local d = B.DB(); d.mapIcons = nil
    B.Print("minimap buttons: back where the game puts them after /reload")
end

-- Tuck the minimap into the upper right corner, just under the zone name. Only the box holding the map is moved (not the
-- game's own movable frame, so Edit Mode is left alone), and only when the map is up in that corner to begin with.
local ASIDE, UNDER = 18, 16        -- room at the right and under the zone name for the buttons round the rim
function B.MinimapCorner()
    if B.DB().mapCorner == false or (B.MapLowOn and B.MapLowOn()) then return false end
    local c, mm = _G.MinimapCluster, _G.Minimap
    local box = c and c.MinimapContainer
    if not (box and mm and mm.GetRight and box.GetNumPoints) then return false end
    -- in a fight only a box the game lets us move (so a tucked panel can still come out)
    if InCombatLockdown and InCombatLockdown() and (not box.IsProtected or box:IsProtected()) then return false end
    local function Px(f, get) local v = f and f[get] and f[get](f); if type(v) == "number" then return v * f:GetEffectiveScale() end end
    local right, top = Px(mm, "GetRight"), Px(mm, "GetTop")
    local edge, roof = Px(UIParent, "GetRight"), Px(UIParent, "GetTop")
    if not (right and top and edge and roof) then return false end
    if right < edge * 0.7 or top < roof * 0.6 then return false end       -- they put the map somewhere else: leave it there
    -- in the panel the map has the panel's own size (a quarter of the screen's height, times your choice), not Edit Mode's
    local grown = false
    if B.MinimapPanelScale and B.MinimapPanelScale() and box.SetScale and box.GetScale and mm.GetWidth and UIParent.GetHeight then
        local want = UIParent:GetHeight() * 0.255 * 290 / 218 * (B.DB().mapSize or 1)
        local have = mm:GetWidth() * mm:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if have > 0 and math.abs(want - have) > 1 then
            box:SetScale(box:GetScale() * want / have)
            right, top, grown = Px(mm, "GetRight"), Px(mm, "GetTop"), true
        end
    end
    local plate = Px(c.BorderTop, "GetBottom") or roof
    local scale, ui = box:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local k = B.MinimapPanelScale and B.MinimapPanelScale()       -- in the panel: the places the panel has for it
    local tuck = k and B.MapTuckOffset and B.MapTuckOffset() or 0     -- how far the panel is put away to the right
    local dx = (edge + (tuck - (k and 0 or ASIDE)) * ui - right) / scale       -- in the panel the map fills the very corner
    local dy = ((k and roof or (plate - UNDER * ui)) - top) / scale
    if math.abs(dx) < 1 and math.abs(dy) < 1 then return grown end
    local points = {}
    for i = 1, box:GetNumPoints() do points[i] = { box:GetPoint(i) } end
    if #points == 0 then return false end
    box:ClearAllPoints()
    for _, p in ipairs(points) do box:SetPoint(p[1], p[2], p[3], (p[4] or 0) + dx, (p[5] or 0) + dy) end
    return true
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    -- the game lays the map out again now and then (Edit Mode, a change of screen size): look every couple of seconds
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(2, function() pcall(B.MinimapCorner) end) end
    if C_Timer and C_Timer.After then
        -- some of them are made a little after login
        for _, s in ipairs({ 1, 4, 10 }) do C_Timer.After(s, B.MapIconsStart) end
    else B.MapIconsStart() end
end)
