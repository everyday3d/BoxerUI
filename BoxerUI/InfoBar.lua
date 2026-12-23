-- BoxerUI's info bar: a glass band at the top (or bottom) middle of the screen with the things you want to glance at: clock,
-- fps and latency, gold, free bag slots, durability, experience, location, mail, friends, guild. It starts empty: right-click it
-- and tick what should be on it. Pinned it stays open; unpinned it folds up to a small handle and opens while the mouse is on it.
-- Other addons can add elements with BoxerUI_API.RegisterInfoElement. It never moves or touches the game's own frames, and
-- it only listens for the events of the elements you picked.
local ADDON, ns = ...
local B = ns.B

local WHITE = "Interface\\Buttons\\WHITE8X8"
local HEIGHT, GAP, PAD = 24, 22, 14

function B.InfoDB()
    local db = B.DB()
    db.info = db.info or { on = false, pinned = true, bottom = false, items = {} }
    return db.info
end
function B.InfoOn() return B.InfoDB().on == true end

local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function Plain(fn, ...)
    local v = Safe(fn, ...)
    if v == nil or Hidden(v) then return nil end
    return v
end

local function Money(c)
    c = math.floor(tonumber(c) or 0)
    local g, s = math.floor(c / 10000), math.floor(c / 100) % 100
    if g > 0 then return string.format("|cffffd700%d|rg |cffc7c7cf%d|rs", g, s) end
    return string.format("|cffc7c7cf%d|rs |cffeda55f%d|rc", s, c % 100)
end
B.Money = Money

--------------------------------------------------------------------------------
-- The elements
--------------------------------------------------------------------------------
B.INFO = {}              -- key -> element
B.INFO_ORDER = {}        -- the order they are offered in
function B.RegisterInfoElement(spec)
    if type(spec) ~= "table" or type(spec.key) ~= "string" or type(spec.text) ~= "function" then return false end
    if not B.INFO[spec.key] then B.INFO_ORDER[#B.INFO_ORDER + 1] = spec.key end
    B.INFO[spec.key] = spec
    if B.InfoDirty then B.InfoDirty(true) end
    return true
end
BoxerUI_API = BoxerUI_API or {}
BoxerUI_API.RegisterInfoElement = function(spec)
    -- other addons' elements are told apart by a prefix so a key can never clash with one of ours
    if type(spec) ~= "table" or type(spec.key) ~= "string" then return false end
    local copy = {}
    for k, v in pairs(spec) do copy[k] = v end
    copy.key = "api:" .. spec.key
    return B.RegisterInfoElement(copy)
end

local function Reg(spec) B.RegisterInfoElement(spec) end

Reg({ key = "clock", label = "Clock", tick = true, text = function()
    return date and date("%H:%M") or ""
end })

Reg({ key = "fps", label = "FPS and latency", tick = true, text = function()
    local fps = Plain(GetFramerate) or 0
    local _, _, home = Safe(GetNetStats)
    return string.format("%d fps  %s ms", math.floor(fps + 0.5), tostring(home and not Hidden(home) and home or "?"))
end })

Reg({ key = "gold", label = "Gold", events = { "PLAYER_MONEY", "PLAYER_ENTERING_WORLD" }, text = function()
    return Money(Plain(GetMoney) or 0)
end })

Reg({ key = "bags", label = "Free bag slots", events = { "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" }, text = function()
    local free, total = 0, 0
    local last = (NUM_BAG_SLOTS or 4)
    for bag = 0, last do
        local f, n
        if C_Container then f, n = C_Container.GetContainerNumFreeSlots(bag), C_Container.GetContainerNumSlots(bag)
        elseif GetContainerNumFreeSlots then f, n = GetContainerNumFreeSlots(bag), GetContainerNumSlots(bag) end
        free, total = free + (tonumber(f) or 0), total + (tonumber(n) or 0)
    end
    local colour = (total > 0 and free <= 3) and "|cffff6b6b" or "|cffffffff"
    return string.format("Bags %s%d|r/%d", colour, free, total)
end })

Reg({ key = "durability", label = "Durability", events = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_ENTERING_WORLD" }, text = function()
    local lowest
    for slot = 1, 18 do
        local cur, max = Safe(GetInventoryItemDurability, slot)
        if type(cur) == "number" and type(max) == "number" and max > 0 and not Hidden(cur) then
            local pct = cur / max * 100
            if not lowest or pct < lowest then lowest = pct end
        end
    end
    if not lowest then return "Gear -" end
    local colour = lowest < 25 and "|cffff6b6b" or (lowest < 50 and "|cffffd166" or "|cffffffff")
    return string.format("Gear %s%d%%|r", colour, math.floor(lowest + 0.5))
end })

Reg({ key = "xp", label = "Experience", events = { "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }, text = function()
    local xp, top = Plain(UnitXP, "player"), Plain(UnitXPMax, "player")
    local level, cap = Plain(UnitLevel, "player"), Plain(GetMaxPlayerLevel)
    if level and cap and level >= cap then return "Max level" end
    if not (xp and top) or top == 0 then return "XP -" end
    return string.format("XP %d%%", math.floor(xp / top * 100))
end })

Reg({ key = "location", label = "Location", events = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }, text = function()
    local sub, zone = Plain(GetSubZoneText), Plain(GetZoneText)
    if sub and sub ~= "" then return sub end
    return zone or ""
end })

Reg({ key = "quests", label = "Quests in the log", events = { "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD" }, text = function()
    local used
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        local _, n = Safe(C_QuestLog.GetNumQuestLogEntries); used = n
    elseif GetNumQuestLogEntries then
        local _, n = Safe(GetNumQuestLogEntries); used = n
    end
    if type(used) ~= "number" then return "Quests -" end
    local colour = used >= 24 and "|cffff6b6b" or "|cffffffff"
    return string.format("Quests %s%d|r/%d", colour, used, 25)
end })

Reg({ key = "mail", label = "New mail", events = { "UPDATE_PENDING_MAIL", "MAIL_CLOSED", "PLAYER_ENTERING_WORLD" }, text = function()
    if Plain(HasNewMail) then return "|cff66d9ffMail!|r" end
    return "|cff9d9d9dNo mail|r"
end })

Reg({ key = "friends", label = "Friends online", events = { "FRIENDLIST_UPDATE", "PLAYER_ENTERING_WORLD" }, text = function()
    local n = (C_FriendList and Plain(C_FriendList.GetNumOnlineFriends)) or 0
    return "Friends " .. tostring(n)
end })

Reg({ key = "guild", label = "Guild online", events = { "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "PLAYER_ENTERING_WORLD" }, text = function()
    if not (IsInGuild and Plain(IsInGuild)) then return "|cff9d9d9dNo guild|r" end
    local _, online = Safe(GetNumGuildMembers)
    return "Guild " .. tostring(type(online) == "number" and online or "-")
end })

--------------------------------------------------------------------------------
-- The band
--------------------------------------------------------------------------------
local band, handle, menu, ticker
local buttons = {}
local dirty, open = false, false

local function Items()
    local out = {}
    for _, key in ipairs(B.InfoDB().items) do if B.INFO[key] then out[#out + 1] = key end end
    return out
end

local Listen          -- (set below)
local function Chosen(key)
    for _, k in ipairs(B.InfoDB().items) do if k == key then return true end end
    return false
end
function B.InfoToggleItem(key)
    local items = B.InfoDB().items
    for i, k in ipairs(items) do
        if k == key then table.remove(items, i); if Listen then Listen() end; B.InfoDirty(true); return false end
    end
    items[#items + 1] = key
    if Listen then Listen() end
    B.InfoDirty(true)
    return true
end

local function Anchor()
    local d = B.InfoDB()
    band:ClearAllPoints(); handle:ClearAllPoints()
    if d.bottom then
        band:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
        handle:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    else
        band:SetPoint("TOP", UIParent, "TOP", 0, 0)
        handle:SetPoint("TOP", UIParent, "TOP", 0, 0)
    end
end

-- show the band or fold it to the handle
local function SetOpen(on)
    open = on and true or false
    if not band then return end
    if not B.InfoOn() then band:Hide(); handle:Hide(); return end
    band:SetShown(open)
    handle:SetShown(not open)
    if open then B.InfoDirty(true) end
end

function B.InfoDraw()
    if not band then return end
    dirty = false
    local keys = Items()
    local x = PAD
    for i, key in ipairs(keys) do
        local el = B.INFO[key]
        local b = buttons[i]
        if not b then
            b = CreateFrame("Button", nil, band)
            b:SetHeight(HEIGHT)
            b:RegisterForClicks("RightButtonUp")
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.text:SetPoint("CENTER")
            b:SetScript("OnEnter", function(self)
                if not (GameTooltip and self.element) then return end
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                GameTooltip:AddLine(self.element.label or self.element.key, 1, 0.82, 0)
                if self.element.tip then Safe(self.element.tip, GameTooltip) end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            b:SetScript("OnClick", function() B.InfoMenu() end)
            buttons[i] = b
        end
        b.element = el
        local text = Safe(el.text) or ""
        b.text:SetText(text)
        local w = (b.text.GetStringWidth and tonumber(b.text:GetStringWidth())) or 60
        b:SetWidth(w + 4)
        b:ClearAllPoints()
        b:SetPoint("LEFT", band, "LEFT", x, 0)
        b:Show()
        x = x + w + 4 + GAP
    end
    for i = #keys + 1, #buttons do buttons[i]:Hide() end
    if #keys == 0 then
        band.empty:Show()
        band:SetWidth(240)
    else
        band.empty:Hide()
        band:SetWidth(math.max(160, x - GAP + PAD))
    end
    handle:SetWidth(math.max(70, band:GetWidth() * 0.3))
end

function B.InfoDirty(now)
    dirty = true
    if now and band and band:IsShown() then B.InfoDraw() end
end

-- the events of the chosen elements, and only those
local ev
Listen = function()
    if not ev then return end
    ev:UnregisterAllEvents()
    local seen = {}
    if B.InfoOn() then
        for _, key in ipairs(Items()) do
            for _, e in ipairs(B.INFO[key].events or {}) do
                if not seen[e] then seen[e] = true; pcall(ev.RegisterEvent, ev, e) end
            end
        end
    end
end

-- the menu: tick what goes on the bar, and how it behaves
local function BuildMenu()
    menu = CreateFrame("Frame", "BoxerUIInfoMenu", UIParent, "BackdropTemplate")
    menu:SetFrameStrata("DIALOG")
    menu:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                       insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    menu:SetBackdropColor(0.04, 0.04, 0.06, 0.97)
    menu:SetBackdropBorderColor(0.31, 0.82, 0.77, 1)
    menu:EnableMouse(true)
    menu.rows = {}
    menu:Hide()
    return menu
end

function B.InfoMenu()
    if not band then return end
    menu = menu or BuildMenu()
    if menu:IsShown() then menu:Hide(); return end
    local d = B.InfoDB()
    local rows = {}
    local function Row(text, checked, click, head)
        rows[#rows + 1] = { text = text, checked = checked, click = click, head = head }
    end
    Row("Info bar", nil, nil, true)
    Row("Pinned (stays open)", d.pinned, function() d.pinned = not d.pinned; if d.pinned then SetOpen(true) end end)
    Row("At the bottom of the screen", d.bottom, function() d.bottom = not d.bottom; Anchor() end)
    Row("Put on the bar", nil, nil, true)
    for _, key in ipairs(B.INFO_ORDER) do
        local el = B.INFO[key]
        Row(el.label or key, Chosen(key), function() B.InfoToggleItem(key) end)
    end
    for i, r in ipairs(rows) do
        local line = menu.rows[i]
        if not line then
            line = CreateFrame("Button", nil, menu)
            line:SetSize(220, 20)
            line.mark = line:CreateTexture(nil, "ARTWORK")
            line.mark:SetSize(10, 10)
            line.mark:SetPoint("LEFT", 8, 0)
            line.mark:SetColorTexture(0.31, 0.82, 0.77, 1)
            line.label = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line.label:SetPoint("LEFT", 26, 0)
            line:SetScript("OnClick", function(self)
                if self.click then self.click(); self.checked = not self.checked; B.InfoMenuRefresh() end
            end)
            menu.rows[i] = line
        end
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 21)
        line.label:SetText(r.head and ("|cffffd100" .. r.text .. "|r") or r.text)
        line.click, line.checked, line.head = r.click, r.checked, r.head
        line.mark:SetShown(r.checked and true or false)
        line:Show()
    end
    for i = #rows + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetSize(232, 12 + #rows * 21)
    menu:ClearAllPoints()
    menu:SetPoint(d.bottom and "BOTTOM" or "TOP", band, d.bottom and "TOP" or "BOTTOM", 0, d.bottom and 4 or -4)
    menu:Show()
end
function B.InfoMenuRefresh()
    if not (menu and menu:IsShown()) then return end
    for _, line in ipairs(menu.rows) do if line:IsShown() and not line.head then line.mark:SetShown(line.checked and true or false) end end
end

function B.SetInfoBar(on)
    B.InfoDB().on = on and true or false
    if on then B.StartInfoBar() end
    Listen()
    if band then
        Anchor()
        SetOpen(B.InfoDB().pinned)
        if not B.InfoDB().pinned then open = false; band:Hide(); handle:Show() end
        B.InfoDirty(true)
    end
    B.Print(on and "info bar on: right-click it to add things" or "info bar off")
    if B.Refresh then B.Refresh() end
end

function B.StartInfoBar()
    if band then return end
    band = CreateFrame("Frame", "BoxerUIInfoBar", UIParent, "BackdropTemplate")
    band:SetHeight(HEIGHT)
    band:SetFrameStrata("MEDIUM")
    band:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    band:SetBackdropColor(0.04, 0.04, 0.06, 0.88)
    band:SetBackdropBorderColor(0.31, 0.82, 0.77, 0.55)
    band:EnableMouse(true)
    band.empty = band:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    band.empty:SetPoint("CENTER")
    band.empty:SetText("Right-click to add things to this bar")
    band:RegisterForDrag()
    band:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then B.InfoMenu() end end)
    handle = CreateFrame("Frame", "BoxerUIInfoHandle", UIParent, "BackdropTemplate")
    handle:SetHeight(7)
    handle:SetFrameStrata("MEDIUM")
    handle:SetBackdrop({ bgFile = WHITE })
    handle:SetBackdropColor(0.31, 0.82, 0.77, 0.7)
    handle:EnableMouse(true)
    handle:SetScript("OnEnter", function() SetOpen(true) end)
    band:Hide(); handle:Hide()
    ev = CreateFrame("Frame")
    ev:SetScript("OnEvent", function() B.InfoDirty() end)
    -- one small clock: redraws what changed (every 0.2 s at most), ticks the elements that need it each second while open,
    -- and folds an unpinned band a moment after the mouse leaves it
    local since, tick, away = 0, 0, 0
    ticker = CreateFrame("Frame")
    ticker:SetScript("OnUpdate", function(_, dt)
        if not B.InfoOn() then return end
        dt = dt or 0
        since, tick = since + dt, tick + dt
        if open then
            for _, key in ipairs(Items()) do if B.INFO[key].tick and tick >= 1 then dirty = true end end
            if tick >= 1 then tick = 0 end
            if dirty and since >= 0.2 then since = 0; B.InfoDraw() end
            if not B.InfoDB().pinned then
                local over = band:IsMouseOver() or (menu and menu:IsShown())
                if over then away = 0 else away = away + dt end
                if away >= 0.6 then away = 0; SetOpen(false) end
            end
        end
    end)
    Anchor()
    Listen()
    SetOpen(B.InfoDB().pinned)
    if not B.InfoDB().pinned then open = false; band:Hide(); handle:Show() end
    B.InfoDirty(true)
end

--------------------------------------------------------------------------------
-- OneForAll has a band in the same spot. While ours is on, ours wins: theirs (and the little tab it folds into) is put out
-- of sight, its settings untouched; with ours off it comes back.
--------------------------------------------------------------------------------
local hidden, theirs, theirTab
local function TheirTab()
    if not EnumerateFrames then return nil end
    local f = EnumerateFrames()
    while f do
        -- their tab has no name: a 128 x 10 button of the screen's own
        if not (f.IsForbidden and f:IsForbidden()) and f.GetObjectType and f:GetObjectType() == "Button" and not f:GetName()
           and f:GetParent() == UIParent and math.floor((f:GetWidth() or 0) + 0.5) == 128 and math.floor((f:GetHeight() or 0) + 0.5) == 10 then
            return f
        end
        f = EnumerateFrames(f)
    end
end

function B.InfoStandIn()
    local band = _G.OneForAllInfoBar
    if not band then return end
    if band ~= theirs then
        theirs = band
        -- it must read as not shown, or the clickable buttons it lays over itself would stay behind, unseen
        if hooksecurefunc then
            hooksecurefunc(band, "Show", function(self) if B.InfoOn() then self:Hide() end end)
        end
    end
    theirTab = theirTab or TheirTab()
    hidden = hidden or CreateFrame("Frame")
    hidden:Hide()
    local want = B.InfoOn() and hidden or UIParent
    for _, f in ipairs({ band, theirTab }) do
        if f:GetParent() ~= want and not (InCombatLockdown and InCombatLockdown()) then
            f:SetParent(want)
            if want == hidden and f == band then f:Hide() elseif want == UIParent then f:Show() end
        end
    end
end

local function WatchTheirs()
    local acc = 1
    local watch = CreateFrame("Frame")
    watch:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc < 1 then return end
        acc = 0
        B.InfoStandIn()
    end)
end

function B.InfoStartIfOn()
    if B.InfoOn() then B.StartInfoBar() end
    WatchTheirs()
end
