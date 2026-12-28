-- Made from GlassSkin\Skins.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The game's windows in glass. WoW Forever has the newer windows (built from named art), so most of the work is done by
-- G.Window in Deep.lua; this file says which windows, and adds what each one needs on top (gear glows, readable quest text).
-- Old-style windows, if a game has them, get the plain panel instead.
local ADDON, host = ...
if host.B.ModuleSkip('GlassSkin', 'glass') then return end
host.mods = host.mods or {}
host.mods.GlassSkin = host.mods.GlassSkin or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.GlassSkin
local G = ns.G
local Named = G.Named

local function Each(names, fn) for _, n in ipairs(names) do local f = _G[n]; if f then fn(f, n) end end end
local function Hook(name, fn) if hooksecurefunc and _G[name] then pcall(hooksecurefunc, name, fn) end end
local oldStyle = {}          -- windows of the older kind: they need the text pass too
local function OldStyle(f, key, l, t, r, b) G.Strip(f); G.Panel(f, G.Insets(key, l, t, r, b)); oldStyle[#oldStyle + 1] = { f = f, key = key } end

--------------------------------------------------------------------------------
-- Character sheet
--------------------------------------------------------------------------------
local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet",
    "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo" }

local function GearQuality(b)
    local id = b.GetID and b:GetID()
    local q = id and GetInventoryItemID and GetInventoryItemID("player", id) and GetInventoryItemQuality and GetInventoryItemQuality("player", id)
    G.SlotQuality(b, q)
end
local Stage
local function Gear()
    local pd = _G.PaperDollFrame
    local scene = _G.CharacterModelScene or (pd and (pd.CharacterModelScene or pd.ModelScene))
    if Stage then
        local ok, err = pcall(Stage, scene)
        if G.db then G.db.report = G.db.report or {}; G.db.report.stage = (scene and (scene.glassStage and "attached" or "not attached: " .. tostring(err))) or "viewer not found" end
    end
    for _, s in ipairs(SLOTS) do
        local b = _G["Character" .. s .. "Slot"]
        if b then G.Slot(b); GearQuality(b) end
    end
end

-- the 3D model viewer draws solid black wherever its own background is see-through, so it gets a backdrop in the glass colours:
-- a blue-to-dark gradient with a soft glow in the accent colour at the floor
local function Grad(tex, r1, g1, b1, a1, r2, g2, b2, a2)
    tex:SetColorTexture(1, 1, 1, 1)
    if tex.SetGradient and CreateColor and pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(r2, g2, b2, a2), CreateColor(r1, g1, b1, a1)) then return end
    tex:SetColorTexture((r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2, (a1 + a2) / 2)
end
function Stage(scene)
    if not scene or scene.glassStage then return end
    for _, k in ipairs({ "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight", "BackgroundOverlay" }) do
        G.Gone(scene[k])
    end
    local back = G.Own(scene, "BACKGROUND", -8)
    back:SetAllPoints(scene)
    Grad(back, 0.14, 0.20, 0.28, 1, 0.05, 0.075, 0.11, 1)
    local floor = G.Own(scene, "BACKGROUND", -7)
    floor:SetPoint("BOTTOMLEFT", scene, "BOTTOMLEFT", 0, 0); floor:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", 0, 0); floor:SetHeight(150)
    local top = G.Own(scene, "BACKGROUND", -7)
    top:SetPoint("TOPLEFT", scene, "TOPLEFT", 0, 0); top:SetPoint("TOPRIGHT", scene, "TOPRIGHT", 0, 0); top:SetHeight(90)
    Grad(top, 1, 1, 1, 0.07, 1, 1, 1, 0)
    G.Paint(function(r, g, b) Grad(floor, r, g, b, 0, r, g, b, 0.22) end)
    scene.glassStage = back
end

G.Skin("character", function()
    local f = _G.CharacterFrame
    if not f then return false end
    if G.Modern(f) then
        G.Window(f, "character", Gear)
        -- the gear-and-model side and the stats side each sit on a lighter glass card
        local left, right = f.LeftPaneHost or _G.CharacterFrameLeftPaneHost, f.RightPaneHost or _G.CharacterFrameRightPaneHost
        if left then G.Card(left, 8, 6, 4, 8) end
        if right then G.Card(right, 4, 6, 8, 8) end

    else
        OldStyle(f, "character", 11, 12, 32, 76)
        Each({ "PaperDollFrame", "ReputationFrame", "SkillFrame", "HonorFrame", "PetPaperDollFrame" }, function(p) G.Strip(p) end)
        G.Close(_G.CharacterFrameCloseButton)
        for i = 1, 6 do G.Tab(_G["CharacterFrameTab" .. i]) end
        Gear()
    end
    Hook("PaperDollItemSlotButton_Update", function(b) if b and b.glassSlot then GearQuality(b) end end)
    Each({ "CharacterNameText", "CharacterLevelText" }, function(fs) G.Light(fs) end)
end)

--------------------------------------------------------------------------------
-- Bags
--------------------------------------------------------------------------------
local function BagButtons(f)
    local list, name = {}, f.GetName and f:GetName()
    if type(f.Items) == "table" then
        for _, b in pairs(f.Items) do if type(b) == "table" and b.GetObjectType then list[#list + 1] = b end end
        if #list > 0 then return list end
    end
    for j = 1, (MAX_CONTAINER_ITEMS or 36) do
        local b = name and _G[name .. "Item" .. j]
        if b then list[#list + 1] = b end
    end
    return list
end

local function BagQualities(f)
    for _, b in ipairs(BagButtons(f)) do
        G.Slot(b)
        local q
        local bag = b.GetBagID and b:GetBagID() or (b.GetParent and b:GetParent() and b:GetParent().GetID and b:GetParent():GetID())
            or (f.GetID and f:GetID())
        local slot = b.GetID and b:GetID()
        if b:IsShown() and bag and slot then
            if C_Container and C_Container.GetContainerItemInfo then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                q = info and info.quality
            elseif GetContainerItemInfo then
                q = select(4, GetContainerItemInfo(bag, slot))
            end
        end
        G.SlotQuality(b, q)
    end
end

-- old-style bags: the panel follows the item buttons
local function FitBag(f)
    if not (f.glass and f:IsShown() and f.GetLeft and f:GetLeft()) or G.Modern(f) then return end
    local own = G.db and G.db.insets and G.db.insets.bags
    if own then f.glass:Place(own[1], own[2], own[3], own[4]); return end
    local L, R, B
    for _, b in ipairs(BagButtons(f)) do
        if b:IsShown() and b:GetLeft() then
            L = math.min(L or 1e9, b:GetLeft()); R = math.max(R or -1e9, b:GetRight()); B = math.min(B or 1e9, b:GetBottom())
        end
    end
    if not L then return end
    local title = Named(f, "Name")
    local top = title and title:GetTop() and (f:GetTop() - title:GetTop() - 8) or 4
    f.glass:Place(L - f:GetLeft() - 8, math.max(0, top), f:GetRight() - R - 8, B - f:GetBottom() - 8)
end

G.Skin("bags", function()
    local any = false
    local function Dress(f)
        any = true
        if G.Modern(f) then
            G.Window(f, "bags", BagQualities)
        else
            G.Strip(f); G.Panel(f, 0, 0, 0, 0); G.Close(Named(f, "CloseButton"))
            f:HookScript("OnShow", function(self) FitBag(self); BagQualities(self) end)
        end
    end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        local f = _G["ContainerFrame" .. i]
        if f then Dress(f) end
    end
    if _G.ContainerFrameCombinedBags then Dress(_G.ContainerFrameCombinedBags) end
    local function Update(f) if f and f.glass then FitBag(f); BagQualities(f) end end
    Hook("ContainerFrame_Update", Update)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
    ev:SetScript("OnEvent", function()
        for i = 1, (NUM_CONTAINER_FRAMES or 13) do
            local f = _G["ContainerFrame" .. i]
            if f and f.glass and f:IsShown() then BagQualities(f) end
        end
        local c = _G.ContainerFrameCombinedBags
        if c and c.glass and c:IsShown() then BagQualities(c) end
    end)
    return any
end)

--------------------------------------------------------------------------------
-- Tooltips: glass, with the edge in the item's quality colour
--------------------------------------------------------------------------------
local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip" }

local function HideTipArt(tip)
    if tip.NineSlice then tip.NineSlice:SetAlpha(0) end
    if tip.SetBackdrop and tip.GetBackdrop and tip:GetBackdrop() then pcall(tip.SetBackdrop, tip, nil) end
end

local function TipEdge(tip, q)
    if not tip.glass then return end
    local c = q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then
        tip.glass:SetEdge(c.r, c.g, c.b, 0.9)
    else
        for _, x in ipairs(tip.glass.edge.top) do x:SetVertexColor(1, 1, 1, 0.45) end
        for _, x in ipairs(tip.glass.edge.mid) do x:SetVertexColor(1, 1, 1, 0.20) end
        local r, g, b = G.Accent()
        for _, x in ipairs(tip.glass.edge.bottom) do x:SetVertexColor(r, g, b, 0.50) end
    end
end

local function TipItem(tip)
    if not (tip and tip.glass and tip.GetItem) then return end
    local _, link = tip:GetItem()
    local q = link and GetItemInfo and select(3, GetItemInfo(link))
    TipEdge(tip, q)
end

G.Skin("tooltips", function()
    for _, n in ipairs(TIPS) do
        local tip = _G[n]
        if tip then
            HideTipArt(tip)
            G.Panel(tip, 0, 0, 0, 0, { 0.045, 0.058, 0.090, 0.94 })
            tip:HookScript("OnShow", HideTipArt)
            pcall(tip.HookScript, tip, "OnTooltipCleared", function(self) TipEdge(self, nil) end)
            if not (TooltipDataProcessor and Enum and Enum.TooltipDataType) then
                pcall(tip.HookScript, tip, "OnTooltipSetItem", TipItem)
            end
        end
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tip) pcall(TipItem, tip) end)
    end
    Hook("GameTooltip_SetBackdropStyle", function(tip) if tip and tip.glass then HideTipArt(tip) end end)
    local bar = _G.GameTooltipStatusBar
    if bar and bar.SetStatusBarTexture then bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); bar:SetHeight(4) end
end)

--------------------------------------------------------------------------------
-- Quest log (in the newer game it is the panel beside the world map): its text was written for parchment, so it is lightened
--------------------------------------------------------------------------------
local QUEST_TEXT = { "QuestLogQuestTitle", "QuestLogObjectivesText", "QuestLogTimerText", "QuestLogRequiredMoneyText",
    "QuestLogDescriptionTitle", "QuestLogQuestDescription", "QuestLogRewardTitleText", "QuestLogItemChooseText",
    "QuestLogItemReceiveText", "QuestLogSpellLearnText",
    "QuestInfoTitleHeader", "QuestInfoObjectivesText", "QuestInfoDescriptionHeader", "QuestInfoDescriptionText",
    "QuestInfoRewardsFrameHeader", "QuestInfoObjectivesHeader", "QuestInfoTimerText", "QuestInfoRequiredMoneyText",
    "QuestInfoGroupSize", "QuestInfoAnchor", "QuestInfoSpellObjectiveLearnLabel", "QuestInfoXPFrameReceiveText" }
local QUEST_HEADERS = { QuestLogQuestTitle = true, QuestLogDescriptionTitle = true, QuestLogRewardTitleText = true,
    QuestInfoTitleHeader = true, QuestInfoDescriptionHeader = true, QuestInfoRewardsFrameHeader = true, QuestInfoObjectivesHeader = true }

local function QuestText()
    for _, n in ipairs(QUEST_TEXT) do
        local fs = _G[n]
        if fs and fs.SetTextColor then
            if QUEST_HEADERS[n] then fs:SetTextColor(G.Accent()) else G.Light(fs, true) end
        end
    end
    for i = 1, 12 do
        Each({ "QuestLogObjective" .. i, "QuestInfoObjective" .. i }, function(o) G.Light(o, true) end)
    end
    local rf = _G.QuestInfoRewardsFrame
    if rf then
        for _, k in ipairs({ "Header", "ItemChooseText", "ItemReceiveText", "PlayerTitleText", "XPFrame", "SpellLearnText" }) do
            local fs = rf[k]
            if fs and fs.SetTextColor then if k == "Header" then fs:SetTextColor(G.Accent()) else G.Light(fs, true) end end
        end
    end
end

-- the quest and chat-with-NPC windows: they show the same lines of text as the quest log, which are lightened below, so their
-- parchment has to go too or the words cannot be read
local function Unpaper(f, depth)
    if not f or depth > 8 then return end
    for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
        if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" and r.GetSize then
            local ok, w, h = pcall(r.GetSize, r)
            if ok and (w or 0) >= 150 and (h or 0) >= 150 then G.Gone(r) end
        end
    end
    for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do Unpaper(ch, depth + 1) end
end
local function NpcWindow(f) Unpaper(f, 0); QuestText(); if G.PillButtons then G.PillButtons(f) end end

G.Skin("quests", function()
    for _, name in ipairs({ "QuestFrame", "GossipFrame" }) do
        local f = _G[name]
        if f then
            G.Window(f, "quests", NpcWindow)
            local dumped
            f:HookScript("OnShow", function()
                if not dumped and C_Timer and C_Timer.After then dumped = true; C_Timer.After(1, function() pcall(G.Dump, name, f) end) end
            end)
        end
    end
    local qm, ql = _G.QuestMapFrame, _G.QuestLogFrame
    if not (qm or ql) then return false end
    if qm then G.Window(qm, "quests", QuestText) end
    if ql then
        if G.Modern(ql) then G.Window(ql, "quests", QuestText) else OldStyle(ql, "quests", 11, 12, 32, 45); ql:HookScript("OnShow", QuestText) end
    end
    Hook("QuestLog_UpdateQuestDetails", QuestText)
    Hook("QuestInfo_Display", QuestText)
    Hook("QuestMapFrame_ShowQuestDetails", QuestText)
    G.Paint(function() pcall(QuestText) end)
end)

-- the world map around it: the border and background become glass too (the map picture and its pins are never touched)
-- the path bar along the top of the map (World > Eastern Kingdoms > Stormwind City): its art is hidden, small arrows stay,
-- each step becomes a glass pill and the last one (where you are) takes the accent colour
local function NavArt(f, depth)
    if not f or depth > 4 then return end
    for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
        if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" then
            local ok, w, h = pcall(r.GetSize, r)
            if ok and ((w or 0) > 22 or (h or 0) > 22) then r:SetAlpha(0) end
        end
    end
    for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do NavArt(ch, depth + 1) end
end
local function NavPill(b, last)
    if not b then return end
    if not b.glassNav then
        local fill = G.Slice(b, G.MEDIA .. "panel", "BACKGROUND", -7, 10, 0.5)
        local edge = G.Slice(b, G.MEDIA .. "edge", "BACKGROUND", -6, 10, 0.5)
        fill:Place(2, 3, 2, 3); edge:Place(2, 3, 2, 3)
        b.glassNav = { fill = fill, edge = edge }
    end
    local r, g, bl = G.Accent()
    if last then b.glassNav.fill:SetColor(r, g, bl, 0.22); b.glassNav.edge:SetColor(r, g, bl, 0.8)
    else b.glassNav.fill:SetColor(1, 1, 1, 0.06); b.glassNav.edge:SetColor(1, 1, 1, 0.22) end
    local fs = b.GetFontString and b:GetFontString() or b.text or b.Text
    if fs and fs.SetTextColor then if last then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.80, 0.86, 0.92) end end
end
local function NavBar(nb)
    if not nb then return end
    NavArt(nb, 0)
    local list = {}
    if nb.homeButton then list[#list + 1] = nb.homeButton end
    for _, b in ipairs(nb.navList or {}) do if b ~= nb.homeButton then list[#list + 1] = b end end
    for i, b in ipairs(list) do NavPill(b, i == #list) end
end

G.Skin("map", function()
    local wm = _G.WorldMapFrame
    if not wm then return false end
    if wm.ScrollContainer then wm.ScrollContainer.glassSkip = true end
    G.Gone(_G.WorldMapFrameBg)
    local bf = wm.BorderFrame
    local function Extra()
        NavBar(wm.NavBar)
        if bf then G.Close(bf.CloseButton) end
        G.Close(_G.WorldMapFrameCloseButton)
        G.CloseAll(wm)
    end
    G.Window(wm, "map", Extra)
    if wm.NavBar then wm.NavBar.glassSkip = true end
    Hook("NavBar_AddButton", function(nb) if nb == wm.NavBar then pcall(NavBar, nb) end end)
    Hook("NavBar_Reset", function(nb) if nb == wm.NavBar then pcall(NavBar, nb) end end)
    if G.Dump then pcall(G.Dump, "WorldMapNavBar", wm.NavBar); pcall(G.Dump, "WorldMapBorder", bf) end
end)

--------------------------------------------------------------------------------
-- Spellbook and talents (one window in the newer game, loaded the first time it is opened)
--------------------------------------------------------------------------------
G.Skin("spells", function()
    local ps, sb = _G.PlayerSpellsFrame, _G.SpellBookFrame
    if not (ps or sb) then return false end
    if ps then G.Window(ps, "spells") end
    if sb then
        if G.Modern(sb) then G.Window(sb, "spells")
        else
            OldStyle(sb, "spells", 11, 12, 32, 76)
            G.Close(_G.SpellBookCloseButton or _G.SpellBookFrameCloseButton)
            for i = 1, 5 do G.Tab(_G["SpellBookFrameTabButton" .. i]) end
        end
    end
end)

--------------------------------------------------------------------------------
-- Other addons' windows that are built like the game's (their own switch, so they can be left alone)
--------------------------------------------------------------------------------
-- Windows that are only made when first opened, so they are looked for as we go: Spoken Places' Place Story panel beside
-- the map, Dominos' Action Book beside the spellbook, and the profession windows (old and new styles).
local LATER = {
    addons = { "SpokenPlacesPanel", "DominosActionBook" },
    crafting = { "ProfessionsFrame", "ProfessionsBookFrame", "TradeSkillFrame", "CraftFrame" },
}
local function Dress(f, key, name)
    if key == "crafting" and name ~= "ProfessionsFrame" and name ~= "ProfessionsBookFrame" and not G.Modern(f) then
        OldStyle(f, key, 11, 12, 32, 76)
        G.Close(_G[name .. "CloseButton"])
        f.glassWindow = f.glassWindow or key
    else
        G.Window(f, key)
    end
    if f.rim then f.rim:SetAlpha(0) end
    if C_Timer and C_Timer.After then C_Timer.After(1, function() pcall(G.Dump, name, f) end) end
end
-- Leatrix Plus gives its windows made-up names, but puts every one in the game's close-with-Escape list. Each has a dark
-- sheet (.t) and either the title or the help and back buttons. Only textures are touched.
local leatrixDone = {}
local function Leatrix()
    if not _G.LeaPlusDB then return end
    for _, name in ipairs(_G.UISpecialFrames or {}) do
        local f = not leatrixDone[name] and _G[name]
        if type(f) == "table" and type(f.t) == "table" and f.GetRegions then
            local title = type(f.mt) == "table" and f.mt.GetText and f.mt:GetText()
            if title == "Leatrix Plus" or (f.c and f.h and f.b) then
                leatrixDone[name] = true
                for _, r in ipairs({ f:GetRegions() }) do
                    if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" then G.Quiet(r) end
                end
                G.Panel(f, 0, 0, 0, 0)
                if f.c then G.Close(f.c) end
            end
        end
    end
end

-- Polestar lets other addons bring a skin, so ours goes in through its own door: nothing of its is poked. It is picked
-- once; whatever the player chooses afterwards stays.
local starDone
local function Star()
    if starDone then return end
    local ns_ = _G.Polestar
    local Theme = ns_ and ns_.Theme
    if not (Theme and Theme.RegisterScheme and Theme.RegisterSkin) then return end
    if not (IsLoggedIn and IsLoggedIn()) then return end
    starDone = true
    local who = "GlassSkin"
    local ok, why = Theme.RegisterScheme("boxerglass", { api = 2, name = "Boxer Glass", addon = who, author = "everyday3d",
        tokens = { bg = "#0a0d17", panel = "#111627", panelAlt = "#1a2136", sidebar = "#0a0d17", footer = "#0a0d17", sky = "#141b2e",
            text = "#eef2f8", textDim = "#c8d0de", textMuted = "#99a3b5" }, accent = "#4fd1c4" })
    if ok then
        local function Edge(frame, base, kit)
            base(frame)
            local r, g, b = G.Accent()
            kit.border(frame, r, g, b, 0.75)
        end
        ok, why = Theme.RegisterSkin("boxerglass", { api = 2, name = "Boxer Glass", addon = who, author = "everyday3d",
            desc = "Dark glass with a teal edge, to match the rest of the screen.", base = "polestar", scheme = "boxerglass",
            paint = { window = Edge, guide = Edge, toast = Edge, panel = Edge } })
    end
    if not ok then G.problems.addons = "Polestar: " .. tostring(why); return end
    if G.db and not G.db.polestarSkinned and ns_.Set then
        G.db.polestarSkinned = true
        ns_.Set("ui.skin", "boxerglass")
    end
end

for key, names in pairs(LATER) do
    G.Skin(key, function()
        local tick = CreateFrame("Frame")
        local acc, done = 0, {}
        local function Check()
            if key == "addons" then pcall(Leatrix); pcall(Star) end
            for _, name in ipairs(names) do
                local f = _G[name]
                -- dressed as soon as it exists, so it never opens in its old clothes. An old-style window is the one
                -- exception: it is dressed once it is on screen, so its art is there to take off
                local old = key == "crafting" and name ~= "ProfessionsFrame" and name ~= "ProfessionsBookFrame" and f and not G.Modern(f)
                if f and not done[name] and (not old or not f.IsShown or f:IsShown()) then
                    done[name] = true
                    local ok, err = pcall(Dress, f, key, name)
                    if not ok then G.problems[key] = tostring(err) end
                end
            end
        end
        -- a window the game loads on the spot is dressed before it is shown
        pcall(tick.RegisterEvent, tick, "ADDON_LOADED")
        tick:SetScript("OnEvent", function() if G.On(key) then Check() end end)
        tick:SetScript("OnUpdate", function(_, dt)
            acc = acc + dt
            if acc < 0.3 or not G.On(key) then return end
            acc = 0
            Check()
        end)
        if G.On(key) then Check() end
    end)
end

--------------------------------------------------------------------------------
-- The chat windows: a see-through glass panel behind the words, the game's dark box, tab art and typing-box border gone.
-- The message text is never touched.
--------------------------------------------------------------------------------
G.Skin("chat", function()
    local ART = { "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture",
        "RightTexture", "BottomTexture", "TopTexture", "ButtonFrameBackground", "ButtonFrameTopLeftTexture",
        "ButtonFrameBottomLeftTexture", "ButtonFrameTopRightTexture", "ButtonFrameBottomRightTexture", "ButtonFrameLeftTexture",
        "ButtonFrameRightTexture", "ButtonFrameBottomTexture", "ButtonFrameTopTexture" }
    local done = {}
    local function Chat(i)
        local name = "ChatFrame" .. i
        local f = _G[name]
        if not f or done[i] then return end
        done[i] = true
        for _, k in ipairs(_G.CHAT_FRAME_TEXTURES or ART) do G.Gone(_G[name .. k]) end
        local l, t, r, b = G.Insets("chat", -6, -6, -8, -8)
        G.Panel(f, l, t, r, b, { 0.060, 0.090, 0.140, 0.72 })
        local tab = _G[name .. "Tab"]
        if tab and tab.GetRegions then
            for _, region in ipairs({ tab:GetRegions() }) do
                if region ~= tab.glow and region.GetObjectType and region:GetObjectType() == "Texture" then G.Gone(region) end
            end
            local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\glass\\"
            local fill = G.Slice(tab, MEDIA .. "panel", "BACKGROUND", -8, 8)
            fill:SetColor(0.060 * BoxerUITint[1], 0.090 * BoxerUITint[2], 0.140 * BoxerUITint[3], 0.85); fill:Place(2, 9, 2, 3)
            local edge = G.Slice(tab, MEDIA .. "edge", "BACKGROUND", -7, 8)
            edge:SetColor(1, 1, 1, 0.35); edge:Place(2, 9, 2, 3)
            -- the game fades idle tabs to almost nothing, too faint to read without their art: keep them at least this bright
            if hooksecurefunc and tab.SetAlpha then
                local busy
                hooksecurefunc(tab, "SetAlpha", function(self, a)
                    if busy or (a or 1) >= 0.85 then return end
                    busy = true; self:SetAlpha(0.85); busy = false
                end)
                tab:SetAlpha(0.85)
            end
        end
        local box = _G[name .. "EditBox"]
        if box then
            for _, k in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
                G.Gone(_G[name .. "EditBox" .. k])
            end
            for _, k in ipairs({ "focusLeft", "focusMid", "focusRight" }) do G.Gone(box[k]) end
            G.Panel(box, 2, 4, 2, 4)
        end
    end
    local function Side(name)
        local b = _G[name]
        if not b or b.glassPill then return end
        b.glassPill = true
        local edge = G.Slice(b, "Interface\\AddOns\\BoxerUI\\media\\glass\\edge", "OVERLAY", 6, 8)
        edge:SetColor(1, 1, 1, 0.45); edge:Place(2, 2, 2, 2)
    end
    -- with Gabby carrying the chat, the typing box sits in Gabby's own field and does not fade with anything: our panel on it
    -- would be left on the screen by itself, so it goes
    local function Bare()
        local box = _G.GabbyChat and _G.ChatFrame1EditBox
        local p = box and box.glass
        if not p then return end
        for _, part in pairs(p) do
            if type(part) == "table" then
                if part.parts then part:SetShown(false) elseif part.Hide then part:Hide() end
            end
        end
    end
    local function All()
        pcall(Bare)
        for i = 1, _G.NUM_CHAT_WINDOWS or 10 do pcall(Chat, i) end
        for _, name in ipairs({ "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton" }) do pcall(Side, name) end
    end
    All()
    -- whisper windows are made as they are needed
    local tick = CreateFrame("Frame")
    local acc = 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 2 then return end
        acc = 0
        All()
    end)
    return _G.ChatFrame1 ~= nil
end)

--------------------------------------------------------------------------------
-- Dominos' action buttons: the game's metal slot art off, a dark glass tile behind each icon and a thin glass edge over it.
--------------------------------------------------------------------------------
G.Skin("dominos", function()
    local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\glass\\"
    local SETS = { { "DominosActionButton", 168 }, { "ActionButton", 12 }, { "MultiBarRightButton", 12 }, { "MultiBarLeftButton", 12 },
        { "MultiBarBottomRightButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "MultiBar5Button", 12 }, { "MultiBar6Button", 12 },
        { "MultiBar7Button", 12 }, { "DominosStanceButton", 10 }, { "PetActionButton", 10 } }
    local function Dress(b, name)
        if b.glassSlot then return end
        local nt = b.NormalTexture or (b.GetNormalTexture and b:GetNormalTexture()) or _G[name .. "NormalTexture"]
        G.Quiet(nt)
        G.Gone(b.SlotArt); G.Gone(b.SlotBackground); G.Gone(_G[name .. "FloatingBG"])
        local icon = b.icon or b.Icon or _G[name .. "Icon"]
        if icon and icon.SetTexCoord then icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        local fill = G.Slice(b, MEDIA .. "panel", "BACKGROUND", -8, 8)
        fill:SetColor(0.060 * BoxerUITint[1], 0.090 * BoxerUITint[2], 0.140 * BoxerUITint[3], 0.80); fill:Place(0, 0, 0, 0)
        local edge = G.Slice(b, MEDIA .. "edge", "ARTWORK", 2, 8)
        edge:SetColor(1, 1, 1, 0.45); edge:Place(0, 0, 0, 0)
        b.glassSlot = { fill = fill, edge = edge }
    end
    local MENU = { "Character", "PlayerSpells", "Spellbook", "Talent", "Profession", "QuestLog", "Guild", "Socials", "LFG", "LFD",
        "PVP", "WorldMap", "Collections", "Achievement", "EJ", "Legacy", "Housing", "Scribe", "Store", "Help", "MainMenu" }
    local function Menu(name)
        local b = _G[name .. "MicroButton"]
        if not b or b.glassSlot or not _G["Dominos" .. name .. "MicroButtonContainer"] then return end
        G.Gone(b.Background); G.Gone(b.PushedBackground)
        local fill = G.Slice(b, MEDIA .. "panel", "BACKGROUND", -8, 8)
        fill:SetColor(0.060 * BoxerUITint[1], 0.090 * BoxerUITint[2], 0.140 * BoxerUITint[3], 0.85); fill:Place(1, 1, 1, 1)
        local edge = G.Slice(b, MEDIA .. "edge", "OVERLAY", 6, 8)
        edge:SetColor(1, 1, 1, 0.45); edge:Place(1, 1, 1, 1)
        b.glassSlot = { fill = fill, edge = edge }
    end
    -- the XP and reputation strip: glass behind it, a glass edge over it, its own black backing and dividers' backing gone
    local function Strip(f)
        if not f then return end
        G.Quiet(f.bg)
        for _, seg in ipairs(f.segments or {}) do if seg.bg and seg.bg.SetAlpha then seg.bg:SetAlpha(0.15) end end
        if f.glassSlot then return end
        local fill = G.Slice(f, MEDIA .. "panel", "BACKGROUND", -8, 6)
        fill:SetColor(0.060 * BoxerUITint[1], 0.090 * BoxerUITint[2], 0.140 * BoxerUITint[3], 0.85); fill:Place(-2, -2, -2, -2)
        local edge = G.Slice(f.overlay or f, MEDIA .. "edge", "ARTWORK", 2, 6)
        edge:SetColor(1, 1, 1, 0.45); edge:Place(-2, -2, -2, -2)
        f.glassSlot = { fill = fill, edge = edge }
    end
    local function All()
        if not _G.Dominos then return end
        for _, name in ipairs(MENU) do
            local ok, err = pcall(Menu, name)
            if not ok then G.problems.dominos = tostring(err) end
        end
        for _, id in ipairs({ "exp", "artifact" }) do
            local ok, err = pcall(Strip, _G["DominosFrame" .. id])
            if not ok then G.problems.dominos = tostring(err) end
        end
        for _, set in ipairs(SETS) do
            for i = 1, set[2] do
                local name = set[1] .. i
                local b = _G[name]
                if b then
                    local ok, err = pcall(Dress, b, name)
                    if not ok then G.problems.dominos = tostring(err) end
                end
            end
        end
    end
    All()
    -- bars are made at login and as they are turned on
    local tick = CreateFrame("Frame")
    local acc = 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 2 then return end
        acc = 0
        if G.On("dominos") then All() end
    end)
end)

--------------------------------------------------------------------------------
-- The rest of the game's windows: at NPCs, with other players, and the menus. Looked for as they are first shown.
-- Left alone on purpose: the tabard designer (its picture is the window). The flight map has a skin of its own, below.
--------------------------------------------------------------------------------
do
    local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\glass\\"
    local REST = {
        npc = { "MerchantFrame", "ClassTrainerFrame", "BankFrame", "MailFrame", "OpenMailFrame", "AuctionHouseFrame", "AuctionFrame",
            "PetStableFrame", "StableFrame", "ItemTextFrame", "PetitionFrame", "GuildRegistrarFrame" },
        social = { "SocialUIFrame", "FriendsFrame", "CommunitiesFrame", "GuildFrame", "PVEFrame", "LFGParentFrame", "TradeFrame", "InspectFrame", "RaidInfoFrame", "LegacySystemFrame" },
        menus = { "GameMenuFrame", "SettingsPanel", "MacroFrame", "LootFrame", "AddonList", "HelpFrame",
            "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" },
    }
    -- the game's push buttons (red, in three pieces or one picture) as glass pills; rows and item buttons are left as they are
    local function Red(b)
        -- (tabs are built of three pieces too: they have their own look)
        local name = b.GetName and b:GetName()
        if b.glassDone or b.glassFill or (name and name:find("Tab%d*$")) then return false end
        -- the middle piece is called Middle on most buttons and Center on the game menu's
        if b.Left and b.Right and (b.Middle or b.Center) then return true end
        local nt = b.GetNormalTexture and b:GetNormalTexture()
        local atlas = nt and nt.GetAtlas and nt:GetAtlas()
        return type(atlas) == "string" and atlas:lower():find("redbutton") ~= nil and not atlas:lower():find("exit")
    end
    local function Pill(b)
        for _, k in ipairs({ "Left", "Middle", "Right", "Center" }) do G.Quiet(b[k]) end
        for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
            if b[get] then G.Quiet(b[get](b)) end
        end
        if b.glassPill then return end
        local fill = G.Slice(b, MEDIA .. "panel", "BACKGROUND", -7, 8)
        fill:SetColor(1, 1, 1, 0.09); fill:Place(1, 1, 1, 1)
        local edge = G.Slice(b, MEDIA .. "edge", "BACKGROUND", -6, 8)
        edge:SetColor(1, 1, 1, 0.40); edge:Place(1, 1, 1, 1)
        b.glassPill = true
    end
    local function Buttons(f, depth)
        if depth > 6 then return end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
            if ch.GetObjectType and ch:GetObjectType() == "Button" and Red(ch) then Pill(ch) else Buttons(ch, depth + 1) end
        end
    end
    -- big pictures behind the words (parchment, stone) go; menus and popups have none worth the risk
    -- minW: how wide a picture has to be to go (a letter's parchment is cut into strips, and a thin one is left over at the side)
    local function Paper(f, depth, minW)
        if depth > 8 or f.glassSkip then return end      -- our own panels beside a window keep their sheet
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" and r.GetSize then
                local ok, w, h = pcall(r.GetSize, r)
                if ok and (w or 0) >= (minW or 150) and (h or 0) >= 150 then G.Gone(r) end
            end
        end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do Paper(ch, depth + 1, minW) end
    end
    G.PillButtons = function(f) Buttons(f, 0) end
    G.Pill = Pill
    -- the mail list's empty rows keep their brown squares unless those are taken off
    local function MailRows()
        for i = 1, 7 do
            local row = _G["MailItem" .. i]
            if row and row.GetRegions then
                for _, r in ipairs({ row:GetRegions() }) do if r.GetObjectType and r:GetObjectType() == "Texture" and not r.glassOwn then G.Quiet(r) end end
            end
            G.Quiet(_G["MailItem" .. i .. "ButtonSlot"])
        end
    end
    local function Extra(key, name)
        return function(f)
            if key == "npc" then Paper(f, 0, (name == "OpenMailFrame" or name == "ItemTextFrame") and 40 or nil) end
            -- the Legacy window: its brown leather ground goes, so the glass shows; the cards and the crown stay
            if name == "LegacySystemFrame" then
                G.Quiet(f.Bg)
                Paper(f, 0, 500)
            end
            if f.Header and f.Header.GetRegions then
                for _, r in ipairs({ f.Header:GetRegions() }) do if r.GetObjectType and r:GetObjectType() == "Texture" then G.Quiet(r) end end
            end
            Buttons(f, 0)
            if name == "MailFrame" then
                MailRows()
                -- the letter's parchment comes in two slices, and the right one is too thin for Paper to take
                for _, n in ipairs({ "SendStationeryBackgroundLeft", "SendStationeryBackgroundRight" }) do if _G[n] then G.Gone(_G[n]) end end
            end
            if name == "OpenMailFrame" then
                for _, n in ipairs({ "OpenStationeryBackgroundLeft", "OpenStationeryBackgroundRight" }) do if _G[n] then G.Gone(_G[n]) end end
            end
            -- what you type in a letter is written for parchment too
            local body = name == "MailFrame" and (_G.SendMailBodyEditBox or (_G.MailEditBox and _G.MailEditBox.ScrollBox and _G.MailEditBox.ScrollBox.EditBox))
            if body and body.SetTextColor then body:SetTextColor(0.93, 0.95, 0.98) end
        end
    end
    for key, names in pairs(REST) do
        G.Skin(key, function()
            local done = {}
            local tick = CreateFrame("Frame")
            local acc = 1
            local function Check()
                for _, name in ipairs(names) do
                    local f = _G[name]
                    -- dressed as soon as it exists, so it never opens in its old clothes
                    if f and not done[name] then
                        done[name] = true
                        local popup = name:find("^StaticPopup")
                        if popup or name == "GameMenuFrame" or name == "LootFrame" then f.glassNoTitle = true end
                        local ok, err = pcall(function()
                            -- a popup's warning icon is its own picture: keep it
                            local icon = popup and (f.AlertIcon or _G[name .. "AlertIcon"])
                            G.Window(f, key, Extra(key, name))
                            -- its buttons are made afresh as it opens: dress them as they are made
                            if name == "GameMenuFrame" and f.InitButtons and hooksecurefunc then
                                hooksecurefunc(f, "InitButtons", function(self) pcall(self.glassDress) end)
                            end
                            if icon and icon.SetAlpha then icon:SetAlpha(1) end
                            if not popup and C_Timer and C_Timer.After then C_Timer.After(1, function() pcall(G.Dump, name, f) end) end
                        end)
                        if not ok then G.problems[key] = tostring(err) end
                    end
                end
            end
            -- a window the game loads on the spot is dressed before it is shown
            pcall(tick.RegisterEvent, tick, "ADDON_LOADED")
            tick:SetScript("OnEvent", function() if G.On(key) then Check() end end)
            tick:SetScript("OnUpdate", function(_, dt)
                acc = acc + dt
                if acc < 0.2 or not G.On(key) then return end
                acc = 0
                Check()
            end)
            if G.On(key) then Check() end
        end)
    end
end

--------------------------------------------------------------------------------
-- The flight map: only its frame, title bar and close button. The map and its flight points are the window, so nothing inside
-- is stripped, walked or called: only the named border art is faded and our own glass is laid behind.
--------------------------------------------------------------------------------
G.Skin("npc", function()
    local function Art(o)
        if not o then return end
        if o.GetObjectType and o:GetObjectType() == "Texture" then G.Quiet(o); return end
        for _, r in ipairs(o.GetRegions and { o:GetRegions() } or {}) do
            if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" then G.Quiet(r) end
        end
    end
    local function Dress(f)
        local border = f.BorderFrame
        for _, owner in ipairs({ f, border }) do
            Art(owner.NineSlice); Art(owner.TitleBg); Art(owner.TopTileStreaks)
            if owner.CloseButton then G.Close(owner.CloseButton) end
        end
        Art(border)                                            -- a frame of border art and nothing else
    end
    -- the older flight map has its bar and border as pieces of its own, with no one name to go by: every piece goes but
    -- the map (InsetBg or TaxiMap, and anything else that fills most of the window) and the lines drawn on the route map
    local function Old(f)
        local fw, fh = f:GetWidth() or 0, f:GetHeight() or 0
        local function Pieces(o)
            for _, r in ipairs(o.GetRegions and { o:GetRegions() } or {}) do
                if not r.glassOwn and r ~= f.InsetBg and r ~= _G.TaxiMap and r.GetObjectType and r:GetObjectType() == "Texture" then
                    local big = (r:GetWidth() or 0) > fw * 0.6 and (r:GetHeight() or 0) > fh * 0.6
                    if not big or r == f.Bg then G.Quiet(r) end
                end
            end
        end
        local function Shut(b)
            local name = b and b.GetObjectType and b:GetObjectType() == "Button" and b.GetName and b:GetName()
            if name and name:find("Close") then G.Close(b) end
        end
        Pieces(f)
        for _, child in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
            local kind = child.GetObjectType and child:GetObjectType()
            if kind == "Button" then Shut(child)
            elseif child ~= _G.TaxiRouteMap then
                Pieces(child)
                for _, b in ipairs(child.GetChildren and { child:GetChildren() } or {}) do Shut(b) end
            end
        end
        Shut(_G.TaxiCloseButton); Shut(_G.TaxiFrameCloseButton)
    end
    local done = {}
    local function Check()
        for _, name in ipairs({ "FlightMapFrame", "TaxiFrame" }) do
            local f = _G[name]
            if f and not done[name] and f.HookScript then
                done[name] = true
                G.Panel(f, 0, 0, 0, 0)
                G.TitleBar(f, 24)
                local function All(self) pcall(Dress, self); if name == "TaxiFrame" then pcall(Old, self) end end
                f:HookScript("OnShow", All)
                All(f)
            end
        end
    end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")                            -- the flight map is loaded the first time it is opened
    pcall(ev.RegisterEvent, ev, "TAXIMAP_OPENED")
    ev:SetScript("OnEvent", function() if G.On("npc") then pcall(Check) end end)
    Check()
end)
--------------------------------------------------------------------------------
-- The minimap: the game's bronze ring goes, and a thin ring in the accent colour takes its place. The buttons round the rim lose
-- their bronze borders too. The map itself is the game's own round picture, so the ring is two flat discs laid behind it.
--------------------------------------------------------------------------------
G.Skin("minimap", function()
    local mm = _G.Minimap
    if not mm then return end
    local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
    local function Disc(parent, level, pad)
        local f = CreateFrame("Frame", nil, parent)
        -- behind the map itself: the lowest strata, so nothing of the map is covered
        f:SetFrameStrata("BACKGROUND")
        f:SetFrameLevel(level == 2 and 0 or 1)
        -- held by the map's own corners, so it is the map's size on screen whatever scale the map is at
        f:SetPoint("TOPLEFT", mm, "TOPLEFT", -pad, pad)
        f:SetPoint("BOTTOMRIGHT", mm, "BOTTOMRIGHT", pad, -pad)
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetColorTexture(1, 1, 1, 1)
        local m = f:CreateMaskTexture()
        m:SetAllPoints(); m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        t:AddMaskTexture(m)
        return f, t
    end
    local shadow, shadowTex = Disc(UIParent, 2, 4.5)
    shadowTex:SetColorTexture(0.03 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.85)
    local ring, ringTex = Disc(UIParent, 1, 2)
    local function Colour()
        local r, g, b = G.Accent()
        ringTex:SetColorTexture(r, g, b, 0.95)
    end
    Colour()
    G.Paint(Colour)
    -- the bronze pieces: named ones, and any big picture on the backdrop
    local function Strip()
        for _, n in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapCompassTexture", "MiniMapTrackingBorder", "MinimapNorthTag" }) do
            local t = _G[n]
            if t and t.SetAlpha then G.Quiet(t) end
        end
        for _, parent in ipairs({ _G.MinimapBackdrop, _G.MinimapCluster, mm }) do
            if parent and parent.GetRegions then
                for _, r in ipairs({ parent:GetRegions() }) do
                    if r.GetObjectType and r:GetObjectType() == "Texture" and not r.glassOwn then
                        local ok, w, h = pcall(r.GetSize, r)
                        -- the ring is a big square-ish picture; small ones (the north arrow, buttons) are handled by name
                        if ok and (w or 0) >= 120 and (h or 0) >= 120 and (w or 0) <= 260 then G.Gone(r) end
                    end
                end
            end
        end
        if mm.Border then G.Quiet(mm.Border) end
        if mm.Compass then G.Quiet(mm.Compass) end
        -- the little buttons' bronze rims: the textures called ...Border / ...Overlay on them
        for _, n in ipairs({ "GameTimeFrame", "MiniMapTracking", "ExpansionLandingPageMinimapButton", "QueueStatusButton", "MiniMapMailFrame" }) do
            local b = _G[n]
            if b and b.GetRegions then
                for _, r in ipairs({ b:GetRegions() }) do
                    local atlas = r.GetAtlas and r:GetAtlas()
                    local tex = r.GetTexture and r:GetTexture()
                    local s = tostring(atlas or "") .. tostring(tex or "")
                    if s:lower():find("border") or s:lower():find("trackingborder") then G.Quiet(r) end
                end
            end
        end
    end
    -- the zone name and clock above the map: the game's gold-edged box goes, a glass one takes its place
    local plate
    local function Header()
        local cluster = _G.MinimapCluster
        local top = cluster and cluster.BorderTop
        local zone = (cluster and cluster.ZoneTextButton) or _G.MinimapZoneTextButton
        if not (top or zone) then return end
        if not plate then
            local holder = top or zone
            plate = CreateFrame("Frame", nil, holder, "BackdropTemplate")
            local white = "Interface\\Buttons\\WHITE8X8"
            plate:SetBackdrop({ bgFile = white, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
            plate:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.9)
            -- under the words, which sit on frames of their own
            plate:SetFrameLevel(math.max(0, (holder:GetFrameLevel() or 1) - 1))
            local function Edge()
                local r, g, b = G.Accent()
                plate:SetBackdropBorderColor(r, g, b, 0.6)
            end
            Edge()
            G.Paint(Edge)
            if top then
                plate:SetAllPoints(top)
            else
                plate:SetPoint("TOPLEFT", zone, "TOPLEFT", -6, 3)
                plate:SetPoint("BOTTOMRIGHT", _G.TimeManagerClockButton or zone, "BOTTOMRIGHT", 6, -3)
            end
        end
        plate:Show()
        if top then
            for _, r in ipairs(top.GetRegions and { top:GetRegions() } or {}) do
                if r.GetObjectType and r:GetObjectType() == "Texture" and not r.glassOwn then G.Quiet(r) end
            end
            if top.NineSlice then top.NineSlice:SetAlpha(0) end
        end
    end
    local acc = 1
    local watch = CreateFrame("Frame")
    watch:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 1 then return end
        acc = 0
        if not G.On("minimap") then ring:Hide(); shadow:Hide(); if plate then plate:Hide() end return end
        pcall(Header)
        ring:Show(); shadow:Show()
        pcall(Strip)
        if host.B.MinimapPanelOn and host.B.MinimapPanelOn() then ring:Hide(); shadow:Hide(); if plate then plate:Hide() end end
        if host.B.MapLowOn and host.B.MapLowOn() then ring:Hide(); shadow:Hide(); if plate and host.B.MapTabOpen() then plate:Hide() elseif plate then plate:Show() end end
    end)
end)
--------------------------------------------------------------------------------
-- The leather panels inside the crafting window and the auction house. Their pages fill in (and change) as you click about,
-- so they are gone over again while the window is open.
--------------------------------------------------------------------------------
do
    local function Panels(f, depth)
        if depth > 9 then return end
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" and r.GetSize then
                local ok, w, h = pcall(r.GetSize, r)
                w, h = ok and w or 0, ok and h or 0
                -- big both ways, or a wide tall strip (the band behind the skill bar); icons and bars are smaller
                local art = r.GetAtlas and r:GetAtlas()
                local friends = type(art) == "string" and art:lower():find("^friends%-frame")
                if friends or (w >= 100 and h >= 100) or (w >= 500 and h >= 50) then G.Gone(r) end
            end
        end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
            local nt = ch.NormalTexture or (ch.GetNormalTexture and ch:GetNormalTexture())
            local atlas = nt and nt.GetAtlas and nt:GetAtlas()
            -- the auction house's category buttons
            if type(atlas) == "string" and atlas:lower():find("auctionhouse%-nav%-button") then G.Quiet(nt); G.Pill(ch)
            else Panels(ch, depth + 1) end
        end
    end
    local WINDOWS = { ProfessionsFrame = "crafting", AuctionHouseFrame = "npc", SocialUIFrame = "social" }
    local tick, acc = CreateFrame("Frame"), 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.4 then return end
        acc = 0
        for name, key in pairs(WINDOWS) do
            local f = _G[name]
            if f and f.IsShown and f:IsShown() and G.On(key) then
                local ok, err = pcall(Panels, f, 0)
                if not ok then G.problems[key] = tostring(err) end
            end
        end
    end)
end

--------------------------------------------------------------------------------
-- Words written in black or dark brown for parchment (quest names, often by a colour code inside the text itself; letters and
-- books) are made light while their window is open. Lists reuse their lines, hence again and again. Every window in glass
-- gets this, and each line on its own: the game hides some words from addons, and reading those fails, which must not
-- leave the rest of the window dark.
--------------------------------------------------------------------------------
do
    -- the windows that had parchment behind their words, and the on/off box each belongs to: looked over ten times a second
    local PAPER = { GossipFrame = "quests", QuestFrame = "quests", QuestMapFrame = "quests", QuestLogFrame = "quests",
        MailFrame = "npc", OpenMailFrame = "npc", ItemTextFrame = "npc", PetitionFrame = "npc", GuildRegistrarFrame = "npc",
        ClassTrainerFrame = "npc", MerchantFrame = "npc" }
    local function Dark(red, green, blue) return 0.30 * red + 0.59 * green + 0.11 * blue < 0.38 end
    local function Colour(r)
        local red, green, blue = r:GetTextColor()
        if red and Dark(red, green, blue) then r:SetTextColor(0.93, 0.95, 0.98) end
    end
    local function Codes(r)
        local text = r:GetText()
        -- words the game hides from addons: leave them be
        if issecretvalue and issecretvalue(text) then return end
        if type(text) ~= "string" then return end
        local new = text:gsub("|c[fF][fF](%x%x)(%x%x)(%x%x)", function(a, b, c)
            if Dark(tonumber(a, 16) / 255, tonumber(b, 16) / 255, tonumber(c, 16) / 255) then return "|cffedf2ff" end
        end)
        if new ~= text then r:SetText(new) end
    end
    local function Lighten(f, depth)
        if depth > 12 or f.glassSkip then return end
        -- letters and books are rich text, coloured per kind of paragraph
        if f.GetObjectType and f:GetObjectType() == "SimpleHTML" and f.SetTextColor then
            for _, kind in ipairs({ "P", "H1", "H2", "H3" }) do pcall(f.SetTextColor, f, kind, 0.93, 0.95, 0.98) end
        end
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "FontString" then
                if r.GetTextColor then pcall(Colour, r) end
                if r.GetText then pcall(Codes, r) end
            end
        end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do pcall(Lighten, ch, depth + 1) end
    end
    local function Read(f, key)
        if f and f.IsShown and f:IsShown() and G.On(key) then
            local ok, err = pcall(Lighten, f, 0)
            if not ok then G.problems[key] = tostring(err) end
        end
    end
    local tick, acc, slow = CreateFrame("Frame"), 0, 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc, slow = acc + dt, slow + dt
        if acc < 0.1 then return end
        acc = 0
        for name, key in pairs(PAPER) do Read(_G[name], key) end
        if slow < 0.5 then return end          -- every other window in glass: twice a second is plenty
        slow = 0
        for _, w in ipairs(G.dressed) do Read(w.f, w.f.glassWindow) end
        for _, w in ipairs(oldStyle) do Read(w.f, w.key) end
    end)
end

--------------------------------------------------------------------------------
-- A quest ready to hand in has a green name in the quest log, gray ones too. This is on whether or not the log is in glass.
-- The game paints the names by difficulty again (on every update, and when the mouse leaves one), hence again and again.
--------------------------------------------------------------------------------
do
    local function Ready(quest)
        if not quest or quest == 0 then return false end
        for _, f in ipairs({ C_QuestLog and C_QuestLog.ReadyForTurnIn or false, C_QuestLog and C_QuestLog.IsComplete or false,
                             IsQuestComplete or false }) do
            if f then
                local ok, yes = pcall(f, quest)
                if ok and yes == true then return true end
            end
        end
        return false
    end
    local function Green(button)
        local fs = button.Text or (button.GetFontString and button:GetFontString())
        if not (fs and fs.SetTextColor) then return end
        fs:SetTextColor(0.25, 1, 0.25)
        pcall(function()          -- a colour written into the words themselves would win over the green
            local text = fs:GetText()
            local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            if plain ~= text then fs:SetText(plain) end
        end)
    end
    -- the newer log (beside the map): every line that stands for a quest knows its number
    local function Walk(f, depth)
        if depth > 8 then return end
        if type(f.questID) == "number" and Ready(f.questID) then Green(f) end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do pcall(Walk, ch, depth + 1) end
    end
    -- the older log: numbered lines, scrolled
    local function OldLines()
        local offset = (FauxScrollFrame_GetOffset and QuestLogListScrollFrame and FauxScrollFrame_GetOffset(QuestLogListScrollFrame)) or 0
        for i = 1, 40 do
            local button = _G["QuestLogTitle" .. i]
            if not button then return end
            local index, quest = i + offset, nil
            if C_QuestLog and C_QuestLog.GetInfo then
                local info = C_QuestLog.GetInfo(index)
                if info and not info.isHeader then quest = info.questID end
            elseif GetQuestLogTitle then
                local _, _, _, header, _, _, _, id = GetQuestLogTitle(index)
                if not header then quest = id end
            end
            if Ready(quest) then Green(button) end
        end
    end
    local tick, acc = CreateFrame("Frame"), 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        local map, log = _G.QuestMapFrame, _G.QuestLogFrame
        if map and map:IsShown() then pcall(Walk, map, 0) end
        if log and log:IsShown() then pcall(Walk, log, 0); pcall(OldLines) end
    end)
end

--------------------------------------------------------------------------------
-- The buffs and debuffs at the top of the screen: each icon cropped and set in a rounded glass rim. Buffs take the accent
-- colour; debuffs keep the game's coloured border (it says what kind it is). Only our own textures are added: nothing is
-- written on the game's buttons.
--------------------------------------------------------------------------------
G.Skin("buffs", function()
    local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\glass\\"
    local done = {}
    local function Dress(b, debuff)
        if not b or done[b] or (b.IsForbidden and b:IsForbidden()) then return end
        local name = b.GetName and b:GetName()
        local icon = b.Icon or b.icon or (name and _G[name .. "Icon"])
        if not (icon and icon.SetTexCoord) then return end
        done[b] = true
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        -- the button is taller than its icon (the time is under it), so the rim hangs from a box around the icon
        local box = CreateFrame("Frame", nil, b)
        box:SetPoint("TOPLEFT", icon, "TOPLEFT", -2, 2)
        box:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
        local back = G.Own(box, "BACKGROUND", -8)
        back:SetColorTexture(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.85); back:SetAllPoints()
        box:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
        if not debuff then
            local rim = CreateFrame("Frame", nil, b)
            rim:SetAllPoints(box)
            local edge = G.Slice(rim, MEDIA .. "edge", "OVERLAY", 6, 7)
            G.Paint(function(r, g, bl) edge:SetColor(r, g, bl, 0.9) end)
        end
    end
    local function Sweep()
        for _, set in ipairs({ { "BuffFrame", "BuffButton", false }, { "DebuffFrame", "DebuffButton", true } }) do
            local frame = _G[set[1]]
            for _, b in ipairs((frame and frame.auraFrames) or {}) do Dress(b, set[3]) end
            for i = 1, 40 do Dress(_G[set[2] .. i], set[3]) end
        end
        for i = 1, 3 do Dress(_G["TempEnchant" .. i], false) end
    end
    Sweep()
    -- the older kind of button is only made when you first get that many
    local tick, acc = CreateFrame("Frame"), 0
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.5 then return end
        acc = 0
        pcall(Sweep)
    end)
end)
