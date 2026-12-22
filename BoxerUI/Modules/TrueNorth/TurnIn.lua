-- Made from TrueNorth\TurnIn.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Hand in finished quests by myself (Options: "Hand in finished quests for me"). Off to start with.
--   - only quests that are finished are handed in; nothing is accepted
--   - when a quest offers a choice of rewards, it is NOT picked for me: I choose
--   - hold Shift while talking to someone to do it by hand
--   - stays quiet when Another of our addons is installed, which has the same option (so two add-ons never click the same quest)
local ADDON, host = ...
if host.B.ModuleSkip('TrueNorth', 'truenorth') then return end
host.mods = host.mods or {}
host.mods.TrueNorth = host.mods.TrueNorth or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.TrueNorth
local addon = ns.addon

-- BoxerUI hands quests in too, when its own option is on: then it does it and this stays quiet
local function Other()
    if type(_G.ForeverLazy_HandsInQuests) == "function" then
        local ok, v = pcall(_G.ForeverLazy_HandsInQuests)
        return ok and v == true
    end
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded and false or false      -- (an older BoxerUI: it is there, so leave it to it)
end

local function On()
    local db = addon.GetDB()
    if not (db and db.autoTurnIn == true) then return false end
    if IsShiftKeyDown and IsShiftKeyDown() then return false end
    return not Other()
end

local function Later(fn)
    if C_Timer and C_Timer.After then C_Timer.After(0.15, function() pcall(fn) end) else pcall(fn) end
end

-- talking to someone who has quests (the newer gossip window)
local function Gossip()
    if not (C_GossipInfo and C_GossipInfo.GetActiveQuests) then return end
    for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
        if q.isComplete and q.questID then C_GossipInfo.SelectActiveQuest(q.questID); return end
    end
end

-- the older greeting window (a list of quests, no gossip)
local function Greeting()
    if not GetNumActiveQuests then return end
    for i = 1, GetNumActiveQuests() do
        local _, isComplete = GetActiveTitle(i)
        if isComplete then SelectActiveQuest(i); return end
    end
end

addon.TurnInElsewhere = Other

local ev = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_PROGRESS", "QUEST_COMPLETE", "GOSSIP_SHOW", "QUEST_GREETING" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if not On() then return end
    if event == "QUEST_COMPLETE" then
        local n = GetNumQuestChoices and GetNumQuestChoices() or 0
        if n > 1 then return end            -- a choice of rewards: always mine to make
        if GetQuestReward then Later(function() GetQuestReward(n == 1 and 1 or nil) end) end
    elseif event == "QUEST_PROGRESS" then
        if IsQuestCompletable and IsQuestCompletable() and CompleteQuest then Later(CompleteQuest) end
    elseif event == "GOSSIP_SHOW" then
        Later(Gossip)
    elseif event == "QUEST_GREETING" then
        Later(Greeting)
    end
end)
