BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI: one home for the whole set. This first piece is the shell: a list of the modules (our addons), whether each one
-- is installed, a button to open each one's own options, a layout mode that unlocks every frame that can be moved, and a
-- setup that gives them all the same look. Nothing here draws unit frames, bags or chat: the modules do.
local ADDON, ns = ...
local B = {}
ns.B = B

-- this client keeps the item functions in C_Item only: bring the old names back, or the built-in modules call nothing
if C_Item then
    if not GetItemInfo and C_Item.GetItemInfo then GetItemInfo = C_Item.GetItemInfo end
    if not GetItemCount and C_Item.GetItemCount then GetItemCount = C_Item.GetItemCount end
    if not GetItemIcon and C_Item.GetItemIconByID then GetItemIcon = C_Item.GetItemIconByID end
end

-- the modules: the addon folder (what the game loads), the slash command that opens its options, a plain line on what it does,
-- and how to unlock it for layout mode (only where the module has a lock to turn)
B.MODULES = {
    { key = "pillbox", built = true, options = "PillboxUF_OptionsPanel",   name = "Pillbox UF",  addon = "PillboxUF",  slash = "/pillbox",  info = "Unit frames, party and raid squares",
      lock = { db = "PillboxUFDB", field = "locked", cmd = "lock" }, look = { cmd = "skin glass" } },
    { key = "bagtastic", built = true, options = "Bagtastic_Options", name = "Bagtastic",   addon = "Bagtastic",  slash = "/bt",       info = "Bags in one window" },
    { key = "gabby", built = true, options = "Gabby_Options",     name = "Gabby",       addon = "Gabby",      slash = "/gabby",    info = "Chat window with tabs",
      dock = { panel = "left", frame = "GabbyChat", db = "GabbyDB", pos = "chatPos", size = "chatSize", scale = "chatScale",
        -- the panel is the chat's background: its own plate goes clear, so there is one window and not two
        after = function()
            if _G.GabbyDB then _G.GabbyDB.chatAlpha = 0 end
            local box = _G.GabbyChat
            if box and box.plate and box.plate.SetAlpha then box.plate:SetAlpha(0) end
        end } },
    { key = "tipple", built = true, options = "Tipple_Options",    name = "Tipple",      addon = "Tipple",     slash = "/tipple",   info = "Tooltips" },
    { key = "cubbyhole", built = true, options = "Cubbyhole_Options", name = "Cubbyhole",   addon = "Cubbyhole",  slash = "/cubby",    info = "Minimap button box" },
    { key = "deepster",  name = "Deepster",    addon = "Deepster",   slash = "/deeps",    info = "Damage meter", built = true, options = "Deepster_Options" },
    { key = "truenorth", built = true, options = "ForeverLazyCompass_Options", name = "TrueNorth",   addon = "TrueNorth",  slash = "/fc",       info = "Compass to your next quest step" },
    { key = "skillbench", built = true,name = "Skillbench",  addon = "Skillbench", slash = "/skillbench", info = "Tradeskill planner" },
    { key = "bragbook", built = true,  name = "Brag Book",   addon = "BragBook",   slash = "/brag",     info = "Bragging numbers" },
    -- Questie is not ours: it is only picked up when it is installed. Its tracker is unlocked for layout mode by turning the
    -- setting it keeps for that (nothing of its frames is touched), and its settings are part of the backup.
    { key = "questie",   name = "Questie",     addon = "Questie",    slash = "/questie",  info = "Quest helper: map pins and the tracker", third = true,
      lock = {
        get = function() local q = _G.Questie; return q and q.db and q.db.profile and q.db.profile.trackerLocked == true end,
        set = function(on) local q = _G.Questie; if q and q.db and q.db.profile then q.db.profile.trackerLocked = on and true or false end end },
      -- docked into the slim panel under the minimap: the tracker hangs from its top. Questie reads its place and width
      -- from its own settings, so those are what is written; the frame is moved only out of combat (a /reload shows it all).
      dock = { panel = "tracker", apply = function(x, y, w, h)
          local q = _G.Questie
          local prof = q and q.db and q.db.profile
          if not prof then return end
          prof.TrackerLocation = { "TOPLEFT", "UIParent", "BOTTOMLEFT", math.floor(x + 0.5), math.floor(y + h + 0.5) }
          prof.TrackerWidth, prof.TrackerHeight = math.floor(w + 0.5), math.floor(h + 0.5)
          prof.trackerSetpoint = nil
          local f = _G.Questie_BaseFrame
          if f and not (InCombatLockdown and InCombatLockdown()) then
              pcall(f.ClearAllPoints, f)
              pcall(f.SetPoint, f, "TOPLEFT", UIParent, "BOTTOMLEFT", x, y + h)
              pcall(f.SetWidth, f, w)
          end
      end } },
    { key = "pallyative", built = true, options = "ForeverLazyBlessings_Options", name = "Pallyative", addon = "Pallyative", slash = "/fb", info = "Paladin blessings panel" },
    { key = "heyo",      built = true, name = "Heyo",       addon = "Heyo",       slash = "/heyo",     info = "Whisper messenger" },
    { key = "lazyshaman", built = true, options = "LazyShaman_Options", name = "Shaman", addon = "LazyShaman", slash = "/ls", info = "Shaman helpers: totem bar" },
    { key = "lazyrider", built = true, options = "LazyRider_Options", name = "Riding set",  addon = "LazyRider",  slash = "/rider",    info = "Riding set and mount trinket" },
    { key = "extras",    built = true, options = "BoxerUI_ExtrasOptions", name = "Extras", addon = "BoxerExtras", info = "Range colours, hand-in ping, lag report, pet reminder, fishing" },
    { key = "glass", built = true, options = "GlassSkin_Options", slash = "/glass", name = "Glass Skin",  addon = "GlassSkin",  info = "Glass look for the game's own windows" },
}

local function IsLoaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return fn and fn(name) and true or false
end
-- built-in modules: BoxerUI carries a copy of some of our addons (BoxerUI\Modules, made by tools\sync_boxerui.ps1). Each one can be
-- ticked on and off in the window (it takes a /reload), and a copy stays out of the way when the separate addon of the same name
-- is installed and enabled: that one is in charge then.
B.embedded, B.standalone = {}, {}
-- parts that are only for one class: they stay off (and cannot be switched on) for any other
B.CLASS_ONLY = { lazyshaman = { "SHAMAN", "shamans" }, pallyative = { "PALADIN", "paladins" } }
function B.ClassOK(key)
    local c = B.CLASS_ONLY[key]
    if not c then return true end
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or type(class) ~= "string" then return true end        -- cannot tell yet: do not lock anyone out
    return class == c[1]
end
function B.EmbedOn(key)
    if not B.ClassOK(key) then return false end
    local e = BoxerUIDB and BoxerUIDB.embed
    return not (e and e[key] == false)
end
local function One(name)
    local api = C_AddOns
    if api and api.DoesAddOnExist and not api.DoesAddOnExist(name) then return false end
    -- this game takes the character first, then the addon (read off the game's own answers: asked the other way round it
    -- answers "on" for anything). 0 = switched off for this character.
    local who = UnitName and UnitName("player")
    for _, fn in ipairs({ api and api.GetAddOnEnableState, _G.GetAddOnEnableState }) do
        local ok, state = pcall(fn, who, name)
        if ok and type(state) == "number" then return state > 0 end
    end
    return false
end
function B.ModuleStandalone(name) return One(name) end
-- BoxerUI comes first when Forever Lazy is installed too: Forever Lazy loads after it and asks this, and leaves that part to us
function _G.BoxerUIOwns(key)
    if key == "bars" then return B.BarsOn ~= nil and B.BarsOn() or false end
    -- with Details! installed our meter stays out and Details has the job: Forever Lazy's meter stays out as well
    if key == "deepster" and B.detailsCarries then return true end
    return B.embedded[key] == true
end
-- called at the top of every file of a built-in module: true = this copy stays out
function B.ModuleSkip(name, key)
    if not B.EmbedOn(key) then return true end
    if B.ModuleStandalone(name) then B.standalone[key] = true; return true end
    -- Details! has priority over our meter: with it installed, ticked or not, ours stays out (Panels.lua docks Details
    -- in its place when it is on)
    if key == "deepster" and B.DetailsInstalled() then B.detailsCarries = true; return true end
    B.embedded[key] = true
    return false
end
function B.DetailsInstalled()
    if rawget(_G, "Details") then return true end
    local api = C_AddOns
    if api and api.DoesAddOnExist then return api.DoesAddOnExist("Details") and true or false end
    return B.ModuleStandalone("Details")
end
function B.SetEmbedded(key, on)
    if on and not B.ClassOK(key) then B.Print("that part is only for " .. B.CLASS_ONLY[key][2]); return end
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.embed = BoxerUIDB.embed or {}
    BoxerUIDB.embed[key] = on and true or false
    B.Print((on and "switched on" or "switched off") .. ": takes effect after /reload")
    if B.Refresh then B.Refresh() end
end
function B.Loaded(m) return IsLoaded(m.addon) or B.embedded[m.key] == true end

-- BoxerUI carries its own copy, so a separate copy of the same addon that is still switched on is turned off for this character,
-- once (turn it back on at the character screen and it stays on). The built-in copy takes over after the next /reload.
function B.HandOver()
    local api = C_AddOns
    if not (api and api.DisableAddOn and api.DoesAddOnExist) then return {} end
    local d = BoxerUIDB; if not d then return {} end
    d.handed = d.handed or {}
    local who = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
    local done = {}
    for _, m in ipairs(B.MODULES) do
        if m.built and B.standalone[m.key] and B.EmbedOn(m.key) and m.addon and One(m.addon) then
            local flag = m.key .. "|" .. who
            if not d.handed[flag] then
                d.handed[flag] = true
                -- keep what the separate addon has in memory right now: the built-in copy starts from it
                d.carry = d.carry or {}
                for _, s in ipairs(B.SCOPES or {}) do
                    if s.key == m.key and s.vars then
                        for _, var in ipairs(s.vars) do
                            if type(_G[var]) == "table" then d.carry[var] = B.CopyTable(_G[var]) end
                        end
                    end
                end
                if pcall(api.DisableAddOn, m.addon) then done[#done + 1] = m.name; d.off = d.off or {}; d.off[m.addon] = true end
            end
        end
    end
    if #done > 0 then
        B.Print("the separate copy of " .. table.concat(done, ", ") .. " is switched off now: BoxerUI's built-in one takes over after a /reload")
    end
    return done
end
local hand = CreateFrame("Frame")
hand:RegisterEvent("PLAYER_LOGIN")
hand:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if C_Timer and C_Timer.After then C_Timer.After(5, function()
        if not (B.ImportNeedsAsk and B.ImportNeedsAsk()) then pcall(B.HandOver) end          -- else the pop-up does it (Import.lua)
    end) end
end)

-- a small window with text that stays: select it with the mouse and copy it with Ctrl+C
function B.Report(title, lines)
    local f = _G.BoxerUIReport
    if not f then
        f = CreateFrame("Frame", "BoxerUIReport", UIParent, "BackdropTemplate")
        f:SetSize(620, 360); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.97); f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
        f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) self:StartMoving() end)
        f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIReport") end
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 2, 2)
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 16, -12)
        local sc = CreateFrame("ScrollFrame", "BoxerUIReportScroll", f, "UIPanelScrollFrameTemplate")
        sc:SetPoint("TOPLEFT", 14, -42); sc:SetPoint("BOTTOMRIGHT", -34, 14)
        local eb = CreateFrame("EditBox", nil, sc)
        eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFontObject(ChatFontNormal or GameFontHighlight); eb:SetWidth(560)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        sc:SetScrollChild(eb)
        f.box = eb
    end
    f.title:SetText(title or "BoxerUI")
    f.box:SetText(table.concat(lines or {}, "\n"))
    f:Show()
end
_G.BoxerUIShowReport = B.Report
-- money with the game's own gold, silver and copper coins. Drawn here because this client has no function for it.
function B.Coins(copper)
    copper = math.floor(copper or 0)
    local out = {}
    local function Add(n, coin) out[#out + 1] = n .. "|TInterface\\MoneyFrame\\UI-" .. coin .. "Icon:0:0:2:0|t" end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then Add(g, "Gold") end
    if s > 0 then Add(s, "Silver") end
    if c > 0 or #out == 0 then Add(c, "Copper") end
    return table.concat(out, " ")
end

function B.Print(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff4fd1c5BoxerUI:|r " .. tostring(msg)) end
end

-- run another addon's slash command as if it were typed (its handler is found by the word it is typed with)
function B.Run(slash, args)
    if not slash or not SlashCmdList then return false end
    for key, fn in pairs(SlashCmdList) do
        local i = 1
        while _G["SLASH_" .. key .. i] do
            if _G["SLASH_" .. key .. i]:lower() == slash:lower() then fn(args or ""); return true end
            i = i + 1
        end
    end
    return false
end

function B.Open(m)
    if not B.Loaded(m) then return false end
    return B.Run(m.slash, "")
end

local function DB()
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.layout = BoxerUIDB.layout or false
    return BoxerUIDB
end
B.DB = DB

-- layout mode: every module that has a lock is unlocked so its frames can be dragged, and locked again after
local function Locked(m)
    if m.lock and m.lock.get then return m.lock.get() == true end
    local t = m.lock and _G[m.lock.db]
    return t and t[m.lock.field] == true
end
function B.LayoutModules()
    local list = {}
    for _, m in ipairs(B.MODULES) do if m.lock and B.Loaded(m) then list[#list + 1] = m end end
    return list
end
function B.SetLayout(on)
    DB().layout = on and true or false
    local moved = 0
    for _, m in ipairs(B.LayoutModules()) do
        -- the module's own command flips its lock, so only call it when the state is not already what I want
        if (Locked(m) and on) or (not Locked(m) and not on) then
            if m.lock.set then m.lock.set(not on) else B.Run(m.slash, m.lock.cmd) end
        end
        moved = moved + 1
    end
    B.Print(on and (moved .. " module(s) unlocked: drag the frames, then type /boxer layout again to lock them.") or "frames locked")
    if B.BarsLayout then B.BarsLayout(on) end
    if B.CombatTextLayout and B.CombatTextOn() then B.CombatTextLayout(on) end
    if B.Refresh then B.Refresh() end
end

-- setup: give the modules one look
function B.Setup()
    local done = {}
    for _, m in ipairs(B.MODULES) do
        if m.look and B.Loaded(m) then B.Run(m.slash, m.look.cmd); done[#done + 1] = m.name end
    end
    DB().setup = true
    if B.PlacePanels then B.PlacePanels() end
    if B.DockAll then B.DockAll() end
    B.Print(#done > 0 and ("one look set for: " .. table.concat(done, ", ")) or "no module with a look to set was found")
    if B.Refresh then B.Refresh() end
    return done
end

local function Command(msg)
    local cmd = (msg or ""):match("^%s*(%S*)"):lower()
    local rest = (msg or ""):match("^%s*%S+%s+(.*)$")
    if cmd == "layout" then B.SetLayout(not DB().layout)
    elseif cmd == "setup" then B.Setup()
    elseif cmd == "bars" and (rest or ""):match("^%s*import") then B.ImportDominos()
    elseif cmd == "bars" then B.SetBars(not B.BarsOn())
    elseif cmd == "plates" then B.SetPlates(not B.PlatesOn())
    elseif cmd == "glow" then B.SetGlow(not B.GlowOn())
    elseif cmd == "alerts" then B.AlertCommand(rest)
    elseif cmd == "friends" then B.Friends()
    elseif cmd == "journal" then B.JournalCommand(rest)
    elseif cmd == "campfire" then B.Campfire(true)
    elseif cmd == "deaths" then B.DeathCommand(rest)
    elseif cmd == "find" or cmd == "lfg" then B.Finder.Toggle()
    elseif cmd == "backup" then
        local ok, n = B.TakeBackup("latest")
        B.Print(ok and ("kept a newer copy of the settings of " .. n .. " addon(s)") or "could not keep a copy")
    elseif cmd == "import" then B.ImportAsk()
    elseif cmd == "off" then B.OffWindow()
    elseif cmd == "restore" then
        local which = (msg or ""):lower():find("latest") and "latest" or "original"
        if not B.RestoreBackup(which) then B.Print("there is no " .. which .. " copy to put back") end
    elseif cmd == "info" then B.SetInfoBar(not B.InfoOn())
    elseif cmd == "buffs" and B.SetGameBuffsHidden then
        B.SetGameBuffsHidden(not B.GameBuffsHidden())
        B.Print(B.GameBuffsHidden() and "the game's buff icons are hidden: /boxer buffs brings them back" or "the game's buff icons are back")
    elseif cmd == "ct" or cmd == "combattext" then
        local sub, arg = (msg or ""):lower():match("^%s*%S+%s+(%S+)%s*(%S*)")
        if sub == "test" then B.CombatTextTest()
        elseif sub == "style" and arg ~= "" then B.CombatTextSet("style", arg); B.Print("combat text style: " .. arg)
        elseif sub == "size" and arg ~= "" then B.CombatTextSet("size", arg)
        elseif sub == "plates" then local d = B.CombatTextDB(); B.CombatTextSet("nameplates", not d.nameplates); B.Print("nameplate hits " .. (d.nameplates and "on" or "off"))
        else B.SetCombatText(not B.CombatTextOn()) end
    elseif cmd == "restock" then B.RestockCommand(msg)
    elseif cmd == "ranks" then B.RankCheck(true)
    elseif cmd == "talents" then
        B.OpenTalents()
    elseif cmd == "runs" or cmd == "prep" or cmd == "keys" then
        local w = _G.BoxerUIWindow
        if not (w and w:IsShown()) then B.Toggle() end
        if _G.BoxerUIWindow and _G.BoxerUIWindow.ShowTab then _G.BoxerUIWindow.ShowTab(cmd) end
    elseif cmd == "find" then B.SearchFor((msg or ""):match("^%s*%S+%s+(.*)$"))
    elseif cmd == "threat" then B.ThreatCommand((msg or ""):lower():match("^%s*%S+%s+(%S+)"))
    elseif cmd == "pad" then B.PadCommand((msg or ""):lower():match("^%s*%S+%s+(%S+)"))
    elseif cmd == "afk" then B.AfkCommand((msg or ""):lower():match("^%s*%S+%s+(%S+)"))
    elseif cmd == "tags" then B.TagCommand((msg or ""):lower():match("^%s*%S+%s+(%S+)"))
    elseif cmd == "boats" then B.SetTransport(not B.TransportOn())
    elseif cmd == "cooldowns" or cmd == "cd" then B.SetCooldowns(not B.CooldownsOn())
    elseif cmd == "keys" or cmd == "keybind" then B.SetKeyBind(not B.KeyBindOn())
    elseif cmd == "char" or cmd == "chars" then
        local sub, arg = (msg or ""):match("^%s*%S+%s+(%S+)%s*(.*)$")
        if sub == "copy" and arg and arg ~= "" then
            if not B.CopyFromChar(arg) then B.Print("no settings kept for " .. arg) end
        elseif sub == "list" then B.Print("other characters with settings: " .. (#B.CopySources() > 0 and table.concat(B.CopySources(), ", ") or "none"))
        else B.Print("this character (" .. B.CharKey() .. ") has its own settings for: " .. (function() local o = {} for _, s in ipairs(B.SCOPES) do if B.IsPerChar(s.key) then o[#o + 1] = s.name end end return #o > 0 and table.concat(o, ", ") or "nothing yet (open the Characters tab in /boxer)" end)()) end
    elseif cmd == "panels" then B.SetPanels(not B.PanelsOn())
    elseif cmd == "new" or cmd == "whatsnew" then B.WhatsNew()
    elseif cmd == "tombstone" then
        local a = (rest or ""):lower()
        if a:find("off") then B.DB().deathArt = false; B.Print("tombstone: off")
        elseif a:find("on") then B.DB().deathArt = true; B.Print("tombstone: on")
        else B.DeathPreview() end
    elseif cmd == "stamp" then B.StampCommand(rest)
    elseif cmd == "wanted" then B.WantedCommand(rest)
    elseif cmd == "ledger" then B.Ledger()
    elseif cmd == "credits" then B.OpenPage("credits")
    elseif cmd == "xmas" or cmd == "christmas" then B.Holiday("christmas")
    elseif cmd == "newyear" then B.Holiday("newyear")
    elseif cmd == "welcome" or cmd == "tour" then B.Welcome()
    elseif cmd == "quicksetup" then B.QuickSetup()
    elseif cmd == "why" then
        -- what the game answers when asked whether a separate addon is switched on: for finding out why a module did not start
        local out = {}
        local api, who = C_AddOns, UnitName and UnitName("player")
        local function Show(v) return type(v) .. ":" .. tostring(v) end
        for _, name in ipairs({ "PillboxUF", "Tipple", "Deepster" }) do
            local parts = {}
            parts[#parts + 1] = "exists=" .. Show(api and api.DoesAddOnExist and select(2, pcall(api.DoesAddOnExist, name)))
            parts[#parts + 1] = "new(name,who)=" .. Show(api and api.GetAddOnEnableState and select(2, pcall(api.GetAddOnEnableState, name, who)))
            parts[#parts + 1] = "new(who,name)=" .. Show(api and api.GetAddOnEnableState and select(2, pcall(api.GetAddOnEnableState, who, name)))
            parts[#parts + 1] = "old(name,who)=" .. Show(_G.GetAddOnEnableState and select(2, pcall(_G.GetAddOnEnableState, name, who)))
            parts[#parts + 1] = "old(who,name)=" .. Show(_G.GetAddOnEnableState and select(2, pcall(_G.GetAddOnEnableState, who, name)))
            parts[#parts + 1] = "loaded=" .. Show(api and api.IsAddOnLoaded and select(2, pcall(api.IsAddOnLoaded, name)))
            out[#out + 1] = name .. ": " .. table.concat(parts, "  ")
        end
        local list = {}
        for k in pairs(B.embedded) do list[#list + 1] = k .. "=in" end
        for k in pairs(B.standalone) do list[#list + 1] = k .. "=separate" end
        table.sort(list)
        out[#out + 1] = "decided: " .. (#list > 0 and table.concat(list, " ") or "nothing")
        B.Report("Why modules are in or out", out)
    elseif cmd == "fade" then
        local d = B.DB()
        if rest == "off" then d.panelFade = false elseif rest == "on" then d.panelFade = true end
        B.Print("Panels fade when quiet: " .. (d.panelFade ~= false and "on" or "off") .. "  (/boxer fade on, /boxer fade off)")
    elseif cmd == "find" then
        -- looks through the game's names (and inside the C_ tables) for a word: finds out what a part of the game is called
        local word = (rest or ""):lower():match("^%s*(.-)%s*$")
        if word == "" then B.Print("/boxer find <word>   lists game names that contain the word, e.g. /boxer find legacy"); return end
        local out, names = {}, {}
        for k in pairs(_G) do if type(k) == "string" then names[#names + 1] = k end end
        table.sort(names)
        for _, k in ipairs(names) do
            if #out >= 150 then break end
            local v = _G[k]
            -- the long list of text constants is left out: only functions, tables and frames are worth knowing
            if k:lower():find(word, 1, true) and type(v) ~= "string" and type(v) ~= "number" then out[#out + 1] = string.format("%s  (%s)", k, type(v)) end
            if type(v) == "table" and k:find("^C_") then
                pcall(function()
                    for fk, fv in pairs(v) do
                        if type(fk) == "string" and fk:lower():find(word, 1, true) and #out < 150 then
                            out[#out + 1] = string.format("%s.%s  (%s)", k, fk, type(fv))
                        end
                    end
                end)
            end
        end
        if #out == 0 then out[1] = "nothing found for " .. word end
        B.Report("Game names with " .. word, out)
    elseif cmd == "under" then
        -- what is under the mouse: the frame and the chain of frames it sits in. Point at the odd thing, then type it in a macro or
        -- after a short wait: /boxer under 3 waits three seconds so the mouse can be moved out of the chat box first.
        local function Show()
            local out = {}
            local list = (GetMouseFoci and GetMouseFoci()) or { GetMouseFocus and GetMouseFocus() }
            for _, f in ipairs(list) do
                local f2, depth = f, 0
                while f2 and depth < 8 do
                    local ok, line = pcall(function()
                        local n = f2.GetName and f2:GetName() or "(no name)"
                        local w, h = f2:GetSize()
                        return string.format("%s%s [%s] %dx%d scale %.2f strata %s level %d", depth == 0 and "" or "  in: ", n, f2:GetObjectType(), w or 0, h or 0, f2:GetScale() or 1, f2:GetFrameStrata() or "?", f2:GetFrameLevel() or 0)
                    end)
                    out[#out + 1] = ok and line or "(hidden from addons)"
                    f2 = f2.GetParent and f2:GetParent() or nil
                    depth = depth + 1
                end
                out[#out + 1] = ""
            end
            B.Report("Under the mouse", out)
        end
        local secs = tonumber((rest or ""):match("%d+")) or 0
        if secs > 0 and C_Timer then B.Print("point at it now: " .. secs .. " seconds"); C_Timer.After(secs, Show) else Show() end
    elseif cmd == "text" then
        -- every piece of writing inside a game frame, however deep: finds a number that is shown on screen but kept somewhere unknown
        local name = (rest or ""):match("^%s*(%S+)")
        local t = name and _G
        for part in (name or ""):gmatch("[^%.]+") do
            if type(t) ~= "table" then t = nil; break end
            t = t[part]
        end
        if type(t) ~= "table" or not t.GetRegions then B.Print("/boxer text <name>   lists the writing inside a game frame, e.g. /boxer text LegacySystemFrame.TreePage"); return end
        local out = {}
        local function Walk(f, path, depth)
            if depth > 8 or #out > 120 then return end
            pcall(function()
                for i, r in ipairs({ f:GetRegions() }) do
                    if r.GetObjectType and r:GetObjectType() == "FontString" then
                        local s = r:GetText()
                        if type(s) == "string" and s ~= "" then out[#out + 1] = path .. "  [" .. tostring(r.GetName and r:GetName() or i) .. "]  " .. s end
                    end
                end
                for i, c in ipairs({ f:GetChildren() }) do Walk(c, path .. "/" .. tostring(c.GetName and c:GetName() or i), depth + 1) end
            end)
        end
        Walk(t, name, 0)
        if #out == 0 then out[1] = "no writing found inside " .. name end
        B.Report("Writing inside " .. name, out)
    elseif cmd == "dump" then
        -- the fields of one game frame or table, by its global name: finds where a number such as a points total is kept
        local name = (rest or ""):match("^%s*(%S+)")
        local t = _G
        -- a dotted name goes inside: LegacySystemFrame.TreePage
        for part in (name or ""):gmatch("[^%.]+") do
            if type(t) ~= "table" then t = nil; break end
            t = t[part]
        end
        if not name then t = nil end
        if type(t) ~= "table" then
            B.Print(name and (name .. " is not there. Windows that load when first opened (the Legacy window) must be opened first.") or "/boxer dump <name>   lists what a game frame or table holds, e.g. /boxer dump LegacyMicroButton")
            return
        end
        local out, keys = {}, {}
        pcall(function() for k in pairs(t) do keys[#keys + 1] = k end end)
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do
            if #out >= 140 then break end
            local v = t[k]
            local tv = type(v)
            local shown = (tv == "string" or tv == "number" or tv == "boolean") and tostring(v) or tv
            if tv == "table" and v.GetObjectType then shown = "frame " .. tostring(v.GetName and v:GetName() or "") end
            -- the game's mixin methods are a long list: only the ones that could hold a points total are kept
            local ks = tostring(k):lower()
            if tv ~= "function" or ks:find("point") or ks:find("legacy") or ks:find("unspent") or ks:find("currency") or ks:find("tooltip") or ks:find("count") or ks:find("level") then
                out[#out + 1] = tostring(k) .. " = " .. shown
            end
        end
        if #out == 0 then out[1] = name .. " holds nothing an addon can list" end
        B.Report("Fields of " .. name, out)
    elseif cmd == "tips" then
        local out = {}
        for _, f in ipairs(B.FindTips and B.FindTips() or {}) do
            local pt, rel, rp = f:GetPoint()
            out[#out + 1] = string.format("%s  parent=%s  point=%s to %s", tostring(f:GetName() or "unnamed"), tostring(f:GetParent() and f:GetParent():GetName()), tostring(pt), tostring(rel and rel.GetName and rel:GetName()))
        end
        for _, n in ipairs({ "TalentMicroButtonAlert", "CollectionsMicroButtonAlert", "EJMicroButtonAlert" }) do
            local f = _G[n]; if f and f.IsShown then out[#out + 1] = n .. " shown=" .. tostring(f:IsShown()) end
        end
        if #out == 0 then out[1] = "no pop-up tips found" end
        B.Report("Pop-up tips", out)
    elseif cmd == "mapicons" then
        if rest == "list" then
            local out = {}
            local function Info(f, label)
                if not f then out[#out + 1] = label .. ": not there"; return end
                local n = f.GetName and f:GetName() or "unnamed"
                local pt, rel, rp, x, yy = f:GetPoint()
                out[#out + 1] = string.format("%s: %s shown=%s alpha=%.2f size=%dx%d parent=%s point=%s to %s",
                    label, n, tostring(f:IsShown()), f:GetAlpha() or 0, f:GetWidth() or 0, f:GetHeight() or 0,
                    f:GetParent() and f:GetParent().GetName and tostring(f:GetParent():GetName()) or "?", tostring(pt), tostring(rel and rel.GetName and rel:GetName()))
            end
            local c = _G.MinimapCluster
            Info(c, "MinimapCluster")
            Info(c and c.Tracking, "MinimapCluster.Tracking")
            Info(c and c.TrackingFrame, "MinimapCluster.TrackingFrame")
            Info(_G.MiniMapTracking, "MiniMapTracking")
            Info(_G.GameTimeFrame, "GameTimeFrame")
            Info(_G.ExpansionLandingPageMinimapButton, "ExpansionLandingPageMinimapButton")
            Info(_G.QueueStatusButton, "QueueStatusButton")
            Info(_G.Minimap, "Minimap")
            local seen = {}
            local function Walk(parent, depth)
                if not (parent and parent.GetChildren) or seen[parent] then return end
                seen[parent] = true
                for _, ch in ipairs({ parent:GetChildren() }) do
                    local w, h = ch.GetWidth and ch:GetWidth() or 0, ch.GetHeight and ch:GetHeight() or 0
                    -- quest marks are small: left out, or the list is all marks
                    if ch.IsShown and ch:IsShown() and w >= 20 and h >= 20 then Info(ch, string.rep("  ", depth) .. (ch.GetObjectType and ch:GetObjectType() or "?")) end
                    if depth < 4 then Walk(ch, depth + 1) end
                end
            end
            Walk(c, 1); Walk(_G.Minimap, 1); Walk(_G.MinimapBackdrop, 1)
            B.Report("Minimap buttons", out)
        elseif rest == "reset" then B.MapIconsReset() else
            -- (see /boxer mapicons list)
 B.Print("Drag the tracking, calendar, landing-page and group-finder buttons round the minimap edge. /boxer mapicons reset puts them back.") end
    elseif cmd == "effects" then
        -- every buff and debuff on you, by name, in a window that stays
        local out = {}
        local function Say(v) local ok, s = pcall(tostring, v); return ok and s or "(hidden by the game)" end
        for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
            for i = 1, 60 do
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
                if not ok or not a then break end
                out[#out + 1] = (filter == "HARMFUL" and "debuff: " or "buff: ") .. Say(a.name) .. "   id " .. Say(a.spellId) .. "   icon " .. Say(a.icon)
            end
        end
        if #out == 0 then out[1] = "no buffs or debuffs were read for you" end
        B.Report("Effects on you", out)    elseif cmd == "who" then
        -- what is under the mouse, and what it hangs from: for finding out which frame is in the way
        local foci = (GetMouseFoci and GetMouseFoci()) or { GetMouseFocus and GetMouseFocus() or nil }
        if #foci == 0 then B.Print("nothing under the mouse") end
        for _, f in ipairs(foci) do
            local chain, g, n = {}, f, 0
            while g and n < 6 do
                chain[#chain + 1] = (g.GetName and g:GetName()) or "?"
                g = g.GetParent and g:GetParent() or nil; n = n + 1
            end
            local l, b = f.GetLeft and f:GetLeft(), f.GetBottom and f:GetBottom()
            B.Print(table.concat(chain, " < ") .. (l and string.format("  at %d,%d", l, b or 0) or ""))
        end
    elseif cmd == "xp" then B.SetXP(not B.XPOn())
    elseif cmd == "menu" then B.SetMenu(not B.MenuOn())
    elseif cmd == "chat" and rest and rest:match("^size%s+%d+") then B.Print("chat text size " .. B.ChatTextSize(tonumber(rest:match("%d+"))))
    elseif cmd == "dock" then B.Print("docked: " .. table.concat(B.DockAll(), ", "))
    elseif cmd == "leftover" or cmd == "leftovers" then B.ShowLeftovers()
    elseif cmd == "loot" or cmd == "rolls" then B.PlaceLootRolls()
    elseif B.ExtraCommand and cmd ~= "" and B.ExtraCommand(cmd, (msg or ""):match("^%s*%S+%s*(.*)$")) then return
    elseif B.Toggle then B.Toggle() end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    DB()
    if B.BackupFirstRun then B.BackupFirstRun() end
    if B.PlacePanels then B.PlacePanels() end
    if B.StartBars then B.StartBars() end
    if B.PadStart then B.PadStart() end
    if B.StartPlates then B.StartPlates() end
    if B.InfoStartIfOn then B.InfoStartIfOn() end
    if B.CooldownsStart then B.CooldownsStart() end
    if B.TransportStart then B.TransportStart() end
    if B.CombatTextStart then B.CombatTextStart() end
    if B.AfkStart then B.AfkStart() end
    if B.ThreatStart then B.ThreatStart() end
    if B.UpdateStart then B.UpdateStart() end
    if B.ChoresStart then B.ChoresStart() end
    if B.MoveStart then B.MoveStart() end
    if B.TalentStart then B.TalentStart() end
    if B.RanksStart then B.RanksStart() end
    if B.BuffsStart then B.BuffsStart() end
    if B.SparkleStart then B.SparkleStart() end
    if B.TrackerStart then B.TrackerStart() end
    if B.RunsStart then B.RunsStart() end
    if B.GlowsStart then B.GlowsStart() end
    if B.AlertsStart then B.AlertsStart() end
    if B.GemDimStart then B.GemDimStart() end
    if B.FriendsStart then B.FriendsStart() end
    if B.KeysStart then B.KeysStart() end
    if B.TagsStart then B.TagsStart() end
    SLASH_BOXERUI1 = "/boxer"
    SLASH_BOXERUI2 = "/bx"
    SlashCmdList.BOXERUI = Command
    -- /rl reloads the interface
    SLASH_BOXERUIRELOAD1 = "/rl"
    SlashCmdList.BOXERUIRELOAD = function() ReloadUI() end
end)
B.Command = Command