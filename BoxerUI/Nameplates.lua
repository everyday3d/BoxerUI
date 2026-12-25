BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's nameplates (experimental, off to start with): a glass pill over each enemy's plate, with the name, a health bar
-- that goes by threat, and a cast bar that says what is being cast and whether it can be stopped.
--
-- How it keeps clear of errors (same rules as the action bars):
--   * Our plate is an ordinary frame that is a child of the game's plate. The game's own plate art is only made see-through
--     (alpha 0), never hidden, moved or unparented, so no protected call is made on it, in or out of combat.
--   * Nothing on the game's plate is called except that one alpha, and a hook sets it back if the game changes it.
--   * Values the game may hide (health, threat, cast times, "cannot be interrupted") are only passed on to bars and to
--     SetAlphaFromBoolean, never compared. Where there is nothing readable the plate falls back to its plain colours.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local W, H, CH = 132, 14, 11          -- plate width and health height; cast bar height

function B.PlatesDB()
    local db = B.DB()
    db.plates = db.plates or { on = false, role = "auto", classColor = true }
    return db.plates
end
function B.PlatesOn() return B.PlatesDB().on == true end

local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function Get(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end
local function Plain(fn, ...)
    local v = Get(fn, ...)
    if v == nil or Hidden(v) then return nil end
    return v
end
local function Has(v) return type(v) ~= "nil" end
local function Fill(bar, value, top)
    if Has(value) and Has(top) then bar:SetMinMaxValues(0, top); bar:SetValue(value)
    else bar:SetMinMaxValues(0, 1); bar:SetValue(0) end
end

-- whether the player is tanking: set by hand, or from the group role
function B.PlateRole()
    local r = B.PlatesDB().role
    if r == "tank" or r == "dps" then return r end
    local role = UnitGroupRolesAssigned and Plain(UnitGroupRolesAssigned, "player")
    return role == "TANK" and "tank" or "dps"
end

-- the health colour: threat while in a fight, else class (players) or how the unit feels about you
function B.PlateColor(unit)
    if Plain(UnitIsTapDenied, unit) then return 0.45, 0.45, 0.45 end
    local status = (UnitAffectingCombat and Plain(UnitAffectingCombat, unit)) and Plain(UnitThreatSituation, "player", unit) or nil
    if status then
        if B.PlateRole() == "tank" then
            if status >= 3 then return 0.2, 0.8, 0.35 end        -- you hold it
            if status == 2 then return 0.95, 0.8, 0.2 end        -- slipping
            if status == 1 then return 0.95, 0.55, 0.15 end      -- about to lose it
            return 0.9, 0.2, 0.2                                  -- someone else has it
        else
            if status >= 3 then return 0.95, 0.15, 0.15 end      -- it is on you
            if status == 2 then return 0.95, 0.55, 0.15 end      -- nearly
            if status == 1 then return 0.95, 0.8, 0.2 end        -- building
        end
    end
    if Plain(UnitIsPlayer, unit) and B.PlatesDB().classColor ~= false then
        local ok, _, class = pcall(UnitClass, unit)
        local c = ok and not Hidden(class) and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    local reaction = Plain(UnitReaction, unit, "player")
    if reaction then
        if reaction <= 3 then return 0.8, 0.22, 0.22 end
        if reaction == 4 then return 0.9, 0.75, 0.15 end
        return 0.25, 0.7, 0.3
    end
    return 0.8, 0.22, 0.22
end

local plates, byUnit, pool = {}, {}, {}

local function Shaped(owner, tex, anchor)
    local m = owner:CreateMaskTexture()
    m:SetTexture(MEDIA .. "pill.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(anchor)
    tex:AddMaskTexture(m)
end

local function Make()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(W, H)
    f:SetFrameStrata("BACKGROUND")
    local rim = f:CreateTexture(nil, "BACKGROUND")
    rim:SetTexture(MEDIA .. "pill.tga")
    rim:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    rim:SetPoint("TOPLEFT", -1.5, 1.5); rim:SetPoint("BOTTOMRIGHT", 1.5, -1.5)
    f.rim = rim
    local back = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    back:SetTexture(MEDIA .. "pill.tga")
    back:SetVertexColor(0.04, 0.04, 0.06, 0.92)
    back:SetAllPoints()
    local hp = CreateFrame("StatusBar", nil, f)
    hp:SetAllPoints()
    hp:SetStatusBarTexture(WHITE)
    Shaped(hp, hp:GetStatusBarTexture(), f)
    f.health = hp
    f.nameText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.nameText:SetPoint("BOTTOM", f, "TOP", 0, 3)
    f.hpText = hp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.hpText:SetPoint("CENTER")
    -- the cast bar under it
    local cast = CreateFrame("StatusBar", nil, f)
    cast:SetSize(W - 18, CH)
    cast:SetPoint("TOP", f, "BOTTOM", 9, -4)
    cast:SetStatusBarTexture(WHITE)
    cast:SetStatusBarColor(0.95, 0.72, 0.18)
    local cback = cast:CreateTexture(nil, "BACKGROUND")
    cback:SetAllPoints(); cback:SetColorTexture(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.92)
    -- grey over the bar when the cast cannot be stopped (a value the game may hide: only an alpha is set from it)
    local shield = cast:CreateTexture(nil, "ARTWORK", nil, 2)
    shield:SetAllPoints(); shield:SetColorTexture(0.55, 0.57, 0.62, 1)
    cast.shield = shield
    cast.icon = cast:CreateTexture(nil, "ARTWORK")
    cast.icon:SetSize(CH + 3, CH + 3)
    cast.icon:SetPoint("RIGHT", cast, "LEFT", -3, 0)
    cast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cast.text = cast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cast.text:SetPoint("LEFT", 4, 0)
    cast.text:SetPoint("RIGHT", -4, 0)
    cast.text:SetJustifyH("LEFT")
    cast:Hide()
    f.cast = cast
    f:Hide()
    return f
end

local function Casting(unit)
    local ok, name, _, texture, start, finish = pcall(UnitCastingInfo or error, unit)
    if ok and Has(name) then return name, texture, start, finish, false end
    ok, name, _, texture, start, finish = pcall(UnitChannelInfo or error, unit)
    if ok and Has(name) then return name, texture, start, finish, true end
end

local function Shielded(unit, channel)
    local read = channel and UnitChannelInfo or UnitCastingInfo
    if not read then return nil end
    local got = { pcall(read, unit) }
    if got[1] then return got[(channel and 7 or 8) + 1] end
end

local function Step(cast)
    if not cast.finish then return end
    local now = GetTime()
    if now >= cast.finish then cast:Hide(); return end
    cast:SetValue(cast.channel and (cast.finish - now) or (now - cast.start))
end

local function PaintCast(p)
    local cast, unit = p.cast, p.unit
    local name, texture, start, finish, channel = Casting(unit)
    if not Has(name) then cast.finish = nil; cast:Hide(); return end
    cast.text:SetText(name)
    cast.icon:SetTexture(texture)
    cast.channel = channel
    local shielded = Shielded(unit, channel)
    if Hidden(shielded) then
        if cast.shield.SetAlphaFromBoolean then cast.shield:SetAlphaFromBoolean(shielded, 0.85, 0) else cast.shield:SetAlpha(0) end
    else
        cast.shield:SetAlpha(shielded and 0.85 or 0)
    end
    if Has(start) and Has(finish) and not Hidden(start) and not Hidden(finish) then
        cast.start, cast.finish = start / 1000, finish / 1000
        cast:SetMinMaxValues(0, cast.finish - cast.start)
        cast:Show()
        Step(cast)
    else
        local get = channel and UnitChannelDuration or UnitCastingDuration
        local ok, timing = pcall(get or error, unit)
        cast.finish = nil
        if ok and Has(timing) and cast.SetTimerDuration and pcall(cast.SetTimerDuration, cast, timing) then cast:Show() else cast:Hide() end
    end
end

local function PaintHealth(p)
    local unit = p.unit
    local hp, most = Get(UnitHealth, unit), Get(UnitHealthMax, unit)
    Fill(p.health, hp, most)
    local r, g, b = B.PlateColor(unit)
    p.health:SetStatusBarColor(r, g, b)
    if Has(hp) and pcall(p.hpText.SetText, p.hpText, hp) then else p.hpText:SetText("") end
end

local function PaintName(p)
    local name = Get(UnitName, p.unit)
    if Has(name) and pcall(p.nameText.SetText, p.nameText, name) then else p.nameText:SetText("") end
end

local function PaintTarget(p)
    local isTarget = Plain(UnitIsUnit, p.unit, "target")
    p:SetScale(isTarget and 1.15 or 1)
    p:SetAlpha(isTarget and 1 or (Plain(UnitIsUnit, p.unit, "target") == nil and 1 or 0.85))
    p.rim:SetVertexColor(isTarget and 1 or 0.31, isTarget and 0.95 or 0.82, isTarget and 0.6 or 0.77, isTarget and 1 or 0.9)
end

local function PaintAll(p)
    PaintName(p); PaintHealth(p); PaintTarget(p); PaintCast(p)
end

-- the game's plate art goes see-through: only its alpha is touched, and a hook puts it back if the game changes it
local function Quiet(plate, p)
    local uf = plate.UnitFrame
    if not uf then return end
    p.game = uf
    if uf.SetAlpha then pcall(uf.SetAlpha, uf, 0) end
    if not uf.boxerHooked and hooksecurefunc and uf.SetAlpha then
        uf.boxerHooked = true
        local setting = false
        hooksecurefunc(uf, "SetAlpha", function(self, a)
            if setting or a == 0 or not self.boxerOwned then return end
            setting = true; pcall(self.SetAlpha, self, 0); setting = false
        end)
    end
    uf.boxerOwned = true
end
local function Give(p)
    local uf = p.game
    if uf then uf.boxerOwned = false; if uf.SetAlpha then pcall(uf.SetAlpha, uf, 1) end end
    p.game = nil
end

local function Wanted(unit)
    return B.PlatesOn() and Plain(UnitCanAttack, "player", unit) == true
end

local function Add(unit)
    if not Wanted(unit) then return end
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    local p = table.remove(pool) or Make()
    p.unit = unit
    byUnit[unit] = p
    p:SetParent(plate)
    p:ClearAllPoints()
    p:SetPoint("CENTER", plate, "CENTER", 0, 0)
    Quiet(plate, p)
    p:Show()
    PaintAll(p)
end

local function Remove(unit)
    local p = byUnit[unit]
    if not p then return end
    byUnit[unit] = nil
    p:Hide()
    p.cast:Hide()
    p:SetParent(UIParent)
    Give(p)
    p.unit = nil
    pool[#pool + 1] = p
end

local function EachPlate(fn) for _, p in pairs(byUnit) do fn(p) end end

function B.RefreshPlates()
    EachPlate(function(p) PaintAll(p) end)
end

function B.SetPlates(on)
    B.PlatesDB().on = on and true or false
    if on then
        if C_NamePlate and C_NamePlate.GetNamePlates then
            for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
                local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
                if unit then Add(unit) end
            end
        end
    else
        local units = {}
        for unit in pairs(byUnit) do units[#units + 1] = unit end
        for _, unit in ipairs(units) do Remove(unit) end
    end
    B.Print(on and "enemy nameplates are BoxerUI's" or "the game's nameplates are back")
    if B.Refresh then B.Refresh() end
end

function B.StartPlates()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED", "UNIT_HEALTH", "UNIT_MAXHEALTH",
        "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_NAME_UPDATE", "UNIT_FACTION", "PLAYER_REGEN_ENABLED",
        "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
        "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if not B.PlatesOn() then return end
        if event == "NAME_PLATE_UNIT_ADDED" then Add(unit)
        elseif event == "NAME_PLATE_UNIT_REMOVED" then Remove(unit)
        elseif event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
            EachPlate(function(p) PaintHealth(p); PaintTarget(p) end)
        else
            local p = byUnit[unit]
            if not p then return end
            if event:find("^UNIT_SPELLCAST") then PaintCast(p)
            elseif event == "UNIT_NAME_UPDATE" then PaintName(p)
            else PaintHealth(p) end
        end
    end)
    -- the cast bars run from the clock
    ev:SetScript("OnUpdate", function() EachPlate(function(p) if p.cast:IsShown() then Step(p.cast) end end) end)
    B.plateEvents = ev
end
