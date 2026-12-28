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

-- what every character of yours has finished: each one is written down when you log in on it
local function CharKey()
    local name = UnitName and UnitName("player")
    if not name then return nil end
    local realm = GetRealmName and GetRealmName()
    return name .. (realm and ("-" .. realm) or ""), name
end

function B.RememberDone(one)
    local key, name = CharKey()
    if not key then return end
    local db = B.DB()
    db.doneBy = db.doneBy or {}
    local me = db.doneBy[key] or { done = {} }
    db.doneBy[key] = me
    me.name = name
    me.class = UnitClass and select(2, UnitClass("player"))
    if one then me.done[one] = true end
    local all = C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs and C_QuestLog.GetAllCompletedQuestIDs()
    for _, id in ipairs(all or {}) do me.done[id] = true end
end

-- the names, in their class colours, of your other characters who have finished it; nil when none has
function B.OthersDone(id)
    local mine = CharKey()
    local out = {}
    for key, c in pairs(B.DB().doneBy or {}) do
        if key ~= mine and c.done[id] then
            local col = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
            out[#out + 1] = { name = c.name, text = col and string.format("|cff%02x%02x%02x%s|r",
                math.floor(col.r * 255), math.floor(col.g * 255), math.floor(col.b * 255), c.name) or c.name }
        end
    end
    if not out[1] then return nil end
    table.sort(out, function(a, b) return a.name < b.name end)
    for i, c in ipairs(out) do out[i] = c.text end
    return table.concat(out, ", ")
end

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

-- "Name in Zone (x, y)" for the first of the people or things in one of a quest's lists
local function Who(by)
    local data = Data()
    local kind, who = "npcs", by and by[1] and by[1][1]
    if not who then kind, who = "objects", by and by[2] and by[2][1] end
    if not who then
        local item = by and by[3] and by[3][1]
        local name = item and data.Field("items", item, "name")
        return name and ("the item " .. name) or "someone not yet known"
    end
    local name = data.Field(kind, who, "name") or "?"
    local zone, spots = next(data.Field(kind, who, "spawns") or {})
    local where = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone)
    local spot = spots and spots[1]
    local at = (spot and spot[1] and spot[1] > 0) and string.format("  (%d, %d)", math.floor(spot[1] + 0.5), math.floor(spot[2] + 0.5)) or ""
    return name .. (where and (" in " .. where) or "") .. at
end

-- every quest that leads to this one, this one, and what follows it, first to last
function B.ChainIds(id)
    local data = Data()
    local out, seen = {}, {}
    local function Before(q)
        if seen[q] or #out > 30 then return end
        seen[q] = true
        local any = data.Field("quests", q, "preQuestSingle")
        if any and #any > 0 then
            -- one of these is enough: the one you did, else the one your character can do
            local pick
            for _, p in ipairs(any) do if Done(p) or Carried(p) then pick = p; break end end
            if not pick then
                for _, p in ipairs(any) do
                    local r = data.Record("quests", p)
                    if r and Mine(r, Fields()) then pick = p; break end
                end
            end
            Before(pick or any[1])
        end
        for _, p in ipairs(data.Field("quests", q, "preQuestGroup") or {}) do Before(p) end
        out[#out + 1] = q
    end
    Before(id)
    local nx = data.Field("quests", id, "nextQuestInChain")
    while nx and nx > 0 and not seen[nx] and #out <= 30 do
        local r = data.Record("quests", nx)
        if not (r and Mine(r, Fields())) then break end
        seen[nx] = true; out[#out + 1] = nx
        nx = data.Field("quests", nx, "nextQuestInChain")
    end
    return out
end

-- the steps of a quest's chain, each with where you stand: state = done | ready | have | next | wait
function B.Chain(id)
    local data = Data()
    local out, current = {}, nil
    local level = UnitLevel("player")
    for n, q in ipairs(B.ChainIds(id)) do
        local s = { id = q, name = data.Field("quests", q, "name") or ("Quest " .. q), goal = q == id, others = B.OthersDone(q) }
        local from, to = Who(data.Field("quests", q, "startedBy")), Who(data.Field("quests", q, "finishedBy"))
        local need = data.Field("quests", q, "requiredLevel") or 0
        local words = data.Field("quests", q, "objectivesText")
        local what = type(words) == "table" and table.concat(words, " ") or words
        if Done(q) then s.state, s.status, s.where = "done", "Done. Good dog!", "From " .. from
        elseif Carried(q) then
            if C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(q) then
                s.state, s.status, s.where = "ready", "Ready to hand in", "Take it to " .. to
            else
                s.state, s.status, s.where = "have", "In your log", (what and what ~= "" and what or "Finish it") .. "  Then: " .. to
            end
        elseif need > level then s.state, s.status, s.where = "wait", "Opens at level " .. need, "From " .. from
        elseif not current then s.state, s.status, s.where = "next", "Go and pick it up", "From " .. from
        else s.state, s.status, s.where = "wait", "After step " .. (n - 1), "From " .. from end
        if not current and s.state ~= "done" then current = n end
        out[n] = s
    end
    return out, current
end

-- "Name in Zone (x, y)" for one person or thing, and the spot to mark when there is one
local function Place(kind, id)
    local data, set = Data()
    local name = data.Field(kind, id, "name")
    if not name then return nil end
    local zone, spots = next(data.Field(kind, id, "spawns") or {})
    local where = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone)
    local at = spots and spots[1]
    local text, spot = name .. (where and (" in " .. where) or ""), nil
    if at and at[1] and at[1] > 0 then
        text = text .. string.format("  (%d, %d)", math.floor(at[1] + 0.5), math.floor(at[2] + 0.5))
        local map = set and set.zones and set.zones.areaToMap and set.zones.areaToMap[zone]
        if map then spot = { map = map, x = at[1] / 100, y = at[2] / 100, name = name } end
    end
    return text, spot
end

-- the first few of a list of people or things, one line each
local function Some(kind, ids, most)
    local out, spot = {}, nil
    for _, id in ipairs(ids or {}) do
        local text, here = Place(kind, id)
        if text then
            out[#out + 1] = text
            spot = spot or here
            if #out >= (most or 3) then break end
        end
    end
    return out, spot
end

-- what a quest asks you to kill, use and collect, and where each comes from
local function Needs(id)
    local data = Data()
    local out, spot, rows = {}, nil, {}
    local goals = data.Field("quests", id, "objectives") or {}
    local function Add(line, here) out[#out + 1] = line; spot = spot or here end
    local function Row(icon, title, sub) rows[#rows + 1] = { icon = icon, title = title, lines = sub or {} }; return rows[#rows] end
    for _, g in ipairs(goals[1] or {}) do
        local text, here = Place("npcs", g[1])
        if text then Add("Kill or talk to " .. text, here); Row("Interface\\Icons\\Ability_DualWield", "Kill or talk to", { text }) end
    end
    for _, g in ipairs(goals[2] or {}) do
        local text, here = Place("objects", g[1])
        if text then Add("Use " .. text, here); Row("Interface\\Icons\\INV_Misc_Gear_01", "Use", { text }) end
    end
    for _, g in ipairs(goals[3] or {}) do
        local item = data.Field("items", g[1], "name")
        if item then
            Add("Get " .. item)
            local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(g[1])) or (GetItemIcon and GetItemIcon(g[1]))
            local row = Row(icon or "Interface\\Icons\\INV_Misc_QuestionMark", "Get " .. item)
            local n = 0
            for _, source in ipairs({ { "npcs", "npcDrops", "from " }, { "objects", "objectDrops", "in " }, { "npcs", "vendors", "sold by " } }) do
                local lines, here = Some(source[1], data.Field("items", g[1], source[2]), 3 - n)
                for _, l in ipairs(lines) do Add("     " .. source[3] .. l); row.lines[#row.lines + 1] = source[3] .. l; n = n + 1 end
                spot = spot or here
                if n >= 3 then break end
            end
        end
    end
    return out, spot, rows
end

-- everything there is to say about doing one quest: { name, level, now = the next thing to do, parts = { { title, lines } },
-- spot = the place to mark for that next thing, others }
function B.PrepHow(id)
    local data = Data()
    local how = { id = id, name = data.Field("quests", id, "name") or ("Quest " .. id), parts = {}, others = B.OthersDone(id),
        level = data.Field("quests", id, "questLevel") or 0 }
    local function Part(title, lines, icon, extra)
        if not (lines and #lines > 0) then return end
        local p = extra or {}
        p.title, p.lines, p.icon = title, lines, icon
        how.parts[#how.parts + 1] = p
    end
    local by, to = data.Field("quests", id, "startedBy") or {}, data.Field("quests", id, "finishedBy") or {}
    local function Ends(list)
        local lines, spot = Some("npcs", list[1])
        if not lines[1] then lines, spot = Some("objects", list[2]) end
        if not lines[1] then
            local item = list[3] and list[3][1] and data.Field("items", list[3][1], "name")
            if item then
                lines = { "Starts from the item " .. item }
                local from, here = Some("npcs", data.Field("items", list[3][1], "npcDrops"))
                for _, l in ipairs(from) do lines[#lines + 1] = "     from " .. l end
                spot = here
            end
        end
        return lines, spot
    end
    local from, fromSpot = Ends(by)
    local back, backSpot = Ends(to)
    local needs, needSpot, needRows = Needs(id)
    local words = data.Field("quests", id, "objectivesText")
    if type(words) == "table" then words = table.concat(words, " ") end

    local done, carried = Done(id), Carried(id)
    local ready = carried and C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)
    local need = data.Field("quests", id, "requiredLevel") or 0
    local steps, at = B.Chain(id)
    local mine
    for i, s in ipairs(steps) do if s.id == id then mine = i end end
    how.state = done and "done" or ready and "ready" or carried and "have" or "next"
    if not (done or carried) and ((at and mine and at < mine) or need > UnitLevel("player")) then how.state = "wait" end
    if done then how.now = "You have done this one. Good dog!"
    elseif ready then how.now, how.spot = "Hand it in: " .. (back[1] or "see your quest log"), backSpot
    elseif carried then how.now, how.spot = "Do the job below, then take it back", needSpot or backSpot
    elseif at and mine and at < mine then how.now = "First finish step " .. at .. ": " .. steps[at].name
    elseif need > UnitLevel("player") then how.now = "Come back at level " .. need
    else how.now, how.spot = "Go and pick it up: " .. (from[1] or "giver not known"), fromSpot end
    if #steps > 1 and mine then how.step = "Step " .. mine .. " of " .. #steps end

    if carried and C_QuestLog and C_QuestLog.GetQuestObjectives then
        local lines, bars = {}, {}
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
            if o.text and o.text ~= "" then
                lines[#lines + 1] = (o.finished and "Done:  " or "") .. o.text
                local want = tonumber(o.numRequired) or 1
                local have = o.finished and want or tonumber(o.numFulfilled) or 0
                bars[#bars + 1] = { text = (o.text:gsub("^%d+/%d+%s*", "")), have = have, need = math.max(1, want), done = o.finished }
            end
        end
        Part("How far you are", lines, "Interface\\Icons\\INV_Misc_Note_01", { bars = bars })
    end
    Part("What to do", words and words ~= "" and { words } or nil, "Interface\\Icons\\INV_Scroll_03")
    Part("What you need, and where", needs, "Interface\\Icons\\INV_Misc_Bag_08", { rows = needRows })
    Part("Pick it up from", from, "Interface\\GossipFrame\\AvailableQuestIcon")
    Part("Hand it in to", back, "Interface\\GossipFrame\\ActiveQuestIcon")
    return how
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
        local steps, at = B.Chain(id)
        if #steps > 1 then
            q.chain = #steps
            q.note = (at and ("Step " .. at .. " of " .. #steps .. ". ") or ("All " .. #steps .. " steps done. ")) .. q.note
        end
        q.others = B.OthersDone(id)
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

-- the little chain (the game's own Steel Weapon Chain icon, by its file number): this quest is one step of several
local LINK = " |T463560:14:14:0:0:64:64:5:59:5:59|t"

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
    ["Blackrock Spire"] = SCREEN .. "BlackrockSpire", ["Stratholme"] = { SCREEN .. "Stratholme", SCREEN .. "Strathome" }, ["Scholomance"] = SCREEN .. "Scholomance",
    ["Dire Maul"] = SCREEN .. "DireMaul", ["Molten Core"] = SCREEN .. "MoltenCore", ["Blackwing Lair"] = SCREEN .. "BlackWingLair",
    ["Naxxramas"] = SCREEN .. "Naxxramas", ["Zul'Gurub"] = SCREEN .. "ZulGurub",
    ["Ruins of Ahn'Qiraj"] = SCREEN .. "AhnQiraj20man", ["Temple of Ahn'Qiraj"] = SCREEN .. "AhnQiraj40man",
    -- the rest by the client's own file number (its loading screen table)
    ["Excavation Site: Wetlands"] = 7963777, ["City of Dalaran"] = 7963775, ["The Hall of Thanes"] = 7963781,
    ["Ruins of Lordaeron"] = 7963782, ["The Drowned City"] = 7963741, ["Krol'dok Stronghold"] = 7963780,
    ["Alcaz Prison"] = 7963734, ["Blackmaw Hold"] = 7963784, ["The Shaper's Terrace"] = 7963783,
    ["Hyjal Summit"] = 131847, ["Onyxia's Lair"] = 131863,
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
local function Has(path) return type(path) ~= "string" or not GetFileIDFromPath or GetFileIDFromPath(path) end

function B.PrepArt(name)
    -- the game calls the Stockade by another name on the way in
    name = tostring(name):gsub("^Stormwind Stockades?$", "The Stockade")
    local art = ART[name]
    if type(art) == "table" then
        local found
        for _, path in ipairs(art) do if not found and Has(path) then found = path end end
        art = found
    elseif art and not Has(art) then art = nil end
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
    f:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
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

local ShowPage

local LOOK = {
    done = { "Interface\\RaidFrame\\ReadyCheck-Ready", { 0.31, 0.82, 0.77 } },
    ready = { "Interface\\GossipFrame\\ActiveQuestIcon", { 1, 0.82, 0.35 } },
    have = { "Interface\\GossipFrame\\ActiveQuestIcon", { 0.49, 0.89, 0.55 } },
    next = { "Interface\\GossipFrame\\AvailableQuestIcon", { 1, 0.82, 0.35 } },
    wait = { "Interface\\PetBattles\\PetBattle-LockIcon", { 0.55, 0.6, 0.65 } },
}

local function Step(i)
    local c = ui.steps[i]
    if c then return c end
    c = Panel(ui.body, 0.07, 0.10, 0.15, 0.95)
    c.stripe = c:CreateTexture(nil, "ARTWORK"); c.stripe:SetPoint("TOPLEFT", 3, -3); c.stripe:SetPoint("BOTTOMLEFT", 3, 3); c.stripe:SetWidth(3)
    c.num = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); c.num:SetPoint("TOPLEFT", 12, -8)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(18, 18); c.icon:SetPoint("TOPLEFT", 36, -6)
    c.name = Text(c, "GameFontNormal", 60, 8, RIGHT - 190)
    c.status = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.status:SetPoint("TOPRIGHT", -8, -9)
    c.where = Text(c, "GameFontHighlightSmall", 60, 26, RIGHT - 70)
    if c.where.SetWordWrap then c.where:SetWordWrap(true) end
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText("Click for what to do.", BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]); GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c:SetScript("OnMouseUp", function(self)
        if not self.id then return end
        GameTooltip:Hide()
        ui.detail = self.id
        ShowPage()
        if ui.scroll.SetVerticalScroll then ui.scroll:SetVerticalScroll(0) end
    end)
    ui.steps[i] = c
    return c
end

local function Head(i)
    local h = ui.heads[i]
    if not h then h = Text(ui.body, "GameFontNormalLarge", 2, 0, RIGHT); ui.heads[i] = h end
    return h
end

-- one chain opened up: a card for each step, in order
local function ShowChain()
    local data = Data()
    local steps, at = B.Chain(ui.open)
    for _, c in ipairs(ui.cards) do c:Hide() end
    for _, h in ipairs(ui.heads) do h:Hide() end
    ui.back:Show()
    local h = Head(1)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 108, -6)
    h:SetText((at and ("You are on step " .. at .. " of " .. #steps) or ("All " .. #steps .. " steps done")))
    h:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]); h:Show()
    local y = 34
    for n, s in ipairs(steps) do
        local c = Step(n)
        local look = LOOK[s.state]
        c.id = s.id
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y)
        c.num:SetText(n); c.icon:SetTexture(look[1])
        c.stripe:SetColorTexture(look[2][1], look[2][2], look[2][3], 0.95)
        c.name:SetText(s.name .. (s.goal and "  |cffffd35a*|r" or ""))
        c.status:SetText(s.status); c.status:SetTextColor(look[2][1], look[2][2], look[2][3])
        c.where:SetText(s.where .. (s.others and ("\nAlso done by " .. s.others) or ""))
        local tall = c.where.GetStringHeight and c.where:GetStringHeight()
        tall = 36 + math.max(14, type(tall) == "number" and tall or 14)
        c:SetSize(RIGHT, tall)
        if n == at then c:SetBackdropColor(0.09, 0.20, 0.22, 1); c:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
        else c:SetBackdropColor(0.07, 0.10, 0.15, 0.95); c:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.25) end
        c:Show()
        y = y + tall + 4
    end
    for i = #steps + 1, #ui.steps do ui.steps[i]:Hide() end
    ui.body:SetHeight(math.max(10, y))
end

-- the what-to-do page: a header with the quest's badge, then a card for each part with its own picture
local GOLD = { 1, 0.82, 0.35 }
local STATE = { done = "Completed", ready = "Ready to hand in", have = "In your log", next = "Not picked up yet", wait = "Not open to you yet" }

-- a picture cut round, on a ring of the given colour
local function Badge(parent, size)
    local b = { ring = parent:CreateTexture(nil, "ARTWORK", nil, 1), face = parent:CreateTexture(nil, "ARTWORK", nil, 2) }
    b.ring:SetSize(size + 4, size + 4); b.ring:SetPoint("CENTER", b.face, "CENTER")
    b.face:SetSize(size, size)
    for _, tex in ipairs({ b.ring, b.face }) do
        local m = parent.CreateMaskTexture and parent:CreateMaskTexture()
        if m then
            m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(tex); tex:AddMaskTexture(m)
        end
    end
    function b.Set(icon, colour)
        b.face:SetTexture(icon)
        local square = type(icon) ~= "string" or icon:find("\\Icons\\") ~= nil
        if square then b.face:SetTexCoord(0.07, 0.93, 0.07, 0.93) else b.face:SetTexCoord(0, 1, 0, 1) end
        b.ring:SetColorTexture(colour[1], colour[2], colour[3], 0.9)
    end
    return b
end

-- spots in the accent colour, so the eye finds them
local function Spots(s) return (s:gsub("%((%d+, %d+)%)", "|cff" .. BoxerUIAccent.hex .. "(%1)|r")) end

local function Hero()
    if ui.hero then return ui.hero end
    local c = Panel(ui.body, 0.09, 0.12, 0.17, 1)
    c:SetSize(RIGHT, 62)
    c.glow = c:CreateTexture(nil, "BORDER"); c.glow:SetPoint("TOPLEFT", 3, -3); c.glow:SetPoint("BOTTOMRIGHT", -3, 3)
    c.badge = Badge(c, 38); c.badge.face:SetPoint("LEFT", 14, 0)
    c.name = Text(c, "GameFontNormalLarge", 66, 12, RIGHT - 140)
    c.sub = Text(c, "GameFontHighlightSmall", 66, 36, RIGHT - 80)
    c.pips = {}
    ui.hero = c
    return c
end

local function Box(i)
    local c = ui.how[i]
    if c then return c end
    c = Panel(ui.body, 0.07, 0.10, 0.15, 0.95)
    c.stripe = c:CreateTexture(nil, "ARTWORK"); c.stripe:SetPoint("TOPLEFT", 3, -3); c.stripe:SetPoint("BOTTOMLEFT", 3, 3); c.stripe:SetWidth(3)
    c.shine = c:CreateTexture(nil, "BORDER"); c.shine:SetPoint("TOPLEFT", 3, -3); c.shine:SetPoint("TOPRIGHT", -3, -3); c.shine:SetHeight(24)
    c.badge = Badge(c, 20); c.badge.face:SetPoint("TOPLEFT", 14, -6)
    c.head = Text(c, "GameFontNormal", 44, 10, RIGHT - 56)
    c.body = Text(c, "GameFontHighlight", 44, 32, RIGHT - 56)
    if c.body.SetWordWrap then c.body:SetWordWrap(true) end
    c.bars, c.rows = {}, {}
    -- the one thing to do next breathes, so it is the first thing seen
    local beat = c.shine.CreateAnimationGroup and c.shine:CreateAnimationGroup()
    if beat then
        local a = beat:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.3); a:SetDuration(1.1); a:SetSmoothing("IN_OUT")
        beat:SetLooping("BOUNCE")
        c.beat = beat
    end
    ui.how[i] = c
    return c
end

-- a bar for each objective; returns how far down they reach
local function Bars(c, list, y)
    for i, o in ipairs(list or {}) do
        local b = c.bars[i]
        if not b then
            b = { label = Text(c, "GameFontHighlightSmall", 44, 0, RIGHT - 120), count = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
                track = c:CreateTexture(nil, "BORDER"), fill = c:CreateTexture(nil, "ARTWORK") }
            c.bars[i] = b
        end
        local colour = o.done and { 0.49, 0.89, 0.55 } or GOLD
        b.label:ClearAllPoints(); b.label:SetPoint("TOPLEFT", 44, -y); b.label:SetText(o.text); b.label:Show()
        b.count:ClearAllPoints(); b.count:SetPoint("TOPRIGHT", -14, -y); b.count:SetText(o.have .. " / " .. o.need)
        b.count:SetTextColor(colour[1], colour[2], colour[3]); b.count:Show()
        b.track:ClearAllPoints(); b.track:SetPoint("TOPLEFT", 44, -y - 15); b.track:SetSize(RIGHT - 58, 6)
        b.track:SetColorTexture(0, 0, 0, 0.65); b.track:Show()
        b.fill:ClearAllPoints(); b.fill:SetPoint("TOPLEFT", 44, -y - 15); b.fill:SetSize(math.max(3, (RIGHT - 58) * math.min(1, o.have / o.need)), 6)
        b.fill:SetColorTexture(colour[1], colour[2], colour[3], o.have > 0 and 1 or 0.35); b.fill:Show()
        y = y + 28
    end
    for i = #(list or {}) + 1, #c.bars do for _, part in pairs(c.bars[i]) do part:Hide() end end
    return y
end

-- a row for each thing needed: its picture, its name, where it comes from
local function Rows(c, list, y)
    for i, o in ipairs(list or {}) do
        local row = c.rows[i]
        if not row then
            row = { icon = c:CreateTexture(nil, "ARTWORK"), title = Text(c, "GameFontNormal", 76, 0, RIGHT - 90), sub = Text(c, "GameFontHighlightSmall", 76, 0, RIGHT - 90) }
            row.icon:SetSize(24, 24)
            if row.sub.SetWordWrap then row.sub:SetWordWrap(true) end
            c.rows[i] = row
        end
        row.icon:ClearAllPoints(); row.icon:SetPoint("TOPLEFT", 44, -y); row.icon:SetTexture(o.icon); row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93); row.icon:Show()
        row.title:ClearAllPoints(); row.title:SetPoint("TOPLEFT", 76, -y); row.title:SetText(o.title); row.title:Show()
        row.sub:ClearAllPoints(); row.sub:SetPoint("TOPLEFT", 76, -y - 15); row.sub:SetText(Spots(table.concat(o.lines, "\n"))); row.sub:Show()
        local tall = row.sub.GetStringHeight and row.sub:GetStringHeight()
        tall = type(tall) == "number" and tall or 12 * #o.lines
        y = y + math.max(30, 19 + tall) + 4
    end
    for i = #(list or {}) + 1, #c.rows do for _, part in pairs(c.rows[i]) do part:Hide() end end
    return y
end

local function ShowHow()
    local how = B.PrepHow(ui.detail)
    for _, c in ipairs(ui.cards) do c:Hide() end
    for _, h in ipairs(ui.heads) do h:Hide() end
    for _, c in ipairs(ui.steps) do c:Hide() end
    ui.back:Show()
    ui.spot = how.spot
    ui.mark:SetShown(how.spot ~= nil and B.MapWaypoint ~= nil)
    ui.mark:SetText("Mark it on the map")

    local look = LOOK[how.state]
    local hero = Hero()
    hero:ClearAllPoints(); hero:SetPoint("TOPLEFT", 0, -32)
    hero:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.85)
    hero.glow:SetColorTexture(look[2][1], look[2][2], look[2][3], 0.12)
    hero.badge.Set(look[1], look[2])
    hero.badge.face:SetTexture(look[1])
    hero.name:SetText(how.name); hero.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    local about = { string.format("|cff%02x%02x%02x%s|r", math.floor(look[2][1] * 255), math.floor(look[2][2] * 255), math.floor(look[2][3] * 255), STATE[how.state]) }
    if how.level > 0 then about[#about + 1] = "level " .. how.level end
    if how.step then about[#about + 1] = how.step end
    if how.others then about[#about + 1] = "also done by " .. how.others end
    hero.sub:SetText(table.concat(about, "   -   "))
    hero:Show()

    local parts = { { title = "Do this next", lines = { how.now }, lit = true, icon = look[1] } }
    for _, p in ipairs(how.parts) do parts[#parts + 1] = p end
    local y = 32 + 62 + 6
    for i, p in ipairs(parts) do
        local c = Box(i)
        local colour = p.lit and GOLD or BoxerUIAccent
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y)
        c.badge.Set(p.icon, colour)
        c.stripe:SetColorTexture(colour[1], colour[2], colour[3], 0.95)
        c.shine:SetColorTexture(colour[1], colour[2], colour[3], p.lit and 0.22 or 0.07)
        c.head:SetText(p.title); c.head:SetTextColor(colour[1], colour[2], colour[3])
        local drawn = (p.bars and #p.bars > 0) or (p.rows and #p.rows > 0)
        c.body:SetText(drawn and "" or Spots(table.concat(p.lines, "\n")))
        local tall
        if drawn then
            tall = Rows(c, p.rows, 34)
            tall = Bars(c, p.bars, tall) + 4
        else
            Rows(c, nil, 0); Bars(c, nil, 0)
            tall = c.body.GetStringHeight and c.body:GetStringHeight()
            tall = 42 + math.max(14, type(tall) == "number" and tall or 14 * #p.lines)
        end
        c:SetSize(RIGHT, tall)
        if p.lit then c:SetBackdropColor(0.13, 0.15, 0.14, 1) else c:SetBackdropColor(0.07, 0.10, 0.15, 0.95) end
        c:SetBackdropBorderColor(colour[1], colour[2], colour[3], p.lit and 1 or 0.35)
        if c.beat then if p.lit then c.beat:Play() else c.beat:Stop() end end
        c:Show()
        y = y + tall + 6
    end
    for i = #parts + 1, #ui.how do ui.how[i]:Hide() end
    ui.body:SetHeight(math.max(10, y))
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
        GameTooltip:AddLine(self.q.note, 0.85, 0.9, 1, true)
        if self.q.others then GameTooltip:AddLine("Also done by " .. self.q.others, 1, 1, 1, true) end
        GameTooltip:AddLine(self.q.chain and "Click for every step of the chain." or "Click for what to do.", BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c:SetScript("OnMouseUp", function(self)
        if not self.q then return end
        GameTooltip:Hide()
        if self.q.chain then ui.open = self.q.id else ui.detail = self.q.id end
        ShowPage()
        if ui.scroll.SetVerticalScroll then ui.scroll:SetVerticalScroll(0) end
    end)
    ui.cards[i] = c
    return c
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
    if ui.openFor ~= chosen then ui.open, ui.detail, ui.openFor = nil, nil, chosen end
    local list = B.PrepList(chosen)
    local n = Counts(list)
    Paint(ui.art, chosen.name)
    ui.title:SetText(chosen.name)
    ui.sum:SetText(string.format("%d of %d completed   %d in your log   %d to fetch", n.done, #list, n.have, n.todo))
    local part = #list > 0 and n.done / #list or 0
    local ready = #list > 0 and (n.done + n.have) / #list or 0
    ui.fill:SetWidth(math.max(0.01, (RIGHT - 2) * part)); ui.fill:SetShown(part > 0)
    ui.log:SetWidth(math.max(0.01, (RIGHT - 2) * ready)); ui.log:SetShown(ready > 0)
    if ui.detail then return ShowHow() end
    ui.mark:Hide()
    if ui.hero then ui.hero:Hide() end
    for _, c in ipairs(ui.how) do c:Hide() end
    if ui.open then return ShowChain() end
    ui.back:Hide()
    for _, c in ipairs(ui.steps) do c:Hide() end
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
                    c:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], q.chain and 0.55 or 0.25)
                    c.icon:SetTexture(g[3])
                    c.stripe:SetColorTexture(g[4][1], g[4][2], g[4][3], 0.9)
                    c.name:SetText(q.name .. (q.chain and LINK or "")); c.note:SetText(q.note)
                    c.level:SetText((q.others and ("|cff9fb0bddone by|r " .. q.others .. "   ") or "") .. (q.level > 0 and ("level " .. q.level) or ""))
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

-- the quick look at a dungeon from the list: what is done and what is not, by name
local TIP_MOST = 8      -- names to a group, so a long dungeon still fits on the screen
local function Quick(row, e)
    if not GameTooltip then return end
    local list = B.PrepList(e)
    local n = Counts(list)
    GameTooltip:SetOwner(row, "ANCHOR_LEFT")
    GameTooltip:SetText(e.name, 1, 0.82, 0.3)
    GameTooltip:AddLine(string.format("%d of %d done", n.done, #list), 1, 1, 1)
    for _, g in ipairs(GROUPS) do
        if n[g[1]] > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(g[2] .. "  (" .. n[g[1]] .. ")", g[4][1], g[4][2], g[4][3])
            local shown = 0
            for _, one in ipairs(list) do
                if one.state == g[1] then
                    shown = shown + 1
                    if shown <= TIP_MOST then GameTooltip:AddLine("  " .. one.name .. (one.chain and LINK or ""), 0.85, 0.9, 1) end
                end
            end
            if shown > TIP_MOST then GameTooltip:AddLine("  and " .. (shown - TIP_MOST) .. " more", 0.6, 0.68, 0.74) end
        end
    end
    GameTooltip:Show()
end

local function Build(f)
    ui = { rows = {}, cards = {}, heads = {}, steps = {}, how = {} }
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
        row:SetScript("OnEnter", function(self) Quick(self, e) end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row:SetScript("OnMouseUp", function()
            chosen = e
            ui.open, ui.detail = nil, nil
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
    ui.back = CreateFrame("Button", nil, ui.body, "UIPanelButtonTemplate")
    ui.back:SetSize(96, 24); ui.back:SetPoint("TOPLEFT", 2, -2); ui.back:SetText("<  Back")
    -- back goes one level: from a quest to its chain (when it came from there), from a chain to the list
    ui.back:SetScript("OnClick", function()
        if ui.detail then ui.detail = nil else ui.open = nil end
        ShowPage()
    end)
    ui.back:Hide()
    if B.GlassButton then B.GlassButton(ui.back) end
    ui.mark = CreateFrame("Button", nil, ui.body, "UIPanelButtonTemplate")
    ui.mark:SetSize(170, 24); ui.mark:SetPoint("TOPLEFT", 104, -2); ui.mark:SetText("Mark it on the map")
    ui.mark:SetScript("OnClick", function(self)
        local s = ui.spot
        if s and B.MapWaypoint then B.MapWaypoint(s.map, s.x, s.y, s.name); self:SetText("Marked!") end
    end)
    ui.mark:Hide()
    if B.GlassButton then B.GlassButton(ui.mark) end
    if #list == 0 then ui.title:SetText("No quest data"); ui.sum:SetText("Tick Compass & quests on the Add-ons page.") end
end

ShowPage = Show

do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("QUEST_TURNED_IN")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:SetScript("OnEvent", function(_, event, id)
        if event == "QUEST_TURNED_IN" then B.RememberDone(id)
        elseif event == "PLAYER_LOGOUT" then B.RememberDone()
        -- the game is not ready to say the moment you arrive
        elseif C_Timer then C_Timer.After(8, function() B.RememberDone() end) end
    end)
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
