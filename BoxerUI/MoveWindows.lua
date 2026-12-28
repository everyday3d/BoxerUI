-- Move the game's own windows: drag one by its top edge and it stays where you left it, Ctrl+mouse wheel there to make it
-- bigger or smaller, right-click there to put it back. We only lay a handle of our own over the title; what we remember
-- about each window is kept in our tables, never written on the game's frames.
local ADDON, ns = ...
local B = ns.B

local WINDOWS = {
    "CharacterFrame", "SpellBookFrame", "PlayerSpellsFrame", "PlayerTalentFrame", "TalentFrame", "LegacySystemFrame",
    "FriendsFrame", "SocialUIFrame", "CommunitiesFrame", "GuildFrame", "PVEFrame", "LFGParentFrame",
    "QuestFrame", "GossipFrame", "QuestLogFrame", "ItemTextFrame",
    "MerchantFrame", "MailFrame", "OpenMailFrame", "BankFrame", "GuildBankFrame", "TradeFrame",
    "AuctionFrame", "AuctionHouseFrame", "ClassTrainerFrame", "ProfessionsFrame", "ProfessionsBookFrame",
    "TradeSkillFrame", "CraftFrame", "TaxiFrame", "FlightMapFrame", "InspectFrame", "DressUpFrame",
    "MacroFrame", "AddonList", "HelpFrame", "SettingsPanel", "LootFrame",
}
B.MovableWindows = WINDOWS

local hooked = {}      -- name -> { f, handle, busy, moved }

-- OneForAll moves windows too: if its tick is on, ours stands back so the two never pull against each other
local function TheirsOn()
    local t = _G.OneForAllDB
    if type(t) ~= "table" then return false end
    return t.moveWindows == true or (type(t.qol) == "table" and t.qol.moveWindows == true)
end

function B.MoveOn() return B.DB().moveWindows ~= false end

local function Saved()
    local db = B.DB()
    db.windowSpots = db.windowSpots or {}
    return db.windowSpots
end

-- the game will not let a protected window be touched in a fight
local function Locked(f) return InCombatLockdown and InCombatLockdown() and f.IsProtected and f:IsProtected() end

-- put a window where it was left (spots are kept in screen units, so they hold at any size)
local function Apply(name)
    local w = hooked[name]
    local spot = Saved()[name]
    if not (w and spot and B.MoveOn()) or w.busy or w.dragging or TheirsOn() or Locked(w.f) then return end
    w.busy = true
    local f = w.f
    if spot.scale then f:SetScale(spot.scale) end
    if spot.x and spot.y then
        local s = f:GetScale() or 1
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", spot.x / s, spot.y / s)
    end
    w.busy = false
end

-- A window nobody has dragged (here or in OneForAll) that opens over your health bar and buffs is lifted clear of them,
-- its bottom tabs included. One you have placed yourself stays exactly where you put it.
local TABS, BUFFS = 32, 32
local function Placed(name)
    if Saved()[name] then return true end
    local t = _G.OneForAllDB
    if type(t) ~= "table" then return false end
    local pos = t.windowPos or (type(t.qol) == "table" and t.qol.windowPos)
    return type(pos) == "table" and pos[name] ~= nil
end
local function Lift(name)
    local w = hooked[name]
    local me = _G.PillboxUF_playerFrame
    -- the loot window can be set to open at the mouse: that is where it belongs until you drag it yourself
    if name == "LootFrame" or not (w and me and B.MoveOn()) or w.dragging or Locked(w.f) or Placed(name) then return end
    local f = w.f
    if not (f:IsShown() and me:IsShown()) then return end
    local s, ms = f:GetEffectiveScale(), me:GetEffectiveScale()
    local left, right, top, bottom = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
    local ml, mr, mt = me:GetLeft(), me:GetRight(), me:GetTop()
    if not (left and right and top and bottom and ml and mr and mt) then return end
    if right * s <= ml * ms or left * s >= mr * ms then return end          -- well to one side of it
    local need = (mt + BUFFS) * ms - (bottom - TABS) * s
    local room = UIParent:GetTop() * UIParent:GetEffectiveScale() - top * s
    local up = math.min(need, room)
    if up < 1 then return end
    local u = UIParent:GetEffectiveScale()
    w.busy = true
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top + up / s)
    w.busy = false
end

-- BAGSIDE BEGIN
-- A vendor, mail, trade or auction window the bags open over steps to their left while they are there. Where you put it is
-- still remembered: nothing is saved here.
local WITH_BAGS = { MerchantFrame = true, MailFrame = true, TradeFrame = true, AuctionFrame = true, AuctionHouseFrame = true }
local function Aside(name)
    local w = hooked[name]
    local bags = _G.ForeverBagtasticFrame
    if not (WITH_BAGS[name] and w and bags and B.MoveOn()) or w.dragging or Locked(w.f) then return end
    local f = w.f
    if not (f:IsShown() and bags:IsShown()) then return end
    local s, bs = f:GetEffectiveScale(), bags:GetEffectiveScale()
    local left, right, top, bottom = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
    local bl, br, bt, bb = bags:GetLeft(), bags:GetRight(), bags:GetTop(), bags:GetBottom()
    if not (left and right and top and bottom and bl and br and bt and bb) then return end
    -- the restock list hangs off the vendor's right side: it has to clear the bags too
    local edge = right * s
    local list = name == "MerchantFrame" and _G.BoxerUIRestock
    if list and list:IsShown() and list:GetRight() then edge = math.max(edge, list:GetRight() * list:GetEffectiveScale()) end
    if edge <= bl * bs or left * s >= br * bs or top * s <= bb * bs or bottom * s >= bt * bs then return end
    local to = math.max(0, left * s - (edge - bl * bs) - 8)
    if to >= left * s - 1 then return end
    w.busy = true
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", to / s, top)
    w.busy = false
end
-- BAGSIDE END

local bagsHooked
local function AsideAll()
    for name in pairs(WITH_BAGS) do pcall(Aside, name) end
end
-- the bags can open after the window they cover: look again when they do
local function WatchBags()
    local bags = _G.ForeverBagtasticFrame
    if bagsHooked or not (bags and bags.HookScript) then return end
    bagsHooked = true
    bags:HookScript("OnShow", function() if C_Timer and C_Timer.After then C_Timer.After(0, AsideAll) end end)
end
local function Later(name)
    if not (WITH_BAGS[name] and C_Timer and C_Timer.After) then return end
    for _, wait in ipairs({ 0.05, 0.3 }) do C_Timer.After(wait, function() WatchBags(); Aside(name) end) end
end

local function Keep(name)
    local f = hooked[name].f
    local x, y, s = f:GetLeft(), f:GetTop(), f:GetScale() or 1
    if not (x and y) then return end
    local spot = Saved()[name] or {}
    spot.x, spot.y = x * s, y * s
    Saved()[name] = spot
end

local function Attach(name)
    local f = _G[name]
    if hooked[name] or not (f and f.SetPoint and f.GetObjectType) then return end
    local h = CreateFrame("Frame", nil, f)
    h.glassSkip = true
    -- along the title, clear of the portrait on the left and the close button on the right
    h:SetPoint("TOPLEFT", f, "TOPLEFT", 64, 0)
    h:SetPoint("TOPRIGHT", f, "TOPRIGHT", -34, 0)
    h:SetHeight(22)
    h:SetFrameLevel((f:GetFrameLevel() or 1) + 8)
    local w = { f = f, handle = h }
    hooked[name] = w
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function()
        if Locked(f) then return end
        w.dragging = true
        f:SetMovable(true)
        f:StartMoving()
    end)
    local function Drop()
        if not w.dragging then return end
        w.dragging = false
        f:StopMovingOrSizing()
        if f.SetUserPlaced then f:SetUserPlaced(false) end       -- we remember the spot ourselves
        Keep(name)
    end
    h:SetScript("OnDragStop", Drop)
    h:SetScript("OnHide", Drop)
    h:EnableMouseWheel(true)
    h:SetScript("OnMouseWheel", function(_, delta)
        if not (IsControlKeyDown and IsControlKeyDown()) or Locked(f) then return end
        Keep(name)                                               -- the top left corner stays put as it grows
        local spot = Saved()[name]
        if not spot then return end
        spot.scale = math.max(0.6, math.min(1.4, math.floor(((f:GetScale() or 1) + delta * 0.05) * 20 + 0.5) / 20))
        Apply(name)
    end)
    h:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" or not Saved()[name] or Locked(f) then return end
        Saved()[name] = nil
        f:SetScale(1)
        B.Print("That window goes back to its own place the next time you open it.")
    end)
    -- the game places its windows again each time they open: ours goes on after
    if hooksecurefunc then hooksecurefunc(f, "SetPoint", function()
        if hooked[name].busy then return end
        Apply(name); Later(name)
    end) end
    if f.HookScript then
        f:HookScript("OnShow", function()
            Apply(name)
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function() Lift(name) end)
                C_Timer.After(0.2, function() Lift(name) end)
            end
            Later(name)
        end)
    end
    h:SetShown(B.MoveOn() and not TheirsOn())
    Apply(name)
end

-- LOOT ROLLS
-- The need / greed boxes stack up from the bottom middle, right over the action bars. They stand on a bar of ours instead:
-- drag it and the boxes go with it, right-click it to put it back. /boxer loot shows the bar with no roll up, to place it.
local LOOT_UP = 240             -- where it starts: clear of three rows of action bars
local loot = {}

-- Dominos and OneForAll move these too: whichever is running keeps them
local function RollsTheirs()
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return TheirsOn() or (loaded and loaded("Dominos_Roll")) and true or false
end

local function PlaceLoot()
    local c = _G.GroupLootContainer
    if not (c and loot.bar and B.MoveOn()) or loot.busy or RollsTheirs() or Locked(c) then return end
    loot.busy = true
    c:ClearAllPoints()
    c:SetPoint("BOTTOM", loot.bar, "TOP", 0, 4)
    loot.busy = false
end

local function StandLoot()
    local bar, spot = loot.bar, B.DB().lootSpot
    bar:ClearAllPoints()
    if spot then bar:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", spot.x, spot.y)
    else bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, LOOT_UP) end
end

local function ShowLootBar()
    local c = _G.GroupLootContainer
    if not loot.bar then return end
    loot.bar:SetShown(B.MoveOn() and not RollsTheirs() and (loot.preview or (c and c:IsShown())) and true or false)
end

local function AttachLoot()
    local c = _G.GroupLootContainer
    if loot.bar or not (c and c.SetPoint) or RollsTheirs() then return end
    local bar = CreateFrame("Frame", "BoxerUILootBar", UIParent)
    loot.bar = bar
    bar.glassSkip = true
    bar:SetSize(250, 18)
    bar:SetFrameStrata("DIALOG")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true); bar:EnableMouse(true); bar:RegisterForDrag("LeftButton")
    local tint = BoxerUIAccent or { 0.31, 0.82, 0.77 }
    local edge = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    edge:SetAllPoints(); edge:SetColorTexture(tint[1], tint[2], tint[3], 0.6)
    local back = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
    back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1); back:SetColorTexture(0.05, 0.07, 0.11, 0.9)
    if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back, edge) end
    edge:SetColorTexture(tint[1], tint[2], tint[3], 0.6)
    back:SetColorTexture(0.05, 0.07, 0.11, 0.9)
    local words = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    words:SetPoint("CENTER"); words:SetText("Loot rolls: drag me  (right-click resets)")
    local function Drop()
        if not loot.dragging then return end
        loot.dragging = false
        bar:StopMovingOrSizing()
        if bar.SetUserPlaced then bar:SetUserPlaced(false) end
        local l, r, b = bar:GetLeft(), bar:GetRight(), bar:GetBottom()
        if l and r and b then B.DB().lootSpot = { x = (l + r) / 2, y = b } end
        StandLoot()
    end
    bar:SetScript("OnDragStart", function() loot.dragging = true; bar:StartMoving() end)
    bar:SetScript("OnDragStop", Drop)
    bar:SetScript("OnHide", Drop)
    bar:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" then return end
        B.DB().lootSpot = nil
        StandLoot()
    end)
    bar:Hide()
    StandLoot()
    if hooksecurefunc then hooksecurefunc(c, "SetPoint", function() PlaceLoot() end) end
    if c.HookScript then
        c:HookScript("OnShow", function() PlaceLoot(); ShowLootBar() end)
        c:HookScript("OnHide", ShowLootBar)
    end
    PlaceLoot()
    ShowLootBar()
end

function B.PlaceLootRolls()
    if not B.MoveOn() then B.Print("tick \"Move game windows\" first"); return end
    AttachLoot()
    if not loot.bar then B.Print("another addon is moving the loot rolls on this character: place them there"); return end
    loot.preview = not loot.preview
    ShowLootBar()
    B.Print(loot.preview and "the loot rolls stand on this bar: drag it where you want them, then /boxer loot again" or "loot roll spot kept")
end
-- LOOT ROLLS END

local function Sweep()
    if not B.MoveOn() then return end
    for _, name in ipairs(WINDOWS) do pcall(Attach, name) end
    pcall(AttachLoot)
end

function B.SetMove(on)
    B.DB().moveWindows = on and true or false
    for name, w in pairs(hooked) do
        w.handle:SetShown(on and not TheirsOn())
        if on then Apply(name) end
    end
    Sweep()
    if not on and _G.BoxerUILootBar then _G.BoxerUILootBar:Hide() end
    B.Print("Moving game windows " .. (on and "on" or "off. A /reload puts them all back"))
end

function B.ResetWindows()
    local spots = Saved()
    for name in pairs(spots) do
        local w = hooked[name]
        if w and not Locked(w.f) then w.f:SetScale(1) end
        spots[name] = nil
    end
    B.Print("Game windows go back to their own places the next time you open them.")
end

local ev = CreateFrame("Frame")
B.moveEvents = ev
ev:SetScript("OnEvent", Sweep)

function B.MoveStart()
    pcall(ev.RegisterEvent, ev, "ADDON_LOADED")          -- many windows are only made when first needed
    Sweep()
end
