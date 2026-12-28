-- What the dungeon window knows about a boss: how often it has killed me (from the death log), and what it can drop that
-- would be an upgrade. The drops are read from the Dungeon Journal addon (Exehn) while it is running; none of its data
-- is kept or copied here. The scoring is BoxerUI\GearScore.lua.
local ADDON, ns = ...
local B = ns.B

local function Open(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function Plain(s) return (tostring(s):lower():gsub("^the ", "")) end

-- times this boss has killed this character, out of the deaths still in the log
function B.BossKills(name)
    local me = UnitName and Open(UnitName("player"))
    local want, n = Plain(name), 0
    for _, d in ipairs(B.Deaths and B.Deaths() or {}) do
        if not d.who or d.who == me then
            local hit = d.hits and d.hits[1]
            local killer = d.boss or (hit and hit.by) or (not hit and d.fighting)
            if killer and Plain(killer) == want then n = n + 1 end
        end
    end
    return n
end

--------------------------------------------------------------------------------
-- What the class can wear: the game's own numbers for the kind of item, so it works in any language
--------------------------------------------------------------------------------
local function Set(...) local t = {}; for _, v in ipairs({ ... }) do t[v] = true end return t end
local WEAPONS = {
    WARRIOR = Set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18), PALADIN = Set(0, 1, 4, 5, 6, 7, 8),
    HUNTER = Set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18), ROGUE = Set(0, 2, 3, 4, 7, 13, 15, 16, 18),
    PRIEST = Set(4, 10, 15, 19), SHAMAN = Set(0, 1, 4, 5, 10, 13, 15), MAGE = Set(7, 10, 15, 19),
    WARLOCK = Set(7, 10, 15, 19), DRUID = Set(4, 5, 6, 10, 13, 15),
}
function B.CanWear(class, level, kind, sub)
    if kind == 2 then return (WEAPONS[class] or {})[sub] and true or false end
    if kind ~= 4 then return false end
    if sub == 0 or sub == 1 then return true end
    if sub == 2 then return not (class == "MAGE" or class == "PRIEST" or class == "WARLOCK") end
    if sub == 3 then return class == "WARRIOR" or class == "PALADIN" or ((class == "HUNTER" or class == "SHAMAN") and level >= 40) end
    if sub == 4 then return (class == "WARRIOR" or class == "PALADIN") and level >= 40 end
    if sub == 6 then return class == "WARRIOR" or class == "PALADIN" or class == "SHAMAN" end
    if sub == 7 then return class == "PALADIN" end
    if sub == 8 then return class == "DRUID" end
    if sub == 9 then return class == "SHAMAN" end
    return false
end

--------------------------------------------------------------------------------
-- The journal's loot for a boss
--------------------------------------------------------------------------------
local byNpc, byName
local function Index()
    local J = _G.ForeverDungeonJournal_NS
    if byNpc or not (J and type(J.DB) == "table") then return byNpc ~= nil end
    byNpc, byName = {}, {}
    for _, dungeon in pairs(J.DB) do
        for _, boss in ipairs(type(dungeon) == "table" and type(dungeon.bosses) == "table" and dungeon.bosses or {}) do
            if type(boss) == "table" and type(boss.loot) == "table" then
                if boss.npcID then byNpc[boss.npcID] = boss end
                if boss.name then byName[Plain(boss.name)] = boss end
                for _, other in ipairs(boss.aliases or {}) do byName[Plain(other)] = boss end
            end
        end
    end
    return true
end

local function JournalBoss(boss)
    if not Index() then return nil end
    for _, id in ipairs(boss.ids or {}) do if byNpc[id] then return byNpc[id] end end
    return byNpc[boss.npc] or byName[Plain(boss.name)]
end

-- { { link = , gain = , level = }, ... }, best first
function B.BossUpgrades(boss)
    local theirs, G = JournalBoss(boss), B.Gear
    if not (theirs and G and G.GearGain and GetItemInfo and GetItemInfoInstant) then return {} end
    local class = select(2, UnitClass("player"))
    local level = UnitLevel("player") or 1
    local out = {}
    for _, item in ipairs(theirs.loot) do
        local id = type(item) == "table" and item[1]
        if type(id) == "number" then
            local _, _, _, loc, _, kind, sub = GetItemInfoInstant(id)
            local slots = loc and G.GearSlots[loc]
            if slots and B.CanWear(class, level, kind, sub) then
                local _, link, _, ilvl, minLevel = GetItemInfo(id)
                if not link then
                    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
                elseif (minLevel or 0) <= level + 3 then
                    local ok, gain, _, _, worn = pcall(G.GearGain, link, slots, loc, ilvl)
                    if ok and gain and gain >= 2 and gain >= (worn or 0) * 0.03 then
                        out[#out + 1] = { link = link, gain = gain, level = (minLevel or 0) > level and minLevel or nil }
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.gain > b.gain end)
    return out
end

--------------------------------------------------------------------------------------------------------------------------------------------------------
-- On the boss's tile: a red badge for the times it has killed me, a green one when it can drop something better
--------------------------------------------------------------------------------
local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local SKULL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local RED, GREEN = { 0.85, 0.22, 0.19 }, { 0.25, 0.75, 0.35 }

local function Badge(over, point, x, colour)
    local dot = over:CreateTexture(nil, "OVERLAY", nil, 1)
    dot:SetSize(15, 15); dot:SetPoint("CENTER", over, point, x, -1)
    dot:SetTexture(ROUND); dot:SetVertexColor(colour[1], colour[2], colour[3])
    return dot
end

function B.BossMark(t, boss, down, first)
    if not t.killDot then
        t.killDot = Badge(t.over, "TOPLEFT", 2, RED)
        t.kills = t.over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        t.kills:SetPoint("CENTER", t.killDot, "CENTER", 0, 0)
        t.upDot = Badge(t.over, "TOPRIGHT", -2, GREEN)
        t.arrow = t.over:CreateTexture(nil, "OVERLAY", nil, 2)
        t.arrow:SetSize(9, 9); t.arrow:SetPoint("CENTER", t.upDot, "CENTER", 0, 0)
        -- the game's little sort arrow, turned to point up
        t.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow"); t.arrow:SetTexCoord(0, 0.5625, 1, 0)
    end
    -- until my first death is logged, the first boss wears a sample badge
    t.sample = first and not (B.Deaths and B.Deaths()[1]) or nil
    local n = t.sample and 1 or B.BossKills(boss.name)
    local up = not down and B.BossUpgrades(boss)[1] ~= nil
    t.killDot:SetShown(n > 0); t.kills:SetText(n > 0 and tostring(n) or "")
    t.upDot:SetShown(up); t.arrow:SetShown(up)
    local edge = n > 0 and RED or (up and GREEN) or BoxerUIAccent
    if t.SetBackdropBorderColor then t:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.9) end
end

--------------------------------------------------------------------------------
-- Hovering a boss: a card of my own, like the ones in the Death log
--------------------------------------------------------------------------------
local card

local function BuildCard()
    card = B.Card(UIParent, 300, 80)
    card:SetFrameStrata("TOOLTIP"); card:SetClampedToScreen(true)
    card.rim = card:CreateTexture(nil, "ARTWORK")
    card.rim:SetSize(46, 46); card.rim:SetPoint("TOPLEFT", 12, -10)
    card.back = card:CreateTexture(nil, "ARTWORK", nil, 1)
    card.back:SetSize(42, 42); card.back:SetPoint("CENTER", card.rim, "CENTER", 0, 0); card.back:SetColorTexture(0.11, 0.14, 0.2, 1)
    card.skull = card:CreateTexture(nil, "ARTWORK", nil, 2)
    card.skull:SetSize(28, 28); card.skull:SetPoint("CENTER", card.rim, "CENTER", 0, 0); card.skull:SetTexture(SKULL)
    card.face = CreateFrame("PlayerModel", nil, card)
    card.face:SetSize(42, 42); card.face:SetPoint("CENTER", card.rim, "CENTER", 0, 0)
    card.name = B.Text(card, "GameFontNormalLarge", 68, 14, 222)
    card.state = B.Text(card, "GameFontHighlightSmall", 68, 36, 222)
    card.band = card:CreateTexture(nil, "ARTWORK")
    card.band:SetPoint("TOPLEFT", 12, -64); card.band:SetSize(276, 20); card.band:SetColorTexture(0.85, 0.22, 0.19, 0.18)
    card.killed = B.Text(card, "GameFontHighlightSmall", 18, 68, 264)
    card.head = B.Text(card, "GameFontNormalSmall", 12, 0, 270)
    card.rows = {}
end

local function Row(i)
    local r = card.rows[i]
    if r then return r end
    r = {}
    r.rim = card:CreateTexture(nil, "ARTWORK"); r.rim:SetSize(28, 28)
    r.icon = card:CreateTexture(nil, "OVERLAY"); r.icon:SetSize(26, 26); r.icon:SetPoint("CENTER", r.rim, "CENTER", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.name:SetPoint("TOPLEFT", r.rim, "TOPRIGHT", 8, -1)
    r.name:SetWidth(200); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.slot = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.slot:SetPoint("BOTTOMLEFT", r.rim, "BOTTOMRIGHT", 8, 1)
    r.gain = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.gain:SetPoint("RIGHT", card, "RIGHT", -12, 0); r.gain:SetPoint("TOP", r.rim, "TOP", 0, -8)
    card.rows[i] = r
    return r
end

-- the words and items on the card, apart from the drawing of it
function B.BossSays(boss, down, sample)
    local n = sample and 1 or B.BossKills(boss.name)
    local say = { name = boss.name, state = down and "Down" or "Still up", rows = {},
        killed = n > 0 and ((sample and "Sample: has killed you " or "Has killed you ") .. n .. (n == 1 and " time" or " times")) or nil }
    local ups = B.BossUpgrades(boss)
    for i = 1, math.min(4, #ups) do
        local u = ups[i]
        local name, _, quality, _, _, _, _, _, loc, icon = GetItemInfo(u.link)
        local slot = loc and _G[loc] or ""
        if u.level then slot = slot .. "   |cffffd35alevel " .. u.level .. "|r" end
        say.rows[i] = { name = name or u.link, quality = quality or 1, icon = icon, slot = slot, gain = string.format("+%.0f", u.gain) }
    end
    return say
end

function B.BossCard(tile, boss, down)
    if not card then BuildCard() end
    local say = B.BossSays(boss, down, tile.sample)
    local edge = say.killed and RED or (say.rows[1] and GREEN) or BoxerUIAccent
    card.stripe:SetColorTexture(edge[1], edge[2], edge[3], 0.95)
    card.rim:SetColorTexture(edge[1], edge[2], edge[3], 0.9)
    card.name:SetText(say.name); card.state:SetText(say.state)
    card.face:ClearModel()
    if boss.npc and boss.npc ~= 0 then pcall(card.face.SetCreature, card.face, boss.npc); pcall(card.face.SetPortraitZoom, card.face, 1) end
    card.band:SetShown(say.killed ~= nil); card.killed:SetText(say.killed or "")
    local y = say.killed and 90 or 64
    card.head:ClearAllPoints(); card.head:SetPoint("TOPLEFT", 12, -y)
    card.head:SetText(say.rows[1] and ("|cff" .. BoxerUIAccent.hex .. "Upgrades it can drop|r") or "")
    if say.rows[1] then y = y + 16 end
    for i, item in ipairs(say.rows) do
        local r = Row(i)
        r.rim:ClearAllPoints(); r.rim:SetPoint("TOPLEFT", 12, -y)
        local R, G, Bl = 1, 1, 1
        if GetItemQualityColor then R, G, Bl = GetItemQualityColor(item.quality) end
        r.rim:SetColorTexture(R, G, Bl, 0.9); r.icon:SetTexture(item.icon)
        r.name:SetText(item.name); r.name:SetTextColor(R, G, Bl)
        r.slot:SetText(item.slot); r.gain:SetText("|cff5cf075" .. item.gain .. "|r")
        r.rim:Show(); r.icon:Show(); r.name:Show(); r.slot:Show(); r.gain:Show()
        y = y + 34
    end
    for i = #say.rows + 1, #card.rows do
        local r = card.rows[i]
        r.rim:Hide(); r.icon:Hide(); r.name:Hide(); r.slot:Hide(); r.gain:Hide()
    end
    card:SetHeight(y + 8)
    -- beside the window, on the side of the screen that has room
    local window = tile:GetParent() or tile
    local mid = window:GetCenter()
    card:ClearAllPoints()
    if mid and mid > UIParent:GetWidth() / 2 then card:SetPoint("TOPRIGHT", window, "TOPLEFT", -6, 0)
    else card:SetPoint("TOPLEFT", window, "TOPRIGHT", 6, 0) end
    card:Show()
end

function B.BossCardHide()
    if card then card:Hide() end
end

-- targeting a boss that can drop something better: one line in chat, once a run
function B.BossTargeted()
    local run = B.RunCurrent and B.RunCurrent()
    if not (run and B.DungeonWindowOn and B.DungeonWindowOn()) then return end
    local name = UnitName and Open(UnitName("target"))
    if not name or (UnitIsDead and Open(UnitIsDead("target"))) then return end
    for _, boss in ipairs(B.BossesFor(run.name)) do
        if Plain(boss.name) == Plain(name) then
            run.told = run.told or {}
            if run.told[boss.name] or B.BossDown(run, boss) then return end
            local ups = B.BossUpgrades(boss)
            if not ups[1] then return end          -- item data may still be loading: ask again next time
            run.told[boss.name] = true
            local links = {}
            for i = 1, math.min(3, #ups) do links[i] = ups[i].link end
            B.Print(boss.name .. " can drop an upgrade for you: " .. table.concat(links, " "))
            return
        end
    end
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function() B.BossTargeted() end)
pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
