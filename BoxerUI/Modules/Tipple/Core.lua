-- Made from Tipple\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Tipple: settings, printing and /tipple. The libraries under libs\ load before this.
-- With BoxerUI installed Tipple steps aside, unless I tick the override.
local ADDON, host = ...
if host.B.ModuleSkip('Tipple', 'tipple') then return end
host.mods = host.mods or {}
host.mods.Tipple = host.mods.Tipple or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Tipple
local addon = {}
ns.addon = addon

ns.L = function(s) return s end

local function Say(line)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end
local PREFIX = "|cff33d6c0Tipple:|r "
function addon.Print(msg) Say(PREFIX .. tostring(msg)) end

local function Loaded(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded ~= nil and loaded(name) and true or false
end
addon.Loaded = Loaded
-- BoxerUI loads before me (see the .toc)
addon.besideLazy = false

local db
function addon.InitDB()
    TippleDB = TippleDB or {}
    TippleDB.settings = TippleDB.settings or {}
    db = TippleDB.settings
    if not db.setUp then
        db.setUp = true
        db.look, db.edges, db.tipSpec, db.keyTips, db.combineTips = true, true, true, true, true
    end
    return db
end
function addon.GetDB() return db end
-- true while Tipple is standing aside: asked every time, so the override works at once
function addon.Quiet() return addon.besideLazy and not (db and db.override == true) or false end
function addon.GetRoot() if db then return TippleDB end end          -- what each character carries is kept here, for the whole account

local QUIET = "Another of our addons is installed, so Tipple is standing aside. /tipple override on to use Tipple anyway."
local HELP = "/tipple opens the options. Also: /tipple override|look|edges|counts|alts|sources|quests|price|recipes|craftalts|keepsell|talents|spec|keys|pieces on|off, has <item>, note <text>, notes, spec check, locks, combine"
-- command -> setting, and whether an unset setting counts as on
local TOGGLES = {
    override = { "override" }, look = { "look" }, edges = { "edges" }, spec = { "tipSpec" }, keys = { "keyTips" }, pieces = { "combineTips" },
    counts = { "itemTooltip", true }, alts = { "itemTooltipAlts", true },
    sources = { "factSources", true }, quests = { "factQuests", true },
    price = { "sellPrice", true }, recipes = { "factRecipes", true }, craftalts = { "craftAlts" },
    keepsell = { "keepSell", true },
    talents = { "tipTalents", true },
}
local PASSED_ON = { note = true, notes = true, has = true, inventory = true, locks = true, combine = true, spec = true }

function addon.IsOn(key, unsetIsOn)
    if not db then return false end
    if unsetIsOn then return db[key] ~= false end
    return db[key] == true
end
function addon.Set(key, on)
    if not db then addon.InitDB() end
    db[key] = on and true or false
    if (key == "look" or key == "edges" or key == "override") and addon.ApplyLook then addon.ApplyLook() end
end

local function Command(msg)
    if not db then addon.InitDB() end
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.*)$")
    cmd, rest = cmd:lower(), (rest or "")
    local t, word = TOGGLES[cmd], rest:lower()
    if cmd == "" or cmd == "options" then
        if addon.OpenOptions then addon.OpenOptions() else addon.Print(HELP) end
    elseif t and (word == "on" or word == "off" or (word == "" and cmd ~= "spec")) then
        local on
        if word == "" then on = not addon.IsOn(t[1], t[2]) else on = word == "on" end
        addon.Set(t[1], on)
        -- not through Reword: the quiet line really does mean BoxerUI
        Say(PREFIX .. cmd .. ": " .. (on and "on" or "off"))
    elseif PASSED_ON[cmd] then
        if addon.Quiet() then Say(PREFIX .. QUIET)
        elseif addon.HandleExtraCommand then addon:HandleExtraCommand(cmd, rest) end
    else
        addon.Print(HELP)
    end
    addon.RefreshOptions()
end
addon.Command = Command
function addon.RefreshOptions() if addon.OptionsRefresh then addon.OptionsRefresh() end end

SLASH_TIPPLE1 = "/tipple"
if SlashCmdList then SlashCmdList["TIPPLE"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local settings = db or addon.InitDB()
    if addon.Quiet() and not settings.toldQuiet then
        settings.toldQuiet = true
        Say(PREFIX .. QUIET)
    end
    if addon.ApplyLook then addon.ApplyLook() end
end)
