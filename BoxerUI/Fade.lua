-- BoxerUI's panels (and what sits on them) fade away when nothing is going on, and come back with activity:
--   left   : follows the chat window (Gabby fades by itself; the panel behind it goes with it)
--   right  : the meter and the icons - back for combat, whispers, or the mouse
--   tracker: the quest tracker - gone while you have no quests in this zone; otherwise back for quest changes or the mouse.
--            The mouse over it always brings it back.
-- Nothing fades while the welcome tour is up (B.touring, set by Welcome.lua).
-- Switch off with /boxer fade off.
local ADDON, ns = ...
local B = ns.B

local QUIET = 20            -- seconds of nothing before a panel goes
local shade = { left = 1, right = 1, tracker = 1 }
local woke = { left = 0, right = 0, tracker = 0 }

function B.FadeOn() return B.DB().panelFade ~= false end

local function Now() return GetTime and GetTime() or 0 end
local function Wake(key) woke[key] = Now() end

local function Panel(key) return _G["BoxerUI" .. key:sub(1, 1):upper() .. key:sub(2) .. "Panel"] end

-- the frames that sit on a panel but are not its children
local function Parts(key)
    local list = {}
    if key == "right" then
        for _, n in ipairs({ "BoxerUIHearthButton", "BoxerUIBagButton", "BoxerUIMenuButton", "BoxerUI_Button",
            "BoxerUISettingsButton", "BoxerUIFriendsButton", "BoxerUIDurabilityButton", "BoxerUIFeedButton" }) do list[#list + 1] = _G[n] end
        if B.MapLowOn and B.MapLowOn() and _G.CubbyholeButton then list[#list + 1] = _G.CubbyholeButton end
        if B.meterWindow and not (B.MapTabOpen and B.MapTabOpen()) then list[#list + 1] = B.meterWindow end
        if B.detailsDocked then
            list[#list + 1] = _G.DetailsBaseFrame1
            list[#list + 1] = _G.DetailsRowFrame1
        end
    elseif key == "tracker" then
        list[#list + 1] = _G.Questie_BaseFrame
    end
    return list
end

-- is the mouse inside this frame's rectangle? (worked out from the cursor, so it does not matter how see-through the frame is)
local function Inside(f)
    if not (f and f.GetRect and f.GetEffectiveScale and GetCursorPosition) then return false end
    local l, b, w, h = f:GetRect()
    if not l then return false end
    local s = f:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / s, cy / s
    return cx >= l - 4 and cx <= l + w + 4 and cy >= b - 4 and cy <= b + h + 4
end

local function Over(key)
    local p = Panel(key)
    if p and p:IsShown() and Inside(p) then return true end
    for _, f in ipairs(Parts(key)) do
        if f and f.IsShown and f:IsShown() and Inside(f) then return true end
    end
    -- the meter's tabs stand above the panel: the mouse on them brings it back too (they fade as the meter's children)
    local tabs = key == "right" and _G.Deepster_MeterButtons
    if tabs and tabs.IsShown and tabs:IsShown() and Inside(tabs) then return true end
    local theirs = key == "right" and _G.BoxerUI_DetailsButtons
    if theirs and theirs.IsShown and theirs:IsShown() and Inside(theirs) then return true end
    return false
end
local function Apply(key, a)
    local p = Panel(key)
    if p and p.SetAlpha then p:SetAlpha(a) end
    for _, f in ipairs(Parts(key)) do if f and f.SetAlpha then pcall(f.SetAlpha, f, a) end end
end

-- how many quests in the journal belong to the zone you are in (nil when the game cannot say)
local zoneQuests
local function CountZoneQuests()
    local Q = _G.C_QuestLog
    if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then zoneQuests = nil; return end
    local ok, n = pcall(Q.GetNumQuestLogEntries)
    if not ok or type(n) ~= "number" then zoneQuests = nil; return end
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
    local sub = (GetSubZoneText and GetSubZoneText()) or ""
    local header, count, sawMap = nil, 0, false
    for i = 1, n do
        local okI, info = pcall(Q.GetInfo, i)
        if okI and type(info) == "table" then
            if info.isHeader then header = info.title
            else
                -- on this map, or filed under this zone's name in the journal
                if info.isOnMap or (header and (header == zone or header == sub)) then count = count + 1 end
            end
        end
    end
    zoneQuests = count
end
function B.ZoneQuests() return zoneQuests end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER",
    "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "SUPER_TRACKING_CHANGED",
    "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event:find("QUEST") or event:find("ZONE") or event == "PLAYER_ENTERING_WORLD" then CountZoneQuests() end
    if event:find("ZONE") or event == "PLAYER_ENTERING_WORLD" then return end
    if event:find("QUEST") or event == "SUPER_TRACKING_CHANGED" then Wake("tracker") else Wake("right") end
end)

local tick = 0
ev:SetScript("OnUpdate", function(_, elapsed)
    tick = tick + elapsed
    if tick < 0.03 then return end
    local dt = tick; tick = 0
    -- Gabby tells us how far its window has faded
    local g = ns.mods and ns.mods.Gabby
    if g and g.addon and not g.addon.ShadeHook then g.addon.ShadeHook = function(a) B.chatShade = a end end
    -- the welcome tour points at these parts, so they all stay up until it closes (and the usual quiet time after)
    local touring = B.touring
    if touring then
        for k in pairs(woke) do Wake(k) end
        if g and g.addon and g.addon.ChatWake then g.addon.ChatWake() end
    end
    local on = B.FadeOn() and not touring
    for key in pairs(shade) do
        local p = Panel(key)
        if p and p:IsShown() then
            local want = 1
            if key == "right" and B.MapTabOpen and B.MapTabOpen() then Wake(key) end
            if on then
                if key == "left" then
                    if g and g.addon then
                        -- the mouse anywhere over the panel wakes the chat (its own box is a little smaller than the panel)
                        if Over(key) and g.addon.ChatWake then g.addon.ChatWake() end
                        -- Gabby only reports a change once it starts fading, so until then the chat is fully shown
                        want = B.chatShade or 1
                    else
                        if Over(key) or (InCombatLockdown and InCombatLockdown()) then Wake(key) end
                        want = (Now() - woke[key] > QUIET) and 0 or 1
                    end
                elseif key == "tracker" then
                    -- no quests here: gone, until the mouse is over it; with quests: the usual quiet-time fade
                    if Over(key) then Wake(key); want = 1
                    elseif zoneQuests == 0 then want = 0
                    else want = (Now() - woke[key] > QUIET) and 0 or 1 end
                else
                    if Over(key) or (InCombatLockdown and InCombatLockdown()) and key == "right" then Wake(key) end
                    if key == "right" and B.DB and (_G.UnitAffectingCombat and UnitAffectingCombat("player")) then Wake(key) end
                    want = (Now() - woke[key] > QUIET) and 0 or 1
                end
            end
            if shade[key] ~= want then
                shade[key] = shade[key] + (want - shade[key]) * math.min(1, dt * (want > shade[key] and 14 or 3))
                if math.abs(shade[key] - want) < 0.02 then shade[key] = want end
                Apply(key, shade[key])
            end
        end
    end
end)

for k in pairs(woke) do woke[k] = Now() end
