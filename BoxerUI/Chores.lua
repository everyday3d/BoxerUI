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
    if event == "MERCHANT_SHOW" then B.Repair(); B.Restock()
    elseif event == "DUEL_REQUESTED" then B.DeclineDuel(arg) end
end)

function B.ChoresStart()
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    pcall(ev.RegisterEvent, ev, "DUEL_REQUESTED")
end
