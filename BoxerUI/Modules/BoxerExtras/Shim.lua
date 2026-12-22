-- Extras: a few small helpers (action button range colours, the hand-in ping, the lag report, the
-- hunter pet reminder, the fishing helpers), here as one BoxerUI module. Their files are copied by
-- tools\sync_boxerui.ps1; this file is what they stand on: a saved-settings table, printing, and /boxer commands.
-- With the full set (the ForeverLazy addon) installed and enabled it does the same jobs itself, so this stays out.
-- This file is BoxerUI's own, kept as it is: the sync script copies it to Modules\BoxerExtras\Shim.lua.
local ADDON, host = ...
if host.B.ModuleSkip('BoxerExtras', 'extras') then return end
host.mods = host.mods or {}
local ns = { embeddedIn = "BoxerUI", host = host }
host.mods.BoxerExtras = ns
local B = host.B

local tn = host.mods.TrueNorth          -- its quest data and map library, for the hand-in ping
ns.L = function(s) return s end
ns.api = {
    hbd = (tn and tn.api and tn.api.hbd) or (LibStub and LibStub("HereBeDragons-2.0", true)),
    D2 = function(x1, y1, x2, y2) local dx, dy = x1 - x2, y1 - y2; return dx * dx + dy * dy end,
}
ns.data = (tn and tn.data) or { Field = function() return nil end }

local addon = { loaded = {}, version = "BoxerUI" }
ns.addon = addon

function addon.Print(msg) B.Print(tostring(msg)) end
function addon.GetDB()
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.extras = BoxerUIDB.extras or {}
    BoxerUIDB.extras.pos = BoxerUIDB.extras.pos or {}
    return BoxerUIDB.extras
end
function addon.ModuleOn() return true end
function addon.ApplyLayout() end
function addon:HandleExtraCommand() return false end
function addon.RefreshOptions() end
-- what is kept for the whole account (level cards, what the Hive learned)
function addon.GetRoot()
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.extrasRoot = BoxerUIDB.extrasRoot or {}
    local r = BoxerUIDB.extrasRoot
    r.levelCards = r.levelCards or {}
    return r
end
function addon.SpellsKnown() return {} end

-- the look of these windows, in Glass Skin's glass when that is built in
local function G() return _G.GlassSkin end
addon.Look = {
    Skin = function(b) local g = G(); if g and g.Button then pcall(g.Button, b) end return b end,
    SkinClose = function(b) local g = G(); if g and g.Close then pcall(g.Close, b) end return b end,
    Panel = function(f) local g = G(); if g and g.Panel then pcall(g.Panel, f, 0, 0, 0, 0) end end,
    Backdrop = function(f, a)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            f:SetBackdropColor(0.06, 0.09, 0.14, a or 0.95)
            f:SetBackdropBorderColor(0.31, 0.82, 0.77, 0.7)
        end
    end,
}

-- the level-up card, boxer style: the dog's face on top, a paw by every line, and a word from him
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local CHEERS = {
    "BORK! Good human. Best human.",
    "*happy butt wiggle* You did it!",
    "Zoomies for you! Treats for me?",
    "I watched the whole thing. Mostly. Woof.",
    "New level! Is it walk o'clock?",
}
function addon.LevelCardCheer(card)
    if not card.done then return "Keep going, human. I'm guarding your spot." end
    return CHEERS[(card.level or 0) % #CHEERS + 1]
end
-- confetti: little paper bits burst out of the dog's face, flutter down and are gone
local PIECES, LIFE, GRAVITY = 70, 3.5, 230
local COLORS = { { 0.31, 0.82, 0.77 }, { 1, 0.82, 0.2 }, { 1, 0.45, 0.65 }, { 0.55, 0.75, 1 }, { 0.6, 0.95, 0.4 }, { 1, 1, 1 } }
local function Between(a, b) return a + math.random() * (b - a) end
function addon.ConfettiStep(c, dt)
    c.age = c.age + dt
    if c.age >= LIFE then c:Hide(); return end
    local fade = c.age > LIFE - 1 and (LIFE - c.age) or 1
    for _, p in ipairs(c.pieces) do
        p.vy = math.max(p.vy - GRAVITY * dt, -90)                 -- paper falls slowly
        p.vx = p.vx * (1 - math.min(1, 1.4 * dt))
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        p.tex:ClearAllPoints()
        p.tex:SetPoint("CENTER", c, "TOP", p.x + math.sin(c.age * p.sway + p.turn) * 6, p.y)
        p.tex:SetSize(math.max(1, p.w * math.abs(math.cos(c.age * p.flip + p.turn))), p.h)      -- turning over as it falls
        p.tex:SetAlpha(fade)
    end
end
function addon.Confetti(f)
    local c = f.confetti
    if not c then
        c = CreateFrame("Frame", nil, f)
        c:SetAllPoints()
        c:SetFrameStrata("DIALOG")
        c.pieces = {}
        for i = 1, PIECES do
            local tex = c:CreateTexture(nil, "OVERLAY")
            local color = COLORS[(i - 1) % #COLORS + 1]
            tex:SetColorTexture(color[1], color[2], color[3], 1)
            c.pieces[i] = { tex = tex }
        end
        c:SetScript("OnUpdate", addon.ConfettiStep)
        f.confetti = c
    end
    for _, p in ipairs(c.pieces) do
        p.x, p.y = Between(-20, 20), Between(-15, 10)
        p.vx, p.vy = Between(-260, 260), Between(30, 220)
        p.w, p.h = Between(5, 9), Between(3, 6)
        p.sway, p.flip, p.turn = Between(2, 5), Between(5, 12), Between(0, 6.28)
    end
    c.age = 0
    c:Show()
    addon.ConfettiStep(c, 0)
end

function addon.DressLevelCard(f, card, rows)
    if not f.boxer then
        f.boxer = true
        f:SetSize(280, 252)
        local mark = f:CreateTexture(nil, "BORDER")
        mark:SetTexture(MEDIA .. "watermark")
        mark:SetSize(170, 170); mark:SetPoint("CENTER", 0, -10); mark:SetAlpha(0.06)
        local face = f:CreateTexture(nil, "OVERLAY")
        face:SetTexture(MEDIA .. "icon")
        face:SetSize(84, 84); face:SetPoint("CENTER", f, "TOP", 0, -2)
        f.title:ClearAllPoints(); f.title:SetPoint("TOP", 0, -46)
        f.under:ClearAllPoints(); f.under:SetPoint("TOP", 0, -72)
        f.paws = {}
        for i, line in ipairs(f.rows) do
            local y = -78 - i * 18
            line[1]:ClearAllPoints(); line[1]:SetPoint("TOPLEFT", 36, y)
            line[2]:ClearAllPoints(); line[2]:SetPoint("TOPRIGHT", -24, y)
            local paw = f:CreateTexture(nil, "OVERLAY")
            paw:SetTexture(MEDIA .. "paw")
            paw:SetSize(12, 12); paw:SetPoint("TOPLEFT", 18, y)
            f.paws[i] = paw
        end
        f.cheer = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.cheer:SetPoint("BOTTOM", 0, 44)
        f.cheer:SetWidth(250)
        f.cheer:SetTextColor(0.31, 0.82, 0.77)
    end
    for i, paw in ipairs(f.paws) do paw:SetShown(rows[i] ~= nil) end
    f.cheer:SetText(addon.LevelCardCheer(card))
    addon.Confetti(f)
end

-- a small window of lines (reports): addon.ReportWindow(title, lines)
local report
function addon.ReportWindow(title, lines)
    if not report then
        report = CreateFrame("Frame", "BoxerUI_ExtrasReport", UIParent, "BackdropTemplate")
        report:SetSize(460, 320)
        report:SetPoint("CENTER")
        report:SetFrameStrata("DIALOG")
        addon.Look.Backdrop(report, 0.96)
        report:EnableMouse(true); report:SetMovable(true)
        report:RegisterForDrag("LeftButton")
        report:SetScript("OnDragStart", report.StartMoving)
        report:SetScript("OnDragStop", report.StopMovingOrSizing)
        report.title = report:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        report.title:SetPoint("TOPLEFT", 14, -12)
        report.body = report:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        report.body:SetPoint("TOPLEFT", 14, -42)
        report.body:SetWidth(430); report.body:SetJustifyH("LEFT"); report.body:SetJustifyV("TOP")
        local close = CreateFrame("Button", nil, report, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        addon.Look.SkinClose(close)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUI_ExtrasReport") end
    end
    report.title:SetText(title or "")
    report.body:SetText(table.concat(lines or {}, "\n"))
    report:Show()
end

-- Sparkles: the game's own loot sparkle (console variable below) shows on things you can loot. It is one switch for the game,
-- so it cannot tell a quest item from a node: it is on when quest item sparkles are ticked, and for mining nodes and herbs when
-- Find Minerals or Find Herbs is switched on in the minimap tracking menu. The idea of the variable comes from Forever Loot
-- Sparkles by Ashtar Senior (GPL-3.0-or-later). If that addon is installed too, it does the job and this stays out of the way.
local SPARKLE_CVAR = "outlineModeShowLootEffectWhenDisabled"
local function SpellNameOf(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end
function B.GatherTracking()
    local on = {}
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return on end
    local minerals, herbs = SpellNameOf(2580), SpellNameOf(2383)
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local ok, a, b, c = pcall(C_Minimap.GetTrackingInfo, i)
        if ok then
            local name, active = a, c
            if type(a) == "table" then name, active = a.name, a.active end
            if active and name then
                if name == minerals then on.ore = true elseif name == herbs then on.herb = true end
            end
        end
    end
    return on
end
function B.SparkleWanted()
    local db = addon.GetDB()
    if _G.ForeverLootSparkles or (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ForeverLootSparkles")) then return nil end
    if db.questSparkles ~= false then return true end
    if db.nodeSparkles ~= false then
        local t = B.GatherTracking()
        if t.ore or t.herb then return true end
    end
    return false
end
local sparkleApplying, sparklePending
function B.SparkleApply()
    local want = B.SparkleWanted()
    if want == nil then return end
    if InCombatLockdown and InCombatLockdown() then sparklePending = true; return end
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then return end
    local cur = C_CVar.GetCVar(SPARKLE_CVAR)
    local value = want and "1" or "0"
    if cur == nil or cur == value then return end
    sparkleApplying = true
    pcall(C_CVar.SetCVar, SPARKLE_CVAR, value)
    sparkleApplying = false
end
local sparkle = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED", "MINIMAP_UPDATE_TRACKING", "CVAR_UPDATE" }) do pcall(sparkle.RegisterEvent, sparkle, e) end
sparkle:SetScript("OnEvent", function(_, event, arg1)
    if event == "CVAR_UPDATE" then
        if sparkleApplying or type(arg1) ~= "string" then return end
        local k = arg1:lower()
        if not (k == "graphicsquality" or k == "raidgraphicsquality" or k == SPARKLE_CVAR:lower()) then return end
    elseif event == "PLAYER_REGEN_ENABLED" and not sparklePending then
        return
    end
    sparklePending = false
    if C_Timer and C_Timer.After then C_Timer.After(1, B.SparkleApply) else B.SparkleApply() end
end)

-- /boxer range | ping | pet | fish | lag ...
function B.ExtraCommand(cmd, rest)
    if not host.mods.BoxerExtras then return false end
    local ok, handled = pcall(addon.HandleExtraCommand, addon, cmd, rest)
    return ok and handled and true or false
end

-- its options page, a tab in BoxerUI's window: one tick for each thing, the game's key bindings window has the fishing keys
B.EXTRAS = {
    -- text, key, "on" = on unless unticked / "off" = off unless ticked, what to call when it changes, what hovering says
    { "Colour action buttons: red out of range, blue no mana, grey cannot use", "rangeColor", "off", function() if addon.RangeColorRefresh then addon.RangeColorRefresh() end end,
      "Tints an action button red when your target is out of range, blue when you lack the mana, and grey when you cannot use it." },
    { "Ping when I reach the person who takes a finished quest", "handInPing", "on", nil,
      "When you walk up to the person who takes a quest you have finished, a message flashes, a sound plays and the minimap pings. Needs TrueNorth for the quest data." },
    { "Hunter: remind me when my pet needs feeding or is gone", "petRemind", "on", nil,
      "Hunters only: a reminder appears when your pet is unhappy or missing." },
    { "Hunter: warn me when my ammo runs low", "ammoRemind", "on", nil,
      "Hunters only: a warning when your ammo is getting low." },
    { "Sparkle on quest items I can loot (the game's own sparkle)", "questSparkles", "on", function() B.SparkleApply() end,
      "Keeps the game's own loot sparkle on, so you never walk past a quest item. Graphics presets switch it off; this puts it back." },
    { "Sparkle mining nodes and herbs while Find Minerals / Find Herbs is on", "nodeSparkles", "on", function() B.SparkleApply() end,
      "The game has one sparkle switch for lootable things. With this ticked it is also on while Find Minerals or Find Herbs is switched on in the minimap tracking menu." },
    { "Show the level-up card by itself when I level (/boxer levelcard shows the last one)", "levelCard", "on", nil,
      "A card when you level that says how the level went: time, quests handed in, distance walked, money and deaths. The numbers are kept either way." },
    { "Coach and pace: learn from my own play, kept on this computer only (/boxer coach, /boxer pace)", "hiveOn", "off", nil,
      "Measures how much XP you really earn per hour, per zone, from your own play. Nothing is sent to anyone. The coach needs this to have anything to say." },
    { "Pedometer: count the distance I walk", "pedometer", "on", nil,
      "Adds up the distance you cover on foot (not mounted, not on a flight). /boxer steps shows it." },
    { "Fishing: louder bobber splash", "fishSound", "off", nil, "Turns the effects up and the music down while you fish, so you hear the splash." },
    { "Fishing: pole button (pole on, weapons back)", "fishSwap", "off", nil, "A button: one click puts your fishing pole on, the next puts your weapons back." },
    { "Fishing: lure button and a warning when the lure is gone", "fishLure", "off", nil, "A lure button, and a warning when your pole has no lure or it is about to wear off." },
    { "Fishing: pick up what I fish up by itself", "fishAutoLoot", "off", nil, "Loots what you fish up without you clicking." },
    { "Fishing: catch log for each zone (/boxer fish log)", "fishLog", "off", nil, "Keeps a count of what you catch in each zone." },
    { "Fishing: show my skill and the points gained", "fishSkill", "off", nil, "Shows your fishing skill and the points you gained this session on the fishing bar." },
    { "Fishing: show what I can cook from my catch", "fishCook", "off", nil, "Shows what you could cook from your catch on the fishing bar." },
    { "Fishing: show what I have earned this session", "fishValue", "off", nil, "Shows about how much your catch is worth on the fishing bar." },
    { "Fishing: double right-click casts while the pole is on", "fishDoubleClick", "off", nil, "Casts your line when you right-click twice while the pole is on." },
}function B.ExtraGet(key)
    for _, e in ipairs(B.EXTRAS) do
        if e[2] == key then
            local v = addon.GetDB()[key]
            if e[3] == "on" then return v ~= false end
            return v == true
        end
    end
end
function B.ExtraSet(key, on)
    for _, e in ipairs(B.EXTRAS) do
        if e[2] == key then
            local db = addon.GetDB()
            if e[3] == "on" then
                if on then db[key] = nil else db[key] = false end
            else
                if on then db[key] = true else db[key] = nil end
            end
            if e[4] then pcall(e[4]) end
            return true
        end
    end
    return false
end

local panel = CreateFrame("Frame", "BoxerUI_ExtrasOptions", UIParent)
panel:Hide()
local built
local boxes = {}
local function Build()
    if built then return end
    built = true
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Extras")
    local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    note:SetText("Small helpers. Fishing keys are in the game's Key Bindings window, under Fishing.")
    for i, e in ipairs(B.EXTRAS) do
        local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        box:SetSize(24, 24)
        box:SetPoint("TOPLEFT", 16, -56 - (i - 1) * 26)
        local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("LEFT", box, "RIGHT", 4, 0)
        label:SetText(e[1])
        box:SetScript("OnClick", function(self) B.ExtraSet(e[2], self:GetChecked() and true or false) end)
        if B.Tip then B.Tip(box, e[1], e[5] or ("Ticked: on. Unticked: off. (" .. e[2] .. ")")) end
        boxes[e[2]] = box
    end
end
panel:SetScript("OnShow", function()
    Build()
    for key, box in pairs(boxes) do box:SetChecked(B.ExtraGet(key) and true or false) end
end)
