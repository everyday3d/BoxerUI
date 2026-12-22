-- The game's own Cooldown Manager (the rows of ability icons) is laid out by the game above ITS action bars. BoxerUI's bars
-- replace those, so left alone the rows land on top of them. This keeps the rows' container just above the highest of
-- BoxerUI's bars and the player frame, out of combat, and puts it back where it was if switched off (/boxer cmclear).
local ADDON, ns = ...
local B = ns.B

function B.CooldownClearOn() return B.DB().cmClear ~= false end
function B.SetCooldownClear(on)
    B.DB().cmClear = on and true or false
    B.Print("cooldown manager kept clear of the bars: " .. (on and "on" or "off (takes effect after /reload)"))
end

local lastSet
local function Top(f)
    if not (f and f.IsShown and f:IsShown() and f.GetTop) then return nil end
    local t = f:GetTop()
    if not t then return nil end
    return t * (f:GetEffectiveScale() or 1)
end

local function Place()
    local box = _G.BottomManagedFrameContainer
    if not (box and box.SetPoint) or (box.IsForbidden and box:IsForbidden()) then return end
    local viewer = _G.EssentialCooldownViewer or _G.UtilityCooldownViewer
    if not (viewer and viewer.IsShown and viewer:IsShown()) then return end
    local top = 0
    for i = 1, 8 do
        local t = Top(_G["BoxerUIBar" .. i])
        local bar = _G["BoxerUIBar" .. i]
        -- only the bars along the bottom: the side columns do not get in the way
        if t and bar and bar:GetWidth() > bar:GetHeight() and t > top then top = t end
    end
    -- the player frame, and the row of buffs above it
    local pf = Top(_G.PillboxUF_playerFrame)
    if pf then top = math.max(top, pf + 40 * (UIParent:GetEffectiveScale() or 1)) end
    if top <= 0 then return end
    local want = math.floor(top / (UIParent:GetEffectiveScale() or 1) + 10)
    if lastSet == want and box.boxerPlaced then return end
    lastSet = want
    box.boxerPlaced = true
    box:ClearAllPoints()
    box:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, want)
end

local acc = 0
local f = CreateFrame("Frame")
f:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 1 then return end
    acc = 0
    if not B.CooldownClearOn() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    -- the game puts the container back now and then: noticed by where it is, not by what we last said
    local box = _G.BottomManagedFrameContainer
    if box and box.boxerPlaced then
        local ok, bottom = pcall(box.GetBottom, box)
        if ok and bottom and lastSet and math.abs(bottom - lastSet) > 2 then lastSet = nil end
    end
    pcall(Place)
end)