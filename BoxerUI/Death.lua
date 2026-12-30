-- When I die: a tombstone with my name, where I fell and what did it, with the game's own Release and Recap buttons set
-- into it, and the spirit healers on the maps until I live again. The popup stays the game's: it is only moved onto the
-- stone and its pictures swapped for ours, and everything is handed back when it closes (popups are used again for
-- other questions). The buttons still do their own work. /boxer tombstone shows it without dying.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\death_"
local HEALER = 6491                        -- the graveyard's Spirit Healer
local SIZE = 420

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

function B.DeathArtOn() return B.DB().deathArt ~= false end

--------------------------------------------------------------------------------
-- Spirit healers
--------------------------------------------------------------------------------
local function Data(name)
    local own = ns.mods and ns.mods.TrueNorth and ns.mods.TrueNorth.data
    local m = own and own.Module and own.Module(name)
    if not m and _G.QuestieLoader then
        local ok, q = pcall(_G.QuestieLoader.ImportModule, _G.QuestieLoader, name)
        m = ok and q or nil
    end
    return m
end

local healers
-- every place one stands: { map, x, y } with x, y from 0 to 1
function B.SpiritHealers()
    if healers then return healers end
    local db, zones = Data("QuestieDB"), Data("ZoneDB")
    if not (db and db.QueryNPCSingle and zones) then return {} end
    local ok, spawns = pcall(db.QueryNPCSingle, HEALER, "spawns")
    local out = {}
    for area, list in pairs(ok and spawns or {}) do
        local map = zones:GetUiMapIdByAreaId(area)
        if map then
            for _, c in ipairs(list) do
                if c[1] and c[1] > 0 and c[2] and c[2] > 0 then out[#out + 1] = { map = map, x = c[1] / 100, y = c[2] / 100 } end
            end
        end
    end
    if out[1] then healers = out end
    return out
end

local function World(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if ok and pos then return continent, pos.x, pos.y end
end

-- where my body is (or I am), on the map I am in
local function Body()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not map then return end
    local get = C_DeathInfo and C_DeathInfo.GetCorpseMapPosition
    local pos = UnitIsGhost and UnitIsGhost("player") and get and get(map)
    pos = pos or (C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player"))
    if pos then return map, pos:GetXY() end
end

-- the healer nearest my body, and how many yards
function B.NearestHealer()
    local map, x, y = Body()
    if not map then return end
    local here, mx, my = World(map, x, y)
    if not here then return end
    local best, far
    for _, h in ipairs(B.SpiritHealers()) do
        local c, wx, wy = World(h.map, h.x, h.y)
        if c == here then
            local d = math.sqrt((wx - mx) ^ 2 + (wy - my) ^ 2)
            if not far or d < far then best, far = h, d end
        end
    end
    return best, far
end

local function Dead() return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") or false end

--------------------------------------------------------------------------------
-- What the stone says
--------------------------------------------------------------------------------
local fellAt                  -- the sub-zone, noted as I fall

function B.Epitaph()
    local e = { name = Readable(UnitName and UnitName("player")) or "A good dog" }
    local d = B.Deaths and B.Deaths()[1]
    if d and d.who and d.who ~= e.name then d = nil end
    local zone = (d and d.where) or Readable(GetRealZoneText and GetRealZoneText()) or ""
    local sub = fellAt or Readable(GetSubZoneText and GetSubZoneText())
    if sub and sub ~= "" and sub ~= zone then e.where = "Fell at " .. sub .. ", " .. zone
    else e.where = zone ~= "" and ("Fell in " .. zone) or "Fell somewhere far from home" end
    local hit = d and d.hits and d.hits[1]
    if hit and hit.by then
        e.by = "Slain by " .. hit.by
        e.blow = "Final blow: " .. (hit.spell or "a hit") .. (hit.amount and (", " .. hit.amount .. " damage") or "")
    elseif hit and hit.spell then
        e.by = "Done in by " .. hit.spell:lower()
        e.blow = hit.amount and (hit.amount .. " damage") or ""
    elseif d and d.fighting then
        e.by, e.blow = "Fell fighting " .. d.fighting, ""
    else
        e.by, e.blow = "Cause unknown", ""
    end
    return e
end

--------------------------------------------------------------------------------
-- The stone
--------------------------------------------------------------------------------
local stone
local preview                 -- until when the stone is only being shown off

local WIDE = 248                  -- the dark plaque painted into the stone
local STORY = "Fonts\\MORPHEUS.TTF"   -- the game's storybook lettering, as on the quest scroll
local function Line(f, font, y, size, r, g, b, face)
    local s = f:CreateFontString(nil, "OVERLAY", font)
    s:SetPoint("TOP", 0, y)
    s:SetWidth(WIDE); s:SetJustifyH("CENTER"); s:SetWordWrap(false)
    if size and s.SetFont and STANDARD_TEXT_FONT then s:SetFont(face or STANDARD_TEXT_FONT, size, "") end
    s:SetTextColor(r or 0.96, g or 0.95, b or 0.91)
    s:SetShadowColor(0, 0, 0, 1); s:SetShadowOffset(1, -1)
    s.size, s.face = size, face or STANDARD_TEXT_FONT
    return s
end

-- a long name or blow gets smaller letters, so it is not cut off at the edge of the plaque
local function Say(s, words)
    s:SetText(words)
    if not (s.size and s.SetFont and STANDARD_TEXT_FONT and s.GetUnboundedStringWidth) then return end
    s:SetFont(s.face, s.size, "")
    local need = s:GetUnboundedStringWidth()
    if type(need) == "number" and need > WIDE then s:SetFont(s.face, math.max(10, math.floor(s.size * WIDE / need)), "") end
end

local function Build()
    local f = CreateFrame("Frame", "BoxerUITombstone", UIParent)
    f:SetSize(SIZE, SIZE)
    f:SetPoint("CENTER", 0, 40)
    f:EnableMouse(false)
    f.art = f:CreateTexture(nil, "BACKGROUND"); f.art:SetTexture(MEDIA .. "stone"); f.art:SetAllPoints()
    f.lies = Line(f, "GameFontNormal", -50, 16, 0.75, 0.78, 0.84, STORY); f.lies:SetText("Here lies")
    f.name = Line(f, "GameFontNormalHuge", -68, 34, 1, 0.84, 0.35, STORY)
    f.where = Line(f, "GameFontNormal", -105, 15)
    f.by = Line(f, "GameFontNormalLarge", -127, 17, 1, 0.58, 0.48)
    f.blow = Line(f, "GameFontNormalSmall", -151, 14)
    f.healer = Line(f, "GameFontNormalSmall", -173, 14, 0.6, 0.92, 1)
    f.flames = {}
    for i, at in ipairs({ { 28, -266 }, { 394, -298 } }) do
        local fl = f:CreateTexture(nil, "OVERLAY"); fl:SetTexture(MEDIA .. "flame"); fl:SetBlendMode("ADD")
        fl:SetPoint("CENTER", f, "TOPLEFT", at[1], at[2])
        f.flames[i] = fl
    end
    f:Hide()
    return f
end

local function Fill(e)
    Say(stone.name, e.name); Say(stone.where, e.where); Say(stone.by, e.by); Say(stone.blow, e.blow)
    local _, far = B.NearestHealer()
    Say(stone.healer, far and ("Nearest spirit healer: %d yards"):format(math.floor(far + 0.5)) or "")
end

local function Flicker(now)
    for i, fl in ipairs(stone.flames) do
        local w = math.sin(now * 11 + i * 2) * 0.5 + math.sin(now * 17 + i) * 0.5
        fl:SetSize(46 + w * 3, 56 + w * 8)
        fl:SetAlpha(0.88 + w * 0.12)
    end
end

--------------------------------------------------------------------------------
-- The game's popup, set into the stone
--------------------------------------------------------------------------------
local dressed                 -- { popup, hidden = { {region, alpha} }, ours = { textures }, buttons = {} }

local function Popup()
    if not StaticPopup_Visible then return end
    local name, frame = StaticPopup_Visible("DEATH")
    return frame or (name and _G[name])
end

local function Buttons(popup)
    local out = {}
    local name = popup.GetName and popup:GetName()
    for i = 1, 4 do
        local b = popup["button" .. i] or (name and _G[name .. "Button" .. i])
        if not b and popup.GetButton then b = popup:GetButton(i) end
        if b then out[#out + 1] = b end
    end
    return out
end

local function Hush(d, region)
    if region and region.GetAlpha and region.SetAlpha then
        d.hidden[#d.hidden + 1] = { region, region:GetAlpha() }
        region:SetAlpha(0)
    end
end

local function HushPictures(d, frame)
    if not (frame and frame.GetRegions) then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" then Hush(d, r) end
    end
end

local function Recap(button)
    local text = button.GetText and Readable(button:GetText())
    return text and (text == _G.DEATH_RECAP or text:lower():find("recap", 1, true)) and true or false
end

local function Dress(popup)
    local d = { popup = popup, hidden = {}, ours = {}, buttons = {} }
    -- the popup's own box goes; its words and buttons stay
    Hush(d, popup.BG); Hush(d, popup.Border); Hush(d, popup.NineSlice)
    HushPictures(d, popup)
    for _, b in ipairs(Buttons(popup)) do
        local recap = Recap(b)
        HushPictures(d, b)
        local art = b:CreateTexture(nil, "BACKGROUND", nil, 1)
        art:SetTexture(MEDIA .. (recap and "recap" or "release"))
        art:SetTexCoord(0, 1, 96 / 256, 160 / 256)
        art:SetPoint("TOPLEFT", -6, 5); art:SetPoint("BOTTOMRIGHT", 6, -5)
        d.ours[#d.ours + 1] = art
        d.buttons[#d.buttons + 1] = { button = b, art = art }
        if recap then
            local scroll = b:CreateTexture(nil, "ARTWORK", nil, 2)
            scroll:SetTexture(MEDIA .. "scroll"); scroll:SetSize(30, 30); scroll:SetPoint("LEFT", -10, 0)
            d.ours[#d.ours + 1] = scroll
        end
    end
    return d
end

local function Undress()
    if not dressed then return end
    for _, h in ipairs(dressed.hidden) do h[1]:SetAlpha(h[2]) end
    for _, t in ipairs(dressed.ours) do t:Hide() end
    dressed = nil
end

function B.DeathPaint(now)
    local popup = B.DeathArtOn() and Popup() or nil
    if dressed and dressed.popup ~= popup then Undress() end
    if popup then preview = nil end
    if preview and now > preview then preview = nil end
    if not (popup or preview) then
        if stone and stone:IsShown() then stone:Hide() end
        return
    end
    stone = stone or Build()
    if not stone:IsShown() then stone:Show(); stone.read = 0 end
    if now >= (stone.read or 0) then stone.read = now + 0.5; Fill(B.Epitaph()) end
    Flicker(now)
    if popup then
        dressed = dressed or Dress(popup)
        stone:SetFrameStrata(popup:GetFrameStrata())
        stone:SetFrameLevel(math.max(0, (popup:GetFrameLevel() or 1) - 5))
        popup:ClearAllPoints()
        popup:SetPoint("CENTER", stone, "CENTER", 0, -77)
        for _, x in ipairs(dressed.buttons) do
            local b = x.button
            local off = b.IsEnabled and not b:IsEnabled()
            local lit = off and 0.45 or (b.IsMouseOver and b:IsMouseOver()) and 1 or 0.82
            x.art:SetVertexColor(lit, lit, lit)
        end
    else
        stone:SetFrameStrata("DIALOG")
    end
end

function B.DeathPreview()
    preview = (GetTime and GetTime() or 0) + 8
end

--------------------------------------------------------------------------------
-- The healers on the maps
--------------------------------------------------------------------------------
-- on the zone map in the panel: MapExtras hands over its own way of putting a mark down
function B.HealerMarks(info, at, mark)
    if not Dead() then return end
    local near = B.NearestHealer()
    for _, h in ipairs(B.SpiritHealers()) do
        if h.map == info.map then
            local x, y = at(info, h.x, h.y)
            local best = near and near.x == h.x and near.y == h.y and near.map == h.map
            mark(info, x, y, best and 30 or 20, MEDIA .. "healer", best and "Nearest spirit healer" or "Spirit healer", nil, true)
        end
    end
end

-- on the big map (M)
local layer
local function BigMap()
    local map = _G.WorldMapFrame
    local canvas = map and map.GetCanvas and map:GetCanvas()
    if not canvas then return end
    local holder = CreateFrame("Frame", nil, canvas)
    holder:SetAllPoints()
    holder:SetFrameLevel((canvas:GetFrameLevel() or 1) + 2000)
    holder.marks = {}
    return { map = map, canvas = canvas, holder = holder }
end

function B.HealerBigMap()
    if not layer then return end
    local used = 0
    if Dead() then
        local id = layer.map:GetMapID()
        local near = B.NearestHealer()
        local w, h = layer.canvas:GetWidth(), layer.canvas:GetHeight()
        local scale = layer.canvas:GetScale()
        scale = (scale and scale > 0) and scale or 1
        for _, p in ipairs(B.SpiritHealers()) do
            if p.map == id then
                used = used + 1
                local m = layer.holder.marks[used]
                if not m then
                    m = layer.holder:CreateTexture(nil, "OVERLAY")
                    m:SetTexture(MEDIA .. "healer")
                    layer.holder.marks[used] = m
                end
                local best = near and near.map == p.map and near.x == p.x and near.y == p.y
                local size = (best and 40 or 28) / scale
                m:SetSize(size, size)
                m:ClearAllPoints(); m:SetPoint("CENTER", layer.holder, "TOPLEFT", p.x * w, -p.y * h)
                m:Show()
            end
        end
    end
    for i = used + 1, #layer.holder.marks do layer.holder.marks[i]:Hide() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_DEAD")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_DEAD" then
        fellAt = Readable(GetSubZoneText and GetSubZoneText())
    else
        layer = BigMap()
        if layer then
            -- a child of the big map, so it only runs while the map is open
            local watch = CreateFrame("Frame", nil, layer.map)
            local since = 0
            watch:SetScript("OnUpdate", function(_, e)
                since = since + e
                if since < 0.2 then return end
                since = 0
                pcall(B.HealerBigMap)
            end)
        end
    end
end)
ev:SetScript("OnUpdate", function()
    if dressed or preview or (stone and stone:IsShown()) or (UnitIsDead and UnitIsDead("player")) then
        pcall(B.DeathPaint, GetTime())
    end
end)
