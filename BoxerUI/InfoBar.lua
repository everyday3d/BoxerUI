BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's info bar: a glass band at the top (or bottom) middle of the screen with the things you want to glance at: clock,
-- fps and latency, gold, free bag slots, durability, experience, location, mail, friends, guild. It starts empty: right-click it
-- and tick what should be on it. Pinned it stays open; unpinned it folds up to a small handle and opens while the mouse is on it.
-- Other addons can add elements with BoxerUI_API.RegisterInfoElement. It never moves or touches the game's own frames, and
-- it only listens for the events of the elements you picked.
local ADDON, ns = ...
local B = ns.B

local WHITE = "Interface\\Buttons\\WHITE8X8"
local HEIGHT, GAP, PAD = 26, 22, 16
local SLIDE = 0.25       -- seconds to slide up or down
local TUCK = 40           -- seconds left alone before even a pinned bar folds up to its handle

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

-- how many letters. The game only counts them at a mailbox, so what was left in it is remembered for each character; away
-- from one it names the senders of new mail, three at most
local function MailCount()
    local db = B.DB()
    db.mailLeft = db.mailLeft or {}
    local me = Plain(UnitName, "player") or "?"
    if MailFrame and MailFrame.IsShown and MailFrame:IsShown() then
        local n = Plain(GetInboxNumItems)
        if n then db.mailLeft[me] = n end
        return n or 0, false
    end
    local a, b, c = Safe(GetLatestThreeSenders)
    local new = (c and 3) or (b and 2) or (a and 1) or 0
    local left = db.mailLeft[me] or 0
    local has = Plain(HasNewMail)
    return math.max(left, new, has and 1 or 0), new == 3 and left <= 3
end
B.MailCount = MailCount

Reg({ key = "mail", label = "New mail", events = { "UPDATE_PENDING_MAIL", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_ENTERING_WORLD" }, text = function()
    local n, more = MailCount()
    if n <= 0 then return "|cff9d9d9dNo mail|r" end
    return string.format("|TInterface\\AddOns\\BoxerUI\\media\\mail:16:16|t |cff55ff77(%d%s)|r", n, more and "+" or "")
end })

Reg({ key = "friends", label = "Friends online", click = function() if B.Friends then B.Friends() end end, events = { "FRIENDLIST_UPDATE", "PLAYER_ENTERING_WORLD" }, text = function()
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

-- the shape: it hangs from the screen edge like a floppy ear, each side one soft S-curve, with a thin teal line. A cap for the left side, mirrored for the right, and a strip between them; all of it
-- scales with the height. CAPX is where the frame's own edge falls inside the cap (the middle of the curve).
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"
local CAPX = 0.42
local function Shape(f, h, suffix)
    local function Tex(file)
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(BoxerUIArt and BoxerUIArt(file .. suffix) or (MEDIA .. file .. suffix), nil, nil, "TRILINEAR")
        if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0) end
        return t
    end
    local l, r, m = Tex("infobar_cap"), Tex("infobar_cap"), Tex("infobar_mid")
    l:SetSize(h, h); r:SetSize(h, h)
    f.shape = { l, r, m, h }
end
-- at the top of the screen as drawn, at the bottom upside down
local function Orient(f, down)
    local l, r, m, h = f.shape[1], f.shape[2], f.shape[3], f.shape[4]
    local v, t0, t1 = down and "BOTTOM" or "TOP", down and 1 or 0, down and 0 or 1
    local inner = h * (1 - CAPX)
    l:ClearAllPoints(); l:SetPoint(v .. "LEFT", f, v .. "LEFT", -h * CAPX, 0); l:SetTexCoord(0, 1, t0, t1)
    r:ClearAllPoints(); r:SetPoint(v .. "RIGHT", f, v .. "RIGHT", h * CAPX, 0); r:SetTexCoord(1, 0, t0, t1)
    m:ClearAllPoints(); m:SetPoint("TOPLEFT", f, "TOPLEFT", inner, 0); m:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inner, 0)
    m:SetTexCoord(0, 1, t0, t1)
end

local out = 0            -- 0 slid away past the screen edge, 1 all the way out
-- While a top bar is folded away, the compass moves up into its room, sliding with it. Only a compass that hangs near
-- the top middle: one dragged somewhere else stays where it was put.
local raised = false
function B.CompassSnap()
    local bar = _G.ForeverLazyCompass_Bar
    local mods = ns.mods and ns.mods.TrueNorth
    local db = mods and mods.addon and mods.addon.GetDB and mods.addon.GetDB()
    if not (bar and bar.SetPoint and db and db.pos) then return end
    if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then return end        -- it may be in hand
    local p = db.pos.compass or { point = "TOP", x = 0, y = -30 }
    local d = B.InfoDB()
    local scale = (bar.GetScale and tonumber(bar:GetScale())) or 1
    local near = type(p.point) == "string" and p.point:find("^TOP") and math.abs(p.x or 0) < 200 and (p.y or 0) * scale > -120
    local up = B.InfoOn() and not d.bottom and near and out < 1
    if not up and not raised then return end
    raised = up and true or false
    local y = p.y or 0
    if up then
        local tucked = -18 / scale          -- just under the handle
        if tucked > y then y = tucked + (y - tucked) * out end
    end
    bar:ClearAllPoints()
    bar:SetPoint(p.point, UIParent, p.point, p.x, y)
end

local function Hang()
    local d, off = B.InfoDB(), (1 - out) * (HEIGHT + 2)
    band:ClearAllPoints()
    if d.bottom then band:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, -off)
    else band:SetPoint("TOP", UIParent, "TOP", 0, off) end
    B.CompassSnap()
end
function B.InfoSlide() return out end

local function Anchor()
    local d = B.InfoDB()
    handle:ClearAllPoints()
    Hang()
    if d.bottom then
        handle:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    else
        handle:SetPoint("TOP", UIParent, "TOP", 0, 0)
    end
    Orient(band, d.bottom); Orient(handle, d.bottom)
end

-- show the band or fold it to the handle
local function SetOpen(on)
    open = on and true or false
    if not band then return end
    if not B.InfoOn() then out = 0; band:Hide(); handle:Hide(); B.CompassSnap(); return end
    if open then
        band:Show(); handle:Hide()
        B.InfoDirty(true)
    elseif out <= 0 then
        band:Hide(); handle:Show()
    end                      -- else it slides away first (Step)
end

local function Step(dt)
    local want = open and 1 or 0
    if out == want then return end
    if want > out then out = math.min(1, out + dt / SLIDE) else out = math.max(0, out - dt / SLIDE) end
    if out < 0.001 then out = 0 end
    Hang()
    if out == 0 and not open then band:Hide(); handle:Show() end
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
            b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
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
            b:SetScript("OnClick", function(self, button)
                local act = self.element and self.element.click
                if button == "LeftButton" and act then act(button, self) else B.InfoMenu() end
            end)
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
    menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetToplevel(true)
    menu:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                       insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    menu:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 1)
    menu:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    menu:EnableMouse(true)
    menu.rows = {}
    menu:Hide()
    return menu
end

function B.InfoMenu()
    if not band then return end
    menu = menu or BuildMenu()
    if menu:IsShown() then menu:Hide(); return end
    if B.InfoGather then B.InfoGather() end
    local d = B.InfoDB()
    local rows = {}
    local function Row(text, checked, click, head)
        rows[#rows + 1] = { text = text, checked = checked, click = click, head = head }
    end
    Row("Info bar", nil, nil, true)
    Row("Pinned (stays open)", d.pinned, function() d.pinned = not d.pinned; if d.pinned then SetOpen(true) end end)
    Row("Tuck away when left alone", d.tuck ~= false, function() d.tuck = d.tuck == false; SetOpen(true) end)
    Row("At the bottom of the screen", d.bottom, function() d.bottom = not d.bottom; Anchor() end)
    Row("Put on the bar", nil, nil, true)
    local addons = {}
    for _, key in ipairs(B.INFO_ORDER) do
        local el = B.INFO[key]
        if el.addon then addons[#addons + 1] = key
        else Row(el.label or key, Chosen(key), function() B.InfoToggleItem(key) end) end
    end
    if #addons > 0 then Row("Addons", nil, nil, true) end
    for _, key in ipairs(addons) do Row(B.INFO[key].label or key, Chosen(key), function() B.InfoToggleItem(key) end) end
    for i, r in ipairs(rows) do
        local line = menu.rows[i]
        if not line then
            line = CreateFrame("Button", nil, menu)
            line:SetSize(220, 20)
            line.mark = line:CreateTexture(nil, "ARTWORK")
            line.mark:SetSize(10, 10)
            line.mark:SetPoint("LEFT", 8, 0)
            line.mark:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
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
        if not B.InfoDB().pinned then open, out = false, 0; band:Hide(); handle:Show() end
        B.InfoDirty(true)
    end
    B.Print(on and "info bar on: right-click it to add things" or "info bar off")
    if B.Refresh then B.Refresh() end
end

function B.StartInfoBar()
    if band then return end
    band = CreateFrame("Frame", "BoxerUIInfoBar", UIParent, "BackdropTemplate")
    band:SetHeight(HEIGHT)
    band:SetFrameStrata("MEDIUM"); band:SetFrameLevel(40)          -- the game's windows open over it, not under
    Shape(band, HEIGHT, "")
    band:EnableMouse(true)
    band.empty = band:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    band.empty:SetPoint("CENTER")
    band.empty:SetText("Right-click to add things to this bar")
    band:RegisterForDrag()
    band:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then B.InfoMenu() end end)
    handle = CreateFrame("Frame", "BoxerUIInfoHandle", UIParent, "BackdropTemplate")
    handle:SetHeight(10)
    handle:SetFrameStrata("MEDIUM"); handle:SetFrameLevel(40)      -- still above the action bars, or at the bottom it cannot be reached
    Shape(handle, 10, "_s")
    handle:EnableMouse(true)
    handle:SetScript("OnEnter", function() SetOpen(true) end)
    band:Hide(); handle:Hide()
    ev = CreateFrame("Frame")
    ev:SetScript("OnEvent", function() B.InfoDirty() end)
    -- one small clock: redraws what changed (every 0.2 s at most), ticks the elements that need it each second while open,
    -- and folds an unpinned band a moment after the mouse leaves it
    local since, tick, away, gone, idle = 0, 0, 0, 0, 0
    ticker = CreateFrame("Frame")
    ticker:SetScript("OnUpdate", function(_, dt)
        B.CompassSnap()                     -- the compass's own settings put it back now and then
        if not B.InfoOn() then return end
        dt = dt or 0
        since, tick = since + dt, tick + dt
        -- the menu shuts once the mouse has left both it and the bar (a moment's grace for the gap between them)
        if menu and menu:IsShown() then
            if menu:IsMouseOver() or band:IsMouseOver() then gone = 0 else gone = gone + dt end
            if gone >= 0.5 then gone = 0; menu:Hide() end
        else gone = 0 end
        if open then
            for _, key in ipairs(Items()) do if B.INFO[key].tick and tick >= 1 then dirty = true end end
            if tick >= 1 then tick = 0 end
            if dirty and since >= 0.2 then since = 0; B.InfoDraw() end
            if B.InfoDB().pinned and B.InfoDB().tuck ~= false then
                if band:IsMouseOver() or (menu and menu:IsShown()) then idle = 0 else idle = idle + dt end
                if idle >= TUCK then idle = 0; SetOpen(false) end
            end
            if not B.InfoDB().pinned then
                local over = band:IsMouseOver() or (menu and menu:IsShown())
                if over then away = 0 else away = away + dt end
                if away >= 0.6 then away = 0; SetOpen(false) end
            end
        end
        if not open then idle = 0 end        -- each time it comes down it gets the full wait
        Step(dt or 0)
    end)
    Anchor()
    if B.InfoGather then B.InfoGather() end
    Listen()
    SetOpen(B.InfoDB().pinned)
    if not B.InfoDB().pinned then open, out = false, 0; band:Hide(); handle:Show() end
    B.InfoDirty(true)
end

--------------------------------------------------------------------------------
-- Addons on the bar. Ours that have a window get a button that opens it, and any addon with a LibDataBroker feed (the
-- same feeds Titan Panel shows) is offered with whatever it says. Nothing is put on the bar until it is ticked.
--------------------------------------------------------------------------------
local OPENS = { bagtastic = "bags", bragbook = "brag", heyo = "whisper", deepster = "meter", skillbench = "trades" }
local heard = false

local function Icon(path) return path and ("|T" .. path .. ":14:14|t ") or "" end

local function Feed(name, o)
    if type(name) ~= "string" or type(o) ~= "table" then return end
    local label = type(o.label) == "string" and o.label ~= "" and o.label or name
    B.RegisterInfoElement({
        key = "ldb:" .. name, label = label, addon = true,
        text = function()
            local art = (type(o.icon) == "string" or type(o.icon) == "number") and o.icon or nil
            local words = o.type == "data source" and o.text or nil
            if words ~= nil and Hidden(words) then words = nil end
            if type(words) ~= "string" or words == "" then words = label end
            return Icon(art) .. words
        end,
        click = o.OnClick and function(button, self) pcall(o.OnClick, self, button) end or nil,
        tip = o.OnTooltipShow,
    })
end

function B.InfoGather()
    for _, m in ipairs(B.MODULES or {}) do
        local art = OPENS[m.key]
        if art and not B.INFO["addon:" .. m.key] and B.Loaded(m) then
            local icon = Icon("Interface\\AddOns\\BoxerUI\\media\\tile_" .. art)
            B.RegisterInfoElement({ key = "addon:" .. m.key, label = m.name, addon = true,
                text = function() return icon .. m.name end, click = function() B.Open(m) end })
        end
    end
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    if not LDB then return end
    local names = {}
    for name, o in LDB:DataObjectIterator() do names[#names + 1] = { name, o } end
    table.sort(names, function(a, b) return a[1] < b[1] end)
    for _, e in ipairs(names) do if not B.INFO["ldb:" .. e[1]] then Feed(e[1], e[2]) end end
    if heard or not LDB.RegisterCallback then return end
    heard = true
    local listener = {}
    LDB.RegisterCallback(listener, "LibDataBroker_DataObjectCreated", function(_, name, o) Feed(name, o) end)
    LDB.RegisterCallback(listener, "LibDataBroker_AttributeChanged", function(_, name)
        if Chosen("ldb:" .. tostring(name)) then B.InfoDirty() end
    end)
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
