-- The Guild page of BoxerUI's friends window: a header and message of the day, the roster with filters, notes, alts and
-- professions, and a log of who joined, left, ranked or levelled. Also the guild key, and the professions BoxerUI users
-- in a guild tell each other (can be switched off).
local ADDON, ns = ...
local B = ns.B

local PREFIX = "BoxerUIG"
local PROFS = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism", "Leatherworking", "Mining", "Skinning",
    "Tailoring", "Cooking", "Fishing", "First Aid" }
B.GUILD_PROFS = PROFS
local LEVELS = { { "Any level" }, { "1-19", 1, 19 }, { "20-39", 20, 39 }, { "40-59", 40, 59 }, { "60 and up", 60, 999 } }

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Plain(v) if v == nil or Secret(v) or v == "" then return nil end return v end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function Trim(s) return (s or ""):match("^%s*(.-)%s*$") end
local function Short(name) return (name:gsub("%-$", "")) end

local function Data()
    local d = B.FriendsData()
    d.guildData = d.guildData or {}
    local name = GetGuildInfo and Plain((GetGuildInfo("player"))) or "?"
    local g = d.guildData[name] or {}
    d.guildData[name] = g
    g.members, g.log, g.alts, g.prof = g.members or {}, g.log or {}, g.alts or {}, g.prof or {}
    return g, name
end
B.GuildData = Data

-- everyone the game has given us
function B.GuildRead()
    local out, total = {}, GetNumGuildMembers and GetNumGuildMembers() or 0
    for i = 1, total do
        local name, rank, rankIndex, level, class, zone, note, officer, online, _, file, _, _, _, _, _, guid = GetGuildRosterInfo(i)
        name = Plain(name)
        if name then
            out[#out + 1] = { index = i, who = Short(name), rank = Plain(rank) or "", rankIndex = rankIndex, level = level, class = class,
                classFile = file, zone = Plain(zone) or "", note = Plain(note) or "", officer = Plain(officer) or "", online = online, guid = guid }
        end
    end
    return out, total > 0 and #out == total
end

-- what changed since the last look. Someone is only said to have left when the whole roster was read
function B.GuildDiff(old, roster, complete, now)
    local events, seen = {}, {}
    local first = next(old) == nil
    local function Say(kind, who, text) events[#events + 1] = { t = now, kind = kind, who = who, text = text } end
    for _, m in ipairs(roster) do
        seen[m.who] = true
        local was = old[m.who]
        if not was then
            if not first then Say("joined", m.who, "joined the guild") end
        else
            if m.level and was.level and m.level > was.level then Say("level", m.who, "reached level " .. m.level) end
            if m.rankIndex and was.rankIndex and m.rankIndex ~= was.rankIndex then
                Say("rank", m.who, (m.rankIndex < was.rankIndex and "moved up to " or "moved down to ") .. m.rank)
            end
        end
        old[m.who] = { level = m.level, rank = m.rank, rankIndex = m.rankIndex }
    end
    if complete and not first then
        for who in pairs(old) do
            if not seen[who] then Say("left", who, "left the guild"); old[who] = nil end
        end
    end
    return events
end

function B.GuildRecord()
    if not (IsInGuild and IsInGuild()) then return end
    local g = Data()
    local roster, complete = B.GuildRead()
    -- a first look has to be the whole guild, or everyone read later would look new
    if #roster == 0 or (next(g.members) == nil and not complete) then return end
    for _, ev in ipairs(B.GuildDiff(g.members, roster, complete, time and time() or 0)) do table.insert(g.log, 1, ev) end
    for i = #g.log, 201, -1 do g.log[i] = nil end
end

-- professions named in a line of text
function B.GuildProfsIn(text)
    local low, out = " " .. (text or ""):lower() .. " ", {}
    for _, p in ipairs(PROFS) do
        if low:find(p:lower(), 1, true) or (p == "Blacksmithing" and low:find("[^%a]bs[^%a]")) then out[#out + 1] = p end
    end
    return out
end

-- "alt of Bo" or "Bo's alt" in a note names the main, if there is such a member
function B.GuildAltFromNote(note, names)
    local low = (note or ""):lower()
    local main = low:match("alt of ([^%s,;%.]+)") or low:match("([^%s,;%.]+)'s alt")
    if not main then return nil end
    for _, n in ipairs(names) do if n:lower() == main then return n end end
end

function B.GuildPass(m, f)
    if not f.everyone and not m.online then return false end
    if f.class and m.classFile ~= f.class then return false end
    if f.low and ((m.level or 0) < f.low or (m.level or 0) > f.high) then return false end
    if f.prof and not (" " .. (m.profs or "") .. " "):find(f.prof, 1, true) then return false end
    local want = f.search or ""
    if want == "" then return true end
    local hay = table.concat({ m.name or m.who, m.rank, m.zone, m.note, m.class or "", m.main or "", m.profs or "" }, " "):lower()
    return hay:find(want, 1, true) ~= nil
end

-- your own professions, and telling the guild's other BoxerUI users
function B.GuildMyProfs()
    local out, known, have = {}, {}, {}
    for _, p in ipairs(PROFS) do known[p] = true end
    local function Add(name, rank)
        if name and known[name] and not have[name] then have[name] = true; out[#out + 1] = name .. " " .. (rank or 0) end
    end
    if GetProfessions and GetProfessionInfo then
        local list = { GetProfessions() }
        for i = 1, 6 do if list[i] then local name, _, rank = GetProfessionInfo(list[i]); Add(name, rank) end end
    end
    if C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo then
        for i = 1, C_SkillInfo.GetNumSkillLines() do
            local line = C_SkillInfo.GetSkillLineInfo(i)
            if line and not line.isHeader then Add(line.name, line.rank or line.skillRank) end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank = GetSkillLineInfo(i)
            if not header then Add(name, rank) end
        end
    end
    return table.concat(out, ", ")
end

local lastSent, lastAsked = 0, 0
local function Send(text)
    if not (IsInGuild and IsInGuild()) or Fighting() or B.FriendsData().guildShare == false then return end
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "GUILD") end
end
local function Tell()
    local now = GetTime and GetTime() or 0
    if lastSent > 0 and now - lastSent < 60 then return end
    local mine = B.GuildMyProfs()
    if mine ~= "" then lastSent = now; Send("P:" .. mine) end
end

function B.GuildHeard(message, sender)
    if Secret(message) or Secret(sender) or not message then return end
    if message == "Q" then
        if C_Timer then C_Timer.After(2 + math.random() * 6, Tell) end
    elseif message:sub(1, 2) == "P:" and sender then
        -- only profession names and numbers are kept, whatever was sent
        local kept = {}
        for _, p in ipairs(PROFS) do
            local rank = message:match(p .. " (%d+)")
            if rank then kept[#kept + 1] = p .. " " .. rank:sub(1, 4) end
        end
        Data().prof[Short(sender:match("^[^%-]+") or sender)] = table.concat(kept, ", ")
    end
end

-- guild and officer chat, kept as it arrives so it is there when the page opens
local CHAT = { CHAT_MSG_GUILD = "g", CHAT_MSG_OFFICER = "o", CHAT_MSG_GUILD_ACHIEVEMENT = "a" }
B.guildChatShow = nil
function B.GuildChatAdd(kind, text, sender, guid)
    -- some fights hide what is said from addons: those lines stay in the game's own chat
    if Secret(text) or Secret(sender) or not (text and sender) then return end
    if Secret(guid) then guid = nil end
    local g = Data()
    g.chat = g.chat or {}
    local who = Short(sender:match("^[^%-]+") or sender)
    if kind == "a" and text:find("%%s") then text = text:gsub("%%s", who) end
    local class
    if guid and GetPlayerInfoByGUID then class = select(2, GetPlayerInfoByGUID(guid)) end
    if Secret(class) then class = nil end
    g.chat[#g.chat + 1] = { t = time and time() or 0, k = kind, who = who, text = text, class = class }
    while #g.chat > 150 do table.remove(g.chat, 1) end
    if B.guildChatShow then B.guildChatShow(g.chat[#g.chat]) end
end

function B.GuildChatLine(m)
    local when = date and date("%H:%M", m.t) or ""
    local c = RAID_CLASS_COLORS and m.class and RAID_CLASS_COLORS[m.class]
    local colour = c and string.format("%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) or "4fd1c4"
    local body = m.k == "o" and ("|cff40c040" .. m.text .. "|r") or m.k == "a" and ("|cffffd200" .. m.text .. "|r") or ("|cff40ff40" .. m.text .. "|r")
    local name = "|Hplayer:" .. m.who .. "|h|cff" .. colour .. m.who .. "|r|h"
    return "|cff6b7280" .. when .. "|r " .. (m.k == "o" and "|cff40c040[Officer]|r " or "") .. name .. (m.k == "a" and " " or ": ") .. body
end

function B.GuildSay(text, officer)
    text = Trim(text)
    if text == "" or not (IsInGuild and IsInGuild()) then return false end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        B.Print("The game is not letting addons talk right now. Use the chat box for this one.")
        return false
    end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if send then send(text:sub(1, 255), officer and "OFFICER" or "GUILD") end
    return true
end

-- secure buttons for what addon code may not do: the game's own command runs when you click. The window stands on its
-- own (never part of ours) and goes away when a fight starts
local COMMANDS = { promote = { "/guildpromote", "Promote" }, demote = { "/guilddemote", "Demote" }, remove = { "/guildremove", "Remove" },
    leave = { "/guildquit", "Leave" }, invite = { "/guildinvite", "Invite" } }
local confirm
function B.FriendsGuildAsk(kind, name)
    if Fighting() then B.Print("Guild changes wait until the fight is over."); return end
    local what, UI = COMMANDS[kind], B.FriendsUI
    if not confirm then
        confirm = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        confirm:SetSize(320, 88); confirm:SetPoint("CENTER", 0, 120); confirm:SetFrameStrata("FULLSCREEN_DIALOG"); confirm:EnableMouse(true)
        UI.Glass(confirm, 0.97)
        confirm.title = confirm:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        confirm.title:SetPoint("TOP", 0, -16)
        local yes = CreateFrame("Button", nil, confirm, "SecureActionButtonTemplate,BackdropTemplate")
        yes:SetSize(110, 24); yes:SetPoint("BOTTOMLEFT", 35, 14)
        UI.Glass(yes, 0.9)
        yes.text = yes:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        yes.text:SetPoint("CENTER")
        yes:RegisterForClicks("LeftButtonUp")
        yes:SetAttribute("useOnKeyDown", false)
        yes:SetAttribute("type", "macro")
        yes:HookScript("OnClick", function() if not Fighting() then confirm:Hide() end end)
        confirm.yes = yes
        UI.Button(confirm, 110, "Cancel", function() if not Fighting() then confirm:Hide() end end):SetPoint("BOTTOMRIGHT", -35, 14)
        confirm:RegisterEvent("PLAYER_REGEN_DISABLED")
        confirm:SetScript("OnEvent", function(self) self:Hide() end)
    end
    confirm.title:SetText(kind == "leave" and "Leave your guild?" or (what[2] .. " " .. name .. "?"))
    confirm.yes.text:SetText(what[2])
    confirm.yes:SetAttribute("macrotext", name and (what[1] .. " " .. name) or what[1])
    confirm:Show()
end

local function May(new, old)
    local fn = (C_GuildInfo and new and C_GuildInfo[new]) or (old and _G[old])
    return fn and fn() and true or false
end
local function SetNote(m, text, public)
    if C_GuildInfo and C_GuildInfo.SetNote and m.guid then C_GuildInfo.SetNote(m.guid, text, public)
    elseif public and GuildRosterSetPublicNote then GuildRosterSetPublicNote(m.index, text)
    elseif not public and GuildRosterSetOfficerNote then GuildRosterSetOfficerNote(m.index, text) end
end
local function Ago(t)
    local s = math.max(0, (time and time() or 0) - t)
    if s < 3600 then return math.floor(s / 60) .. "m ago" elseif s < 86400 then return math.floor(s / 3600) .. "h ago" end
    return math.floor(s / 86400) .. "d ago"
end

-- the page ----------------------------------------------------------------------------------------------------------
local function Build(page)
    local UI, Kit = B.FriendsUI, B.FriendsKit
    local tbl, logTbl, Fill, box
    local filter = { everyone = false }
    local view = B.FriendsData().guildView or "chat"

    local function Card(y, h)
        local card = CreateFrame("Frame", nil, page, "BackdropTemplate")
        card:SetPoint("TOPLEFT", 0, y); card:SetPoint("TOPRIGHT", 0, y); card:SetHeight(h)
        UI.Glass(card, 0.85)
        return card
    end
    local function Text(parent, font, point, x, y)
        local s = parent:CreateFontString(nil, "OVERLAY", font)
        s:SetPoint(point, x, y); s:SetJustifyH("LEFT")
        B.FriendsPaint(function() B.FriendsFont(s) end)
        return s
    end

    -- the banner: tabard, name, who is on, and the mix of classes online
    local head = Card(0, 62)
    local crest = head:CreateTexture(nil, "ARTWORK")
    crest:SetSize(44, 44); crest:SetPoint("LEFT", 10, 0); crest:SetTexture("Interface\\Icons\\INV_Shirt_GuildTabard_01")
    crest:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local name = Text(head, "GameFontNormalLarge", "TOPLEFT", 64, -10)
    local count = Text(head, "GameFontHighlightSmall", "TOPLEFT", 64, -30)
    local parts = {}
    local function ClassBar(roster)
        local tally, on = {}, 0
        for _, m in ipairs(roster) do
            if m.online and m.classFile then tally[m.classFile] = (tally[m.classFile] or 0) + 1; on = on + 1 end
        end
        local classes = {}
        for c in pairs(tally) do classes[#classes + 1] = c end
        table.sort(classes)
        local x, wide = 64, 500
        for i = 1, math.max(#classes, #parts) do
            local bit = parts[i]
            if not bit then
                bit = head:CreateTexture(nil, "ARTWORK")
                bit:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
                parts[i] = bit
            end
            local c = classes[i]
            if c then
                local w = math.max(2, math.floor(wide * tally[c] / on))
                local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
                bit:ClearAllPoints(); bit:SetPoint("BOTTOMLEFT", x, 8); bit:SetSize(w, 7)
                bit:SetVertexColor(col and col.r or 0.7, col and col.g or 0.7, col and col.b or 0.7)
                bit:Show(); x = x + w
            else bit:Hide() end
        end
    end

    local motdCard = Card(-66, 42)
    local motdHead = Text(motdCard, "GameFontNormalSmall", "TOPLEFT", 10, -7)
    motdHead:SetText("Message of the day")
    local motd = Text(motdCard, "GameFontHighlightSmall", "TOPLEFT", 10, -22)
    motd:SetPoint("RIGHT", -80, 0); motd:SetWordWrap(false)
    local edit = UI.Button(motdCard, 64, "Edit", function()
        UI.Ask("Message of the day", GetGuildRosterMOTD and GetGuildRosterMOTD() or "", function(text)
            local set = (C_GuildInfo and C_GuildInfo.SetMOTD) or GuildSetMOTD
            if set then set(text) end
        end)
    end)
    edit:SetPoint("RIGHT", -8, 0)

    local function Button(x, y, w, label, click)
        local b = UI.Button(page, w, label, click)
        b:SetPoint("TOPLEFT", x, y)
        return b
    end
    local roster, log = CreateFrame("Frame", nil, page), CreateFrame("Frame", nil, page)
    roster:SetPoint("TOPLEFT", 0, -140); roster:SetPoint("BOTTOMRIGHT")
    log:SetPoint("TOPLEFT", 0, -140); log:SetPoint("BOTTOMRIGHT")
    local chat = CreateFrame("Frame", nil, page)
    chat:SetPoint("TOPLEFT", 0, -140); chat:SetPoint("BOTTOMRIGHT")
    local said = CreateFrame("ScrollingMessageFrame", nil, chat)
    said:SetPoint("TOPLEFT", 8, -2); said:SetPoint("BOTTOMRIGHT", -8, 30)
    said:SetFontObject("GameFontHighlight"); said:SetJustifyH("LEFT"); said:SetFading(false); said:SetMaxLines(150)
    if STANDARD_TEXT_FONT and said.SetFont then said:SetFont(STANDARD_TEXT_FONT, 16, "") end
    if said.SetSpacing then said:SetSpacing(3) end
    B.FriendsPaint(function() B.FriendsFont(said) end)       -- the window's font and text size settings count too
    said:SetHyperlinksEnabled(true); said:EnableMouseWheel(true)
    said:SetScript("OnMouseWheel", function(self, way) if way > 0 then self:ScrollUp() else self:ScrollDown() end end)
    said:SetScript("OnHyperlinkClick", function(_, link, text, button)
        local who = link:match("^player:([^:]+)")
        if who then Kit.Whisper(who) elseif SetItemRef then SetItemRef(link, text, button) end
    end)
    local officer, say, channel = false, nil, nil
    local function Send()
        if B.GuildSay(say:GetText(), officer) then say:SetText("") end
    end
    say = Kit.Typing(chat, 420, 14, 0, "Say something to the guild...", Send)
    say:ClearAllPoints(); say:SetPoint("BOTTOMLEFT", 14, 2); say:SetMaxLetters(255)
    channel = UI.Button(chat, 70, "Guild", function()
        officer = not officer and May("CanSpeakInOfficerChat", nil)
        channel.text:SetText(officer and "Officer" or "Guild")
    end)
    channel:SetPoint("BOTTOMRIGHT", -76, 1)
    UI.Button(chat, 66, "Send", Send):SetPoint("BOTTOMRIGHT", -4, 1)
    local shownGuild
    local function Replay()
        local g, guild = Data()
        if shownGuild == guild then return end
        shownGuild = guild
        said:Clear()
        for _, m in ipairs(g.chat or {}) do said:AddMessage(B.GuildChatLine(m)) end
    end
    B.guildChatShow = function(m) if shownGuild then said:AddMessage(B.GuildChatLine(m)) end end

    local rosterTab, logTab, chatTab
    local function View(which)
        view = which
        roster:SetShown(view == "roster"); log:SetShown(view == "log"); chat:SetShown(view == "chat")
        B.FriendsData().guildView = view
        if view == "chat" then Replay() end
        chatTab.picked = view == "chat"
        rosterTab.picked, logTab.picked = view == "roster", view == "log"
        local a = UI.Accent()
        rosterTab:SetBackdropBorderColor(a[1], a[2], a[3], rosterTab.picked and 1 or 0.25)
        logTab:SetBackdropBorderColor(a[1], a[2], a[3], logTab.picked and 1 or 0.25)
        chatTab:SetBackdropBorderColor(a[1], a[2], a[3], chatTab.picked and 1 or 0.25)
        Fill()
    end
    chatTab = Button(0, -112, 54, "Chat", function() View("chat") end)
    rosterTab = Button(58, -112, 62, "Roster", function() View("roster") end)
    logTab = Button(124, -112, 50, "Log", function() View("log") end)
    local invite = Button(340, -112, 78, "Invite", function()
        UI.Ask("Who to invite to the guild", "", function(who)
            -- the game blocks an addon from inviting by itself: the confirm button runs the game's own command
            who = Trim(who):match("^[^%s;\n]*")
            if who ~= "" then B.FriendsGuildAsk("invite", who) end
        end)
    end)
    local share
    share = Button(178, -112, 158, "", function()
        local d = B.FriendsData()
        d.guildShare = d.guildShare == false and true or false
        share.text:SetText(d.guildShare == false and "Share professions: off" or "Share professions: on")
        if d.guildShare then lastSent = 0; Tell() end
    end)
    local leave = Button(422, -112, 78, "Leave", function() B.FriendsGuildAsk("leave") end)
    local gameWindow = Button(504, -112, 76, "Game's", function()
        if ToggleGuildFrame and not Fighting() then _G.BoxerUIFriends:Hide(); ToggleGuildFrame() end
    end)

    -- filters, each a button that opens its list
    box = Kit.Typing(roster, 180, 10, -2, "Search the guild...")
    box:HookScript("OnTextChanged", function() Fill() end)
    local function Chooser(x, w, label, fillMenu)
        local b
        b = UI.Button(roster, w, label, function()
            UI.Menu(b, function(root) fillMenu(root, function(text) b.text:SetText(text); Fill() end) end)
        end)
        b:SetPoint("TOPLEFT", x, -1)
        return b
    end
    Chooser(196, 96, "Any class", function(root, done)
        root:CreateButton("Any class", function() filter.class = nil; done("Any class") end)
        local seen = {}
        for _, m in ipairs(B.GuildRead()) do
            if m.classFile and not seen[m.classFile] then
                seen[m.classFile] = true
                root:CreateButton(m.class or m.classFile, function() filter.class = m.classFile; done(m.class or m.classFile) end)
            end
        end
    end)
    Chooser(296, 88, "Any level", function(root, done)
        for _, l in ipairs(LEVELS) do root:CreateButton(l[1], function() filter.low, filter.high = l[2], l[3]; done(l[1]) end) end
    end)
    Chooser(388, 108, "Any profession", function(root, done)
        root:CreateButton("Any profession", function() filter.prof = nil; done("Any profession") end)
        for _, p in ipairs(PROFS) do root:CreateButton(p, function() filter.prof = p; done(p) end) end
    end)
    local which
    which = UI.Button(roster, 80, "Online", function()
        filter.everyone = not filter.everyone
        which.text:SetText(filter.everyone and "Everyone" or "Online")
        if SetGuildRosterShowOffline then SetGuildRosterShowOffline(filter.everyone) end
        Fill()
    end)
    which:SetPoint("TOPLEFT", 500, -1)

    local function Menu(owner, item)
        local m = item.member
        Kit.PersonMenu(owner, item.who, function(root)
            local g = Data()
            local d, key = B.FriendsData(), "wow:" .. item.who:lower()
            root:CreateButton("Nickname...", function()
                UI.Ask("Nickname", d.nick[key], function(text) d.nick[key] = text ~= "" and text or nil; Fill() end)
            end)
            root:CreateButton("Is an alt of...", function()
                UI.Ask("Who is their main? (empty to clear)", g.alts[item.who], function(text)
                    text = Trim(text)
                    g.alts[item.who] = text ~= "" and text ~= item.who and text or nil
                    Fill()
                end)
            end)
            if May("CanEditPublicNote", "CanEditPublicNote") then
                root:CreateButton("Public note...", function() UI.Ask("Public note", m.note, function(text) SetNote(m, text, true) end) end)
            end
            if May("CanEditOfficerNote", "CanEditOfficerNote") then
                root:CreateButton("Officer note...", function() UI.Ask("Officer note", m.officer, function(text) SetNote(m, text, false) end) end)
            end
            if May(nil, "CanGuildPromote") then root:CreateButton("Promote...", function() B.FriendsGuildAsk("promote", item.who) end) end
            if May(nil, "CanGuildDemote") then root:CreateButton("Demote...", function() B.FriendsGuildAsk("demote", item.who) end) end
            if May(nil, "CanGuildRemove") then root:CreateButton("Remove from guild...", function() B.FriendsGuildAsk("remove", item.who) end) end
        end)
    end

    tbl = Kit.Table(roster, -28, 0, { { key = "name", title = "Name", w = 156, class = true }, { key = "level", title = "Level", w = 42, difficulty = true },
        { key = "class", title = "Class", w = 66, class = true }, { key = "rank", title = "Rank", w = 82 }, { key = "zone", title = "Zone", w = 104 },
        { key = "note", title = "Note", w = 128 } },
        function(item) Kit.Whisper(item.who) end, Menu)
    tbl.tip = function(row, item)
        if not GameTooltip then return end
        local m, g = item.member, Data()
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetText(item.name)
        GameTooltip:AddLine("Level " .. tostring(m.level) .. " " .. (m.class or "") .. ", " .. m.rank, 1, 1, 1)
        if m.note ~= "" then GameTooltip:AddLine("Note: " .. m.note, 1, 0.82, 0.2, true) end
        if m.officer ~= "" and May("CanViewOfficerNote", "CanViewOfficerNote") then GameTooltip:AddLine("Officers: " .. m.officer, 0.4, 0.9, 0.4, true) end
        if m.profs and m.profs ~= "" then GameTooltip:AddLine(m.profs, 0.5, 0.9, 0.85, true) end
        local main = m.main or item.who
        local alts = {}
        for alt, of in pairs(g.alts) do if of == main then alts[#alts + 1] = alt end end
        table.sort(alts)
        if m.main then GameTooltip:AddLine("Alt of " .. m.main, 0.7, 0.75, 0.9) end
        if #alts > 0 then GameTooltip:AddLine("Alts: " .. table.concat(alts, ", "), 0.7, 0.75, 0.9, true) end
        GameTooltip:Show()
    end

    logTbl = Kit.Table(log, -2, 0, { { key = "when", title = "When", w = 90 }, { key = "name", title = "Name", w = 160 },
        { key = "text", title = "What happened", w = 328 } }, function(item) Kit.Whisper(item.name) end,
        function(owner, item) Kit.PersonMenu(owner, item.name) end)

    Fill = function()
        if not page:IsVisible() then return end
        local inGuild = IsInGuild and IsInGuild()
        local g, guild = Data()
        local all = B.GuildRead()
        local total = GetNumGuildMembers and GetNumGuildMembers() or 0
        local on, names = 0, {}
        for _, m in ipairs(all) do if m.online then on = on + 1 end; names[#names + 1] = m.who end
        local rank = inGuild and GetGuildInfo and select(2, GetGuildInfo("player"))
        name:SetText(inGuild and guild or "No guild")
        count:SetText(inGuild and (on .. " online of " .. total .. (rank and ("   |cff8a93a0You are " .. rank .. "|r") or "")) or "You are not in a guild.")
        ClassBar(all)
        local words = GetGuildRosterMOTD and Plain(GetGuildRosterMOTD()) or ""
        motd:SetText(words ~= "" and words or "Nothing set.")
        edit:SetShown(inGuild and May("CanEditMOTD", "CanEditMOTD") or false)
        invite:SetShown(inGuild and May("CanInvite", "CanGuildInvite") or false)
        leave:SetShown(inGuild and true or false)

        local d, rows = B.FriendsData(), {}
        filter.search = Trim(box:GetText()):lower()
        for _, m in ipairs(all) do
            m.main = g.alts[m.who] or B.GuildAltFromNote(m.note, names)
            local profs = g.prof[m.who]
            if not profs or profs == "" then profs = table.concat(B.GuildProfsIn(m.note), ", ") end
            m.profs = profs
            local nick = d.nick["wow:" .. m.who:lower()]
            local shown = nick and (nick .. " (" .. m.who .. ")") or m.who
            m.name = m.main and (shown .. " > " .. m.main) or shown
            if B.GuildPass(m, filter) then
                rows[#rows + 1] = { name = m.name, who = m.who, level = m.level, class = m.class, classFile = m.classFile, rank = m.rank,
                    zone = m.online and m.zone or "offline", note = m.note, member = m }
            end
        end
        tbl.Set(rows, inGuild and "Nobody fits." or "You are not in a guild.")
        local events = {}
        for _, ev in ipairs(g.log) do events[#events + 1] = { when = Ago(ev.t), name = ev.who, text = ev.text } end
        logTbl.Set(events, "Nothing yet. Joins, leaves, ranks and levels show here from now on.")
    end

    share.text:SetText(B.FriendsData().guildShare == false and "Share professions: off" or "Share professions: on")
    local f = CreateFrame("Frame")
    f:RegisterEvent("GUILD_ROSTER_UPDATE")
    pcall(f.RegisterEvent, f, "GUILD_MOTD")
    f:SetScript("OnEvent", function() Fill() end)
    View(view)

    return function()
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() elseif GuildRoster then GuildRoster() end
        local now = GetTime and GetTime() or 0
        if lastAsked == 0 or now - lastAsked > 600 then lastAsked = now; Send("Q") end
        if view == "chat" then Replay() end
        Fill()
    end
end

B.friendTabs = B.friendTabs or {}
table.insert(B.friendTabs, math.min(2, #B.friendTabs + 1), { key = "guild", label = "Guild", wide = 600, build = Build })

-- the guild key opens ours, by a binding of our own over the game's
local keys
function B.GuildBindKey()
    if not (keys and SetOverrideBindingClick and GetBindingKey) or Fighting() then return end
    ClearOverrideBindings(keys)
    if B.FriendsData().guildKey == false then return end
    for _, key in ipairs({ GetBindingKey("TOGGLEGUILDTAB") }) do SetOverrideBindingClick(keys, false, key, "BoxerUIGuildKey") end
end

function B.GuildOpen()
    local w = _G.BoxerUIFriends
    if w and w:IsShown() and w.tab == "guild" then w:Hide(); return end
    if not (w and w:IsShown()) then B.Friends(); w = _G.BoxerUIFriends end
    if w and w.Pick then w.Pick("guild") end
end

function B.GuildStart()
    keys = CreateFrame("Button", "BoxerUIGuildKey", UIParent)
    keys:SetScript("OnClick", function() B.GuildOpen() end)
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "GUILD_ROSTER_UPDATE", "CHAT_MSG_ADDON", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
        pcall(f.RegisterEvent, f, e)
    end
    for e in pairs(CHAT) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", function(_, event, prefix, message, _, sender, ...)
        if CHAT[event] then
            -- for chat the first two are the words and who said them; the speaker's id is the twelfth (the eighth of what is left)
            B.GuildChatAdd(CHAT[event], prefix, message, (select(8, ...)))
            return
        end
        if event == "CHAT_MSG_ADDON" then
            if not Secret(prefix) and prefix == PREFIX then B.GuildHeard(message, sender) end
        elseif event == "GUILD_ROSTER_UPDATE" then B.GuildRecord()
        else
            B.GuildBindKey()
            if event == "PLAYER_ENTERING_WORLD" and C_Timer then C_Timer.After(15, Tell) end
        end
    end)
    B.GuildBindKey()
end
