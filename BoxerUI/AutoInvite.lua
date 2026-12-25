-- BoxerUI's auto-accept: says yes to a group invite from a friend (your list or Battle.net), a guildmate, or both. Each is its
-- own tick and both are off to start with. An invite from anyone else is left for you to answer.
local ADDON, ns = ...
local B = ns.B

function B.InviteFriendsOn() return B.DB().inviteFriends == true end
function B.InviteGuildOn() return B.DB().inviteGuild == true end
function B.SetInviteFriends(on) B.DB().inviteFriends = on and true or false end
function B.SetInviteGuild(on) B.DB().inviteGuild = on and true or false end

local function Ask(fn, ...)
    if not fn then return false end
    local ok, v = pcall(fn, ...)
    if not ok or (issecretvalue and issecretvalue(v)) then return false end
    return v and true or false
end

local function Friend(guid)
    if Ask(C_FriendList and C_FriendList.IsFriend, guid) then return true end
    return Ask(C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID, guid)
end

local function Guildie(guid)
    return Ask(IsGuildMember, guid) or Ask(C_GuildInfo and C_GuildInfo.MemberExistsByGUID, guid)
end

-- "friend" or "guildmate" when the invite should be taken, else nil
function B.InviteFrom(guid)
    if (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" or guid == "" then return nil end
    if B.InviteFriendsOn() and Friend(guid) then return "friend" end
    if B.InviteGuildOn() and Guildie(guid) then return "guildmate" end
end

-- the game's own invite box declines the group when it closes unanswered, so it is told it was answered first
local function CloseBox()
    if not StaticPopup_Hide then return end
    for i = 1, _G.STATICPOPUP_NUMDIALOGS or 4 do
        local f = _G["StaticPopup" .. i]
        if f and f.which == "PARTY_INVITE" then f.inviteAccepted = 1 end
    end
    StaticPopup_Hide("PARTY_INVITE")
end

local ev = CreateFrame("Frame")
B.inviteEvents = ev
ev:SetScript("OnEvent", function(_, _, name, _, _, _, _, _, guid)
    local who = B.InviteFrom(guid)
    if not (who and AcceptGroup) then return end
    AcceptGroup()
    -- the box is made after this event: close it a moment later
    if C_Timer and C_Timer.After then C_Timer.After(0, CloseBox) else CloseBox() end
    if not (issecretvalue and issecretvalue(name)) and name then B.Print("joined " .. name .. "'s group (your " .. who .. ")") end
end)
pcall(ev.RegisterEvent, ev, "PARTY_INVITE_REQUEST")

--------------------------------------------------------------------------------
-- Thanks for buffs: a /thank (or a bow, cheer, hello) at a player outside your group who gives you a long buff. Off to
-- start with. Only an emote: the game will not let an addon say a chat line without a key press.
--------------------------------------------------------------------------------
local EMOTES = { "THANK", "BOW", "CHEER", "HELLO" }
local NAMES = { "thank", "bow", "cheer", "hello" }
local thanked, waiting, last, quietUntil = {}, {}, -1000, 0

function B.ThanksOn() return B.DB().thanks == true end
function B.SetThanks(on) B.DB().thanks = on and true or false end
function B.ThanksEmote() return B.DB().thanksEmote or 1 end
function B.SetThanksEmote(i) B.DB().thanksEmote = (i - 1) % #EMOTES + 1 end
function B.ThanksWord(i) return "/" .. (NAMES[i] or "thank") end

local function Hidden(...) return issecretvalue and ((...) ~= nil) and issecretvalue((...)) end
local function Now() return GetTime and GetTime() or 0 end
local function Fighting() return InCombatLockdown and InCombatLockdown() end
local function OtherDoesIt()
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded and loaded("OneForAll") and true or false
end
local function InGroup(guid)
    if not (UnitGUID and IsInGroup and IsInGroup()) then return false end
    local raid = IsInRaid and IsInRaid()
    for i = 1, raid and 40 or 4 do
        local g = UnitGUID((raid and "raid" or "party") .. i)
        if not Hidden(g) and g == guid then return true end
    end
    return false
end

local function Say(guid)
    local name = waiting[guid]
    if not name then return end
    if not B.ThanksOn() then waiting[guid] = nil return end
    -- in a fight, or just after another: a little later
    if Fighting() or Now() - last < 3 then
        if C_Timer and C_Timer.After then C_Timer.After(3, function() Say(guid) end) end
        return
    end
    waiting[guid] = nil
    thanked[guid], last = Now(), Now()
    local token = EMOTES[B.ThanksEmote()] or "THANK"
    if C_ChatInfo and C_ChatInfo.PerformEmote then pcall(C_ChatInfo.PerformEmote, token, name)
    elseif DoEmote then pcall(DoEmote, token, name) end
end

-- one buff the game has just told us about
function B.ThankFor(a)
    if not B.ThanksOn() or OtherDoesIt() or Fighting() or Now() < quietUntil or type(a) ~= "table" then return false end
    local helpful, duration, expires, id = a.isHelpful, a.duration, a.expirationTime, a.auraInstanceID
    if Hidden(helpful) or Hidden(duration) or Hidden(expires) or Hidden(id) then return false end
    if not helpful or type(duration) ~= "number" or type(expires) ~= "number" then return false end
    if duration <= 120 or math.abs(expires - duration - Now()) > 3 then return false end
    local guid
    if C_UnitAuras and C_UnitAuras.GetAuraCasterGUID and id then
        local ok, v = pcall(C_UnitAuras.GetAuraCasterGUID, "player", id)
        if ok then guid = v end
    end
    local unit = a.sourceUnit
    if not guid and not Hidden(unit) and type(unit) == "string" and UnitGUID then guid = UnitGUID(unit) end
    if Hidden(guid) or type(guid) ~= "string" or not guid:find("^Player%-") then return false end
    if (UnitGUID and guid == UnitGUID("player")) or InGroup(guid) or waiting[guid] then return false end
    if thanked[guid] and Now() - thanked[guid] < 300 then return false end
    local name
    if GetPlayerInfoByGUID then local ok, v = pcall(function() return (select(6, GetPlayerInfoByGUID(guid))) end); if ok then name = v end end
    if Hidden(name) or type(name) ~= "string" or name == "" then return false end
    waiting[guid] = name
    if C_Timer and C_Timer.After then C_Timer.After(1, function() Say(guid) end) else Say(guid) end
    return true
end

local buffs = CreateFrame("Frame")
B.thanksEvents = buffs
buffs:SetScript("OnEvent", function(_, event, _, info)
    -- after a loading screen the game reports every buff again: wait for quiet
    if event == "PLAYER_ENTERING_WORLD" then quietUntil = Now() + 6 return end
    if type(info) ~= "table" or Hidden(info.isFullUpdate) or info.isFullUpdate then return end
    local added = info.addedAuras
    if Hidden(added) or type(added) ~= "table" then return end
    for _, a in ipairs(added) do pcall(B.ThankFor, a) end
end)
pcall(buffs.RegisterEvent, buffs, "PLAYER_ENTERING_WORLD")
if buffs.RegisterUnitEvent then pcall(buffs.RegisterUnitEvent, buffs, "UNIT_AURA", "player") end
