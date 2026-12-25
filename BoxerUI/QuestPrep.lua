BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Dungeon quest prep: pick a dungeon and see every quest for it that your character can do, what you have finished, and the
-- next step for the rest (who to see and where). Uses the quest data that comes with our compass, and the game's own pictures
-- of each dungeon. Idea from OneForAll (Smoergi).
--   /boxer prep
local ADDON, ns = ...
local B = ns.B

local function TN() return ns.mods and ns.mods.TrueNorth end
local function Data() local t = TN(); return t and t.data, t and t.dataset end

local function Fits(mask, id)
    if not mask or mask == 0 or not id then return true end
    return math.floor(mask / 2 ^ (id - 1)) % 2 == 1
end

-- the four races of each side: a quest for all of them is a quest for the side, whatever new race you are
local SIDE = { Alliance = { 1, 3, 4, 7 }, Horde = { 2, 5, 6, 8 } }

local function RaceFits(mask)
    local _, _, race = UnitRace("player")
    if Fits(mask, race) then return true end
    local side = UnitFactionGroup and SIDE[UnitFactionGroup("player")]
    if not side then return false end
    for _, id in ipairs(side) do if not Fits(mask, id) then return false end end
    return true
end

local function Mine(q, F)
    local _, _, class = UnitClass("player")
    return RaceFits(q[F.requiredRaces]) and Fits(q[F.requiredClasses], class)
end

local function Fields()
    local _, set = Data()
    local F = {}
    for i, n in ipairs(set.fields.quests or {}) do F[n] = i end
    return F
end

local PVP = { ["Alterac Valley"] = true, ["Arathi Basin"] = true, ["Warsong Gulch"] = true }

-- { { id, name, quests = {...}, level } } easiest first
local cache
function B.PrepDungeons()
    if cache then return cache end
    local data, set = Data()
    if not (set and set.zones and set.zones.dungeons) then return {} end
    local F, byArea, list = Fields(), {}, {}
    for area, d in pairs(set.zones.dungeons) do
        if not PVP[d[1]] then
            local e = { id = area, name = d[1], quests = {} }
            byArea[area] = e
            for _, alt in ipairs(d[2] or {}) do byArea[alt] = e end
            list[#list + 1] = e
        end
    end
    for id in pairs(set.quests) do
        local q = data.Record("quests", id)
        local e = q and byArea[q[F.zoneOrSort]]
        if e and Mine(q, F) then e.quests[#e.quests + 1] = id end
    end
    local out = {}
    for _, e in ipairs(list) do
        if #e.quests > 0 then
            local levels = {}
            for _, id in ipairs(e.quests) do
                local lv = data.Field("quests", id, "questLevel")
                if lv and lv > 0 then levels[#levels + 1] = lv end
            end
            table.sort(levels)
            e.level = levels[math.ceil(#levels / 2)] or 60
            table.sort(e.quests)
            out[#out + 1] = e
        end
    end
    table.sort(out, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
    cache = out
    return out
end

local function Done(id) return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) end
local function Carried(id) return C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id) end

-- "Name in Zone" for whoever starts a quest
local function Giver(id)
    local data = Data()
    local by = data.Field("quests", id, "startedBy")
    local kind, who = "npcs", by and by[1] and by[1][1]
    if not who then kind, who = "objects", by and by[2] and by[2][1] end
    if not who then
        local item = by and by[3] and by[3][1]
        local name = item and data.Field("items", item, "name")
        return name and ("the item " .. name) or "someone not yet known"
    end
    local name = data.Field(kind, who, "name") or "?"
    local zone = next(data.Field(kind, who, "spawns") or {})
    local where = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone)
    return name .. (where and (" in " .. where) or "")
end

-- the quest to do now on the way to this one: the first one in its chain not done yet
local function Next(id, seen)
    local data = Data()
    seen = seen or {}
    if seen[id] then return id end
    seen[id] = true
    local any = data.Field("quests", id, "preQuestSingle")
    if any and #any > 0 then
        local done = false
        for _, p in ipairs(any) do if Done(p) then done = true end end
        if not done then
            local pick = any[1]
            for _, p in ipairs(any) do
                local q = data.Record("quests", p)
                if q and Mine(q, Fields()) then pick = p; break end
            end
            return Next(pick, seen)
        end
    end
    for _, p in ipairs(data.Field("quests", id, "preQuestGroup") or {}) do
        if not Done(p) then return Next(p, seen) end
    end
    return id
end

-- one dungeon's quests, each with where you stand: state = todo | have | done | later
function B.PrepList(e)
    local data = Data()
    if not data then return {} end
    local out, seen = {}, {}
    local level = UnitLevel("player")
    for _, id in ipairs(e.quests) do
        local q = { id = id, name = data.Field("quests", id, "name") or ("Quest " .. id), level = data.Field("quests", id, "questLevel") or 0 }
        if Done(id) then q.state, q.note = "done", "Completed. Good boy!"
        elseif Carried(id) then q.state, q.note = "have", "In your log, ready for the dungeon"
        else
            local step = Next(id)
            local stepName = data.Field("quests", step, "name") or q.name
            local need = data.Field("quests", step, "requiredLevel") or 0
            if need > level then q.state, q.note = "later", "Opens at level " .. need
            else
                q.state = "todo"
                if step == id then q.note = "Pick up from " .. Giver(id)
                elseif Carried(step) then q.note = "Finish " .. stepName .. " first (in your log)"
                else q.note = "Start with " .. stepName .. " from " .. Giver(step) end
            end
        end
        -- the data holds some quests twice over: one card is enough
        local key = q.name .. q.state .. q.note
        if not seen[key] then seen[key] = true; out[#out + 1] = q end
    end
    return out
end

local GROUPS = {
    { "todo", "Go and fetch", "Interface\\GossipFrame\\AvailableQuestIcon", { 1, 0.82, 0.35 } },
    { "have", "In your log", "Interface\\GossipFrame\\ActiveQuestIcon", { 0.49, 0.89, 0.55 } },
    { "done", "Completed", "Interface\\RaidFrame\\ReadyCheck-Ready", BoxerUIAccent },
    { "later", "Later", "Interface\\PetBattles\\PetBattle-LockIcon", { 0.55, 0.6, 0.65 } },
}

local function Counts(list)
    local n = { todo = 0, have = 0, done = 0, later = 0 }
    for _, q in ipairs(list) do n[q.state] = n[q.state] + 1 end
    return n
end

-- the same as words, one line a quest
function B.PrepLines(e)
    local list = B.PrepList(e)
    local n = Counts(list)
    local out = { string.format("%s   %d in your log, %d to fetch, %d done", e.name, n.have, n.todo, n.done) }
    for _, g in ipairs(GROUPS) do
        for _, q in ipairs(list) do if q.state == g[1] then out[#out + 1] = g[2] .. ": " .. q.name .. " - " .. q.note end end
    end
    return out
end

---------------------------------------------------------------- pictures
local SCREEN = "Interface\\Glues\\LoadingScreens\\LoadScreen"
local ART = {
    ["Ragefire Chasm"] = SCREEN .. "RagefireChasm", ["Wailing Caverns"] = SCREEN .. "WailingCaverns",
    ["The Deadmines"] = SCREEN .. "Deadmines", ["Shadowfang Keep"] = SCREEN .. "ShadowFangKeep",
    ["Blackfathom Deeps"] = SCREEN .. "BlackFathomDeeps", ["The Stockade"] = 131870, ["Gnomeregan"] = SCREEN .. "Gnomeregan",
    ["Razorfen Kraul"] = 131865, ["Razorfen Downs"] = SCREEN .. "RazorfenDowns", ["Scarlet Monastery"] = SCREEN .. "ScarletMonastery2",
    ["Uldaman"] = SCREEN .. "Uldaman", ["Zul'Farrak"] = SCREEN .. "ZulFarrak", ["Maraudon"] = SCREEN .. "Maraudon",
    ["The Temple of Atal'Hakkar"] = SCREEN .. "SunkenTemple", ["Blackrock Depths"] = SCREEN .. "BlackrockDepths",
    ["Blackrock Spire"] = SCREEN .. "BlackrockSpire", ["Stratholme"] = SCREEN .. "Stratholme", ["Scholomance"] = SCREEN .. "Scholomance",
    ["Dire Maul"] = SCREEN .. "DireMaul", ["Molten Core"] = SCREEN .. "MoltenCore", ["Blackwing Lair"] = SCREEN .. "BlackWingLair",
    ["Naxxramas"] = SCREEN .. "Naxxramas", ["Zul'Gurub"] = SCREEN .. "ZulGurub",
    ["Ruins of Ahn'Qiraj"] = SCREEN .. "AhnQiraj20man", ["Temple of Ahn'Qiraj"] = SCREEN .. "AhnQiraj40man",
    ["Excavation Site: Wetlands"] = 7963777, ["City of Dalaran"] = 7963775,
}

local function Plain(name) return (tostring(name):lower():gsub("^the ", "")) end

-- the game's dungeon journal has a picture for the dungeons it knows, the new ones too
local journal
local function Journal()
    if journal then return journal end
    journal = {}
    if not EJ_GetInstanceByIndex then return journal end
    for _, raid in ipairs({ false, true }) do
        for i = 1, 80 do
            local ok, id, name, _, _, button, lore = pcall(EJ_GetInstanceByIndex, i, raid)
            if not ok or not id then break end
            local art = (lore and lore ~= 0 and lore) or (button and button ~= 0 and button)
            if name and art then journal[Plain(name)] = art end
        end
    end
    return journal
end

-- the picture for a dungeon, or nothing
function B.PrepArt(name)
    local art = ART[name]
    if art and type(art) == "string" and GetFileIDFromPath and not GetFileIDFromPath(art) then art = nil end
    if art then return art, true end
    art = Journal()[Plain(name)]
    if art then return art, false end
end

-- loading screens are tall, with their frame round the edge: show a band from the middle
local function Paint(tex, name)
    local art, screen = B.PrepArt(name)
    if not art then tex:Hide(); return false end
    tex:SetTexture(art)
    if screen then tex:SetTexCoord(0.04, 0.96, 0.32, 0.72) else tex:SetTexCoord(0, 1, 0.15, 0.75) end
    tex:Show()
    return true
end

---------------------------------------------------------------- the page
local WHITE = "Interface\\Buttons\\WHITE8X8"
local VIEW, LEFT, RIGHT, TOPCARD = 430, 190, 476, 108
local chosen, ui

local function Panel(parent, r, g, b, a)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(r, g, b, a); f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.25)
    return f
end

local function Scroll(parent, name, x, y, w, h)
    local s = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
    s:SetPoint("TOPLEFT", x, -y); s:SetSize(w, h)
    s.boxerClip = true          -- what is inside scrolls here, the window's page need not grow for it
    local c = CreateFrame("Frame", nil, s)
    c:SetSize(w, h)
    s:SetScrollChild(c)
    return s, c
end

local function Text(parent, font, x, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, -y); fs:SetWidth(width); fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    return fs
end

local function Picture(parent, shade)
    local art = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
    art:SetPoint("TOPLEFT", 1, -1); art:SetPoint("BOTTOMRIGHT", -1, 1)
    local dim = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
    dim:SetPoint("TOPLEFT", 1, -1); dim:SetPoint("BOTTOMRIGHT", -1, 1)
    dim:SetColorTexture(0.02 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.07 * BoxerUITint[3], shade)
    return art, dim
end

local function Card(i)
    local c = ui.cards[i]
    if c then return c end
    c = Panel(ui.body, 0.07, 0.10, 0.15, 0.95)
    c:SetSize(RIGHT, 40)
    c.stripe = c:CreateTexture(nil, "ARTWORK"); c.stripe:SetPoint("TOPLEFT", 1, -1); c.stripe:SetPoint("BOTTOMLEFT", 1, 1); c.stripe:SetWidth(3)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(20, 20); c.icon:SetPoint("LEFT", 12, 0)
    c.name = Text(c, "GameFontNormal", 42, 6, RIGHT - 110)
    c.note = Text(c, "GameFontHighlightSmall", 42, 23, RIGHT - 52)
    c.level = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); c.level:SetPoint("TOPRIGHT", -8, -7)
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self)
        if not self.q then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.q.name, 1, 0.82, 0.3)
        GameTooltip:AddLine(self.q.note, 0.85, 0.9, 1, true); GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ui.cards[i] = c
    return c
end

local function Head(i)
    local h = ui.heads[i]
    if not h then h = Text(ui.body, "GameFontNormalLarge", 2, 0, RIGHT); ui.heads[i] = h end
    return h
end

-- how many of a dungeon's quests are finished, by name so a doubled one counts once
local function Tally(e)
    local data = Data()
    local names = {}
    for _, id in ipairs(e.quests) do
        local n = data.Field("quests", id, "name") or id
        names[n] = names[n] or (Done(id) and true or false)
    end
    local done, all = 0, 0
    for _, d in pairs(names) do all = all + 1; if d then done = done + 1 end end
    return done, all
end

-- which dungeons the list shows: { key, label, from, to }. "near" is around your own level.
B.PREP_RANGES = {
    { "near", "Near my level" }, { "10", "Levels 1 to 19", 1, 19 }, { "20", "Levels 20 to 29", 20, 29 }, { "30", "Levels 30 to 39", 30, 39 },
    { "40", "Levels 40 to 49", 40, 49 }, { "50", "Levels 50 to 59", 50, 59 }, { "60", "Level 60", 60, 99 }, { "all", "All dungeons", 0, 99 },
}

function B.PrepRange() return B.DB().prepRange or "near" end

-- the dungeons in the range picked
function B.PrepShown()
    local key, from, to = B.PrepRange(), nil, nil
    for _, r in ipairs(B.PREP_RANGES) do if r[1] == key then from, to = r[3], r[4] end end
    if not from then
        local level = UnitLevel("player")
        from, to = level - 6, level + 8
    end
    local out = {}
    for _, e in ipairs(B.PrepDungeons()) do if e.level >= from and e.level <= to then out[#out + 1] = e end end
    return out
end

local function RangeLabel()
    for _, r in ipairs(B.PREP_RANGES) do if r[1] == B.PrepRange() then return r[2] end end
    return "Near my level"
end

local function Show()
    if not ui then return end
    local level = UnitLevel("player")
    local shown = B.PrepShown()
    local place = {}
    for i, e in ipairs(shown) do place[e] = i end
    ui.pick:SetText(RangeLabel() .. "  v")
    ui.none:SetShown(#shown == 0)
    ui.side:SetHeight(math.max(10, #shown * 49))
    -- the dungeon on the right is always one from the list, where there is one
    if chosen and not place[chosen] and shown[1] then chosen = shown[1] end
    for i, e in ipairs(B.PrepDungeons()) do
        local row = ui.rows[i]
        row:SetShown(place[e] ~= nil)
        if place[e] then row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -(place[e] - 1) * 49) end
        local done, all = Tally(e)
        local colour = e.level > level + 3 and "|cffd98080" or (e.level < level - 5 and "|cff8a96a0" or "|cffffd35a")
        row.name:SetText(e.name)
        row.count:SetText(colour .. "level " .. e.level .. "|r   " .. (done == all and "|cff" .. BoxerUIAccent.hex .. "all done|r" or (done .. "/" .. all .. " done")))
        Paint(row.art, e.name)
        if chosen == e then
            row.dim:SetColorTexture(0.02 * BoxerUITint[1], 0.10 * BoxerUITint[2], 0.12 * BoxerUITint[3], 0.35); row:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
        else
            row.dim:SetColorTexture(0.02 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.07 * BoxerUITint[3], 0.68); row:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.2)
        end
    end
    if not chosen then return end
    local list = B.PrepList(chosen)
    local n = Counts(list)
    Paint(ui.art, chosen.name)
    ui.title:SetText(chosen.name)
    ui.sum:SetText(string.format("%d of %d completed   %d in your log   %d to fetch", n.done, #list, n.have, n.todo))
    local part = #list > 0 and n.done / #list or 0
    local ready = #list > 0 and (n.done + n.have) / #list or 0
    ui.fill:SetWidth(math.max(0.01, (RIGHT - 2) * part)); ui.fill:SetShown(part > 0)
    ui.log:SetWidth(math.max(0.01, (RIGHT - 2) * ready)); ui.log:SetShown(ready > 0)
    local y, used, heads = 0, 0, 0
    for _, g in ipairs(GROUPS) do
        if n[g[1]] > 0 then
            heads = heads + 1
            local h = Head(heads)
            h:ClearAllPoints(); h:SetPoint("TOPLEFT", 2, -y - 4)
            h:SetText(g[2] .. "  (" .. n[g[1]] .. ")"); h:SetTextColor(g[4][1], g[4][2], g[4][3]); h:Show()
            y = y + 26
            for _, q in ipairs(list) do
                if q.state == g[1] then
                    used = used + 1
                    local c = Card(used)
                    c.q = q
                    c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y); c:Show()
                    c.icon:SetTexture(g[3])
                    c.stripe:SetColorTexture(g[4][1], g[4][2], g[4][3], 0.9)
                    c.name:SetText(q.name); c.note:SetText(q.note)
                    c.level:SetText(q.level > 0 and ("level " .. q.level) or "")
                    local dim = q.state == "done" or q.state == "later"
                    c.name:SetTextColor(dim and 0.62 or 1, dim and 0.68 or 0.86, dim and 0.74 or 0.4)
                    y = y + 44
                end
            end
        end
    end
    for i = used + 1, #ui.cards do ui.cards[i]:Hide() end
    for i = heads + 1, #ui.heads do ui.heads[i]:Hide() end
    ui.body:SetHeight(math.max(10, y))
end

local function Build(f)
    ui = { rows = {}, cards = {}, heads = {} }
    local list = B.PrepDungeons()
    local pick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    pick:SetSize(LEFT - 4, 24); pick:SetPoint("TOPLEFT", 0, 0)
    local function Choose(key)
        B.DB().prepRange = key
        Show()
        if ui.sideScroll.SetVerticalScroll then ui.sideScroll:SetVerticalScroll(0) end
    end
    pick:SetScript("OnClick", function(self)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                for _, r in ipairs(B.PREP_RANGES) do
                    root:CreateRadio(r[2], function() return B.PrepRange() == r[1] end, function() Choose(r[1]) end)
                end
            end)
        else
            -- no menu in this client: step through them
            local at = 1
            for i, r in ipairs(B.PREP_RANGES) do if r[1] == B.PrepRange() then at = i end end
            Choose(B.PREP_RANGES[at % #B.PREP_RANGES + 1][1])
        end
    end)
    ui.pick = pick
    local sideScroll, side = Scroll(f, "BoxerUIPrepList", 0, 30, LEFT, VIEW - 34)
    ui.sideScroll, ui.side = sideScroll, side
    ui.none = Text(f, "GameFontDisableSmall", 6, 40, LEFT - 12)
    ui.none:SetText("No dungeons in this range.")
    for i, e in ipairs(list) do
        local row = Panel(side, 0.07, 0.10, 0.15, 0.9)
        row:SetSize(LEFT - 4, 46); row:SetPoint("TOPLEFT", 0, -(i - 1) * 49)
        row.art, row.dim = Picture(row, 0.68)
        row.name = Text(row, "GameFontHighlight", 8, 8, LEFT - 16)
        row.count = Text(row, "GameFontHighlightSmall", 8, 27, LEFT - 16)
        row:EnableMouse(true)
        row:SetScript("OnMouseUp", function()
            chosen = e
            Show()
            if ui.scroll.SetVerticalScroll then ui.scroll:SetVerticalScroll(0) end
        end)
        ui.rows[i] = row
    end
    local x = LEFT + 32
    local card = Panel(f, 0.05, 0.13, 0.16, 0.95)
    card:SetPoint("TOPLEFT", x, 0); card:SetSize(RIGHT, TOPCARD)
    ui.art = Picture(card, 0.35)
    local dog = card:CreateTexture(nil, "ARTWORK")
    dog:SetSize(52, 52); dog:SetPoint("TOPRIGHT", -8, -6); dog:SetTexture("Interface\\AddOns\\BoxerUI\\media\\tile_home")
    ui.title = Text(card, "GameFontNormalHuge", 12, 52, RIGHT - 24)
    ui.sum = Text(card, "GameFontHighlight", 12, 78, RIGHT - 24)
    local track = card:CreateTexture(nil, "BORDER")
    track:SetPoint("BOTTOMLEFT", 1, 1); track:SetSize(RIGHT - 2, 8); track:SetColorTexture(0, 0, 0, 0.7)
    ui.log = card:CreateTexture(nil, "ARTWORK", nil, 1); ui.log:SetPoint("BOTTOMLEFT", 1, 1); ui.log:SetHeight(8); ui.log:SetColorTexture(0.49, 0.89, 0.55, 0.45)
    ui.fill = card:CreateTexture(nil, "ARTWORK", nil, 2); ui.fill:SetPoint("BOTTOMLEFT", 1, 1); ui.fill:SetHeight(8); ui.fill:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    ui.scroll, ui.body = Scroll(f, "BoxerUIPrepQuests", x, TOPCARD + 8, RIGHT, VIEW - TOPCARD - 12)
    if #list == 0 then ui.title:SetText("No quest data"); ui.sum:SetText("Tick Compass & quests on the Add-ons page.") end
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "prep", label = "Quest prep", icon = "prep",
    about = "Every quest for a dungeon and your next step for each, before you go in.",
    build = Build,
    refresh = function()
        if not chosen then
            -- start on the dungeon nearest your level
            local level = UnitLevel("player")
            for _, e in ipairs(B.PrepDungeons()) do
                if not chosen or math.abs(e.level - level) < math.abs(chosen.level - level) then chosen = e end
            end
        end
        Show()
    end,
}
