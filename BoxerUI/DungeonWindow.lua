BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The little window in a dungeon: time, gold, XP, deaths, and each boss's face, ticked off as they fall.
-- The numbers live in Run history. Idea from OneForAll's dungeon tracker (Smoergi).
local ADDON, ns = ...
local B = ns.B
local W, TILE, PER = 224, 38, 5

function B.DungeonWindowOn() return B.DB().dungeonOn ~= false end

local function Plain(s) return (tostring(s):lower():gsub("^the ", "")) end

-- the bosses of the dungeon you are in; a dungeon in wings gives all its wings
function B.BossesFor(instance)
    local all = B.DungeonBosses or {}
    local want = Plain(instance)
    local names = {}
    for name in pairs(all) do
        local n = Plain(name)
        if n == want or n:sub(1, #want + 1) == want .. ":" or n:sub(-#want - 1) == " " .. want then names[#names + 1] = name end
    end
    table.sort(names)
    local out = {}
    for _, name in ipairs(names) do
        for _, b in ipairs(all[name]) do out[#out + 1] = { name = b[1], npc = b[2], ids = b[3] } end
    end
    return out
end

function B.BossDown(run, boss)
    for _, id in ipairs(boss.ids) do if run.ids and run.ids[id] then return true end end
    for _, name in ipairs(run.bosses) do if name == boss.name then return true end end
    return false
end

local function Money(c)
    c = math.floor(c or 0)
    if c >= 10000 then return string.format("%dg %ds", math.floor(c / 10000), math.floor(c / 100) % 100) end
    if c >= 100 then return string.format("%ds %dc", math.floor(c / 100), c % 100) end
    return c .. "c"
end
B.ShortMoney = Money

local function Clock(s)
    s = math.max(0, math.floor(s))
    if s >= 3600 then return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local frame, ticker, closedFor, Home

local function Glass(f)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], 0.88)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7)
end

local function Place()
    local at = B.DB().dungeonAt
    frame:ClearAllPoints()
    if at then frame:SetPoint(at[1], UIParent, at[2], at[3], at[4]) else frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -180) end
end

local function Text(parent, font, point, x, y)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint(point, x, y)
    return t
end

local function Build()
    if frame then return end
    frame = CreateFrame("Frame", "BoxerUIDungeon", UIParent, "BackdropTemplate")
    frame:SetSize(W, 100)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(f) if not f.docked then f:StartMoving() end end)
    frame:SetScript("OnDragStop", function(f)
        if f.docked then return end
        f:StopMovingOrSizing()
        local point, _, rel, x, y = f:GetPoint(1)
        if point then B.DB().dungeonAt = { point, rel, x, y } end
    end)
    Glass(frame)
    frame.title = Text(frame, "GameFontNormal", "TOPLEFT", 10, -9)
    frame.title:SetWidth(W - 40); frame.title:SetJustifyH("LEFT"); frame.title:SetWordWrap(false)
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(18, 18); close:SetPoint("TOPRIGHT", -5, -5)
    close.x = Text(close, "GameFontHighlight", "CENTER", 0, 0); close.x:SetText("x")
    close:SetScript("OnClick", function() closedFor = frame.run; frame:Hide(); Home() end)
    frame.stats = {}
    for i, label in ipairs({ "Time", "Gold", "XP", "Deaths" }) do
        local x = 10 + (i - 1) * 53
        local head = Text(frame, "GameFontDisableSmall", "TOPLEFT", x, -28)
        head:SetText(label)
        frame.stats[i] = Text(frame, "GameFontHighlightSmall", "TOPLEFT", x, -41)
    end
    frame.count = Text(frame, "GameFontNormalSmall", "TOPLEFT", 10, -58)
    frame.tiles = {}
    Place()
end

local function Tile(i)
    local t = frame.tiles[i]
    if t then return t end
    t = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    t:SetSize(TILE, TILE)
    Glass(t)
    t:SetPoint("TOPLEFT", 10 + ((i - 1) % PER) * (TILE + 3), -74 - math.floor((i - 1) / PER) * (TILE + 3))
    -- behind the face, for a creature the game has not told us about yet
    t.skull = t:CreateTexture(nil, "ARTWORK")
    t.skull:SetPoint("CENTER"); t.skull:SetSize(TILE - 14, TILE - 14)
    t.skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    t.face = CreateFrame("PlayerModel", nil, t)
    t.face:SetPoint("TOPLEFT", 1, -1); t.face:SetPoint("BOTTOMRIGHT", -1, 1)
    t.over = CreateFrame("Frame", nil, t)
    t.over:SetAllPoints(t); t.over:SetFrameLevel(t.face:GetFrameLevel() + 2)
    t.check = t.over:CreateTexture(nil, "OVERLAY")
    t.check:SetSize(22, 22); t.check:SetPoint("BOTTOMRIGHT", 3, -3)
    t.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    t:EnableMouse(true)
    t:SetScript("OnEnter", function(self)
        if not self.boss then return end
        if B.BossCard then B.BossCard(self, self.boss, self.down); return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.boss.name, 1, 0.82, 0.2)
        GameTooltip:AddLine(self.down and "Down" or "Still up", self.down and 0.49 or 0.8, self.down and 0.89 or 0.8, self.down and 0.55 or 0.8)
        GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide(); if B.BossCardHide then B.BossCardHide() end end)
    t:SetScript("OnHide", function() if B.BossCardHide then B.BossCardHide() end end)
    frame.tiles[i] = t
    return t
end

local function Face(t, npc)
    if t.npc == npc and t.drawn then return end
    t.npc, t.drawn = npc, false
    t.face:ClearModel()
    if npc == 0 then return end
    pcall(t.face.SetCreature, t.face, npc)
    pcall(t.face.SetPortraitZoom, t.face, 1)
    -- a creature not seen yet has no model to draw: ask again at the next tick
    local file = t.face.GetModelFileID and t.face:GetModelFileID()
    t.drawn = (file or 0) ~= 0
end

local function Stop()
    if ticker then ticker:Cancel(); ticker = nil end
end

-- in the quest drawer when ours is on; on its own otherwise
function Home()
    if B.TrackerHost and B.TrackerHost(frame) then
        frame.docked = true
    elseif frame.docked and not (InCombatLockdown and InCombatLockdown()) then
        frame.docked = false
        frame:SetParent(UIParent); frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true); frame:SetWidth(W)
        Place()
    end
end

-- draw it, or put it away when the run is not on
function B.DungeonWindow()
    local run = B.RunCurrent and B.RunCurrent()
    if not (run and B.DungeonWindowOn()) then
        if frame then frame:Hide(); Home() end
        Stop()
        return
    end
    Build()
    if frame.run ~= run then
        frame.run = run
        frame.bosses = B.BossesFor(run.name)
    end
    if closedFor == run then frame:Hide(); Home(); return end
    frame.title:SetText(run.name)
    frame.stats[1]:SetText(Clock(time() - run.start))
    frame.stats[2]:SetText(Money(run.gold))
    frame.stats[3]:SetText(tostring(run.xp or 0))
    frame.stats[4]:SetText(tostring(run.deaths))
    local down = 0
    for i, boss in ipairs(frame.bosses) do
        local t = Tile(i)
        t.boss, t.down = boss, B.BossDown(run, boss)
        if t.down then down = down + 1 end
        Face(t, boss.npc)
        t.face:SetAlpha(t.down and 0.3 or 1)
        t.check:SetShown(t.down)
        if B.BossMark then B.BossMark(t, boss, t.down, i == 1) end
        t:Show()
    end
    for i = #frame.bosses + 1, #frame.tiles do frame.tiles[i]:Hide() end
    local rows = math.ceil(#frame.bosses / PER)
    frame.count:SetText(#frame.bosses > 0 and (down .. " / " .. #frame.bosses .. " bosses down") or (#run.bosses .. " bosses down"))
    frame:SetHeight(rows > 0 and (76 + rows * (TILE + 3) + 6) or 76)
    frame:Show()
    Home()
    if frame.docked and frame.peeked ~= run and B.TrackerPeek then frame.peeked = run; B.TrackerPeek() end
    if not ticker and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(1, B.DungeonWindow) end
end

function B.SetDungeonWindow(on)
    B.DB().dungeonOn = on and true or false
    closedFor = nil
    B.DungeonWindow()
    B.Print("Dungeon window " .. (on and "on" or "off"))
end
