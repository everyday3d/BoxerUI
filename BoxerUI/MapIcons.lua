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
                    and (c:GetWidth() or 99) <= 45 and (c:GetHeight() or 99) <= 45 then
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

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if C_Timer and C_Timer.After then
        -- some of them are made a little after login
        for _, s in ipairs({ 1, 4, 10 }) do C_Timer.After(s, B.MapIconsStart) end
    else B.MapIconsStart() end
end)
