-- Made from BragBook\Records.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Spell records: the best each of your spells and abilities has ever done in one fight, from the game's own damage meter.
-- (The game keeps single hits and crits to itself, so a record is a fight's total for that spell.)
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local addon = ns.addon

local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) or false end
local function Plain(v, kind) if v == nil or Secret(v) or type(v) ~= kind then return nil end return v end

local TEAL, GOLD, GREY, WHITE = BoxerUIAccent, { 1, 0.82, 0.3 }, { 0.6, 0.63, 0.7 }, { 0.94, 0.95, 0.97 }

local function Book()
    local mine = addon.InitDB()
    mine.spells, mine.spellIgnore = mine.spells or {}, mine.spellIgnore or {}
    return mine
end

local function SpellName(id)
    local name
    if id and C_Spell and C_Spell.GetSpellName then name = Plain(C_Spell.GetSpellName(id), "string") end
    if not name and id and GetSpellInfo then name = Plain((GetSpellInfo(id)), "string") end
    return name
end
local function SpellIcon(id)
    return id and C_Spell and C_Spell.GetSpellTexture and Plain(C_Spell.GetSpellTexture(id), "number") or nil
end

local function Sound()
    if BragBookDB and BragBookDB.recordSound and PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "Master") end
end
addon.RecordSound = Sound

-- the fight that just ended. Ranks of a spell share a name, so they share a record. Returns the records that were beaten,
-- biggest first (a spell seen for the first time goes in the book without any fuss).
function addon.NoteSpells(spells)
    local mine, fight = Book(), {}
    for _, spell in ipairs(spells or {}) do
        local amount, id = Plain(spell.totalAmount, "number"), Plain(spell.spellID, "number")
        local name = amount and amount > 0 and SpellName(id)
        if name then
            fight[name] = fight[name] or { amount = 0, id = id }
            fight[name].amount = fight[name].amount + amount
        end
    end
    local beaten = {}
    for name, f in pairs(fight) do
        local rec = mine.spells[name]
        if not rec then
            mine.spells[name] = { best = f.amount, id = f.id, icon = SpellIcon(f.id) }
        elseif f.amount > rec.best then
            rec.prev, rec.best, rec.id, rec.icon = rec.best, f.amount, f.id, SpellIcon(f.id) or rec.icon
            if not mine.spellIgnore[name] then beaten[#beaten + 1] = { name = name, amount = f.amount, icon = rec.icon } end
        end
    end
    table.sort(beaten, function(a, b) return a.amount > b.amount end)
    return beaten
end

-- add the beaten ones to the fight's card and to chat; "said" is the one the card already names
function addon.SpellRecords(spells, told, said)
    local shown = #told
    for _, r in ipairs(addon.NoteSpells(spells)) do
        if r.name ~= said and shown < 3 then
            local line = (r.icon and ("|T" .. r.icon .. ":16|t ") or "") .. addon.MoveLine(r.name, r.amount)
            addon.Print("New record! " .. line)
            told[#told + 1] = line
            shown = shown + 1
        end
    end
end

-- every record, biggest first
function addon.SpellList()
    local mine, list = Book(), {}
    for name, r in pairs(mine.spells) do
        list[#list + 1] = { name = name, best = r.best, prev = r.prev, icon = r.icon, ignored = mine.spellIgnore[name] and true or false }
    end
    table.sort(list, function(a, b) if a.best ~= b.best then return a.best > b.best end return a.name < b.name end)
    return list
end
function addon.IgnoreSpell(name, on) Book().spellIgnore[name] = on and true or nil end

-- "Your best" on the spell's tooltip. Only the plain game tooltip, and only when the game lets the spell be read.
function addon.SpellTip(tip, data)
    if tip ~= _G.GameTooltip or not BragBookDB then return end
    local name = SpellName(data and Plain(data.id, "number"))
    local rec = name and Book().spells[name]
    if rec then tip:AddLine("Your best: " .. addon.Format(rec.best) .. " in one fight", TEAL[1], TEAL[2], TEAL[3]) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Spell then
    pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Spell, function(tip, data) pcall(addon.SpellTip, tip, data) end)
end

---------------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------------
local WIDTH, ROW = 440, 30
local win, rows = nil, {}

local function Text(parent, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local face = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    fs:SetFont(face, size, "")
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Glass(f, alpha)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], alpha)
    f:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], 0.8)
end

local function Button(parent, words, width, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, 22)
    Glass(b, 0.9)
    b.label = Text(b, 11, WHITE, "CENTER")
    b.label:SetPoint("CENTER")
    b.label:SetText(words)
    b:SetScript("OnClick", onClick)
    return b
end

local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Button", nil, win.child)
    r:SetSize(WIDTH - 40, ROW)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(22, 22); r.icon:SetPoint("LEFT", 4, 0)
    r.name = Text(r, 12, WHITE); r.name:SetPoint("LEFT", 34, 0); r.name:SetWidth(190); r.name:SetWordWrap(false)
    r.best = Text(r, 12, GOLD, "RIGHT"); r.best:SetPoint("RIGHT", -96, 0)
    r.prev = Text(r, 11, GREY, "RIGHT"); r.prev:SetPoint("RIGHT", -6, 0)
    local hover = r:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(); hover:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.12)
    r:SetScript("OnClick", function(self) addon.IgnoreSpell(self.spell, not self.ignored); addon.FillRecords() end)
    rows[i] = r
    return r
end

function addon.FillRecords()
    if not win then return end
    local list = addon.SpellList()
    for i, s in ipairs(list) do
        local r = Row(i)
        r.spell, r.ignored = s.name, s.ignored
        r.icon:SetTexture(s.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.icon:SetDesaturated(s.ignored)
        r.name:SetText(s.ignored and (s.name .. " (quiet)") or s.name)
        local c = s.ignored and GREY or WHITE
        r.name:SetTextColor(c[1], c[2], c[3])
        r.best:SetText(addon.Format(s.best))
        r.prev:SetText(s.prev and addon.Format(s.prev) or "-")
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    win.child:SetHeight(math.max(1, #list * ROW))
    win.empty:SetText(#list == 0 and "Nothing yet. Win a fight and your spells land here." or "")
    win.sound.label:SetText((BragBookDB and BragBookDB.recordSound) and "Sound: on" or "Sound: off")
end

local function Build()
    win = CreateFrame("Frame", "BragBook_Records", UIParent, "BackdropTemplate")
    win:SetSize(WIDTH, 460)
    win:SetPoint("CENTER", 60, 0)
    win:SetFrameStrata("DIALOG")
    win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Glass(win, 0.96)
    local title = Text(win, 15, TEAL); title:SetPoint("TOPLEFT", 16, -14); title:SetText("Spell records")
    local sub = Text(win, 10, GREY); sub:SetPoint("TOPLEFT", 16, -34)
    sub:SetText("Best total in one fight. Click a spell to stop its cards.")
    local close = Button(win, "x", 22, function() win:Hide() end); close:SetPoint("TOPRIGHT", -10, -10)
    local h1 = Text(win, 10, GREY, "RIGHT"); h1:SetPoint("TOPRIGHT", -120, -52); h1:SetText("Best")
    local h2 = Text(win, 10, GREY, "RIGHT"); h2:SetPoint("TOPRIGHT", -30, -52); h2:SetText("Before that")

    local scroll = CreateFrame("ScrollFrame", nil, win)
    scroll:SetPoint("TOPLEFT", 12, -68); scroll:SetPoint("BOTTOMRIGHT", -12, 46)
    win.child = CreateFrame("Frame", nil, scroll)
    win.child:SetSize(WIDTH - 40, 1)
    scroll:SetScrollChild(win.child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local to = (self:GetVerticalScroll() or 0) - delta * ROW * 2
        self:SetVerticalScroll(math.max(0, math.min(to, self:GetVerticalScrollRange() or 0)))
    end)
    win.empty = Text(win, 12, GREY, "CENTER"); win.empty:SetPoint("CENTER")

    win.sound = Button(win, "Sound: off", 90, function()
        BragBookDB.recordSound = not BragBookDB.recordSound or nil
        Sound(); addon.FillRecords()
    end)
    win.sound:SetPoint("BOTTOMLEFT", 14, 14)
    if not addon.TOASTS then win.sound:Hide() end      -- the sound belongs to the new-record card
    if UISpecialFrames then table.insert(UISpecialFrames, "BragBook_Records") end
    win:Hide()
end

function addon.ToggleRecords()
    addon.InitDB()
    if not win then Build() end
    if win:IsShown() then win:Hide() else addon.FillRecords(); win:Show() end
end

-- a button under the book, in whichever look it wears (each look has its own window)
local tabbed = {}
function addon.RecordsTab(book)
    if not book or tabbed[book] or not CreateFrame then return end
    local b = Button(book, "Spell records", 130, addon.ToggleRecords)
    b:SetPoint("TOP", book, "BOTTOM", 0, -4)
    tabbed[book] = b
end
local toggle = addon.Toggle
if toggle then
    addon.Toggle = function(...)
        toggle(...)
        for _, name in ipairs({ "BragBook_Window", "BragBook_CardsWindow", "BragBook_OldWindow" }) do addon.RecordsTab(_G[name]) end
    end
end
