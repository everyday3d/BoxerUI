-- Made from Gabby\Window.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Gabby's own chat window, in place of the game's. A rounded panel with pill tabs and a pill to type in.
-- It began as BoxerUI's LazyChat and is now Gabby's own (BoxerUI keeps its copy).
-- The game still receives and words every message: whatever it writes into its first chat window is copied into mine and
-- sorted into tabs. Typing goes through the game's own edit box, moved into my window.
--   Tabs are yours: add one with the +, right-click a tab to change what it shows, pop it out into its own window or remove it.
--   Find (search the tab), Copy (the tab's text), Latest (jump to the newest line), and Ctrl + right-click a name to block a seller.
local ADDON, host = ...
if host.B.ModuleSkip('Gabby', 'gabby') then return end
host.mods = host.mods or {}
host.mods.Gabby = host.mods.Gabby or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Gabby
local L = ns.L
local addon = ns.addon
local Print = addon.Print
if addon.chatQuiet then return end

local function DB() return addon.GetDB() end
local function Secret(v) return issecretvalue and issecretvalue(v) end

local ROUND = "Interface\\AddOns\\" .. ADDON .. "\\media\\gabby\\chat_round"
local WIDTH, HEIGHT = 520, 230
local KEEP = 500
local TOOLS_W, PLUS_W = 150, 36

-- the tabs and buttons are sized for reading: text size db.chatTabSize (default 16), height follows it
local function TabSize() return DB().chatTabSize or 16 end
local function TabHeight() return TabSize() + 14 end
local fitted                  -- the size the tab row actually uses: the chosen size, shrunk only as far as needed to fit the window
local function TabFont(fs, size)
    if not (fs and fs.SetFont) then return end
    local base = _G.GameFontHighlight
    local path, _, flags
    if base and base.GetFont then path, _, flags = base:GetFont() end
    if path then pcall(fs.SetFont, fs, path, size or fitted or TabSize(), flags or "") end
end
local function Wide(text, pad, size) return math.max(30, math.floor(pad + #text * (size or fitted or TabSize()) * 0.62)) end

--------------------------------------------------------------------------------
-- Looks
--------------------------------------------------------------------------------
local THEMES = {
    navy = { name = "Navy", edge = { 0.62, 0.76, 1 }, fill = { 0.08, 0.11, 0.27 }, fillA = 0.96, off = { 0.11, 0.15, 0.34 }, offRim = { 0.44, 0.56, 0.82 },
             on = { 0.28, 0.47, 0.84 }, onRim = { 0.84, 0.9, 1 }, hot = { 0.72, 0.52, 0.1 }, hotRim = { 1, 0.85, 0.3 } },
    glass = { name = "Glass", edge = BoxerUIAccent, fill = { 0.035, 0.06, 0.09 }, fillA = 0.82, off = { 0.05, 0.10, 0.13 }, offRim = { 0.13, 0.42, 0.40 },
              on = { 0.07, 0.34, 0.33 }, onRim = { 0.35, 0.96, 0.86 }, hot = { 0.62, 0.45, 0.08 }, hotRim = { 1, 0.85, 0.3 } },
    dark = { name = "Dark", edge = { 0.5, 0.5, 0.52 }, fill = { 0.05, 0.05, 0.06 }, fillA = 0.96, off = { 0.09, 0.09, 0.10 }, offRim = { 0.34, 0.34, 0.36 },
             on = { 0.22, 0.22, 0.25 }, onRim = { 0.85, 0.85, 0.88 }, hot = { 0.6, 0.45, 0.1 }, hotRim = { 1, 0.85, 0.3 } },
}
local THEME_ORDER = { "navy", "glass", "dark" }
local function Theme() return THEMES[DB() and DB().cbTheme] or THEMES.navy end
function addon.ChatThemes() return THEMES, THEME_ORDER end

--------------------------------------------------------------------------------
-- What a tab can show
--------------------------------------------------------------------------------
-- a source is a kind of message (a chat type) or a channel (found by its name)
local SOURCES = {
    { key = "say", name = "Say and yell", types = { "SAY", "YELL", "EMOTE", "TEXT_EMOTE" } },
    { key = "guild", name = "Guild", types = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" } },
    { key = "party", name = "Party and raid", types = { "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" } },
    { key = "loot", name = "Loot and money", types = { "LOOT", "MONEY", "CURRENCY", "TRADESKILLS" } },
    { key = "system", name = "System messages", types = { "SYSTEM", "SKILL", "ACHIEVEMENT" } },
    { key = "general", name = "General channel", chan = "general" },
    { key = "trade", name = "Trade channel", chan = "trade" },
    { key = "lfg", name = "Looking for group", chan = "lookingforgroup" },
    { key = "defense", name = "Local defense", chan = "localdefense" },
    { key = "mentions", name = "Lines that name me or my words", mentions = true },
}
function addon.ChatSources() return SOURCES end

local DEFAULT_TABS = {
    { id = "all", name = "General", all = true },
    { id = "guild", name = "Guild", src = { guild = true } },
    { id = "party", name = "Party", src = { party = true } },
    { id = "trade", name = "Trade", src = { trade = true } },
    -- only the first four are on to begin with; the rest are there to turn on (Options, or none of their lines are lost: General has them)
    { id = "lfg", name = "LFG", src = { lfg = true }, off = true },
    { id = "loot", name = "Loot", src = { loot = true }, off = true },
    { id = "mentions", name = "Mentions", src = { mentions = true }, off = true },
}
local function Copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = Copy(v) end
    return c
end
local function TabList()
    local db = DB()
    if type(db.cbTabs) ~= "table" or #db.cbTabs == 0 or not db.cbTabs[1].all then db.cbTabs = Copy(DEFAULT_TABS) end
    -- once: a window still on the untouched first seven tabs moves to the new start of four; edited tab lists are left alone
    if db.cbTabsV ~= 2 then
        db.cbTabsV = 2
        local same = #db.cbTabs == #DEFAULT_TABS
        for i, d in ipairs(DEFAULT_TABS) do
            local s = db.cbTabs[i]
            if not (same and s and s.id == d.id and s.name == d.name and not s.off) then same = false end
        end
        if same then
            for _, s in ipairs(db.cbTabs) do
                for _, d in ipairs(DEFAULT_TABS) do if d.id == s.id and d.off then s.off = true end end
            end
        end
    end
    return db.cbTabs
end
-- the tabs that are switched on: a tab that is off has no button, and what it would have held is still in General
local function Active()
    local out = {}
    for _, spec in ipairs(TabList()) do if not spec.off then out[#out + 1] = spec end end
    return out
end

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------
local box, hidden, editPill, editHint, editBox
local running = false
local tabs = {}             -- tab id -> button, with .log, .unread
local tabBtns = {}          -- the pool of tab buttons, in order
local logs = {}             -- tab id -> its message list
local logCount = 0
local current = "all"
local kindOf                -- chat type id -> source key
local plusBtn, findBtn, copyBtn, latestBtn, searchBox, results
local searching = false
local state = setmetatable({}, { __mode = "k" })     -- extra facts about frames, kept off the frames themselves
local pops = {}             -- tab id -> pop-out window
local Layout, Paint, BuildTabs, EditTab

--------------------------------------------------------------------------------
-- Rounded shapes: one white disc, cut in nine and stretched
--------------------------------------------------------------------------------
local PIECES = {
    { "tl", 0, 0.5, 0, 0.5 }, { "t", 0.49, 0.51, 0, 0.5 }, { "tr", 0.5, 1, 0, 0.5 },
    { "l", 0, 0.5, 0.49, 0.51 }, { "c", 0.49, 0.51, 0.49, 0.51 }, { "r", 0.5, 1, 0.49, 0.51 },
    { "bl", 0, 0.5, 0.5, 1 }, { "b", 0.49, 0.51, 0.5, 1 }, { "br", 0.5, 1, 0.5, 1 },
}

local function Disc(frame, sublevel, radius, inset)
    local set = {}
    for _, p in ipairs(PIECES) do
        local t = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel)
        t:SetTexture(ROUND)
        t:SetTexCoord(p[2], p[3], p[4], p[5])
        set[p[1]] = t
    end
    local r = radius - inset
    for _, corner in ipairs({ { "tl", "TOPLEFT", inset, -inset }, { "tr", "TOPRIGHT", -inset, -inset },
        { "bl", "BOTTOMLEFT", inset, inset }, { "br", "BOTTOMRIGHT", -inset, inset } }) do
        local t = set[corner[1]]
        t:SetSize(r, r)
        t:SetPoint(corner[2], frame, corner[2], corner[3], corner[4])
    end
    local function between(name, a, b)
        set[name]:SetPoint("TOPLEFT", set[a[1]], a[2])
        set[name]:SetPoint("BOTTOMRIGHT", set[b[1]], b[2])
    end
    between("t", { "tl", "TOPRIGHT" }, { "tr", "BOTTOMLEFT" })
    between("b", { "bl", "TOPRIGHT" }, { "br", "BOTTOMLEFT" })
    between("l", { "tl", "BOTTOMLEFT" }, { "bl", "TOPRIGHT" })
    between("r", { "tr", "BOTTOMLEFT" }, { "br", "TOPRIGHT" })
    between("c", { "tl", "BOTTOMRIGHT" }, { "br", "TOPLEFT" })
    return set
end

local function Colour(set, c, a)
    for _, t in pairs(set) do t:SetVertexColor(c[1], c[2], c[3], a or 1) end
end

local function Plate(parent, radius)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    f:SetFrameLevel(math.max(parent:GetFrameLevel() - 1, 0))
    f.rim = Disc(f, 0, radius, 0)
    f.fill = Disc(f, 1, radius, 2)
    local th = Theme()
    Colour(f.rim, th.edge)
    Colour(f.fill, th.fill, th.fillA)
    return f
end

--------------------------------------------------------------------------------
-- Sorting what the game writes
--------------------------------------------------------------------------------
local function TypeIds()
    local map = {}
    local any = false
    for _, src in ipairs(SOURCES) do
        for _, name in ipairs(src.types or {}) do
            local info = _G.ChatTypeInfo and _G.ChatTypeInfo[name]
            local id = (info and info.id) or (GetChatTypeIndex and GetChatTypeIndex(name))
            if id and id ~= 0 then map[id] = src.key; any = true end
        end
    end
    return any and map or nil
end

function addon.ChatKind(id)
    if type(id) == "nil" or Secret(id) then return nil end
    kindOf = kindOf or TypeIds()
    return kindOf and kindOf[id] or nil
end

-- In a dungeon the game hides the chat type of what other players say (a secret value), so the line is sorted by its colour
local colours
function addon.ChatKindByColour(r, g, b)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" or Secret(r) or Secret(g) or Secret(b) then return nil end
    if not colours or #colours == 0 then
        colours = {}
        for _, src in ipairs(SOURCES) do
            if src.key == "party" or src.key == "guild" then
                for _, name in ipairs(src.types) do
                    local info = _G.ChatTypeInfo and _G.ChatTypeInfo[name]
                    if info and type(info.r) == "number" then colours[#colours + 1] = { info.r, info.g, info.b, src.key } end
                end
            end
        end
    end
    for _, c in ipairs(colours) do
        if math.abs(c[1] - r) < 0.02 and math.abs(c[2] - g) < 0.02 and math.abs(c[3] - b) < 0.02 then return c[4] end
    end
    return nil
end

-- the channel a line was said in, by the number in its channel link
local function ChannelOf(text)
    local num = text:match("|Hchannel:[^:|]*:?(%d+)")
    if not num then return nil end
    if GetChannelName then
        local ok, _, name = pcall(GetChannelName, tonumber(num))
        if ok and type(name) == "string" and not Secret(name) then return name:lower() end
    end
    return nil
end

-- does the line name me, or one of my words? (the names of the speakers do not count)
local function WordsList()
    local db = DB()
    local list = {}
    local me = UnitName and UnitName("player")
    if type(me) == "string" and me ~= "" then
        list[#list + 1] = me:lower()
        local first = me:lower():match("^%S+")
        if first and first ~= me:lower() and #first >= 3 then list[#list + 1] = first end
    end
    for w in tostring(db.chatWords or ""):gmatch("[^,]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if w ~= "" then list[#list + 1] = w end
    end
    return list
end

local function Said(text, word)
    local from = 1
    while true do
        local a, b = text:find(word, from, true)
        if not a then return false end
        if not text:sub(a - 1, a - 1):match("^%a") and not text:sub(b + 1, b + 1):match("^%a") then return true end
        from = b + 1
    end
end

local function NamesMe(text)
    local plain = text:gsub("|Hplayer:[^|]*|h%[.-%]|h", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):lower()
    for _, w in ipairs(WordsList()) do
        if Said(plain, w) then return true end
    end
    return false
end

-- every source a line belongs to, as a set
local function SourcesOf(text, id, r, g, b)
    local set = {}
    local kind = addon.ChatKind(id) or addon.ChatKindByColour(r, g, b)
    if kind then set[kind] = true end
    if type(text) == "string" and not Secret(text) then
        local chan = ChannelOf(text)
        if chan then
            for _, src in ipairs(SOURCES) do
                if src.chan and chan:find(src.chan, 1, true) then set[src.key] = true end
            end
        end
        if NamesMe(text) then set.mentions = true end
    end
    return set
end

local function Matches(spec, set)
    if spec.all then return true end
    for key in pairs(spec.src or {}) do
        if set[key] then return true end
    end
    return false
end

local function KeyString(set)
    local list = {}
    for k in pairs(set) do list[#list + 1] = k end
    table.sort(list)
    return table.concat(list, ",")
end

-- a colour of my own for a kind of message
local function Recolour(set, r, g, b)
    local own = DB().cbColours
    if type(own) ~= "table" then return r, g, b end
    for _, src in ipairs(SOURCES) do
        local c = set[src.key] and own[src.key]
        if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3] end
    end
    return r, g, b
end

--------------------------------------------------------------------------------
-- Small pictures in words: :star: :skull: ... (and typed the same way, they go out as the game's own {star})
--------------------------------------------------------------------------------
local MARKS = { star = 1, circle = 2, diamond = 3, triangle = 4, moon = 5, square = 6, cross = 7, x = 7, skull = 8 }
local function Marks(text)
    if type(text) ~= "string" or Secret(text) or not text:find(":", 1, true) then return text end
    return (text:gsub(":(%a+):", function(name)
        local n = MARKS[name:lower()]
        if n then return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. n .. ":0|t" end
    end))
end

local function MarksOut(eb)
    local text = eb:GetText()
    if type(text) ~= "string" or not text:find(":", 1, true) then return end
    local out = text:gsub(":(%a+):", function(name)
        if MARKS[name:lower()] then return "{" .. name:lower() .. "}" end
    end)
    if out ~= text then eb:SetText(out) end
end

-- the time in front of a line, unless the game is already set to put one there
local function Stamped(text)
    if DB().chatTimes == false or not date then return text end
    local game = GetCVar and GetCVar("showTimestamps")
    if game and game ~= "none" then return text end
    local ok, line = pcall(function() return "|cff9a9a9a" .. date("%H:%M") .. "|r " .. text end)
    return ok and line or text
end

--------------------------------------------------------------------------------
-- Kept after a reload or a logout: the last lines, for each character
--------------------------------------------------------------------------------
local HISTORY = 200
local function Mine() return ((UnitName and UnitName("player")) or "?") .. "-" .. ((GetRealmName and GetRealmName()) or "") end

local function Keep(text, r, g, b, keys)
    local db = DB()
    if db.chatKeep == false then return end
    if Secret(text) or type(text) ~= "string" or text:find("|K", 1, true) then return end
    if type(db.chatKept) ~= "table" then db.chatKept = {} end
    local list = db.chatKept[Mine()] or {}
    db.chatKept[Mine()] = list
    list[#list + 1] = { text, r, g, b, keys }
    while #list > HISTORY do table.remove(list, 1) end
end

--------------------------------------------------------------------------------
-- Message lists
--------------------------------------------------------------------------------
local function LogTop() return searching and -38 or -12 end

local function PlaceLog(f)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", box, "TOPLEFT", 14, LogTop())
    f:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -14, 48)
end

local function PlayerName(link)
    local name = type(link) == "string" and link:match("^player:([^:]+)")
    return name
end

local seen = {}      -- short name -> { guid } for what people said lately (their class and race come from it)
local function Short(name) return type(name) == "string" and (name:match("^[^%-]+") or name) or nil end

local function ShowPlayer(self, link)
    local name = PlayerName(link)
    if not (GameTooltip and name) then return end
    local short = Short(name)
    GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
    GameTooltip:AddLine(short, 1, 1, 1)
    local info = seen[short]
    local line
    if info and info.guid and GetPlayerInfoByGUID then
        local ok, class, classFile, race = pcall(GetPlayerInfoByGUID, info.guid)
        if ok and class then
            local level = addon.ChatLevelOf and addon.ChatLevelOf(short)
            local c = _G.RAID_CLASS_COLORS and classFile and _G.RAID_CLASS_COLORS[classFile]
            line = (level and ("Level " .. level .. " ") or "") .. (race and (race .. " ") or "") .. class
            if c then GameTooltip:AddLine(line, c.r, c.g, c.b) else GameTooltip:AddLine(line, 0.8, 0.8, 0.8) end
        end
    end
    if not line then
        local level = addon.ChatLevelOf and addon.ChatLevelOf(short)
        if level then GameTooltip:AddLine("Level " .. level, 0.8, 0.8, 0.8) end
    end
    local guild = UnitName and UnitGuildName and UnitGuildName(short)
    if type(guild) == "string" and guild ~= "" then GameTooltip:AddLine("<" .. guild .. ">", 0.4, 0.8, 0.4) end
    if addon.SPAM_ON and DB().spam == true then GameTooltip:AddLine("Ctrl + right-click: block as a gold seller", 0.6, 0.6, 0.6) end
    GameTooltip:Show()
end

local function MakeLog(index, parent)
    local f = CreateFrame("ScrollingMessageFrame", "GabbyChatLog" .. index, parent or box)
    f:SetFontObject(_G.ChatFontNormal or _G.GameFontHighlight)
    f:SetJustifyH("LEFT")
    f:SetFading(false)
    f:SetMaxLines(KEEP)
    f:SetIndentedWordWrap(true)
    f:SetHyperlinksEnabled(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
        if IsShiftKeyDown and IsShiftKeyDown() then
            if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
            return
        end
        -- never more than a window's worth minus one line, so a short window (three or four lines) does not jump past what is between
        local step = 3
        local _, size = self:GetFont()
        local h = self:GetHeight()
        if type(size) == "number" and type(h) == "number" and size > 0 and h > 0 then
            local visible = math.floor(h / (size + 3))
            step = math.max(1, math.min(3, visible - 1))
        end
        for _ = 1, step do
            if delta > 0 then self:ScrollUp() else self:ScrollDown() end
        end
    end)
    -- names, items and the rest work as they do in the game's window; Ctrl + right-click on a name blocks a seller
    f:SetScript("OnHyperlinkClick", function(_, link, text, button)
        local name = PlayerName(link)
        if name and button == "RightButton" and IsControlKeyDown and IsControlKeyDown() and addon.SPAM_ON and addon.SpamBlockName then
            addon.SpamBlockName(name)
            return
        end
        if SetItemRef then SetItemRef(link, text, button, _G.ChatFrame1) end
    end)
    f:SetScript("OnHyperlinkEnter", function(self, link)
        if type(link) ~= "string" then return end
        if PlayerName(link) then ShowPlayer(self, link); return end
        if not GameTooltip or not (link:find("^item:") or link:find("^spell:") or link:find("^quest:") or link:find("^enchant:")) then return end
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() end
    end)
    f:SetScript("OnHyperlinkLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return f
end

local function LogFor(id)
    local lg = logs[id]
    if not lg then
        logCount = logCount + 1
        lg = MakeLog(logCount)
        PlaceLog(lg)
        logs[id] = lg
        local size = DB().chatTextSize or 13
        if lg.GetFont then
            local path, _, flags = lg:GetFont()
            if path then lg:SetFont(path, size, flags) end
        end
        lg:Hide()
    end
    return lg
end

--------------------------------------------------------------------------------
-- Pop-out windows
--------------------------------------------------------------------------------
local function PopPlace(id)
    local pop = pops[id]
    local at = DB().cbPop and DB().cbPop[id]
    if not (pop and at) then return end
    pop:ClearAllPoints()
    pop:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at[1] or 100, at[2] or 100)
    pop:SetSize(at[3] or 320, at[4] or 200)
end

local function TabSpec(id)
    for _, spec in ipairs(TabList()) do if spec.id == id then return spec end end
end

local function Unpop(id)
    local pop = pops[id]
    if pop then pop:Hide() end
    pops[id] = nil
    if DB().cbPop then DB().cbPop[id] = nil end
end

local function Pop(id, quiet)
    local spec = TabSpec(id)
    if not spec or pops[id] then return end
    local db = DB()
    db.cbPop = db.cbPop or {}
    db.cbPop[id] = db.cbPop[id] or { 140, 140, 320, 200 }
    local pop = CreateFrame("Frame", "GabbyPop" .. id, UIParent)
    pop:SetFrameStrata("LOW")
    pop:SetClampedToScreen(true)
    pop:SetMovable(true)
    pop:SetResizable(true)
    if pop.SetResizeBounds then pop:SetResizeBounds(200, 100, 700, 600) end
    pop:EnableMouse(true)
    pop.plate = Plate(pop, 16)
    pop.title = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pop.title:SetPoint("TOPLEFT", 14, -8)
    pop.title:SetText(L(spec.name))
    local close = CreateFrame("Button", nil, pop)
    close:SetSize(18, 18)
    close:SetPoint("TOPRIGHT", -6, -6)
    close:SetFrameLevel(pop:GetFrameLevel() + 3)
    close.label = close:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    close.label:SetPoint("CENTER")
    close.label:SetText("x")
    close:SetScript("OnClick", function() Unpop(id) end)
    local grip = CreateFrame("Button", nil, pop)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel(pop:GetFrameLevel() + 3)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    local function Save()
        pop:StopMovingOrSizing()
        local left, bottom = pop:GetLeft(), pop:GetBottom()
        if left then db.cbPop[id] = { math.floor(left + 0.5), math.floor(bottom + 0.5), math.floor(pop:GetWidth() + 0.5), math.floor(pop:GetHeight() + 0.5) } end
    end
    pop:RegisterForDrag("LeftButton")
    pop:SetScript("OnDragStart", function() if not db.chatLock then pop:StartMoving() end end)
    pop:SetScript("OnDragStop", Save)
    grip:SetScript("OnMouseDown", function() pop:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", Save)
    logCount = logCount + 1
    local lg = MakeLog(logCount, pop)
    lg:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -28)
    lg:SetPoint("BOTTOMRIGHT", pop, "BOTTOMRIGHT", -12, 20)
    local size = db.chatTextSize or 13
    if lg.GetFont then
        local path, _, flags = lg:GetFont()
        if path then lg:SetFont(path, size, flags) end
    end
    pop.log = lg
    pops[id] = pop
    PopPlace(id)
    -- what the tab has so far
    local from = logs[id]
    if from and from.GetNumMessages then
        for i = 1, from:GetNumMessages() do
            local ok, text, r, g, b = pcall(from.GetMessageInfo, from, i)
            if ok and text then lg:AddMessage(text, r, g, b) end
        end
    end
    if not quiet then pop:Show() end
end

--------------------------------------------------------------------------------
-- Fading when quiet, and in combat
--------------------------------------------------------------------------------
local QUIET, DIM = 15, 0.2
local quiet, shade = 0, 1
local inCombat = false
local function Wake() quiet = 0 end
function addon.ChatWake() quiet = 0 end

local function TabText(tab)
    local name = L(state[tab].spec.name)
    if tab.unread > 0 then name = name .. " |cffff7a6e" .. (tab.unread > 99 and "99+" or tab.unread) .. "|r" end
    tab.label:SetText(name)
end

--------------------------------------------------------------------------------
-- Taking a line in
--------------------------------------------------------------------------------
local function Receive(text, r, g, b, id, old, kept)
    if type(text) == "nil" then return end
    if not old and addon.SpamLine then local ok, spam = pcall(addon.SpamLine, text); if ok and spam then return end end
    if not old then text = Stamped(text) end
    local set
    if kept then
        set = {}
        for key in tostring(kept):gmatch("[^,]+") do set[key] = true end
    else
        set = SourcesOf(text, id, r, g, b)
    end
    text = Marks(text)
    if not old and addon.ChatTransform then text = addon.ChatTransform(text) end
    if type(r) == "number" and not Secret(r) then r, g, b = Recolour(set, r, g, b) end
    if not old then Wake(); Keep(text, r, g, b, KeyString(set)) end
    for _, spec in ipairs(Active()) do
        local tab = tabs[spec.id]
        if tab and Matches(spec, set) then
            tab.log:AddMessage(text, r, g, b)
            if pops[spec.id] then pops[spec.id].log:AddMessage(text, r, g, b) end
            local lg = tab.log
            if not old and current == spec.id and lg.GetScrollOffset and (lg:GetScrollOffset() or 0) > 0 then
                tab.behind = (tab.behind or 0) + 1
            end
            -- what I cannot see right now is counted: mentions always, the rest only while neither it nor General is open
            if not old and current ~= spec.id and not spec.all and (spec.src and spec.src.mentions or current ~= "all") and not (spec.src and spec.src.loot and not spec.src.mentions) then
                tab.unread = tab.unread + 1
                TabText(tab)
            end
        end
    end
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------
Paint = function()
    local th = Theme()
    for _, spec in ipairs(Active()) do
        local tab = tabs[spec.id]
        if tab then
            local on = spec.id == current
            Colour(tab.plate.rim, on and th.onRim or th.offRim)
            Colour(tab.plate.fill, on and th.on or th.off, th.fillA)
            local show = on and not (searching and searchBox and (searchBox:GetText() or "") ~= "")
            tab.log:SetShown(show)
            TabText(tab)
        end
    end
    if results then results:SetShown(searching and searchBox and (searchBox:GetText() or "") ~= "") end
    -- the search bar is only there while searching, so there is never a second typing bar
    if searchBox and searchBox.SetShown then searchBox:SetShown(searching and true or false) end
end

function addon.ChatPick(id)
    if not (running and tabs[id]) then return end
    current = id
    tabs[id].unread = 0
    tabs[id].behind = 0
    tabs[id].flash = nil
    Wake()
    tabs[id].log:ScrollToBottom()
    Paint()
end
function addon.ChatCurrent() return current end

-- alerts: a sound and a flashing tab when someone says my name, and a sound for a whisper
local HEARD = {
    CHAT_MSG_WHISPER = "whisper", CHAT_MSG_BN_WHISPER = "whisper",
    CHAT_MSG_SAY = "name", CHAT_MSG_YELL = "name", CHAT_MSG_CHANNEL = "name",
    CHAT_MSG_GUILD = "name", CHAT_MSG_OFFICER = "name",
    CHAT_MSG_PARTY = "name", CHAT_MSG_PARTY_LEADER = "name", CHAT_MSG_RAID = "name", CHAT_MSG_RAID_LEADER = "name",
    CHAT_MSG_INSTANCE_CHAT = "name", CHAT_MSG_INSTANCE_CHAT_LEADER = "name",
}

local sounded = -10
function addon.ChatHeard(event, msg, sender)
    local key = HEARD[event]
    if not (running and key) or DB().chatAlerts == false then return end
    if key == "whisper" then
        if addon.WhisperElsewhere and addon.WhisperElsewhere() then return end      -- Heyo or another whisper addon makes its own sound
    else
        if Secret(msg) or Secret(sender) or type(msg) ~= "string" then return end
        local me = UnitName and UnitName("player")
        if type(sender) == "string" and type(me) == "string" and (sender:lower() == me:lower() or sender:lower():find(me:lower() .. "-", 1, true) == 1) then return end
        if not NamesMe(msg) then return end
        Wake()
        local tab = tabs.mentions or tabs.all
        if tab then tab.flash = current == (state[tab] and state[tab].spec.id) and 3 or true end
    end
    local now = GetTime and GetTime() or 0
    if PlaySound and now - sounded > 2 then
        sounded = now
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "Master")
    end
end

local blink = 0
local function Over()
    if box.IsMouseOver and box:IsMouseOver() then return true end
    for _, tab in pairs(tabs) do if tab.IsMouseOver and tab:IsMouseOver() then return true end end
    return false
end

local sinceLatest = 0
local function Latest(elapsed)
    sinceLatest = sinceLatest + elapsed
    if sinceLatest < 0.2 then return end
    sinceLatest = 0
    local tab = tabs[current]
    local lg = tab and tab.log
    local up = lg and lg.GetScrollOffset and (lg:GetScrollOffset() or 0) > 0
    if searching then up = false end
    if up then
        local n = tab.behind or 0
        latestBtn.label:SetText(n > 0 and ("Latest  |cffff7a6e+" .. n .. "|r") or "Latest")
        latestBtn:Show()
    else
        tab.behind = 0
        latestBtn:Hide()
    end
end

local function Tick(_, elapsed)
    elapsed = elapsed or 0
    blink = blink + elapsed
    local th = Theme()
    local lit = blink % 0.8 < 0.4
    local flashing, ended = false, false
    for _, tab in pairs(tabs) do
        if tab.flash then
            if type(tab.flash) == "number" then
                tab.flash = tab.flash - elapsed
                if tab.flash <= 0 then tab.flash, ended = nil, true end
            end
            if tab.flash then
                flashing = true
                Colour(tab.plate.rim, th.hotRim)
                Colour(tab.plate.fill, lit and th.hot or th.off, th.fillA)
            end
        end
    end
    if ended then Paint() end
    quiet = quiet + elapsed
    local typing = editBox and editBox.HasFocus and editBox:HasFocus()
    if typing or flashing or Over() then Wake() end
    -- quiet for a while: the whole window goes away (or only dims, when "hide when quiet" is off); a new line, the mouse, typing or a flashing tab brings it back
    local db = DB()
    local want = 1
    if quiet > (tonumber(db.chatIdleSeconds) or QUIET) then
        if db.chatHideIdle ~= false then want = 0 elseif db.chatFade ~= false then want = DIM end
    end
    if inCombat and db.chatCombatFade == true and not (typing or Over()) then want = math.min(want, 0.25) end
    if shade ~= want then
        shade = shade + (want - shade) * math.min(1, elapsed * (want > shade and 14 or 3))
        if math.abs(shade - want) < 0.02 then shade = want end
        box:SetAlpha(shade)
        if addon.ShadeHook then pcall(addon.ShadeHook, shade) end
        for _, pop in pairs(pops) do pop:SetAlpha(shade) end
    end
    Latest(elapsed)
end

local function Place()
    local db = DB()
    box:SetScale(db.chatScale or 1)
    if editBox and editBox.SetScale then
        local game = _G.ChatFrame1 and _G.ChatFrame1.GetScale and _G.ChatFrame1:GetScale() or 1
        editBox:SetScale((db.chatScale or 1) / game)
    end
    local size, pos = db.chatSize, db.chatPos
    box:SetSize(size and size[1] or WIDTH, size and size[2] or HEIGHT)
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos and pos[1] or 24, pos and pos[2] or 36)
end

local function Remember()
    box:StopMovingOrSizing()
    local left, bottom = box:GetLeft(), box:GetBottom()
    if not left then return end
    local db = DB()
    db.chatPos = { math.floor(left + 0.5), math.floor(bottom + 0.5) }
    db.chatSize = { math.floor(box:GetWidth() + 0.5), math.floor(box:GetHeight() + 0.5) }
    Place()
    Layout()
end

local function Grabbable(f)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() if not DB().chatLock then box:StartMoving() end end)
    f:SetScript("OnDragStop", Remember)
end

--------------------------------------------------------------------------------
-- Menus and windows
--------------------------------------------------------------------------------
local menu, catcher
local function CloseMenu() if menu then menu:Hide() end; if catcher then catcher:Hide() end end

local function ShowMenu(anchor, entries)
    if not menu then
        catcher = CreateFrame("Frame", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("DIALOG")
        catcher:EnableMouse(true)
        catcher:SetScript("OnMouseDown", CloseMenu)
        catcher:Hide()
        menu = CreateFrame("Frame", "GabbyMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetSize(190, 10)
        menu:EnableMouse(true)
        menu.plate = Plate(menu, 10)
        menu.rows = {}
        menu:Hide()
    end
    for i, entry in ipairs(entries) do
        local row = menu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, menu)
            row:SetSize(178, 22)
            row:SetFrameLevel(menu:GetFrameLevel() + 2)
            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", 8, 0)
            local hl = row:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.12)
            menu.rows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 22)
        row.label:SetText(entry[1])
        row:SetScript("OnClick", function() CloseMenu(); entry[2]() end)
        row:Show()
    end
    for i = #entries + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetHeight(12 + #entries * 22)
    menu:ClearAllPoints()
    menu:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 4)
    catcher:Show()
    menu:Show()
end

-- a window with text in it that can be selected and copied
local copyWin
function addon.CopyWindow(title, text)
    if not copyWin then
        copyWin = CreateFrame("Frame", "GabbyCopy", UIParent)
        copyWin:SetSize(520, 340)
        copyWin:SetPoint("CENTER")
        copyWin:SetFrameStrata("DIALOG")
        copyWin:SetMovable(true)
        copyWin:EnableMouse(true)
        copyWin:RegisterForDrag("LeftButton")
        copyWin:SetScript("OnDragStart", function(self) self:StartMoving() end)
        copyWin:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        copyWin.plate = Plate(copyWin, 16)
        copyWin.title = copyWin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        copyWin.title:SetPoint("TOPLEFT", 16, -12)
        local close = CreateFrame("Button", nil, copyWin, "UIPanelButtonTemplate")
        close:SetSize(70, 22)
        close:SetPoint("BOTTOMRIGHT", -14, 12)
        close:SetText("Close")
        close:SetScript("OnClick", function() copyWin:Hide() end)
        local hint = copyWin:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("BOTTOMLEFT", 16, 16)
        hint:SetText("Click in the text, Ctrl+A to select all, Ctrl+C to copy.")
        local scroll = CreateFrame("ScrollFrame", "GabbyCopyScroll", copyWin, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 14, -36)
        scroll:SetPoint("BOTTOMRIGHT", -34, 44)
        local eb = CreateFrame("EditBox", nil, scroll)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(_G.ChatFontNormal or _G.GameFontHighlight)
        eb:SetWidth(460)
        eb:SetScript("OnEscapePressed", function() copyWin:Hide() end)
        scroll:SetScrollChild(eb)
        copyWin.eb = eb
    end
    copyWin.title:SetText(title or "")
    copyWin.eb:SetText(text or "")
    copyWin:Show()
    copyWin.eb:SetFocus()
    copyWin.eb:HighlightText()
end
function addon.ReportWindow(title, lines) addon.CopyWindow(title, table.concat(lines, "\n")) end

local function Plain(text)
    if type(text) ~= "string" then return "" end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
    return text
end

local function TabText2(id)
    local lg = logs[id]
    local out = {}
    if lg and lg.GetNumMessages then
        for i = 1, lg:GetNumMessages() do
            local ok, text = pcall(lg.GetMessageInfo, lg, i)
            if ok and type(text) == "string" and not Secret(text) then out[#out + 1] = Plain(text) end
        end
    end
    return table.concat(out, "\n")
end
function addon.ChatTabText(id) return TabText2(id or current) end

-- the editor for one tab: its name and what it shows
local editor
local function Refill(spec)
    local lg = logs[spec.id]
    if not lg then return end
end

EditTab = function(spec)
    if not editor then
        editor = CreateFrame("Frame", "GabbyTabEditor", UIParent)
        editor:SetSize(330, 380)
        editor:SetPoint("CENTER")
        editor:SetFrameStrata("DIALOG")
        editor:SetMovable(true)
        editor:EnableMouse(true)
        editor:RegisterForDrag("LeftButton")
        editor:SetScript("OnDragStart", function(self) self:StartMoving() end)
        editor:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        editor.plate = Plate(editor, 16)
        local t = editor:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOPLEFT", 16, -12)
        t:SetText("Tab")
        local nameBox = CreateFrame("EditBox", "GabbyTabName", editor, "InputBoxTemplate")
        nameBox:SetPoint("TOPLEFT", 22, -38)
        nameBox:SetSize(200, 22)
        nameBox:SetAutoFocus(false)
        nameBox:SetMaxLetters(14)
        editor.nameBox = nameBox
        local note = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        note:SetPoint("TOPLEFT", 16, -70)
        note:SetText("Show these in the tab (new lines only):")
        editor.note = note
        editor.checks = {}
        for i, src in ipairs(SOURCES) do
            local c = CreateFrame("CheckButton", nil, editor, "UICheckButtonTemplate")
            c:SetPoint("TOPLEFT", 14, -86 - (i - 1) * 24)
            c:SetSize(24, 24)
            if EverydayKit and EverydayKit.Tick then EverydayKit.Tick(c) end   -- a glass switch, not a tick box
            local fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("LEFT", c, "RIGHT", 2, 0)
            fs:SetText(src.name)
            c.key = src.key
            editor.checks[i] = c
        end
        local done = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        done:SetSize(80, 22)
        done:SetPoint("BOTTOMRIGHT", -14, 12)
        done:SetText("Done")
        editor.done = done
        local remove = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        remove:SetSize(80, 22)
        remove:SetPoint("BOTTOMLEFT", 14, 12)
        remove:SetText("Remove")
        editor.remove = remove
    end
    local box2 = editor
    box2.nameBox:SetText(spec.name or "")
    for i, c in ipairs(box2.checks) do
        c:SetChecked(spec.src and spec.src[c.key] and true or false)
        c:SetShown(not spec.all)
    end
    box2.note:SetShown(not spec.all)
    box2.remove:SetShown(not spec.all)
    box2.done:SetScript("OnClick", function()
        local name = (box2.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if name ~= "" then spec.name = name end
        if not spec.all then
            spec.src = {}
            for _, c in ipairs(box2.checks) do if c:GetChecked() then spec.src[c.key] = true end end
        end
        box2:Hide()
        BuildTabs()
    end)
    box2.remove:SetScript("OnClick", function()
        local list = TabList()
        for i, s in ipairs(list) do if s.id == spec.id then table.remove(list, i) break end end
        if logs[spec.id] then logs[spec.id]:Hide() end
        Unpop(spec.id)
        if current == spec.id then current = "all" end
        box2:Hide()
        BuildTabs()
    end)
    box2:Show()
end

local function NewTab()
    local db = DB()
    local list = TabList()
    if #list >= 12 then Print(L("that is enough tabs (12)")); return end
    db.cbNext = (db.cbNext or 0) + 1
    local spec = { id = "c" .. db.cbNext, name = "New tab", src = {} }
    list[#list + 1] = spec
    BuildTabs()
    EditTab(spec)
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------
local function TabButton(i)
    local tab = tabBtns[i]
    if tab then return tab end
    tab = CreateFrame("Button", "GabbyChatTab" .. i, box)
    tab:SetSize(86, TabHeight())
    tab:SetFrameLevel(7)
    tab.plate = Plate(tab, math.floor(TabHeight() / 2))
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    TabFont(tab.label)
    tab.label:SetPoint("CENTER")
    tab.unread = 0
    tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tab:SetScript("OnClick", function(self, button)
        local spec = state[self] and state[self].spec
        if not spec then return end
        if button == "RightButton" then
            local entries = { { "Change this tab...", function() EditTab(spec) end } }
            if pops[spec.id] then
                entries[#entries + 1] = { "Put it back in the window", function() Unpop(spec.id) end }
            else
                entries[#entries + 1] = { "Pop out into its own window", function() Pop(spec.id) end }
            end
            if not spec.all then
                entries[#entries + 1] = { "Turn this tab off", function() addon.ChatTabSet(spec.id, false) end }
                entries[#entries + 1] = { "Remove this tab", function() EditTab(spec); if editor and editor.remove then editor.remove:Click() end end }
            end
            ShowMenu(self, entries)
        else
            addon.ChatPick(spec.id)
            -- Guild and Party tabs speak there; every other tab (General, Trade, ...) goes back to Say
            if addon.ChatSetKind then
                addon.ChatSetKind((spec.id == "guild" or spec.id == "party") and spec.id:upper() or "SAY")
            end
        end
    end)
    Grabbable(tab)
    tabBtns[i] = tab
    return tab
end

Layout = function()
    if not box then return end
    local list = Active()
    local boxW = box:GetWidth() or WIDTH
    -- the chosen text size is used if the row fits; if not, the text shrinks (never below 10) until it does
    local size = TabSize()
    local function Needed(s)
        local total = 24 + (s + 16) + Wide(L("Copy"), 16, s) + Wide(L("Find"), 16, s) + 12
        for _, spec in ipairs(list) do total = total + Wide(L(spec.name), 16, s) + 4 end
        return total
    end
    while size > 10 and Needed(size) > boxW do size = size - 1 end
    fitted = size
    local h = size + 14
    for _, tab in ipairs(tabBtns) do TabFont(tab.label, size); tab:SetHeight(h) end
    for _, b in pairs({ plusBtn = plusBtn, findBtn = findBtn, copyBtn = copyBtn, latestBtn = latestBtn }) do TabFont(b.label, size); b:SetHeight(h) end
    plusBtn:SetWidth(size + 14)
    findBtn:SetWidth(Wide(L("Find"), 16, size)); copyBtn:SetWidth(Wide(L("Copy"), 16, size))
    if latestBtn then latestBtn:SetWidth(Wide("Latest", 22, size)) end
    local x = 12
    for i, spec in ipairs(list) do
        local tab = tabBtns[i]
        if tab then
            local w = Wide(L(spec.name), 16, size)
            tab:SetSize(w, h)
            tab:ClearAllPoints()
            tab:SetPoint("BOTTOMLEFT", box, "TOPLEFT", x, 4)
            x = x + w + 4
        end
    end
    plusBtn:ClearAllPoints()
    plusBtn:SetPoint("BOTTOMLEFT", box, "TOPLEFT", x, 4)
    plusBtn:SetShown(#TabList() < 12)
end

BuildTabs = function()
    local list = Active()
    tabs = {}
    for _, spec in ipairs(TabList()) do
        if spec.off then
            if logs[spec.id] then logs[spec.id]:Hide() end
            Unpop(spec.id)
        end
    end
    for i, spec in ipairs(list) do
        local tab = TabButton(i)
        state[tab] = { spec = spec }
        tab.unread = 0
        tab.log = LogFor(spec.id)
        tab:Show()
        tabs[spec.id] = tab
    end
    for i = #list + 1, #tabBtns do tabBtns[i]:Hide(); state[tabBtns[i]] = nil end
    if not tabs[current] then current = "all" end
    Layout()
    Paint()
end

function addon.ChatTabIsOn(id)
    for _, spec in ipairs(TabList()) do
        if spec.id == id then return not spec.off end
    end
    return false
end

-- turning a tab off takes away its button; its lines are still in General. Turning on a default tab that was removed puts it back.
function addon.ChatTabSet(id, on)
    local list = TabList()
    local found
    for _, spec in ipairs(list) do if spec.id == id then found = spec break end end
    if found then
        if found.all then return end
        found.off = (not on) or nil
    elseif on then
        local rank
        for i, d in ipairs(DEFAULT_TABS) do if d.id == id then rank = i; found = Copy(d) end end
        if not found then return end
        found.off = nil
        local at = #list + 1
        for i, spec in ipairs(list) do
            local r
            for j, d in ipairs(DEFAULT_TABS) do if d.id == spec.id then r = j end end
            if not r or r > rank then at = i break end
        end
        table.insert(list, at, found)
    end
    if running then BuildTabs() end
end

function addon.ChatResetTabs()
    local db = DB()
    db.cbTabs = nil
    for id, lg in pairs(logs) do lg:Hide() end
    for id in pairs(pops) do Unpop(id) end
    current = "all"
    if running then BuildTabs() end
end

--------------------------------------------------------------------------------
-- Find
--------------------------------------------------------------------------------
local function RunSearch()
    local q = (searchBox:GetText() or ""):lower()
    results:Clear()
    if q == "" then Paint(); return end
    local lg = tabs[current] and tabs[current].log
    local found = 0
    if lg and lg.GetNumMessages then
        for i = 1, lg:GetNumMessages() do
            local ok, text, r, g, b = pcall(lg.GetMessageInfo, lg, i)
            if ok and type(text) == "string" and not Secret(text) and Plain(text):lower():find(q, 1, true) then
                results:AddMessage(text, r, g, b)
                found = found + 1
            end
        end
    end
    if found == 0 then results:AddMessage("|cff9a9a9a" .. L("nothing found in this tab") .. "|r") end
    results:ScrollToBottom()
    Paint()
end

local function Search(on)
    searching = on and true or false
    if searching then
        searchBox:SetText("")
        searchBox:Show()
        searchBox:SetFocus()
    else
        searchBox:SetText("")
        searchBox:Hide()
        results:Clear()
    end
    for _, lg in pairs(logs) do PlaceLog(lg) end
    PlaceLog(results)
    Paint()
end

--------------------------------------------------------------------------------
-- Making the window
--------------------------------------------------------------------------------
local function SmallButton(name, text, w, fn)
    local b = CreateFrame("Button", name, box)
    b:SetSize(w, TabHeight())
    b:SetFrameLevel(7)
    b.plate = Plate(b, math.floor(TabHeight() / 2))
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    TabFont(b.label)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:SetScript("OnClick", fn)
    return b
end

local function Make()
    box = CreateFrame("Frame", "GabbyChat", UIParent)
    box:SetFrameStrata("LOW")
    box:SetFrameLevel(5)
    box:SetClampedToScreen(true)
    box:SetMovable(true)
    box:SetResizable(true)
    if box.SetResizeBounds then box:SetResizeBounds(330, 140, 900, 600) end
    box:EnableMouse(true)
    Grabbable(box)
    box.plate = Plate(box, 22)

    plusBtn = SmallButton("GabbyPlus", "+", PLUS_W - 4, NewTab)
    findBtn = SmallButton("GabbyFind", L("Find"), Wide(L("Find"), 22), function() Search(not searching) end)
    findBtn:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", -8, 4)
    copyBtn = SmallButton("GabbyCopyButton", L("Copy"), Wide(L("Copy"), 22), function() addon.CopyWindow(L("Gabby: ") .. ((tabs[current] and state[tabs[current]].spec.name) or ""), TabText2(current)) end)
    copyBtn:SetPoint("RIGHT", findBtn, "LEFT", -4, 0)

    BuildTabs()

    results = MakeLog("Results")
    PlaceLog(results)
    results:Hide()

    searchBox = CreateFrame("EditBox", "GabbySearch", box, "InputBoxTemplate")
    searchBox:SetPoint("TOPLEFT", box, "TOPLEFT", 20, -9)
    searchBox:SetPoint("TOPRIGHT", box, "TOPRIGHT", -34, -9)
    searchBox:SetHeight(22)
    searchBox:SetAutoFocus(false)
    searchBox:SetFrameLevel(9)
    searchBox:SetScript("OnTextChanged", function(_, user) if user then RunSearch() end end)
    searchBox:SetScript("OnEscapePressed", function() Search(false) end)
    searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    searchBox:Hide()

    latestBtn = CreateFrame("Button", "GabbyLatest", box)
    latestBtn:SetSize(Wide("Latest", 28), TabHeight())
    latestBtn:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -16, 50)
    latestBtn:SetFrameLevel(9)
    latestBtn.plate = Plate(latestBtn, math.floor(TabHeight() / 2))
    latestBtn.label = latestBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    TabFont(latestBtn.label)
    latestBtn.label:SetPoint("CENTER")
    latestBtn.label:SetText("Latest")
    latestBtn:SetScript("OnClick", function()
        local tab = tabs[current]
        if tab then tab.behind = 0; tab.log:ScrollToBottom() end
        latestBtn:Hide()
    end)
    latestBtn:Hide()

    editPill = CreateFrame("Frame", "GabbyChatType", box)
    editPill:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 10, 9)
    editPill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -10, 9)
    editPill:SetHeight(32)
    editPill:SetFrameLevel(7)
    editPill.plate = Plate(editPill, 16)
    editHint = editPill:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    editHint:SetPoint("LEFT", editPill, "LEFT", 16, 0)
    editHint:SetText(L("Press Enter to chat"))

    local grip = CreateFrame("Button", "GabbyChatGrip", box)
    grip:SetSize(16, 16)
    grip:SetPoint("TOPRIGHT", box, "TOPRIGHT", -5, -5)
    grip:SetFrameLevel(8)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    local art = grip:GetNormalTexture()
    if art then art:SetTexCoord(0, 1, 1, 0) end
    grip:SetScript("OnMouseDown", function() if not DB().chatLock then box:StartSizing("TOPRIGHT") end end)
    grip:SetScript("OnMouseUp", Remember)
    box.grip = grip
end

-- the settings that can change while it is up
local function Dress()
    local db = DB()
    local th = Theme()
    local alpha = db.chatAlpha or 0.92
    box.plate:SetAlpha(alpha)
    Colour(box.plate.rim, th.edge); Colour(box.plate.fill, th.fill, th.fillA)
    for _, p in ipairs({ editPill.plate, latestBtn.plate, plusBtn.plate, findBtn.plate, copyBtn.plate }) do
        Colour(p.rim, th.offRim); Colour(p.fill, th.off, th.fillA)
    end
    local size = db.chatTextSize or 13
    local function Size(lg)
        local path, _, flags
        if lg.GetFont then path, _, flags = lg:GetFont() end
        if path then lg:SetFont(path, size, flags) end
    end
    for _, lg in pairs(logs) do Size(lg) end
    Size(results)
    for _, pop in pairs(pops) do Size(pop.log) end
    if db.chatLock then box.grip:Hide() else box.grip:Show() end
    Layout()
    Paint()
end

function addon.ChatRefresh()
    if running then Dress() end
end

function addon.ChatScale(value)
    local db = DB()
    value = math.max(0.6, math.min(1.8, value or 1))
    local ratio = (db.chatScale or 1) / value
    local pos = db.chatPos or { 24, 36 }
    db.chatPos = { math.floor(pos[1] * ratio + 0.5), math.floor(pos[2] * ratio + 0.5) }
    db.chatScale = value ~= 1 and value or nil
    if running then Place() end
end

function addon.ChatReset()
    local db = DB()
    db.chatPos, db.chatSize, db.chatScale = nil, nil, nil
    if running then Place(); Layout() end
end

--------------------------------------------------------------------------------
-- The game's window gives way. Its edit box stays: typing, commands and whispers work as ever
--------------------------------------------------------------------------------
local function PutAway(f)
    if f and f.SetParent then
        if securecallfunction then securecallfunction(f.SetParent, f, hidden) else f:SetParent(hidden) end
    end
end

local function TakeEditBox()
    local eb = _G.ChatFrame1EditBox or (_G.ChatFrame1 and _G.ChatFrame1.editBox)
    if not eb then return end
    editBox = eb
    if eb.SetIgnoreParentAlpha then eb:SetIgnoreParentAlpha(true) end
    eb:SetFrameStrata("MEDIUM")
    local seating = false
    local function Seat()
        if seating then return end
        seating = true
        eb:ClearAllPoints()
        eb:SetPoint("TOPLEFT", editPill, "TOPLEFT", 94, 0)
        eb:SetPoint("BOTTOMRIGHT", editPill, "BOTTOMRIGHT", -4, 0)
        seating = false
    end
    -- a small dropdown at the left of the input box: the channel you are typing in, with its colour; pick another to switch
    local KINDS = {
        { "SAY", "Say" }, { "YELL", "Yell" }, { "PARTY", "Party", function() return IsInGroup and IsInGroup() end },
        { "RAID", "Raid", function() return IsInRaid and IsInRaid() end },
        { "INSTANCE_CHAT", "Instance", function() return IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) end },
        { "GUILD", "Guild", function() return IsInGuild and IsInGuild() end },
        { "OFFICER", "Officer", function() return IsInGuild and IsInGuild() end },
    }
    local function KindName(t)
        for _, k in ipairs(KINDS) do if k[1] == t then return k[2] end end
        t = t or "SAY"
        return t:sub(1, 1) .. t:sub(2):lower():gsub("_chat", "")
    end
    local function KindRGB(t)
        local i = _G.ChatTypeInfo and _G.ChatTypeInfo[t]
        if i and type(i.r) == "number" then return i.r, i.g, i.b end
        return 1, 1, 1
    end
    local function Chip(t)
        local r, g, b = KindRGB(t)
        return string.format("|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t", r * 255, g * 255, b * 255)
    end
    local kindBtn = CreateFrame("Button", "GabbyKindButton", editPill)
    kindBtn:SetSize(84, 24)
    kindBtn:SetPoint("LEFT", editPill, "LEFT", 6, 0)
    kindBtn:SetFrameLevel(editPill:GetFrameLevel() + 6)
    kindBtn.text = kindBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    kindBtn.text:SetPoint("LEFT", 2, 0)
    kindBtn.arrow = kindBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    kindBtn.arrow:SetPoint("RIGHT", -2, 0); kindBtn.arrow:SetText("v")
    local function Refresh()
        local t = eb.GetAttribute and eb:GetAttribute("chatType") or "SAY"
        local r, g, b = KindRGB(t)
        kindBtn.text:SetText(Chip(t) .. " " .. KindName(t))
        kindBtn.text:SetTextColor(r, g, b)
        if eb.HasFocus and eb:HasFocus() then
            for _, k in ipairs(KINDS) do if k[1] == t and t ~= "YELL" then DB().chatKind = t end end
        end
    end
    local function Pick(t, quiet)
        eb:SetAttribute("chatType", t); eb:SetAttribute("stickyType", t)
        if t ~= "YELL" then DB().chatKind = t end        -- yell is one-off, never the remembered channel
        if _G.ChatEdit_UpdateHeader then pcall(ChatEdit_UpdateHeader, eb) end
        Refresh()
        if not quiet then eb:SetFocus() end
    end
    -- a Guild or Party tab sets the box to that channel (only when you can speak there)
    function addon.ChatSetKind(t)
        for _, k in ipairs(KINDS) do
            if k[1] == t then
                local ok, can = pcall(k[3] or function() return true end)
                -- a channel you cannot speak in (Party when you are not in a group) drops back to Say, so the box is never left on the last one
                if ok and can then Pick(t, true) else Pick("SAY", true) end
                return
            end
        end
    end
    kindBtn:SetScript("OnClick", function(self)
        if not (_G.MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            for _, k in ipairs(KINDS) do
                local ok, can = pcall(k[3] or function() return true end)
                if ok and can then
                    local r, g, b = KindRGB(k[1])
                    root:CreateButton(string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) .. Chip(k[1]) .. " " .. k[2] .. "|r", function() Pick(k[1]) end)
                end
            end
        end)
    end)
    kindBtn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L("Where you are typing"), 1, 1, 1)
        GameTooltip:AddLine(L("Click to pick Say, Party, Guild and the rest. The box remembers your last pick."), 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    kindBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    editHint:ClearAllPoints(); editHint:SetPoint("LEFT", editPill, "LEFT", 98, 0)
    -- the box starts on the channel you used last
    local saved = DB().chatKind
    if saved == "YELL" then saved = nil; DB().chatKind = nil end
    if saved and DB().chatSticky ~= false then eb:SetAttribute("chatType", saved); eb:SetAttribute("stickyType", saved) end
    Refresh()
    if hooksecurefunc and _G.ChatEdit_UpdateHeader then hooksecurefunc("ChatEdit_UpdateHeader", function(e) if e == eb then Refresh() end end) end
    if eb.HookScript then eb:HookScript("OnEditFocusGained", Refresh); eb:HookScript("OnEditFocusLost", Refresh) end
    Seat()
    if hooksecurefunc then hooksecurefunc(eb, "SetPoint", Seat) end
    if eb.GetRegions then
        for _, region in ipairs({ eb:GetRegions() }) do
            if region.GetObjectType and region:GetObjectType() == "Texture" then region:SetAlpha(0) end
        end
    end
    if eb.HookScript then
        eb:HookScript("OnEditFocusGained", function() editHint:Hide() end)
        eb:HookScript("OnEditFocusLost", function() editHint:Show() end)
        eb:HookScript("OnTextChanged", function(self, user) if user then pcall(MarksOut, self) end end)
    end
end

local function HideGameChat()
    local chat = _G.ChatFrame1
    hidden = CreateFrame("Frame", "GabbyChatHidden", UIParent)
    hidden:Hide()
    -- the game shows some of these again by itself (its chat menu button, the little speech bubble, comes back on mouse-over
    -- and when the window is arranged), so each is hidden, made see-through and told to hide whenever it is shown
    local function Banish(f)
        if not f then return end
        PutAway(f)
        if f.Hide then pcall(f.Hide, f) end
        if f.SetAlpha then pcall(f.SetAlpha, f, 0) end
        if f.EnableMouse then pcall(f.EnableMouse, f, false) end
        if hooksecurefunc then
            if f.Show then hooksecurefunc(f, "Show", function(self) pcall(self.Hide, self) end) end
            if f.SetAlpha then
                local setting = false
                hooksecurefunc(f, "SetAlpha", function(self, a)
                    if setting or a == 0 then return end
                    setting = true; pcall(self.SetAlpha, self, 0); setting = false
                end)
            end
        end
    end
    for _, name in ipairs({ "GeneralDockManager", "ChatFrame1Tab", "ChatFrame1ButtonFrame", "ChatFrameMenuButton",
        "ChatFrameChannelButton", "QuickJoinToastButton", "ChatFrame1ResizeButton", "ChatFrameToggleVoiceDeafenButton",
        "ChatFrameToggleVoiceMuteButton", "ChatFrame1ButtonFrameMinimizeButton", "ChatFrame1ButtonFrameUpButton",
        "ChatFrame1ButtonFrameDownButton", "ChatFrame1ButtonFrameBottomButton" }) do
        Banish(_G[name])
    end
    Banish(chat.ScrollBar)
    Banish(chat.ScrollToBottomButton)
    -- OneForAll's own "hide chat" button (a speech bubble left of the chat) has no use with Gabby's window, which fades by
    -- itself; it is made after login, so it is looked for now and again
    local others = { "OneForAllChatHideButton" }
    local function Others()
        for i = #others, 1, -1 do
            local f = _G[others[i]]
            if f then Banish(f); table.remove(others, i) end
        end
    end
    Others()
    if C_Timer and C_Timer.After and #others > 0 then
        for _, s in ipairs({ 1, 3, 8 }) do C_Timer.After(s, Others) end
    end
    local fading = false
    local function Unseen()
        if fading then return end
        fading = true
        chat:SetAlpha(0)
        fading = false
    end
    Unseen()
    if hooksecurefunc then hooksecurefunc(chat, "SetAlpha", Unseen) end
    chat:EnableMouse(false)
    chat:EnableMouseWheel(false)
    if chat.SetHyperlinksEnabled then chat:SetHyperlinksEnabled(false) end
end

--------------------------------------------------------------------------------
-- Starting
--------------------------------------------------------------------------------
local RIVALS = { "Prat-3.0", "Chattynator", "ElvUI", "Glass", "ls_Glass" }
local function Rival()
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return nil end
    for _, name in ipairs(RIVALS) do
        if C_AddOns.IsAddOnLoaded(name) then return name end
    end
end

local function BringBack()
    local db = DB()
    local list = db.chatKeep ~= false and type(db.chatKept) == "table" and db.chatKept[Mine()]
    if not list or #list == 0 then return end
    for _, line in ipairs(list) do
        Receive(line[1], line[2], line[3], line[4], nil, true, line[5] or "")
    end
    tabs.all.log:AddMessage("|cff9a9a9a" .. L("--- earlier ---") .. "|r")
end

local function Start()
    local db = DB()
    local chat = _G.ChatFrame1
    if running or not (db and db.chat and chat and hooksecurefunc) then return end
    local other = Rival()
    if other then
        Print(string.format(L("Gabby is staying out of the way while %s is on."), other))
        return
    end
    Make()
    running = true
    Place()
    Dress()
    Paint()
    pcall(BringBack)
    box:SetScript("OnUpdate", Tick)
    -- what is already on the screen comes along
    if chat.GetNumMessages then
        for i = 1, chat:GetNumMessages() do
            pcall(function()
                local text, r, g, b, id = chat:GetMessageInfo(i)
                Receive(text, r, g, b, id, true)
            end)
        end
    end
    hooksecurefunc(chat, "AddMessage", function(_, text, r, g, b, id)
        pcall(Receive, text, r, g, b, id)
    end)
    HideGameChat()
    TakeEditBox()
    Place()
    if type(db.cbPop) == "table" then
        for id in pairs(db.cbPop) do
            if TabSpec(id) then Pop(id) else db.cbPop[id] = nil end
        end
    end
end

function addon.ChatEnable(on)
    DB().chat = on and true or nil
    if on then
        Start()
    elseif running then
        Print(L("type /reload to get the game's own chat back"))
    end
end

function addon.ChatRunning() return running end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
for event in pairs(HEARD) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event, msg, sender, ...)
    if event == "PLAYER_REGEN_DISABLED" then inCombat = true; return end
    if event == "PLAYER_REGEN_ENABLED" then inCombat = false; return end
    if event ~= "PLAYER_LOGIN" then
        local guid = select(10, ...)
        local short = Short(sender)
        if short and type(guid) == "string" and not Secret(guid) and not Secret(sender) then seen[short] = { guid = guid } end
        pcall(addon.ChatHeard, event, msg, sender)
        return
    end
    -- a moment later, so the settings are in and the game's chat windows are set out
    if C_Timer and C_Timer.After then C_Timer.After(1, Start) else Start() end
end)

-- reached the end of the file without an error
do addon.loaded = addon.loaded or {}; addon.loaded["Window.lua"] = true end
