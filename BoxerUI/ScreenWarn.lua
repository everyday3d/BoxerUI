-- Low health: glass cracks creep in from the corners, further the lower you go, and pull back as you are healed.
-- Low mana: bubbles drift up the edges. The game hides these numbers from addons in a fight, so I never read them:
-- the game turns them into how see-through each picture is (a curve), and I hand that straight to the picture.
-- Pictures only, under everything else: they catch no clicks and touch no targeting.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\warn_"
local function Secret(v) return issecretvalue and issecretvalue(v) end

local MANA_CLASS = { MAGE = true, PRIEST = true, WARLOCK = true, PALADIN = true, SHAMAN = true, HUNTER = true, DRUID = true }

-- off until switched on
function B.HealthArtOn() return B.DB().lowHealthArt == true end
function B.ManaArtOn() return B.DB().lowManaArt == true end

-- a curve is a line through points: share of health or mana (0 to 1) in, how see-through out
local function Curve(points)
    local c = C_CurveUtil.CreateCurve()
    c:SetType(Enum.LuaCurveType.Linear)
    for _, p in ipairs(points) do c:AddPoint(p[1], p[2]) end
    return c
end

local root, health, mana
local bubbles = {}

local function Layer(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    return f
end

local function Full(parent, name, r, g, b)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(MEDIA .. name); t:SetAllPoints(parent)
    if r then t:SetVertexColor(r, g, b) end
    return t
end

local function Build()
    if root then return true end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve and UnitHealthPercent and UnitPowerPercent) then return false end
    root = CreateFrame("Frame", "BoxerUIScreenWarn", UIParent)
    root:SetFrameStrata("BACKGROUND")
    root:SetAllPoints(UIParent)

    health = Layer(root)
    health.gates = {}
    local function Gate(name, points, r, g, b)
        local f = Layer(health)
        Full(f, name, r, g, b)
        f:SetAlpha(0)
        health.gates[#health.gates + 1] = { frame = f, curve = Curve(points) }
    end
    Gate("edge", { { 0, 1 }, { 0.2, 0.7 }, { 0.38, 0 }, { 1, 0 } }, 0.8, 0.05, 0.08)
    for i, at in ipairs({ 0.35, 0.28, 0.2, 0.12 }) do
        Gate("crack" .. i, { { 0, 1 }, { at - 0.03, 1 }, { at, 0 }, { 1, 0 } })
    end
    -- a heartbeat: quick, quick, rest
    local beat = health:CreateAnimationGroup()
    beat:SetLooping("REPEAT")
    for i, step in ipairs({ { 0.7, 1, 0.18 }, { 1, 0.78, 0.18 }, { 0.78, 0.96, 0.18 }, { 0.96, 0.7, 0.9 } }) do
        local a = beat:CreateAnimation("Alpha")
        a:SetOrder(i); a:SetFromAlpha(step[1]); a:SetToAlpha(step[2]); a:SetDuration(step[3])
    end
    beat:Play()

    mana = Layer(root)
    mana:SetAlpha(0)
    mana.curve = Curve({ { 0, 1 }, { 0.17, 1 }, { 0.2, 0 }, { 1, 0 } })
    Full(mana, "edge", 0.18, 0.49, 1):SetAlpha(0.75)
    for i = 0, 29 do
        local t = mana:CreateTexture(nil, "OVERLAY")
        t:SetTexture(MEDIA .. "bubble")
        local size = 10 + (i * 7) % 8 * 3
        t:SetSize(size, size)
        local bottom = i >= 22
        bubbles[#bubbles + 1] = {
            tex = t, bottom = bottom, left = i % 2 == 0, size = size, phase = i,
            x = bottom and (i - 22) / 8 + 0.07 or ((i * 13) % 34) / 340 + 0.015,      -- share of the screen across
            y = ((i * 53) % 230) / 230, speed = (9 + (i * 5) % 14) / 230,
        }
    end
    local wait = 0
    mana:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + elapsed
        if wait < 0.03 then return end
        wait = 0
        B.ManaDrift(GetTime())
    end)
    return true
end

-- where each bubble is at a moment: up it goes, wobbling, fading near the top of its climb
function B.ManaDrift(now)
    if not root then return end
    local w, h = root:GetWidth(), root:GetHeight()
    for _, k in ipairs(bubbles) do
        local climb = k.bottom and h * 0.3 or h * 1.05
        local rise = (k.y + now * k.speed * (k.bottom and 3 or 1)) % 1
        local x = k.x * w
        if not (k.bottom or k.left) then x = w - x end
        k.tex:ClearAllPoints()
        k.tex:SetPoint("CENTER", root, "BOTTOMLEFT", x + math.sin(now * 1.4 + k.phase) * 6, rise * climb - 10)
        k.tex:SetAlpha(0.75 * math.min(1, (1 - rise) / 0.35))
    end
end

local function Share(fn, ...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
end

function B.WarnPaint()
    if not Build() then return end
    local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
    dead = dead and not Secret(dead)
    health:SetShown(B.HealthArtOn() and not dead)
    local usesMana = MANA_CLASS[select(2, UnitClass("player")) or ""]
    mana:SetShown(B.ManaArtOn() and usesMana and not dead and true or false)
    if health:IsShown() then
        for _, gate in ipairs(health.gates) do
            local v = Share(UnitHealthPercent, "player", true, gate.curve)
            if v ~= nil then gate.frame:SetAlpha(v) end
        end
    end
    if mana:IsShown() then
        local v = Share(UnitPowerPercent, "player", 0, false, mana.curve)
        if v ~= nil then mana:SetAlpha(v) end
    end
end
function B.SetHealthArt(on) B.DB().lowHealthArt = on and true or false; B.WarnPaint() end
function B.SetManaArt(on) B.DB().lowManaArt = on and true or false; B.WarnPaint() end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER" }) do
            self:RegisterUnitEvent(e, "player")
        end
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do self:RegisterEvent(e) end
    end
    B.WarnPaint()
end)
