-- Made from LazyShaman\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- LazyShaman: what the shared file stands on (settings, printing, the spellbook, /ls).
-- Shaman.lua is shared with BoxerUI and expects ns.addon, ns.L and ns.api.
-- With BoxerUI installed, its own shaman helpers are in charge and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('LazyShaman', 'lazyshaman') then return end
host.mods = host.mods or {}
host.mods.LazyShaman = host.mods.LazyShaman or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.LazyShaman
local addon = {}
ns.addon = addon

-- the shared file talks about BoxerUI and its command: say mine instead
local SWAPS = {
    { "(/boxer shaman all|off, or the options under My class)", "(/ls all|off, or its options page)" },
    { "/boxer shaman", "/ls" },
    { "BoxerUI", "LazyShaman" },
}
function addon.Reword(s)
    if type(s) ~= "string" then return s end
    for _, swap in ipairs(SWAPS) do
        local from, to = swap[1], swap[2]
        local at = s:find(from, 1, true)
        while at do
            s = s:sub(1, at - 1) .. to .. s:sub(at + #from)
            at = s:find(from, at + #to, true)
        end
    end
    return s
end
ns.L = addon.Reword

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
function addon.Print(msg) Say("|cff0070ddShaman:|r " .. addon.Reword(tostring(msg))) end

local function Loaded(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded ~= nil and loaded(name) and true or false
end
function addon.ForeverLazyHere() return false end
-- decided now, before the shared file runs: it does nothing at all when this is set (BoxerUI loads first, see the .toc)
addon.shamanQuiet = addon.ForeverLazyHere() or nil
addon.shamanNames = "LazyShaman_"          -- my own frame names and key binding

-- the distance to a totem needs the player's place in the world
ns.api = { hbd = LibStub and LibStub("HereBeDragons-2.0", true) or nil }

-- spell name -> true, for everything in the spellbook that can be cast
function addon.SpellsKnown()
    local out = {}
    local function Add(name) if name then out[name] = true end end
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local li = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if li then
                for i = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
                    local si = C_SpellBook.GetSpellBookItemInfo(i, bank)
                    if si and si.name and not si.isPassive then Add(si.name) end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for i = (offset or 0) + 1, (offset or 0) + (num or 0) do
                local ok, name = pcall(GetSpellBookItemName, i, "spell")
                if ok then Add(name) end
            end
        end
    end
    return out
end

local db
function addon.InitDB()
    LazyShamanDB = LazyShamanDB or {}
    db = LazyShamanDB
    if not db.setUp then
        db.setUp = true
        db.shamTotemBar = true          -- installing this addon is asking for the totem bar
        db.shamSplit = true             -- the panel's size and lock are its own from the start
    end
    db.pos = db.pos or {}
    return db
end
function addon.GetDB() return db end

function addon.RefreshOptions() if addon.OptionsRefresh then addon.OptionsRefresh() end end

local QUIET = "Another of our addons is installed, so its own shaman helpers are in charge (/boxer shaman). The shaman helpers are staying out of the way."
local HELP = "/ls opens the settings. Also: /ls status, all, off, lock, reset"

local function Command(msg)
    -- not through Reword: this one really does mean BoxerUI's command
    if addon.shamanQuiet then Say("|cff0070ddShaman:|r " .. QUIET); return end
    if not db then addon.InitDB() end
    local a = ((msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
    if a == "" or a == "options" or a == "settings" then
        if addon.OpenOptions then addon.OpenOptions() end
    elseif a == "status" or a == "all" or a == "off" then
        addon:HandleExtraCommand("shaman", a == "status" and "" or a)
    elseif a == "lock" then
        db.shamLocked = not db.shamLocked
        addon.Print(db.shamLocked and "panel locked" or "panel unlocked: drag it by its title")
    elseif a == "reset" then
        db.pos.shaman = nil
        if addon.ShamanRefresh then addon.ShamanRefresh() end
        addon.Print("panel put back")
    else
        addon.Print(HELP)
    end
    addon.RefreshOptions()
end
addon.Command = Command

SLASH_LAZYSHAMAN1 = "/ls"
SLASH_LAZYSHAMAN2 = "/ls"
if SlashCmdList then SlashCmdList["LAZYSHAMAN"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local settings = db or addon.InitDB()
    local _, class = UnitClass("player")
    if class == "SHAMAN" and addon.shamanQuiet and not settings.toldQuiet then
        settings.toldQuiet = true
        Say("|cff0070ddShaman:|r " .. QUIET)
    end
end)
