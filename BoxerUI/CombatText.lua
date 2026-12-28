BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's scrolling combat text (experimental, off to start with): two small areas, "Out" (what you do to your target) and
-- "In" (what hits you and heals you). The "blizzard" style (the usual one) works like the game's own numbers: they rise off the
-- nameplate of what you hit, one per hit, and crits punch in big. Three more styles stay in the two areas and merge quick hits.
-- Written from scratch for BoxerUI. Ideas only from the way other combat text addons cope with Forever, which hides the combat log.
--
-- What it can know: the game tells an addon what happened to a unit (UNIT_COMBAT: the kind of hit, crit flag, amount, school),
-- not who did it. The game's own damage numbers are only ever yours, so with "only mine" (the usual setting) they take over
-- in a group, ours show your damage while you are alone, and only heals show on you. "Out" is what happens to your target (and, if you ask for it, to enemy nameplates) while you are in combat;
-- in a group another player's hit on your target can show too. "In" is what happens to you. Amounts the game hides are never
-- read, only handed to the text to fill in. This is a limit of the game, not something to hide.
local ADDON, ns = ...
local B = ns.B

local FONT = DAMAGE_TEXT_FONT or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local DURATION = { blizzard = 1.5, scroll = 1.9, pop = 1.4, fountain = 1.7 }
local RISE = 110
local MERGE = 0.2             -- seconds: readable hits of one kind this close together become one number

function B.CombatTextDB()
    local db = B.DB()
    db.sct = db.sct or { on = false, style = "blizzard", size = 22, nameplates = false, heals = true, incoming = true,
                         areas = { out = { x = 140, y = 60 }, inc = { x = -140, y = 60 } } }
    local d = db.sct
    if not d.blizz then d.blizz, d.style = true, "blizzard" end      -- once: settings saved before this style existed
    -- once: area spells hit enemies you have not targeted, so their nameplates count unless you say otherwise
    if not d.aoe then d.aoe, d.nameplates = true, true end
    if d.mine == nil then d.mine = true end      -- only your own damage, and heals on you
    d.areas = d.areas or {}
    d.areas.out = d.areas.out or { x = 140, y = 60 }
    d.areas.inc = d.areas.inc or { x = -140, y = 60 }
    return d
end
function B.CombatTextOn() return B.CombatTextDB().on == true end
-- "only mine" in a group: somebody else's hits cannot be told from yours, so the game's numbers do your damage
local function Grouped() return IsInGroup ~= nil and IsInGroup() and true or false end
local function Theirs(d) return d.mine and Grouped() end

local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function Plain(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok and v ~= nil and not Hidden(v) then return v end
end

local SCHOOL = {   -- school mask -> colour
    [1] = { 1, 1, 1 }, [2] = { 1, 0.9, 0.5 }, [4] = { 1, 0.5, 0.15 }, [8] = { 0.4, 1, 0.4 },
    [16] = { 0.5, 0.85, 1 }, [32] = { 0.7, 0.45, 1 }, [64] = { 1, 0.6, 0.9 },
}
local MISSES = { MISS = "Miss", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", IMMUNE = "Immune", RESIST = "Resist",
                 ABSORB = "Absorb", EVADE = "Evade", REFLECT = "Reflect", DEFLECT = "Deflect" }

-- the areas and their lines
local areas, pool = {}, {}
local driver

local function Area(key)
    local a = areas[key]
    if a then return a end
    a = CreateFrame("Frame", "BoxerUICombatText" .. key, UIParent, "BackdropTemplate")
    a:SetSize(120, 40)
    a:SetFrameStrata("HIGH")
    a:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    a:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.75)
    a:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    a:SetMovable(true); a:SetClampedToScreen(true)
    a.key, a.lines = key, {}
    a.label = a:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    a.label:SetPoint("CENTER")
    a.label:SetText(key == "out" and "Out (drag, arrows nudge)" or "In (drag, arrows nudge)")
    a:RegisterForDrag("LeftButton")
    a:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
    a:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local cx, cy = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and ux then
            local pos = B.CombatTextDB().areas[self.key]
            pos.x, pos.y = math.floor(cx - ux + 0.5), math.floor(cy - uy + 0.5)
            self:ClearAllPoints(); self:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)
        end
    end)
    -- arrow keys nudge the box a pixel (ten with shift) while the mouse is on it in layout mode
    a:SetScript("OnEnter", function(self) if self.moving and not (InCombatLockdown and InCombatLockdown()) then self:EnableKeyboard(true) end end)
    a:SetScript("OnLeave", function(self) self:EnableKeyboard(false) end)
    a:SetScript("OnKeyDown", function(self, key)
        -- the game forbids SetPropagateKeyboardInput in a fight
        if InCombatLockdown and InCombatLockdown() then return end
        local dx, dy = 0, 0
        if key == "LEFT" then dx = -1 elseif key == "RIGHT" then dx = 1 elseif key == "UP" then dy = 1 elseif key == "DOWN" then dy = -1 end
        if dx == 0 and dy == 0 then self:SetPropagateKeyboardInput(true); return end
        self:SetPropagateKeyboardInput(false)
        local step = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
        local pos = B.CombatTextDB().areas[self.key]
        pos.x, pos.y = pos.x + dx * step, pos.y + dy * step
        self:ClearAllPoints(); self:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)
    end)
    -- giving a frame an OnKeyDown script makes it listen to every key: off until the mouse is on it in layout mode
    a:EnableKeyboard(false)
    a:RegisterEvent("PLAYER_REGEN_DISABLED")     -- arrives just before the fight's restrictions do
    a:SetScript("OnEvent", function(self)
        self:SetPropagateKeyboardInput(true)
        self:EnableKeyboard(false)
    end)
    local pos = B.CombatTextDB().areas[key]
    a:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)
    a:SetBackdropColor(0, 0, 0, 0); a:SetBackdropBorderColor(0, 0, 0, 0); a.label:Hide()
    -- a frame with OnEnter and drag scripts catches the mouse, seen or not: only layout mode may have it
    a:EnableMouse(false)
    areas[key] = a
    return a
end

local function Acquire(a)
    local fs = table.remove(pool)
    if not fs then fs = a:CreateFontString(nil, "OVERLAY") end
    fs:SetParent(a)
    return fs
end

-- put a line in an area
-- spec: { text or amount (may be hidden) , fmt, colour, crit, key, readable }
local active = {}
local function Spawn(areaKey, spec)
    local d = B.CombatTextDB()
    local a = Area(areaKey)
    local now = GetTime()
    local blizz = d.style == "blizzard"
    if blizz then spec.merge = nil end      -- the game shows every hit
    local plate
    if blizz and spec.unit and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, spec.unit)
        plate = ok and p or nil
    end
    -- readable hits of one kind in a burst become one number
    if spec.merge and spec.amount and not Hidden(spec.amount) then
        for _, ln in ipairs(active) do
            if ln.area == a and ln.mergeKey == spec.merge and ln.value and now - ln.born < MERGE then
                ln.value = ln.value + spec.amount
                ln.fs:SetText(string.format(spec.fmt or "%d", ln.value))
                return ln
            end
        end
    end
    local fs = Acquire(a)
    local size = d.size * (spec.crit and 1.5 or 1)
    fs:SetFont(FONT, size, "OUTLINE")
    local c = spec.colour or { 1, 1, 1 }
    fs:SetTextColor(c[1], c[2], c[3], 1)
    if spec.text then fs:SetText(spec.text)
    elseif Hidden(spec.amount) then
        -- a hidden amount is handed to the text to fill in, never read
        if not (fs.SetFormattedText and pcall(fs.SetFormattedText, fs, spec.fmt or "%d", spec.amount)) then fs:SetText("") end
    else fs:SetText(string.format(spec.fmt or "%d", spec.amount or 0)) end
    fs:ClearAllPoints()
    if plate then fs:SetPoint("CENTER", plate, "TOP", 0, 0) else fs:SetPoint("CENTER", a, "CENTER", 0, 0) end
    fs:SetAlpha(1); fs:Show()
    local style = (blizz and "blizzard") or (spec.crit and "crit") or d.style
    local ln = { fs = fs, area = a, born = now, style = style, dir = (areaKey == "out") and 1 or 1,
                 sway = (math.random() - 0.5) * 2, value = (not Hidden(spec.amount)) and spec.amount or nil, mergeKey = spec.merge, crit = spec.crit, plate = plate }
    active[#active + 1] = ln
    return ln
end
B.CombatTextSpawn = Spawn

local function Animate(now)
    for i = #active, 1, -1 do
        local ln = active[i]
        local dur = ln.crit and (ln.style == "blizzard" and 1.8 or 1.6) or (DURATION[ln.style] or 1.9)
        local p = (now - ln.born) / dur
        if p >= 1 then
            ln.fs:Hide(); ln.fs:ClearAllPoints()
            pool[#pool + 1] = ln.fs
            table.remove(active, i)
        else
            local x, y, scale = 0, 0, 1
            if ln.style == "blizzard" then
                if ln.crit then
                    -- punches in very big, settles a little above normal size and barely moves
                    scale = (p < 0.12) and (2.2 - 1.0 * (p / 0.12)) or 1.2
                    y = 10 + p * 18
                else
                    scale = (p < 0.08) and (1.35 - 0.35 * (p / 0.08)) or 1
                    x = ln.sway * 28
                    y = p * RISE * 0.7
                end
            elseif ln.crit then
                -- pops in big, settles, holds in place, then drifts up as it fades
                if p < 0.1 then scale = 1.5 - 0.5 * (p / 0.1) else scale = 1 end
                y = (p > 0.6) and ((p - 0.6) / 0.4 * RISE * 0.4) or 0
            elseif ln.style == "pop" then
                y = math.sin(math.min(p * 1.6, 1) * math.pi / 2) * RISE * 0.45
                x = ln.sway * 40
            elseif ln.style == "fountain" then
                x = ln.sway * p * 90
                y = (p * 1.4 - p * p * 1.2) * RISE * 1.2
            else
                y = p * RISE
            end
            ln.fs:SetScale(scale)
            ln.fs:ClearAllPoints()
            if ln.frozen then ln.fs:SetPoint("CENTER", UIParent, "BOTTOMLEFT", ln.frozen[1] + x, ln.frozen[2] + y)
            elseif ln.plate then ln.fs:SetPoint("CENTER", ln.plate, "TOP", x, y)
            else ln.fs:SetPoint("CENTER", ln.area, "CENTER", x, y) end
            ln.fs:SetAlpha(p > 0.7 and (1 - (p - 0.7) / 0.3) or 1)
        end
    end
end
B.CombatTextAnimate = Animate

-- a nameplate is going away (and will be handed to another creature): its numbers stay where they are on the screen
local function PlateGone(unit)
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not (ok and plate) then return end
    for _, ln in ipairs(active) do
        if ln.plate == plate then
            local at
            pcall(function()
                local k = plate:GetEffectiveScale() / ln.area:GetEffectiveScale()
                local cx = plate:GetCenter()
                at = { cx * k, plate:GetTop() * k }
            end)
            ln.plate, ln.frozen = nil, at
            if not at then ln.born = -1e9 end
        end
    end
end

-- what happened to a unit
local function Handle(unit, event, flag, amount, school)
    local d = B.CombatTextDB()
    if not d.on then return end
    local crit = (flag == "CRITICAL" or flag == "CRUSHING") and true or false
    local colour = (not Hidden(school) and SCHOOL[school]) or { 1, 1, 1 }
    if unit == "player" then
        if not d.incoming then return end
        if d.mine and event ~= "HEAL" then return end
        if MISSES[event] then Spawn("inc", { text = MISSES[event], colour = { 0.9, 0.9, 0.9 } }); return end
        if event == "WOUND" then Spawn("inc", { amount = amount, fmt = "-%d", colour = { 1, 0.3, 0.3 }, crit = crit, merge = "w" .. tostring(crit)})
        elseif event == "HEAL" and d.heals then Spawn("inc", { amount = amount, fmt = "+%d", colour = { 0.4, 1, 0.5 }, crit = crit, merge = "h" .. tostring(crit)}) end
        return
    end
    -- outgoing: your target, and enemy nameplates when asked for
    if Theirs(d) then return end
    local isTarget = unit == "target"
    local isPlate = type(unit) == "string" and unit:find("^nameplate")
    if not (isTarget or (isPlate and d.nameplates)) then return end
    if isPlate and Plain(UnitIsUnit, unit, "target") then return end      -- the target's own event already came
    -- alone with "only mine": a nameplate you are not on the threat list of is somebody else's fight
    if isPlate and d.mine and UnitThreatSituation then
        local ok, threat = pcall(UnitThreatSituation, "player", unit)
        if ok and not Hidden(threat) and threat == nil then return end
    end
    if Plain(UnitCanAttack, "player", unit) ~= true then
        if event == "HEAL" and d.heals and isTarget and not d.mine then Spawn("out", { amount = amount, fmt = "+%d", colour = { 0.4, 1, 0.5 }, crit = crit, unit = unit, merge = "oh" .. tostring(crit)}) end
        return
    end
    if not (UnitAffectingCombat and Plain(UnitAffectingCombat, "player")) then return end
    if MISSES[event] then Spawn("out", { text = MISSES[event], colour = { 0.9, 0.9, 0.9 }, unit = unit }); return end
    if event == "WOUND" then
        Spawn("out", { amount = amount, fmt = crit and "%d!" or "%d", colour = colour, crit = crit, unit = unit, merge = "d" .. tostring(school) .. tostring(crit)})
    end
end
B.CombatTextHandle = Handle

function B.CombatTextLayout(on)
    for _, key in ipairs({ "out", "inc" }) do
        local a = Area(key)
        a.moving = on and true or false
        a:EnableMouse(on and true or false)
        a:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], on and 0.75 or 0)
        a:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], on and 0.9 or 0)
        a.label:SetShown(on and true or false)
        if not on then a:EnableKeyboard(false) end
    end
end

local sampleN = 0
function B.CombatTextTest()
    local d = B.CombatTextDB()
    if not driver then B.StartCombatText() end
    sampleN = sampleN + 1
    if not Theirs(d) then
        Spawn("out", { amount = 340 + sampleN * 7, fmt = "%d", colour = SCHOOL[4] })
        Spawn("out", { amount = 1210, fmt = "%d!", colour = SCHOOL[16], crit = true })
        Spawn("out", { text = "Dodge", colour = { 0.75, 0.75, 0.75 } })
    end
    if d.incoming then
        if not d.mine then Spawn("inc", { amount = 85, fmt = "-%d", colour = { 1, 0.3, 0.3 } }) end
        if d.heals then Spawn("inc", { amount = 240, fmt = "+%d", colour = { 0.4, 1, 0.5 } }) end
    end
end

-- the game's own numbers would show a hit ours already shows a second time, so those are switched off; with "only mine" in a
-- group its damage numbers are the ones you see, and its healing numbers (on other people) are off. Each is put back as it was when ours
-- (or that part of ours) is off. d.game remembers what each setting was.
local function Damage(d) return Theirs(d) and "1" or "0" end
local function Healing(d) return (d.mine or d.heals) and "0" or nil end
local GAME = {
    { "floatingCombatTextCombatDamage", Damage },
    { "floatingCombatTextCombatDamage_v2", Damage },
    { "floatingCombatTextCombatHealing", Healing },
    { "floatingCombatTextCombatHealing_v2", Healing },
    { "enableFloatingCombatText", function(d) return d.incoming and "0" or nil end },
}
function B.CombatTextGame(forceOff)
    local get = (C_CVar and C_CVar.GetCVar) or _G.GetCVar
    local set = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
    if not (get and set) then return end
    local d = B.CombatTextDB()
    d.game = d.game or {}
    for _, g in ipairs(GAME) do
        local name, want = g[1], nil
        if d.on and not forceOff then want = g[2](d) end
        local ok, now = pcall(get, name)
        if ok and now ~= nil then
            if want then
                if d.game[name] == nil then d.game[name] = now end
                if now ~= want then pcall(set, name, want) end
            elseif d.game[name] ~= nil then
                pcall(set, name, d.game[name])
                d.game[name] = nil
            end
        end
    end
end
function B.CombatTextSet(key, value)
    local d = B.CombatTextDB()
    if key == "style" and (value == "blizzard" or value == "scroll" or value == "pop" or value == "fountain") then d.style = value
    elseif key == "size" then d.size = math.max(12, math.min(48, tonumber(value) or d.size))
    elseif key == "nameplates" or key == "heals" or key == "incoming" or key == "mine" then d[key] = value and true or false end
    B.CombatTextGame()
end

function B.StartCombatText()
    if driver then return end
    Area("out"); Area("inc")
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("UNIT_COMBAT")
    ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    ev:RegisterEvent("GROUP_ROSTER_UPDATE")      -- joining or leaving a group changes whose damage numbers show
    ev:SetScript("OnEvent", function(_, event, ...)
        if event == "UNIT_COMBAT" then Handle(...) elseif event == "GROUP_ROSTER_UPDATE" then B.CombatTextGame() elseif event == "NAME_PLATE_UNIT_REMOVED" then PlateGone(...) end
    end)
    driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function() if #active > 0 then Animate(GetTime()) end end)
    B.combatTextEvents = ev
end

function B.SetCombatText(on)
    B.CombatTextDB().on = on and true or false
    if on then B.StartCombatText() end
    B.CombatTextGame()
    B.Print(on and "combat text on: /boxer ct test shows samples, layout mode lets you move the two areas" or "combat text off")
    if B.Refresh then B.Refresh() end
end

function B.CombatTextStart()
    if B.CombatTextOn() then B.StartCombatText() end
    B.CombatTextGame()
end
