-- BoxerUI's friends list: your own groups, favorites, tags, nicknames, notes only you see, requests, sorting, quick filters
-- and search. It is our own window and only reads the game's lists, so nothing of the game's social window is touched.
-- Who, Guild, Ignore and Raid are pages of the same window, made in FriendsPanels.lua.
local ADDON, ns = ...
local B = ns.B

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function Plain(v) if v == nil or Secret(v) or v == "" then return nil end return v end
local function Trim(s) return (s or ""):match("^%s*(.-)%s*$") end

local function Data()
    local db = B.DB()
    db.friends = db.friends or {}
    local d = db.friends
    for _, key in ipairs({ "groups", "member", "nick", "note", "fav", "shut", "colour", "tags", "has", "seen", "ignoreNote", "tagStyle", "rules" }) do
        d[key] = d[key] or {}
    end
    return d
end
B.FriendsData = Data

B.FRIEND_SORTS = { { "status", "Status" }, { "name", "Name" }, { "level", "Level" }, { "zone", "Zone" }, { "class", "Class" }, { "game", "Game" },
    { "faction", "Faction" }, { "guild", "My guild first" }, { "realm", "Realm" } }
B.FRIEND_FILTERS = { { "all", "All" }, { "online", "Online" }, { "offline", "Offline" }, { "wow", "In WoW" }, { "bnet", "Battle.net" },
    { "recent", "Recently added" } }
B.FRIEND_NAMES = { { "nick", "Name (Character)" }, { "tag", "BattleTag (Character)" }, { "char", "Character only" }, { "name", "Name only" },
    { "custom", "My own format" } }
B.FRIEND_INFOS = { { "full", "Level, class, zone" }, { "zone", "Zone only" }, { "level", "Level only" }, { "classzone", "Class, zone" },
    { "game", "Game" }, { "off", "Nothing" }, { "custom", "My own format" } }
B.FRIEND_COLOURS = { { "Teal", 0.31, 0.82, 0.77 }, { "Blue", 0.35, 0.6, 1 }, { "Purple", 0.7, 0.5, 1 }, { "Pink", 1, 0.5, 0.75 },
    { "Red", 1, 0.35, 0.35 }, { "Orange", 1, 0.6, 0.2 }, { "Gold", 1, 0.82, 0.2 }, { "Green", 0.4, 0.9, 0.4 }, { "Silver", 0.75, 0.78, 0.85 } }

-- the class file name from the words a friend's class comes in
local classFiles
local function ClassFile(words)
    if not words then return nil end
    if not classFiles then
        classFiles = {}
        for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
            for file, name in pairs(t) do classFiles[name] = file end
        end
    end
    return classFiles[words]
end
B.FriendClassFile = ClassFile

-- everyone on both lists, as plain entries
function B.FriendsCollect()
    local out, seen = {}, {}
    local total = BNGetNumFriends and BNGetNumFriends() or 0
    for i = 1, total do
        local a = C_BattleNet and C_BattleNet.GetFriendAccountInfo and C_BattleNet.GetFriendAccountInfo(i)
        if a then
            local g = a.gameAccountInfo or {}
            local tag = Plain(a.battleTag)
            local game = Plain(g.clientProgram)
            local char = game == "WoW" and Plain(g.characterName) or nil
            if char then seen[char:lower()] = true end
            out[#out + 1] = {
                key = "bn:" .. (tag or tostring(a.bnetAccountID)), kind = "bnet", tag = tag and (tag:gsub("#.*$", "")), fullTag = tag,
                real = a.accountName, bnetID = a.bnetAccountID, gameID = g.gameAccountID,
                online = g.isOnline and true or false, afk = (a.isAFK or g.isGameAFK) and true or false,
                dnd = (a.isDND or g.isGameBusy) and true or false, game = g.isOnline and game or nil,
                char = char, level = char and tonumber(Plain(g.characterLevel)) or nil, className = char and Plain(g.className) or nil,
                classFile = char and ClassFile(Plain(g.className)) or nil, zone = char and Plain(g.areaName) or nil,
                realm = char and Plain(g.realmName) or nil, faction = char and Plain(g.factionName) or nil,
                rich = Plain(g.richPresence), said = Plain(a.note), last = Plain(a.lastOnlineTime), starred = a.isFavorite and true or false,
            }
        end
    end
    local list = C_FriendList
    for i = 1, (list and list.GetNumFriends and list.GetNumFriends() or 0) do
        local f = list.GetFriendInfoByIndex(i)
        local name = f and Plain(f.name)
        -- someone already listed through Battle.net is not listed twice
        if name and not (f.connected and seen[name:lower()]) then
            out[#out + 1] = {
                key = "wow:" .. name:lower(), kind = "wow", char = name, online = f.connected and true or false,
                afk = f.afk and true or false, dnd = f.dnd and true or false, game = f.connected and "WoW" or nil,
                level = f.connected and tonumber(f.level) or nil, className = f.connected and Plain(f.className) or nil,
                classFile = f.connected and ClassFile(Plain(f.className)) or nil, zone = f.connected and Plain(f.area) or nil,
                said = Plain(f.notes),
            }
        end
    end
    local mates = {}
    for i = 1, (GetNumGuildMembers and GetNumGuildMembers() or 0) do
        local name = Plain((GetGuildRosterInfo(i)))
        if name then mates[(name:gsub("%-$", "")):lower()] = true end
    end
    for _, e in ipairs(out) do e.guildmate = e.char and mates[e.char:lower()] or false end
    return out
end

-- what you call them, in the style picked. Streamer mode never shows a real name
function B.FriendName(e)
    local d = Data()
    local style, who = d.nameStyle or "nick", d.nick[e.key]
    if style == "char" and e.char then return e.char end
    if style == "custom" and d.nameFormat then
        local text = B.FriendsFormat(d.nameFormat, e)
        if text ~= "" then return text end
    end
    if not who then
        if e.kind == "wow" then return e.char end
        who = (style ~= "tag" and not d.streamer and e.real) or e.tag or "?"
    end
    if style ~= "name" and e.char and e.char ~= who then return who .. " (" .. e.char .. ")" end
    return who
end

local GAMES = { WoW = "World of Warcraft", App = "Battle.net app", BSAp = "Battle.net mobile" }
function B.FriendInfo(e)
    if not e.online then
        if e.last and time then
            local s = math.max(0, time() - e.last)
            local n, word = math.floor(s / 86400), "day"
            if s < 3600 then n, word = math.floor(s / 60), "minute" elseif s < 86400 then n, word = math.floor(s / 3600), "hour" end
            return "Last online " .. n .. " " .. word .. (n == 1 and "" or "s") .. " ago"
        end
        return "Offline"
    end
    local style = Data().infoStyle or "full"
    if style == "off" then return "" end
    if style == "game" then return GAMES[e.game or ""] or e.game or "Online" end
    if style == "custom" and Data().infoFormat then return B.FriendsFormat(Data().infoFormat, e) end
    if e.char then
        local parts = {}
        if style == "classzone" then parts[#parts + 1] = e.className
        elseif style ~= "zone" and e.level then parts[#parts + 1] = "Level " .. e.level .. (style == "full" and e.className and (" " .. e.className) or "") end
        if style ~= "level" and e.zone then parts[#parts + 1] = e.zone end
        if #parts > 0 then return table.concat(parts, ", ") end
    end
    return e.rich or GAMES[e.game or ""] or e.game or "Online"
end

-- added in the last week. The first look at your lists only takes note of who is already there
function B.FriendsRemember(entries, now)
    local d = Data()
    local first = next(d.seen) == nil
    for _, e in ipairs(entries) do if d.seen[e.key] == nil then d.seen[e.key] = first and 0 or now end end
end
function B.FriendRecent(e)
    local at = Data().seen[e.key]
    return at and at > 0 and time and time() - at < 7 * 86400 or false
end

local function Found(e, want)
    local d = Data()
    -- real names are the game's own sealed strings and cannot be searched; battle tags, characters and your words can
    for _, text in pairs({ e.fullTag, e.char, d.nick[e.key], d.note[e.key], e.said, e.realm, e.zone, e.className }) do
        if text and text:lower():find(want, 1, true) then return true end
    end
    for _, set in ipairs({ d.member[e.key] or {}, d.has[e.key] or {} }) do
        for name in pairs(set) do if name:lower():find(want, 1, true) then return true end end
    end
    return false
end

local function Passes(e, filter)
    if filter == "recent" then return B.FriendRecent(e) end
    local tag = filter:match("^tag:(.+)$")
    if tag then local has = Data().has[e.key]; return has and has[tag] or false end
    local named = filter:match("^rule:(.+)$")
    if named then
        for _, r in ipairs(Data().rules) do if r.name == named then return B.FriendsRule(e, r.rule) end end
        return true
    end
    if filter == "online" then return e.online end
    if filter == "offline" then return not e.online end
    if filter == "wow" then return e.online and e.game == "WoW" end
    if filter == "bnet" then return e.kind == "bnet" end
    return true
end

local function SortKey(e, how)
    if how == "level" then return string.format("%04d", 1000 - (e.level or 0)) end
    if how == "zone" then return (e.zone or "~"):lower() end
    if how == "class" then return (e.className or "~"):lower() end
    if how == "game" then return (e.game or "~"):lower() end
    if how == "name" then return (Data().nick[e.key] or e.tag or e.char or ""):lower() end
    if how == "faction" then return (e.faction or "~"):lower() end
    if how == "realm" then return (e.realm or "~"):lower() end
    if how == "guild" then return e.guildmate and "1" or "2" end
    local rank = not e.online and 4 or e.dnd and 3 or e.afk and 2 or 1
    if rank < 4 and e.game ~= "WoW" then rank = rank + 0.5 end
    return tostring(rank)
end

-- the list as it is drawn: sections, each with its people. A friend can be in several of your groups
function B.FriendsBuild(entries, search)
    local d = Data()
    local want = Trim(search and search:lower())
    local how, filter = d.sort or "status", d.filter or "all"
    local sections = {}
    local function Section(key, title, custom)
        local s = { key = key, title = title, custom = custom, rows = {}, online = 0, total = 0 }
        sections[#sections + 1] = s
        return s
    end
    local fav, new, mine = Section("fav", "Favorites"), Section("new", "Recently Added"), {}
    for i, g in ipairs(d.groups) do mine[i] = Section("g:" .. g, g, g) end
    -- groups that fill themselves from tags
    local tagged = {}
    if d.byTag then
        for _, t in ipairs(d.tags) do
            tagged[t] = Section("t:" .. t, "Tag: " .. t)
            tagged[t].tag = t
        end
    end
    local playing, rest, away = Section("game", "In Game"), Section("none", "No group"), Section("off", "Offline")
    for _, e in ipairs(entries) do
        if Passes(e, filter) and not (d.hideAFK and e.online and e.afk) and (want == "" or Found(e, want)) then
            local into = {}
            if d.fav[e.key] or (d.fav[e.key] == nil and e.starred) then into[#into + 1] = fav end
            if B.FriendRecent(e) then into[#into + 1] = new end
            for i, g in ipairs(d.groups) do if d.member[e.key] and d.member[e.key][g] then into[#into + 1] = mine[i] end end
            for _, t in ipairs(d.byTag and d.tags or {}) do if d.has[e.key] and d.has[e.key][t] then into[#into + 1] = tagged[t] end end
            if #into == 0 then into[1] = (not e.online and away) or (e.game == "WoW" and playing) or rest end
            for _, s in ipairs(into) do
                s.rows[#s.rows + 1] = e
                s.total = s.total + 1
                if e.online then s.online = s.online + 1 end
            end
        end
    end
    -- the second sort settles what the first leaves level, and the name settles the rest
    local order = { how }
    if d.sort2 and d.sort2 ~= how then order[#order + 1] = d.sort2 end
    order[#order + 1] = "name"
    local out = {}
    for _, s in ipairs(sections) do
        -- your own groups stay on show while empty, so there is somewhere to put people
        if s.total > 0 or (s.custom and want == "" and filter == "all") then
            table.sort(s.rows, function(a, b)
                for _, by in ipairs(order) do
                    local x, y = SortKey(a, by), SortKey(b, by)
                    if x ~= y then return x < y end
                end
                return false
            end)
            s.shut = d.shut[s.key] and want == "" or false
            out[#out + 1] = s
        end
    end
    return out
end

function B.FriendsAddGroup(name)
    local d = Data()
    name = Trim(name)
    if name == "" then return false end
    for _, g in ipairs(d.groups) do if g == name then return false end end
    d.groups[#d.groups + 1] = name
    return true
end
function B.FriendsRenameGroup(old, new)
    local d = Data()
    new = Trim(new)
    if not B.FriendsAddGroup(new) then return false end
    table.remove(d.groups)
    for i, g in ipairs(d.groups) do if g == old then d.groups[i] = new end end
    for _, m in pairs(d.member) do if m[old] then m[old], m[new] = nil, true end end
    d.colour[new], d.colour[old] = d.colour[old], nil
    return true
end
function B.FriendsDeleteGroup(name)
    local d = Data()
    for i = #d.groups, 1, -1 do if d.groups[i] == name then table.remove(d.groups, i) end end
    for _, m in pairs(d.member) do m[name] = nil end
    d.colour[name] = nil
end
function B.FriendsPut(e, group, on)
    local d = Data()
    d.member[e.key] = d.member[e.key] or {}
    d.member[e.key][group] = on and true or nil
end
function B.FriendsTag(e, tag, on)
    local d = Data()
    tag = Trim(tag)
    if tag == "" then return end
    if on then
        local known = false
        for _, t in ipairs(d.tags) do if t == tag then known = true end end
        if not known then d.tags[#d.tags + 1] = tag end
    end
    d.has[e.key] = d.has[e.key] or {}
    d.has[e.key][tag] = on and true or nil
end

-- a filter of your own; saving one with no rule takes it away
function B.FriendsSaveRule(name, rule)
    local d = Data()
    name, rule = Trim(name), Trim(rule)
    if name == "" then return end
    for i = #d.rules, 1, -1 do if d.rules[i].name == name then table.remove(d.rules, i) end end
    if rule ~= "" then d.rules[#d.rules + 1] = { name = name, rule = rule } end
end

-- groups, tags, nicknames and notes as one line of text, to carry somewhere else. Anything that could break the line apart
-- is written as its number
local function Pack(s) return (tostring(s):gsub("[^%w _%-%.#:'!%?\128-\255]", function(ch) return string.format("~%02X", ch:byte()) end)) end
local function Unpack(s) return (s:gsub("~(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
function B.FriendsExport()
    local d, out = Data(), { "BXF1" }
    local function Add(...)
        local parts = { ... }
        for i, v in ipairs(parts) do parts[i] = Pack(v) end
        out[#out + 1] = table.concat(parts, ",")
    end
    for _, g in ipairs(d.groups) do Add("G", g, d.colour[g] or "") end
    for key, set in pairs(d.member) do for g in pairs(set) do Add("M", key, g) end end
    for key, set in pairs(d.has) do for tag in pairs(set) do Add("T", key, tag) end end
    for key, v in pairs(d.nick) do Add("N", key, v) end
    for key, v in pairs(d.note) do Add("P", key, v) end
    for key, v in pairs(d.fav) do if v then Add("F", key, "1") end end
    for tag, s in pairs(d.tagStyle) do Add("S", tag, s.colour or "", s.icon or "") end
    for _, r in ipairs(d.rules) do Add("R", r.name, r.rule) end
    return table.concat(out, ";")
end
-- adds to what you have; nothing is taken away
function B.FriendsImport(text)
    if type(text) ~= "string" or not text:match("^%s*BXF1") then return false end
    local d = Data()
    for record in text:gmatch("[^;]+") do
        local f = {}
        for part in (record .. ","):gmatch("([^,]*),") do f[#f + 1] = Unpack(part) end
        local kind, a, b = f[1], f[2], f[3] or ""
        if a and a ~= "" then
            if kind == "G" then B.FriendsAddGroup(a); if tonumber(b) then d.colour[a] = tonumber(b) end
            elseif kind == "M" then B.FriendsPut({ key = a }, b, true)
            elseif kind == "T" then B.FriendsTag({ key = a }, b, true)
            elseif kind == "N" then d.nick[a] = b
            elseif kind == "P" then d.note[a] = b
            elseif kind == "F" then d.fav[a] = true
            elseif kind == "S" then d.tagStyle[a] = { colour = tonumber(b), icon = tonumber(f[4]) }
            elseif kind == "R" then B.FriendsSaveRule(a, b) end
        end
    end
    return true
end

-- requests waiting to be answered
function B.FriendsRequests()
    local out = {}
    for i = 1, (BNGetNumFriendInvites and BNGetNumFriendInvites() or 0) do
        local id, name
        if C_BattleNet and C_BattleNet.GetFriendInviteInfo then
            local a = C_BattleNet.GetFriendInviteInfo(i)
            if a then id, name = a.inviteID, a.accountName end
        elseif BNGetFriendInviteInfo then
            id, name = BNGetFriendInviteInfo(i)
        end
        if id then out[#out + 1] = { id = id, name = name or "?" } end
    end
    return out
end

-- what you can do with someone
local function Whisper(e)
    if e.kind == "bnet" then
        local send = (ChatFrameUtil and ChatFrameUtil.SendBNetTell) or ChatFrame_SendBNetTell
        if send and e.real then send(e.real) end
    else
        local send = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
        if send then send(e.char) end
    end
end
local function CanInvite(e) return e.online and (e.kind == "wow" or (e.char and e.gameID)) and true or false end
local function Invite(e)
    if e.kind == "bnet" then
        if e.gameID and BNInviteFriend then BNInviteFriend(e.gameID) end
    else
        local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
        if invite then invite(e.char) end
    end
end

-- the window ------------------------------------------------------------------------------------------------------
local W, H, ROW, HEAD = 360, 540, 36, 22
local win, Draw
local items, top, search = {}, 1, ""
local selected = {}

local function Accent() return B.FriendsAccent() end
local function Glass(f, alpha)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    B.FriendsPaint(function()
        local c = Accent()
        local r, g, b, a = B.FriendsBack()
        f:SetBackdropColor(r, g, b, alpha or a)
        f:SetBackdropBorderColor(c[1], c[2], c[3], f.picked == false and 0.25 or f.picked and 1 or 0.6)
    end)
end
local function Button(parent, w, label, click)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, 22)
    Glass(b, 0.9)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    local hi = b:CreateTexture(nil, "HIGHLIGHT")
    hi:SetPoint("TOPLEFT", 3, -3); hi:SetPoint("BOTTOMRIGHT", -3, 3)
    B.FriendsPaint(function() local c = Accent(); hi:SetColorTexture(c[1], c[2], c[3], 0.15) end)
    b:SetScript("OnClick", click)
    return b
end

-- one line of typing: for nicknames, notes, group names and adding a friend
local ask
local function Ask(title, now, done)
    if not ask then
        ask = CreateFrame("Frame", "BoxerUIFriendsAsk", UIParent, "BackdropTemplate")
        ask:SetSize(300, 92); ask:SetPoint("CENTER", 0, 120); ask:SetFrameStrata("FULLSCREEN_DIALOG"); ask:EnableMouse(true)
        Glass(ask, 0.97)
        ask.title = ask:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        ask.title:SetPoint("TOP", 0, -12)
        local box = CreateFrame("EditBox", nil, ask, "InputBoxTemplate")
        box:SetSize(260, 22); box:SetPoint("TOP", 0, -32); box:SetAutoFocus(false); box:SetMaxLetters(0)
        ask.box = box
        local function Okay() ask:Hide(); ask.done(box:GetText()); Draw() end
        box:SetScript("OnEnterPressed", Okay)
        box:SetScript("OnEscapePressed", function() ask:Hide() end)
        Button(ask, 100, "Save", Okay):SetPoint("BOTTOMLEFT", 40, 10)
        Button(ask, 100, "Cancel", function() ask:Hide() end):SetPoint("BOTTOMRIGHT", -40, 10)
    end
    ask.title:SetText(title)
    ask.done = done
    ask.box:SetText(now or "")
    ask:Show()
    ask.box:SetFocus()
    ask.box:HighlightText()
end

local function Menu(owner, build)
    if MenuUtil and MenuUtil.CreateContextMenu then MenuUtil.CreateContextMenu(owner, function(_, root) build(root) end) end
end

-- the one clicked, or everyone picked if the one clicked is among them
local function Chosen(e)
    if not selected[e.key] then return { e } end
    local out = {}
    for _, other in pairs(selected) do out[#out + 1] = other end
    return out
end

local function ManyMenu(owner, e)
    local d, list = Data(), Chosen(e)
    local function All(fn) for _, x in ipairs(list) do fn(x) end; selected = {}; Draw() end
    Menu(owner, function(root)
        root:CreateTitle(#list .. " friends picked")
        for _, g in ipairs(d.groups) do
            root:CreateButton("Put all in " .. g, function() All(function(x) B.FriendsPut(x, g, true) end) end)
            root:CreateButton("Take all out of " .. g, function() All(function(x) B.FriendsPut(x, g, false) end) end)
        end
        for _, tag in ipairs(d.tags) do root:CreateButton("Tag all: " .. tag, function() All(function(x) B.FriendsTag(x, tag, true) end) end) end
        root:CreateButton("Clear the picks", function() selected = {}; Draw() end)
    end)
end

local function PersonMenu(owner, e)
    if selected[e.key] then ManyMenu(owner, e); return end
    local d = Data()
    Menu(owner, function(root)
        root:CreateTitle(B.FriendName(e))
        if e.online then root:CreateButton("Whisper", function() Whisper(e) end) end
        if CanInvite(e) then root:CreateButton("Invite to group", function() Invite(e) end) end
        local starred = d.fav[e.key] or (d.fav[e.key] == nil and e.starred)
        root:CreateButton(starred and "Remove from favorites" or "Add to favorites", function() d.fav[e.key] = not starred; Draw() end)
        for _, g in ipairs(d.groups) do
            local inside = d.member[e.key] and d.member[e.key][g]
            root:CreateButton((inside and "Take out of " or "Put in ") .. g, function() B.FriendsPut(e, g, not inside); Draw() end)
        end
        root:CreateButton("Put in a new group...", function()
            Ask("Name the new group", "", function(name)
                name = Trim(name)
                if name ~= "" then B.FriendsAddGroup(name); B.FriendsPut(e, name, true) end
            end)
        end)
        for _, tag in ipairs(d.tags) do
            local on = d.has[e.key] and d.has[e.key][tag]
            root:CreateButton((on and "Remove tag " or "Tag: ") .. tag, function() B.FriendsTag(e, tag, not on); Draw() end)
        end
        root:CreateButton("New tag...", function() Ask("Name the new tag", "", function(text) B.FriendsTag(e, text, true) end) end)
        if #d.tags > 0 then
            local look = root:CreateButton("Tag colors and icons")
            for _, tag in ipairs(d.tags) do
                local one = look:CreateButton(tag)
                local function Style() d.tagStyle[tag] = d.tagStyle[tag] or {}; return d.tagStyle[tag] end
                local colours, icons = one:CreateButton("Color"), one:CreateButton("Icon")
                for i, col in ipairs(B.FRIEND_COLOURS) do colours:CreateButton(col[1], function() Style().colour = i; Draw() end) end
                for i, icon in ipairs(B.FRIEND_TAG_ICONS) do icons:CreateButton(icon[1], function() Style().icon = i; Draw() end) end
            end
        end
        root:CreateButton("Nickname...", function()
            Ask("Nickname", d.nick[e.key], function(text) d.nick[e.key] = text ~= "" and text or nil end)
        end)
        root:CreateButton("Private note...", function()
            Ask("A note only you see", d.note[e.key], function(text) d.note[e.key] = text ~= "" and text or nil end)
        end)
    end)
end

local function GroupMenu(owner, name)
    local d = Data()
    local at
    for i, g in ipairs(d.groups) do if g == name then at = i end end
    local function Move(by)
        local to = at + by
        if d.groups[to] then d.groups[at], d.groups[to] = d.groups[to], d.groups[at]; Draw() end
    end
    Menu(owner, function(root)
        root:CreateTitle(name)
        root:CreateButton("Rename...", function() Ask("Rename the group", name, function(new) B.FriendsRenameGroup(name, new) end) end)
        root:CreateButton("Move up", function() Move(-1) end)
        root:CreateButton("Move down", function() Move(1) end)
        for i, col in ipairs(B.FRIEND_COLOURS) do root:CreateButton("Colour: " .. col[1], function() d.colour[name] = i; Draw() end) end
        root:CreateButton("Delete group", function() B.FriendsDeleteGroup(name); Draw() end)
    end)
end

-- a friend or a group dropped on a heading
function B.FriendsDrop(what, section)
    local d = Data()
    if what.entry then
        if section.key == "fav" then d.fav[what.entry.key] = true
        elseif section.custom then for _, x in ipairs(Chosen(what.entry)) do B.FriendsPut(x, section.custom, true) end
        elseif section.tag then for _, x in ipairs(Chosen(what.entry)) do B.FriendsTag(x, section.tag, true) end end
        selected = {}
    elseif what.group and section.custom and section.custom ~= what.group then
        local from, to
        for i, g in ipairs(d.groups) do if g == what.group then from = i elseif g == section.custom then to = i end end
        if from and to then table.remove(d.groups, from); table.insert(d.groups, to, what.group) end
    end
    if Draw then Draw() end
end

local function Tip(row)
    local e = row.entry
    if not (e and GameTooltip) then return end
    local d = Data()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(B.FriendName(e))
    if e.fullTag and not d.streamer then GameTooltip:AddLine(e.fullTag, 0.6, 0.7, 0.8) end
    GameTooltip:AddLine(B.FriendInfo(e), 1, 1, 1, true)
    if e.realm then GameTooltip:AddLine(e.realm .. (e.faction and (", " .. e.faction) or ""), 0.8, 0.8, 0.8) end
    if e.said then GameTooltip:AddLine("Note: " .. e.said, 1, 0.82, 0.2, true) end
    if d.note[e.key] then GameTooltip:AddLine("Only you: " .. d.note[e.key], 0.5, 0.9, 0.85, true) end
    GameTooltip:AddLine("Double-click to whisper, right-click for more.", 0.5, 0.5, 0.5)
    GameTooltip:AddLine("Shift-click to pick several. Drag onto a group.", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function Row(list)
    local r = CreateFrame("Button", nil, list)
    r:SetHeight(ROW)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.back = r:CreateTexture(nil, "BACKGROUND"); r.back:SetPoint("TOPLEFT", 0, -1); r.back:SetPoint("BOTTOMRIGHT", 0, 1)
    local hi = r:CreateTexture(nil, "HIGHLIGHT"); hi:SetAllPoints(); hi:SetColorTexture(1, 1, 1, 0.07)
    r.badge = r:CreateTexture(nil, "ARTWORK")
    r.dot = r:CreateTexture(nil, "OVERLAY"); r.dot:SetSize(12, 12)
    r.dot:SetPoint("BOTTOMRIGHT", r.badge, "BOTTOMRIGHT", 4, -3)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.info:SetPoint("TOPLEFT", 40, -20); r.info:SetPoint("RIGHT", -52, 0); r.info:SetJustifyH("LEFT"); r.info:SetWordWrap(false)
    B.FriendsPaint(function() B.FriendsFont(r.name); B.FriendsFont(r.info) end)
    r.side = r:CreateTexture(nil, "ARTWORK"); r.side:SetSize(18, 18); r.side:SetPoint("RIGHT", -28, 0)
    r.invite = Button(r, 22, "+", function() if r.entry then Invite(r.entry) end end)
    r.invite:SetPoint("RIGHT", -3, 0); r.invite:SetHeight(18)
    r.no = Button(r, 22, "x", function() if r.request and BNDeclineFriendInvite then BNDeclineFriendInvite(r.request.id) end end)
    r.no:SetPoint("RIGHT", -3, 0)
    r.yes = Button(r, 56, "Accept", function() if r.request and BNAcceptFriendInvite then BNAcceptFriendInvite(r.request.id) end end)
    r.yes:SetPoint("RIGHT", r.no, "LEFT", -3, 0)
    r:SetScript("OnClick", function(self, mouse)
        if self.section then
            if mouse == "RightButton" then if self.section.custom then GroupMenu(self, self.section.custom) end return end
            local d = Data(); d.shut[self.section.key] = not d.shut[self.section.key] or nil; Draw()
        elseif mouse == "RightButton" and self.entry then PersonMenu(self, self.entry)
        elseif self.entry and IsShiftKeyDown and IsShiftKeyDown() then
            selected[self.entry.key] = not selected[self.entry.key] and self.entry or nil
            Draw()
        end
    end)
    r:RegisterForDrag("LeftButton")
    r:SetScript("OnDragStart", function(self)
        if self.entry then self.dragging = { entry = self.entry }
        elseif self.section and self.section.custom then self.dragging = { group = self.section.custom } end
        local what = self.dragging
        if what then
            local n = what.entry and #Chosen(what.entry) or 0
            B.FriendsGhost(what.group or (n > 1 and (n .. " friends") or B.FriendName(what.entry)))
        end
    end)
    r:SetScript("OnDragStop", function(self)
        local what = self.dragging
        self.dragging = nil
        B.FriendsGhost(nil)
        if not what then return end
        for _, other in ipairs(win.rows) do
            if other:IsShown() and other.section and other:IsMouseOver() then B.FriendsDrop(what, other.section); return end
        end
    end)
    r:SetScript("OnDoubleClick", function(self, mouse) if mouse ~= "RightButton" and self.entry and self.entry.online then Whisper(self.entry) end end)
    r:SetScript("OnEnter", Tip)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return r
end

local function Tall(item)
    if item.section then return HEAD end
    if item.request then return ROW end
    return Data().compact and 20 or ROW
end

local function Fill(r, item)
    local c = Accent()
    r.section, r.entry, r.request = item.section, item.entry, item.request
    r:SetHeight(Tall(item))
    r.dot:Hide(); r.badge:Hide(); r.info:Hide(); r.side:Hide(); r.invite:Hide(); r.yes:Hide(); r.no:Hide()
    r.name:ClearAllPoints()
    if item.section then
        local s = item.section
        local col = B.FRIEND_COLOURS[s.custom and Data().colour[s.custom] or 0]
        local cr, cg, cb = col and col[2] or c[1], col and col[3] or c[2], col and col[4] or c[3]
        r.back:SetColorTexture(cr, cg, cb, 0.16)
        r.name:SetPoint("LEFT", 8, 0); r.name:SetPoint("RIGHT", -8, 0)
        r.name:SetText((s.shut and "+  " or "-  ") .. s.title .. "  |cff8a93a0" .. s.online .. "/" .. s.total .. "|r")
        r.name:SetTextColor(cr, cg, cb)
        return
    end
    if item.request then
        r.back:SetColorTexture(1, 0.82, 0.2, 0.1)
        r.name:SetPoint("TOPLEFT", 10, -5); r.name:SetPoint("RIGHT", -90, 0)
        r.name:SetText(Data().streamer and "Someone" or item.request.name); r.name:SetTextColor(1, 0.9, 0.6)
        r.info:SetText("wants to be friends"); r.info:Show()
        r.yes:Show(); r.no:Show()
        return
    end
    local e, d = item.entry, Data()
    if selected[e.key] then r.back:SetColorTexture(c[1], c[2], c[3], 0.35)
    else r.back:SetColorTexture(1, 1, 1, e.online and 0.05 or 0.02) end
    local size = d.compact and 16 or 28
    r.badge:ClearAllPoints(); r.badge:SetSize(size, size); r.badge:SetPoint("LEFT", 5, 0)
    B.FriendsBadge(r.badge, e.classFile)
    r.badge:SetAlpha(e.online and 1 or 0.4)
    r.badge:Show()
    r.name:SetPoint("TOPLEFT", d.compact and 28 or 40, d.compact and -4 or -5); r.name:SetPoint("RIGHT", -52, 0)
    r.dot:SetTexture("Interface\\FriendsFrame\\StatusIcon-" .. (not e.online and "Offline" or e.dnd and "DnD" or e.afk and "Away" or "Online"))
    r.dot:Show()
    local colour = not d.noClass and e.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.classFile]
    r.name:SetText(B.FriendName(e))
    if colour then r.name:SetTextColor(colour.r, colour.g, colour.b)
    elseif e.online then r.name:SetTextColor(0.55, 0.78, 1) else r.name:SetTextColor(0.55, 0.57, 0.62) end
    local chips = B.FriendsChips(e)
    r.info:SetText(B.FriendInfo(e) .. (chips ~= "" and ("  " .. chips) or ""))
    r.info:SetShown(not d.compact)
    if not d.noFaction and (e.faction == "Alliance" or e.faction == "Horde") then
        r.side:SetTexture("Interface\\FriendsFrame\\PlusManz-" .. e.faction); r.side:Show()
    end
    r.invite:SetShown(CanInvite(e))
end

Draw = function()
    if not (win and win:IsShown()) or (win.tab and win.tab ~= "friends") then return end
    local d = Data()
    local entries = B.FriendsCollect()
    B.FriendsRemember(entries, time and time() or 0)
    items = {}
    for _, q in ipairs(B.FriendsRequests()) do items[#items + 1] = { request = q } end
    for _, s in ipairs(B.FriendsBuild(entries, search)) do
        items[#items + 1] = { section = s }
        if not s.shut then for _, e in ipairs(s.rows) do items[#items + 1] = { entry = e } end end
    end
    top = math.max(1, math.min(top, #items))
    local used, i, room = 0, top, win.list:GetHeight()
    if not room or room < ROW then room = H - 132 end
    local n = 0
    while items[i] do
        local tall = Tall(items[i])
        if used + tall > room then break end
        n = n + 1
        local r = win.rows[n] or Row(win.list)
        win.rows[n] = r
        Fill(r, items[i])
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -used); r:SetPoint("TOPRIGHT", 0, -used)
        r:Show()
        used, i = used + tall, i + 1
    end
    for k = n + 1, #win.rows do win.rows[k]:Hide() end
    win.empty:SetShown(#items == 0)
    for _, f in ipairs(B.FRIEND_SORTS) do if f[1] == (d.sort or "status") then win.sort.text:SetText("Sort: " .. f[2]) end end
    for _, f in ipairs(B.FRIEND_FILTERS) do if f[1] == (d.filter or "all") then win.filter.text:SetText("Show: " .. f[2]) end end
    local tag = (d.filter or ""):match("^tag:(.+)$")
    if tag then win.filter.text:SetText("Tag: " .. tag) end
    local rule = (d.filter or ""):match("^rule:(.+)$")
    if rule then win.filter.text:SetText("Rule: " .. rule) end
    -- simple mode leaves just the list and the buttons under it
    win.search:SetShown(not d.simple); win.filter:SetShown(not d.simple); win.sort:SetShown(not d.simple)
    win.list:SetPoint("TOPLEFT", 10, d.simple and -36 or -90)
    win.more:ClearAllPoints(); win.more:SetPoint("TOPLEFT", d.simple and 12 or 240, d.simple and -8 or -62)
    win.more:SetWidth(d.simple and 70 or 108)
end
B.FriendsDraw = Draw

-- the social key opens ours instead, by a key binding of our own over the game's (the binding itself is left as it was)
local keys
local function BindKey()
    if not (keys and SetOverrideBindingClick and GetBindingKey) or Fighting() then return end
    ClearOverrideBindings(keys)
    if Data().key == false then return end
    for _, key in ipairs({ GetBindingKey("TOGGLESOCIAL") }) do SetOverrideBindingClick(keys, false, key, "BoxerUIFriendsKey") end
end
B.FriendsBindKey = BindKey

local function OptionsMenu(owner)
    local d = Data()
    local function Set(key, value) d[key] = value; Draw() end
    Menu(owner, function(root)
        root:CreateTitle("Friends list")
        root:CreateButton("New group...", function() Ask("Name the new group", "", function(name) B.FriendsAddGroup(name) end) end)
        root:CreateButton(d.hideAFK and "Show friends who are away" or "Hide friends who are away", function() Set("hideAFK", not d.hideAFK or nil) end)
        root:CreateButton(d.streamer and "Show real names" or "Streamer mode: hide real names", function() Set("streamer", not d.streamer or nil) end)
        root:CreateButton(d.compact and "Full rows" or "Compact rows", function() Set("compact", not d.compact or nil) end)
        -- a button with nothing to do opens the list under it
        local names = root:CreateButton("Names shown as")
        local TOKENS = "%name% %character% %nickname% %battletag% %level% %class% %zone% %realm% %game% %note%"
        local function Format(style, key, fallback)
            Ask("Use " .. TOKENS, d[key] or fallback, function(text) d[style] = text ~= "" and "custom" or nil; d[key] = text ~= "" and text or nil; Draw() end)
        end
        for _, o in ipairs(B.FRIEND_NAMES) do
            names:CreateButton(o[2], function()
                if o[1] == "custom" then Format("nameStyle", "nameFormat", "%name% (%character%)") else Set("nameStyle", o[1]) end
            end)
        end
        local infos = root:CreateButton("Second line shows")
        for _, o in ipairs(B.FRIEND_INFOS) do
            infos:CreateButton(o[2], function()
                if o[1] == "custom" then Format("infoStyle", "infoFormat", "%level% %class%, %zone%") else Set("infoStyle", o[1]) end
            end)
        end
        local after = root:CreateButton("Then sort by")
        for _, o in ipairs(B.FRIEND_SORTS) do after:CreateButton(o[2], function() Set("sort2", o[1]) end) end
        if #d.tags > 0 then
            local only = root:CreateButton("Show only a tag")
            for _, tag in ipairs(d.tags) do only:CreateButton(tag, function() top = 1; Set("filter", "tag:" .. tag) end) end
        end
        root:CreateButton(d.byTag and "Stop grouping by tags" or "Group by tags", function() Set("byTag", not d.byTag or nil) end)
        local rules = root:CreateButton("My filter rules")
        rules:CreateButton("New rule...", function()
            Ask("Name the filter", "", function(name)
                if Trim(name) == "" then return end
                -- the second box opens after the first has closed
                C_Timer.After(0, function()
                    Ask("Rule, e.g. level>=50 class=mage or tag=tank", "", function(rule)
                        B.FriendsSaveRule(name, rule)
                        if Trim(rule) ~= "" then top = 1; Set("filter", "rule:" .. Trim(name)) end
                    end)
                end)
            end)
        end)
        for _, r in ipairs(d.rules) do
            local one = rules:CreateButton(r.name)
            one:CreateButton("Show", function() top = 1; Set("filter", "rule:" .. r.name) end)
            one:CreateButton("Change...", function() Ask("Rule", r.rule, function(rule) B.FriendsSaveRule(r.name, rule) end) end)
            one:CreateButton("Delete", function() B.FriendsSaveRule(r.name, ""); Set("filter", "all") end)
        end

        local looks = root:CreateButton("Looks")
        local themes = looks:CreateButton("Theme")
        for _, t in ipairs(B.FRIEND_THEMES) do themes:CreateButton(t[1], function() d.theme, d.accent, d.back = t[1], nil, nil; B.FriendsRepaint() end) end
        looks:CreateButton("My own accent color...", function() B.FriendsPickColor("accent") end)
        looks:CreateButton("My own background color...", function() B.FriendsPickColor("back") end)
        local solid = looks:CreateButton("See-through")
        for _, n in ipairs({ 100, 94, 85, 70, 55 }) do solid:CreateButton(n .. "% solid", function() d.alpha = n / 100; B.FriendsRepaint() end) end
        local fonts = looks:CreateButton("Font")
        for _, f in ipairs(B.FRIEND_FONTS) do fonts:CreateButton(f[1], function() d.font = f[2] and f[1] or nil; B.FriendsRepaint() end) end
        local sizes = looks:CreateButton("Text size")
        for _, o in ipairs({ { "Small", -1 }, { "Normal", 0 }, { "Large", 2 }, { "Largest", 3 } }) do
            sizes:CreateButton(o[1], function() d.fontSize = o[2] ~= 0 and o[2] or nil; B.FriendsRepaint() end)
        end
        looks:CreateButton(d.noClass and "Color names by class" or "Plain name colors", function() Set("noClass", not d.noClass or nil) end)
        looks:CreateButton(d.noFaction and "Show faction icons" or "Hide faction icons", function() Set("noFaction", not d.noFaction or nil) end)
        looks:CreateButton(d.simple and "Full mode" or "Simple mode", function() Set("simple", not d.simple or nil) end)

        local size = root:CreateButton("Window size")
        for _, n in ipairs({ 80, 90, 100, 110, 125 }) do size:CreateButton(n .. "%", function() d.scale = n / 100; win:SetScale(d.scale) end) end
        root:CreateButton("Export groups and notes...", function() Ask("Copy this (Ctrl+C)", B.FriendsExport(), function() end) end)
        root:CreateButton("Import...", function()
            Ask("Paste it here (Ctrl+V)", "", function(text)
                if text ~= "" and not B.FriendsImport(text) then B.Print("That is not a BoxerUI friends export.") end
            end)
        end)
        root:CreateButton(d.guildKey == false and "Open guild with the guild key" or "Leave the guild key to the game", function()
            d.guildKey = d.guildKey == false
            if B.GuildBindKey then B.GuildBindKey() end
        end)
        root:CreateButton(d.key == false and "Open with the social key" or "Leave the social key to the game", function()
            d.key = d.key == false
            BindKey()
        end)
    end)
end

local function Build()
    local c = Accent()
    local f = CreateFrame("Frame", "BoxerUIFriends", UIParent, "BackdropTemplate")
    f:SetSize(W, H); f:SetFrameStrata("HIGH"); f:SetClampedToScreen(true); f:SetToplevel(true)
    local d = Data()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", d.x or 20, d.y or -100)
    f:SetScale(d.scale or 1)
    Glass(f)
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local left, high = self:GetLeft(), self:GetTop()
        if left and high then d.x, d.y = left, high - UIParent:GetHeight() / (d.scale or 1) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIFriends") end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -12); title:SetText("Friends")
    -- a soft wash of the accent across the top
    local wash = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    wash:SetPoint("TOPLEFT", 4, -4); wash:SetPoint("TOPRIGHT", -4, -4); wash:SetHeight(28)
    B.FriendsPaint(function()
        local a = Accent()
        title:SetTextColor(a[1], a[2], a[3]); wash:SetColorTexture(a[1], a[2], a[3], 0.12)
    end)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- the friends page; the others are added by FriendsPanels.lua
    local home = CreateFrame("Frame", nil, f)
    home:SetAllPoints()

    local box = CreateFrame("EditBox", nil, home, "InputBoxTemplate")
    box:SetSize(W - 36, 20); box:SetPoint("TOPLEFT", 22, -36); box:SetAutoFocus(false)
    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 2, 0); hint:SetText("Search names, characters, zones, notes...")
    box:SetScript("OnTextChanged", function(self) search = self:GetText() or ""; hint:SetShown(search == ""); top = 1; Draw() end)
    box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)

    -- the two quick buttons step to the next choice; right-click lists them all
    local function Chooser(x, list, key)
        local b
        b = Button(home, 108, "", function(_, mouse)
            local d2 = Data()
            if mouse == "RightButton" then
                Menu(b, function(root)
                    local function Pick(label, value) root:CreateButton(label, function() d2[key] = value; top = 1; Draw() end) end
                    for _, o in ipairs(list) do Pick(o[2], o[1]) end
                    if key ~= "filter" then return end
                    for _, tag in ipairs(d2.tags) do Pick("Tag: " .. tag, "tag:" .. tag) end
                    for _, r in ipairs(d2.rules) do Pick("Rule: " .. r.name, "rule:" .. r.name) end
                end)
                return
            end
            local at = 0
            for i, o in ipairs(list) do if o[1] == (d2[key] or list[1][1]) then at = i end end
            d2[key] = list[at % #list + 1][1]
            top = 1
            Draw()
        end)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetPoint("TOPLEFT", x, -62)
        return b
    end
    f.filter = Chooser(12, B.FRIEND_FILTERS, "filter")
    f.sort = Chooser(126, B.FRIEND_SORTS, "sort")
    local more
    more = Button(home, 108, "Options", function() OptionsMenu(more) end)
    more:SetPoint("TOPLEFT", 240, -62)

    local list = CreateFrame("Frame", nil, home)
    list:SetPoint("TOPLEFT", 10, -90); list:SetPoint("BOTTOMRIGHT", -10, 42)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, by) top = math.max(1, math.min(#items, top - by * 3)); Draw() end)
    f.list, f.rows, f.search, f.more = list, {}, box, more
    f.empty = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    f.empty:SetPoint("CENTER"); f.empty:SetText("Nobody to show.")

    Button(home, 165, "Add a friend", function()
        Ask("Character name or BattleTag#1234", "", function(who)
            who = Trim(who)
            if who == "" then return end
            if who:find("#", 1, true) then if BNSendFriendInvite then BNSendFriendInvite(who) end
            elseif C_FriendList and C_FriendList.AddFriend then C_FriendList.AddFriend(who) end
        end)
    end):SetPoint("BOTTOMLEFT", 12, 12)
    Button(home, 165, "The game's window", function()
        f:Hide()
        if ToggleFriendsFrame and not Fighting() then ToggleFriendsFrame(1) end
    end):SetPoint("BOTTOMRIGHT", -12, 12)

    -- tabs under the window
    local tabs = { { key = "friends", label = "Friends", page = home } }
    for _, t in ipairs(B.friendTabs or {}) do tabs[#tabs + 1] = { key = t.key, label = t.label, wide = t.wide, build = t.build } end
    local function Pick(t)
        f.tab = t.key
        f:SetWidth(t.wide or W)
        title:SetText(t.label)
        for _, o in ipairs(tabs) do
            o.page:SetShown(o == t)
            o.button.picked = o == t
            local a = Accent()
            o.button:SetBackdropBorderColor(a[1], a[2], a[3], o == t and 1 or 0.25)
        end
        if t.show then t.show() end
        Draw()
    end
    for i, t in ipairs(tabs) do
        if t.build then
            t.page = CreateFrame("Frame", nil, f)
            t.page:SetPoint("TOPLEFT", 10, -36); t.page:SetPoint("BOTTOMRIGHT", -10, 10)
            t.show = t.build(t.page)
        end
        t.button = Button(f, 70, t.label, function() Pick(t) end)
        t.button:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 4 + (i - 1) * 72, 2)
    end

    f.Pick = function(key) for _, t in ipairs(tabs) do if t.key == key then Pick(t) end end end

    f:SetScript("OnShow", function()
        if C_FriendList and C_FriendList.ShowFriends then C_FriendList.ShowFriends() end
        for _, t in ipairs(tabs) do if t.key == (f.tab or "friends") then Pick(t) end end
    end)
    Pick(tabs[1])
    f:Hide()
    return f
end

B.FriendsUI = { Button = Button, Glass = Glass,Ask = Ask, Menu = Menu, Accent = Accent, Whisper = Whisper }

function B.Friends()
    win = win or Build()
    win:SetShown(not win:IsShown())
end

function B.FriendsStart()
    keys = CreateFrame("Button", "BoxerUIFriendsKey", UIParent)
    keys:SetScript("OnClick", function() B.Friends() end)
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE",
        "BN_FRIEND_ACCOUNT_OFFLINE", "BN_FRIEND_INVITE_ADDED", "BN_FRIEND_INVITE_REMOVED", "BN_FRIEND_INVITE_LIST_INITIALIZED",
        "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", function(_, event)
        if event == "UPDATE_BINDINGS" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then BindKey()
        else Draw() end
    end)
    BindKey()
    if B.FriendFeeds then B.FriendFeeds() end
    if B.GuildStart then B.GuildStart() end
end
