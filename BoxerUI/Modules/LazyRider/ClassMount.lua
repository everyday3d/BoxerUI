-- Made from LazyRider\ClassMount.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Class mounts: a note in chat when a paladin or warlock reaches the level for their own mount, saying where the quest starts.
-- Once for each step on each character, and only until the mount is learned. /rider mount says it again.
-- Quest ids and places come from the WoW Forever quest data (Questie).
local ADDON, host = ...
if host.B.ModuleSkip('LazyRider', 'lazyrider') then return end
host.mods = host.mods or {}
host.mods.LazyRider = host.mods.LazyRider or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.LazyRider
local addon = ns.addon

local STEPS = {
    { class = "PALADIN", level = 40, side = "Alliance", key = "pal40", done = { 1661 }, spells = { 13819 },
      text = "You can get your Warhorse now. Go to Duthorian Rall in the Cathedral of Light in Stormwind (The Tome of Nobility)." },
    { class = "PALADIN", level = 40, side = "Horde", key = "pal40", done = { 94971 }, spells = { 13819, 34769 },
      text = "You can get your Warhorse now. Garen Largo in the Undercity sends you to Danitha Morr at Bandarion Keep in Tirisfal Glades (A Paladin's Steed)." },
    { class = "WARLOCK", level = 40, key = "wl40", done = { 4490 }, spells = { 5784 },
      text = "You can get your Felsteed now. Your warlock trainer sends you to Strahad Farsan in Ratchet, in the Barrens (Summon Felsteed)." },
    { class = "PALADIN", level = 60, side = "Alliance", key = "pal60", done = { 7647 }, spells = { 23214 },
      text = "Your Charger quests are open. Duthorian Rall in the Cathedral of Light sends you to Lord Grayson Shadowbreaker, also in Stormwind. It's a long chain that ends in Scholomance." },
    { class = "PALADIN", level = 60, side = "Horde", key = "pal60", done = { 97185 }, spells = { 23214, 34767 },
      text = "Your Charger quests are open. Your paladin trainer in Thunder Bluff or the Undercity sends you to Danitha Morr at Bandarion Keep in Tirisfal Glades (A Worthy Endeavor)." },
    { class = "WARLOCK", level = 60, key = "wl60", done = { 7631 }, spells = { 23161 },
      text = "Your Dreadsteed quests are open. Go to Mor'zul Bloodbringer in the Burning Steppes. It's a long chain that ends in Dire Maul." },
}
addon.MountSteps = STEPS

local function Known(id)
    if IsSpellKnown and IsSpellKnown(id) then return true end
    return IsPlayerSpell and IsPlayerSpell(id) and true or false
end
local function Finished(id)
    local f = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    return f and f(id) and true or false
end
local function Have(step)
    for _, id in ipairs(step.spells) do if Known(id) then return true end end
    for _, id in ipairs(step.done) do if Finished(id) then return true end end
    return false
end
local function Me() return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "") end

-- The notes for this character. `force` says them again (and says when there is nothing to fetch).
function addon.MountNotes(force, level)
    local db = addon.GetDB and addon.GetDB()
    if not db then return end
    if db.mountTips == false and not force then return end
    local class = UnitClass and select(2, UnitClass("player"))
    local side = UnitFactionGroup and UnitFactionGroup("player")
    level = level or (UnitLevel and UnitLevel("player")) or 0
    if class ~= "PALADIN" and class ~= "WARLOCK" then
        if force then addon.Print("Only paladins and warlocks have their own mounts to fetch.") end
        return
    end
    db.mountTold = db.mountTold or {}
    local told = db.mountTold[Me()] or {}
    db.mountTold[Me()] = told
    local said, waiting = false, nil
    for _, step in ipairs(STEPS) do
        if step.class == class and (not step.side or step.side == side) then
            if level < step.level then
                waiting = waiting or step.level
            elseif not Have(step) and (force or not told[step.key]) then
                told[step.key] = true
                addon.Print(step.text)
                said = true
            end
        end
    end
    if force and not said then
        if waiting then addon.Print("Your next class mount opens at level " .. waiting .. ".")
        else addon.Print("You have your class mounts. Nothing to fetch.") end
    end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LEVEL_UP" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, level)
    if event == "PLAYER_LEVEL_UP" then
        pcall(addon.MountNotes, false, tonumber(level))
    elseif C_Timer and C_Timer.After then
        C_Timer.After(10, function() pcall(addon.MountNotes, false) end)   -- after the login messages, so it is not lost
    end
end)
