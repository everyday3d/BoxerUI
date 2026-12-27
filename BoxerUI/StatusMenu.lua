BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's experience bar and game menu.
--   * a slim glass experience bar along the bottom of the screen (rested XP shown as a lighter band behind it);
--     the game's own experience / reputation bar is put away so there is only one
--   * the game's row of menu buttons (character, spellbook, quests ...) is put away and replaced by one small button
--     on the right panel that opens the same things as a list, so nothing sits on top of the action bars
-- Both are on to start with and each has its own switch: /boxer xp, /boxer menu.
local ADDON, ns = ...
local B = ns.B

local function Num(v) return type(v) == "number" and v or nil end
local function Plain(fn, ...)
    local ok, v = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(v)) then return Num(v) end
end

local hidden
local function Hider()
    if not hidden then
        hidden = CreateFrame("Frame", "BoxerUIStatusHidden", UIParent)
        hidden:Hide()
    end
    return hidden
end
local function PutAway(f)
    if not (f and f.SetParent) then return end
    local h = Hider()
    if securecallfunction then pcall(securecallfunction, f.SetParent, f, h) else pcall(f.SetParent, f, h) end
end

--------------------------------------------------------------------------------
-- the experience tooltip: the same things the ring round the player frame says
--------------------------------------------------------------------------------
local function Commas(n)
    local out = tostring(math.floor((n or 0) + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
local function Number(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok and type(v) == "number" and not (issecretvalue and issecretvalue(v)) then return v end
end

-- quests finished but not handed in: how many, and the experience they would give
local function DoneQuests()
    local count, xp = 0, 0
    local Q = C_QuestLog
    if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then return 0, 0 end
    for i = 1, Number(Q.GetNumQuestLogEntries) or 0 do
        pcall(function()
            local info = Q.GetInfo(i)
            local id = info and not info.isHeader and info.questID
            if not id then return end
            local ready
            if Q.ReadyForTurnIn then ready = Q.ReadyForTurnIn(id) elseif Q.IsComplete then ready = Q.IsComplete(id) end
            if not ready then return end
            count = count + 1
            local give = Number(_G.GetQuestLogRewardXP, id)
            if (not give or give == 0) and SelectQuestLogEntry and GetRewardXP then
                SelectQuestLogEntry(info.questLogIndex or i); give = Number(GetRewardXP)
            end
            xp = xp + (give or 0)
        end)
    end
    return count, xp
end

-- seconds left on an experience bonus buff, if one is running
local function BonusLeft()
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    for i = 1, 40 do
        local ok, left = pcall(function()
            local a = get("player", i, "HELPFUL")
            if not a then return false end
            local n = a.name:lower()
            if n == "boosted rest" or (n:find("bonus", 1, true) and (n:find("xp", 1, true) or n:find("experience", 1, true))) then
                return a.expirationTime - GetTime()
            end
        end)
        if ok and left == false then return nil end
        if ok and type(left) == "number" and left > 0 then return left end
    end
end

function B.XPTip(owner)
    local xp, top = Number(UnitXP, "player"), Number(UnitXPMax, "player")
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    local level = Number(UnitLevel, "player")
    GameTooltip:AddLine("Experience" .. (level and ("  -  level " .. level) or ""), 1, 0.82, 0.3)
    if xp and top and top > 0 then
        local pct = xp / top * 100
        local function Row(l, r, c1, c2, c3) GameTooltip:AddDoubleLine(l, r, c1 or 0.8, c2 or 0.8, c3 or 0.85, 1, 1, 1) end
        Row("This level", string.format("%s / %s  (%.1f%%)", Commas(xp), Commas(top), pct))
        Row("To go", string.format("%s  (%.1f%%)", Commas(top - xp), 100 - pct))
        Row("Bubbles left", string.format("%d of 20", math.ceil((top - xp) / top * 20 - 0.0001)))
        local rested = Number(GetXPExhaustion) or 0
        if rested > 0 then
            Row("Rested", string.format("%s  (%.0f%% of a level)", Commas(rested), rested / top * 100), 0.3, 0.7, 1)
            GameTooltip:AddLine("Kills give double experience until it runs out.", 0.6, 0.6, 0.65, true)
        else
            Row("Rested", "none", 0.3, 0.7, 1)
        end
        local done, give = DoneQuests()
        GameTooltip:AddLine(" ")
        Row("Finished quests to hand in", done > 0 and tostring(done) or "none", 1, 0.82, 0.3)
        if give > 0 then
            Row("They would give", string.format("%s  (%.1f%% of a level)", Commas(give), give / top * 100), 1, 0.82, 0.3)
            if xp + give >= top then GameTooltip:AddLine("Enough to take you to the next level!", 0.35, 1, 0.45, true)
            else Row("You would be at", string.format("%.1f%% of this level", (xp + give) / top * 100)) end
        end
        if _G.IsResting and IsResting() then GameTooltip:AddLine("You are resting: rested experience is building.", 0.6, 0.9, 0.6, true) end
        local left = BonusLeft()
        if left then
            Row("Bonus XP", left >= 3600 and string.format("%.1f hours left", left / 3600) or string.format("%d min left", math.ceil(left / 60)), 0.35, 1, 0.45)
        end
    end
    GameTooltip:Show()
end

--------------------------------------------------------------------------------
-- experience bar
--------------------------------------------------------------------------------
local bar
local GAME_XP = { "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
                  "MainMenuExpBar", "ReputationWatchBar", "MainMenuBarMaxLevelBar", "ExhaustionTick" }

function B.XPOn() local d = B.DB(); return d.xpbar ~= false end
function B.SetXP(on)
    B.DB().xpbar = on and true or false
    B.Print(on and "BoxerUI's experience bar is on (the game's comes back after a /reload when it is off)" or "BoxerUI's experience bar is off")
    if B.XPRefresh then B.XPRefresh() end
end

-- the player frame can show experience as a ring round the portrait: then this bar steps aside, unless it is ticked to stay
function B.XPRingOn()
    local d = _G.PillboxUFDB
    if type(d) ~= "table" or d.playerXPRing ~= true or d.player == false or d.playerXP == false or d.keepXPBar then return false end
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    return (B.embedded and B.embedded.pillbox) or (loaded and loaded("PillboxUF")) and true or false
end

function B.XPRefresh()    if not bar then return end
    local on = B.XPOn() and not B.XPRingOn()
    local xp, top = Plain(UnitXP, "player"), Plain(UnitXPMax, "player")
    local cap = Plain(GetMaxPlayerLevel)
    local level = Plain(UnitLevel, "player")
    if B.SetBarsLow then B.SetBarsLow(B.XPRingOn() or (cap and level and level >= cap)) end
    if not (on and xp and top and top > 0) or (cap and level and level >= cap) then bar:Hide(); return end
    bar:Show()
    local w = (bar:GetWidth() or 0) - 2
    if w <= 0 then w = 600 end
    local rest = Plain(GetXPExhaustion) or 0
    bar.fill:SetWidth(math.max(1, w * math.min(1, xp / top)))
    bar.rest:SetWidth(math.max(1, w * math.min(1, (xp + rest) / top)))
    bar.rest:SetShown(rest > 0)
    bar.xp, bar.top, bar.restXP = xp, top, rest
    bar.text:SetText(string.format("%d%%%s", math.floor(xp / top * 100), rest > 0 and string.format("  (rested %d%%)", math.floor(rest / top * 100)) or ""))
end

-- it lives in the bottom of the panels: between the left and the right one, level with their lower edge
function B.XPPlace()
    if not bar then return end
    bar:ClearAllPoints()
    if B.PanelRect and B.PanelsOn and B.PanelsOn() then
        local lx, ly, lw = B.PanelRect("left")
        local rx = B.PanelRect("right")
        if rx and B.RightTuckOffset then rx = rx - B.RightTuckOffset() end       -- the bar keeps its place
        if lx and rx and rx > lx + lw + 40 then
            bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", lx + lw + 6, 1)
            bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", rx - 6, 1)
            return
        end
    end
    bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
end

local function BuildXP()
    bar = CreateFrame("Frame", "BoxerUIXPBar", UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetHeight(12)
    bar:EnableMouse(true)
    bar.edge = bar:CreateTexture(nil, "BACKGROUND")
    bar.edge:SetAllPoints()
    bar.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    local inner = CreateFrame("Frame", nil, bar)
    inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
    bar.inner = inner
    bar.back = inner:CreateTexture(nil, "BACKGROUND")
    bar.back:SetAllPoints()
    bar.back:SetColorTexture(0.03 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], 0.92)
    bar.text = inner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER")
    bar.rest = bar:CreateTexture(nil, "BORDER")
    bar.rest:SetParent(inner); bar.rest:SetPoint("TOPLEFT"); bar.rest:SetPoint("BOTTOMLEFT")
    bar.rest:SetColorTexture(0.25, 0.55, 0.9, 0.55)
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetParent(inner); bar.fill:SetPoint("TOPLEFT"); bar.fill:SetPoint("BOTTOMLEFT")
    bar.fill:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.95)
    bar:SetScript("OnSizeChanged", function() B.XPRefresh() end)
    bar:SetScript("OnEnter", function(self) B.XPTip(self) end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the ring is ticked and unticked in another window: look once a second (a hidden bar cannot look for itself)
    local watch, acc, was = CreateFrame("Frame"), 0, nil
    watch:SetScript("OnUpdate", function(_, e)
        acc = acc + e
        if acc < 1 then return end
        acc = 0
        local now = B.XPRingOn()
        if now ~= was then was = now; B.XPRefresh() end
    end)
    bar:RegisterEvent("PLAYER_XP_UPDATE"); bar:RegisterEvent("PLAYER_LEVEL_UP")
    bar:RegisterEvent("UPDATE_EXHAUSTION"); bar:RegisterEvent("PLAYER_ENTERING_WORLD")
    bar:SetScript("OnEvent", function() B.XPRefresh() end)
    for _, name in ipairs(GAME_XP) do PutAway(_G[name]) end
    B.XPPlace()
    if B.PlacePanels and not B.xpHooked then
        B.xpHooked = true
        local was = B.PlacePanels
        B.PlacePanels = function(...) local r = was(...); B.XPPlace(); B.XPRefresh(); if B.meterWindow then B.PlaceMeter(B.meterWindow) end; pcall(B.PlaceStance); pcall(B.BuildStance); pcall(B.PlaceBags); return r end
    end
    B.XPRefresh()
end

--------------------------------------------------------------------------------
-- game menu
--------------------------------------------------------------------------------
local ENTRIES = {
    { "Character", "CharacterMicroButton" }, { "Spellbook", "SpellbookMicroButton" }, { "Talents", "TalentMicroButton" },
    { "Achievements", "AchievementMicroButton" }, { "Quest log", "QuestLogMicroButton" }, { "Guild", "GuildMicroButton" },
    { "Social", "SocialsMicroButton" }, { "Friends", "FriendsMicroButton" }, { "Group finder", "LFGMicroButton" },
    { "Legacy", "LegacyMicroButton" }, { "Collections", "CollectionsMicroButton" }, { "Adventure guide", "EJMicroButton" }, { "Shop", "StoreMicroButton" },
    { "Help", "HelpMicroButton" }, { "Main menu", "MainMenuMicroButton" },
}
-- the game's pop-up tips ("You have unspent talent points") point at a menu button, and those buttons are put away: the tip
-- would hang in the middle of the screen pointing at nothing. It is shown on the gear icon instead, which holds the same menu.
do
    local moving = false
    local function Redirect(_, parent, info)
        if moving or type(info) ~= "table" or not (parent and parent.GetName) then return end
        local n = parent:GetName()
        if not (n and n:find("MicroButton$")) then return end
        local gear = _G.BoxerUIMenuButton
        if not (gear and _G.HelpTip and HelpTip.Show and HelpTip.Hide) then return end
        moving = true
        pcall(function()
            HelpTip:Hide(parent, info.text)
            local style = HelpTip.ButtonStyle and HelpTip.ButtonStyle.Close
            HelpTip:Show(gear, { text = info.text, buttonStyle = style, targetPoint = HelpTip.Point and HelpTip.Point.BottomEdgeCenter,
                system = "BoxerUI", systemPriority = info.systemPriority, offsetY = 0, hideArrow = false })
        end)
        moving = false
    end
    if hooksecurefunc and _G.HelpTip and HelpTip.Show then pcall(hooksecurefunc, HelpTip, "Show", Redirect) end
    -- tips that appear before the gear icon exists, and the older one-frame alerts (TalentMicroButtonAlert and friends), are found
    -- by looking again every second
    local ALERTS = { "TalentMicroButtonAlert", "CollectionsMicroButtonAlert", "EJMicroButtonAlert", "LFDMicroButtonAlert",
        "CharacterMicroButtonAlert", "SpellbookMicroButtonAlert", "AchievementMicroButtonAlert", "GuildMicroButtonAlert",
        "QuestLogMicroButtonAlert", "LFGMicroButtonAlert", "HelpMicroButtonAlert" }
    -- a pop-up tip is any shown frame with an arrow and a close button; one that talks about talents, the spellbook and so on
    -- and is not already on the gear icon gets moved there
    local function TipText(f)
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then
                local s = r:GetText()
                if type(s) == "string" and s ~= "" then return s end
            end
        end
        for _, k in ipairs({ "Text", "text", "TextLabel" }) do
            local fs = f[k]
            if fs and fs.GetText then local s = fs:GetText(); if type(s) == "string" and s ~= "" then return s end end
        end
    end
    function B.FindTips()
        local found = {}
        for _, c in ipairs({ UIParent:GetChildren() }) do
            -- some of the game's own frames are off limits to addons: ask first, and never let one stop the loop
            local forbidden = c.IsForbidden and c:IsForbidden()
            if not forbidden then
                pcall(function()
                    if c:IsShown() and (c.Arrow or c.arrow) and (c.CloseButton or c.Close or c.close or c.closeButton) then
                        found[#found + 1] = c
                    end
                end)
            end
        end
        return found
    end
    local function Fix()
        local gear = _G.BoxerUIMenuButton
        if not gear then return end
        for _, f in ipairs(B.FindTips()) do
            local okT, text = pcall(function() return (TipText(f) or ""):lower() end)
            if not okT then text = "" end
            if text:find("talent") or text:find("spellbook") or text:find("new spell") or text:find("achievement") or text:find("collection") or text:find("adventure") then
                pcall(function()
                    local _, rel = f:GetPoint()
                    if rel ~= gear then
                        -- the gear icon is at the edge of the screen, so the box hangs from its right side and only the arrow is centred on it
                        f:ClearAllPoints(); f:SetPoint("BOTTOMRIGHT", gear, "TOPRIGHT", 12, 24)
                        for _, k in ipairs({ "Arrow", "arrow", "ArrowGlow", "ArrowGlowTop" }) do
                            local ar = f[k]
                            if ar and ar.ClearAllPoints then ar:ClearAllPoints(); ar:SetPoint("BOTTOM", gear, "TOP", 0, 2) end
                        end
                    end
                end)
            end
        end
        for _, n in ipairs(ALERTS) do
            local f = _G[n]
            if f and f.IsShown and f:IsShown() and not f.boxerMoved then
                pcall(function() f:ClearAllPoints(); f:SetPoint("BOTTOM", gear, "TOP", 0, 14) end)
            end
        end
        local tips = _G.HelpTip and HelpTip.framePool and HelpTip.framePool.EnumerateActive and HelpTip.framePool
        if tips then
            local list = {}
            pcall(function() for fr in tips:EnumerateActive() do list[#list + 1] = fr end end)
            for _, fr in ipairs(list) do
                local info, target = fr.info, fr.target or fr.parent
                local tn = target and target.GetName and target:GetName()
                if info and tn and tn:find("MicroButton$") then Redirect(nil, target, info) end
            end
        end
    end
    local t, acc = CreateFrame("Frame"), 0
    t:SetScript("OnUpdate", function(_, e) acc = acc + e; if acc >= 1 then acc = 0; pcall(Fix) end end)
end
local MICRO_PARTS = { "MicroMenu", "MicroMenuContainer", "MicroButtonAndBagsBar", "MainMenuBarArtFrame", "CharacterMicroButton", "SpellbookMicroButton",
    "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "SocialsMicroButton", "FriendsMicroButton",
    "LFGMicroButton", "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton", "HelpMicroButton", "MainMenuMicroButton",
    "PVPMicroButton", "LFDMicroButton", "WorldMapMicroButton", "MiniMapBattlefieldFrame" }
local menuBtn

function B.MenuOn() local d = B.DB(); return d.menu ~= false end
function B.SetMenu(on)
    B.DB().menu = on and true or false
    B.Print(on and "the game's menu buttons are now one button on the right panel (takes a /reload)" or "the game's menu buttons come back after a /reload")
end

-- talent points not spent yet (the game has more than one way of keeping them)
local function UnspentTalents()
    local n = 0
    local function Try(fn, ...)
        if type(fn) ~= "function" then return end
        local ok, v = pcall(fn, ...)
        if ok and type(v) == "number" and v > n then n = v end
    end
    Try(_G.UnitCharacterPoints, "player")
    Try(_G.GetUnspentTalentPoints)
    if _G.C_SpecializationInfo then Try(C_SpecializationInfo.GetUnspentTalentPoints) end
    if _G.C_ClassTalents then
        Try(C_ClassTalents.GetUnspentTalentPoints)
        if C_ClassTalents.GetActiveConfigID and _G.C_Traits and C_Traits.GetTreeCurrencyInfo and C_Traits.GetConfigInfo then
            pcall(function()
                local cfg = C_ClassTalents.GetActiveConfigID()
                local info = cfg and C_Traits.GetConfigInfo(cfg)
                for _, tree in ipairs(info and info.treeIDs or {}) do
                    for _, cur in ipairs(C_Traits.GetTreeCurrencyInfo(cfg, tree, false) or {}) do
                        if type(cur.quantity) == "number" and cur.quantity > n then n = cur.quantity end
                    end
                end
            end)
        end
    end
    return n
end
B.UnspentTalents = UnspentTalents

-- Legacy points to spend: the number the Legacy window shows as "Available points: N" (read from its own writing)
local function LegacyPoints()
    pcall(function()
        if not _G.LegacySystemFrame and _G.LegacySystemFrame_LoadUI then LegacySystemFrame_LoadUI() end
    end)
    local found
    pcall(function()
        local summary = LegacySystemFrame and LegacySystemFrame.TreePage and LegacySystemFrame.TreePage.LegacyTreePointSummary
        local function Look(f, depth)
            if found or depth > 4 then return end
            for _, r in ipairs({ f:GetRegions() }) do
                if r.GetObjectType and r:GetObjectType() == "FontString" then
                    local n = (r:GetText() or ""):match("[Aa]vailable points:%s*(%d+)")
                    if n then found = tonumber(n); return end
                end
            end
            for _, c in ipairs({ f:GetChildren() }) do Look(c, depth + 1) end
        end
        if summary then Look(summary, 0) end
    end)
    return found or 0
end
B.LegacyPoints = LegacyPoints

-- A window opened from addon code is "tainted": the game then refuses to show health and mana numbers in it. So each of
-- these entries is a secure button that clicks the game's own menu button for us, the same as your finger would.
local panel, rows = nil, {}
local OpenMore

local function MicroList()
    local out, known = {}, {}
    for _, e in ipairs(ENTRIES) do
        local btn = _G[e[2]]
        known[e[2]] = true
        if btn and btn.Click then out[#out + 1] = { e[1], btn, e[2] } end
    end
    -- every other button the game's menu bar has in this version, whatever it is called
    for _, holder in ipairs({ _G.MicroMenu, _G.MicroMenuContainer, _G.MicroButtonAndBagsBar }) do
        if holder and holder.GetChildren then
            pcall(function()
                for _, c in ipairs({ holder:GetChildren() }) do
                    local n = c.GetName and c:GetName()
                    if n and n:find("MicroButton$") and not known[n] and c.Click then
                        known[n] = true
                        local label = c.tooltipText or c.tooltip
                        if type(label) ~= "string" then label = n:gsub("MicroButton$", ""):gsub("(%l)(%u)", "%1 %2") end
                        out[#out + 1] = { (label:gsub("%s*%b()", "")), c, n }
                    end
                end
            end)
        end
    end
    return out
end

local function Row(i)
    if rows[i] then return rows[i] end
    local b = CreateFrame("Button", "BoxerUIGameMenuEntry" .. i, panel, "SecureActionButtonTemplate")
    b:SetSize(170, 20)
    b:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -8 - (i - 1) * 20)
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetPoint("LEFT", 4, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.25)
    b:HookScript("PostClick", function()
        if not (InCombatLockdown and InCombatLockdown()) then panel:Hide() end
    end)
    rows[i] = b
    return b
end

local function Build(gear)
    panel = CreateFrame("Frame", "BoxerUIGameMenu", UIParent, "BackdropTemplate")
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    panel:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.08 * BoxerUITint[3], 0.96)
    panel:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7)
    panel:SetPoint("BOTTOMRIGHT", gear, "TOPRIGHT", 0, 6)
    local more = CreateFrame("Button", nil, panel)
    more:SetSize(170, 20)
    more.text = more:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    more.text:SetPoint("LEFT", 4, 0); more.text:SetText("More...")
    local hl = more:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.25)
    more:SetScript("OnClick", function()
        if not (InCombatLockdown and InCombatLockdown()) then panel:Hide() end
        OpenMore(gear)
    end)
    panel.more = more
    -- it goes when the pointer has been away a moment, and before a fight locks it
    local away = 0
    panel:SetScript("OnUpdate", function(self, dt)
        if self:IsMouseOver() or gear:IsMouseOver() then away = 0 else away = away + dt end
        if away > 1.5 and not (InCombatLockdown and InCombatLockdown()) then self:Hide() end
    end)
    panel:SetScript("OnShow", function() away = 0 end)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:SetScript("OnEvent", function(self) self:Hide() end)
    panel:Hide()
end

local function Open(self)
    if InCombatLockdown and InCombatLockdown() then OpenMore(self); return end
    if not panel then Build(self) end
    if panel:IsShown() then panel:Hide(); return end
    local list = MicroList()
    for i, e in ipairs(list) do
        local b, label = Row(i), e[1]
        if e[3] == "TalentMicroButton" then
            -- unspent points: a different colour and the number
            local pts = UnspentTalents()
            if pts > 0 then label = "|cff59ff72Talents (" .. pts .. ")|r" end
        elseif e[3] == "LegacyMicroButton" then
            local lp = LegacyPoints()
            if lp > 0 then label = "|cff59ff72Legacy (" .. lp .. ")|r" end
        end
        b.text:SetText(label)
        b:SetAttribute("type", "click")
        b:SetAttribute("clickbutton", e[2])
        b:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    panel.more:ClearAllPoints()
    panel.more:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -12 - #list * 20)
    panel:SetSize(186, 40 + #list * 20)
    panel:Show()
end

function OpenMore(self)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        B.Print("the menu needs the game's menu system, which is not here")
        return
    end
    MenuUtil.CreateContextMenu(self, function(_, root)
        root:CreateTitle("Game menu")
        if InCombatLockdown and InCombatLockdown() then
            root:CreateTitle("|cff8a93a5Game windows: use their keys in a fight|r")
        end
        local map = _G.ToggleWorldMap
        if map then root:CreateButton("World map", function() pcall(map) end) end

        -- the rest of what the game's main menu holds, and a few things it keeps elsewhere
        root:CreateDivider()
        local function Item(label, fn) if fn then root:CreateButton(label, function() pcall(fn) end) end end
        Item("Calendar", _G.ToggleCalendar)
        Item("Professions", _G.ToggleProfessionsBook)
        Item("Options", function()
            if _G.Settings and Settings.OpenToCategory then Settings.OpenToCategory() elseif _G.SettingsPanel then ShowUIPanel(SettingsPanel) end
        end)
        Item("AddOns", function() if _G.AddonList then if AddonList:IsShown() then HideUIPanel(AddonList) else ShowUIPanel(AddonList) end end end)
        Item("Edit mode", function() if _G.EditModeManagerFrame and ShowUIPanel then ShowUIPanel(EditModeManagerFrame) end end)
        Item("Macros", function() if _G.ShowMacroFrame then ShowMacroFrame() end end)
        Item("Key bindings", function() if _G.Settings and Settings.OpenToCategory and _G.SETTINGS_BINDINGS then pcall(Settings.OpenToCategory, SETTINGS_BINDINGS) end end)

        -- BoxerUI itself
        root:CreateDivider()
        root:CreateTitle("BoxerUI")
        Item("BoxerUI window", B.Toggle)
        Item("Welcome tour", function() if B.Welcome then B.Welcome() end end)
        Item("What's new", function() if B.WhatsNew then B.WhatsNew() end end)
        if root.CreateCheckbox then
            root:CreateCheckbox("Layout mode (move the frames)", function() return B.DB().layout end, function() B.SetLayout(not B.DB().layout) end)
            root:CreateCheckbox("Fade panels when quiet", function() return B.FadeOn() end, function() B.DB().panelFade = not B.FadeOn() end)
        end
    end)
end

local function BuildMenu()
    if not B.MenuOn() then return end
    -- the buttons stay alive under a hidden frame, so each can still be clicked from the list
    for _, name in ipairs(MICRO_PARTS) do
        if name:find("MicroButton$") then PutAway(_G[name]) end
    end
    PutAway(_G.MicroMenu); PutAway(_G.MicroMenuContainer); PutAway(_G.MicroButtonAndBagsBar)
    menuBtn = CreateFrame("Button", "BoxerUIMenuButton", UIParent)
    menuBtn:SetSize(26, 26)
    menuBtn:SetFrameStrata("MEDIUM")
    menuBtn.back = menuBtn:CreateTexture(nil, "BACKGROUND")
    menuBtn.back:SetAllPoints()
    menuBtn.back:SetColorTexture(0.06 * BoxerUITint[1], 0.09 * BoxerUITint[2], 0.14 * BoxerUITint[3], 0.9)
    menuBtn.edge = menuBtn:CreateTexture(nil, "BORDER")
    menuBtn.edge:SetPoint("TOPLEFT", -1, 1); menuBtn.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    menuBtn.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    menuBtn.back:SetDrawLayer("ARTWORK")
    menuBtn.icon = menuBtn:CreateTexture(nil, "OVERLAY")
    menuBtn.icon:SetPoint("TOPLEFT", 2, -2); menuBtn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    menuBtn.icon:SetTexture("Interface\\Icons\\Trade_Engineering")
    menuBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    menuBtn:RegisterForClicks("AnyUp")
    menuBtn:SetScript("OnClick", Open)
    menuBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Game menu", 1, 1, 1)
        GameTooltip:AddLine("Character, spellbook, talents, quests, guild, friends, group finder, map and the main menu.", 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    menuBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function B.PlaceMenuButton() B.LayoutStrip() end
    B.PlaceMenuButton()
end

--------------------------------------------------------------------------------
-- the game's shape-shift / stance buttons: just left of the first action bar, so they never cover the chat
-- and the chat tabs: always easy to read
--------------------------------------------------------------------------------
function B.PlaceStance()
    if InCombatLockdown and InCombatLockdown() then return end       -- the game's stance bar is a locked frame in a fight
    local ours = _G.BoxerUIBar1
    if ours and ours.IsShown and ours:IsShown() then return end     -- our form button stands in: never move the game's
    local first = _G.StanceButton1
    local bar = _G.StanceBar or _G.StanceBarFrame
    -- the game's own name for it differs from version to version: fall back to the first button, which the rest hang from
    if not (bar and bar.IsShown and bar:IsShown()) and first then bar = first end
    if not (bar and bar.SetPoint and B.PanelRect and B.PanelsOn and B.PanelsOn()) then return end
    local lx, ly, lw, lh = B.PanelRect("left")
    if not lx then return end
    -- the game puts this bar back where its layout says whenever it likes: put it back where we want it, every time
    if hooksecurefunc and not bar.boxerHooked then
        bar.boxerHooked = true
        hooksecurefunc(bar, "SetPoint", function()
            -- straight away, in the same frame, so it never shows in the wrong place even for a moment
            if B.placingStance or (InCombatLockdown and InCombatLockdown()) then return end
            pcall(B.PlaceStance)
        end)
        if bar.ApplySystemAnchor then
            hooksecurefunc(bar, "ApplySystemAnchor", function() if not B.placingStance then pcall(B.PlaceStance) end end)
        end
    end
    B.placingStance = true
    local done = pcall(function()
        -- the ...Base moves: the game's own SetPoint on this bar runs its Edit Mode code, which would then be marked as ours
        local clear, set = bar.ClearAllPointsBase or bar.ClearAllPoints, bar.SetPointBase or bar.SetPoint
        clear(bar)
        set(bar, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", lx + 300, ly + lh + 6)
    end)
    B.placingStance = false
end

--------------------------------------------------------------------------------
-- Our own shape-shift buttons. The game's stance bar is a locked frame: in a fight it jumps back to its own place and
-- cannot be moved. So it is made invisible (and click-proof) and these buttons, made once out of a fight, stand in for it.
--------------------------------------------------------------------------------
local stanceBtns = {}
-- the ways to travel, after the forms in the same fold-out: the the hearthstone, travel items in the bags, mage teleports and portals (mages only)
local HEARTH = 6948
local TRAVEL_ITEMS = { HEARTH, 18984, 18986 }          -- hearthstone, the engineers' transporters
local TRAVEL_SPELLS = {
    3561, 3562, 3565, 3563, 3567, 3566,                -- mage teleports
    10059, 11416, 11419, 11418, 11417, 11420,          -- mage portals
}
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return (C_Spell.GetSpellName(id)) end
    return GetSpellInfo and (GetSpellInfo(id))
end
local function Teleports()
    local out = {}
    local _, class = UnitClass("player")
    if class ~= "MAGE" then return out end             -- travel buttons are a mage thing: everyone else keeps just their forms
    for _, id in ipairs(TRAVEL_ITEMS) do
        local count = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id)) or (_G.GetItemCount and GetItemCount(id)) or 0
        if count > 0 then
            local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (_G.GetItemIcon and GetItemIcon(id)) or 134414
            out[#out + 1] = { item = id, icon = icon, macro = "/use item:" .. id }
        end
    end
    local knows = _G.IsPlayerSpell or _G.IsSpellKnown
    for _, id in ipairs(TRAVEL_SPELLS) do
        local name = knows and knows(id) and SpellName(id)
        if name then
            local icon = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)) or (_G.GetSpellTexture and GetSpellTexture(id))
            out[#out + 1] = { spell = id, icon = icon, macro = "/cast " .. name }
        end
    end
    return out
end
B.Teleports = Teleports
local ROWS = 7          -- the fold-out starts a new column after this many
-- The button shows one form or aura, so the fold-out leaves that one out. The game's own secure code does the swapping, which
-- keeps it right when the form changes in a fight. (Not in a form: the button shows, and takes, the first one.)
local SWAP = [[
    local n, total, rows = self:GetAttribute("forms") or 0, self:GetAttribute("total") or 0, self:GetAttribute("rows")
    if n == 0 then return end
    local shown = tonumber(newstate) or 0
    if shown < 1 or shown > n then shown = 1 end
    local at = 0
    for i = 1, total do
        local b = self:GetFrameRef("b" .. i)
        if i == shown then
            b:Hide()
            self:GetParent():SetAttribute("macrotext", b:GetAttribute("macrotext"))
        else
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 4 + math.floor(at / rows) * 40, 4 + (at % rows) * 40)
            b:Show()
            at = at + 1
        end
    end
]]local function StanceInfo(i)
    local icon, active, castable, spellID
    if _G.GetShapeshiftFormInfo then icon, active, castable, spellID = GetShapeshiftFormInfo(i) end
    return icon, active, castable, spellID
end
-- One button beside the bars shows the form you are in; point at it and the others fold out above it. So the forms take the room
-- of a single button, however many there are.
function B.StanceUpdate()
    local n = (_G.GetNumShapeshiftForms and GetNumShapeshiftForms()) or 0
    local now = (_G.GetShapeshiftForm and GetShapeshiftForm()) or 0
    local main = B.stanceMain
    if main then
        if n == 0 then main.icon:SetTexture(134414) else main.icon:SetTexture((StanceInfo(now > 0 and now or 1))) end
        if now > 0 then main.edge:SetColorTexture(1, 0.82, 0.3, 1) else main.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9) end
    end
    for i, b in ipairs(stanceBtns) do
        if i <= n then
            b.icon:SetTexture((StanceInfo(i)))
            if i == now then b.edge:SetColorTexture(1, 0.82, 0.3, 1) else b.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9) end
        end
    end
end
local function FormButton(name, parent, template)
    local b = CreateFrame("Button", name, parent, template)
    b:SetSize(36, 36)
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "macro")
    return b
end
local function FormTip(self, index)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local port = self.port
    if port then
        if port.item and GameTooltip.SetItemByID then GameTooltip:SetItemByID(port.item)
        elseif port.spell and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(port.spell) end
    elseif index and index > 0 and GameTooltip.SetShapeshift then GameTooltip:SetShapeshift(index) end
    GameTooltip:Show()
end
function B.BuildStance()
    if InCombatLockdown and InCombatLockdown() then B.stanceBuildLater = true; return end
    local n = (_G.GetNumShapeshiftForms and GetNumShapeshiftForms()) or 0
    local bar1 = _G.BoxerUIBar1
    local ports = Teleports()
    -- with no forms the button itself is the hearthstone, so it is not listed a second time in the fold-out
    local onMain = n == 0 and ports[1] ~= nil and ports[1].item == HEARTH
    if onMain then table.remove(ports, 1) end
    if (n == 0 and #ports == 0 and not onMain) or not (bar1 and bar1.IsShown and bar1:IsShown()) then return end
    local total = n + #ports
    if not B.stanceHolder then
        B.stanceHolder = CreateFrame("Frame", "BoxerUIStanceBar", UIParent)
        B.stanceHolder:SetSize(40, 40)
        B.stanceHolder:SetFrameStrata("MEDIUM")
    end
    local h = B.stanceHolder
    if h.dragging then return end
    if not B.stanceMain then
        -- the game's secure code opens and closes the fold-out, so it works in a fight
        local main = FormButton("BoxerUIStanceMain", h, "SecureActionButtonTemplate, SecureHandlerEnterLeaveTemplate")
        local fly = CreateFrame("Frame", "BoxerUIStanceFly", main, "SecureHandlerStateTemplate")
        fly:SetFrameStrata("DIALOG")
        fly:SetPoint("BOTTOMLEFT", main, "TOPLEFT", -4, 0)
        fly:Hide()
        main:SetAttribute("macrotext", "/cancelform")
        if SecureHandlerSetFrameRef then SecureHandlerSetFrameRef(main, "fly", fly) end
        main:SetAttribute("_onenter", [[
            if self:GetAttribute("solo") then return end
            local fly = self:GetFrameRef("fly")
            fly:Show()
            fly:RegisterAutoHide(0.4)
            fly:AddToAutoHide(self)
        ]])
        main:HookScript("OnEnter", function(self)
            local now = (_G.GetShapeshiftForm and GetShapeshiftForm()) or 0
            if now == 0 then now = 1 end
            if ((_G.GetNumShapeshiftForms and GetNumShapeshiftForms()) or 0) == 0 then self.port, now = { item = HEARTH }, 0 else self.port = nil end
            FormTip(self, now)
            GameTooltip:AddLine(B.DB().stanceUnlocked and "Unlocked: drag to move it. Right click to lock it." or "Locked. Right click to unlock and move it.", 1, 0.82, 0.3, true)
            GameTooltip:AddLine("Shift right click puts it back beside the bars.", 0.8, 0.85, 0.9, true)
            GameTooltip:Show()        end)
        main:HookScript("OnLeave", function() GameTooltip:Hide() end)
        B.stanceMain, B.stanceFly = main, fly
        -- only the left button casts, and on release, so starting a drag never takes a form or the hearthstone
        main:SetAttribute("type", nil); main:SetAttribute("type1", "macro"); main:SetAttribute("useOnKeyDown", false)
        main:RegisterForClicks("AnyUp")
        main:RegisterForDrag("LeftButton")
        main:SetScript("OnDragStart", function()
            if not B.DB().stanceUnlocked or (InCombatLockdown and InCombatLockdown()) then return end
            h.dragging = true
            GameTooltip:Hide()
            h:SetMovable(true); h:SetClampedToScreen(true); h:StartMoving()
        end)
        main:SetScript("OnDragStop", function()
            if not h.dragging then return end
            h.dragging = nil
            h:StopMovingOrSizing()
            local point, _, relPoint, x, y = h:GetPoint(1)
            if point then B.DB().stancePos = { point, relPoint or point, x, y } end
            if not (InCombatLockdown and InCombatLockdown()) then B.BuildStance() end
        end)
        main:HookScript("PostClick", function(_, button)
            if button ~= "RightButton" then return end
            local d = B.DB()
            if IsShiftKeyDown and IsShiftKeyDown() then
                if InCombatLockdown and InCombatLockdown() then return end
                d.stancePos, d.stanceUnlocked = nil, nil
                B.BuildStance()
                B.Print("the button is back beside the bars")
            else
                d.stanceUnlocked = not d.stanceUnlocked or nil
                B.Print(d.stanceUnlocked and "button unlocked: drag it where you like" or "button locked in place")
            end
        end)    end
    local main, fly = B.stanceMain, B.stanceFly
    h:ClearAllPoints()
    -- beside bar 1 if one button fits between it and the chat window, else just above the chat. Measured, not assumed.
    local chat = _G.GabbyChat
    local overChat = false
    if chat and chat.IsShown and chat:IsShown() then
        -- frames have their own scale: both edges are turned into screen pixels before they are compared
        local ok, need = pcall(function()
            local barLeft, chatRight = bar1:GetLeft(), chat:GetRight()
            if not (barLeft and chatRight) then return nil end
            local s1, s2 = bar1:GetEffectiveScale(), chat:GetEffectiveScale()
            return (barLeft * s1 - 42 * h:GetEffectiveScale()) < chatRight * s2
        end)
        if ok and need == nil then
            -- the windows have not been laid out yet (just after login): look again in a moment
            if C_Timer and not B.stanceRetry then
                B.stanceRetry = true
                C_Timer.After(1, function() B.stanceRetry = nil; if not (InCombatLockdown and InCombatLockdown()) then pcall(B.BuildStance) end end)
            end
        end
        overChat = (ok and need) and true or false
    end
    local moved = B.DB().stancePos
    if moved then h:SetPoint(moved[1], UIParent, moved[2], moved[3], moved[4])
    elseif overChat then h:SetPoint("BOTTOMLEFT", chat, "TOPLEFT", 4, 34)
    else h:SetPoint("BOTTOMRIGHT", bar1, "BOTTOMLEFT", -6, 0) end    main:ClearAllPoints()
    main:SetPoint(overChat and "LEFT" or "RIGHT", h, overChat and "LEFT" or "RIGHT", 0, 0)
    local listed = n > 0 and total - 1 or total
    fly:SetSize(math.max(1, math.ceil(listed / ROWS)) * 40 + 4, math.max(1, math.min(listed, ROWS)) * 40 + 4)
    for i = 1, math.max(total, #stanceBtns) do
        local b = stanceBtns[i]
        if not b then
            b = FormButton("BoxerUIStance" .. i, fly, "SecureActionButtonTemplate")
            b:SetScript("OnEnter", function(self) FormTip(self, i) end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            -- picked: fold up again (on the release, so the click itself is not cut off)
            if SecureHandlerWrapScript then
                SecureHandlerWrapScript(b, "OnClick", fly, [[ return nil, true ]], [[ if not down then self:GetParent():Hide() end ]])
            end
            stanceBtns[i] = b
        end
        b.port = i > n and ports[i - n] or nil
        if b.port then
            b:SetAttribute("macrotext", b.port.macro)
            b.icon:SetTexture(b.port.icon)
            b.edge:SetColorTexture(0.55, 0.45, 1, 0.9)          -- (violet edge: travel, not a form)
        elseif i <= n then
            local _, _, _, spellID = StanceInfo(i)
            -- cast the form, or leave it when it is the one you are in (the game only updates the form after the cast line, so
            -- the second line never undoes a form just taken)
            local name = spellID and SpellName(spellID)
            if name then b:SetAttribute("macrotext", "/cast [noform:" .. i .. "] " .. name .. "\n/cancelform [form:" .. i .. "]") end
        end
        b:ClearAllPoints()
        local at = i - 1
        b:SetPoint("BOTTOMLEFT", fly, "BOTTOMLEFT", 4 + math.floor(at / ROWS) * 40, 4 + (at % ROWS) * 40)
        b:SetShown(i <= total)
    end
    -- only one thing to pick: the button itself does it, and nothing folds out
    local first = stanceBtns[1] and stanceBtns[1]:GetAttribute("macrotext")
    local solo = listed == 0 and (onMain or first ~= nil)          -- nothing left to fold out
    main:SetAttribute("solo", solo or nil)
    main:SetAttribute("macrotext", (solo and not onMain and first) or (n > 0 and "/cancelform" or ("/use item:" .. HEARTH)))
    if solo then fly:Hide() end
    local _, y = h:GetCenter()
    local high = moved and y and UIParent:GetHeight() and y * h:GetEffectiveScale() > UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2
    fly:ClearAllPoints()
    if high then fly:SetPoint("TOPLEFT", main, "BOTTOMLEFT", -4, 0) else fly:SetPoint("BOTTOMLEFT", main, "TOPLEFT", -4, 0) end
    fly:SetClampedToScreen(true)
    fly:SetAttribute("forms", n); fly:SetAttribute("total", total); fly:SetAttribute("rows", ROWS)
    if SecureHandlerSetFrameRef then
        for i = 1, total do SecureHandlerSetFrameRef(fly, "b" .. i, stanceBtns[i]) end
        fly:SetAttribute("_onstate-form", SWAP)
        if RegisterStateDriver and n > 0 then
            local when = {}
            for i = 1, n do when[i] = "[form:" .. i .. "] " .. i end
            RegisterStateDriver(fly, "form", table.concat(when, "; ") .. "; 0")
        end
        fly:SetAttribute("state-form", tostring((_G.GetShapeshiftForm and GetShapeshiftForm()) or 0))
    end
    -- the game's bar: still there for the game, but nobody sees it or can click it
    local bar = _G.StanceBar or _G.StanceBarFrame
    if bar then
        bar:SetAlpha(0)
        if bar.EnableMouse then pcall(bar.EnableMouse, bar, false) end
        for i = 1, 10 do
            local sb = _G["StanceButton" .. i]
            if sb then sb:SetAlpha(0); pcall(sb.EnableMouse, sb, false) end
        end
        if hooksecurefunc and not bar.boxerFade then
            bar.boxerFade = true
            hooksecurefunc(bar, "SetAlpha", function(self, a) if a ~= 0 then self:SetAlpha(0) end end)
        end
    end
    B.StanceUpdate()
end
do
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "UPDATE_SHAPESHIFT_USABLE", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", function(_, event)
        if event == "UPDATE_SHAPESHIFT_FORMS" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" then
            if not (InCombatLockdown and InCombatLockdown()) then pcall(B.BuildStance) end
        end
        pcall(B.StanceUpdate)
    end)
    -- the chat window is made after the form row is first built (and can be moved or resized later): look again every few seconds,
    -- and only move the row when the answer to "does it fit beside the chat" has changed
    local acc = 0
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 3 then return end
        acc = 0
        if InCombatLockdown and InCombatLockdown() then return end
        if B.stanceHolder and B.stanceHolder:IsShown() then pcall(B.BuildStance) end
    end)
end
-- the game's bag buttons are put away; one backpack icon, to the left of the menu icon, opens and closes all the bags
local bagBtn
local BAG_PARTS = { "BagsBar", "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
                   "KeyRingButton", "BagBarExpandToggle" }
local function FreeSlots()
    local free, total = 0, 0
    local api = C_Container
    for bag = 0, 4 do
        local slots = api and api.GetContainerNumSlots and api.GetContainerNumSlots(bag)
            or (_G.GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
        local f = api and api.GetContainerNumFreeSlots and api.GetContainerNumFreeSlots(bag)
            or (_G.GetContainerNumFreeSlots and GetContainerNumFreeSlots(bag)) or 0
        if type(slots) == "number" and type(f) == "number" then total = total + slots; free = free + f end
    end
    return free, total
end
function B.PlaceBags()
    if InCombatLockdown and InCombatLockdown() then return end
    for _, name in ipairs(BAG_PARTS) do PutAway(_G[name]) end
    B.LayoutStrip()
end
-- The hearthstone, in the strip: click to use it. A green tick when it is ready, the time left when it is not.
function B.BuildHearthButton()
    if _G.BoxerUIHearthButton then return end
    local ID = 6948
    local b = CreateFrame("Button", "BoxerUIHearthButton", UIParent, "SecureActionButtonTemplate")
    b:SetSize(26, 26)
    b:SetFrameStrata("MEDIUM")
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    b.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexture(134414)                     -- the hearthstone
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- the tick: a dark disc behind, the green tick, and a second one added on top so it glows
    b.tickBack = b:CreateTexture(nil, "OVERLAY", nil, 1)
    b.tickBack:SetSize(17, 17); b.tickBack:SetPoint("BOTTOMRIGHT", 5, -5)
    b.tickBack:SetColorTexture(0.02 * BoxerUITint[1], 0.1 * BoxerUITint[2], 0.04 * BoxerUITint[3], 0.9)
    b.tick = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.tick:SetSize(22, 22); b.tick:SetPoint("CENTER", b.tickBack, "CENTER")
    b.tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    b.tick:SetVertexColor(0.45, 1, 0.55)
    b.tickGlow = b:CreateTexture(nil, "OVERLAY", nil, 3)
    b.tickGlow:SetSize(22, 22); b.tickGlow:SetPoint("CENTER", b.tickBack, "CENTER")
    b.tickGlow:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    b.tickGlow:SetBlendMode("ADD"); b.tickGlow:SetVertexColor(0.3, 1, 0.4)
    b.shade = b:CreateTexture(nil, "OVERLAY")
    b.shade:SetAllPoints(); b.shade:SetColorTexture(0, 0, 0, 0.55)
    b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.time:SetPoint("CENTER", 0, 0)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    b:SetAttribute("item", "item:" .. ID)
    local function Left()
        local start, dur
        if C_Container and C_Container.GetItemCooldown then start, dur = C_Container.GetItemCooldown(ID)
        elseif _G.GetItemCooldown then start, dur = GetItemCooldown(ID) end
        if type(start) ~= "number" or type(dur) ~= "number" or dur <= 1.5 or start <= 0 then return 0 end
        return math.max(0, start + dur - GetTime())
    end
    local function Have()
        local n = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(ID)) or (_G.GetItemCount and GetItemCount(ID)) or 0
        return n and n > 0
    end
    local function Fmt(s)
        if s >= 3600 then return string.format("%dh", math.ceil(s / 3600)) end
        if s >= 60 then return string.format("%dm", math.ceil(s / 60)) end
        return string.format("%d", math.ceil(s))
    end
    local function Update()
        local have = Have()
        local left = have and Left() or 0
        b.left, b.have = left, have
        local function Tick(on) b.tick:SetShown(on); b.tickGlow:SetShown(on); b.tickBack:SetShown(on) end
        if not have then Tick(false); b.shade:Show(); b.time:SetText("")
        elseif left > 0 then Tick(false); b.shade:Show(); b.time:SetText(Fmt(left))
        else Tick(true); b.shade:Hide(); b.time:SetText("") end
    end
    b:RegisterEvent("SPELL_UPDATE_COOLDOWN"); b:RegisterEvent("BAG_UPDATE_COOLDOWN"); b:RegisterEvent("BAG_UPDATE_DELAYED")
    b:RegisterEvent("PLAYER_ENTERING_WORLD")
    b:SetScript("OnEvent", Update)
    local acc = 0
    b:SetScript("OnUpdate", function(_, e) acc = acc + e; if acc >= 1 then acc = 0; Update() end end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Hearthstone", 1, 1, 1)
        if not self.have then GameTooltip:AddLine("You do not have one in your bags.", 1, 0.5, 0.5, true)
        elseif (self.left or 0) > 0 then GameTooltip:AddLine("Ready in " .. Fmt(self.left) .. ".", 1, 0.82, 0.3)
        else GameTooltip:AddLine("Ready. Click to go home.", 0.4, 1, 0.5) end
        GameTooltip:AddLine("Drag to move it along the strip.", 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Update()
end
-- strip extras: BoxerUI settings (Tucker), a durability warning and friends online
do
    local WARN = 50      -- under this percent the durability icon's tip says to repair

    local function Hidden(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

    local function Icon(name, tex, title, onClick, lines)
        local b = CreateFrame("Button", name, UIParent)
        b:SetSize(26, 26)
        b:SetFrameStrata("MEDIUM")
        b.edge = b:CreateTexture(nil, "BORDER")
        b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
        b.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        b.back = b:CreateTexture(nil, "BORDER", nil, 1)
        b.back:SetAllPoints(); b.back:SetColorTexture(0.05 * BoxerUITint[1], 0.09 * BoxerUITint[2], 0.14 * BoxerUITint[3], 1)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints(); b.icon:SetTexture(tex)
        b.note = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.note:SetPoint("BOTTOMRIGHT", 1, 0)
        b:RegisterForClicks("AnyUp")
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
            GameTooltip:SetText(title, 1, 1, 1)
            lines(self)
            GameTooltip:AddLine("Drag to move it along the strip.", 0.8, 0.85, 0.9, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end

    -- the most worn piece, in percent (nil when nothing you wear can wear out)
    -- the colour of wear, step by step: { percent, red, green, blue }, blended in between
    local WEAR = {
        { 100, 0.25, 1.00, 0.45 },          -- green
        {  85, 0.55, 1.00, 0.30 },          -- lime
        {  70, 0.85, 1.00, 0.20 },          -- yellow green
        {  55, 1.00, 0.92, 0.15 },          -- yellow
        {  40, 1.00, 0.70, 0.10 },          -- amber
        {  25, 1.00, 0.45, 0.08 },          -- orange
        {  12, 1.00, 0.18, 0.12 },          -- red
        {   0, 0.75, 0.00, 0.30 },          -- crimson
    }
    local function WearColour(pct)
        pct = math.max(0, math.min(100, pct))
        for i = 2, #WEAR do
            local hi, lo = WEAR[i - 1], WEAR[i]
            if pct >= lo[1] then
                local k = (pct - lo[1]) / (hi[1] - lo[1])
                return lo[2] + (hi[2] - lo[2]) * k, lo[3] + (hi[3] - lo[3]) * k, lo[4] + (hi[4] - lo[4]) * k
            end
        end
        return WEAR[#WEAR][2], WEAR[#WEAR][3], WEAR[#WEAR][4]
    end

    local function Lowest()
        local lowest
        for slot = 1, 18 do
            local ok, cur, max = pcall(GetInventoryItemDurability, slot)
            if ok and type(cur) == "number" and type(max) == "number" and not Hidden(cur) and not Hidden(max) and max > 0 then
                local pct = math.floor(cur / max * 100 + 0.5)
                if not lowest or pct < lowest then lowest = pct end
            end
        end
        return lowest
    end

    -- who is on: the game's friends and Battle.net friends
    local function Online()
        local names, n = {}, 0
        local F = _G.C_FriendList
        if F and F.GetNumFriends and F.GetFriendInfoByIndex then
            local ok, total = pcall(F.GetNumFriends)
            for i = 1, (ok and type(total) == "number" and not Hidden(total)) and total or 0 do
                local okI, info = pcall(F.GetFriendInfoByIndex, i)
                if okI and type(info) == "table" and info.connected == true then
                    n = n + 1
                    if type(info.name) == "string" and not Hidden(info.name) then names[#names + 1] = info.name end
                end
            end
        end
        if _G.BNGetNumFriends then
            local ok, _, online = pcall(BNGetNumFriends)
            online = (ok and type(online) == "number" and not Hidden(online)) and online or 0
            n = n + online
            local get = _G.C_BattleNet and C_BattleNet.GetFriendAccountInfo
            -- favourites come first in the game's list, online or not: every friend is asked
            local okT, total = pcall(BNGetNumFriends)
            total = (okT and type(total) == "number" and not Hidden(total)) and total or 0
            for i = 1, get and total or 0 do
                local okI, info = pcall(get, i)
                local game = okI and type(info) == "table" and info.gameAccountInfo
                local name = type(game) == "table" and game.isOnline == true and info.accountName
                if type(name) == "string" and not Hidden(name) then names[#names + 1] = name end
            end
        end
        return n, names
    end

    function B.BuildStripExtras()
        if _G.BoxerUISettingsButton then return end
        Icon("BoxerUISettingsButton", "Interface\\AddOns\\" .. ADDON .. "\\media\\icon", "BoxerUI",
            function(self, button)
                if button == "RightButton" or not B.Menu then if B.Toggle then B.Toggle() end
                else B.Menu(self) end
            end,
            function()
                GameTooltip:AddLine("Click for the menu, right click for the window.", 0.8, 0.85, 0.9, true)
                GameTooltip:AddLine("Click while holding an item to keep it stocked.", 0.8, 0.85, 0.9, true)
            end)

        local d = Icon("BoxerUIDurabilityButton", "Interface\\Icons\\Trade_BlackSmithing", "Gear durability",
            function() if _G.ToggleCharacter then pcall(ToggleCharacter, "PaperDollFrame") end end,
            function()
                local low = Lowest()
                if low then GameTooltip:AddLine(string.format("Your most worn piece is at %d%%.", low), 1, 0.82, 0.3, true) end
                if low and low < WARN then GameTooltip:AddLine("Time to repair.", 1, 0.4, 0.3, true) end
            end)
        local function Wear()
            local low = Lowest()
            d:SetShown(low ~= nil)
            if low then
                local r, g, b = WearColour(low)
                d.note:SetText(low < 100 and (low .. "%") or "")
                d.icon:SetDesaturated(true)          -- (greyed first, so each colour shows as itself)
                d.icon:SetVertexColor(r, g, b)
                d.edge:SetColorTexture(r, g, b, 1)
                d.back:SetColorTexture(r * 0.35, g * 0.28, b * 0.3, 1)
            end
        end

        local f = Icon("BoxerUIFriendsButton", "Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon", "Friends online",
            function() if _G.ToggleFriendsFrame then pcall(ToggleFriendsFrame, 1) end end,
            function()
                local n, names = Online()
                if n == 0 then GameTooltip:AddLine("Nobody is on.", 0.6, 0.6, 0.6) end
                for i = 1, math.min(15, #names) do GameTooltip:AddLine(names[i], 0.5, 0.85, 1) end
                if #names > 15 then GameTooltip:AddLine(string.format("... and %d more", #names - 15), 0.6, 0.6, 0.6) end
            end)
        local function Count()
            local n = Online()
            f.note:SetText(n > 0 and tostring(n) or "")
        end

        d:RegisterEvent("UPDATE_INVENTORY_DURABILITY"); d:RegisterEvent("PLAYER_ENTERING_WORLD")
        d:SetScript("OnEvent", Wear)
        for _, e in ipairs({ "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE",
                             "BN_FRIEND_ACCOUNT_OFFLINE", "PLAYER_ENTERING_WORLD" }) do
            pcall(f.RegisterEvent, f, e)
        end
        f:SetScript("OnEvent", Count)
        Wear(); Count()
    end
end
-- end strip extras

function B.BuildBagButton()
    if bagBtn then return end
    bagBtn = CreateFrame("Button", "BoxerUIBagButton", UIParent)
    bagBtn:SetSize(26, 26)
    bagBtn:SetFrameStrata("MEDIUM")
    bagBtn.edge = bagBtn:CreateTexture(nil, "BORDER")
    bagBtn.edge:SetPoint("TOPLEFT", -1, 1); bagBtn.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    bagBtn.edge:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    bagBtn.icon = bagBtn:CreateTexture(nil, "ARTWORK")
    bagBtn.icon:SetAllPoints()
    bagBtn.icon:SetTexture("Interface\\Buttons\\Button-Backpack-Up")
    bagBtn.free = bagBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bagBtn.free:SetPoint("BOTTOMRIGHT", 0, 1)
    bagBtn:RegisterForClicks("AnyUp")
    bagBtn:SetScript("OnClick", function()
        if _G.ToggleAllBags then pcall(ToggleAllBags) elseif _G.ToggleBackpack then pcall(ToggleBackpack) end
    end)
    local function Count()
        local f, t = FreeSlots()
        bagBtn.free:SetText(t > 0 and tostring(f) or "")
        bagBtn.freeN, bagBtn.total = f, t
    end
    bagBtn:RegisterEvent("BAG_UPDATE_DELAYED"); bagBtn:RegisterEvent("PLAYER_ENTERING_WORLD")
    bagBtn:SetScript("OnEvent", Count)
    bagBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Bags", 1, 1, 1)
        if self.total and self.total > 0 then GameTooltip:AddLine(string.format("%d of %d slots free", self.freeN or 0, self.total), 0.8, 0.85, 0.9) end
        GameTooltip:AddLine("Click to open or close all your bags.", 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    bagBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Count()
end
--------------------------------------------------------------------------------
-- The strip along the top of the right panel holds the icons (Heyo, bags, game menu).
-- Each can be dragged left or right inside it; where you leave it is kept.
--------------------------------------------------------------------------------
local STRIP = {
    { key = "heyo", frame = function() return B.embedded and B.embedded.heyo and _G.BoxerUI_Button end, left = true },
    { key = "settings", frame = function() return _G.BoxerUISettingsButton end },
    { key = "friends", frame = function() return _G.BoxerUIFriendsButton end },
    { key = "durability", frame = function() return _G.BoxerUIDurabilityButton end },
    { key = "hearth", frame = function() return _G.BoxerUIHearthButton end },
    { key = "feed", frame = function() return _G.BoxerUIFeedButton end },
    { key = "bags", frame = function() return _G.BoxerUIBagButton end },
    { key = "menu", frame = function() return _G.BoxerUIMenuButton end },
}
local function StripFrame()
    local rp = _G.BoxerUIRightPanel
    if not rp then return nil end
    local s = rp.boxerStrip
    if not s then
        s = CreateFrame("Frame", "BoxerUIRightStrip", rp)
        s:SetPoint("TOPLEFT", rp, "TOPLEFT", 10, -8)
        s:SetPoint("TOPRIGHT", rp, "TOPRIGHT", -10, -8)
        s:SetHeight(30)
        s.line = s:CreateTexture(nil, "ARTWORK")
        s.line:SetPoint("BOTTOMLEFT", 0, -3); s.line:SetPoint("BOTTOMRIGHT", 0, -3); s.line:SetHeight(1)
        s.line:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.35)
        rp.boxerStrip = s
    end
    return s
end
local function StripWidth(s)
    local w = s:GetWidth()
    if (not w or w < 40) and B.PanelRect then local _, _, pw = B.PanelRect("right"); w = (pw or 0) - 20 end
    return math.max(w or 0, 90)
end
local function StripX(key, f, w)
    local saved = B.DB().stripPos and B.DB().stripPos[key]
    local fw = f:GetWidth() or 26
    if saved then return math.max(0, math.min(saved, w - fw)) end
    if key == "heyo" then return 4 end
    if key == "menu" then return w - 4 - fw end
    local after = { settings = 0, friends = 1, durability = 2 }
    if after[key] then
        local heyo = _G.BoxerUI_Button
        local from = heyo and heyo.stripX and (heyo.stripX + 36) or 4
        return from + after[key] * 34
    end
    if key == "hearth" then return w - 4 - fw - 6 - 26 - 6 - 26 end      -- the hearthstone: just left of the bags
    return w - 4 - fw - 6 - 26          -- bags: just left of the menu icon
end
function B.LayoutStrip()
    local s = StripFrame()
    for _, e in ipairs(STRIP) do
        local f = e.frame()
        -- the hearthstone is a locked (secure) button: in a fight it cannot be moved, so it waits
        local locked = f and f.IsProtected and f:IsProtected() and InCombatLockdown and InCombatLockdown()
        if locked then B.stripLater = true end
        if f and e.key == "heyo" and not locked then
            B.sizingHeyo = true; f:SetSize(28, 28); f:SetScale(1); B.sizingHeyo = false
        end
        if f and f.SetPoint and not locked then
            B.placingStrip = true
            f:ClearAllPoints()
            if s then
                local lx = StripX(e.key, f, StripWidth(s))
                f.stripX = lx
                f:SetPoint("LEFT", s, "LEFT", lx, 0)
            else f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20 - (e.key == "bags" and 36 or 0), 190) end
            B.placingStrip = false
            if s and not f.boxerDrag then
                f.boxerDrag = true
                if f.SetMovable then f:SetMovable(false) end
                f:RegisterForDrag("LeftButton")
                f:SetScript("OnDragStart", function(self)
                    if InCombatLockdown and InCombatLockdown() and self.IsProtected and self:IsProtected() then return end
                    self.dragging = true
                    -- the room this icon has: it cannot go past the icons on either side of it
                    local mine, myw = self.stripX or 0, self:GetWidth() or 26
                    self.lo, self.hi = 0, nil
                    for _, o in ipairs(STRIP) do
                        local of = o.frame()
                        if of and of ~= self and of.stripX then
                            local ow = of:GetWidth() or 26
                            if of.stripX < mine then self.lo = math.max(self.lo, of.stripX + ow + 4)
                            else self.hi = math.min(self.hi or 1e9, of.stripX - myw - 4) end
                        end
                    end
                    self:SetScript("OnUpdate", function(me)
                        local st = StripFrame(); if not st then return end
                        local sc = me:GetEffectiveScale()
                        local cx = select(1, GetCursorPosition()) / sc
                        local w = StripWidth(st)
                        local x = cx - st:GetLeft() * st:GetEffectiveScale() / sc - (me:GetWidth() or 26) / 2
                        x = math.max(me.lo or 0, math.min(x, math.min(me.hi or 1e9, w - (me:GetWidth() or 26))))
                        B.placingStrip = true
                        me:ClearAllPoints(); me:SetPoint("LEFT", st, "LEFT", x, 0)
                        B.placingStrip = false
                        me.dragX = x
                    end)
                end)
                f:SetScript("OnDragStop", function(self)
                    self:SetScript("OnUpdate", nil)
                    self.dragging = false
                    if self.dragX then
                        self.stripX = self.dragX
                        local d = B.DB(); d.stripPos = d.stripPos or {}
                        d.stripPos[e.key] = self.dragX
                    end
                end)
                if e.key == "heyo" and hooksecurefunc then
                    hooksecurefunc(f, "SetPoint", function(me) if not B.placingStrip and not me.dragging then B.LayoutStrip() end end)
                    -- Heyo resizes its button now and then: it stays the size of the other icons
                    hooksecurefunc(f, "SetSize", function(me, w) if w ~= 28 and not B.sizingHeyo then B.sizingHeyo = true; me:SetSize(28, 28); B.sizingHeyo = false end end)
                    hooksecurefunc(f, "SetScale", function(me, s) if s ~= 1 and not B.sizingHeyo then B.sizingHeyo = true; me:SetScale(1); B.sizingHeyo = false end end)
                end
            end
        end
    end
end

do
    local w = CreateFrame("Frame")
    w:RegisterEvent("PLAYER_REGEN_ENABLED")
    w:SetScript("OnEvent", function() if B.stripLater then B.stripLater = false; pcall(B.LayoutStrip) end end)
end

-- Heyo's round button joins the strip (it stays Heyo's own button: click opens the chats, the red number shows)
function B.PlaceHeyo()
    local b = B.embedded and B.embedded.heyo and _G.BoxerUI_Button
    if not (b and b.SetPoint) then return false end
    b:SetSize(28, 28)
    B.LayoutStrip()
    return true
end
-- Deepster's meter: its own window, filling the right panel
function B.PlaceMeter(f, bg)
    if not (f and B.PanelRect) then return end
    local x, y, w, h = B.PanelRect("right")
    if not x then return end
    f:SetFrameStrata("MEDIUM")
    if f.SetMovable then f:SetMovable(false) end
    if f.RegisterForDrag then f:RegisterForDrag() end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x + 14, y + 14)
    f:SetSize(math.max(100, w - 28), math.max(60, h - 28 - 38))   -- 38 = the icon strip along the top
    if bg then bg:SetAlpha(0) end
    B.meterWindow = f
end
local function BrightTabs()
    for i = 1, _G.NUM_CHAT_WINDOWS or 10 do
        local tab, fs = _G["ChatFrame" .. i .. "Tab"], _G["ChatFrame" .. i .. "TabText"]
        if tab and fs and not fs.boxerBright then
            fs.boxerBright = true
            local busy
            if hooksecurefunc then
                hooksecurefunc(fs, "SetTextColor", function(self, r, g, b)
                    if busy then return end
                    if math.max(r or 0, g or 0, b or 0) < 0.9 then
                        busy = true; self:SetTextColor(0.92, 0.96, 0.96, 1); busy = false
                    end
                end)
                if fs.SetAlpha then
                    hooksecurefunc(fs, "SetAlpha", function(self, a)
                        if busy or (a or 1) >= 1 then return end
                        busy = true; self:SetAlpha(1); busy = false
                    end)
                end
            end
            fs:SetTextColor(0.92, 0.96, 0.96, 1)
            if fs.SetAlpha then fs:SetAlpha(1) end
            if hooksecurefunc and tab.SetAlpha then
                hooksecurefunc(tab, "SetAlpha", function(self, a)
                    if busy or (a or 1) >= 0.9 then return end
                    busy = true; self:SetAlpha(0.9); busy = false
                end)
                tab:SetAlpha(0.9)
            end
            local back = tab:CreateTexture(nil, "BACKGROUND", nil, -1)
            back:SetPoint("TOPLEFT", 2, -3); back:SetPoint("BOTTOMRIGHT", -2, 2)
            back:SetColorTexture(0.05 * BoxerUITint[1], 0.09 * BoxerUITint[2], 0.14 * BoxerUITint[3], 0.95)
        end
    end
end
B.BrightTabs = BrightTabs
local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local function Go()
        if InCombatLockdown and InCombatLockdown() then return end
        pcall(function() if B.XPOn() then BuildXP() end end)
        pcall(BuildMenu)
        pcall(B.PlaceStance)
        pcall(B.BuildBagButton)
        pcall(B.BuildHearthButton)
        pcall(B.BuildStripExtras)
        pcall(B.LayoutStrip)
        pcall(B.PlaceBags)
        pcall(B.BrightTabs)
        -- Heyo makes its button a little later than we do: try again
        if C_Timer and C_Timer.After then
            C_Timer.After(2, function() pcall(B.PlaceHeyo) end)
            C_Timer.After(6, function() pcall(B.PlaceHeyo) end)
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(2, Go) else Go() end
end)
