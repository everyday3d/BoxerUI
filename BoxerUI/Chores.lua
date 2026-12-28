BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Good boy chores, each with its own tick and all off to start with:
--   repair at a merchant who can (hold Shift as you open them to skip it; your own gold, never the guild's)
--   restock: /boxer restock 200 [shift-click an item]   keeps that many in your bags, bought from whoever sells it
--   duels: say no to every one
local ADDON, ns = ...
local B = ns.B

local function On(key) return B.DB()[key] == true end
function B.RepairOn() return On("autoRepair") end
function B.RestockOn() return On("restock") end
function B.DuelsOn() return On("noDuels") end
local function Set(key, on, word)
    B.DB()[key] = on and true or false
    B.Print(word .. (on and " on" or " off"))
end
function B.SetRepair(on) Set("autoRepair", on, "Auto repair") end
function B.SetRestock(on) Set("restock", on, "Restock") end
function B.SetNoDuels(on) Set("noDuels", on, "Declining duels") end

local function Money(c)
    if GetCoinTextureString then return GetCoinTextureString(c) end
    return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end

function B.Repair()
    if not (B.RepairOn() and CanMerchantRepair and CanMerchantRepair()) then return end
    if IsShiftKeyDown and IsShiftKeyDown() then return end
    local cost, can = GetRepairAllCost()
    if not can or not cost or cost <= 0 then return end
    if GetMoney() < cost then B.Print("Not enough money to repair (" .. Money(cost) .. ")."); return end
    RepairAllItems()
    B.Print("Repaired for " .. Money(cost) .. ".")
end

-- what to keep, for this character: item id -> how many
function B.RestockList()
    local db = B.DB()
    db.restockList = db.restockList or {}
    local who = tostring(UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName() or "")
    db.restockList[who] = db.restockList[who] or {}
    return db.restockList[who]
end

local function Name(id)
    local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    return n or ("item " .. id)
end

-- price of one bundle, how many are in it, and whether it costs something other than money
local function Offer(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local t = C_MerchantFrame.GetItemInfo(i)
        if t then return t.price, t.stackCount, t.hasExtendedCost end
    elseif GetMerchantItemInfo then
        local _, _, price, per, _, _, _, extended = GetMerchantItemInfo(i)
        return price, per, extended
    end
end

function B.Restock()
    if not B.RestockOn() or (IsShiftKeyDown and IsShiftKeyDown()) then return end
    local list = B.RestockList()
    if not next(list) then return end
    local money = GetMoney()
    for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local id = GetMerchantItemID(i)
        local want = id and list[id]
        if want then
            local price, per, extended = Offer(i)
            local need = want - (C_Item.GetItemCount(id) or 0)
            per = math.max(1, per or 1)
            if need > 0 and price and not extended then
                if price > 0 then need = math.min(need, math.floor(money / price * per)) end
                local most = math.max(1, GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or need)
                local left = need
                while left > 0 do
                    local n = math.min(left, most)
                    BuyMerchantItem(i, n)
                    left = left - n
                end
                if need > 0 then
                    money = money - math.ceil(need / per) * price
                    B.Print("Restocked " .. need .. " x " .. Name(id) .. ".")
                end
            end
        end
    end
end

-- /boxer restock            the list
-- /boxer restock 200 [item] keep 200 (0 takes it off)
-- /boxer restock clear
function B.RestockCommand(msg)
    msg = msg or ""
    local list = B.RestockList()
    if msg:lower():match("restock%s+clear") then
        for id in pairs(list) do list[id] = nil end
        B.Print("Restock list emptied.")
        return
    end
    local count, id = msg:match("(%d+)%s+.-item:(%d+)")
    if count then
        count, id = tonumber(count), tonumber(id)
        list[id] = count > 0 and math.min(count, 1000) or nil
        if count > 0 then B.DB().restock = true; B.Print("I'll keep " .. list[id] .. " x " .. Name(id) .. " in your bags.")
        else B.Print(Name(id) .. " is off the restock list.") end
        return
    end
    if not next(list) then B.Print("Nothing to restock yet: pick an item up and click the dog on the strip."); return end
    for item, n in pairs(list) do B.Print("keep " .. n .. " x " .. Name(item)) end
end

--------------------------------------------------------------------------------
-- The restock panel beside a vendor: what they sell, with - and + for how many to keep. The reagents my class uses come
-- first. Setting a number spends nothing: "Buy now" does, and every later visit buys by itself.
--------------------------------------------------------------------------------
local ROWS = 8
local REAGENTS = {
    MAGE = { 17031, 17032, 17020, 17056 },                          -- runes, arcane powder, light feather
    PRIEST = { 17028, 17029, 17056 },
    DRUID = { 17034, 17035, 17036, 17037, 17038, 17021, 17026 },
    PALADIN = { 17033, 21177 },
    SHAMAN = { 17030, 17057, 17058 },
    WARLOCK = { 5565, 16583 },
    ROGUE = { 5140, 5530, 2928, 8924, 2930, 8923, 5173, 3371, 3372, 8925 },
}

local function Suggested(id)
    local _, class = UnitClass("player")
    for _, want in ipairs(REAGENTS[class] or {}) do if want == id then return true end end
    if class == "HUNTER" then
        local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        if get and select(6, get(id)) == 6 then return true end       -- arrows and bullets
    end
    return false
end

local function Look(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local t = C_MerchantFrame.GetItemInfo(i)
        if t then return t.name, t.texture end
    elseif GetMerchantItemInfo then
        local name, texture = GetMerchantItemInfo(i)
        return name, texture
    end
end

-- what this vendor sells for money: class reagents first, then what is already on the list, then the rest
function B.VendorRows()
    local list, out = B.RestockList(), {}
    for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local id = GetMerchantItemID(i)
        local price, per, extended = Offer(i)
        if id and price and not extended then
            local name, icon = Look(i)
            per = math.max(1, per or 1)
            out[#out + 1] = { id = id, at = i, name = name or Name(id), icon = icon, price = price, per = per,
                              step = per > 1 and per or 5, suggested = Suggested(id), rank = list[id] and 2 or 3 }
            if out[#out].suggested then out[#out].rank = 1 end
        end
    end
    table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.at < b.at end)
    return out
end

function B.RestockStep(row, dir)
    local list = B.RestockList()
    local n = math.max(0, math.min(1000, (list[row.id] or 0) + dir * row.step))
    list[row.id] = n > 0 and n or nil
    if n > 0 then B.DB().restock = true end
    return n
end

-- what "Buy now" would cost, and whether anything is short
function B.RestockCost(rows)
    local list, total, short = B.RestockList(), 0, false
    for _, r in ipairs(rows) do
        local need = (list[r.id] or 0) - (C_Item.GetItemCount(r.id) or 0)
        if need > 0 then total, short = total + math.ceil(need / r.per) * r.price, true end
    end
    return total, short
end

local panel, tab, offset = nil, nil, 0
local Draw

local function Glass(f, alpha)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], alpha or 0.94)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7)
end

local function Small(parent, label, w)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w or 20, 20)
    Glass(b)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    return b
end

local function Build()
    if panel or not _G.MerchantFrame then return end
    panel = CreateFrame("Frame", "BoxerUIRestock", MerchantFrame, "BackdropTemplate")
    panel:SetSize(300, 70 + ROWS * 34)
    panel:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0)
    panel:SetFrameStrata("DIALOG")          -- over the bonus XP icon and friends
    panel:EnableMouse(true)
    panel.glassSkip = true                  -- Glass Skin dresses the vendor window: it must not strip ours of its sheet
    Glass(panel)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -10)
    title:SetText("Restock: how many to keep")
    local close = Small(panel, "x")
    close:SetPoint("TOPRIGHT", -6, -6)
    close:SetScript("OnClick", function() B.DB().restockHidden = true; panel:Hide() end)
    panel.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, panel)
        r:SetSize(284, 32)
        r:SetPoint("TOPLEFT", 8, -32 - (i - 1) * 34)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(28, 28); r.icon:SetPoint("LEFT")
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("TOPLEFT", 34, -3); r.name:SetWidth(160); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
        r.have = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.have:SetPoint("BOTTOMLEFT", 34, 3)
        r.plus = Small(r, "+"); r.plus:SetPoint("RIGHT")
        r.count = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.count:SetPoint("RIGHT", r.plus, "LEFT", -4, 0); r.count:SetWidth(42); r.count:SetJustifyH("CENTER")
        r.minus = Small(r, "-"); r.minus:SetPoint("RIGHT", r.count, "LEFT", -4, 0)
        r.plus:SetScript("OnClick", function() if r.row then B.RestockStep(r.row, 1); Draw() end end)
        r.minus:SetScript("OnClick", function() if r.row then B.RestockStep(r.row, -1); Draw() end end)
        panel.rows[i] = r
    end
    panel.buy = Small(panel, "Buy now", 284)
    panel.buy:SetPoint("BOTTOM", 0, 8)
    panel.buy:SetScript("OnClick", function() B.Restock() end)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; Draw() end)
    tab = Small(MerchantFrame, "Restock", 66)
    tab:SetPoint("BOTTOMLEFT", MerchantFrame, "TOPLEFT", 60, 2)
    tab:SetScript("OnClick", function()
        B.DB().restockHidden = panel:IsShown() and true or false
        panel:SetShown(not panel:IsShown())
        Draw()
    end)
end

function Draw()
    if not (panel and panel:IsShown()) then return end
    local rows, list = B.VendorRows(), B.RestockList()
    offset = math.max(0, math.min(offset, #rows - ROWS))
    for i, r in ipairs(panel.rows) do
        local row = rows[i + offset]
        r.row = row
        if row then
            r.icon:SetTexture(row.icon)
            r.name:SetText(row.name)
            if row.suggested then r.name:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]) else r.name:SetTextColor(1, 1, 1) end
            r.have:SetText("you have " .. (C_Item.GetItemCount(row.id) or 0))
            r.count:SetText(list[row.id] and tostring(list[row.id]) or "0")
            r:Show()
        else r:Hide() end
    end
    local cost, short = B.RestockCost(rows)
    panel.buy.text:SetText(short and ("Buy now  " .. Money(cost)) or "Nothing to buy")
end

-- as a vendor opens: the panel shows by itself where there is something for me, unless I closed it
function B.RestockPanel()
    Build()
    if not panel then return end
    offset = 0
    local rows = B.VendorRows()
    local mine = false
    for _, r in ipairs(rows) do if r.rank < 3 then mine = true end end
    panel:SetShown(mine and not B.DB().restockHidden)
    tab:SetShown(#rows > 0)
    Draw()
end
function B.RestockRefresh() Draw() end

function B.DeclineDuel(name)
    if not (B.DuelsOn() and CancelDuel) then return end
    CancelDuel()
    if StaticPopup_Hide then StaticPopup_Hide("DUEL_REQUESTED") end
    if issecretvalue and issecretvalue(name) then name = nil end
    B.Print("Declined a duel" .. (name and (" from " .. name) or "") .. ".")
end

local ev = CreateFrame("Frame")
B.choreEvents = ev
ev:SetScript("OnEvent", function(_, event, arg)
    if event == "MERCHANT_SHOW" then B.Repair(); B.Restock(); pcall(B.RestockPanel)
    elseif event == "MERCHANT_UPDATE" or event == "BAG_UPDATE_DELAYED" then pcall(B.RestockRefresh)
    elseif event == "DUEL_REQUESTED" then B.DeclineDuel(arg) end
end)

--------------------------------------------------------------------------------
-- Small helpers, each with its own switch and all off to start with. Holding Shift does things by hand.
--------------------------------------------------------------------------------
function B.AcceptOn() return On("autoAccept") end
function B.SkipTalkOn() return On("skipTalk") end
function B.FarZoomOn() return On("farZoom") end
function B.HideErrorsOn() return On("hideErrors") end
function B.TargetLineOn() return On("tipTarget") end
function B.BestRewardOn() return On("bestReward") end
function B.SetAccept(on) Set("autoAccept", on, "Accepting quests") end
function B.SetSkipTalk(on) Set("skipTalk", on, "Skipping the talk") end
function B.SetTargetLine(on) Set("tipTarget", on, "Targets in tooltips") end
function B.SetBestReward(on) Set("bestReward", on, "Best reward coin") end

local function Held() return IsShiftKeyDown and IsShiftKeyDown() end
local function Secret(v) return issecretvalue and issecretvalue(v) end

-- a quest ready to hand in comes first: taking new ones waits, so nothing clicks over the hand-in
local function Waiting()
    local G = C_GossipInfo
    for _, q in ipairs(G and G.GetActiveQuests and G.GetActiveQuests() or {}) do
        if q.isComplete then return true end
    end
    return false
end

function B.AcceptEvent(event)
    if not B.AcceptOn() or Held() then return end
    if event == "QUEST_DETAIL" then
        if QuestGetAutoAccept and QuestGetAutoAccept() then
            if CloseQuest then CloseQuest() end
        elseif AcceptQuest then AcceptQuest() end
    elseif event == "GOSSIP_SHOW" then
        local G = C_GossipInfo
        if not (G and G.GetAvailableQuests) or Waiting() then return end
        local q = G.GetAvailableQuests()[1]
        if q and q.questID then G.SelectAvailableQuest(q.questID) end
    elseif event == "QUEST_GREETING" then
        for i = 1, (GetNumActiveQuests and GetNumActiveQuests() or 0) do
            local _, done = GetActiveTitle(i)
            if done then return end
        end
        if GetNumAvailableQuests and GetNumAvailableQuests() > 0 then SelectAvailableQuest(1) end
    end
end

-- the game's own pictures on a talk line: banker, battlemaster, flight master, trainer, vendor. Not the innkeeper's "make
-- this your home", which should never happen by itself.
local SERVICE = { [132050] = true, [132051] = true, [132057] = true, [132058] = true, [132060] = true }
function B.SkipTalk()
    local G = C_GossipInfo
    if not (B.SkipTalkOn() and G and G.GetOptions) or Held() then return end
    if #(G.GetAvailableQuests() or {}) > 0 or #(G.GetActiveQuests() or {}) > 0 then return end
    local options = G.GetOptions()
    local only = options and #options == 1 and options[1]
    if only and only.gossipOptionID and SERVICE[only.icon] then G.SelectOption(only.gossipOptionID) end
end

local FAR = "4"
function B.SetFarZoom(on)
    Set("farZoom", on, "Farther camera zoom")
    if not (GetCVar and SetCVar) then return end
    local db = B.DB()
    if on then
        db.zoomWas = db.zoomWas or GetCVar("cameraDistanceMaxZoomFactor")
        pcall(SetCVar, "cameraDistanceMaxZoomFactor", FAR)
    elseif db.zoomWas then
        pcall(SetCVar, "cameraDistanceMaxZoomFactor", db.zoomWas)
        db.zoomWas = nil
    end
end

-- the red lines in the middle of the screen ("Not enough mana"). Only those: our own messages there still show.
local function Errors(hide)
    local f = _G.UIErrorsFrame
    if not f then return end
    if hide then f:UnregisterEvent("UI_ERROR_MESSAGE") else f:RegisterEvent("UI_ERROR_MESSAGE") end
end
function B.SetHideErrors(on) Set("hideErrors", on, "Hiding error messages"); Errors(on) end

-- "Targeting: name" under a player or creature in the tooltip
function B.TargetLine(tip)
    if not B.TargetLineOn() or not tip.GetUnit then return end
    local _, unit = tip:GetUnit()
    if not unit or Secret(unit) then return end
    local at = unit .. "target"
    if not UnitExists(at) then return end
    if UnitIsUnit(at, "player") then tip:AddLine("Targeting: |cffff5555YOU|r", 1, 0.82, 0.3)
    else
        local name = UnitName(at)
        if not name or Secret(name) then return end
        local _, class = UnitClass(at)
        local c = UnitIsPlayer(at) and class and not Secret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        tip:AddLine("Targeting: " .. (c and c.colorStr and ("|c" .. c.colorStr .. name .. "|r") or name), 1, 0.82, 0.3)
    end
    tip:Show()
end

-- which of the reward choices a vendor pays most for: its number, or nil while the game still has to look one up
function B.BestReward()
    local n = GetNumQuestChoices and GetNumQuestChoices() or 0
    if n < 2 then return nil end
    local best, most = nil, 0
    for i = 1, n do
        local link = GetQuestItemLink("choice", i)
        local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local price = link and select(11, get(link))
        if not price then return nil, true end
        local count = select(3, GetQuestItemInfo("choice", i)) or 1
        if price * math.max(1, count) > most then best, most = i, price * math.max(1, count) end
    end
    return best
end

local coin
local function RewardButton(i)
    local frame = _G.QuestInfoRewardsFrame
    for _, b in ipairs(frame and frame.RewardButtons or {}) do
        if b.type == "choice" and b:GetID() == i and b:IsShown() then return b end
    end
end
function B.MarkReward(again)
    if coin then coin:Hide() end
    if not B.BestRewardOn() then return end
    local i, later = B.BestReward()
    if later and not again and C_Timer then C_Timer.After(0.6, function() B.MarkReward(true) end) end
    local b = i and RewardButton(i)
    if not b then return end
    if not coin then
        coin = CreateFrame("Frame", "BoxerUIBestReward", b)
        coin:SetSize(18, 18)
        local art = coin:CreateTexture(nil, "OVERLAY")
        art:SetAllPoints(); art:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    end
    coin:SetParent(b)
    coin:ClearAllPoints(); coin:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -2)
    coin:SetFrameLevel((b:GetFrameLevel() or 1) + 5)
    coin:Show()
end

-- A popup when gear is down to 20%: once, and again only after it has been repaired and worn down again. Never in a fight;
-- it waits for the end of it.
local LOW = 0.2
function B.WearOn() return On("wearWarn") end
function B.WorstWear()
    local worst
    for slot = 1, 18 do
        local cur, max = nil, nil
        if GetInventoryItemDurability then cur, max = GetInventoryItemDurability(slot) end
        if cur and max and not Secret(cur) and not Secret(max) and max > 0 then
            if not worst or cur / max < worst then worst = cur / max end
        end
    end
    return worst
end

local wear, warned
local function WearBox()
    if wear then return wear end
    wear = CreateFrame("Frame", "BoxerUIWearWarn", UIParent, "BackdropTemplate")
    wear:SetSize(330, 74)
    wear:SetPoint("TOP", UIParent, "TOP", 0, -150)
    wear:EnableMouse(true)
    if B.Dress then B.Dress(wear) else Glass(wear) end
    local art = wear:CreateTexture(nil, "ARTWORK")
    art:SetSize(40, 40); art:SetPoint("LEFT", 14, 0); art:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
    local head = wear:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    head:SetPoint("TOPLEFT", 66, -16); head:SetText("Time to repair")
    wear.says = wear:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wear.says:SetPoint("TOPLEFT", 66, -42)
    local close = Small(wear, "x")
    close:SetPoint("TOPRIGHT", -8, -8)
    close:SetScript("OnClick", function() wear:Hide() end)
    wear:Hide()
    return wear
end

function B.WearCheck()
    if not B.WearOn() then if wear then wear:Hide() end return end
    local worst = B.WorstWear()
    if not worst or worst > LOW then
        warned = false
        if wear then wear:Hide() end
        return
    end
    local text = string.format("Your most worn piece is down to %d%%.", math.floor(worst * 100 + 0.5))
    if wear and wear:IsShown() then wear.says:SetText(text) return end
    if warned or (InCombatLockdown and InCombatLockdown()) then return end
    warned = true
    local box = WearBox()
    box.says:SetText(text)
    box:Show()
end
function B.SetWear(on) Set("wearWarn", on, "Durability warning"); warned = false; B.WearCheck() end

local more = CreateFrame("Frame")
B.helperEvents = more
more:SetScript("OnEvent", function(_, event)
    if event == "QUEST_COMPLETE" then
        if C_Timer then C_Timer.After(0.1, function() B.MarkReward() end) else B.MarkReward() end
    elseif event == "QUEST_DETAIL" or event == "QUEST_FINISHED" or event == "QUEST_PROGRESS" then
        if coin then coin:Hide() end
        if event == "QUEST_DETAIL" then B.AcceptEvent(event) end
    elseif event == "GOSSIP_SHOW" then B.AcceptEvent(event); B.SkipTalk()
    elseif event == "QUEST_GREETING" then B.AcceptEvent(event)
    elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then B.WearCheck() end
end)

local hooked
local function HelpersStart()
    for _, e in ipairs({ "QUEST_COMPLETE", "QUEST_DETAIL", "QUEST_FINISHED", "QUEST_PROGRESS", "GOSSIP_SHOW", "QUEST_GREETING",
        "UPDATE_INVENTORY_DURABILITY", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
        pcall(more.RegisterEvent, more, e)
    end
    if B.HideErrorsOn() then Errors(true) end
    if not hooked and GameTooltip and GameTooltip.HookScript then
        hooked = pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tip) pcall(B.TargetLine, tip) end)
    end
end

function B.ChoresStart()
    HelpersStart()
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    pcall(ev.RegisterEvent, ev, "MERCHANT_UPDATE")
    pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
    pcall(ev.RegisterEvent, ev, "DUEL_REQUESTED")
end
