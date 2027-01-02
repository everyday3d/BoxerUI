-- The journal's keepsakes: paw print stamps on big days, a pressed flower, scale and feather for the first herb, fish
-- and feather, a rosette for the week's best friend and a postage stamp for each zone seen. Pictures are painted by
-- tools\make_keepsake_art.py. This only records and works things out; JournalBook.lua draws them.
local ADDON, ns = ...
local B = ns.B

local function Readable(v) if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end end
local function Stamp(t) return date and date("%Y-%m-%d", t) or "today" end
local function Now() return time and time() or 0 end

function B.KeepsOn() return B.DB().journalKeeps ~= false end
function B.SetKeeps(on) B.DB().journalKeeps = on and true or false; if B.JournalDraw then B.JournalDraw() end end

--------------------------------------------------------------------------------
-- Paw stamps: up to three kinds of big thing on a day
--------------------------------------------------------------------------------
local PAWS = { { { "level" }, "LEVEL UP", { 0.42, 0.24, 0.1 } }, { { "epic", "blue" }, "TREASURE", { 0.38, 0.15, 0.48 } },
               { { "dungeon", "recap" }, "DUNGEON", { 0.15, 0.35, 0.43 } }, { { "rare" }, "RARE", { 0.5, 0.15, 0.1 } } }

function B.JournalPaws(d)
    local out, had = {}, {}
    if not B.KeepsOn() then return out end
    for _, e in ipairs(d.events) do had[e.k] = e end
    for _, paw in ipairs(PAWS) do
        for _, kind in ipairs(paw[1]) do
            if had[kind] then
                out[#out + 1] = { label = kind == "level" and ("LEVEL " .. tostring(had[kind].a)) or paw[2], colour = paw[3] }
                break
            end
        end
        if #out == 3 then break end
    end
    return out
end

--------------------------------------------------------------------------------
-- Pressed in the pages
--------------------------------------------------------------------------------
B.KEEPSAKES = { { key = "herb", art = "flower", label = "first herb" }, { key = "fish", art = "scale", label = "first fish" },
                { key = "feather", art = "feather", label = "first feather" } }

-- the common low herbs by name, for a client that files them under plain trade goods
local HERBS = { Peacebloom = true, Silverleaf = true, Earthroot = true, Mageroyal = true, Briarthorn = true, Swiftthistle = true,
                Stranglekelp = true, Bruiseweed = true, ["Wild Steelbloom"] = true, ["Grave Moss"] = true, Kingsblood = true, Liferoot = true }
local fishedAt

local function Keep(key, name)
    local book = B.JournalBook()
    book.keeps = book.keeps or {}
    if book.keeps[key] then return end
    book.keeps[key] = { name = name, day = Stamp() }
    B.Print("pressed into your journal: " .. name)
    if B.JournalDraw then B.JournalDraw() end
end

function B.JournalFishing() fishedAt = Now() end

function B.JournalKeepLoot(link, quality)
    if not (B.JournalOn() and B.KeepsOn()) then return end
    local name = link:match("|h%[(.-)%]|h")
    if not name then return end
    local class, sub
    local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if info then local _; _, _, _, _, _, class, sub = info(link) end
    if HERBS[name] or (class == 7 and sub == 9) then Keep("herb", name) end
    if name:find("Feather") then Keep("feather", name) end
    if fishedAt and Now() - fishedAt <= 10 and (quality or 0) >= 1 then Keep("fish", name) end
end

--------------------------------------------------------------------------------
-- Best friend of the week
--------------------------------------------------------------------------------
-- something was done with them today
function B.JournalTouch(p)
    p.recent = p.recent or {}
    local today = Stamp()
    p.recent[today] = (p.recent[today] or 0) + 1
    local cut = Stamp(Now() - 14 * 86400)
    for day in pairs(p.recent) do if day < cut then p.recent[day] = nil end end
end

-- the most days together in the last seven, the most things done breaking a tie; never a foe
function B.JournalBestFriend()
    local cut = Stamp(Now() - 6 * 86400)
    local best, bestDays, bestThings
    for name, p in pairs(B.JournalBook().people) do
        local days, things = 0, 0
        for day, n in pairs(p.recent or {}) do if day >= cut then days, things = days + 1, things + n end end
        if days > 0 and p.mark ~= "foe" and (not best or days > bestDays or (days == bestDays and (things > bestThings or (things == bestThings and name < best)))) then
            best, bestDays, bestThings = name, days, things
        end
    end
    return best, bestDays
end

--------------------------------------------------------------------------------
-- The passport
--------------------------------------------------------------------------------
-- the order of the pictures on the stamp sheet; any other zone gets the last, plain one
local ZONES = { "Elwynn Forest", "Dun Morogh", "Teldrassil", "Durotar", "Mulgore", "Tirisfal Glades", "Westfall", "Loch Modan",
                "Darkshore", "The Barrens", "Silverpine Forest", "Redridge Mountains", "Duskwood", "Wetlands", "Ashenvale",
                "Stonetalon Mountains", "Hillsbrad Foothills", "Stranglethorn Vale", "Tanaris" }
local PICTURE = {}
for i, name in ipairs(ZONES) do PICTURE[name] = i end

-- the stamp's place on the 1024 sheet: left, right, top, bottom
function B.JournalStampAt(zone)
    local i = (zone and PICTURE[zone] or #ZONES + 1) - 1
    local x, y = (i % 4) * 256, math.floor(i / 4) * 204
    return x / 1024, (x + 256) / 1024, y / 1024, (y + 204) / 1024
end

-- The game's own map of a zone, for its stamp. The painting fills in as the zone gets explored.
local ids
local function MapNamed(zone)
    if not (C_Map and C_Map.GetMapChildrenInfo and C_Map.GetMapInfo and C_Map.GetBestMapForUnit) then return end
    if not ids then
        local root = C_Map.GetBestMapForUnit("player")
        local info = root and C_Map.GetMapInfo(root)
        while info and (info.parentMapID or 0) > 0 do
            root = info.parentMapID
            info = C_Map.GetMapInfo(root)
        end
        local all = root and C_Map.GetMapChildrenInfo(root, nil, true)
        if not all or #all == 0 then return end
        ids = {}
        for _, m in ipairs(all) do
            -- a zone wins over a cave or a floor of the same name
            if m.name and (m.mapType == 3 or not ids[m.name]) then ids[m.name] = m.mapID end
        end
    end
    return ids[zone]
end

-- the pieces of the picture, cut to fill a w by h window: each with its file, place, size and texture corner
function B.JournalZoneArt(zone, w, h)
    local map = B.MapPieces and MapNamed(zone)
    local pieces = map and B.MapPieces(map)
    if not pieces or #pieces == 0 then return end
    local scale = math.max(w / pieces.w, h / pieces.h)
    local left, top = (pieces.w - w / scale) / 2, (pieces.h - h / scale) / 2
    local right, bottom = left + w / scale, top + h / scale
    local out = {}
    for _, p in ipairs(pieces) do
        local x1, y1 = math.max(p.x, left), math.max(p.y, top)
        local x2, y2 = math.min(p.x + p.w, right, pieces.w), math.min(p.y + p.h, bottom, pieces.h)
        if x2 > x1 and y2 > y1 then
            out[#out + 1] = { file = p.file, level = p.level, x = (x1 - left) * scale, y = (y1 - top) * scale,
                w = (x2 - x1) * scale, h = (y2 - y1) * scale,
                l = p.r * (x1 - p.x) / p.w, r = p.r * (x2 - p.x) / p.w, t = p.b * (y1 - p.y) / p.h, b = p.b * (y2 - p.y) / p.h }
        end
    end
    return out
end

function B.JournalStamps()
    local out = {}
    for zone in pairs(B.JournalBook().zones) do
        local name = Readable(zone)
        if name then out[#out + 1] = name end
    end
    table.sort(out)
    return out
end

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "LOOT_OPENED")
ev:SetScript("OnEvent", function() if IsFishingLoot and Readable(IsFishingLoot()) then B.JournalFishing() end end)
