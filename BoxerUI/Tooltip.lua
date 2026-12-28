-- Where the game's tooltip shows: left where it is (the default), on the mouse, or at a spot you pick. Only tooltips that
-- use the game's own corner are moved (units, the world, buttons that ask for it); ones that sit beside what you point at
-- stay there. The game's function is hooked after it has run, never replaced, so nothing of its is tainted.
local ADDON, ns = ...
local B = ns.B

function B.TooltipWhere()
    local w = B.DB().tipWhere
    if w == "mouse" then return "mouse" end
    if w == "spot" and B.DB().tipSpot then return "spot" end
    return "game"
end

local function Anchor(tip, parent)
    if not (tip and parent and tip.SetOwner) then return end
    if tip.IsForbidden and tip:IsForbidden() then return end
    local where = B.TooltipWhere()
    if where == "mouse" then
        tip:SetOwner(parent, "ANCHOR_CURSOR")
    elseif where == "spot" then
        local s = B.DB().tipSpot
        tip:SetOwner(parent, "ANCHOR_NONE")
        tip:ClearAllPoints()
        tip:SetPoint(s.point, UIParent, "BOTTOMLEFT", s.x, s.y)
    end
end
B.TooltipAnchor = Anchor
if hooksecurefunc and GameTooltip_SetDefaultAnchor then hooksecurefunc("GameTooltip_SetDefaultAnchor", Anchor) end

-- the box you drag to say where: the tooltip grows from its corner nearest the screen's edge, so it stays on screen
local box
function B.TooltipSave(frame)
    local cx, cy = frame:GetCenter()
    if not cx then return end
    local right, top = cx > UIParent:GetWidth() / 2, cy > UIParent:GetHeight() / 2
    B.DB().tipSpot = {
        point = (top and "TOP" or "BOTTOM") .. (right and "RIGHT" or "LEFT"),
        x = right and frame:GetRight() or frame:GetLeft(),
        y = top and frame:GetTop() or frame:GetBottom(),
    }
end

local function Box()
    if box then return box end
    local c = BoxerUIAccent
    box = CreateFrame("Frame", "BoxerUITooltipSpot", UIParent)
    box:SetSize(220, 90)
    box:SetFrameStrata("FULLSCREEN_DIALOG")
    box:SetClampedToScreen(true)
    box:SetMovable(true); box:EnableMouse(true); box:RegisterForDrag("LeftButton")
    local edge = box:CreateTexture(nil, "BACKGROUND", nil, -8)
    edge:SetAllPoints(); edge:SetColorTexture(c[1], c[2], c[3], 0.9)
    local back = box:CreateTexture(nil, "BACKGROUND", nil, -7)
    back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1); back:SetColorTexture(0.04, 0.05, 0.09, 0.95)
    if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back, edge) end
    edge:SetColorTexture(c[1], c[2], c[3], 0.9)
    back:SetColorTexture(0.04, 0.05, 0.09, 0.95)
    local words = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    words:SetPoint("CENTER", 0, 12); words:SetText("Tooltips show here.\nDrag me.")
    local done = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    done:SetSize(90, 22); done:SetPoint("BOTTOM", 0, 8); done:SetText("Done")
    done:SetScript("OnClick", function() box:Hide() end)
    box:SetScript("OnDragStart", box.StartMoving)
    box:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); B.TooltipSave(self) end)
    box:Hide()
    return box
end

function B.TooltipMoveSpot()
    local f = Box()
    local s = B.DB().tipSpot
    f:ClearAllPoints()
    if s then f:SetPoint(s.point, UIParent, "BOTTOMLEFT", s.x, s.y)
    else f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -80, 320) end
    f:Show()
    B.TooltipSave(f)
end

--------------------------------------------------------------------------------
-- Comparing with what you wear: only while Shift is held, unless you choose always. It is the game's own setting, and
-- anything that puts the comparison up anyway is put away again while Shift is up.
--------------------------------------------------------------------------------
function B.CompareAlways() return B.DB().tipCompare == true end
local function Shift() return IsShiftKeyDown and IsShiftKeyDown() and true or false end
local function Apply()
    if SetCVar then pcall(SetCVar, "alwaysCompareItems", B.CompareAlways() and "1" or "0") end
end
function B.CompareHide()
    if B.CompareAlways() or Shift() then return end
    for _, tip in ipairs({ _G.ShoppingTooltip1, _G.ShoppingTooltip2 }) do
        if tip.Hide then tip:Hide() end
    end
end
function B.SetCompare(always)
    B.DB().tipCompare = always and true or nil
    B.DB().compareAsked = true
    Apply()
    B.CompareHide()
end
if hooksecurefunc then
    if GameTooltip_ShowCompareItem then hooksecurefunc("GameTooltip_ShowCompareItem", B.CompareHide) end
    if TooltipComparisonManager and TooltipComparisonManager.CompareItem then
        hooksecurefunc(TooltipComparisonManager, "CompareItem", B.CompareHide)
    end
end

-- whatever puts one up (the auction house has its own way), it is caught as it appears
for _, tip in ipairs({ _G.ShoppingTooltip1, _G.ShoppingTooltip2 }) do
    if tip.HookScript then tip:HookScript("OnShow", B.CompareHide) end
end

-- the line on an item you could wear, saying how to get the other way back
function B.CompareHint(tip, id)
    if tip ~= GameTooltip or not id or Shift() then return end
    if tip.IsForbidden and tip:IsForbidden() then return end
    local wear = IsEquippableItem or (C_Item and C_Item.IsEquippableItem)
    if not (wear and wear(id)) then return end
    if B.CompareAlways() then tip:AddLine("Always comparing. Turn off: /boxer", 0.5, 0.8, 0.8)
    else tip:AddLine("Comparison is turned off", 0.5, 0.8, 0.8) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tip, data) B.CompareHint(tip, data and data.id) end)
elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tip)
        local _, link = tip:GetItem()
        B.CompareHint(tip, link and tonumber(link:match("item:(%d+)")))
    end)
end

-- asked once: which way, then a word that it is done
local ask
function B.CompareAsk()
    if not ask then
        local c = BoxerUIAccent
        ask = CreateFrame("Frame", "BoxerUICompareAsk", UIParent)
        ask:SetSize(440, 150); ask:SetPoint("CENTER", 0, 80)
        ask:SetFrameStrata("FULLSCREEN_DIALOG"); ask:EnableMouse(true)
        local edge = ask:CreateTexture(nil, "BACKGROUND", nil, -8)
        edge:SetAllPoints(); edge:SetColorTexture(c[1], c[2], c[3], 0.7)
        local back = ask:CreateTexture(nil, "BACKGROUND", nil, -7)
        back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1); back:SetColorTexture(0.05, 0.07, 0.11, 0.98)
        if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back, edge) end
        edge:SetColorTexture(c[1], c[2], c[3], 0.7)
        back:SetColorTexture(0.05, 0.07, 0.11, 0.98)
        ask.head = ask:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); ask.head:SetPoint("TOP", 0, -18)
        ask.sub = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); ask.sub:SetPoint("TOP", 0, -52); ask.sub:SetWidth(400)
        local function Press(label, w, point, x, run)
            local b = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
            b:SetSize(w, 26); b:SetPoint(point, x, 18); b:SetText(label); b:SetScript("OnClick", run)
            return b
        end
        local shift, always, ok
        local function Done()
            ask.head:SetText("Done!")
            ask.sub:SetText(B.CompareAlways() and "Items you hover are compared with what you wear.\nChange it any time in /boxer."
                or "Hold Shift over an item to compare it.\nChange it any time in /boxer.")
            shift:Hide(); always:Hide(); ok:Show()
        end
        shift = Press("Only when I hold Shift", 190, "BOTTOMLEFT", 20, function() B.SetCompare(false); Done() end)
        always = Press("Always show it", 190, "BOTTOMRIGHT", -20, function() B.SetCompare(true); Done() end)
        ok = Press("OK", 120, "BOTTOM", 0, function() ask:Hide() end)
        ask.Reset = function()
            ask.head:SetText("Compare items with your gear?")
            ask.sub:SetText("When you hover an item, when should I show what you're wearing beside it?")
            shift:Show(); always:Show(); ok:Hide()
        end
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUICompareAsk") end
    end
    ask.Reset()
    ask:Show()
end

-- waits its turn: after the welcome tour, What's new and the map question, and never in a fight
local function AskWhenClear(tries)
    if B.DB().compareAsked then return end
    local news, map = _G.BoxerUIWhatsNew, _G.BoxerUIMapAsk
    if B.touring or (news and news.IsShown and news:IsShown()) or (map and map.IsShown and map:IsShown())
        or (InCombatLockdown and InCombatLockdown()) then
        if tries < 200 then C_Timer.After(3, function() AskWhenClear(tries + 1) end) end
        return
    end
    B.CompareAsk()
end
local first = CreateFrame("Frame")
first:RegisterEvent("PLAYER_LOGIN")
first:RegisterEvent("MODIFIER_STATE_CHANGED")
first:SetScript("OnEvent", function(_, event)
    if event == "MODIFIER_STATE_CHANGED" then B.CompareHide(); return end
    Apply()
    if C_Timer and C_Timer.After then C_Timer.After(14, function() AskWhenClear(1) end) end
end)

function B.SetTooltipWhere(where)
    B.DB().tipWhere = (where == "mouse" or where == "spot") and where or nil
    if where == "spot" and not B.DB().tipSpot then B.TooltipMoveSpot()
    elseif where ~= "spot" and box then box:Hide() end
end
