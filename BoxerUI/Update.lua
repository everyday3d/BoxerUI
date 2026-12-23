-- Which BoxerUI is running, whether a newer one is out, and what is in it.
-- An addon cannot ask CurseForge anything, so it learns from other players who have a newer one: versions travel as hidden
-- messages in the guild and group, and the one who is behind then asks for that release's What's new lines.
--   "V|0.0.12"                        the version I run (guild at login, group when it changes, whisper back to an older one)
--   "Q"                               what is in yours?
--   "N|0.0.12|line|part|parts|text"   one piece of one line (line 0 is the release's name)
local ADDON, ns = ...
local B = ns.B

local PREFIX = "BXUPD"
local CHUNK, MAXLINES, MAXPARTS = 200, 8, 4

local function Secret(v) return issecretvalue and issecretvalue(v) end

function B.Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(ADDON, "Version") or "?"
end

-- 1 when a is newer than b, -1 when older, 0 when the same
local function Compare(a, b)
    local pa, pb = {}, {}
    for n in tostring(a):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in tostring(b):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then return x > y and 1 or -1 end
    end
    return 0
end

-- the newer release heard of: { version, from, title, lines }. Kept between logins, dropped once it is installed
function B.UpdateInfo()
    local db = B.DB()
    local u = db.update
    if u and Compare(u.version, B.Version()) <= 0 then db.update = nil; u = nil end
    return u
end

local function Send(msg, channel, target)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, channel, target) end
end

-- cut a line into pieces that fit a message, between words where it can and never through a letter
local function Split(text)
    local parts = {}
    while #text > CHUNK and #parts < MAXPARTS - 1 do
        local cut = text:sub(1, CHUNK + 1):match("^.*() ")
        if not cut or cut <= 1 then cut = CHUNK + 1 end
        while cut > 1 and (text:byte(cut) or 0) >= 128 and (text:byte(cut) or 0) < 192 do cut = cut - 1 end
        parts[#parts + 1] = text:sub(1, cut - 1)
        text = text:sub(cut)
    end
    parts[#parts + 1] = text:sub(1, CHUNK)
    return parts
end

-- my release's lines, as the messages to send
function B.UpdateMessages()
    local n = B.NOTES and B.NOTES[1]
    if not n or n.version ~= B.Version() then return {} end
    local out = {}
    local function Add(i, text)
        local parts = Split(text)
        for p, piece in ipairs(parts) do out[#out + 1] = string.format("N|%s|%d|%d|%d|%s", n.version, i, p, #parts, piece) end
    end
    Add(0, n.title or "")
    for i = 1, math.min(MAXLINES, #n.lines) do Add(i, n.lines[i]) end
    return out
end

local answered, greeted, told = {}, {}, {}
local asking      -- { from, version, got }

local function Changed() if B.UpdateOnChange then pcall(B.UpdateOnChange) end end

local function Answer(who)
    if answered[who] then return end
    answered[who] = true
    for i, msg in ipairs(B.UpdateMessages()) do
        -- the game lets only a few through at once, so the rest follow a second apart
        if i <= 5 or not (C_Timer and C_Timer.After) then Send(msg, "WHISPER", who)
        else C_Timer.After((i - 5) * 1.1, function() Send(msg, "WHISPER", who) end) end
    end
end

local function HeardVersion(version, sender, name)
    local side = Compare(version, B.Version())
    if side < 0 then
        -- they are behind: tell them, once
        if not greeted[sender] then greeted[sender] = true; Send("V|" .. B.Version(), "WHISPER", sender) end
        return
    end
    if side == 0 then return end
    local u = B.UpdateInfo()
    if u and (Compare(version, u.version) < 0 or (version == u.version and #u.lines > 0)) then return end
    B.DB().update = { version = version, from = name, lines = {} }
    asking = { from = sender, version = version, got = {} }
    Send("Q", "WHISPER", sender)
    if not told[version] then
        told[version] = true
        B.Print(name .. " runs a newer BoxerUI (" .. version .. ", you have " .. B.Version() .. "). /boxer shows what is in it.")
    end
    Changed()
end

-- a piece of the notes: taken only from the one I asked, and only as plain words
local function HeardNotes(rest, sender)
    if not asking or sender ~= asking.from then return end
    local version, line, part, parts, text = rest:match("^([%d%.]+)|(%d+)|(%d+)|(%d+)|(.*)$")
    line, part, parts = tonumber(line), tonumber(part), tonumber(parts)
    if version ~= asking.version or not line or line > MAXLINES or part < 1 or parts > MAXPARTS or part > parts then return end
    local u = B.UpdateInfo()
    if not u or u.version ~= version then return end
    local got = asking.got
    got[line] = got[line] or {}
    got[line][part] = text:sub(1, CHUNK):gsub("|", "")
    for p = 1, parts do if not got[line][p] then return end end
    got[line].whole = table.concat(got[line], "", 1, parts)
    -- pieces may land out of order: the lines are kept in the release's own order
    if line == 0 then u.title = got[0].whole end
    u.lines = {}
    for i = 1, MAXLINES do
        if got[i] and got[i].whole then u.lines[#u.lines + 1] = got[i].whole end
    end
    Changed()
end

function B.UpdateHeard(message, channel, sender)
    if Secret(message) or Secret(sender) or Secret(channel) then return end
    if type(message) ~= "string" or type(sender) ~= "string" then return end
    local name = sender:match("^([^%-]+)") or sender
    if name == UnitName("player") then return end
    local version = message:match("^V|([%d%.]+)$")
    if version and #version <= 20 then HeardVersion(version, sender, name)
    elseif message == "Q" then Answer(sender)
    elseif message:sub(1, 2) == "N|" then HeardNotes(message:sub(3), sender) end
end

local pending, loggedIn
local function Announce(guild)
    pending = false
    if guild and IsInGuild and IsInGuild() then Send("V|" .. B.Version(), "GUILD") end
    local channel = (IsInRaid and IsInRaid() and "RAID") or (IsInGroup and IsInGroup() and "PARTY")
    if channel then Send("V|" .. B.Version(), channel) end
end

local ev = CreateFrame("Frame")
B.updateEvents = ev
ev:SetScript("OnEvent", function(_, event, prefix, message, channel, sender)
    if event == "CHAT_MSG_ADDON" then
        if not Secret(prefix) and prefix == PREFIX then B.UpdateHeard(message, channel, sender) end
    elseif not (C_Timer and C_Timer.After) then
        return
    elseif event == "GROUP_ROSTER_UPDATE" then
        if pending then return end
        pending = true
        C_Timer.After(8, function() Announce(false) end)
    elseif not loggedIn then
        loggedIn = true
        C_Timer.After(18, function() Announce(true) end)
    end
end)

function B.UpdateStart()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
end
