BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The mage's sheep timer: a small bar while your Polymorph holds, a warning with a sound ten seconds before it ends,
-- and a call to the party if it breaks early. This game hides the combat log, so an addon is never told who broke it:
-- we say what kind of damage landed, and who had it targeted.
local ADDON, ns = ...
local B = ns.B

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

-- seconds by spell: the four ranks, then the pig and the turtle
local SECONDS = { [118] = 20, [12824] = 30, [12825] = 40, [12826] = 50, [28271] = 50, [28272] = 50 }
local SCHOOL = { [1] = "Physical", [2] = "Holy", [4] = "Fire", [8] = "Nature", [16] = "Frost", [32] = "Shadow", [64] = "Arcane" }
local WARN = 10

function B.SheepOn() return B.DB().sheep ~= false end
function B.SheepCallOn() return B.DB().sheepCall ~= false end

local sheep, bar          -- sheep: { unit, guid, name, ends, long, warned }
function B.SheepState() return sheep end

local function Stop()
    sheep = nil
    if bar then bar:Hide() end
end
function B.SetSheep(on) B.DB().sheep = on and true or false; if not on then Stop() end end
function B.SetSheepCall(on) B.DB().sheepCall = on and true or false end

local function Bar()
    if bar then return bar end
    bar = CreateFrame("Frame", "BoxerUISheepBar", UIParent, "BackdropTemplate")
    bar:SetSize(170, 16)
    local at = B.DB().sheepAt
    if at then bar:SetPoint(at[1], UIParent, at[1], at[2], at[3]) else bar:SetPoint("TOP", UIParent, "TOP", 0, -130) end
    bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    bar:SetBackdropColor(0.05 * BoxerUITint[1], 0.08 * BoxerUITint[2], 0.12 * BoxerUITint[3], 0.8); bar:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5)
    bar.fill = bar:CreateTexture(nil, "ARTWORK"); bar.fill:SetPoint("TOPLEFT", 1, -1); bar.fill:SetPoint("BOTTOMLEFT", 1, 1)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); bar.text:SetPoint("CENTER")
    bar:SetMovable(true); bar:EnableMouse(true); bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnEnter", function(f)
        if not GameTooltip then return end
        GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Sheep timer")
        GameTooltip:AddLine("Sheep focus: left sheeps your target, right resheeps focus, Shift-click clears.", 1, 0.83, 0.35)
        GameTooltip:AddLine("Drag to move.", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    bar:SetScript("OnDragStart", bar.StartMoving)
    bar:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local p, _, _, x, y = f:GetPoint()
        B.DB().sheepAt = { p, x, y }
    end)
    bar:SetScript("OnUpdate", function() B.SheepTick(GetTime()) end)
    bar:Hide()
    return bar
end

-- the Polymorph on that unit, when the game lets us read it: found (true/false, nil when hidden), and when it ends
local function Aura(unit)
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    for i = 1, 40 do
        local ok, a = pcall(get, unit, i, "HARMFUL")
        if not ok or Secret(a) then return nil end
        if not a then return false end
        local id = Readable(a.spellId)
        if not id then return nil end
        if SECONDS[id] then return true, Readable(a.expirationTime), Readable(a.duration) end
    end
    return false
end

-- which mob: the focus if it is one we can attack (the Sheep focus macro), else the target
local function Sheeped()
    for _, unit in ipairs({ "focus", "target" }) do
        if UnitExists(unit) and Readable(UnitCanAttack("player", unit)) ~= false and Aura(unit) then return unit end
    end
    if UnitExists("focus") and Readable(UnitCanAttack("player", "focus")) ~= false then return "focus" end
    return "target"
end

function B.SheepCast(spell)
    local long = SECONDS[Readable(spell) or 0]
    if not long or not B.SheepOn() then return end
    local unit = Sheeped()
    sheep = { unit = unit, guid = Readable(UnitGUID(unit)), name = Readable(UnitName(unit)) or "the mob", long = long, ends = GetTime() + long }
    Bar():Show()
    B.SheepTick(GetTime())
    local mine = sheep
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function()
            if sheep ~= mine then return end
            local found, ends, full = Aura(mine.unit)
            if found == false then Stop()                                    -- resisted or immune
            elseif found and ends and full then mine.ends, mine.long, mine.seen = ends, full, true end
        end)
    end
end

function B.SheepTick(now)
    if not sheep then return end
    local left = sheep.ends - now
    if left <= 0 then Stop(); return end
    local late = left <= WARN
    if late and not sheep.warned then
        sheep.warned = true
        if PlaySound then PlaySound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master") end
        if RaidNotice_AddMessage and RaidWarningFrame then
            RaidNotice_AddMessage(RaidWarningFrame, "Resheep " .. sheep.name .. ": 10 seconds", { r = 1, g = 0.7, b = 0.2 })
        end
    end
    local f = Bar()
    f.fill:SetWidth(math.max(1, 168 * math.min(1, left / sheep.long)))
    if late then f.fill:SetColorTexture(1, 0.55, 0.15, 0.9) else f.fill:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7) end
    f.text:SetText(("%s%s  %ds"):format(late and "Resheep! " or "", sheep.name, math.ceil(left)))
end

local function Watchers(unit)
    local out = {}
    local function Look(who, label)
        local ok, same = pcall(UnitIsUnit, who .. "target", unit)
        if ok and Readable(same) then out[#out + 1] = label or Readable(UnitName(who)) end
    end
    for i = 1, 4 do
        if UnitExists("party" .. i) then Look("party" .. i) end
    end
    if UnitExists("pet") then Look("pet", "my pet") end
    return out
end

local function Call(text)
    local locked = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if B.SheepCallOn() and IsInGroup and IsInGroup() and not locked and send then
        local channel = (IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) and "INSTANCE_CHAT") or "PARTY"
        if pcall(send, text, channel) then return end
    end
    B.Print(text)                                   -- alone, switched off, or the game is holding chat back
end

-- how many broke early, for each level, so the level-up card can own up
local function Tally()
    local db = B.DB()
    local who = UnitName("player") or "?"
    db.sheepBroke = db.sheepBroke or {}
    db.sheepBroke[who] = db.sheepBroke[who] or {}
    return db.sheepBroke[who]
end
-- the card's row: a finished card is about the level just done. Mages always have it, 0 included
function B.SheepRow(card)
    local level = card.done and card.level - 1 or card.level
    local n = Tally()[level] or 0
    if n == 0 and select(2, UnitClass("player")) ~= "MAGE" then return nil end
    return { "Sheep broken", tostring(n), "Interface\\Icons\\Spell_Nature_Polymorph" }
end

local function Broke(how)
    local t, level = Tally(), UnitLevel("player") or 0
    t[level] = (t[level] or 0) + 1
    local text = ("Sheep on %s broke with %d seconds left"):format(sheep.name, math.ceil(sheep.ends - GetTime()))
    if how then text = text .. " (" .. how .. ")" end
    local who = Watchers(sheep.unit)
    if #who > 0 then text = text .. ". Had it targeted: " .. table.concat(who, ", ") end
    Stop()
    Call(text .. ".")
end

local function Same(unit)
    if not (sheep and unit == sheep.unit) then return false end
    local guid = Readable(UnitGUID(unit))
    return not (guid and sheep.guid) or guid == sheep.guid
end

-- any damage at all breaks a sheep
function B.SheepHit(unit, action, school)
    if not Same(unit) or Readable(action) ~= "WOUND" then return end
    if sheep.ends - GetTime() < 1 then return end                    -- as good as run out
    local kind = SCHOOL[Readable(school) or 0]
    Broke(kind and (kind .. " damage") or "took damage")
end

function B.SheepAuras(unit)
    if not (Same(unit) and sheep.seen) or sheep.ends - GetTime() < 1 then return end
    if UnitIsDead and Readable(UnitIsDead(unit)) then Stop()
    elseif Aura(unit) == false then Broke() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, unit, a, b, _, school)
    if event == "PLAYER_LOGIN" then
        if select(2, UnitClass("player")) ~= "MAGE" then return end
        self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        for _, e in ipairs({ "UNIT_COMBAT", "UNIT_AURA", "PLAYER_DEAD" }) do self:RegisterEvent(e) end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then B.SheepCast(b)
    elseif event == "UNIT_COMBAT" then B.SheepHit(unit, a, school)
    elseif event == "UNIT_AURA" then B.SheepAuras(unit)
    else Stop() end
end)
