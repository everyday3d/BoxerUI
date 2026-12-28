BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's cooldown timeline (experimental, off to start with): a glass strip where every spell of yours that is on cooldown
-- is an icon that slides toward the Ready end (left) as its time runs down, then pops and fades when it is ready.
-- Written from scratch for BoxerUI; it reads the game's own cooldown numbers and never touches the game's frames.
--   * Values the game may hide are never compared: a spell whose timing cannot be read keeps counting from the last time it could.
--   * The strip is our own frame; shift-drag moves it (or use layout mode).
local ADDON, ns = ...
local B = ns.B

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MIN_LONG = 2.5        -- a cooldown shorter than this is the global cooldown or close to it: not shown
local MAX_SHORT = 900       -- longer than fifteen minutes: left off the line unless asked for, it would sit there for ages
local function TooLong(duration) return duration > MAX_SHORT and B.CooldownsDB().long ~= true end

function B.CooldownsDB()
    local db = B.DB()
    db.cd = db.cd or { on = false, width = 360, size = 28, sound = false, point = nil }
    return db.cd
end
function B.CooldownsOn() return B.CooldownsDB().on == true end

local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function Num(v) if type(v) == "number" and not Hidden(v) then return v end end

-- where an icon sits along the strip: 0 = ready end, 1 = far end. Short times get most of the room.
local STOPS = { { 0, 0 }, { 5, 0.30 }, { 15, 0.55 }, { 60, 0.80 }, { 300, 1 } }
function B.CooldownPos(remaining)
    if remaining <= 0 then return 0 end
    for i = 2, #STOPS do
        local a, b = STOPS[i - 1], STOPS[i]
        if remaining <= b[1] then return a[2] + (b[2] - a[2]) * (remaining - a[1]) / (b[1] - a[1]) end
    end
    return 1
end

-- the spells: every spell in the book that has a cooldown of its own (read when the book changes)
local known, byKey = {}, {}
local function Scan()
    known = {}
    if GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for i = (offset or 0) + 1, (offset or 0) + (count or 0) do
                local kind = GetSpellBookItemInfo and select(1, GetSpellBookItemInfo(i, "spell")) or "SPELL"
                if kind == "SPELL" or kind == nil then
                    local name = GetSpellBookItemName(i, "spell")
                    local icon = GetSpellBookItemTexture and GetSpellBookItemTexture(i, "spell")
                    local id = GetSpellBookItemInfo and select(2, GetSpellBookItemInfo(i, "spell"))
                    if name and not Hidden(name) then known[#known + 1] = { key = name, index = i, icon = icon, id = Num(id) } end
                end
            end
        end
    elseif C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local at = {}          -- one icon a spell, however many ranks are listed (the last is the highest)
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local li = C_SpellBook.GetSpellBookSkillLineInfo(line)
            local first = li and li.itemIndexOffset or 0
            for i = first + 1, first + (li and li.numSpellBookItems or 0) do
                local si = C_SpellBook.GetSpellBookItemInfo(i, bank)
                local name = si and si.name
                if name and not Hidden(name) and not si.isPassive and Num(si.spellID) then
                    local n = at[name] or (#known + 1)
                    at[name] = n
                    known[n] = { key = name, icon = si.iconID, id = si.spellID }
                end
            end
        end
    end
end
B.CooldownScan = Scan

local function Read(s)
    local start, duration, enabled
    if GetSpellCooldown and s.index then
        local ok, a, b, c = pcall(GetSpellCooldown, s.index, "spell")
        if ok then start, duration, enabled = a, b, c end
    elseif C_Spell and C_Spell.GetSpellCooldown and s.id then
        local ok, c = pcall(C_Spell.GetSpellCooldown, s.id)
        if ok and type(c) == "table" then start, duration, enabled = c.startTime, c.duration, c.isEnabled end
    end
    return Num(start), Num(duration), enabled
end

-- the strip
local lane, pool, running = nil, {}, {}
local ticker

-- Riding the XP bar (the usual way): no strip of its own, the icons slide along the XP bar, so the line takes no room. Without
-- BoxerUI's XP bar, or with the tick off, it is the loose strip that can be dragged anywhere.
local docked = false
local function Host()
    if B.CooldownsDB().dock == false then return nil end
    return _G.BoxerUIXPBar
end
local function IconSize()
    local size = B.CooldownsDB().size
    return docked and math.max(14, math.floor(size * 0.8)) or size
end
local function Layout()
    local d = B.CooldownsDB()
    local host = Host()
    docked = host and true or false
    lane:ClearAllPoints()
    if host then
        lane:SetPoint("LEFT", host, "LEFT", 0, 0)
        lane:SetPoint("RIGHT", host, "RIGHT", 0, 0)
        lane:SetHeight(IconSize())
        lane:SetBackdropColor(0, 0, 0, 0)
        lane:SetBackdropBorderColor(0, 0, 0, 0)
        lane:SetFrameLevel((host:GetFrameLevel() or 1) + 10)
    else
        lane:SetSize(d.width, d.size + 8)
        lane:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.8)
        lane:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5)
        if d.point then lane:SetPoint(d.point[1], UIParent, d.point[2], d.point[3], d.point[4])
        else lane:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
    end
    lane:EnableMouse(not host)          -- on the XP bar it must not eat clicks
    for _, r in pairs(running) do
        local ic = r.icon
        ic:SetSize(IconSize(), IconSize())
        ic.time:ClearAllPoints()
        if docked then ic.time:SetPoint("CENTER", ic, "CENTER", 0, 0) else ic.time:SetPoint("TOP", ic, "BOTTOM", 0, -1) end
    end
end

local function Icon(s)
    local ic = pool[#pool]
    if ic then pool[#pool] = nil else
        ic = CreateFrame("Frame", nil, lane)
        ic.tex = ic:CreateTexture(nil, "ARTWORK")
        ic.tex:SetAllPoints()
        ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ic.rim = ic:CreateTexture(nil, "BACKGROUND")
        ic.rim:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        ic.rim:SetPoint("TOPLEFT", -1, 1); ic.rim:SetPoint("BOTTOMRIGHT", 1, -1)
        ic.time = ic:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    end
    local size = IconSize()
    ic:SetSize(size, size)
    ic.time:ClearAllPoints()
    if docked then ic.time:SetPoint("CENTER", ic, "CENTER", 0, 0) else ic.time:SetPoint("TOP", ic, "BOTTOM", 0, -1) end
    ic.tex:SetTexture(s.icon)
    ic:SetAlpha(1); ic:SetScale(1)
    ic.fade = nil
    ic:Show()
    return ic
end

local function Format(t)
    if t >= 60 then return string.format("%dm", math.floor(t / 60 + 0.5)) end
    if t >= 10 then return tostring(math.floor(t + 0.5)) end
    return string.format("%.1f", t)
end

local function Place(ic, remaining)
    local d = B.CooldownsDB()
    local width = d.width
    if docked then
        local w = lane:GetWidth()
        if type(w) == "number" and w > 0 then width = w end
    end
    local span = width - IconSize() - 8
    ic:ClearAllPoints()
    ic:SetPoint("LEFT", lane, "LEFT", 4 + B.CooldownPos(remaining) * span, 0)
    ic.time:SetText(Format(remaining))
end

-- what is on cooldown right now: start/duration of each spell that can be read
local function Refresh()
    if not lane then return end
    local now = GetTime()
    for _, s in ipairs(known) do
        local start, duration = Read(s)
        local r = running[s.key]
        if start and duration and TooLong(duration) then
            if r then r.icon:Hide(); pool[#pool + 1] = r.icon; running[s.key] = nil end
        elseif start and duration and duration > MIN_LONG and start > 0 and start + duration > now then
            local finish = start + duration
            if not r then
                running[s.key] = { spell = s, icon = Icon(s), finish = finish }
            else
                r.finish = finish
            end
        elseif start and duration and r and not r.fade then
            -- readable and not on cooldown (or only the global one): it came back
            if r.finish - now < 1.5 or duration == 0 then r.fade = now end
        end
    end
end
B.CooldownRefresh = Refresh

-- In a fight the game may hide its cooldown numbers. A cast I made myself still says which spell it was, and the spell's usual
-- cooldown is not hidden: the icon starts from that.
function B.CooldownCast(spellID)
    if not (lane and Num(spellID) and GetSpellBaseCooldown) then return end
    local ok, ms = pcall(GetSpellBaseCooldown, spellID)
    local base = ok and Num(ms) and ms / 1000
    if not base or base <= MIN_LONG or TooLong(base) then return end
    for _, s in ipairs(known) do
        local same = s.id == spellID
        if not same and C_Spell and C_Spell.GetSpellName then
            local got, name = pcall(C_Spell.GetSpellName, spellID)
            same = got and not Hidden(name) and name == s.key
        end
        if same then
            local start, duration = Read(s)
            if start and duration then return end          -- readable: Refresh has the true numbers
            local r = running[s.key]
            if r then r.finish, r.fade = GetTime() + base, nil; r.icon:SetAlpha(1); r.icon:SetScale(1)
            else running[s.key] = { spell = s, icon = Icon(s), finish = GetTime() + base } end
            return
        end
    end
end

local function Tick(dt)
    if not lane then return end
    local now = GetTime()
    for key, r in pairs(running) do
        local ic = r.icon
        if r.fade then
            local p = (now - r.fade) / 0.45
            if p >= 1 then
                ic:Hide(); pool[#pool + 1] = ic; running[key] = nil
            else
                ic:SetAlpha(1 - p); ic:SetScale(1 + p * 0.5)
                ic.time:SetText("")
                ic:ClearAllPoints(); ic:SetPoint("LEFT", lane, "LEFT", 4, 0)
            end
        else
            local left = r.finish - now
            if left <= 0 then
                r.fade = now
                if B.CooldownsDB().sound and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.UI_BATTLEGROUND_COUNTDOWN_FINISHED or 8960) end
            else
                Place(ic, left)
            end
        end
    end
end
B.CooldownTick = Tick

local function Build()
    lane = CreateFrame("Frame", "BoxerUICooldowns", UIParent, "BackdropTemplate")
    lane:SetFrameStrata("MEDIUM")
    lane:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    lane:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.8)
    lane:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5)
    lane:SetMovable(true)
    lane:SetClampedToScreen(true)
    lane:EnableMouse(true)
    lane:RegisterForDrag("LeftButton")
    lane:SetScript("OnDragStart", function(self) if IsShiftKeyDown and IsShiftKeyDown() or B.DB().layout then self:StartMoving() end end)
    lane:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        B.CooldownsDB().point = { p, rp, x, y }
    end)
    Layout()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD", "LEARNED_SPELL_IN_TAB", "UNIT_SPELLCAST_SUCCEEDED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
        if not B.CooldownsOn() then return end
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            if not Hidden(unit) and unit == "player" then B.CooldownCast(spellID) end
            return
        end
        if event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "PLAYER_ENTERING_WORLD" then Scan() end
        Refresh()
    end)
    ticker = CreateFrame("Frame")
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, dt)
        if not B.CooldownsOn() then return end
        -- the XP bar is made after login: move onto it as soon as it is there
        if not docked and Host() then Layout() end
        acc = acc + (dt or 0)
        if acc >= 0.05 then Tick(acc); acc = 0 end
    end)
    B.cooldownEvents = ev
end

function B.SetCooldowns(on)
    B.CooldownsDB().on = on and true or false
    if on then
        if not lane then Build() end
        Layout(); Scan(); lane:Show(); Refresh()
    elseif lane then
        lane:Hide()
        for key, r in pairs(running) do r.icon:Hide(); pool[#pool + 1] = r.icon; running[key] = nil end
    end
    B.Print(on and (Host() and "cooldown line on: it rides the XP bar" or "cooldown timeline on (shift-drag it to move it)") or "cooldown timeline off")
    if B.Refresh then B.Refresh() end
end

function B.CooldownsSet(key, value)
    local d = B.CooldownsDB()
    if key == "width" then d.width = math.max(160, math.min(900, tonumber(value) or d.width))
    elseif key == "size" then d.size = math.max(16, math.min(56, tonumber(value) or d.size))
    elseif key == "sound" then d.sound = value and true or false
    elseif key == "dock" then d.dock = value and true or false
    elseif key == "long" then d.long = value and true or false end
    if lane then Layout(); Refresh() end
end

function B.CooldownsStart()
    if B.CooldownsOn() then B.SetCooldowns(true) end
end
