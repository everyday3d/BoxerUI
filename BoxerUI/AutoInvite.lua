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
