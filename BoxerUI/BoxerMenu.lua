-- Everything BoxerUI can do, one click from the dog on the strip, so nobody has to remember a command.
-- Left click: the menu. Right click: the window. Click him while holding an item: keep that many in your bags.
local ADDON, ns = ...
local B = ns.B

-- the window, on one of its pages
function B.OpenPage(key)
    local w = _G.BoxerUIWindow
    if not (w and w:IsShown()) then B.Toggle() end
    w = _G.BoxerUIWindow
    if w and w.ShowTab then w.ShowTab(key) end
end

local COUNTS = { 5, 20, 50, 100, 200, 500, 1000 }

function B.Restocking(id, count)
    local list = B.RestockList()
    list[id] = count > 0 and count or nil
    local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ("item " .. id)
    if count > 0 then
        B.DB().restock = true
        B.Print("I'll keep " .. count .. " x " .. name .. " in your bags.")
    else B.Print(name .. " is off the restock list.") end
end

local function Name(id) return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ("item " .. id) end

local function Counts(menu, id)
    for _, n in ipairs(COUNTS) do menu:CreateButton("Keep " .. n, function() B.Restocking(id, n) end) end
end

local function RestockMenu(root)
    local list = B.RestockList()
    if not next(list) then
        root:CreateTitle("Nothing on the list yet")
        root:CreateTitle("Pick an item up, then click the dog")
        return
    end
    for id, n in pairs(list) do
        local item = root:CreateButton(Name(id) .. "  (" .. n .. ")")
        Counts(item, id)
        item:CreateButton("Take it off the list", function() B.Restocking(id, 0) end)
    end
end

function B.Menu(anchor)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then B.Toggle(); return end
    local kind, id
    if GetCursorInfo then kind, id = GetCursorInfo() end
    MenuUtil.CreateContextMenu(anchor, function(_, root)
        if kind == "item" and id then
            root:CreateTitle("Restock " .. Name(id))
            Counts(root, id)
            return
        end
        root:CreateTitle("BoxerUI")
        root:CreateButton("Open the window", function() B.Toggle() end)
        root:CreateDivider()
        root:CreateButton("Talent planner", function() B.OpenTalents() end)
    root:CreateButton("Quest prep", function() B.OpenPage("prep") end)
        root:CreateButton("Keys and attunements", function() B.OpenPage("keys") end)
        root:CreateButton("Run history", function() B.OpenPage("runs") end)
        root:CreateButton("Loot ledger", function() B.Ledger() end)
        root:CreateButton("Adventure journal", function() B.Journal() end)
        root:CreateButton("Search", function() B.OpenPage("search") end)
        root:CreateButton("Starter macros", function() B.OpenPage("macros") end)
        root:CreateDivider()
        root:CreateButton("Check my spell ranks", function() B.RankCheck(true) end)
        RestockMenu(root:CreateButton("Restock list"))
        if B.ShowTags then root:CreateButton("My dog tags", function() B.ShowTags() end) end
        root:CreateDivider()
        root:CreateCheckbox("Layout mode (move the frames)", function() return B.DB().layout end, function() B.SetLayout(not B.DB().layout) end)
        root:CreateCheckbox("Quick keybind", function() return B.KeyBindOn() end, function() B.SetKeyBind(not B.KeyBindOn()) end)
        root:CreateButton("What's new", function() if B.WhatsNew then B.WhatsNew() end end)
        root:CreateButton("Credits", function() B.OpenPage("credits") end)
        root:CreateButton("Tour", function() if B.Welcome then B.Welcome() end end)
    end)
end
