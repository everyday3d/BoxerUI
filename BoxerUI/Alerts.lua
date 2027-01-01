-- Proc alerts: the game's own spell alert art flashes round your character when something goes off, and the button for an
-- ability that has just become ready glows. What is watched is in AlertData.lua. The way it behaves follows
-- SpellActivationOverlay by Ennvina (MIT, see media\CREDITS.txt); the code is ours.
-- A buff's alert is drawn by the game itself (an AuraContainer), so it works when the game hides auras from addons in a
-- fight, and nothing of the aura is read here.
local ADDON, ns = ...
local B = ns.B

local LONG, SHORT = 256 * 0.8, 128 * 0.8
local WHITE = { 255, 255, 255 }
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\alerts\\"
local SOUND = MEDIA .. "UI_PowerAura_Generic.ogg"

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function InFight() return InCombatLockdown and InCombatLockdown() and true or false end
local function Class() local _, c = UnitClass("player"); return c end
local function Mine(list) return (list or {})[Class()] or {} end

local function Theirs()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
    return loaded and loaded("SpellActivationOverlay") and true or false
end

-- on unless switched off; with the addon it is modelled on installed, it stays out until you switch it on
function B.AlertsOn()
    local v = B.DB().alerts
    if v == nil then return not Theirs() end
    return v == true
end

-- the numbers you can change: what it starts at, and how far it goes
B.ALERT_NUMBERS = {
    alertAlpha = { 100, 0, 100 }, alertSize = { 100, 25, 250 }, alertOffset = { 0, -200, 400 },
    alertX = { 0, -512, 512 }, alertY = { 0, -384, 384 }, alertText = { 0, 0, 7 },
}
function B.AlertNumber(key)
    local r = B.ALERT_NUMBERS[key]
    return math.max(r[2], math.min(r[3], tonumber(B.DB()[key]) or r[1]))
end
local function Size() return B.AlertNumber("alertSize") / 100 end
-- alertDrain: the picture shrinks as the time runs out. alertSound. alertGlows: the buttons
function B.AlertSwitch(key) return B.DB()[key] ~= false end

local function Table(key)
    local db = B.DB()
    db[key] = db[key] or {}
    return db[key]
end
function B.AlertPicked(e)
    local v = Table("alertPick")[e.key]
    if v == nil then return not e.off end
    return v == true
end
function B.AlertGlowPicked(e)
    local v = Table("alertGlow")[e.key]
    if v == nil then return not e.glowOff end
    return v == true
end
-- from how many stacks an Unsealed Wrath echo shows
function B.AlertFrom(e) return tonumber(Table("alertWrath")[e.key]) or e.from end

-- where a picture goes round the middle: its size and the two points
function B.AlertPlace(at, scale, out)
    local side = (out or 0) * SHORT * scale
    local w, h = LONG * scale, SHORT * scale
    if at:find("^Top") then return w, h, "BOTTOM", "TOP", 0, side end
    if at:find("^Right") then return h, w, "LEFT", "RIGHT", side, 0 end
    return h, w, "RIGHT", "LEFT", -side, 0
end

-- "Left + Right (Flipped)" is two pictures
function B.AlertSides(at)
    local list = {}
    for part in at:gmatch("[^%+]+") do list[#list + 1] = part:match("^%s*(.-)%s*$") end
    return list
end

local function Paint(tex, part, at)
    tex:SetTexture(part.art)
    if at:find("%(CW%)") then tex:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
    elseif at:find("Flipped") then tex:SetTexCoord(1, 0, 0, 1)
    else tex:SetTexCoord(0, 1, 0, 1) end
    local c = part.color or WHITE
    tex:SetVertexColor(c[1] / 255, c[2] / 255, c[3] / 255, (part.alpha or 255) / 255)
    tex:SetDesaturated(part.grey and true or false)
    tex:SetBlendMode("BLEND")
end

-- swells a twelfth and back, a second each time round
local function Pulse(region, part)
    if part.still then return end
    local group = region:CreateAnimationGroup()
    for order, by in ipairs({ 1.08, 0.9259 }) do
        local a = group:CreateAnimation("Scale")
        a:SetScale(by, by); a:SetDuration(0.5); a:SetOrder(order); a:SetSmoothing("IN_OUT")
    end
    group:SetLooping("REPEAT")
    group:Play()
end

-- the middle everything stands round
local root
local function Root()
    if root then return root end
    root = CreateFrame("Frame", "BoxerUIAlerts", UIParent)
    root:SetSize(LONG, LONG)
    root:SetPoint("CENTER")
    root:SetFrameStrata("MEDIUM")
    root:EnableMouse(false)
    return root
end

local function Stand(frame, over, part, at)
    local scale = (part.scale or 1) * Size()
    local w, h, mine, theirs, x, y = B.AlertPlace(at, scale, part.out)
    frame:ClearAllPoints()
    frame:SetSize(w, h)
    frame:SetPoint(mine, over, theirs, x, y)
end

local stood = {}                        -- every picture made, so a new size or countdown reaches it
local formatter

local function Numbers(text, part)
    local scale = B.AlertNumber("alertText")
    if scale > 0 then text:SetScale(scale * 0.8 * Size()) end
    text:SetShown(scale > 0 and not part.quiet)
end

-- one slot of the game's aura box: it shows and hides this frame by itself
local function Slot(button, box, part, at)
    pcall(button.EnableMouse, button, false)
    Stand(button, box, part, at)
    button:SetFrameLevel(part.level or 3)
    -- the bar is what the game shows and hides by the number of stacks; the art rides on it
    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetAllPoints()
    bar:Hide()
    local tex = bar:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    Paint(tex, part, at)
    if part.n and Enum and Enum.StatusBarFillStyle then pcall(bar.SetFillStyle, bar, Enum.StatusBarFillStyle.StandardNoRangeFill) end
    pcall(button.SetApplicationBar, button, bar, { minApplications = part.n or 0, maxApplications = part.n or 1 })

    local kept = { frame = button, over = box, part = part, at = at }
    -- the art closes in as the time runs: a mask stretched over a see-through timer bar
    pcall(function()
        local top = at:find("^Top")
        local timer = CreateFrame("StatusBar", nil, bar)
        timer:SetAllPoints()
        timer:SetOrientation(top and "HORIZONTAL" or "VERTICAL")
        timer:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        timer:GetStatusBarTexture():SetAlpha(0)
        if Enum.StatusBarFillStyle.Center then timer:SetFillStyle(Enum.StatusBarFillStyle.Center) end
        local mask = bar:CreateMaskTexture()
        mask:SetTexture(MEDIA .. (top and "maskh" or "maskv"), "CLAMP", "CLAMP")
        mask:SetAllPoints(timer:GetStatusBarTexture())
        tex:AddMaskTexture(mask)
        button:SetDurationBar(timer, { direction = Enum.StatusBarTimerDirection.RemainingTime })
        mask:SetShown(B.AlertSwitch("alertDrain"))
        kept.mask = mask
    end)
    pcall(function()
        if not formatter then
            formatter = C_StringUtil.CreateNumericRuleFormatter()
            formatter:AddBreakpoint({ threshold = 0, step = 1, rounding = Enum.NumericRuleFormatRounding.Up, format = "%.0f" })
        end
        local text = bar:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        text:SetPoint("CENTER")
        button:SetDurationText(text, { textFormatter = formatter })
        Numbers(text, part)
        kept.text = text
    end)
    Pulse(tex, part)
    local icon = button.GetIcon and button:GetIcon()
    if icon then icon:Hide() end
    stood[#stood + 1] = kept
end

local boxes, slots, built = {}, {}, false
-- the bear and cat forms, for the druid's two Omen of Clarity pictures
local FERAL = { [5487] = true, [9634] = true, [768] = true, [499] = true }
local function FeralForms()
    local list = {}
    for i = 1, GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
        local spell = select(4, GetShapeshiftFormInfo(i))
        if FERAL[spell] then list[#list + 1] = i end
    end
    return table.concat(list, "/")
end

local function Drive(box, form)
    if form == nil or not RegisterStateDriver or InFight() then return end
    local feral = FeralForms()
    local show
    if feral == "" then show = form and "hide" or "show"
    else show = "[form:" .. feral .. "] " .. (form and "show; hide" or "hide; show") end
    RegisterStateDriver(box, "visibility", show)
end

local function Box(unit, form)
    local key = unit .. tostring(form)
    if boxes[key] then return boxes[key].box end
    local ok, box = pcall(CreateFrame, "AuraContainer", nil, Root(), "CustomAuraContainerTemplate")
    if not (ok and box and box.AddAuraSlot) then return nil end
    box:SetAllPoints(Root())
    pcall(box.EnableMouse, box, false)
    boxes[key] = { box = box, unit = unit, form = form }
    return box
end

local function Ids(e)
    local ids = { [e.id] = true }
    for _, id in ipairs(e.also or {}) do ids[id] = true end
    return ids
end

-- set up once, out of combat: the slots for this class
local function Build()
    if built or not B.AlertsOn() or InFight() then return end
    built = true
    if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer") end
    local sort = AuraContainerSortMethod and AuraContainerSortMethod.ExpirationOnly or 0
    local way = AuraContainerSortDirection and AuraContainerSortDirection.Reverse or 0
    for i, e in ipairs(Mine(B.ALERT_AURAS)) do
        local unit = e.unit or "player"
        local box = Box(unit, e.form)
        local filter = unit == "target" and (e.mine and "HARMFUL|PLAYER" or "HARMFUL") or "HELPFUL"
        if box then
            local ids = Ids(e)
            for p, part in ipairs(e.parts) do
                for s, at in ipairs(B.AlertSides(part.at)) do
                    local key = "BoxerAlert" .. i .. "_" .. p .. "_" .. s
                    local ok = pcall(box.AddAuraSlot, box, key, filter, {
                        sortMethod = sort, sortDirection = way,
                        candidateFilters = { includeSpellIDs = ids },
                        initializeFrame = function(button) Slot(button, box, part, at) end,
                    })
                    if ok then slots[#slots + 1] = { box = box, key = key, e = e, part = part } end
                end
            end
        end
    end
    for _, b in pairs(boxes) do
        pcall(b.box.SetUnit, b.box, b.unit)
        b.box:Show()
        pcall(b.box.SetEnabled, b.box, true)
        Drive(b.box, b.form)
    end
end

-- which slots are wanted
local function Wanted()
    if InFight() then return end
    local on = B.AlertsOn()
    for _, s in ipairs(slots) do
        local want = on and B.AlertPicked(s.e) and (not s.e.from or s.part.n >= B.AlertFrom(s.e))
        if s.box.SetAuraSlotEnabled then pcall(s.box.SetAuraSlotEnabled, s.box, s.key, want and true or false) end
    end
end

-- the chime: the game plays it itself when an aura lands or gains a stack
local chimes = {}
local function Chime(e)
    for _, part in ipairs(e.parts) do if not part.still then return true end end
    return false
end
local function Sounds()
    if not (C_UnitAuras and C_UnitAuras.AddAuraSound) or InFight() then return end
    local on = B.AlertsOn() and B.AlertSwitch("alertSound")
    for _, e in ipairs(Mine(B.ALERT_AURAS)) do
        local want = on and B.AlertPicked(e) and Chime(e)
        if want and not chimes[e] then
            local made = {}
            for id in pairs(Ids(e)) do
                for _, when in ipairs({ "Added", "ApplicationsIncreased" }) do
                    local ok, sound = pcall(C_UnitAuras.AddAuraSound, Enum.UnitAuraSoundTrigger[when],
                        { unitToken = e.unit or "player", spellID = id, soundFileName = SOUND })
                    if ok and sound then made[#made + 1] = sound end
                end
            end
            chimes[e] = made
        elseif not want and chimes[e] then
            for _, sound in ipairs(chimes[e]) do pcall(C_UnitAuras.RemoveAuraSound, sound) end
            chimes[e] = nil
        end
    end
end

-- pictures of our own, for the ready abilities and the previews
local pictures = {}                     -- parts -> frames
local function Picture(parts)
    if pictures[parts] then return pictures[parts] end
    local frames = {}
    for _, part in ipairs(parts) do
        for _, at in ipairs(B.AlertSides(part.at)) do
            local f = CreateFrame("Frame", nil, Root())
            f:EnableMouse(false)
            f:SetFrameLevel(part.level or 3)
            Stand(f, Root(), part, at)
            local tex = f:CreateTexture(nil, "ARTWORK")
            tex:SetAllPoints()
            Paint(tex, part, at)
            Pulse(tex, part)
            f:Hide()
            frames[#frames + 1] = f
            stood[#stood + 1] = { frame = f, over = Root(), part = part, at = at }
        end
    end
    pictures[parts] = frames
    return frames
end
local function Show(parts, yes)
    if not (yes or pictures[parts]) then return end
    for _, f in ipairs(Picture(parts)) do f:SetShown(yes and true or false) end
end

local function Name(id)
    local n = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    if n and not Secret(n) then return n end
end

-- the game's own yes to using it. poor: only rage, energy or mana is missing
local function Usable(name)
    if not (name and C_Spell.IsSpellUsable) then return false end
    local usable, poor = C_Spell.IsSpellUsable(name)
    if Secret(usable) or Secret(poor) then return false end
    return (usable or poor) and true or false
end

local function Cooling(name)
    local cd = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(name)
    if not cd then return false end
    local active, gcd = cd.isActive, cd.isOnGCD
    if Secret(active) or Secret(gcd) then return false end
    return active and not gcd and true or false
end

local function Foe(kinds)
    local kind = UnitCreatureType and select(2, UnitCreatureType("target"))
    if not kind or Secret(kind) or not kinds[kind] then return false end
    local dead, hostile = UnitIsDead and UnitIsDead("target"), not UnitCanAttack or UnitCanAttack("player", "target")
    if not Secret(dead) and dead then return false end
    if not Secret(hostile) and not hostile then return false end
    return true
end

-- can it be used right now? Too little rage or energy still counts; a real cooldown does not
function B.AlertUsable(e)
    local name = Name(e.id)
    if not Usable(name) or Cooling(name) then return false end
    if e.combat and not InFight() then return false end
    if e.foe and not Foe(e.foe) then return false end
    return true
end

-- the moments: a window after an enemy dodges or after a strike
local window, follow = 0, {}
local function Stance()
    local form = GetShapeshiftForm and GetShapeshiftForm()
    if not form or form == 0 then return nil end
    return select(4, GetShapeshiftFormInfo(form))
end
local function CastTime(id)
    local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
    local t = info and info.castTime
    if t and not Secret(t) then return t end
end
local function Moment(e)
    if e.kind == "window" then
        local stance = Stance()
        if not (GetTime() < window and stance and e.stances[stance]) then return false end
        local usable = C_Spell.IsSpellUsable and C_Spell.IsSpellUsable(Name(e.id) or e.id)
        return not Secret(usable) and not usable
    elseif e.kind == "follow" then
        return GetTime() < (follow[e.key] or 0)
    elseif e.kind == "instant" then
        local known = not IsPlayerSpell or IsPlayerSpell(e.id)
        return known and CastTime(e.id) == 0 and (CastTime(e.slow) or 0) > 0
    end
end

-- our own chime, as theirs plays it: the game's sound effects channel, one at a time, handed back so it can be faded
local lastChime
local function PlayChime()
    if not PlaySoundFile or GetTime() == lastChime then return end
    local played, handle = PlaySoundFile(SOUND)
    if played then lastChime = GetTime(); return handle end
end
local function Hush(handle) if type(handle) == "number" and StopSound then StopSound(handle, 1000) end end

local ready, sounded = {}, {}           -- spell name -> true; entry -> already chimed
function B.AlertReady(name) return name and ready[name] or false end

local function Glow(id)
    local name = B.AlertSwitch("alertGlows") and Name(id)
    if name then ready[name] = true end
end

local function Check()
    ready = {}
    local on = B.AlertsOn()
    local shows = {}
    for _, e in ipairs(Mine(B.ALERT_READY)) do
        local yes = on and B.AlertUsable(e)
        if yes and B.AlertGlowPicked(e) then Glow(e.id) end
        if e.parts then
            shows[e.parts] = yes and B.AlertPicked(e)
            if not shows[e.parts] then
                Hush(sounded[e]); sounded[e] = nil
            elseif not sounded[e] then
                sounded[e] = B.AlertSwitch("alertSound") and Chime(e) and PlayChime() or true
            end
        end
    end
    for _, e in ipairs(Mine(B.ALERT_MOMENTS)) do
        local yes = on and Moment(e)
        if yes and B.AlertGlowPicked(e) then for _, id in ipairs(e.glow) do Glow(id) end end
        if e.parts then shows[e.parts] = yes and B.AlertPicked(e) end
    end
    for parts, yes in pairs(shows) do Show(parts, yes) end
end
B.AlertCheck = Check

local previewing = 0

-- where it all sits, how big and how solid. Out of a fight it stands back to half
local function Look()
    local r = Root()
    local alpha = B.AlertNumber("alertAlpha") / 100
    r:SetAlpha((InFight() or previewing > 0) and alpha or alpha * 0.5)
    -- the game's aura boxes hang from this frame, so in a fight only how solid it is changes
    if InFight() then return end
    local side = LONG + B.AlertNumber("alertOffset")
    r:SetSize(side, side)
    r:ClearAllPoints()
    r:SetPoint("CENTER", UIParent, "CENTER", B.AlertNumber("alertX"), B.AlertNumber("alertY"))
    -- a preview is over any window you asked for it from
    r:SetFrameStrata(previewing > 0 and "FULLSCREEN_DIALOG" or "MEDIUM")
    r:SetShown((B.AlertsOn() or previewing > 0) and alpha > 0)
end

-- a setting changed
function B.AlertRefresh()
    Build(); Look(); Wanted(); Sounds()
    for _, k in ipairs(stood) do
        pcall(function()
            Stand(k.frame, k.over, k.part, k.at)
            if k.mask then k.mask:SetShown(B.AlertSwitch("alertDrain")) end
            if k.text then Numbers(k.text, k.part) end
        end)
    end
    Check()
end

function B.AlertSet(key, value)
    local r = B.ALERT_NUMBERS[key]
    if r then value = math.max(r[2], math.min(r[3], tonumber(value) or r[1])) end
    B.DB()[key] = value
    B.AlertRefresh()
end
function B.AlertPick(e, on) Table("alertPick")[e.key] = on and true or false; B.AlertRefresh() end
function B.AlertGlowPick(e, on) Table("alertGlow")[e.key] = on and true or false; B.AlertRefresh() end
function B.AlertSetFrom(e, n) Table("alertWrath")[e.key] = n; B.AlertRefresh() end

-- show some pictures for a while, whatever the settings say about when
local function Preview(parts, seconds)
    previewing = previewing + 1
    Look()
    Show(parts, true)
    -- so you hear what a real one sounds like
    local chime = B.AlertSwitch("alertSound") and PlayChime()
    C_Timer.After(seconds, function()
        previewing = previewing - 1
        Hush(chime)
        Show(parts, false)
        Look(); Check()
    end)
end

-- three sample pictures: close in, further out and on top
local SAMPLE = {
    { art = 449491, at = "Left + Right (Flipped)" },
    { art = 450918, at = "Left + Right (Flipped)", out = 1 },
    { art = 449488, at = "Top" },
}
function B.AlertSample() Preview(SAMPLE, 5) end

-- one after the other, each different picture of your class once
function B.AlertTest()
    local queue, seen = {}, {}
    for _, list in ipairs({ Mine(B.ALERT_AURAS), Mine(B.ALERT_READY) }) do
        for _, e in ipairs(list) do
            local part = e.parts and e.parts[#e.parts]
            local key = part and tostring(part.art) .. part.at .. tostring(part.out)
            if part and not seen[key] then
                seen[key] = true
                -- the biggest stack, with whatever lies under it
                local parts = {}
                for _, p in ipairs(e.parts) do if p.n == part.n then parts[#parts + 1] = p end end
                queue[#queue + 1] = { e = e, parts = parts }
            end
        end
    end
    if #queue == 0 then B.Print("No alerts for your class yet."); return end
    for i, q in ipairs(queue) do
        C_Timer.After((i - 1) * 2, function()
            Preview(q.parts, 1.8)
            B.Print("Alert " .. i .. " of " .. #queue .. ": " .. (Name(q.e.id) or q.e.label))
        end)
    end
end

function B.SetAlerts(on)
    B.DB().alerts = on and true or false
    B.AlertRefresh()
    B.Print("Proc alerts " .. (on and "on" or "off"))
end

-- every setting back to how it started
function B.AlertDefaults()
    local db = B.DB()
    for key in pairs(B.ALERT_NUMBERS) do db[key] = nil end
    db.alertDrain, db.alertSound, db.alertGlows, db.alertPick, db.alertGlow, db.alertWrath = nil, nil, nil, nil, nil, nil
    B.AlertRefresh()
end

local WORDS = { size = "alertSize", alpha = "alertAlpha", offset = "alertOffset" }
function B.AlertCommand(rest)
    rest = (rest or ""):lower()
    local word, n = rest:match("^(%a*)%s*(%-?%d*)")
    n = tonumber(n)
    if word == "on" then B.SetAlerts(true)
    elseif word == "off" then B.SetAlerts(false)
    elseif WORDS[word] and n then B.AlertSet(WORDS[word], n); B.AlertSample()
    elseif word == "test" then B.AlertTest()
    elseif (word == "" or word == "options") and B.AlertWindow then B.AlertWindow()
    else B.Print("Proc alerts: /boxer alerts, then on, off, test, size 25-250, alpha 0-100, offset -200 to 400") end
end

function B.AlertsStart()
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELL_UPDATE_USABLE",
        "SPELL_UPDATE_COOLDOWN", "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS",
        "PLAYER_DEAD" }) do pcall(f.RegisterEvent, f, e) end
    for _, e in ipairs({ "UNIT_POWER_UPDATE", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA" }) do pcall(f.RegisterUnitEvent, f, e, "player") end
    local combo = 0
    local function Later(seconds) C_Timer.After(seconds + 0.05, Check) end
    f:SetScript("OnEvent", function(_, event, unit, second, third)
        if event == "UNIT_POWER_UPDATE" then
            if second ~= "COMBO_POINTS" or Class() ~= "WARRIOR" then return end
            local now = UnitPower("player", Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4)
            if not now or Secret(now) or now == combo then return end
            if now > combo then window = GetTime() + 5; Later(5) elseif now == 0 then window = 0 end
            combo = now
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if not third or Secret(third) then return end
            for _, e in ipairs(Mine(B.ALERT_MOMENTS)) do
                if e.kind == "follow" and e.after[third] then
                    -- only when there is something to follow it with
                    for _, id in ipairs(e.glow) do
                        if Usable(Name(id)) then follow[e.key] = GetTime() + e.seconds; Later(e.seconds); break end
                    end
                elseif e.kind == "follow" and e.spent[third] then follow[e.key] = 0 end
            end
        elseif event == "UNIT_AURA" then
            if Class() ~= "SHAMAN" then return end
        elseif event == "PLAYER_DEAD" then
            window, combo, follow = 0, 0, {}
        elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_ENTERING_WORLD" then
            Build()
            if event ~= "PLAYER_REGEN_DISABLED" then Wanted(); Sounds() end
            Look()
            -- the lockdown has not started yet when the fight is announced
            if event == "PLAYER_REGEN_DISABLED" then C_Timer.After(0.1, function() Look(); Check() end) end
        elseif event == "UPDATE_SHAPESHIFT_FORMS" then
            for _, b in pairs(boxes) do Drive(b.box, b.form) end
        end
        Check()
    end)
    Build(); Look(); Wanted(); Sounds(); Check()
end
