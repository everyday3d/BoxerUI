-- Button glows on BoxerUI's own bars: a proc (gold), a long buff of yours that is running out or gone (teal), a lower rank
-- than you know (orange), an item on your restock list running low (red). The idea is Glowing Bars' (vattiss); the code is ours.
-- The proc alerts' ready abilities also shine on the game's own bars and stance buttons, where those are showing.
-- Kept away from taint on purpose: the light is our own frame (for the game's buttons one of the screen's, only laid over the
-- button), nothing is hooked, written or parented onto the game's buttons, no attribute is set, and lights are only made out
-- of combat.
local ADDON, ns = ...
local B = ns.B

local COLOUR = { proc = { 1, 0.82, 0.25 }, buff = { 0.31, 0.95, 0.88 }, rank = { 1, 0.5, 0.1 }, low = { 1, 0.2, 0.2 } }
local ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"

local function Secret(v) return issecretvalue and issecretvalue(v) end

function B.GlowsOn() return B.DB().glows ~= false end

local lights = {}                       -- button -> our light
local ranks, rankedAt = {}, -100        -- slot -> true, looked for now and then: it walks every slot
local procs = {}                        -- spell id -> true, as the game announces them

-- the slot a button of ours is showing just now
local function Slot(button)
    local kind, action = button._state_type, button._state_action
    if kind == "action" and not Secret(action) then return tonumber(action) end
end

-- why this slot should shine, or nothing. due: buff names running out
function B.GlowReason(slot, due)
    local kind, id = GetActionInfo(slot)
    if Secret(kind) or Secret(id) or not kind then return nil end
    if kind == "spell" then
        local over = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed
        local shown = over and over(id)
        if procs[id] or (not Secret(shown) and shown) then return "proc" end
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
        if name and not Secret(name) and B.AlertReady and B.AlertReady(name) then return "proc" end
        if name and not Secret(name) and due[name] then return "buff" end
        if ranks[slot] then return "rank" end
    elseif kind == "item" then
        local want = B.RestockList and B.RestockList()[id]
        local have = want and C_Item and C_Item.GetItemCount(id)
        if have and not Secret(have) and have <= want / 4 then return "low" end
    end
end

-- as big as the button looks on screen
local function Fit(f, button)
    local w = button:GetWidth()
    if not w or Secret(w) or w < 8 then w = 36 end
    if f.over then
        local its, ours = button:GetEffectiveScale(), UIParent:GetEffectiveScale()
        if type(its) == "number" and type(ours) == "number" and not Secret(its) and ours > 0 then w = w * its / ours end
    end
    f:SetSize(w * f.wide, w * f.wide)
end

-- over: one of the game's buttons. The light is the screen's child and only lies on it
local function Make(button, over)
    local f = CreateFrame("Frame", nil, over and UIParent or button)
    f:SetPoint("CENTER", button, "CENTER")
    f.over, f.wide = over and true or false, 1.4
    if over then f:SetFrameStrata(button:GetFrameStrata() or "MEDIUM") end
    f:SetFrameLevel(button:GetFrameLevel() + 5)
    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints(); t:SetBlendMode("ADD")
    local anim = f:CreateAnimationGroup()
    local marching = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ATLAS)
    if marching then
        t:SetAtlas(ATLAS); t:SetDesaturated(true)
        local flip = anim:CreateAnimation("FlipBook")
        flip:SetTarget(t)
        flip:SetDuration(1); flip:SetFlipBookRows(6); flip:SetFlipBookColumns(5); flip:SetFlipBookFrames(30)
        anim:SetLooping("REPEAT")
    else
        t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        f.wide = 1.75
        local fade = anim:CreateAnimation("Alpha")
        fade:SetFromAlpha(1); fade:SetToAlpha(0.35); fade:SetDuration(0.6)
        anim:SetLooping("BOUNCE")
    end
    f.tex, f.anim = t, anim
    Fit(f, button)
    f:Hide()
    return f
end

local function Light(button, reason, over)
    local f = lights[button]
    -- made ahead, out of combat, so a proc in the middle of a fight has a light waiting
    if not f and not (InCombatLockdown and InCombatLockdown()) then f = Make(button, over); lights[button] = f end
    if not reason then
        if f and f.reason then f.reason = nil; f.anim:Stop(); f:Hide() end
        return
    end
    if not f then return end
    if over then Fit(f, button) end
    if f.reason == reason then return end
    f.reason = reason
    local c = COLOUR[reason]
    f.tex:SetVertexColor(c[1], c[2], c[3], 1)
    f:Show(); f.anim:Play()
end

local function Each(fn)
    for _, spec in ipairs(B.BARS or {}) do
        for i = 1, 12 do
            local button = _G["BoxerUIBar" .. spec.id .. "Button" .. i]
            if button then fn(button) end
        end
    end
end

local THEIR_BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
    "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }

local function Ready(id)
    if not id or Secret(id) then return nil end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    if name and not Secret(name) and B.AlertReady and B.AlertReady(name) then return "proc" end
end

-- the game lights its own procs on its own buttons, so only the alerts' ready abilities are ours to add
local function TheirReason(button, stance)
    if not button:IsVisible() then return nil end
    if stance then return Ready(GetShapeshiftFormInfo and select(4, GetShapeshiftFormInfo(stance))) end
    local slot = button.action
    if Secret(slot) or type(slot) ~= "number" then return nil end
    local kind, id = GetActionInfo(slot)
    if Secret(kind) or kind ~= "spell" then return nil end
    return Ready(id)
end

local function Theirs(button, stance)
    if not button then return end
    local ok, reason = pcall(TheirReason, button, stance)
    reason = ok and reason or nil
    -- nothing is made for a button that is not on screen (our bars have taken its place)
    if reason or lights[button] or button:IsVisible() then Light(button, reason, true) end
end

local function GameGlows()
    for _, prefix in ipairs(THEIR_BARS) do for i = 1, 12 do Theirs(_G[prefix .. i]) end end
    for i = 1, 10 do Theirs(_G["StanceButton" .. i], i) end
end

function B.GlowRefresh()
    GameGlows()
    if not B.GlowsOn() then Each(function(button) if lights[button] then Light(button, nil) end end); return end
    local due = {}
    for _, d in ipairs(B.BuffsDue and B.BuffsDue() or {}) do due[d.name] = true end
    local now = GetTime()
    if now - rankedAt > 5 and B.RankScan and not (InCombatLockdown and InCombatLockdown()) then
        rankedAt, ranks = now, {}
        for _, e in ipairs(B.RankScan()) do for _, slot in ipairs(e.slots) do ranks[slot] = true end end
    end
    Each(function(button)
        local slot = Slot(button)
        -- one button that cannot be read must not stop the rest
        local ok, reason = pcall(B.GlowReason, slot or 0, due)
        Light(button, slot and ok and reason or nil)
    end)
end

function B.SetGlows(on)
    B.DB().glows = on and true or false
    B.GlowRefresh()
    B.Print("Button glows " .. (on and "on" or "off"))
end

function B.GlowsStart()
    local acc = 0
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" }) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", function(_, event, id)
        if Secret(id) or not id then return end
        procs[id] = event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or nil
        acc = 1                                                        -- at the next frame
    end)
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.5 then return end
        acc = 0
        B.GlowRefresh()
    end)
end
