-- The other pages of BoxerUI's friends window: Who, Guild, Ignore and Raid, and the friends and guild feeds for other bars.
-- Each reads the game's lists and does things only when you click, and raid moves wait for the end of a fight.
local ADDON, ns = ...
local B = ns.B

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Plain(v) if v == nil or Secret(v) or v == "" then return nil end return v end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function Trim(s) return (s or ""):match("^%s*(.-)%s*$") end
local function UI() return B.FriendsUI end

local function Invite(name)
    local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if invite then invite(name) end
end
local function Whisper(name) UI().Whisper({ kind = "wow", char = name }) end
local function AddFriend(name) if C_FriendList and C_FriendList.AddFriend then C_FriendList.AddFriend(name) end end

local function ClassColour(file)
    local c = file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
    if c then return c.r, c.g, c.b end
    return 0.9, 0.92, 0.95
end

-- rows in the order of a column; numbers as numbers, words as words
function B.FriendsSort(rows, key, down)
    table.sort(rows, function(a, b)
        local x, y = a[key], b[key]
        if type(x) == "number" or type(y) == "number" then x, y = tonumber(x) or 0, tonumber(y) or 0
        else x, y = tostring(x or ""):lower(), tostring(y or ""):lower() end
        if x == y then return tostring(a.name or "") < tostring(b.name or "") end
        if down then return x > y end
        return x < y
    end)
    return rows
end

-- a list with headed columns: click a heading to sort, right-click a row for more
local function Table(page, y, bottom, columns, click, menu)
    local t = { rows = {}, data = {}, top = 1 }
    local x = 2
    -- which column the mouse is over
    local function Column(row)
        if not GetCursorPosition then return end
        local at = (GetCursorPosition() or 0) / (row:GetEffectiveScale() or 1) - (row:GetLeft() or 0)
        local edge = 2
        for _, col in ipairs(columns) do
            edge = edge + col.w
            if at < edge then return col.key end
        end
    end
    local function Draw()
        if t.sort then B.FriendsSort(t.data, t.sort, t.down) end
        t.top = math.max(1, math.min(t.top, #t.data))
        local room = math.max(1, math.floor(((t.list:GetHeight() or 300) + 1) / 20))
        for i = 1, math.max(room, #t.rows) do
            local item = i <= room and t.data[t.top + i - 1]
            local row = t.rows[i]
            if item and not row then
                row = CreateFrame("Button", nil, t.list)
                row:SetHeight(20)
                row:SetPoint("TOPLEFT", 0, -(i - 1) * 20); row:SetPoint("TOPRIGHT", 0, -(i - 1) * 20)
                row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                local hi = row:CreateTexture(nil, "HIGHLIGHT"); hi:SetAllPoints()
                B.FriendsPaint(function() local c = UI().Accent(); hi:SetColorTexture(c[1], c[2], c[3], 0.15) end)
                row.badge = row:CreateTexture(nil, "ARTWORK"); row.badge:SetSize(16, 16)
                row.back = row:CreateTexture(nil, "BACKGROUND"); row.back:SetAllPoints()
                row.cells, row.at = {}, {}
                local cx = 2
                for n, col in ipairs(columns) do
                    local s = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    local room = col.key == "name" and col.class and 20 or 0
                    if room > 0 then row.badge:SetPoint("LEFT", cx + 3, 0) end
                    s:SetPoint("LEFT", cx + 4 + room, 0); s:SetWidth(col.w - 8 - room); s:SetJustifyH("LEFT"); s:SetWordWrap(false)
                    B.FriendsPaint(function() B.FriendsFont(s) end)
                    row.cells[n] = s
                    cx = cx + col.w
                end
                row:SetScript("OnClick", function(self, mouse)
                    if not self.item then return end
                    if mouse == "RightButton" then if menu then menu(self, self.item) end
                    elseif click then click(self.item, Column(self)) end
                end)
                t.rows[i] = row
            end
            if row then
                row.item = item or nil
                row:SetShown(item and true or false)
                if item then
                    row.back:SetColorTexture(1, 1, 1, (t.top + i) % 2 == 0 and 0.05 or 0.02)
                    row.badge:SetShown(columns[1].class or columns[2].key == "name")
                    B.FriendsBadge(row.badge, item.classFile)
                    for n, col in ipairs(columns) do
                        row.cells[n]:SetText(tostring(item[col.key] or ""))
                        local hard = col.difficulty and GetQuestDifficultyColor and tonumber(item[col.key])
                        if hard then
                            local h = GetQuestDifficultyColor(hard)
                            row.cells[n]:SetTextColor(h.r, h.g, h.b)
                        elseif col.class then row.cells[n]:SetTextColor(ClassColour(item.classFile))
                        else row.cells[n]:SetTextColor(0.85, 0.87, 0.9) end
                    end
                end
            end
        end
    end
    for _, col in ipairs(columns) do
        local head = UI().Button(page, col.w - 2, col.title, function()
            if t.sort == col.key then t.down = not t.down else t.sort, t.down = col.key, false end
            Draw()
        end)
        head:SetPoint("TOPLEFT", x, y)
        x = x + col.w
    end
    t.list = CreateFrame("Frame", nil, page)
    t.list:SetPoint("TOPLEFT", 0, y - 24); t.list:SetPoint("BOTTOMRIGHT", 0, bottom)
    t.list:EnableMouseWheel(true)
    t.list:SetScript("OnMouseWheel", function(_, by) t.top = math.max(1, math.min(#t.data, t.top - by * 3)); Draw() end)
    t.note = t.list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    t.note:SetPoint("CENTER")
    function t.Set(data, empty)
        t.data = data
        t.note:SetText(#data == 0 and empty or "")
        Draw()
    end
    return t
end

local function Typing(page, w, x, y, words, go)
    local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    box:SetSize(w, 20); box:SetPoint("TOPLEFT", x, y); box:SetAutoFocus(false)
    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 2, 0); hint:SetText(words)
    box:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if go then go() end end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

local function PersonMenu(owner, name, more)
    UI().Menu(owner, function(root)
        root:CreateTitle(name)
        root:CreateButton("Whisper", function() Whisper(name) end)
        root:CreateButton("Invite to group", function() Invite(name) end)
        root:CreateButton("Add friend", function() AddFriend(name) end)
        if more then more(root) end
    end)
end

B.friendTabs = B.friendTabs or {}
local function Page(key, label, wide, build) B.friendTabs[#B.friendTabs + 1] = { key = key, label = label, wide = wide, build = build } end

-- Who ---------------------------------------------------------------------------------------------------------------
-- the game's own search words from what was typed in the boxes
function B.FriendsWhoText(name, guild, zone, race, class, levels)
    local out = {}
    for _, p in ipairs({ { "n", name }, { "g", guild }, { "z", zone }, { "r", race }, { "c", class } }) do
        local v = Trim(p[2])
        if v ~= "" then out[#out + 1] = p[1] .. '-"' .. v:gsub('"', "") .. '"' end
    end
    local a, b = Trim(levels):match("^(%d+)%s*%-?%s*(%d*)$")
    if a then out[#out + 1] = a .. "-" .. (b ~= "" and b or a) end
    return table.concat(out, " ")
end

Page("who", "Who", 600, function(page)
    local asked = 0
    local boxes, tbl = {}, nil
    local history = {}
    -- the game opens its own Who window when results arrive: it is asked not to while the asking is ours
    local theirs = {}
    local function Quiet(on)
        for _, name in ipairs({ "FriendsFrame", "SocialUIFrame", "WhoFrame" }) do
            local f = _G[name]
            if f and f.IsEventRegistered then
                if on and f:IsEventRegistered("WHO_LIST_UPDATE") then theirs[f] = true; f:UnregisterEvent("WHO_LIST_UPDATE")
                elseif not on and theirs[f] then theirs[f] = nil; f:RegisterEvent("WHO_LIST_UPDATE") end
            end
        end
    end
    local function Send(text)
        if not (C_FriendList and C_FriendList.SendWho) or Fighting() then return end
        asked = GetTime()
        Quiet(true)
        if C_FriendList.SetWhoToUi then C_FriendList.SetWhoToUi(true) end
        C_FriendList.SendWho(text)
        C_Timer.After(6, function() if GetTime() - asked >= 5.5 then Quiet(false) end end)
        tbl.Set({}, "Looking...")
    end
    local function Search()
        local words = B.FriendsWhoText(boxes[1]:GetText(), boxes[2]:GetText(), boxes[3]:GetText(), boxes[4]:GetText(), boxes[5]:GetText(), boxes[6]:GetText())
        if words ~= "" and history[1] ~= words then table.insert(history, 1, words); history[11] = nil end
        Send(words)
    end
    for i, words in ipairs({ "Name", "Guild", "Zone", "Race", "Class", "Levels 20-30" }) do
        boxes[i] = Typing(page, 180, 10 + ((i - 1) % 3) * 194, -2 - math.floor((i - 1) / 3) * 24, words, Search)
    end
    UI().Button(page, 120, "Search", Search):SetPoint("TOPLEFT", 2, -52)
    local past
    past = UI().Button(page, 120, "Past searches", function()
        UI().Menu(past, function(root)
            root:CreateTitle(#history == 0 and "Nothing yet" or "Past searches")
            for _, words in ipairs(history) do root:CreateButton(words, function() Send(words) end) end
        end)
    end)
    past:SetPoint("TOPLEFT", 126, -52)
    local tip = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", 256, -58); tip:SetText("Click to whisper, Alt-click to invite, Ctrl-click a value to search it.")
    local function Click(item, column)
        if IsAltKeyDown and IsAltKeyDown() then Invite(item.name)
        elseif IsControlKeyDown and IsControlKeyDown() then
            local v = item[column or "name"]
            if column == "level" then Send(B.FriendsWhoText("", "", "", "", "", tostring(v)))
            elseif column == "guild" then Send(B.FriendsWhoText("", v))
            elseif column == "zone" then Send(B.FriendsWhoText("", "", v))
            elseif column == "race" then Send(B.FriendsWhoText("", "", "", v))
            elseif column == "class" then Send(B.FriendsWhoText("", "", "", "", v))
            else Send(B.FriendsWhoText(item.name)) end
        else Whisper(item.name) end
    end
    tbl = Table(page, -80, 0, { { key = "name", title = "Name", w = 130, class = true }, { key = "level", title = "Level", w = 46, difficulty = true },
        { key = "class", title = "Class", w = 74, class = true }, { key = "race", title = "Race", w = 74 }, { key = "zone", title = "Zone", w = 130 },
        { key = "guild", title = "Guild", w = 124 } },
        Click,
        function(owner, item) PersonMenu(owner, item.name, function(root)
            if item.guild ~= "" then root:CreateButton("Search this guild", function() Send(B.FriendsWhoText("", item.guild)) end) end
            if item.zone ~= "" then root:CreateButton("Search this zone", function() Send(B.FriendsWhoText("", "", item.zone)) end) end
        end) end)
    local f = CreateFrame("Frame")
    f:RegisterEvent("WHO_LIST_UPDATE")
    f:SetScript("OnEvent", function()
        if GetTime() - asked > 10 then return end
        local rows = {}
        for i = 1, (C_FriendList.GetNumWhoResults() or 0) do
            local w = C_FriendList.GetWhoInfo(i)
            if w and Plain(w.fullName) then
                rows[#rows + 1] = { name = (w.fullName:gsub("%-$", "")), level = w.level, class = Plain(w.classStr) or "", classFile = w.filename,
                    race = Plain(w.raceStr) or "", zone = Plain(w.area) or "", guild = Plain(w.fullGuildName) or "" }
            end
        end
        tbl.Set(rows, "Nobody found.")
        C_Timer.After(0, function() Quiet(false) end)
    end)
    return function() if #tbl.data == 0 then tbl.Set({}, "Fill in any box and press Enter.") end end
end)

-- Guild -------------------------------------------------------------------------------------------------------------
-- Promote, demote and remove are closed to addon code, so a secure button you click runs the game's own chat command.
-- Its window stands on its own (never part of ours) and goes away when a fight starts
local COMMANDS = { promote = { "/gpromote", "Promote" }, demote = { "/gdemote", "Demote" }, remove = { "/gkick", "Remove" } }
local confirm
function B.FriendsGuildAsk(kind, name)
    if Fighting() then B.Print("Guild changes wait until the fight is over."); return end
    local what = COMMANDS[kind]
    if not confirm then
        confirm = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        confirm:SetSize(300, 88); confirm:SetPoint("CENTER", 0, 120); confirm:SetFrameStrata("FULLSCREEN_DIALOG"); confirm:EnableMouse(true)
        UI().Glass(confirm, 0.97)
        confirm.title = confirm:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        confirm.title:SetPoint("TOP", 0, -16)
        local yes = CreateFrame("Button", nil, confirm, "SecureActionButtonTemplate,BackdropTemplate")
        yes:SetSize(110, 24); yes:SetPoint("BOTTOMLEFT", 30, 14)
        UI().Glass(yes, 0.9)
        yes.text = yes:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        yes.text:SetPoint("CENTER")
        yes:RegisterForClicks("LeftButtonUp")
        yes:SetAttribute("useOnKeyDown", false)
        yes:SetAttribute("type", "macro")
        yes:HookScript("OnClick", function() if not Fighting() then confirm:Hide() end end)
        confirm.yes = yes
        UI().Button(confirm, 110, "Cancel", function() if not Fighting() then confirm:Hide() end end):SetPoint("BOTTOMRIGHT", -30, 14)
        confirm:RegisterEvent("PLAYER_REGEN_DISABLED")
        confirm:SetScript("OnEvent", function(self) self:Hide() end)
    end
    confirm.title:SetText(what[2] .. " " .. name .. "?")
    confirm.yes.text:SetText(what[2])
    confirm.yes:SetAttribute("macrotext", what[1] .. " " .. name)
    confirm:Show()
end

Page("guild", "Guild", 600, function(page)
    local tbl, box
    local everyone = false
    local function Fill()
        if not page:IsVisible() then return end
        local want = Trim(box:GetText()):lower()
        local d = B.FriendsData()
        local rows = {}
        for i = 1, (GetNumGuildMembers and GetNumGuildMembers() or 0) do
            local name, rank, _, level, class, zone, note, _, online, _, file = GetGuildRosterInfo(i)
            name, zone, note, rank = Plain(name), Plain(zone) or "", Plain(note) or "", Plain(rank) or ""
            if name and (everyone or online) then
                local short = name:gsub("%-$", "")
                local nick = d.nick["wow:" .. short:lower()]
                local shown = nick and (nick .. " (" .. short .. ")") or short
                if want == "" or (shown .. " " .. rank .. " " .. zone .. " " .. note .. " " .. (class or "")):lower():find(want, 1, true) then
                    rows[#rows + 1] = { name = shown, who = short, level = level, class = class, classFile = file, rank = rank,
                        zone = online and zone or "offline", note = note }
                end
            end
        end
        tbl.Set(rows, IsInGuild and IsInGuild() and "Nobody to show." or "You are not in a guild.")
    end
    box = Typing(page, 300, 10, -2, "Search the guild...")
    box:HookScript("OnTextChanged", Fill)
    local which
    which = UI().Button(page, 150, "Showing: online", function()
        everyone = not everyone
        which.text:SetText("Showing: " .. (everyone and "everyone" or "online"))
        if SetGuildRosterShowOffline then SetGuildRosterShowOffline(everyone) end
        Fill()
    end)
    which:SetPoint("TOPLEFT", 326, -1)
    tbl = Table(page, -28, 0, { { key = "name", title = "Name", w = 150, class = true }, { key = "level", title = "Level", w = 46 },
        { key = "class", title = "Class", w = 74, class = true }, { key = "rank", title = "Rank", w = 90 }, { key = "zone", title = "Zone", w = 120 },
        { key = "note", title = "Note", w = 98 } },
        function(item) Whisper(item.who) end,
        function(owner, item) PersonMenu(owner, item.who, function(root)
            root:CreateButton("Nickname...", function()
                local d, key = B.FriendsData(), "wow:" .. item.who:lower()
                UI().Ask("Nickname", d.nick[key], function(text) d.nick[key] = text ~= "" and text or nil; Fill() end)
            end)
            if CanGuildPromote and CanGuildPromote() then root:CreateButton("Promote...", function() B.FriendsGuildAsk("promote", item.who) end) end
            if CanGuildDemote and CanGuildDemote() then root:CreateButton("Demote...", function() B.FriendsGuildAsk("demote", item.who) end) end
            if CanGuildRemove and CanGuildRemove() then root:CreateButton("Remove from guild...", function() B.FriendsGuildAsk("remove", item.who) end) end
        end) end)
    local f = CreateFrame("Frame")
    f:RegisterEvent("GUILD_ROSTER_UPDATE")
    f:SetScript("OnEvent", Fill)
    return function()
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() elseif GuildRoster then GuildRoster() end
        Fill()
    end
end)

-- Ignore ------------------------------------------------------------------------------------------------------------
Page("ignore", "Ignore", nil, function(page)
    local tbl
    local function Fill()
        if not page:IsVisible() then return end
        local d, rows = B.FriendsData(), {}
        for i = 1, (C_FriendList and C_FriendList.GetNumIgnores and C_FriendList.GetNumIgnores() or 0) do
            local name = Plain(C_FriendList.GetIgnoreName(i))
            if name then name = name:gsub("%-$", ""); rows[#rows + 1] = { name = name, note = d.ignoreNote[name:lower()] or "" } end
        end
        tbl.Set(rows, "You are ignoring nobody.")
    end
    tbl = Table(page, -28, 0, { { key = "name", title = "Name", w = 130 }, { key = "note", title = "Your note", w = 208 } }, nil,
        function(owner, item)
            UI().Menu(owner, function(root)
                root:CreateTitle(item.name)
                root:CreateButton("Why (a note only you see)...", function()
                    local d, key = B.FriendsData(), item.name:lower()
                    UI().Ask("Why are they ignored?", d.ignoreNote[key], function(text) d.ignoreNote[key] = text ~= "" and text or nil; Fill() end)
                end)
                root:CreateButton("Stop ignoring", function() C_FriendList.DelIgnore(item.name) end)
            end)
        end)
    UI().Button(page, 140, "Ignore someone", function()
        UI().Ask("Who to ignore", "", function(name) name = Trim(name); if name ~= "" then C_FriendList.AddIgnore(name) end end)
    end):SetPoint("TOPLEFT", 2, -1)
    local f = CreateFrame("Frame")
    f:RegisterEvent("IGNORELIST_UPDATE")
    f:SetScript("OnEvent", Fill)
    return Fill
end)

-- Raid --------------------------------------------------------------------------------------------------------------
local HEALS = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
function B.FriendsRole(member)
    if member.role == "TANK" or member.tank then return 1 end
    if member.role == "HEALER" or (member.role ~= "DAMAGER" and HEALS[member.classFile or ""]) then return 2 end
    return 3
end

-- where everyone should stand. "roles": tanks, then healers, then the rest, filling group by group. "halves": the raid
-- split into two even sides in the first groups and the ones after. "oddeven": the two sides as odd and even groups
function B.FriendsRaidPlan(members, how)
    local list = {}
    for _, m in ipairs(members) do list[#list + 1] = m end
    table.sort(list, function(a, b)
        local x, y = B.FriendsRole(a), B.FriendsRole(b)
        if x ~= y then return x < y end
        if (a.classFile or "") ~= (b.classFile or "") then return (a.classFile or "") < (b.classFile or "") end
        return a.name < b.name
    end)
    local plan = {}
    if how == "roles" then
        for i, m in ipairs(list) do plan[m.name] = math.floor((i - 1) / 5) + 1 end
        return plan
    end
    local sides = { {}, {} }
    -- dealt out there and back, so each side gets its share of every role
    for i, m in ipairs(list) do
        local side = (i % 4 == 1 or i % 4 == 0) and 1 or 2
        table.insert(sides[side], m)
    end
    local groups = math.ceil(#sides[1] / 5)
    for s, side in ipairs(sides) do
        for i, m in ipairs(side) do
            local n = math.floor((i - 1) / 5)
            plan[m.name] = how == "oddeven" and (n * 2 + s) or ((s - 1) * groups + n + 1)
        end
    end
    return plan
end

-- one move toward the plan: who goes to which group, or which two change places
function B.FriendsRaidStep(members, plan)
    local count = {}
    for _, m in ipairs(members) do count[m.group] = (count[m.group] or 0) + 1 end
    for _, m in ipairs(members) do
        local want = plan[m.name]
        if want and want ~= m.group then
            if (count[want] or 0) < 5 then return "move", m.index, want end
            for _, other in ipairs(members) do
                if other.group == want and plan[other.name] ~= want then return "swap", m.index, other.index end
            end
        end
    end
end

local function Members()
    local out = {}
    for i = 1, (IsInRaid and IsInRaid() and GetNumGroupMembers() or 0) do
        local name, rank, group, level, class, file, zone, online, dead, role, looter, assigned = GetRaidRosterInfo(i)
        if name then
            name = name:gsub("%-$", "")
            out[#out + 1] = { index = i, name = name, rank = rank, group = group, level = level, class = class, classFile = file, zone = zone,
                online = online, dead = dead, tank = role == "MAINTANK", assist = role == "MAINASSIST", looter = looter, role = assigned }
        end
    end
    return out
end

-- what dragging these names onto a group (or onto one person in it) should do
function B.FriendsRaidDrop(members, names, group, onto)
    local byName, there, coming = {}, 0, {}
    for _, m in ipairs(members) do byName[m.name] = m end
    -- one person dropped on another changes places with them
    if #names == 1 and onto and onto ~= names[1] then
        local a, b = byName[names[1]], byName[onto]
        if a and b and a.group ~= b.group then return "swap", a.index, b.index end
        return nil
    end
    for _, n in ipairs(names) do if byName[n] and byName[n].group ~= group then coming[n] = group end end
    if not next(coming) then return nil end
    for _, m in ipairs(members) do if m.group == group then there = there + 1 end end
    for _ in pairs(coming) do there = there + 1 end
    if there > 5 then return "full" end
    return "plan", coming
end

-- who should be made an assistant: "all" the raid, or "guild" mates. Each is asked once, so taking it back sticks
function B.FriendsAssistList(members, mode, mates, done)
    local out = {}
    for _, m in ipairs(members) do
        if m.rank == 0 and not done[m.name] and (mode == "all" or (mode == "guild" and mates[m.name:lower()])) then
            done[m.name] = true
            out[#out + 1] = m.name
        end
    end
    return out
end

local function Promote(name)
    local promote = (C_PartyInfo and C_PartyInfo.PromoteToAssistant) or PromoteToAssistant
    if promote then promote(name) end
end

-- runs whether or not the window has been opened
local assistDone = {}
function B.FriendsAssist()
    if not (IsInRaid and IsInRaid()) then assistDone = {}; return end
    local mode = B.FriendsData().autoAssist
    if not mode or Fighting() or not (UnitIsGroupLeader and UnitIsGroupLeader("player")) then return end
    local mates = {}
    for i = 1, (GetNumGuildMembers and GetNumGuildMembers() or 0) do
        local name = Plain((GetGuildRosterInfo(i)))
        if name then mates[(name:gsub("%-$", "")):lower()] = true end
    end
    for _, name in ipairs(B.FriendsAssistList(Members(), mode, mates, assistDone)) do Promote(name) end
end

Page("raid", "Raid", 600, function(page)
    local tbl, plan, counts, Fill, grid, FillGrid, asList
    local picked = {}
    local ready = {}
    local function Lead() return UnitIsGroupLeader and UnitIsGroupLeader("player") or UnitIsGroupAssistant and UnitIsGroupAssistant("player") end
    local function Step()
        if not plan then return end
        if not Lead() then plan = nil; return end
        -- waits out a fight and carries on after it
        if Fighting() then return end
        local what, a, b = B.FriendsRaidStep(Members(), plan)
        if what == "move" then SetRaidSubgroup(a, b)
        elseif what == "swap" then SwapRaidSubgroup(a, b)
        else plan = nil end
    end
    local function Sort(how)
        if not Lead() then B.Print("Only the raid leader or an assistant can move people."); return end
        plan = B.FriendsRaidPlan(Members(), how)
        Step()
    end
    Fill = function()
        if not page:IsVisible() then return end
        local rows, roles = {}, { 0, 0, 0 }
        for _, m in ipairs(Members()) do
            local r = B.FriendsRole(m)
            roles[r] = roles[r] + 1
            local marks = {}
            if m.rank == 2 then marks[#marks + 1] = "Leader" elseif m.rank == 1 then marks[#marks + 1] = "Assist" end
            if m.tank then marks[#marks + 1] = "Main tank" end
            if m.assist then marks[#marks + 1] = "Main assist" end
            if m.looter then marks[#marks + 1] = "Looter" end
            if ready[m.name] ~= nil then marks[#marks + 1] = ready[m.name] and "|cff55ff77Ready|r" or "|cffff5555Not ready|r" end
            rows[#rows + 1] = { name = m.name, who = m.name, index = m.index, grp = m.group, level = m.level, class = m.class, classFile = m.classFile,
                role = r == 1 and "Tank" or r == 2 and "Healer" or "Damage", zone = m.dead and "dead" or not m.online and "offline" or m.zone,
                marks = table.concat(marks, ", "), rank = m.rank }
        end
        counts:SetText(#rows > 0 and (#rows .. " in raid: " .. roles[1] .. " tanks, " .. roles[2] .. " healers, " .. roles[3] .. " damage") or "")
        tbl.Set(rows, "You are not in a raid.")
        FillGrid(rows)
    end
    UI().Button(page, 100, "Ready check", function() if DoReadyCheck and Lead() then DoReadyCheck() end end):SetPoint("TOPLEFT", 2, -1)
    UI().Button(page, 110, "Sort by role", function() Sort("roles") end):SetPoint("TOPLEFT", 106, -1)
    UI().Button(page, 110, "Split in halves", function() Sort("halves") end):SetPoint("TOPLEFT", 220, -1)
    UI().Button(page, 130, "Split odd and even", function() Sort("oddeven") end):SetPoint("TOPLEFT", 334, -1)
    counts = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    counts:SetPoint("TOPLEFT", 6, -28)
    local function Assist(item)
        if not (UnitIsGroupLeader and UnitIsGroupLeader("player")) then return end
        if item.rank == 0 then Promote(item.who)
        elseif item.rank == 1 then
            local demote = (C_PartyInfo and C_PartyInfo.DemoteAssistant) or DemoteAssistant
            if demote then demote(item.who) end
        end
    end
    local function RaidMenu(owner, item)
        UI().Menu(owner, function(root)
            root:CreateTitle(item.who)
            root:CreateButton("Whisper", function() Whisper(item.who) end)
            if not Lead() or Fighting() then return end
            local to = root:CreateButton("Move to group")
            for g = 1, 8 do
                to:CreateButton("Group " .. g, function()
                    plan = nil
                    local n = 0
                    for _, m in ipairs(Members()) do if m.group == g then n = n + 1 end end
                    if n < 5 then SetRaidSubgroup(item.index, g) else B.Print("Group " .. g .. " is full.") end
                end)
            end
            if UnitIsGroupLeader("player") then
                if item.rank == 0 then root:CreateButton("Make assistant", function() Assist(item) end)
                elseif item.rank == 1 then root:CreateButton("Remove assistant", function() Assist(item) end) end
                root:CreateButton("Make raid leader", function() PromoteToLeader(item.who) end)
            end
        end)
    end

    -- the list, kept under its own frame so it can swap places with the grid
    asList = CreateFrame("Frame", nil, page)
    asList:SetAllPoints()
    tbl = Table(asList, -44, 0, { { key = "grp", title = "Group", w = 46 }, { key = "name", title = "Name", w = 130, class = true },
        { key = "level", title = "Level", w = 46, difficulty = true }, { key = "role", title = "Role", w = 66 }, { key = "zone", title = "Zone", w = 128 },
        { key = "marks", title = "Rank and ready", w = 162 } },
        function(item) Whisper(item.who) end, RaidMenu)
    tbl.sort = "grp"

    -- the grid: eight groups of five, dragged about with the mouse
    grid = CreateFrame("Frame", nil, page)
    grid:SetPoint("TOPLEFT", 0, -44); grid:SetPoint("BOTTOMRIGHT")
    local boxes = {}
    local function Drop(from)
        if not Lead() then B.Print("Only the raid leader or an assistant can move people."); return end
        if Fighting() then B.Print("People can be moved after the fight."); return end
        local group, onto
        for _, box in ipairs(boxes) do
            if box:IsMouseOver() then
                group = box.group
                for _, slot in ipairs(box.slots) do if slot.item and slot:IsShown() and slot:IsMouseOver() then onto = slot.item.who end end
            end
        end
        if not group then return end
        local names = {}
        if picked[from] then for name in pairs(picked) do names[#names + 1] = name end else names[1] = from end
        local what, a, b = B.FriendsRaidDrop(Members(), names, group, onto)
        if what == "swap" then plan = nil; SwapRaidSubgroup(a, b)
        elseif what == "plan" then plan = a; Step()
        elseif what == "full" then B.Print("Group " .. group .. " has no room for that.") end
        picked = {}
    end
    for g = 1, 8 do
        local box = CreateFrame("Frame", nil, grid, "BackdropTemplate")
        box:SetSize(143, 154)
        box:SetPoint("TOPLEFT", ((g - 1) % 4) * 146, -math.floor((g - 1) / 4) * 160)
        UI().Glass(box, 0.85)
        box.group, box.slots = g, {}
        local head = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        head:SetPoint("TOP", 0, -7); head:SetText("Group " .. g)
        B.FriendsPaint(function() local c = UI().Accent(); head:SetTextColor(c[1], c[2], c[3]); B.FriendsFont(head) end)
        for i = 1, 5 do
            local slot = CreateFrame("Button", nil, box)
            slot:SetSize(135, 24); slot:SetPoint("TOPLEFT", 4, -22 - (i - 1) * 25)
            slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            slot:RegisterForDrag("LeftButton")
            slot.back = slot:CreateTexture(nil, "BACKGROUND"); slot.back:SetAllPoints()
            local hi = slot:CreateTexture(nil, "HIGHLIGHT"); hi:SetAllPoints(); hi:SetColorTexture(1, 1, 1, 0.08)
            slot.badge = slot:CreateTexture(nil, "ARTWORK"); slot.badge:SetSize(20, 20); slot.badge:SetPoint("LEFT", 2, 0)
            slot.name = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            slot.name:SetPoint("LEFT", 25, 0); slot.name:SetPoint("RIGHT", -20, 0); slot.name:SetJustifyH("LEFT"); slot.name:SetWordWrap(false)
            B.FriendsPaint(function() B.FriendsFont(slot.name) end)
            slot.mark = slot:CreateTexture(nil, "OVERLAY"); slot.mark:SetSize(13, 13); slot.mark:SetPoint("RIGHT", -3, 0)
            slot:SetScript("OnClick", function(self, mouse)
                local item = self.item
                if not item then return end
                if mouse == "RightButton" then RaidMenu(self, item)
                elseif IsShiftKeyDown and IsShiftKeyDown() then picked[item.who] = not picked[item.who] or nil; Fill()
                elseif IsControlKeyDown and IsControlKeyDown() then Assist(item)
                elseif IsAltKeyDown and IsAltKeyDown() then Whisper(item.who) end
            end)
            slot:SetScript("OnDoubleClick", function(self) if self.item then Whisper(self.item.who) end end)
            slot:SetScript("OnDragStart", function(self)
                if not self.item then return end
                self.dragging = self.item.who
                local n = 0
                if picked[self.dragging] then for _ in pairs(picked) do n = n + 1 end end
                B.FriendsGhost(n > 1 and (n .. " people") or self.dragging)
            end)
            slot:SetScript("OnDragStop", function(self)
                local from = self.dragging
                self.dragging = nil
                B.FriendsGhost(nil)
                if from then Drop(from); Fill() end
            end)
            box.slots[i] = slot
        end
        boxes[g] = box
    end
    local READY = "Interface\\RaidFrame\\ReadyCheck-"
    FillGrid = function(rows)
        local used = {}
        for _, item in ipairs(rows) do
            local box = boxes[item.grp]
            used[item.grp] = (used[item.grp] or 0) + 1
            local slot = box and box.slots[used[item.grp]]
            if slot then
                slot.item = item
                B.FriendsBadge(slot.badge, item.classFile); slot.badge:Show()
                slot.name:SetText(item.who); slot.name:SetTextColor(ClassColour(item.classFile))
                local c = UI().Accent()
                if picked[item.who] then slot.back:SetColorTexture(c[1], c[2], c[3], 0.4) else slot.back:SetColorTexture(1, 1, 1, 0.05) end
                local mark = (ready[item.who] == true and (READY .. "Ready")) or (ready[item.who] == false and (READY .. "NotReady"))
                    or (item.rank == 2 and "Interface\\GroupFrame\\UI-Group-LeaderIcon")
                    or (item.rank == 1 and "Interface\\GroupFrame\\UI-Group-AssistantIcon")
                if mark then slot.mark:SetTexture(mark); slot.mark:Show() else slot.mark:Hide() end
            end
        end
        for g, box in ipairs(boxes) do
            for i = (used[g] or 0) + 1, 5 do
                local slot = box.slots[i]
                slot.item = nil
                slot.badge:Hide(); slot.mark:Hide(); slot.name:SetText("")
                slot.back:SetColorTexture(1, 1, 1, 0.02)
            end
        end
    end
    local function View()
        local list = B.FriendsData().raidList and true or false
        asList:SetShown(list); grid:SetShown(not list)
    end
    local view
    view = UI().Button(page, 70, "List", function()
        local d = B.FriendsData()
        d.raidList = not d.raidList or nil
        view.text:SetText(d.raidList and "Grid" or "List")
        View(); Fill()
    end)
    view:SetPoint("TOPLEFT", 508, -1)
    local MODES = { off = "all", all = "guild", guild = "off" }
    local SAYS = { off = "Auto assist: off", all = "Auto assist: everyone", guild = "Auto assist: guild" }
    local assist
    assist = UI().Button(page, 150, "", function()
        local d = B.FriendsData()
        local to = MODES[d.autoAssist or "off"]
        d.autoAssist = to ~= "off" and to or nil
        assist.text:SetText(SAYS[to])
        B.FriendsAssist()
    end)
    assist:SetPoint("TOPRIGHT", -2, -24)
    assist:SetHeight(18)
    assist.text:SetText(SAYS[B.FriendsData().autoAssist or "off"])
    view.text:SetText(B.FriendsData().raidList and "Grid" or "List")
    View()
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "READY_CHECK", "READY_CHECK_CONFIRM" }) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", function(_, event, unit, answer)
        if event == "READY_CHECK" then ready = {}
        elseif event == "READY_CHECK_CONFIRM" then
            local name = unit and GetUnitName and GetUnitName(unit, true)
            if name and not Secret(name) then ready[(name:gsub("%-$", ""))] = answer and true or false end
        elseif plan then C_Timer.After(0.2, Step) end
        Fill()
    end)
    return Fill
end)

-- feeds for other bars (LibDataBroker) ------------------------------------------------------------------------------
function B.FriendFeeds()
    -- the guild list is asked for once so that guild mates can be told apart, and auto assist watches the raid
    if C_GuildInfo and C_GuildInfo.GuildRoster and IsInGuild and IsInGuild() then C_GuildInfo.GuildRoster() end
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("GROUP_ROSTER_UPDATE")
    watch:SetScript("OnEvent", function() B.FriendsAssist() end)
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    if not ldb or ldb:GetDataObjectByName("BoxerUI Friends") then return end
    local function Open(key)
        local w = _G.BoxerUIFriends
        if not (w and w:IsShown()) then B.Friends(); w = _G.BoxerUIFriends end
        if w and w.Pick then w.Pick(key) end
    end
    ldb:NewDataObject("BoxerUI Friends", { type = "data source", label = "Friends", text = "Friends",
        icon = "Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon",
        OnClick = function() B.Friends() end,
        OnTooltipShow = function(tip)
            tip:AddLine("Friends online")
            local n = 0
            for _, e in ipairs(B.FriendsCollect()) do
                if e.online and n < 30 then n = n + 1; tip:AddDoubleLine(B.FriendName(e), B.FriendInfo(e), 0.55, 0.78, 1, 0.8, 0.8, 0.8) end
            end
            if n == 0 then tip:AddLine("Nobody is on.", 0.6, 0.6, 0.6) end
        end })
    ldb:NewDataObject("BoxerUI Guild", { type = "data source", label = "Guild", text = "Guild",
        icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
        OnClick = function() Open("guild") end,
        OnTooltipShow = function(tip)
            tip:AddLine("Guild online")
            local n = 0
            for i = 1, (GetNumGuildMembers and GetNumGuildMembers() or 0) do
                local name, _, _, level, _, zone, _, _, online, _, file = GetGuildRosterInfo(i)
                if online and n < 30 and Plain(name) then
                    n = n + 1
                    local r, g, b = ClassColour(file)
                    tip:AddDoubleLine((name:gsub("%-$", "")) .. " (" .. tostring(level) .. ")", Plain(zone) or "", r, g, b, 0.8, 0.8, 0.8)
                end
            end
            if n == 0 then tip:AddLine("Nobody to show.", 0.6, 0.6, 0.6) end
        end })
end
