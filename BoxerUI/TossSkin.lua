-- The bags-full window's dressing: stitched leather and a bursting satchel across the top, how full the bags are, the
-- thing waiting on the corpse, a gold edge on the best one to bury and embers when it goes. It only dresses our own
-- toss window (made by Bagtastic's LootTools); what is destroyed, and how, stays as it was. Goes with the loot window art.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"
local BAR = "Interface\\Buttons\\WHITE8X8"
local HEAD, WAIT, GAP = 80, 46, 8          -- the header, the waiting-loot plate, and the space under them
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

-- free and total slots in the backpack and bags
function B.BagRoom()
    local free, total = 0, 0
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumFreeSlots) then return 0, 0 end
    for bag = 0, 4 do
        total = total + (C_Container.GetContainerNumSlots(bag) or 0)
        free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
    end
    return free, total
end

-- the best thing still lying on the corpse: its name, picture, quality and how much of an upgrade it is
function B.WaitingLoot()
    if not (_G.LootFrame and _G.LootFrame:IsShown() and GetNumLootItems) then return nil end
    local best
    for slot = 1, (Readable(GetNumLootItems()) or 0) do
        local link = GetLootSlotLink and Readable(GetLootSlotLink(slot))
        if link then
            local icon, name, _, _, quality = GetLootSlotInfo(slot)
            quality = Readable(quality) or 1
            if not best or quality > best.quality then
                best = { link = link, icon = Readable(icon), name = Readable(name), quality = quality }
            end
        end
    end
    if best and B.MyUpgrade then
        local ok, up = pcall(B.MyUpgrade, best.link)
        if ok and up and not up.later then best.gain = up.pct or true end
    end
    return best
end

local QUALITY = { [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0.25, 0.6, 1 }, [4] = { 0.72, 0.35, 0.95 }, [5] = { 1, 0.55, 0.1 } }

local function Slice(t, file)
    t:SetTexture(MEDIA .. file)
    if t.SetTextureSliceMargins then t:SetTextureSliceMargins(16, 16, 16, 16) end
    return t
end

local function Text(parent, font, x, y)
    local s = parent:CreateFontString(nil, "OVERLAY", font)
    s:SetPoint("TOPLEFT", x, y)
    s:SetJustifyH("LEFT")
    return s
end

local function Dress(f)
    local d = { embers = {} }
    local art = CreateFrame("Frame", nil, f)
    art:SetAllPoints(); art:SetFrameLevel((f:GetFrameLevel() or 1) + 1)
    d.art = art
    d.head = art:CreateTexture(nil, "BACKGROUND"); d.head:SetTexture(MEDIA .. "toss_head")
    d.head:SetPoint("TOPLEFT", 3, -3); d.head:SetPoint("TOPRIGHT", -3, -3); d.head:SetHeight(HEAD)
    d.satchel = art:CreateTexture(nil, "ARTWORK"); d.satchel:SetTexture(MEDIA .. "toss_satchel"); d.satchel:SetSize(76, 76)
    d.title = Text(art, "GameFontNormalHuge", 86, -14)
    d.title:SetTextColor(1, 0.83, 0.35)
    d.sub = Text(art, "GameFontHighlightSmall", 88, -40)
    local back = art:CreateTexture(nil, "BORDER"); back:SetColorTexture(0.16, 0.09, 0.02, 1)
    back:SetPoint("TOPLEFT", 88, -55); back:SetSize(228, 11)
    d.bar = art:CreateTexture(nil, "ARTWORK"); d.bar:SetTexture(BAR); d.bar:SetPoint("TOPLEFT", 89, -56); d.bar:SetHeight(9)
    d.count = Text(art, "GameFontHighlightSmall", 324, -55)
    d.sparks = {}
    for i, at in ipairs({ { 356, -18, 12 }, { 336, -36, 8 } }) do
        local s = art:CreateTexture(nil, "OVERLAY"); s:SetTexture("Interface\\Cooldown\\star4"); s:SetBlendMode("ADD")
        s:SetSize(at[3] * 2, at[3] * 2); s:SetPoint("CENTER", art, "TOPLEFT", at[1], at[2]); s:SetVertexColor(1, 0.9, 0.6)
        d.sparks[i] = s
    end
    -- gold all round
    d.trim = Slice(art:CreateTexture(nil, "OVERLAY"), "loot_edge")
    d.trim:SetAllPoints(); d.trim:SetVertexColor(0.79, 0.64, 0.15, 1)

    local wait = CreateFrame("Frame", nil, art)
    wait:SetSize(380, WAIT); wait:SetPoint("TOPLEFT", 10, -HEAD - 8)
    wait.fill = Slice(wait:CreateTexture(nil, "BACKGROUND"), "loot_row"); wait.fill:SetAllPoints()
    wait.edge = Slice(wait:CreateTexture(nil, "BORDER"), "loot_edge"); wait.edge:SetAllPoints()
    wait.icon = wait:CreateTexture(nil, "ARTWORK"); wait.icon:SetSize(34, 34); wait.icon:SetPoint("LEFT", 6, 0)
    wait.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    wait.small = Text(wait, "GameFontHighlightSmall", 48, -8)
    wait.small:SetText("Waiting for you on the corpse")
    wait.name = Text(wait, "GameFontHighlight", 48, -24); wait.name:SetWidth(260); wait.name:SetWordWrap(false)
    wait.gain = wait:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    wait.gain:SetPoint("RIGHT", -10, 0); wait.gain:SetTextColor(0.3, 0.95, 0.55)
    d.wait = wait

    -- the close cross stays on top of the leather
    if f.GetChildren then
        for _, child in ipairs({ f:GetChildren() }) do
            if child.GetObjectType and child:GetObjectType() == "Button" then child:SetFrameLevel(art:GetFrameLevel() + 3) end
        end
    end

    -- the best one to bury: gold round the first row, and it says so
    local first = f.rows[1]
    local best = CreateFrame("Frame", nil, first)
    best:SetAllPoints(); best:SetFrameLevel((first:GetFrameLevel() or 1) + 3)
    best.edge = Slice(best:CreateTexture(nil, "OVERLAY"), "loot_edge"); best.edge:SetAllPoints()
    best.edge:SetVertexColor(1, 0.83, 0.35, 1)
    best.word = best:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    best.word:SetPoint("BOTTOMRIGHT", -92, 6); best.word:SetText("bury this one")
    d.best = best

    -- embers only once the thing really has left its slot
    for _, row in ipairs(f.rows) do
        row.go:SetScript("PreClick", function()
            local e = row.entry
            if e and row.armed and GetTime() - row.armed < 3 then
                local _, _, _, _, y = row:GetPoint(1)
                d.pending = { bag = e.bag, slot = e.slot, id = e.id, y = y or -HEAD, at = GetTime() }
            end
        end)
    end
    f.boxerLook = d
    return d
end

local function Burst(d, y)
    for i = 1, 16 do
        local e = d.embers[i]
        if not e then
            e = { t = d.art:CreateTexture(nil, "OVERLAY") }
            e.t:SetTexture("Interface\\Cooldown\\star4"); e.t:SetBlendMode("ADD")
            d.embers[i] = e
        end
        e.x, e.y, e.age = 24 + math.random() * 350, y - 10 - math.random() * 22, -math.random() * 0.25
        e.size = 8 + math.random() * 10
        e.t:SetVertexColor(1, 0.45 + math.random() * 0.35, 0.1)
    end
end

local function Embers(d, elapsed)
    for _, e in ipairs(d.embers) do
        if e.age then
            e.age = e.age + elapsed
            local p = e.age / 0.8
            if p >= 1 then e.age = nil; e.t:Hide()
            elseif p > 0 then
                e.t:ClearAllPoints(); e.t:SetPoint("CENTER", d.art, "TOPLEFT", e.x, e.y + p * 46)
                e.t:SetSize(e.size, e.size); e.t:SetAlpha(1 - p); e.t:Show()
            end
        end
    end
end

local function Gone(p)
    local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(p.bag, p.slot)
    return not info or info.itemID ~= p.id
end

function B.TossPaint(f, elapsed, now)
    if not (f.rows and f.rows[1]) then return end
    local d = f.boxerLook
    if not B.LootArtOn() then
        if d and d.on then
            d.on = false; d.art:Hide(); d.best:Hide(); f.title:SetAlpha(1)
            for i, row in ipairs(f.rows) do row:ClearAllPoints(); row:SetPoint("TOPLEFT", 10, -44 - (i - 1) * 36) end
            f.empty:ClearAllPoints(); f.empty:SetPoint("TOP", 0, -48)
            f.cheer:ClearAllPoints(); f.cheer:SetPoint("TOP", 0, -98)
            f.none:ClearAllPoints(); f.none:SetPoint("TOP", 0, -122)
            local shown = 0
            for _, row in ipairs(f.rows) do if row:IsShown() then shown = shown + 1 end end
            f:SetHeight(48 + (shown == 0 and 112 or shown * 36) + 46)
        end
        return
    end
    d = d or Dress(f)
    d.on = true
    d.art:Show(); f.title:SetAlpha(0)

    local free, total = B.BagRoom()
    local full = free == 0 and total > 0
    if f.leftover then
        d.title:SetText("Old bones")
        d.sub:SetText("Leftover quest items, all handed in")
    else
        d.title:SetText(full and "Bags are full!" or "Room to spare")
        d.sub:SetText(full and "Bury something to make room" or "Go fetch!")
    end
    d.count:SetText(("%d/%d"):format(total - free, total))
    d.bar:SetWidth(math.max(1, 226 * (total > 0 and (total - free) / total or 0)))
    if full then d.bar:SetVertexColor(1, 0.35, 0.29, 0.75 + 0.25 * math.sin(now * 5))
    else d.bar:SetVertexColor(0.31, 0.82, 0.77, 1) end
    d.satchel:ClearAllPoints(); d.satchel:SetPoint("TOPLEFT", 6, -4 + 3 * math.sin(now * 2.8))
    for i, s in ipairs(d.sparks) do s:SetAlpha(0.15 + 0.85 * math.abs(math.sin(now * 2 + i * 1.6))) end

    local loot = not f.leftover and B.WaitingLoot() or nil
    local top = HEAD + GAP
    if loot then
        local c = QUALITY[loot.quality] or QUALITY[1]
        d.wait.fill:SetVertexColor(c[1] * 0.17, c[2] * 0.17, c[3] * 0.17, 1)
        d.wait.edge:SetVertexColor(c[1], c[2], c[3], 0.95)
        d.wait.icon:SetTexture(loot.icon)
        d.wait.name:SetText(loot.name or ""); d.wait.name:SetTextColor(c[1], c[2], c[3])
        d.wait.gain:SetText(not loot.gain and "" or loot.gain == true and "UPGRADE" or ("UPGRADE +%d%%"):format(math.floor(loot.gain + 0.5)))
        d.wait:Show()
        top = top + WAIT + GAP
    else d.wait:Hide() end

    local shown = 0
    for i, row in ipairs(f.rows) do
        row:ClearAllPoints(); row:SetPoint("TOPLEFT", 10, -top - (i - 1) * 36)
        row:SetFrameLevel(d.art:GetFrameLevel() + 2)
        if row:IsShown() then shown = shown + 1 end
    end
    d.best:SetShown(not f.leftover and shown > 0)
    f.empty:ClearAllPoints(); f.empty:SetPoint("TOP", 0, -top - 4)
    f.cheer:ClearAllPoints(); f.cheer:SetPoint("TOP", 0, -top - 54)
    f.none:ClearAllPoints(); f.none:SetPoint("TOP", 0, -top - 78)
    f:SetHeight(top + (shown == 0 and 112 or shown * 36) + 46)

    local p = d.pending
    if p then
        if Gone(p) then d.pending = nil; Burst(d, p.y)
        elseif now - p.at > 2 then d.pending = nil end
    end
    Embers(d, elapsed)
end

-- the toss window is made the first time it opens: look for it until it is there, then ride along as its child
local seek = CreateFrame("Frame")
local since = 0
seek:SetScript("OnUpdate", function(self, elapsed)
    since = since + elapsed
    if since < 0.1 then return end
    since = 0
    local f = _G.ForeverLazyTossFrame
    if not f then return end
    self:SetScript("OnUpdate", nil)
    local watch = CreateFrame("Frame", nil, f)
    watch:SetScript("OnUpdate", function(_, e) pcall(B.TossPaint, f, e, GetTime()) end)
    pcall(B.TossPaint, f, 0, GetTime())
end)
