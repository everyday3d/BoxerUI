BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Mages: feed the party. When a trade with a group member opens, conjured water (mana users) or food (warriors and rogues)
-- goes in: as many stacks as the mage has chosen. The mage still presses Trade. The strip button turns it off and on.
local ADDON, ns = ...
local B = ns.B

local WATER = { 8079, 8078, 8077, 3772, 2136, 2288, 5350 }                 -- best first
local FOOD = { 22895, 8076, 8075, 1487, 1114, 1113, 5349 }
local NO_MANA = { WARRIOR = true, ROGUE = true }

local function Mage() local _, class = UnitClass("player"); return class == "MAGE" end
local function On() return B.DB().feed ~= false end

local function Slots(bag)
    if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
    return (_G.GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
end
local function Stack(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if info then return info.itemID, info.stackCount, info.isLocked end
    elseif _G.GetContainerItemInfo then
        local _, count, locked = GetContainerItemInfo(bag, slot)
        if count then return GetContainerItemID(bag, slot), count, locked end
    end
end
-- the level needed to eat or drink it
local function Needs(id)
    local get = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    local need = get and select(5, get(id))
    return type(need) == "number" and need or 0
end

-- how many stacks to hand over: 1 to the trade window's six slots
function B.FeedCount()
    local n = math.floor(tonumber(B.DB().feedStacks) or 1)
    return math.max(1, math.min(6, n))
end

-- up to n stacks someone of this level can use: the best rank first, the biggest stacks first
function B.FeedStacks(list, level, n)
    local out = {}
    for _, want in ipairs(list) do
        if #out >= n then break end
        if not level or level <= 0 or Needs(want) <= level then
            local found = {}
            for bag = 0, 4 do
                for slot = 1, Slots(bag) do
                    local id, count, locked = Stack(bag, slot)
                    if id == want and not locked then found[#found + 1] = { bag = bag, slot = slot, id = id, count = count or 0 } end
                end
            end
            table.sort(found, function(x, y) return x.count > y.count end)
            for _, s in ipairs(found) do if #out < n then out[#out + 1] = s end end
        end
    end
    return out
end

-- are they offering an item (the seventh slot is the one for enchanting and lock picking)
local function Offering()
    if not _G.GetTradeTargetItemLink then return false end
    for i = 1, 7 do if GetTradeTargetItemLink(i) then return true end end
    return false
end

local mine = {}            -- the trade slots this filled

-- they put something in after the food or water went in: take ours back out, into the bags
function B.FeedTakeBack()
    if not (next(mine) and Offering()) then return end
    if CursorHasItem and CursorHasItem() then return end
    for i in pairs(mine) do
        if GetTradePlayerItemLink and GetTradePlayerItemLink(i) then ClickTradeButton(i); ClearCursor() end
    end
    mine = {}
    B.Print("they are offering something, so the snacks are back in your bags")
end

-- put the stacks in the open trade; nothing if it is not a group member, they are offering something, or something of
-- yours is there already
function B.FeedTrade()
    if not (Mage() and On()) or Offering() then return end    local who = "NPC"                                                       -- the game's name for the person traded with
    local grouped = (UnitInParty and UnitInParty(who)) or (UnitInRaid and UnitInRaid(who))
    if not grouped then return end
    if (_G.GetTradePlayerItemLink and GetTradePlayerItemLink(1)) or (_G.CursorHasItem and CursorHasItem()) then return end
    local _, class = UnitClass(who)
    if not class then return end
    local food = NO_MANA[class] and true or false
    local stacks = B.FeedStacks(food and FOOD or WATER, UnitLevel and UnitLevel(who), B.FeedCount())
    if #stacks == 0 then
        B.Print("no conjured " .. (food and "food" or "water") .. " in your bags for " .. (UnitName(who) or "them"))
        return
    end
    local pick = (C_Container and C_Container.PickupContainerItem) or _G.PickupContainerItem
    mine = {}
    for i, s in ipairs(stacks) do
        pick(s.bag, s.slot)
        ClickTradeButton(i)
        mine[i] = true
    end
    if #stacks < B.FeedCount() then B.Print("only " .. #stacks .. " stack(s) to give") end
end

-- Tell the party when it goes on or off: at once, on the click. Never a stream of lines: a change within a few seconds of
-- the last message waits its turn, and says nothing if it ended up as the party last heard it.
local GAP = 6
local said, saidAt, waiting          -- what the party last heard, when, and whether a message is on its way

local function Say()
    waiting = false
    local on = On()
    if on == said then return end
    local inside = LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    if not (inside or (IsInGroup and IsInGroup())) then said = on; return end
    local now = GetTime()
    if saidAt and now - saidAt < GAP then
        waiting = true
        C_Timer.After(GAP - (now - saidAt), Say)
        return
    end
    said, saidAt = on, now
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    pcall(send, on and "Snack bar is OPEN! Trade me: fresh water for the casters, warm bread for the bruisers." or "Snack bar is CLOSED! Lick your bowls, the oven is off.",
        inside and "INSTANCE_CHAT" or "PARTY")
end

-- called with how it was before the click
function B.FeedTell(was)
    if said == nil then said = was end
    if waiting or not (C_Timer and C_Timer.After) then return end
    Say()
end

function B.BuildFeedButton()
    if _G.BoxerUIFeedButton or not Mage() then return end
    local b = CreateFrame("Button", "BoxerUIFeedButton", UIParent)
    b:SetSize(26, 26)
    b:SetFrameStrata("MEDIUM")
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(); b.icon:SetTexture("Interface\\Icons\\INV_Misc_Food_11"); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.note = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.note:SetPoint("BOTTOMRIGHT", 1, 0)
    local function Look()
        b.note:SetText(On() and tostring(B.FeedCount()) or "")
        if On() then b.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9) else b.edge:SetColorTexture(0.4, 0.4, 0.45, 0.9) end
        b.icon:SetDesaturated(not On())
    end
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnClick", function(_, button)
        local shift = IsShiftKeyDown and IsShiftKeyDown()
        if button == "RightButton" or not shift then
            local d, was = B.DB(), On()
            if button ~= "RightButton" then d.feed = not On()        -- click: off and on
            elseif not On() then d.feed = true                       -- right click: 1, 2 ... 6 stacks, then 1 again
            else d.feedStacks = B.FeedCount() % 6 + 1 end
            Look()
            B.FeedTell(was)
            if GameTooltip:IsOwned(b) then b:GetScript("OnEnter")(b) end
            return
        end
        local grouped = UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player")
            and ((UnitInParty and UnitInParty("target")) or (UnitInRaid and UnitInRaid("target")))
        if not grouped then B.Print("target someone in your group first"); return end
        InitiateTrade("target")
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Feed the party", 1, 1, 1)
        GameTooltip:AddLine("When you trade someone in your group, water goes in for mana users and food for warriors and rogues. You press Trade.",
            0.8, 0.85, 0.9, true)
        GameTooltip:AddLine(On() and ("Giving " .. B.FeedCount() .. (B.FeedCount() == 1 and " stack." or " stacks.")) or "Off: trades are not filled.",
            0.4, 1, 0.5, true)
        GameTooltip:AddLine("Click: off or on. Right click or scroll: how many (1 to 6). Shift + click: trade your target.", 1, 0.82, 0.3, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel", function(self, delta)
        local d, was = B.DB(), On()
        d.feed, d.feedStacks = true, math.max(1, math.min(6, B.FeedCount() + (delta > 0 and 1 or -1)))
        Look()
        B.FeedTell(was)
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    Look()
    if B.LayoutStrip then pcall(B.LayoutStrip) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("TRADE_SHOW")
f:RegisterEvent("TRADE_CLOSED")
f:RegisterEvent("TRADE_TARGET_ITEM_CHANGED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(_, event)
    if event == "TRADE_TARGET_ITEM_CHANGED" then
        pcall(B.FeedTakeBack)
    elseif event == "TRADE_CLOSED" then
        mine = {}
    elseif event == "TRADE_SHOW" then
        -- a moment later, so the game has the trade window and the partner ready
        if C_Timer and C_Timer.After then C_Timer.After(0.3, function() pcall(B.FeedTrade) end) else pcall(B.FeedTrade) end
    else
        pcall(B.BuildFeedButton)
    end
end)
