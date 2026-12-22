-- Made from Gabby\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
-- Gabby: what the shared chat files stand on (settings, printing, /gabby).
-- LazyChat.lua (the chat window) and ChatTweaks.lua (Prat-like tweaks) are shared with BoxerUI and expect ns.addon and ns.L.
-- With BoxerUI installed, its own chat is in charge and this addon stays quiet.
local ADDON, host = ...
if host.B.ModuleSkip('Gabby', 'gabby') then return end
host.mods = host.mods or {}
host.mods.Gabby = host.mods.Gabby or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Gabby
local addon = {}
ns.addon = addon

-- the shared files talk about BoxerUI and its command: say mine instead
local SWAPS = { { "/boxer chat", "/gabby" }, { "BoxerUI", "Gabby" }, { "LazyChat", "Gabby" } }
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
function addon.Print(msg) Say("|cff33d6c0Gabby:|r " .. addon.Reword(tostring(msg))) end

local function Loaded(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded ~= nil and loaded(name) and true or false
end
-- decided now, before the shared files run: they do nothing at all when this is set (BoxerUI loads first, see the .toc)
addon.chatQuiet = false or nil
addon.chatNoWhispers = true     -- no Whispers tab: whispers are Heyo's job (they still show in General)

-- an addon that takes over whispers makes its own sound, so Gabby keeps quiet when one of these is running (add more here)
local WHISPER_ADDONS = { "Heyo", "WIM", "Chatterino" }
function addon.WhisperElsewhere()
    for _, name in ipairs(WHISPER_ADDONS) do if Loaded(name) then return name end end
    return nil
end

local db
function addon.InitDB()
    GabbyDB = GabbyDB or {}
    db = GabbyDB
    if not db.setUp then
        db.setUp = true
        db.chat = true          -- installing this addon is asking for the chat window
    end
    return db
end
function addon.GetDB() return db or addon.InitDB() end
function addon.GetRoot() return db or addon.InitDB() end
function addon.RefreshOptions() if addon.OptionsRefresh then addon.OptionsRefresh() end end

local QUIET = "Another of our addons is installed, so its own chat is in charge (Options > Chat window). Gabby is staying out of the way."

local function Command(msg)
    -- not through Reword: this one really does mean BoxerUI's chat
    if addon.chatQuiet then Say("|cff33d6c0Gabby:|r " .. QUIET); return end
    local a, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    a = (a or ""):lower()
    if a == "" or a == "options" or a == "settings" or a == "config" then
        if addon.OpenOptions then addon.OpenOptions() end
    elseif a == "on" or a == "off" then
        if addon.ChatEnable then addon.ChatEnable(a == "on") end
        addon.Print("the chat window is " .. a .. (a == "off" and " (type /reload to get the game's own back)" or ""))
        addon.RefreshOptions()
    elseif a == "reset" then
        if addon.ChatReset then addon.ChatReset() end
    elseif a == "tabs" then
        if addon.ChatResetTabs then addon.ChatResetTabs() end
        addon.Print("the tabs are back to the usual ones")
    elseif a == "spam" and not addon.SPAM_ON then
        addon.Print("the spam filters are switched off for now")
    elseif a == "spam" then
        local sub, more = (rest or ""):match("^(%S*)%s*(.-)%s*$")
        if sub:lower() == "words" then
            addon.GetDB().spamWords = more; addon.GetDB().spamWordsOn = (more ~= "") or nil
            addon.Print("blocked words: " .. (more ~= "" and more or "(none)"))
            addon.RefreshOptions()
        elseif sub:lower() == "allow" and more ~= "" and addon.SpamAllow then addon.SpamAllow(more)
        elseif sub:lower() == "block" and more ~= "" and addon.SpamBlockName then addon.SpamBlockName(more)
        elseif sub:lower() == "on" or sub:lower() == "off" then
            addon.GetDB().spam = (sub:lower() == "on") or nil
            addon.Print("spam filters (beta) are " .. sub:lower())
            addon.RefreshOptions()
        elseif addon.SpamReport then addon.SpamReport() end
    elseif a == "what" then
        -- names whatever the mouse is over, for finding a stray button: hover it, then type /gabby what
        local f
        if GetMouseFoci then f = (GetMouseFoci() or {})[1] elseif GetMouseFocus then f = GetMouseFocus() end
        if not f then addon.Print("the mouse is not over anything with a name"); return end
        local chain, o = {}, f
        for _ = 1, 6 do
            if not o then break end
            local name = o.GetName and o:GetName() or "(no name)"
            chain[#chain + 1] = name .. " [" .. (o.GetObjectType and o:GetObjectType() or "?") .. "]"
            o = o.GetParent and o:GetParent() or nil
        end
        addon.Print("under the mouse: " .. table.concat(chain, " < "))
    elseif a == "new" then
        if addon.WhatsNew then addon.WhatsNew() end
    elseif addon.HandleExtraCommand then
        addon:HandleExtraCommand("chat", (msg or ""):gsub("^%s+", ""))
    end
end
addon.Command = Command

SLASH_GABBY1 = "/gabby"
SLASH_GABBY2 = "/gab"
if SlashCmdList then SlashCmdList["GABBY"] = Command end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then addon.InitDB() end
        return
    end
    local settings = db or addon.InitDB()
    if addon.chatQuiet and not settings.toldQuiet then
        settings.toldQuiet = true
        Say("|cff33d6c0Gabby:|r " .. QUIET)
    end
end)
