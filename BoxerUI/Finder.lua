-- BoxerUI's group finder: the game's own listings (C_LFGList) in a glass window, with the chatter that goes with finding
-- a group kept in a panel of its own. Those whispers are not saved, and Heyo leaves them out of your messages.
--   /boxer find
local ADDON, ns = ...
local B = ns.B
local F = {}
B.Finder = F

local W, SIDE, H, ROWS, ROWH = 900, 300, 660, 5, 82
local ROLES = { { key = "TANK", short = "Tank" }, { key = "HEALER", short = "Healer" }, { key = "DAMAGER", short = "DPS" } }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local KEEP_NAMES = 6 * 3600     -- how long a group-finder name is remembered

F.filter = { text = "", min = nil, max = nil, classes = {}, needs = {}, players = false }
F.results, F.shown, F.offset = {}, {}, 0
F.chats, F.order, F.current, F.unread = {}, {}, nil, 0

-- in a dungeon some of what the game hands over is "secret": an addon may hold it but not look at it
local function Plain(v, kind)
    if issecretvalue and issecretvalue(v) then return nil end
    if kind and type(v) ~= kind then return nil end
    return v
end

--------------------------------------------------------------------------------
-- listings
--------------------------------------------------------------------------------
local function Member(info)
    info = Plain(info, "table")
    if not info then return nil end
    local lfg = Plain(info.lfgRoles, "table")
    local roles = {}
    if lfg then
        roles.TANK, roles.HEALER, roles.DAMAGER = Plain(lfg.tank) == true, Plain(lfg.healer) == true, Plain(lfg.dps) == true
    end
    local assigned = Plain(info.assignedRole, "string")
    if assigned then roles[assigned] = true end
    local area = Plain(info.areaName, "string")
    return { name = Plain(info.name, "string"), class = Plain(info.classFilename, "string"), level = Plain(info.level, "number"),
             area = area ~= "" and area or nil, leader = Plain(info.isLeader) == true, roles = roles }
end

local function ActivityName(id)
    local info = C_LFGList and C_LFGList.GetActivityInfoTable and Plain(C_LFGList.GetActivityInfoTable(id), "table")
    return info and (Plain(info.fullName, "string") or Plain(info.shortName, "string")) or nil
end

function F.Read(id)
    local info = C_LFGList and C_LFGList.GetSearchResultInfo and Plain(C_LFGList.GetSearchResultInfo(id), "table")
    if not info or Plain(info.isDelisted) == true or Plain(info.hasSelf) == true then return nil end
    local e = { id = id, count = Plain(info.numMembers, "number") or 1, comment = Plain(info.comment, "string") or "",
                name = Plain(info.leaderName, "string"), members = {}, counts = {}, open = {} }
    e.group = e.count > 1
    e.age = Plain(info.age, "number")
    local acts, names = Plain(info.activityIDs, "table") or {}, {}
    if #acts == 0 and Plain(info.activityID, "number") then acts = { info.activityID } end
    for _, a in ipairs(acts) do
        local n = Plain(a, "number") and ActivityName(a)
        if n then names[#names + 1] = n end
    end
    e.activity = names[1] or "Group"
    e.more = math.max(0, #names - 1)
    e.allActivities = table.concat(names, " ")
    for i = 1, e.count do
        local m = Member(C_LFGList.GetSearchResultPlayerInfo and C_LFGList.GetSearchResultPlayerInfo(id, i))
        if m then
            e.members[#e.members + 1] = m
            if m.leader or (e.name and m.name == e.name) then e.leader = m end
        end
    end
    if not e.leader and C_LFGList.GetSearchResultLeaderInfo then e.leader = Member(C_LFGList.GetSearchResultLeaderInfo(id)) end
    e.leader = e.leader or e.members[1]
    e.name = e.name or (e.leader and e.leader.name)
    if not e.name or e.name == "" then return nil end
    local counts = e.group and C_LFGList.GetSearchResultMemberCounts and Plain(C_LFGList.GetSearchResultMemberCounts(id), "table")
    if counts then
        for _, r in ipairs(ROLES) do
            e.counts[r.key] = Plain(counts[r.key], "number")
            e.open[r.key] = Plain(counts[r.key .. "_REMAINING"], "number")
        end
    end
    return e
end

-- does a listing get past the filters? Groups and lone players are two different lists.
function F.Passes(e, f)
    f = f or F.filter
    if (not e.group) ~= (f.players and true or false) then return false end
    local text = (f.text or ""):lower()
    if text ~= "" and not (e.allActivities .. " " .. e.comment .. " " .. e.name):lower():find(text, 1, true) then return false end
    local level = e.leader and e.leader.level
    if level and ((f.min and level < f.min) or (f.max and level > f.max)) then return false end
    if next(f.classes) then
        local has = false
        for _, m in ipairs(e.members) do if m.class and f.classes[m.class] then has = true end end
        if e.leader and f.classes[e.leader.class or ""] then has = true end
        if not has then return false end
    end
    if next(f.needs) then
        -- a group: it still has room for that role. A player: they play that role.
        local ok = false
        for role in pairs(f.needs) do
            if e.group then
                if (e.open[role] or 1) > 0 then ok = true end
            elseif e.leader and e.leader.roles[role] then ok = true end
        end
        if not ok then return false end
    end
    return true
end

function F.Refilter()
    wipe(F.shown)
    for _, e in ipairs(F.results) do if F.Passes(e) then F.shown[#F.shown + 1] = e end end
    F.offset = math.max(0, math.min(F.offset, #F.shown - ROWS))
    F.Render()
end

function F.ReadResults()
    local get = C_LFGList and (C_LFGList.GetFilteredSearchResults or C_LFGList.GetSearchResults)
    if not get then return end
    local _, ids = get()
    ids = Plain(ids, "table") or {}
    wipe(F.results)
    for _, id in ipairs(ids) do
        local ok, e = pcall(F.Read, id)
        if ok and e then F.results[#F.results + 1] = e end
    end
    F.searching = false
    F.Refilter()
end

function F.Categories()
    local out = {}
    if not (C_LFGList and C_LFGList.GetAvailableCategories) then return out end
    for _, id in ipairs(C_LFGList.GetAvailableCategories() or {}) do
        local name
        if C_LFGList.GetLfgCategoryInfo then
            local info = C_LFGList.GetLfgCategoryInfo(id)
            name = info and info.name
        end
        if not name and C_LFGList.GetCategoryInfo then name = C_LFGList.GetCategoryInfo(id) end
        if name then out[#out + 1] = { id = id, name = name } end
    end
    return out
end

-- the game only lets a search happen straight from a click, so this is only ever called by the buttons
function F.Search()
    if not (C_LFGList and C_LFGList.Search and F.category) then return false end
    if InCombatLockdown and InCombatLockdown() then F.Say("Not in a fight.") return false end
    local now = GetTime()
    if F.lastSearch and now - F.lastSearch < 3 then F.Say("Give it a few seconds between searches.") return false end
    F.lastSearch = now
    local ids = C_LFGList.GetAvailableActivities and C_LFGList.GetAvailableActivities(F.category) or nil
    local ok = pcall(C_LFGList.Search, F.category, 0, 0, nil, false, nil, ids)
    F.searching = ok
    F.Say(ok and "Searching..." or "The game would not search. Try its own window (the I key).")
    return ok
end

--------------------------------------------------------------------------------
-- the chatter that goes with it
--------------------------------------------------------------------------------
function F.Key(name)
    if Ambiguate then name = Ambiguate(name, "none") end
    return name:lower()
end

local function Names()
    local d = B.DB()
    d.finderNames = d.finderNames or {}
    return d.finderNames
end

function F.Mark(name) Names()[F.Key(name)] = time() end
function F.Unmark(name) Names()[F.Key(name)] = nil end
function F.Marked(name)
    local at = Names()[F.Key(name)]
    return at ~= nil and time() - at < KEEP_NAMES
end

local function Listed()
    return C_LFGList and C_LFGList.HasActiveEntryInfo and Plain(C_LFGList.HasActiveEntryInfo()) == true
end

local function Friend(name)
    return C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(name) ~= nil
end

-- Heyo asks this: is this whisper group-finder chatter, to be left out of the saved messages?
-- Someone you already have a conversation with stays in Heyo.
function B.FinderChat(name, hasHistory, incoming)
    name = Plain(name, "string")
    if not name or hasHistory then return false end
    if F.Marked(name) then return true end
    -- a stranger whispering while your group is listed
    if incoming and Listed() and not Friend(name) then F.Mark(name) return true end
    return false
end
BoxerUIFinderChat = B.FinderChat

local function Chat(name)
    local key = F.Key(name)
    local c = F.chats[key]
    if not c then
        c = { key = key, name = name, lines = {} }
        F.chats[key] = c
        table.insert(F.order, 1, key)
    end
    return c
end

function F.Heard(text, name, incoming)
    text, name = Plain(text, "string"), Plain(name, "string")
    if not (text and name) then return false end
    local history = HeyoHasChat and HeyoHasChat(name)
    if not (F.Marked(name) or B.FinderChat(name, history, incoming)) then return false end
    local c = Chat(name)
    c.lines[#c.lines + 1] = { text = text, mine = not incoming }
    if #c.lines > 100 then table.remove(c.lines, 1) end
    F.current = F.current or c.key
    if incoming then
        if not (F.frame and F.frame:IsShown() and F.side and F.side:IsShown() and F.current == c.key) then
            c.unread = (c.unread or 0) + 1
            B.Print("group finder whisper from " .. c.name .. " (/boxer find)")
        end
        if PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
    end
    F.RenderChat()
    return true
end

function F.Say(text) if F.status then F.status:SetText(text) end end

function F.Send(text)
    local c = F.current and F.chats[F.current]
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if not c or text == "" then return false end
    F.Mark(c.name)
    return pcall(SendChatMessage, text, "WHISPER", nil, c.name)
end

-- open the panel on someone, with a line ready to send (Enter sends it: nothing goes out by itself)
function F.Talk(name, draft)
    F.Mark(name)
    local c = Chat(name)
    F.current, c.unread = c.key, nil
    F.ShowSide(true)
    F.RenderChat()
    if F.edit then
        F.edit:SetText(draft or "")
        F.edit:SetFocus()
    end
end

function F.AskText(e)
    local class = UnitClass and UnitClass("player") or ""
    return string.format("Hi! Level %d %s here, room for one more for %s?", UnitLevel and UnitLevel("player") or 0, class, e.activity)
end

function F.Invite(name)
    local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if invite then pcall(invite, name) end
end

-- where someone is: the listing sometimes says; otherwise ask /who and read the one line it prints
function F.Where(name)
    if not (C_FriendList and C_FriendList.SendWho) or (InCombatLockdown and InCombatLockdown()) then return end
    F.whoFor, F.whoAt = name, GetTime()
    if C_FriendList.SetWhoToUi then C_FriendList.SetWhoToUi(false) end
    C_FriendList.SendWho('n-"' .. name .. '"')
    F.Say("Looking for " .. name .. "...")
end

F.areas = {}
function F.WhoLine(msg)
    msg = Plain(msg, "string")
    if not (msg and F.whoFor and GetTime() - F.whoAt < 10) then return end
    if not msg:find("|Hplayer:" .. F.whoFor, 1, true) then return end
    local zone = msg:match(" %- ([^%-]+)$")
    if not zone then return end
    F.areas[F.Key(F.whoFor)] = zone
    F.Say(F.whoFor .. " is in " .. zone)
    F.whoFor = nil
    F.Render()
end

--------------------------------------------------------------------------------
-- the window
--------------------------------------------------------------------------------
local ICON = "Interface\\Icons\\"
local DOG = "Interface\\AddOns\\BoxerUI\\media\\icon"
local ROLE_TEX = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local ROLE_AT = { TANK = { 0, 19 / 64, 22 / 64, 41 / 64 }, HEALER = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 }, DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 } }
local CAT_ICONS = { { "dungeon", "INV_Misc_Key_10" }, { "raid", "INV_Crown_01" }, { "quest", "INV_Misc_Map_01" },
    { "battle", "Ability_DualWield" }, { "pvp", "Ability_DualWield" }, { "custom", "INV_Misc_Note_01" } }

local function Accent(k) return BoxerUIAccent[1] * k, BoxerUIAccent[2] * k, BoxerUIAccent[3] * k end

local function Glass(f, alpha)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.045 * BoxerUITint[1], 0.065 * BoxerUITint[2], 0.095 * BoxerUITint[3], alpha or 0.96)
    f:SetBackdropBorderColor(Accent(0.75))
end

-- the game's stock sizes are too small to read at a glance here
local function Bigger(t, by)
    pcall(function()
        local path, size, flags = t:GetFont()
        if path and size then t:SetFont(path, size + (by or 3), flags or "") end
    end)
    return t
end

local function Text(parent, font, x, y, width, justify)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("TOPLEFT", x, y)
    if width then t:SetWidth(width); t:SetWordWrap(false) end
    t:SetJustifyH(justify or "LEFT")
    return Bigger(t)
end

-- inside the window: the flat, thin-edged tiles of the main window's pages
local function Flat(f, alpha)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.06 * BoxerUITint[1], 0.08 * BoxerUITint[2], 0.12 * BoxerUITint[3], alpha or 1)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.55)
end

local function Title(t, by)
    Bigger(t, by or 4)
    t:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    return t
end

-- hovering says what a thing is. say() gives the heading and then any lines; no heading, no tooltip
local function Tip(f, say)
    f:SetScript("OnEnter", function(self)
        local got = { say() }
        if not (GameTooltip and got[1] and got[1] ~= "") then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(got[1], BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        for i = 2, #got do GameTooltip:AddLine(got[i], 0.9, 0.9, 0.9, true) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return f
end

-- words and pictures cannot be hovered themselves, so a clear pane goes over them
local function Hover(parent, over, say)
    local h = CreateFrame("Frame", nil, parent)
    h:SetAllPoints(over)
    h:EnableMouse(true)
    return Tip(h, say)
end

local function ClassName(c) return c and ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or (c:sub(1, 1) .. c:sub(2):lower())) end
local ROLE_NAME = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage dealer" }

local function Picture(parent, path, size, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetSize(size, size)
    t:SetTexture(path)
    return t
end

local function Button(parent, label, w, h, x, y, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h or 26)
    b:SetPoint("TOPLEFT", x, y)
    Flat(b)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    Bigger(b.text)
    function b:Lit(on)
        self.lit = on
        if on then self:SetBackdropColor(BoxerUIAccent[1] * 0.28, BoxerUIAccent[2] * 0.28, BoxerUIAccent[3] * 0.28, 1)
        else self:SetBackdropColor(0.06 * BoxerUITint[1], 0.08 * BoxerUITint[2], 0.12 * BoxerUITint[3], 1) end
        self:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], on and 1 or 0.55)
    end
    b:Lit(false)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetPoint("TOPLEFT", 3, -3); glow:SetPoint("BOTTOMRIGHT", -3, 3)
    glow:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.14)
    b:SetScript("OnClick", onClick)
    return b
end

local function Edit(parent, w, x, y, onChange, hint)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(w, 26)
    e:SetPoint("TOPLEFT", x, y)
    Flat(e)
    e:SetFontObject("GameFontHighlight")
    Bigger(e)
    e:SetTextInsets(10, 8, 0, 0)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    local ghost = e:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    ghost:SetPoint("LEFT", 10, 0)
    ghost:SetText(hint or "")
    Bigger(ghost)
    e:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        ghost:SetShown(t == "")
        if onChange then onChange(t) end
    end)
    return e
end

local function ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.85, 0.87, 0.9
end

local function RoleIcon(t, role)
    local c = ROLE_AT[role]
    t:SetTexture(ROLE_TEX)
    t:SetTexCoord(c[1], c[2], c[3], c[4])
end

-- the little role pictures on a card: bright ones are taken, dim ones are still open
function F.Slots(e)
    local out, total = {}, 0
    if not e.group then
        for _, r in ipairs(ROLES) do
            if e.leader and e.leader.roles[r.key] then out[#out + 1] = { role = r.key, taken = true } end
        end
        return out
    end
    for _, r in ipairs(ROLES) do total = total + (e.counts[r.key] or 0) + (e.open[r.key] or 0) end
    if total > 8 then return out, true end      -- a raid: numbers say it better
    for _, r in ipairs(ROLES) do
        for _ = 1, e.counts[r.key] or 0 do out[#out + 1] = { role = r.key, taken = true } end
        for _ = 1, e.open[r.key] or 0 do out[#out + 1] = { role = r.key, taken = false } end
    end
    return out
end

-- what a group is still after, in words: "1 tank, 1 healer, 2 DPS"; "" when it is full, nil when the game does not say
function F.Needs(e)
    local parts, known, total = {}, false, 0
    -- a raid's open numbers are only the game's leftovers: say who they have instead
    for _, r in ipairs(ROLES) do total = total + ((e.counts or {})[r.key] or 0) + (e.open[r.key] or 0) end
    if total > 8 then return nil end
    for _, r in ipairs(ROLES) do
        local n = e.open[r.key]
        if n then known = true end
        if n and n > 0 then parts[#parts + 1] = n .. " " .. (r.key == "DAMAGER" and "DPS" or r.short:lower()) end
    end
    if not known then return nil end
    return table.concat(parts, ", ")
end

local function Age(s)
    if not s then return "" end
    if s < 60 then return "just now" end
    if s < 3600 then return math.floor(s / 60) .. " min old" end
    return math.floor(s / 3600) .. " h old"
end

local function Row(i)
    local r = CreateFrame("Frame", nil, F.list, "BackdropTemplate")
    r:SetSize(W - 28, ROWH - 6)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROWH)
    Flat(r)
    r.stripe = r:CreateTexture(nil, "ARTWORK")
    r.stripe:SetPoint("TOPLEFT", 4, -4); r.stripe:SetPoint("BOTTOMLEFT", 4, 4); r.stripe:SetWidth(5)
    r.art = r:CreateTexture(nil, "ARTWORK")
    r.art:SetPoint("TOPLEFT", 12, -5)
    r.art:SetSize(150, ROWH - 16)
    r.title = Title(Text(r, "GameFontNormalLarge", 174, -10, 372), 1)
    r.who = Text(r, "GameFontHighlight", 174, -35, 372)
    r.note = Text(r, "GameFontDisable", 174, -55, 372)
    r.slots = {}
    for n = 1, 8 do
        local t = Picture(r, ROLE_TEX, 20)
        t:SetPoint("TOPLEFT", 610 + (n - 1) * 21, -9)
        r.slots[n] = t
        Hover(r, t, function()
            local e, s = r.entry, r.show and r.show[n]
            if not (e and s and t:IsShown()) then return end
            if e.group then return "Open spot: " .. ROLE_NAME[s.role], "This group still has room for one." end
            return ROLE_NAME[s.role], "A role they say they can play."
        end)
    end
    r.head = Text(r, "GameFontNormal", 556, -11, 52)
    r.roles = Text(r, "GameFontHighlight", 556, -34, 168)
    r.age = Text(r, "GameFontDisableSmall", 556, -55, 168)
    Hover(r, r.art, function() local e = r.entry
        if e then return e.activity, "Where they want to go." end end)
    Hover(r, r.title, function() local e = r.entry
        if e then return e.activity, e.more > 0 and ("Also listed for " .. e.more .. " more.") or "Where they want to go." end end)
    Hover(r, r.who, function() local e = r.entry
        if not e then return end
        local m = e.leader or {}
        local what = ((m.level and ("level " .. m.level .. " ") or "") .. (ClassName(m.class) or "")):gsub("%s+$", "")
        local area = m.area or F.areas[F.Key(e.name)]
        return e.name, e.group and "Leads this group. The colour is their class." or "Looking for a group. The colour is their class.",
            what ~= "" and what or nil, area and ("In " .. area) or nil end)
    Hover(r, r.note, function() local e = r.entry
        if e and e.comment ~= "" then return "Their note", e.comment end end)
    Hover(r, r.roles, function() local e = r.entry
        if not e then return end
        if not e.group then return "A lone pup", "The pictures above show what they can play." end
        return r.head:GetText() == "Has" and "Who they have" or "What this group needs", r.roles:GetText() end)
    Hover(r, r.age, function() local e = r.entry
        if e then return "How big and how old", r.age:GetText(), "Old listings are often already full or gone." end end)
    local bx = W - 28 - 144
    r.main = Button(r, "", 130, 28, bx, -10, function() local e = r.entry
        if not e then return end
        if e.group then F.Talk(e.name, F.AskText(e)) else F.Invite(e.name) end end)
    r.main:Lit(true)
    Tip(r.main, function() local e = r.entry
        if not e then return end
        if e.group then return "Ask to join", "Opens a chat with the leader, with your message already typed. Press Enter to send it." end
        return "Invite", "Invites them to your group." end)
    r.other = Button(r, "", 130, 24, bx, -42, function() local e = r.entry
        if not e then return end
        if e.group then F.Where(e.name) else F.Talk(e.name, "") end end)
    Tip(r.other, function() local e = r.entry
        if not e then return end
        if e.group then return "Where?", "Looks up which zone the leader is in." end
        return "Whisper", "Opens a chat with them here in the finder." end)
    return r
end

-- the dungeon's picture (the same ones the quest prep page uses). Listings write names their own way: "Deadmines",
-- "Scarlet Monastery - Library".
function F.Art(activity)
    if not (B.PrepArt and activity) then return nil end
    local base = activity:gsub("%s*%b()", ""):gsub("%s+%-%s+.*$", ""):gsub("^Lower ", ""):gsub("^Upper ", ""):gsub("^Stormwind Stockades?$", "Stockade")
    for _, name in ipairs({ activity, base, "The " .. base, (base:gsub("^The ", "")), (base:gsub(":.*$", "")) }) do
        local art, screen = B.PrepArt(name)
        if art then return art, screen end
    end
end

-- how many groups and how many players get past the other filters
function F.Tally()
    local groups, players = 0, 0
    local f = F.filter
    local probe = { text = f.text, min = f.min, max = f.max, classes = f.classes, needs = f.needs }
    for _, e in ipairs(F.results) do
        probe.players = not e.group
        if F.Passes(e, probe) then
            if e.group then groups = groups + 1 else players = players + 1 end
        end
    end
    return groups, players
end

-- the cards sit in a window that cuts them off at its top and bottom, and slide as whole cards, buttons and all.
-- F.offset is the card asked for, F.pos is how far down the list is drawn right now (in pixels). One spare card
-- fills the gap while they are on the move.
function F.Place(force)
    local top = math.floor(F.pos / ROWH)
    local frac = F.pos - top * ROWH
    for i = 1, ROWS + 1 do
        local r, e = F.rows[i], F.shown[top + i]
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, frac - (i - 1) * ROWH)
        if force or r.entry ~= e then F.Fill(r, e) end
        r:SetShown(e ~= nil and (i <= ROWS or frac > 0))
    end
    local n = #F.shown
    F.thumb:SetShown(n > ROWS)
    if n > ROWS then
        local tall = ROWS * ROWH - 6
        local size = math.max(30, tall * ROWS / n)
        F.thumb:SetHeight(size)
        F.thumb:ClearAllPoints()
        F.thumb:SetPoint("TOPLEFT", W - 11, -214 - (tall - size) * math.min(1, F.pos / ((n - ROWS) * ROWH)))
    end
end

function F.Scroll(d)
    F.offset = math.max(0, math.min(F.offset - d, #F.shown - ROWS))
    F.gliding = true
end

function F.Glide(dt)
    if not F.gliding then return end
    local goal = F.offset * ROWH
    F.pos = F.pos + (goal - F.pos) * math.min(1, (dt or 0) * 14)
    if math.abs(goal - F.pos) < 1 then F.pos, F.gliding = goal, false end
    F.Place()
end

function F.Fill(r, e)
    r.entry = e
    if e then
        local m = e.leader or { roles = {} }
        local cr, cg, cb = ClassColor(m.class)
        r.stripe:SetColorTexture(cr, cg, cb, 1)
        local art, screen = F.Art(e.activity)
        r.art:SetTexture(art or DOG)
        if not art then r.art:SetTexCoord(0, 1, 0.25, 0.7)
        elseif screen then r.art:SetTexCoord(0.04, 0.96, 0.32, 0.72)     -- loading screens are tall and framed: the middle band
        else r.art:SetTexCoord(0, 1, 0.15, 0.75) end
        r.art:SetAlpha(art and 1 or 0.3)
        r.title:SetText(e.activity .. (e.more > 0 and (" +" .. e.more) or ""))
        local area = m.area or F.areas[F.Key(e.name)]
        local where = area and (area == (GetZoneText and GetZoneText()) and (area .. " (here)") or area)
        r.who:SetText(string.format("|cff%02x%02x%02x%s|r", math.floor(cr * 255), math.floor(cg * 255), math.floor(cb * 255), e.name)
            .. (m.level and ("  ·  level " .. m.level) or "") .. (where and ("  ·  " .. where) or ""))
        r.note:SetText(e.comment ~= "" and ('"' .. e.comment .. '"') or "")
        -- a group: only the spots still open get a picture, and the words say the same. A player: what they play.
        local slots, raid = F.Slots(e)
        local show = {}
        for _, s in ipairs(slots) do
            if not (e.group and s.taken) then show[#show + 1] = s end
        end
        for n, t in ipairs(r.slots) do
            local s = show[n]
            if s then
                RoleIcon(t, s.role)
                t:Show()
            else
                t:Hide()
            end
        end
        r.show = show
        local needs = e.group and F.Needs(e)
        if not e.group then
            r.head:SetText("Plays")
            r.roles:SetText("Looking for a group")
        elseif needs == "" then
            r.head:SetText("Full")
            r.roles:SetText("No open spots")
        elseif needs then
            r.head:SetText("Needs")
            r.roles:SetText(needs)
        else
            -- the game did not say what is open: show who they have
            local parts = {}
            for _, role in ipairs(ROLES) do
                if e.counts[role.key] then parts[#parts + 1] = e.counts[role.key] .. " " .. (role.key == "DAMAGER" and "DPS" or role.short:lower()) end
            end
            r.head:SetText("Has")
            r.roles:SetText(table.concat(parts, ", "))
        end
        r.age:SetText((e.group and (e.count .. " in group") or "on their own") .. (e.age and ("  ·  " .. Age(e.age)) or ""))
        r.main.text:SetText(e.group and "Ask to join" or "Invite")
        r.other.text:SetText(e.group and "Where?" or "Whisper")
        r.other:SetShown(not e.group or not area)
    end
end

function F.Render()
    if not (F.frame and F.frame:IsShown()) then return end
    -- anything but the wheel (a new search, a filter, a tab) goes straight there
    if not F.gliding then F.pos = F.offset * ROWH end
    F.Place(true)
    local none = #F.shown == 0
    F.empty:SetShown(none)
    F.emptyDog:SetShown(none)
    F.empty:SetText(F.searching and "Sniffing around..." or (#F.results > 0 and "Nothing gets past the filters." or "Pick a hunting ground above and I'll go fetch."))
    F.count:SetText(not none and (#F.shown .. (F.filter.players and " players" or " groups") .. " sniffed out") or "")
    local groups, players = F.Tally()
    F.tabGroups.text:SetText(#F.results > 0 and ("Groups  " .. groups) or "Groups")
    F.tabPlayers.text:SetText(#F.results > 0 and ("Players  " .. players) or "Players")
    F.tabGroups:Lit(not F.filter.players)
    F.tabPlayers:Lit(F.filter.players)
end

function F.RenderChat()
    local unread = 0
    for _, c in pairs(F.chats) do unread = unread + (c.unread or 0) end
    F.unread = unread
    if not F.frame then return end
    F.whispers.text:SetText(unread > 0 and ("Whispers (" .. unread .. ")") or "Whispers")
    F.whispers:Lit(unread > 0 or F.side:IsShown())
    if not F.side:IsShown() then return end
    for i, b in ipairs(F.names) do
        local c = F.chats[F.order[i] or ""]
        if c then
            if c.key == F.current then c.unread = nil end
            b.key = c.key
            b.text:SetText(c.name .. (c.unread and ("  (" .. c.unread .. ")") or ""))
            b:Lit(c.key == F.current)
            b:Show()
        else
            b:Hide()
        end
    end
    F.log:Clear()
    local c = F.current and F.chats[F.current]
    if not c then
        F.log:AddMessage("Group finder whispers show here. They are not saved with your messages.", 0.6, 0.65, 0.72)
        return
    end
    for _, l in ipairs(c.lines) do
        if l.mine then F.log:AddMessage("You: " .. l.text, 0.75, 0.6, 0.9) else F.log:AddMessage(c.name .. ": " .. l.text, 1, 0.55, 1) end
    end
end

function F.ShowSide(on)
    if not F.frame then return end
    F.side:SetShown(on)
    F.frame:SetWidth(on and (W + SIDE) or W)
    F.RenderChat()
end

function F.Close(key)
    local c = F.chats[key or ""]
    if not c then return end
    F.chats[key] = nil
    for i, k in ipairs(F.order) do if k == key then table.remove(F.order, i) break end end
    F.current = F.order[1]
    F.RenderChat()
end

-- this one is worth keeping: from now on their whispers are ordinary ones, saved in Heyo
function F.KeepInHeyo()
    local c = F.current and F.chats[F.current]
    if not c then return end
    F.Unmark(c.name)
    local name = c.name
    F.Close(c.key)
    if SlashCmdList and SlashCmdList.HEYO then SlashCmdList.HEYO(name) end
end

local function BuildSide()
    local tall = H - 86
    local s = CreateFrame("Frame", nil, F.frame, "BackdropTemplate")
    F.side = s
    s:SetSize(SIDE - 12, tall)
    s:SetPoint("TOPLEFT", W, -74)
    Glass(s, 0.8)
    F.names = {}
    for i = 1, 4 do
        local b
        b = Button(s, "", SIDE - 28, 22, 8, -8 - (i - 1) * 24, function()
            F.current = b.key
            if F.chats[b.key] then F.chats[b.key].unread = nil end
            F.RenderChat()
        end)
        F.names[i] = b
        Tip(b, function() local c = b.key and F.chats[b.key]; if c then return c.name, "Click to read this chat." end end)
    end
    local log = CreateFrame("ScrollingMessageFrame", nil, s)
    log:SetPoint("TOPLEFT", 10, -112)
    log:SetPoint("BOTTOMRIGHT", -10, 66)
    log:SetFontObject("GameFontHighlight")
    pcall(log.SetFont, log, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 15, "")
    log:SetJustifyH("LEFT")
    log:SetFading(false)
    log:SetMaxLines(100)
    log:EnableMouseWheel(true)
    log:SetScript("OnMouseWheel", function(self, d) if d > 0 then self:ScrollUp() else self:ScrollDown() end end)
    F.log = log
    F.edit = Edit(s, SIDE - 28, 8, -(tall - 60), nil, "Type, then press Enter")
    F.edit:SetMaxLetters(255)
    F.edit:SetScript("OnEnterPressed", function(self)
        if F.Send(self:GetText()) then self:SetText("") end
        self:ClearFocus()
    end)
    local y = -(tall - 30)
    Tip(F.edit, function() return "Reply", "Type your message and press Enter to send it." end)
    Tip(Button(s, "Invite", 70, 22, 8, y, function() local c = F.chats[F.current or ""]; if c then F.Invite(c.name) end end),
        function() return "Invite", "Invites this person to your group." end)
    Tip(Button(s, "Keep in Heyo", 114, 22, 82, y, F.KeepInHeyo),
        function() return "Keep in Heyo", "Closes it here. From now on their whispers are saved in Heyo." end)
    Tip(Button(s, "Close chat", 80, 22, 200, y, function() F.Close(F.current) end),
        function() return "Close chat", "Clears this chat from the finder." end)
    s:Hide()
end

local function Line(f, y)
    local l = f:CreateTexture(nil, "ARTWORK")
    l:SetPoint("TOPLEFT", 6, y); l:SetPoint("TOPRIGHT", -6, y)
    l:SetHeight(1)
    l:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.35)
end

local function Build()
    if F.frame then return end
    local f = CreateFrame("Frame", "BoxerUIFinder", UIParent, "BackdropTemplate")
    F.frame = f
    f:SetSize(W, H)
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 110, -50)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Glass(f, 0.96)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    f.boxerSkinned = true
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIFinder") end
    -- closed half way through the walkthrough: it starts over next time
    f:SetScript("OnHide", function() if F.tour and F.tour:IsShown() then F.tour:Hide(); F.side:Hide(); f:SetWidth(W) end end)

    -- the header: the main window's banner (the round boxer, paw prints, the dog), its watermark and its close button
    local banner = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    banner:SetTexture("Interface\\AddOns\\BoxerUI\\media\\banner")
    banner:SetPoint("TOPLEFT", 4, -4); banner:SetSize(W - 8, 66)
    local mark = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    mark:SetTexture("Interface\\AddOns\\BoxerUI\\media\\watermark")
    mark:SetSize(170, 170); mark:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", W - 30, -(H - 44))
    mark:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.045)
    Line(f, -70)
    Title(Text(f, "GameFontNormalHuge", 98, -16), 6):SetText("Find a group")
    Text(f, "GameFontDisableSmall", 100, -46):SetText("The pack finder")
    local close = Button(f, "X", 24, 24, W - 36, -12, function() f:Hide() end)
    local warm = close:CreateTexture(nil, "HIGHLIGHT")
    warm:SetAllPoints(); warm:SetColorTexture(0.9, 0.25, 0.25, 0.5)
    Tip(close, function() return "Close", "Escape does it too." end)
    Tip(Button(f, "?", 24, 24, W - 64, -12, function() F.TourStep(1) end), function() return "Show me round", "Walks you through this window again." end)
    -- the hunting grounds: one big tile each
    F.cats = {}
    local list = F.Categories()
    local n = math.max(1, math.min(#list, 6))
    local tw = math.floor((W - 28 - (n - 1) * 8) / n)
    for i = 1, math.min(#list, 6) do
        local c = list[i]
        local b
        b = Button(f, c.name, tw, 56, 14 + (i - 1) * (tw + 8), -74, function()
            F.category = c.id
            for _, o in ipairs(F.cats) do o:Lit(o == b) end
            if F.Search() then wipe(F.results); wipe(F.shown) end
            F.Render()
        end)
        b.text:ClearAllPoints(); b.text:SetPoint("BOTTOM", 0, 8)
        local icon = "INV_Misc_GroupNeedMore"
        for _, pair in ipairs(CAT_ICONS) do
            if c.name:lower():find(pair[1], 1, true) then icon = pair[2] break end
        end
        local pic = Picture(b, ICON .. icon, 26, "OVERLAY")
        pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pic:SetPoint("TOP", 0, -6)
        b:Lit(F.category == c.id)
        Tip(b, function() return c.name, "Click to fetch every listing of this kind." end)
        F.cats[#F.cats + 1] = b
    end

    F.tabGroups = Button(f, "Groups", 100, 26, 14, -140, function() F.filter.players, F.offset = false, 0; F.Refilter() end)
    F.tabPlayers = Button(f, "Players", 100, 26, 118, -140, function() F.filter.players, F.offset = true, 0; F.Refilter() end)
    Tip(F.tabGroups, function() return "Groups", "Groups already running that may have room for you." end)
    Tip(F.tabPlayers, function() return "Players", "People on their own, looking for a group." end)
    Tip(Edit(f, 300, 232, -140, function(t) F.filter.text = t; F.Refilter() end, "Dungeon, note or leader"),
        function() return "Search", "Keeps only listings with these words in the dungeon, the note or the leader's name." end)
    Text(f, "GameFontDisable", 546, -147):SetText("Level")
    Tip(Edit(f, 40, 586, -140, function(t) F.filter.min = tonumber(t); F.Refilter() end),
        function() return "Lowest level", "Hides anyone below this level. Empty it to see everyone." end)
    Text(f, "GameFontDisable", 632, -147):SetText("to")
    Tip(Edit(f, 40, 650, -140, function(t) F.filter.max = tonumber(t); F.Refilter() end),
        function() return "Highest level", "Hides anyone above this level. Empty it to see everyone." end)
    Tip(Button(f, "Refresh", 100, 26, W - 114, -140, function() F.Search() end),
        function() return "Refresh", "Fetches the listings again." end)

    for i, class in ipairs(CLASSES) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(30, 30)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 34, -174)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints()
        t:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if c then t:SetTexCoord(c[1], c[2], c[3], c[4]) end
        t:SetAlpha(0.7)
        b:SetScript("OnClick", function()
            F.filter.classes[class] = not F.filter.classes[class] or nil
            t:SetAlpha(F.filter.classes[class] and 1 or 0.7)
            F.Refilter()
        end)
        Tip(b, function() return ClassName(class), "Click to show only listings with this class. Click again to stop." end)
    end
    Text(f, "GameFontDisable", 524, -182):SetText("Needs")
    for i, role in ipairs(ROLES) do
        local b
        b = Button(f, role.short, 92, 28, 592 + (i - 1) * 98, -174, function()
            F.filter.needs[role.key] = not F.filter.needs[role.key] or nil
            b:Lit(F.filter.needs[role.key])
            F.Refilter()
        end)
        b.text:ClearAllPoints(); b.text:SetPoint("CENTER", 10, 0)
        local pic = Picture(b, ROLE_TEX, 20, "OVERLAY")
        RoleIcon(pic, role.key)
        pic:SetPoint("LEFT", 8, 0)
        Tip(b, function() return "Needs: " .. ROLE_NAME[role.key], "Click to show only groups with this spot open. Click again to stop." end)
    end

    F.list = CreateFrame("Frame", nil, f)
    F.list:SetPoint("TOPLEFT", 14, -214)
    F.list:SetSize(W - 28, ROWS * ROWH - 6)
    if F.list.SetClipsChildren then F.list:SetClipsChildren(true) end
    F.list:SetScript("OnUpdate", function(_, dt) F.Glide(dt) end)
    F.thumb = f:CreateTexture(nil, "OVERLAY")
    F.thumb:SetWidth(4)
    F.thumb:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.8)
    F.pos = 0
    F.rows = {}
    for i = 1, ROWS + 1 do F.rows[i] = Row(i) end
    F.emptyDog = Picture(f, DOG, 96)
    F.emptyDog:SetPoint("TOP", f, "TOPLEFT", W / 2, -290)
    F.emptyDog:SetAlpha(0.6)
    F.empty = Text(f, "GameFontDisableLarge", 14, -402, W - 28, "CENTER")
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, d) F.Scroll(d) end)
    Line(f, -(H - 36))
    F.status = Text(f, "GameFontDisable", 16, -(H - 24), 420)
    F.count = Text(f, "GameFontDisable", W - 450, -(H - 24), 300, "RIGHT")
    F.whispers = Button(f, "Whispers", 120, 26, W - 134, -(H - 32), function() F.ShowSide(not F.side:IsShown()) end)
    Tip(F.whispers, function() return "Whispers", "Your group-finding chats, kept apart from your other messages." end)
    Hover(f, F.count, function() if F.count:GetText() then return "Found", "How many listings get past your filters. Scroll to see them all." end end)
    BuildSide()
    f:Hide()
end

--------------------------------------------------------------------------------
-- the walkthrough: shown the first time the window is opened, and again from the ? button
--------------------------------------------------------------------------------
-- box = { x, y, w, h } inside the window: what the step is about. card = { x, y }: where the words go.
-- point = which way the bouncing arrow faces, from the words to the glowing box.
F.TOUR = {
    { title = "WOOF! You found the pack finder!",
      text = "I'm your boxer, and I fetch groups. Sit, stay, and I'll walk you round every corner of this window. It takes about a minute. Press Next when you're ready, or Skip if you're an old dog who knows it all.",
      box = { 6, -6, W - 12, H - 12 }, card = { 250, -230 } },
    { title = "1. Pick your hunting ground",
      text = "Start HERE. Each button is a kind of group: dungeons, raids, quests and so on. Click one and I run out and sniff every listing in it. The lit one is what you're looking at. The game only lets me search when you click, so no fetching behind your back.",
      box = { 10, -70, W - 20, 64 }, card = { 250, -180 }, point = "up" },
    { title = "2. Groups or lone pups",
      text = "GROUPS are packs already running that may have room for you. PLAYERS are pups on their own, waiting for someone to take them for a walk. Building your own pack? Check Players. Want to join one? Check Groups.",
      box = { 10, -136, 212, 34 }, card = { 14, -216 }, point = "up" },
    { title = "3. Sniff out a name",
      text = "Type in FIND and I keep only the listings that mention it: a dungeon, a word in their note, or the leader's name. Put numbers in the LEVEL boxes to leave out pups that are too little or big dogs that are too big. Empty the boxes and everyone comes back.",
      box = { 228, -136, 462, 34 }, card = { 260, -216 }, point = "up" },
    { title = "4. The class faces",
      text = "Tap a face to see only listings with that class in them. Tap more than one and any of them will do. Bright means on, dim means off. Great for when you simply must have a priest to lick your wounds.",
      box = { 10, -170, 314, 38 }, card = { 14, -254 }, point = "up" },
    { title = "5. What the pack needs",
      text = "TANK, HEALER, DPS. On Groups it shows packs that still have room for that job, so light up the one YOU do. On Players it shows pups who play it, so light up the one you're MISSING.",
      box = { 540, -170, 348, 38 }, card = { 486, -254 }, point = "up" },
    { title = "6. A group card",
      text = "Gold line: where they're going. Under it: the leader in class colour, their level and how many are in. Then their note, and how many tanks, healers and DPS they have. ASK TO JOIN opens a whisper with the words already in the box. WHERE? asks the game which zone the leader is in.",
      box = { 10, -210, W - 20, 84 }, card = { 250, -340 }, point = "up" },
    { title = "7. A player card",
      text = "On the Players side the buttons change. INVITE throws them the ball: an invite to your group, straight away. WHISPER opens a chat first, if you like to sniff before you commit. The mouse wheel scrolls through everything I fetched.",
      box = { 10, -210, W - 20, 84 }, card = { 250, -340 }, point = "up" },
    { title = "8. Dig again",
      text = "REFRESH fetches the latest listings for the same hunting ground. Packs fill up fast, so give it a press now and then. Give me a few seconds between runs or I get dizzy.",
      box = { W - 118, -136, 108, 34 }, card = { 486, -216 }, point = "up" },
    { title = "9. Whispers live in their own kennel",
      text = "The WHISPERS button opens this side panel. A number means someone barked and you haven't read it. Group chatter stays HERE and is not saved with your Heyo messages, so your real conversations stay clean. A stranger who whispers while your group is listed lands here too.",
      box = { W, -74, SIDE - 10, H - 84 }, card = { 450, -200 }, point = "right", side = true },
    { title = "10. Bark back",
      text = "Pick a name at the top, type in the box at the bottom and press ENTER. Nothing is ever sent until you do. INVITE brings them into your group. KEEP IN HEYO makes a good dog a keeper: their messages get saved from then on. CLOSE CHAT buries that bone.",
      box = { W + 4, -588, SIDE - 18, 58 }, card = { 450, -400 }, point = "right", side = true },
    { title = "That's the whole yard!",
      text = "Drag the window anywhere. Escape or the x closes it. Come back from the gear menu under Group finder, or type /boxer find. Hold Shift on that menu entry for the game's own window. Forgot a trick? The ? button up top runs this walk again. Now go fetch yourself a group. WOOF!",
      box = { W - 66, -6, 62, 32 }, card = { 490, -82 }, point = "up" },
}

local function BuildTour()
    if F.tour then return end
    local t = CreateFrame("Frame", nil, F.frame)
    F.tour = t
    t:SetAllPoints()
    t:SetFrameLevel(F.frame:GetFrameLevel() + 30)
    t:EnableMouse(true)     -- nothing underneath gets clicked while we walk
    -- the glowing area: a bright gold edge with two softer rings around it and a faint wash inside
    local hi = CreateFrame("Frame", nil, t)
    t.hi = hi
    for i, a in ipairs({ 1, 0.5, 0.22 }) do
        local ring = CreateFrame("Frame", nil, hi, "BackdropTemplate")
        local out = (i - 1) * 3
        ring:SetPoint("TOPLEFT", -out, out); ring:SetPoint("BOTTOMRIGHT", out, -out)
        ring:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 3 })
        ring:SetBackdropBorderColor(1, 0.82, 0.25, a)
    end
    local wash = hi:CreateTexture(nil, "OVERLAY")
    wash:SetAllPoints()
    wash:SetColorTexture(1, 0.82, 0.25, 0.1)
    wash:SetBlendMode("ADD")
    -- the arrow: the game's own "next page" paw-pointer, turned to face the box and bouncing
    local arrow = CreateFrame("Frame", nil, t)
    arrow:SetSize(44, 44)
    arrow:SetFrameLevel(t:GetFrameLevel() + 6)
    arrow.tex = arrow:CreateTexture(nil, "OVERLAY")
    arrow.tex:SetAllPoints()
    arrow.tex:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    t.arrow = arrow
    local clock = 0
    t:SetScript("OnUpdate", function(_, dt)
        clock = clock + dt
        hi:SetAlpha(0.7 + 0.3 * math.sin(clock * 4))
        if t.at then
            local bob = 5 * math.sin(clock * 6)
            arrow:ClearAllPoints()
            arrow:SetPoint(t.at[1], F.frame, "TOPLEFT", t.at[2] + t.at[4] * bob, t.at[3] + t.at[5] * bob)
        end
    end)
    local card = CreateFrame("Frame", nil, t, "BackdropTemplate")
    card:SetSize(400, 250)
    card:SetFrameLevel(t:GetFrameLevel() + 5)
    Glass(card, 1)
    t.card = card
    local dog = card:CreateTexture(nil, "ARTWORK")
    dog:SetSize(34, 34); dog:SetPoint("TOPLEFT", 10, -10)
    dog:SetTexture("Interface\\AddOns\\BoxerUI\\media\\icon")
    t.title = Text(card, "GameFontNormal", 52, -18, 336)
    t.body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.body:SetPoint("TOPLEFT", 14, -54)
    t.body:SetWidth(372); t.body:SetJustifyH("LEFT"); t.body:SetJustifyV("TOP")
    t.body:SetWordWrap(true); t.body:SetSpacing(2)
    Bigger(t.body)
    t.page = Text(card, "GameFontDisableSmall", 14, -224)
    t.back = Button(card, "Back", 64, 26, 186, -216, function() F.TourStep(F.step - 1) end)
    Button(card, "Skip", 64, 26, 256, -216, function() F.TourEnd() end)
    t.next = Button(card, "Next", 64, 26, 326, -216, function() F.TourStep(F.step + 1) end)
    t.next:Lit(true)
end

function F.TourStep(n)
    if n > #F.TOUR then F.TourEnd() return end
    BuildTour()
    n = math.max(1, n)
    F.step = n
    local s, t = F.TOUR[n], F.tour
    if F.side:IsShown() ~= (s.side and true or false) then F.ShowSide(s.side and true or false) end
    t.hi:ClearAllPoints()
    t.hi:SetPoint("TOPLEFT", F.frame, "TOPLEFT", s.box[1], s.box[2])
    t.hi:SetSize(s.box[3], s.box[4])
    t.card:ClearAllPoints()
    t.card:SetPoint("TOPLEFT", F.frame, "TOPLEFT", s.card[1], s.card[2])
    -- where the arrow goes: just outside the box, on the side the words are
    local bx, by, bw, bh = s.box[1], s.box[2], s.box[3], s.box[4]
    if s.point == "up" then
        local x = math.max(s.card[1] + 24, math.min(bx + bw / 2, s.card[1] + 376))
        t.at = { "TOP", x, by - bh - 4, 0, 1 }
        t.arrow.tex:SetRotation(math.pi / 2)
    elseif s.point == "right" then
        local y = math.min(s.card[2] - 24, math.max(by - bh / 2, s.card[2] - 226))
        t.at = { "RIGHT", bx - 4, y, 1, 0 }
        t.arrow.tex:SetRotation(0)
    else
        t.at = nil
    end
    t.arrow:SetShown(t.at ~= nil)
    t.title:SetText(s.title)
    t.body:SetText(s.text)
    t.page:SetText(n .. " of " .. #F.TOUR)
    t.back:SetShown(n > 1)
    t.next.text:SetText(n == #F.TOUR and "Fetch!" or "Next")
    t:Show()
end

function F.TourEnd()
    if not F.tour then return end
    F.tour:Hide()
    F.ShowSide(false)
    B.DB().finderToured = true
end

function F.Toggle()
    Build()
    if F.frame:IsShown() then F.frame:Hide() return end
    F.frame:Show()
    F.Render()
    F.RenderChat()
    if not B.DB().finderToured then F.TourStep(1) end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_UPDATE_SEARCH_RESULTS", "LFG_LIST_SEARCH_FAILED",
    "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_SYSTEM" }) do
    pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "CHAT_MSG_WHISPER" then F.Heard(a1, a2, true)
    elseif event == "CHAT_MSG_WHISPER_INFORM" then F.Heard(a1, a2, false)
    elseif event == "CHAT_MSG_SYSTEM" then F.WhoLine(a1)
    elseif not (F.frame and F.frame:IsShown()) then return
    elseif event == "LFG_LIST_SEARCH_FAILED" then F.searching = false; F.Say("The search did not go through. Wait a moment and press Refresh."); F.Render()
    else F.Say(""); F.ReadResults() end
end)
