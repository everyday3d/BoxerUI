-- The loot ledger: a leather book of what dropped in each dungeon run, who got it and what they rolled.
-- /boxer ledger (or the dog's menu). The drops are the run history's; this only shows them. Our own window throughout.
-- The pictures are made by tools/make_ledger_art.ps1; the book is laid out on a 512 square.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\ledger_"
local ROWS = 5
local ROW_Y, ROW_H = 148, 56

local function Secret(v) return issecretvalue and issecretvalue(v) end

-- dark inks that read on the page, and the velvet under an item, by quality
local INK = { [0] = { 0.3, 0.3, 0.3 }, [1] = { 0.16, 0.08, 0.02 }, [2] = { 0.08, 0.29, 0.09 }, [3] = { 0.05, 0.2, 0.42 }, [4] = { 0.32, 0.1, 0.44 }, [5] = { 0.55, 0.27, 0 } }
local CLOTH = { [0] = { 0.3, 0.3, 0.3 }, [1] = { 0.35, 0.32, 0.28 }, [2] = { 0.1, 0.36, 0.12 }, [3] = { 0.09, 0.24, 0.45 }, [4] = { 0.34, 0.14, 0.45 }, [5] = { 0.6, 0.3, 0.02 } }

function B.LinkName(link) return link and (link:match("|h%[(.-)%]|h") or link) end

local function Quality(link)
    local n = link:match("|cnIQ(%d)")
    if n then return tonumber(n) end
    for hex, q in pairs({ ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5 }) do
        if link:find("|cff" .. hex, 1, true) then return q end
    end
    return 1
end

-- the game's loot window names who won, how and with what: noted on the run (called from RunHistory)
function B.RunWon(link, winner)
    local r = B.RunCurrent and B.RunCurrent()
    if not (r and link and type(winner) == "table") or Secret(link) then return end
    local who, state, roll = winner.playerName, winner.state, winner.roll
    if not who or Secret(who) then return end
    local states = Enum and Enum.EncounterLootDropRollState
    local how
    if state and not Secret(state) then
        if state == (states and states.NeedMainSpec or 0) or state == (states and states.NeedOffSpec or 1) then how = "Need"
        elseif state == (states and states.Greed or 3) then how = "Greed" end
    end
    r.won = r.won or {}
    r.won[link] = { who = who, how = how, roll = not Secret(roll) and roll or nil }
end

-- one line for each thing that dropped: others' good drops as the run history saw them, then anything else of mine
function B.LedgerRows(r)
    local out, had = {}, {}
    local me = UnitName and UnitName("player")
    local function Add(link, who)
        local won = r.won and r.won[link]
        if won and won.who ~= who then won = nil end
        out[#out + 1] = { link = link, who = who, mine = who == me, how = won and won.how, roll = won and won.roll }
    end
    for _, d in ipairs(r.drops or {}) do Add(d.link, d.who); had[d.link] = true end
    for _, link in ipairs(r.loot or {}) do
        if not had[link] then Add(link, me); had[link] = true end
    end
    return out
end

--------------------------------------------------------------------------------
-- The book
--------------------------------------------------------------------------------
local book
local run, page = 1, 1

local function Say(f, size, x, y, anchor, colour, width)
    local s = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    s:SetPoint(anchor or "TOPLEFT", f, "TOPLEFT", x, -y)
    if STANDARD_TEXT_FONT and s.SetFont then s:SetFont("Fonts\\MORPHEUS.TTF", size, "") end
    s:SetTextColor(colour[1], colour[2], colour[3])
    s:SetShadowColor(0, 0, 0, 0)
    if width then s:SetWidth(width); s:SetWordWrap(false); s:SetJustifyH("LEFT") end
    return s
end

local function Art(f, name, size, x, y, layer, sub)
    local t = f:CreateTexture(nil, layer or "ARTWORK", nil, sub or 1)
    t:SetTexture(MEDIA .. name)
    t:SetSize(size, size)
    t:SetPoint("TOPLEFT", x, -y)
    return t
end

local function Turn(f, label, x, anchor, fn)
    local b = CreateFrame("Button", nil, f)
    b.tile = true                                   -- BoxerUI's own skin leaves it alone
    b:SetSize(120, 20)
    b:SetPoint(anchor, f, "TOPLEFT", x, -446)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint(anchor == "TOPLEFT" and "LEFT" or "RIGHT")
    t:SetText(label)
    b:SetScript("OnClick", fn)
    b:SetScript("OnEnter", function() t:SetTextColor(1, 1, 1) end)
    b:SetScript("OnLeave", function() t:SetTextColor(1, 0.85, 0.48) end)
    t:SetTextColor(1, 0.85, 0.48)
    return b
end

local function Build()
    local f = CreateFrame("Frame", "BoxerUILedger", UIParent)
    f:SetSize(512, 512)
    f:SetScale(1.1)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta) page = page - delta; B.LedgerDraw() end)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(MEDIA .. "book"); bg:SetAllPoints()
    if UISpecialFrames then
        local n, sc = "BoxerUILedger", securecallfunction or function(fn, ...) return fn(...) end
        if _G[n] then sc(rawset, _G, n, _G[n]) end
        sc(table.insert, UISpecialFrames, n)
    end
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -36)

    local gold, ink, faint = { 1, 0.85, 0.48 }, INK[1], { 0.36, 0.23, 0.09 }
    f.title = Say(f, 22, 256, 36, "CENTER", gold); f.title:SetText("Loot Ledger")
    f.place = Say(f, 17, 138, 104, "CENTER", ink); f.place:SetWidth(200); f.place:SetWordWrap(false)
    f.when = Say(f, 11, 138, 123, "CENTER", faint)
    f.head = Say(f, 17, 374, 104, "CENTER", ink); f.head:SetText("Spoils and rolls")
    f.count = Say(f, 11, 374, 123, "CENTER", faint)
    f.none = Say(f, 13, 138, 250, "CENTER", faint); f.none:SetWidth(190)

    f.rows = {}
    for i = 1, ROWS do
        local y = ROW_Y + (i - 1) * ROW_H
        local row = { parts = {} }
        local function Part(p) row.parts[#row.parts + 1] = p; return p end
        row.velvet = Part(Art(f, "velvet", 40, 46, y + 4, "ARTWORK", 1))
        row.icon = Part(f:CreateTexture(nil, "ARTWORK", nil, 2))
        row.icon:SetSize(34, 34); row.icon:SetPoint("TOPLEFT", 49, -(y + 7)); row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.slot = Part(Art(f, "slot", 48, 42, y, "ARTWORK", 3))
        row.name = Part(Say(f, 14, 96, y + 9, "TOPLEFT", ink, 136))
        row.kind = Part(Say(f, 10, 96, y + 28, "TOPLEFT", faint, 128))
        row.who = Part(Say(f, 14, 286, y + 9, "TOPLEFT", ink, 112))
        row.how = Part(Say(f, 10, 286, y + 28, "TOPLEFT", faint))
        row.die = Part(Art(f, "die", 30, 402, y + 9))
        row.coin = Part(Art(f, "coin", 30, 402, y + 9))
        row.roll = Part(Say(f, 20, 466, y + 14, "TOPRIGHT", ink))
        row.seal = Part(Art(f, "seal", 30, 224, y + 4, "OVERLAY", 2))
        if i < ROWS then
            for _, x in ipairs({ 46, 278 }) do
                local line = Part(f:CreateTexture(nil, "ARTWORK"))
                line:SetColorTexture(0.45, 0.32, 0.14, 0.35); line:SetSize(188, 1); line:SetPoint("TOPLEFT", x, -(y + 52))
            end
        end
        -- point at the item to read it
        local hit = CreateFrame("Frame", nil, f)
        hit:SetSize(190, 48); hit:SetPoint("TOPLEFT", 42, -y); hit:EnableMouse(true)
        hit:SetScript("OnEnter", function()
            if row.link and GameTooltip then GameTooltip:SetOwner(hit, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(row.link); GameTooltip:Show() end
        end)
        hit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row.hit = Part(hit)
        f.rows[i] = row
    end
    f.older = Turn(f, "< earlier run", 58, "TOPLEFT", function() run, page = run + 1, 1; B.LedgerDraw() end)
    f.newer = Turn(f, "later run >", 454, "TOPRIGHT", function() run, page = run - 1, 1; B.LedgerDraw() end)
    f.pages = Say(f, 12, 374, 434, "CENTER", faint)
    f:Hide()
    return f
end

local function Kind(link)
    local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not info then return "", nil end
    local _, kind, sub, _, icon = info(link)
    return (sub and sub ~= "" and sub) or kind or "", icon
end

local function Upgrade(link)
    if not B.MyUpgrade then return false end
    local ok, up = pcall(B.MyUpgrade, link)
    return ok and up and not up.later and true or false
end

function B.LedgerDraw()
    if not book then return end
    local runs = B.Runs()
    run = math.max(1, math.min(run, math.max(1, #runs)))
    local r = runs[run]
    local list = r and B.LedgerRows(r) or {}
    local pages = math.max(1, math.ceil(#list / ROWS))
    page = math.max(1, math.min(page, pages))
    book.place:SetText(r and r.name or "No runs yet")
    local when = ""
    if r then
        when = date and date("%d %b", r.start) or ""
        if r.ended then when = when .. ", " .. math.max(1, math.floor((r.ended - r.start) / 60)) .. " minutes" end
    end
    book.when:SetText(when)
    book.count:SetText(#list == 1 and "1 drop" or (#list .. " drops"))
    book.pages:SetText(pages > 1 and ("page " .. page .. " of " .. pages .. " (mouse wheel)") or "")
    book.none:SetText(not r and "Run a dungeon and I'll write it all down." or #list == 0 and "Nothing worth writing down this run." or "")
    for i, row in ipairs(book.rows) do
        local e = list[(page - 1) * ROWS + i]
        for _, p in ipairs(row.parts) do p:SetShown(e ~= nil) end
        row.link = e and e.link
        if e then
            local q = Quality(e.link)
            local kind, icon = Kind(e.link)
            local up = Upgrade(e.link)
            local ink, cloth = INK[q] or INK[1], CLOTH[q] or CLOTH[1]
            row.velvet:SetVertexColor(cloth[1], cloth[2], cloth[3])
            row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(B.LinkName(e.link)); row.name:SetTextColor(ink[1], ink[2], ink[3])
            row.kind:SetText(up and (kind .. ", upgrade for you") or kind)
            row.who:SetText(e.who or "?")
            row.how:SetText(e.how and (e.how .. " roll") or (e.mine and "yours" or "took it"))
            row.die:SetShown(e.how == "Need")
            row.coin:SetShown(e.how == "Greed")
            row.roll:SetText(e.roll and tostring(e.roll) or "")
            row.seal:SetShown(up)
        end
    end
    book.older:SetShown(run < #runs)
    book.newer:SetShown(run > 1)
end

function B.Ledger()
    book = book or Build()
    if book:IsShown() then book:Hide(); return end
    run, page = 1, 1
    book:Show()
    B.LedgerDraw()
end
