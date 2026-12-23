-- Herbs and ore sparkle as you come near. The game always picks one nearby thing you can use (the "soft target"); with a
-- few game settings it gives that object a nameplate, and when its cursor is the herb or mining one, the sparkle sits there.
-- Quest things lying on the ground get the game's own loot glow, switched on here too. The settings are saved first and put
-- back when this is switched off, or BoxerUI is. On to start with. The technique is Lueur's
-- (Armytille) by way of OneForAll (Smoergi).
local ADDON, ns = ...
local B = ns.B

local UNIT = "softinteract"
local CVARS = { SoftTargetInteract = 3, SoftTargetIconGameObject = 1, SoftTargetInteractRange = 15,
                SoftTargetInteractArc = 2, SoftTargetInteractOnlyInRange = 0, SoftTargetNameplateInteract = 0,
                outlineModeShowLootEffectWhenDisabled = 1 }          -- the glow on quest things

function B.SparkleOn() return B.DB().sparkle ~= false end

local function Fighting() return InCombatLockdown and InCombatLockdown() end
local function Get(n) local ok, v = pcall(C_CVar.GetCVar, n); return ok and v or nil end
local function Put(n, v) local now = Get(n); if now ~= nil and now ~= tostring(v) then pcall(C_CVar.SetCVar, n, tostring(v)) end end

-- with a controller the game runs its own interact target, and changing it gets actions blocked: leave it be
local function Pad()
    if Get("GamePadEnable") ~= "1" then return false end
    local ids = C_GamePad and C_GamePad.GetAllDeviceIDs and C_GamePad.GetAllDeviceIDs()
    return type(ids) == "table" and #ids > 0
end

-- every setting back as it was (the tick itself is left alone)
function B.SparkleRestore()
    local db = B.DB()
    if not db.sparkleSaved or Fighting() or not C_CVar then return end
    for n, v in pairs(db.sparkleSaved) do Put(n, v) end
    db.sparkleSaved = nil
end

local function Apply()
    if Fighting() or not C_CVar then return false end
    local db = B.DB()
    if B.SparkleOn() and not Pad() then
        db.sparkleSaved = db.sparkleSaved or {}
        for n in pairs(CVARS) do if db.sparkleSaved[n] == nil then db.sparkleSaved[n] = Get(n) end end
        for n, v in pairs(CVARS) do if n ~= "SoftTargetNameplateInteract" then Put(n, v) end end
    else
        B.SparkleRestore()
    end
    return true
end

-- "herb", "ore" or nothing: read off the picture the game would put on your cursor
local probe
function B.NodeKind(unit)
    local ok, object = pcall(UnitIsGameObject, unit)
    if not ok or object ~= true then return nil end
    probe = probe or UIParent:CreateTexture(nil, "BACKGROUND")
    probe:Hide()
    if not (SetUnitCursorTexture and pcall(SetUnitCursorTexture, probe, unit, nil, true)) then return nil end
    local tex = probe:GetTexture()
    if type(tex) == "number" and GetFileIDFromPath then
        for file, kind in pairs({ GatherHerbs = "herb", UnableGatherHerbs = "herb", Mine = "ore", UnableMine = "ore" }) do
            if GetFileIDFromPath("Interface\\Cursor\\" .. file) == tex then return kind end
        end
        return nil
    end
    local name = type(tex) == "string" and tex:lower() or ""
    if name:find("gather", 1, true) then return "herb" end
    if name:find("mine", 1, true) then return "ore" end
end

local COLOUR = { herb = { 0.55, 1.0, 0.45 }, ore = { 1.0, 0.78, 0.30 } }
local glow
local function Build()
    glow = CreateFrame("Frame")
    glow:SetSize(1, 1)
    glow.stars = {}
    for i = 1, 7 do
        local t = glow:CreateTexture(nil, "OVERLAY")
        t:SetTexture("Interface\\Cooldown\\star4"); t:SetBlendMode("ADD")
        glow.stars[i] = { t = t, age = i / 7, x = 0, y = 0 }
    end
    glow:SetScript("OnUpdate", function(self, dt)
        for i, s in ipairs(self.stars) do
            s.age = s.age + dt * 0.8
            if s.age >= 1 then s.age = 0; s.x, s.y = math.random(-40, 40), math.random(-30, 30) end
            local shine = math.sin(s.age * math.pi)
            s.t:SetPoint("CENTER", self, "CENTER", s.x, s.y + s.age * 14)
            local size = (i == 1 and 90 or 40) * (0.4 + 0.6 * shine)
            s.t:SetSize(size, size)
            s.t:SetAlpha(shine)
        end
    end)
    glow:Hide()
end

local function Hide() if glow then glow:Hide(); glow:ClearAllPoints(); glow:SetParent(nil) end end

local function Look()
    if not B.SparkleOn() or Pad() then Hide(); return end
    local kind = B.NodeKind(UNIT)
    -- only a herb or a vein gets a nameplate, so nothing else grows one
    if not Fighting() then Put("SoftTargetNameplateInteract", kind and 1 or 0) end
    local plate = kind and C_NamePlate and C_NamePlate.GetNamePlateForUnit(UNIT)
    if not plate then Hide(); return end
    if not glow then Build() end
    local c = COLOUR[kind]
    for _, s in ipairs(glow.stars) do s.t:SetVertexColor(c[1], c[2], c[3]) end
    glow:SetParent(plate); glow:ClearAllPoints(); glow:SetPoint("CENTER", plate, "CENTER", 0, -45)
    if glow.SetIgnoreParentAlpha then glow:SetIgnoreParentAlpha(true) end
    glow:Show()
end

local ev = CreateFrame("Frame")
B.sparkleEvents = ev
local EVENTS = { "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then Apply(); Look()
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- settings cannot change in a fight: shut the nameplate switch just before it
        Put("SoftTargetNameplateInteract", 0); Hide()
    elseif event == "PLAYER_REGEN_ENABLED" then Apply(); Look()
    else Look() end
end)

local function Listen()
    for _, e in ipairs(EVENTS) do
        if B.SparkleOn() then pcall(ev.RegisterEvent, ev, e) else pcall(ev.UnregisterEvent, ev, e) end
    end
end

function B.SetSparkle(on)
    B.DB().sparkle = on and true or false
    Listen()
    if not Apply() then pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED") end
    Look()
    B.Print("Herb, ore and quest sparkle " .. (on and "on" or "off"))
end

function B.SparkleStart()
    Listen()
    if B.SparkleOn() or B.DB().sparkleSaved then pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD") end
end
