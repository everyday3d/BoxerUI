-- One box that finds things: BoxerUI's pages and settings, what is in your bags, recipes, quests and items.
--   /boxer find linen
local ADDON, ns = ...
local B = ns.B
local MOST = 8

-- ticks and pages a search can land on: { label, page }
B.findable = B.findable or {}
function B.Findable(label, page) B.findable[#B.findable + 1] = { label = label, page = page } end

local function Has(text, want) return type(text) == "string" and text:lower():find(want, 1, true) ~= nil end

local function Settings(want, pages)
    local out, seen = {}, {}
    local function Add(label, page)
        if #out < MOST and not seen[label] then seen[label] = true; out[#out + 1] = { text = label, page = page } end
    end
    for key, p in pairs(pages or {}) do if Has(p.label, want) or Has(p.about, want) then Add(p.label, key) end end
    for _, s in ipairs(B.findable) do if Has(s.label, want) then Add(s.label, s.page) end end
    -- the ticks on the add-ons' own option pages
    local function Walk(f, key, depth)
        for _, c in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
            if c.IsObjectType and c:IsObjectType("CheckButton") then
                local fs = c.Text or c.text
                if not (fs and fs.GetText) then
                    for _, r in ipairs(c.GetRegions and { c:GetRegions() } or {}) do
                        if r.GetObjectType and r:GetObjectType() == "FontString" and (r:GetText() or "") ~= "" then fs = r; break end
                    end
                end
                local label = fs and fs.GetText and fs:GetText()
                if type(label) == "string" then
                    label = label:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    if Has(label, want) then Add(label, key) end
                end
            end
            if depth < 6 then Walk(c, key, depth + 1) end
        end
    end
    for key, p in pairs(pages or {}) do
        local panel = p.m and p.m.options and _G[p.m.options]
        if panel then pcall(Walk, panel, key, 1) end
    end
    table.sort(out, function(a, b) return a.text < b.text end)
    return out
end

-- the game's picture of a thing, in front of its line
local QUEST = "Interface\\GossipFrame\\AvailableQuestIcon"
local function Pic(icon) return icon and ("|T" .. icon .. ":14:14|t ") or "" end
local function ItemIcon(id) return id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) end

local function Bags(want)
    local out, total, art = {}, {}, {}
    local C = C_Container
    if not C then return out end
    for bag = 0, 4 do
        for slot = 1, (C.GetContainerNumSlots(bag) or 0) do
            local info = C.GetContainerItemInfo(bag, slot)
            local link = info and info.hyperlink
            if link and not (issecretvalue and issecretvalue(link)) and Has(link:match("%[(.-)%]"), want) then
                if not total[link] then out[#out + 1] = link end
                total[link] = (total[link] or 0) + (info.stackCount or 1)
                art[link] = info.iconFileID
            end
        end
    end
    local lines = {}
    for i = 1, math.min(MOST, #out) do lines[i] = Pic(art[out[i]]) .. out[i] .. " x " .. total[out[i]] end
    return lines
end

local function Recipes(want)
    local sb = ns.mods and ns.mods.Skillbench
    local out = {}
    local all = sb and sb.skillData and sb.skillData.recipes
    for prof, list in pairs(all or {}) do
        for _, r in ipairs(list) do
            if #out < MOST and Has(r.n, want) then out[#out + 1] = Pic(ItemIcon(r.i) or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(r.s))) .. r.n .. "  |cff9fb0bd" .. prof .. " " .. (r.req or "") .. "|r" end
        end
    end
    table.sort(out, function(a, b) return a:gsub("^|T.-|t ", "") < b:gsub("^|T.-|t ", "") end)
    return out
end

-- the names sit inside each record's text: read them off without building 24,000 tables
local function Named(kind, want)
    local tn = ns.mods and ns.mods.TrueNorth
    local records = tn and tn.dataset and tn.dataset[kind]
    local out = {}
    for id, text in pairs(records or {}) do
        local name = text:match('^{"(.-)",') or text:match('^{"(.-)"}')
        if name and Has(name, want) then out[#out + 1] = { id = id, name = name } end
    end
    table.sort(out, function(a, b) if #a.name ~= #b.name then return #a.name < #b.name end return a.id < b.id end)
    while #out > MOST do table.remove(out) end
    return out
end

local function Source(tn, id)
    local drops = tn.data.Field("items", id, "npcDrops")
    local sells = tn.data.Field("items", id, "vendors")
    local who = drops and drops[1] or sells and sells[1]
    local name = who and tn.data.Field("npcs", who, "name")
    if not name then return "" end
    return "  |cff9fb0bd" .. (drops and drops[1] and "drops from " or "sold by ") .. name .. "|r"
end

function B.Find(text, pages)
    local want = tostring(text or ""):lower():match("^%s*(.-)%s*$")
    local found = { settings = {}, bags = {}, recipes = {}, quests = {}, items = {} }
    if #want < 2 then return found end
    found.settings = Settings(want, pages)
    found.bags = Bags(want)
    found.recipes = Recipes(want)
    local tn = ns.mods and ns.mods.TrueNorth
    for _, q in ipairs(Named("quests", want)) do
        local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q.id)
        found.quests[#found.quests + 1] = (C_Item and Pic(QUEST) or "") .. q.name .. (done and "  |cff7ce38bdone|r" or "")
    end
    for _, it in ipairs(Named("items", want)) do found.items[#found.items + 1] = Pic(ItemIcon(it.id)) .. it.name .. (tn and tn.data and Source(tn, it.id) or "") end
    return found
end

local box, links, cards, empty, host = nil, {}, {}, nil, nil
local GROUPS = {
    { "bags", "In your bags", "bags" }, { "recipes", "Recipes", "trades" }, { "quests", "Quests", "prep" }, { "items", "Items", "tooltips" },
}

local function Card(i)
    local c = cards[i]
    if c then return c end
    c = B.Card(host, 349, 170)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(30, 30); c.icon:SetPoint("TOPLEFT", 10, -6)
    c.title = B.Text(c, "GameFontNormalLarge", 46, 13, 286)
    c.rows = {}
    for n = 1, MOST do c.rows[n] = B.Text(c, "GameFontHighlightSmall", 12, 24 + n * 16, 328) end
    cards[i] = c
    return c
end

local function Show()
    if not (box and host) then return end
    local w = _G.BoxerUIWindow
    local found = B.Find(box:GetText(), w and w.pages)
    for i = 1, MOST do
        local s, b = found.settings[i], links[i]
        if s then
            b:SetText(s.text); b:Show()
            b:SetScript("OnClick", function() if w and w.ShowTab then w.ShowTab(s.page) end end)
        else b:Hide() end
    end
    local top = 4 + math.ceil(#found.settings / 2) * 26
    local used, y, row = 0, top, 0
    for _, g in ipairs(GROUPS) do
        local list = found[g[1]]
        if #list > 0 then
            used = used + 1
            local c = Card(used)
            c.icon:SetTexture("Interface\\AddOns\\BoxerUI\\media\\tile_" .. g[3])
            c.title:SetText(g[2])
            for n = 1, MOST do c.rows[n]:SetText(list[n] or "") end
            local h = 48 + #list * 16
            c:SetHeight(h)
            c:ClearAllPoints(); c:SetPoint("TOPLEFT", ((used - 1) % 2) * 355, -y); c:Show()
            row = math.max(row, h)
            if used % 2 == 0 then y, row = y + row + 6, 0 end
        end
    end
    for i = used + 1, #cards do cards[i]:Hide() end
    empty:SetShown(used == 0 and #found.settings == 0)
    local typed = box:GetText() or ""
    empty.words:SetText(#typed < 2 and "Type two letters or more and I'll sniff it out." or "Nothing by that name. I looked everywhere!")
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "search", label = "Search", icon = "search",
    about = "Find a setting, something in your bags, a recipe, a quest or an item.",
    build = function(f)
        host = f
        box = B.searchBox          -- the one at the top of the window
        for i = 1, MOST do
            local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
            b:SetSize(349, 22); b:SetPoint("TOPLEFT", ((i - 1) % 2) * 355, -2 - math.floor((i - 1) / 2) * 26)
            b:SetText(" ")
            b:Hide()
            links[i] = b
        end
        empty = B.Empty(f, 60)
    end,
    refresh = function() if box then box:SetFocus(); Show() end end,
}
-- the box at the top of the window was written in
function B.SearchTyped(typed)
    local w = _G.BoxerUIWindow
    if typed and w and w.ShowTab and box and (box:GetText() or "") ~= "" then w.ShowTab("search") end
    Show()
end

-- open the window on the search page with the words already in
function B.SearchFor(words)
    local w = _G.BoxerUIWindow
    if not (w and w:IsShown()) then B.Toggle() end
    w = _G.BoxerUIWindow
    if not (w and w.ShowTab) then return end
    w.ShowTab("search")
    if box then box:SetText(words or ""); Show() end
end
