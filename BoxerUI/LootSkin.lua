-- The loot window's dressing: stitched leather across the top, each thing on its own row edged in its quality colour,
-- a streak of light over rares, a gold ! on quest things and a green arrow on an upgrade. Only pictures are added:
-- nothing is written onto the game's frames, and its own buttons do the looting.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\loot_"
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

local COLOUR = {
    money = { 0.95, 0.76, 0.3 }, quest = { 1, 0.82, 0.25 },
    [0] = { 0.45, 0.49, 0.56 }, [1] = { 0.62, 0.68, 0.78 }, [2] = { 0.2, 0.8, 0.33 },
    [3] = { 0.29, 0.6, 1 }, [4] = { 0.68, 0.38, 0.95 }, [5] = { 1, 0.55, 0.1 },
}

function B.LootArtOn() return B.DB().lootArt ~= false end

-- what is in a slot: which colours it wears, and what to mark on it
function B.LootLook(slot)
    local look = { quality = 1 }
    if not slot then return look end
    local kind = GetLootSlotType and Readable(GetLootSlotType(slot))
    local _, _, _, _, quality, _, quest, questID, active = GetLootSlotInfo(slot)
    look.quality = Readable(quality) or 1
    look.money = kind == ((Enum and Enum.LootSlotType and Enum.LootSlotType.Money) or 2)
    look.quest = (Readable(quest) or (Readable(questID) and not Readable(active))) and true or false
    local link = GetLootSlotLink and Readable(GetLootSlotLink(slot))
    if link and B.MyUpgrade then
        local ok, up = pcall(B.MyUpgrade, link)
        if ok and up and not up.later then look.gain = up.pct or true end
    end
    look.colour = look.money and COLOUR.money or look.quest and COLOUR.quest or COLOUR[look.quality] or COLOUR[1]
    return look
end

local rows = setmetatable({}, { __mode = "k" })      -- the game's row -> my pictures on it
local head

local function Slice(t)
    if t.SetTextureSliceMargins then t:SetTextureSliceMargins(16, 16, 16, 16) end
    return t
end

local function Dress(row)
    local d = { theirs = {} }
    -- the game's own name plate and borders are the only pictures on the row itself: the icon lives on its button
    for _, r in ipairs({ row:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" then d.theirs[#d.theirs + 1] = r end
    end
    d.fill = Slice(row:CreateTexture(nil, "BACKGROUND", nil, -5)); d.fill:SetTexture(MEDIA .. "row")
    d.fill:SetPoint("TOPLEFT", 0, -1); d.fill:SetPoint("BOTTOMRIGHT", 0, 1)
    d.edge = Slice(row:CreateTexture(nil, "BACKGROUND", nil, -4)); d.edge:SetTexture(MEDIA .. "edge")
    d.edge:SetPoint("TOPLEFT", 0, -1); d.edge:SetPoint("BOTTOMRIGHT", 0, 1)
    d.shine = row:CreateTexture(nil, "BACKGROUND", nil, -3); d.shine:SetTexture(MEDIA .. "shine")
    d.shine:SetBlendMode("ADD"); d.shine:Hide()
    -- marks ride above the item button
    d.top = CreateFrame("Frame", nil, row)
    d.top:SetAllPoints(); d.top:SetFrameLevel((row:GetFrameLevel() or 1) + 6)
    d.quest = d.top:CreateTexture(nil, "OVERLAY"); d.quest:SetTexture(MEDIA .. "quest")
    d.quest:SetSize(16, 16); d.quest:SetPoint("RIGHT", -6, 0); d.quest:Hide()
    d.up = d.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d.up:SetPoint("TOPRIGHT", -6, -5); d.up:SetTextColor(0.3, 0.95, 0.55); d.up:Hide()
    rows[row] = d
    return d
end

local function Slot(row)
    if row.GetSlotIndex then
        local ok, i = pcall(row.GetSlotIndex, row)
        if ok and i then return i end
    end
    local data = row.GetElementData and row:GetElementData()
    return data and data.slotIndex
end

local function Paint(row, now)
    local d = rows[row] or Dress(row)
    for _, r in ipairs(d.theirs) do r:SetAlpha(0) end
    local slot = Slot(row)
    local look = B.LootLook(slot)
    local c = look.colour or COLOUR[1]
    local over = row.IsMouseOver and row:IsMouseOver()
    local deep = over and 0.34 or 0.17
    d.fill:SetVertexColor(c[1] * deep, c[2] * deep, c[3] * deep, 0.95)
    d.edge:SetVertexColor(c[1], c[2], c[3], (look.quality >= 2 or look.money or look.quest or over) and 0.95 or 0.45)
    d.fill:Show(); d.edge:Show()
    d.quest:SetShown(look.quest)
    if look.gain then
        d.up:SetText(look.gain == true and "UP" or ("UP +%d%%"):format(math.floor(look.gain + 0.5)))
        d.up:Show()
    else d.up:Hide() end
    -- rares and better: the streak crosses, then waits
    local rare = look.quality >= 3 and not look.money
    local phase = (now % 3) / 1.8
    if rare and phase < 1 then
        local h, w = row:GetHeight() - 2, row:GetWidth()
        d.shine:SetSize(h, h)
        d.shine:ClearAllPoints(); d.shine:SetPoint("LEFT", row, "LEFT", phase * math.max(0, w - h), 0)
        d.shine:Show()
    else d.shine:Hide() end
end

local function Strip()
    for _, d in pairs(rows) do
        for _, r in ipairs(d.theirs) do r:SetAlpha(1) end
        d.fill:Hide(); d.edge:Hide(); d.shine:Hide(); d.quest:Hide(); d.up:Hide()
    end
    if head then for _, t in ipairs(head) do t:Hide() end end
end

local function Head(frame)
    if not head then
        local leather = frame:CreateTexture(nil, "BORDER", nil, 1)
        leather:SetTexture(MEDIA .. "leather")
        leather:SetPoint("TOPLEFT", 2, -2); leather:SetPoint("TOPRIGHT", -2, -2); leather:SetHeight(23)
        local satchel = frame:CreateTexture(nil, "ARTWORK", nil, 2)
        satchel:SetTexture(MEDIA .. "satchel"); satchel:SetSize(18, 18); satchel:SetPoint("TOPLEFT", 9, -4)
        head = { leather, satchel }
    end
    for _, t in ipairs(head) do t:Show() end
end

local function Each(row) pcall(Paint, row, GetTime()) end
function B.LootPaint(frame)
    if not B.LootArtOn() then return end
    Head(frame)
    local box = frame.ScrollBox
    if box and box.ForEachFrame then box:ForEachFrame(Each) end
end
function B.SetLootArt(on)
    B.DB().lootArt = on and true or false
    if not on then Strip() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    local frame = _G.LootFrame
    if not frame then return end
    -- a child of the loot window, so it only runs while the window is open
    local watch = CreateFrame("Frame", nil, frame)
    watch:SetScript("OnUpdate", function() pcall(B.LootPaint, frame) end)
end)
