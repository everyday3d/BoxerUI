BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Bringing over the settings of our separate addons, when the player says so.
-- On arrival a pop-up asks: Import mine, or Use defaults. Either way the separate copies are switched off, and their own
-- saved files are left as they are.
--   switched on  : their settings are copied now (Core.lua, HandOver).
--   switched off : the game does not load their settings, so they are switched on for one reload, copied, and switched off.
--   deleted      : nothing to read; the addon has to be put back first.
-- Turning BoxerUI off gives back the separate addons it switched off (/boxer off, with a tick list to choose).
-- This file runs before BoxerUI's own saved settings are read, while the separate addons' are already in place.
local ADDON, ns = ...
local B = ns.B

-- every separate addon whose settings a part of BoxerUI can use
local function Sources()
    local list, vars = {}, {}
    for _, s in ipairs(B.SCOPES or {}) do vars[s.key] = s.vars end
    for _, m in ipairs(B.MODULES) do
        if m.built and m.addon and vars[m.key] then list[#list + 1] = { addon = m.addon, name = m.name, key = m.key, vars = vars[m.key] } end
    end
    list[#list + 1] = { addon = "LazyBags", name = "LazyBags", key = "bagtastic", vars = { "LazyBagsDB" } }     -- Bagtastic's old name
    return list
end

-- what the separate addons loaded, before BoxerUI's own copy of the same tables is read over the top
local early = {}
for _, src in ipairs(Sources()) do
    for _, var in ipairs(src.vars) do if type(_G[var]) == "table" then early[var] = _G[var] end end
end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return fn and fn(name) and true or false
end
local function Disable(name)
    if C_AddOns and C_AddOns.DisableAddOn then pcall(C_AddOns.DisableAddOn, name) end
end
-- one that was running when BoxerUI switched it off: it goes back if BoxerUI is turned off
local function TookOver(name)
    local d = B.DB()
    d.off = d.off or {}
    d.off[name] = true
end
local function Names(list)
    local out = {}
    for _, src in ipairs(list) do out[#out + 1] = src.name end
    return table.concat(out, ", ")
end
-- already brought over (or handed over by an earlier version)
local function Done(src)
    local d = B.DB()
    if d.gaveBack and d.gaveBack[src.addon] then return false end       -- it has been on its own since: ask again
    for _, var in ipairs(src.vars) do
        if (d.carry and d.carry[var]) or (d.migrated and d.migrated[var]) then return true end
    end
    for flag in pairs(d.handed or {}) do
        if src.addon ~= "LazyBags" and flag:sub(1, #src.key + 1) == src.key .. "|" then return true end
    end
    return false
end
local function Keep(src)
    local d = B.DB()
    d.carry = d.carry or {}
    d.migrated = d.migrated or {}
    for _, var in ipairs(src.vars) do
        if early[var] then d.carry[var] = B.CopyTable(early[var]); d.migrated[var] = nil end
    end
end

-- What each character carries is not a setting: it comes over whichever button was picked. It is set aside in BoxerUI's own
-- saved file while the old bag addon's table is loaded, and poured into BoxerUI's bags once those are the ones in use.
local BAG_VARS = { "BagtasticDB", "LazyBagsDB" }
local function HoldChars()
    local d = B.DB()
    for _, var in ipairs(BAG_VARS) do
        local inv = early[var] and early[var].inv
        if type(inv) == "table" then
            d.bagChars = d.bagChars or {}
            for key, c in pairs(inv) do
                if type(c) == "table" then d.bagChars[key] = B.CopyTable(c) end
            end
        end
    end
end
-- One list into another. BoxerUI's own record of a character stands; what it has none of is filled in, and a bank or mail
-- seen more recently replaces an older one. A character already known under its name is not added again under a realm.
local function Fill(dest, from)
    local keys = {}
    for key, c in pairs(from) do if type(c) == "table" then keys[#keys + 1] = key end end
    -- the names without a realm first: they are the ones in use
    table.sort(keys, function(a, b)
        local x, y = a:sub(-1) == "-", b:sub(-1) == "-"
        if x ~= y then return x end
        return a < b
    end)
    for _, key in ipairs(keys) do
        local c, mine = from[key], dest[key]
        if not mine then
            local name, realm = key:match("^([^%-]*)%-(.*)$")
            local known = false
            for other in pairs(dest) do
                local n, r = other:match("^([^%-]*)%-(.*)$")
                if name and n == name and (r == "" or realm == "") then known = true; break end
            end
            if not known then dest[key] = B.CopyTable(c) end
        else
            for _, kind in ipairs({ "bank", "mail" }) do
                if c[kind] and (c[kind .. "Time"] or 0) > (mine[kind .. "Time"] or 0) then
                    mine[kind], mine[kind .. "Time"] = B.CopyTable(c[kind]), c[kind .. "Time"]
                end
            end
            for field, value in pairs(c) do
                if mine[field] == nil then mine[field] = B.CopyTable(value) end
            end
        end
    end
end

-- the old bag addon's characters (held above), and Forever Lazy's whenever it is running: its list is only read
function B.PourChars()
    local d = B.DB()
    if Loaded("Bagtastic") or Loaded("LazyBags") or type(_G.BagtasticDB) ~= "table" then return end
    local lazy = type(_G.ForeverLazyDB) == "table" and type(_G.ForeverLazyDB.inv) == "table" and _G.ForeverLazyDB.inv
    if not (d.bagChars or lazy) then return end
    BagtasticDB.inv = BagtasticDB.inv or {}
    if d.bagChars then Fill(BagtasticDB.inv, d.bagChars); d.bagChars = nil end
    if lazy then Fill(BagtasticDB.inv, lazy) end
end
-- called by Profiles.lua once BoxerUI's saved settings are in, before anything uses them
function B.ImportAtLoad()
    local d = B.DB()
    d.own = d.own or {}
    local asked, got = d.fetch or {}, {}
    for _, src in ipairs(Sources()) do
        if Loaded(src.addon) then
            for _, var in ipairs(src.vars) do
                if early[var] then
                    -- the game keeps one table per name: the running addon gets its own back, BoxerUI's is set aside
                    if d.own[var] == nil then d.own[var] = type(_G[var]) == "table" and _G[var] ~= early[var] and B.CopyTable(_G[var]) or false end
                    _G[var] = early[var]
                end
            end
            if asked[src.addon] then
                if asked[src.addon] ~= "chars" then Keep(src) end       -- "chars": defaults were picked, only the characters come
                Disable(src.addon); got[#got + 1] = src.name
            end
        else
            -- it is gone again: BoxerUI's own settings (or none, so defaults) come back
            for _, var in ipairs(src.vars) do
                if d.own[var] ~= nil then _G[var] = d.own[var] or nil; d.own[var] = nil end
            end
        end
    end
    HoldChars()
    d.fetch = nil
    B.fetched = #got > 0 and got or nil
end

-- separate addons that are installed but switched off, and have not been brought over yet
function B.ImportWaiting()
    local api = C_AddOns
    if not (api and api.DoesAddOnExist and api.EnableAddOn) then return {} end
    local list = {}
    for _, src in ipairs(Sources()) do
        if not Done(src) and api.DoesAddOnExist(src.addon) and not B.ModuleStandalone(src.addon) then list[#list + 1] = src end
    end
    return list
end
-- separate addons running right now that have not been brought over
local function Running()
    local list = {}
    for _, src in ipairs(Sources()) do
        if Loaded(src.addon) and not Done(src) then list[#list + 1] = src end
    end
    return list
end
function B.ImportNeedsAsk()
    return not B.DB().choice and (#Running() > 0 or #B.ImportWaiting() > 0)
end

local function Reload() if ReloadUI then ReloadUI() end end

-- choice: "import" or "default"
function B.ImportChoose(choice)
    local d = B.DB()
    local running, waiting = Running(), B.ImportWaiting()
    B.TakeBackup("latest")
    d.choice = choice
    d.gaveBack = nil
    for _, src in ipairs(running) do TookOver(src.addon) end
    for _, src in ipairs(running) do
        if choice == "import" then Keep(src) end
    end
    if B.HandOver then B.HandOver() end
    for _, src in ipairs(running) do Disable(src.addon) end
    -- with defaults, only the old bag addon is worth switching on: for its list of your characters
    local fetch = {}
    for _, src in ipairs(waiting) do
        if choice == "import" then fetch[#fetch + 1] = { src.addon, true }
        elseif src.key == "bagtastic" then fetch[#fetch + 1] = { src.addon, "chars" } end
    end
    if #fetch > 0 then
        -- switch them on: the next login reads their settings (B.ImportAtLoad)
        d.fetch = {}
        for _, one in ipairs(fetch) do
            d.fetch[one[1]] = one[2]
            pcall(C_AddOns.EnableAddOn, one[1])
        end
        Reload()
    elseif #running > 0 then
        Reload()
    end
end

local function Ask(which, text, yes, no, onYes, onNo)
    if not (StaticPopupDialogs and StaticPopup_Show) then B.Print(text); return end
    StaticPopupDialogs[which] = { text = text, button1 = yes, button2 = no, OnAccept = onYes,
        -- the second button is an answer however the game words the reason; only the pop-up being replaced by itself is not
        OnCancel = function(_, _, reason) if onNo and reason ~= "override" then onNo() end end,
        timeout = 0, whileDead = true, hideOnEscape = false, preferredIndex = 3 }
    StaticPopup_Show(which)
end

local function AskFirst(names)
    Ask("BOXERUI_IMPORT", "WOOF! You've had these on their own: " .. names ..
        ".\n\nBring your old settings into BoxerUI, or start with the defaults?\n(The screen reloads.)",
        "Import mine", "Use defaults",
        function() B.ImportChoose("import") end, function() B.ImportChoose("default") end)
end

-- /boxer import
function B.ImportAsk()
    local d = B.DB()
    local list = {}
    for _, src in ipairs(Running()) do list[#list + 1] = src end
    for _, src in ipairs(B.ImportWaiting()) do list[#list + 1] = src end
    if #list > 0 then AskFirst(Names(list)); return end
    -- said "defaults" before, and the copies are still here
    if d.choice == "default" and d.carry and next(d.carry) then
        Ask("BOXERUI_IMPORT_LATER", "WOOF! I still have your old settings. Use them instead of what BoxerUI has now?\n(The screen reloads.)",
            "Import mine", "Keep these", function() d.choice = "import"; d.migrated = {}; Reload() end)
        return
    end
    B.Print("nothing to bring over: no settings from separate addons are waiting")
end

-- ---------------------------------------------------------------- turning BoxerUI off
-- the separate addons BoxerUI switched off that are still installed
function B.GiveBackList()
    local d = B.DB()
    local mine = {}
    for name in pairs(d.off or {}) do mine[name] = true end
    for flag in pairs(d.handed or {}) do                          -- handed over by an earlier version
        for _, src in ipairs(Sources()) do
            if src.addon ~= "LazyBags" and flag:sub(1, #src.key + 1) == src.key .. "|" then mine[src.addon] = true end
        end
    end
    local list = {}
    for _, src in ipairs(Sources()) do
        if mine[src.addon] and C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(src.addon) then list[#list + 1] = src end
    end
    return list
end

-- Questie's tracker was moved into BoxerUI's panel: back where it was before BoxerUI first ran
local function QuestieBack()
    local d = B.DB()
    local orig = d.backup and d.backup.original and d.backup.original.vars
    local was, now = orig and orig.QuestieConfig, _G.QuestieConfig
    if not (was and was.profiles and now and now.profiles) then return end
    for name, profile in pairs(now.profiles) do
        local old = was.profiles[name]
        if old then
            for _, k in ipairs({ "TrackerLocation", "TrackerWidth", "TrackerHeight", "trackerSetpoint", "trackerLocked" }) do
                profile[k] = B.CopyTable(old[k])
            end
        end
    end
end

-- picks: { folder = true } for the ones to switch back on
function B.GiveBack(picks)
    local d = B.DB()
    d.gaveBack = d.gaveBack or {}
    for _, src in ipairs(B.GiveBackList()) do
        d.gaveBack[src.addon] = true
        if picks[src.addon] then pcall(C_AddOns.EnableAddOn, src.addon) end
    end
    d.off, d.handed, d.choice, d.fetch = {}, {}, nil, nil
    QuestieBack()
    if C_AddOns.SaveAddOns then pcall(C_AddOns.SaveAddOns) end
end

local function TurnOff(picks)
    B.GiveBack(picks)
    if B.SparkleRestore then B.SparkleRestore() end
    if B.CombatTextGame then B.CombatTextGame(true) end
    if C_AddOns.DisableAddOn then pcall(C_AddOns.DisableAddOn, ADDON) end
    if C_AddOns.SaveAddOns then pcall(C_AddOns.SaveAddOns) end
    Reload()
end

local off
function B.OffWindow()
    if not (C_AddOns and C_AddOns.EnableAddOn and C_AddOns.DisableAddOn) then
        B.Print("untick BoxerUI in the AddOns list to turn it off"); return
    end
    local list = B.GiveBackList()
    if off then off:Hide() end
    off = CreateFrame("Frame", "BoxerUIOff", UIParent, "BackdropTemplate")
    off:SetSize(400, 150 + #list * 26)
    off:SetPoint("CENTER", 0, 80)
    off:SetFrameStrata("FULLSCREEN_DIALOG")
    off:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    off:SetBackdropColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.11 * BoxerUITint[3], 0.98); off:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.8)
    off:EnableMouse(true)
    local title = off:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14); title:SetText("Turn BoxerUI off?")
    local words = off:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    words:SetPoint("TOP", 0, -40); words:SetWidth(370)
    words:SetText(#list > 0 and "Tick the add-ons to switch back on, just as you had them:" or "BoxerUI has no separate add-ons of yours to give back.")
    local ticks = {}
    for i, src in ipairs(list) do
        local tick = CreateFrame("CheckButton", nil, off, "UICheckButtonTemplate")
        tick:SetSize(24, 24); tick:SetPoint("TOPLEFT", 40, -44 - i * 26)
        if EverydayKit and EverydayKit.Tick then EverydayKit.Tick(tick) end   -- a glass switch, not a tick box
        tick:SetChecked(true)
        local name = tick:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("LEFT", tick, "RIGHT", 6, 0); name:SetText(src.name)
        ticks[src.addon] = tick
    end
    local yes = CreateFrame("Button", nil, off, "UIPanelButtonTemplate")
    yes:SetSize(170, 26); yes:SetPoint("BOTTOMLEFT", 20, 16); yes:SetText("Turn off and reload")
    yes:SetScript("OnClick", function()
        local picks = {}
        for name, tick in pairs(ticks) do if tick:GetChecked() then picks[name] = true end end
        TurnOff(picks)
    end)
    local no = CreateFrame("Button", nil, off, "UIPanelButtonTemplate")
    no:SetSize(170, 26); no:SetPoint("BOTTOMRIGHT", -20, 16); no:SetText("Keep BoxerUI")
    no:SetScript("OnClick", function() off:Hide() end)
    off.ticks = ticks
    off:Show()
    return off
end

-- unticked in the game's own AddOns list instead: give them all back on the way out, unless some were picked there already
local out = CreateFrame("Frame")
out:RegisterEvent("PLAYER_LOGOUT")
out:SetScript("OnEvent", function()
    local api = C_AddOns
    if not (api and api.GetAddOnEnableState) then return end
    local ok, state = pcall(api.GetAddOnEnableState, UnitName and UnitName("player"), ADDON)
    if not ok or state ~= 0 then return end
    if B.SparkleRestore then B.SparkleRestore() end
    if B.CombatTextGame then B.CombatTextGame(true) end
    local picks = {}
    for _, src in ipairs(B.GiveBackList()) do
        if B.ModuleStandalone(src.addon) then return end
        picks[src.addon] = true
    end
    if next(picks) then B.GiveBack(picks) end
end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    pcall(B.PourChars)
    if not (C_Timer and C_Timer.After) then return end
    local function Offer()
        if B.touring then C_Timer.After(3, Offer); return end          -- after the welcome tour, not under it
        if B.fetched then
            Ask("BOXERUI_IMPORTED", "Got them! Fetched from: " .. table.concat(B.fetched, ", ") .. ".\n\nOne more reload and they're yours.",
                "Reload", "Later", Reload)
        elseif B.ImportNeedsAsk() then
            local list = {}
            for _, src in ipairs(Running()) do list[#list + 1] = src end
            for _, src in ipairs(B.ImportWaiting()) do list[#list + 1] = src end
            AskFirst(Names(list))
        end
    end
    C_Timer.After(7, Offer)
end)
