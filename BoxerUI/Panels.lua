BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The two glass panels along the bottom of the screen (left and right), where the modules sit: chat on the left, for one.
-- A panel is only the picture and its place; a module is docked into one by giving it the panel's rectangle.
local ADDON, ns = ...
local B = ns.B
local ART = "Interface\\AddOns\\" .. ADDON .. "\\media\\boxer_panel"
local ART_TALL = "Interface\\AddOns\\" .. ADDON .. "\\media\\boxer_panel_tall"   -- for a panel that is much taller (the tracker's)
local TALL_AT = 250      -- a panel taller than this uses the tall picture, so its corners and rim are not stretched
B.TALL_H = 372           -- the height that picture is made for (512 x 420 with its glow margin, drawn at 460 wide)
local GLOW = 14 * 460 / 484        -- the picture has a margin for the glow round it

-- The quest tracker's drawer, mirrored for the left edge: the Blessings and Shaman panels sit in it. A flare leaves the edge,
-- runs level and turns a rounded corner into the front face. "wide" is the drawer itself (drawn round f, out to the screen
-- edge); without it, the handle that stays showing when the drawer is away. place(y, tall, deep) keeps the flares on the edge:
-- y is the middle, from the middle of the screen; tall the height; deep how far the front face has come out.
function _G.BoxerUIDrawer(f, wide)
    local CURVE, LINE, TEAL = 14, 1.5, BoxerUIAccent
    local s = { all = {} }
    local function Tex(layer)
        local x = f:CreateTexture(nil, layer or "BACKGROUND")
        s.all[#s.all + 1] = x
        return x
    end
    local box = f:CreateTexture(nil, "BACKGROUND")          -- never painted: what the pieces measure from
    if wide then box:SetPoint("TOPLEFT", f, "TOPLEFT", -16, CURVE); box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 8, -CURVE)
    else box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0) end
    local function Fill() local x = Tex(); x:SetColorTexture(0.039 * BoxerUITint[1], 0.051 * BoxerUITint[2], 0.086 * BoxerUITint[3], 0.933); return x end
    local function Line() local x = Tex("BORDER"); x:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 1); return x end
    local function Art(name, upsideDown)
        local x = Tex()
        x:SetTexture(BoxerUIArt and BoxerUIArt("drawer_" .. name) or ("Interface\\AddOns\\BoxerUI\\media\\drawer_" .. name), nil, nil, "TRILINEAR")
        x:SetSize(CURVE, CURVE)
        if upsideDown then x:SetTexCoord(1, 0, 1, 0) else x:SetTexCoord(1, 0, 0, 1) end
        return x
    end
    local a, b = Art("corner"), Art("corner", true)
    a:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0); b:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
    local mid = Fill(); mid:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -CURVE); mid:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, CURVE)
    local front = Line(); front:SetWidth(LINE)
    front:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, -CURVE); front:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, CURVE)
    local over, under, topLine, lowLine = Art("flare"), Art("flare", true), nil, nil
    if wide then
        local top, low = Fill(), Fill()
        top:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0); top:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", -CURVE, -CURVE)
        low:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0); low:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", -CURVE, CURVE)
        topLine, lowLine = Line(), Line()
        topLine:SetHeight(LINE); lowLine:SetHeight(LINE)
    end
    function s.place(y, tall, deep)
        over:ClearAllPoints(); over:SetPoint("BOTTOMLEFT", UIParent, "LEFT", 0, y + tall / 2 - LINE)
        under:ClearAllPoints(); under:SetPoint("TOPLEFT", UIParent, "LEFT", 0, y - tall / 2 + LINE)
        if not topLine then return end
        local level = deep > 2 * CURVE
        topLine:ClearAllPoints(); lowLine:ClearAllPoints()
        topLine:SetShown(level); lowLine:SetShown(level)
        if not level then return end
        topLine:SetPoint("TOPRIGHT", box, "TOPRIGHT", -CURVE, 0)
        topLine:SetPoint("TOPLEFT", UIParent, "LEFT", CURVE, y + tall / 2)
        lowLine:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -CURVE, 0)
        lowLine:SetPoint("BOTTOMLEFT", UIParent, "LEFT", CURVE, y - tall / 2)
    end
    function s.shown(on) for _, x in ipairs(s.all) do x:SetShown(on) end end
    return s
end

B.PANELS = { left = { name = "Left panel" }, right = { name = "Right panel" }, tracker = { name = "Tracker panel" } }
local DEFAULT = { show = true, w = 390, h = 150 }
-- the slim one under the minimap is only there while something (Questie's tracker) is docked into it
local TRACKER = { show = false, w = 230, h = 250 }
local GAP = 10        -- between the minimap and that panel
local MARGIN = 6

function B.PanelDB(key)
    local db = B.DB()
    db.panels = db.panels or {}
    local p = db.panels[key]
    if not p then
        local d = key == "tracker" and TRACKER or DEFAULT
        p = { show = d.show, w = d.w, h = d.h }; db.panels[key] = p
    end
    if key ~= "tracker" and p.w == 460 then p.w = DEFAULT.w end   -- narrower, so the panels clear the unit frame and the bars
    if key == "tracker" and p.w == 300 then p.w = TRACKER.w end   -- the first version was wider than the tracker needs
    return p
end

-- where a panel is, from the screen's bottom left: x, y, width, height
function B.PanelRect(key)
    local p = B.PanelDB(key)
    local screen = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920
    if type(screen) ~= "number" then screen = 1920 end
    local x = key == "left" and MARGIN or (screen - MARGIN - p.w)
    if key == "tracker" then
        -- hangs under the minimap, right-aligned with it; without a minimap it sits where the minimap usually is
        local top = UIParent and UIParent.GetHeight and UIParent:GetHeight() or 1080
        if type(top) ~= "number" then top = 1080 end
        local mm = _G.Minimap
        -- a minimap with its own scale says where it is in its own units: put that into screen units
        local s = 1
        if mm and mm.GetEffectiveScale and UIParent.GetEffectiveScale then s = mm:GetEffectiveScale() / UIParent:GetEffectiveScale() end
        if type(s) ~= "number" or s <= 0 then s = 1 end
        local bottom = mm and mm.GetBottom and mm:GetBottom()
        if type(bottom) == "number" then bottom = bottom * s else bottom = top - 250 end
        local under = B.MinimapPanelBottom and B.MinimapPanelBottom()
        if under and under < bottom then bottom = under end
        local right = mm and mm.GetRight and mm:GetRight()
        if type(right) == "number" and right * s > p.w then x = right * s - p.w end
        return x, math.max(MARGIN, bottom - GAP - p.h), p.w, p.h
    end
    if key == "right" then x = x + (B.RightTuckOffset and B.RightTuckOffset() or 0) end     -- tucked away
    return x, MARGIN, p.w, p.h
end

local frames = {}
function B.BuildPanels()
    for key in pairs(B.PANELS) do
        if not frames[key] then
            local f = CreateFrame("Frame", "BoxerUI" .. key:sub(1, 1):upper() .. key:sub(2) .. "Panel", UIParent)
            f:SetFrameStrata("BACKGROUND")
            local art = f:CreateTexture(nil, "BACKGROUND")
            art:SetTexture(BoxerUIArt and BoxerUIArt("boxer_panel") or ART)
            art:SetPoint("TOPLEFT", f, "TOPLEFT", -GLOW, GLOW)
            art:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", GLOW, -GLOW)
            f.art = art
            frames[key] = f
        end
    end
end

function B.PlacePanels()
    B.BuildPanels()
    for key, f in pairs(frames) do
        local p = B.PanelDB(key)
        local x, y, w, h = B.PanelRect(key)
        local tall = h > TALL_AT
        f.art:SetTexture(BoxerUIArt and BoxerUIArt(tall and "boxer_panel_tall" or "boxer_panel") or (tall and ART_TALL or ART))
        -- a panel with a secure button hung on it (anything secure) is locked by the game in a fight: it waits
        if InCombatLockdown and InCombatLockdown() and f.IsProtected and f:IsProtected() then
            B.panelsLater = true
        else
            f:SetSize(w, h)
            f:ClearAllPoints()
            f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
            f:SetShown(p.show and true or false)
        end
    end
end

function B.SetPanels(on)
    for key in pairs(B.PANELS) do
        local p = B.PanelDB(key)
        -- the tracker panel only exists while something is docked in it
        p.show = on and (key ~= "tracker" or p.docked) and true or false
    end
    B.PlacePanels()
    if B.Refresh then B.Refresh() end
end
function B.PanelsOn() return B.PanelDB("left").show or B.PanelDB("right").show end

-- docking: a module whose window can be placed (m.dock) is given the panel's rectangle, inside a small gap
local INSET = 10
function B.Dock(m)
    local d = m.dock
    if not (d and B.Loaded(m)) then return false end
    if d.tall and B.PanelDB(d.panel).h ~= B.TALL_H then
        B.PanelDB(d.panel).h = B.TALL_H
        B.PlacePanels()
    end
    if d.panel == "tracker" then
        local t = B.PanelDB("tracker")
        t.docked = true
        t.show = B.PanelsOn()
        B.PlacePanels()
    end
    local x, y, w, h = B.PanelRect(d.panel)
    x, y, w, h = x + INSET, y + INSET, w - 2 * INSET, h - 2 * INSET
    if d.apply then d.apply(x, y, w, h); return true end
    local saved = _G[d.db]
    local f = _G[d.frame]
    -- a window that has its own scale measures places and sizes in its own units: the panel is in screen units
    local sc = (saved and d.scale and tonumber(saved[d.scale])) or (f and f.GetScale and tonumber(f:GetScale())) or 1
    if sc <= 0 then sc = 1 end
    local lx, ly, lw, lh = math.floor(x / sc + 0.5), math.floor(y / sc + 0.5), math.floor(w / sc + 0.5), math.floor(h / sc + 0.5)
    if saved then saved[d.pos] = { lx, ly }; saved[d.size] = { lw, lh } end
    if f then
        f:SetSize(lw, lh)
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", lx, ly)
    end
    if d.after then pcall(d.after) end
    return true
end
-- the size of the writing in the game's chat window (chosen in the BoxerUI window; /boxer chat size 16)
function B.ChatTextSize(n)
    -- Gabby carries the chat: its own size is the one that moves
    local gab = ns.mods and ns.mods.Gabby
    if gab and gab.addon and _G.GabbyDB and B.embedded and B.embedded.gabby then
        local g = _G.GabbyDB
        if n then g.chatTextSize = math.max(8, math.min(30, math.floor(n + 0.5))) end
        if gab.addon.ChatRefresh then pcall(gab.addon.ChatRefresh) end
        B.DB().chatText = g.chatTextSize
        return g.chatTextSize or 13
    end
    local d = B.DB()
    if n then d.chatText = math.max(8, math.min(30, math.floor(n + 0.5))) end
    local cf = _G.ChatFrame1
    -- the size the player picked (here or in the chat tab's own menu) is kept; with none picked the game's own is left alone
    local size = d.chatText
    if cf and size and _G.FCF_SetChatWindowFontSize then
        B.settingChatText = true
        pcall(FCF_SetChatWindowFontSize, nil, cf, size)
        B.settingChatText = false
    end
    if not size and cf and cf.GetFont then local _, h = cf:GetFont(); size = h and math.floor(h + 0.5) end
    return size or 14
end
if hooksecurefunc and _G.FCF_SetChatWindowFontSize then
    hooksecurefunc("FCF_SetChatWindowFontSize", function(_, frame, size)
        if B.settingChatText or frame ~= _G.ChatFrame1 or type(size) ~= "number" then return end
        B.DB().chatText = size
    end)
end
-- the game's own chat window, when Gabby is not carrying the chat: it is put inside the left panel
function B.DockGameChat()
    if B.Loaded({ addon = "Gabby", key = "gabby" }) then return false end
    local cf = _G.ChatFrame1
    if not (cf and cf.SetSize and B.PanelRect) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local x, y, w, h = B.PanelRect("left")
    if not x then return false end
    -- a normal size for the writing and for the window: the panel is measured in screen units
    if cf.SetScale then pcall(cf.SetScale, cf, 1) end
    B.ChatTextSize()
    local sc = 1
    -- room above the panel for the tabs is not needed: the tabs sit just over the panel's top edge
    local lx, ly = (x + INSET) / sc, (y + INSET + 24) / sc
    local lw, lh = (w - 2 * INSET) / sc, (h - 2 * INSET - 24) / sc
    if cf.SetClipsChildren then pcall(cf.SetClipsChildren, cf, true) end   -- the writing stays inside the panel
    if _G.SetChatWindowSize then pcall(SetChatWindowSize, 1, lw, lh) end
    cf:SetSize(lw, lh)
    cf:ClearAllPoints()
    cf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", lx, ly)
    if cf.SetUserPlaced then pcall(cf.SetUserPlaced, cf, true) end
    if cf.SetClampedToScreen then cf:SetClampedToScreen(true) end
    if _G.FCF_SavePositionAndDimensions then pcall(FCF_SavePositionAndDimensions, cf) end
    return true
end
local gcl = CreateFrame("Frame")
gcl:RegisterEvent("PLAYER_LOGIN")
gcl:RegisterEvent("UI_SCALE_CHANGED")
gcl:RegisterEvent("DISPLAY_SIZE_CHANGED")
gcl:SetScript("OnEvent", function()
    if not (C_Timer and C_Timer.After) then return end
    -- every login (the game keeps its own idea of the window's size and puts it back), and again a little later
    local function Again()
        local d = BoxerUIDB
        if d and d.panels and B.PanelsOn() and not B.Loaded({ addon = "Gabby", key = "gabby" }) then
            B.DockGameChat(); B.ChatTextSize()
        end
    end
    -- modules that can be docked (Gabby's chat, Questie's tracker) are fitted into their panels once, when they first run here
    local function DockOnce()
        local d = BoxerUIDB
        if d and d.panels and not d.dockedOnce and B.PanelsOn() then
            local any = false
            for _, m in ipairs(B.MODULES) do if m.dock and B.Loaded(m) then any = true end end
            if any then d.dockedOnce = true; B.DockAll() end
        end
    end
    C_Timer.After(4, DockOnce)
    C_Timer.After(3, Again)
    C_Timer.After(8, Again)
end)
-- Questie's tracker is held inside its panel. Questie keeps its own idea of where the tracker goes, and the panel moves with the
-- minimap, so it is looked at every second and put back when it has strayed. Not in combat, and not in layout mode (that is
-- when it is meant to be moved).
-- in our panel the tracker needs no background of its own: Questie's backdrop, border and resize grip are switched off in its
-- settings (what they were is remembered, and put back when the panel goes away)
local BARE = { trackerBackdropEnabled = false, trackerBorderEnabled = false, trackerBackdropFader = false,
    currentBackdropEnabled = false, currentBorderEnabled = false, currentBackdropFader = false, sizerHidden = true }
function B.BareTracker(d, docked)
    local q = _G.Questie
    local prof = q and q.db and q.db.profile
    if not prof then return end
    if docked then
        d.questieLook = d.questieLook or {}
        local changed = false
        for k, v in pairs(BARE) do
            if d.questieLook[k] == nil then d.questieLook[k] = prof[k] and true or false end
            if prof[k] ~= v then prof[k] = v; changed = true end
        end
        local f = _G.Questie_BaseFrame
        if changed and f and f.SetBackdropColor then
            pcall(f.SetBackdropColor, f, 0, 0, 0, 0)
            pcall(f.SetBackdropBorderColor, f, 1, 1, 1, 0)
            if f.sizer then pcall(f.sizer.SetAlpha, f.sizer, 0) end
        end
    elseif d.questieLook then
        for k, v in pairs(d.questieLook) do prof[k] = v end
        d.questieLook = nil
    end
end

local hungAt      -- where the panel under the minimap was last put
function B.PinTracker()
    local d = BoxerUIDB
    if not d then return false end
    local t = d.panels and d.panels.tracker
    local docked = t and t.docked and t.show and true or false
    B.BareTracker(d, docked)
    -- the minimap can move or be resized after the panels were placed: the panel goes with it, not only the tracker
    if docked then
        local px, py = B.PanelRect("tracker")
        local at = math.floor(px + 0.5) .. ":" .. math.floor(py + 0.5)
        if at ~= hungAt then hungAt = at; B.PlacePanels() end
    end
    if not docked or d.layout then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local f = _G.Questie_BaseFrame
    if not (f and f.IsShown and f:IsShown() and f.GetLeft) then return false end
    local m
    for _, v in ipairs(B.MODULES or {}) do if v.key == "questie" then m = v end end
    if not (m and m.dock) then return false end
    local x, y, w, h = B.PanelRect("tracker")
    x, y, w, h = x + INSET, y + INSET, w - 2 * INSET, h - 2 * INSET
    local sc = 1
    if f.GetEffectiveScale and UIParent.GetEffectiveScale then sc = f:GetEffectiveScale() / UIParent:GetEffectiveScale() end
    if type(sc) ~= "number" or sc <= 0 then sc = 1 end
    local left, top, wide, tall = f:GetLeft(), f:GetTop(), f:GetWidth(), f:GetHeight()
    if not (left and top and wide and tall) then return false end
    if math.abs(left * sc - x) <= 2 and math.abs(top * sc - (y + h)) <= 2 and wide * sc <= w + 2 and tall * sc <= h + 2 then return false end
    m.dock.apply(x / sc, y / sc, w / sc, h / sc)
    if tall * sc > h + 2 and f.SetHeight then pcall(f.SetHeight, f, h / sc) end
    return true
end
-- Details! (the damage meter), when switched on, takes the place of ours in the right panel, under the icon strip. Its first
-- window is held there the way the tracker is held in its panel: looked at every second, put back when it has strayed,
-- never in combat or in layout mode. Its own background goes clear once, so the panel shows through.
local STRIP, TITLE = 38, 20        -- the icon strip along the panel's top; Details' title bar, outside its window
function B.PinDetails()
    local d, api = BoxerUIDB, _G.Details
    if not (d and api and api.GetWindow) then return false end
    local p = d.panels and d.panels.right
    if not (p and p.show) or d.layout then return false end
    local win = api:GetWindow(1)
    local f = win and win.baseframe
    if not (f and f.GetLeft) then return false end
    B.detailsDocked = true
    if InCombatLockdown and InCombatLockdown() then return false end
    -- its window is set to stay on screen: with the panel already slid away (after a reload) it stopped at the edge
    for _, out in ipairs({ f, _G.DetailsRowFrame1 }) do
        if out and out.SetClampedToScreen then out:SetClampedToScreen(false) end
    end
    local x, y, w, h = B.PanelRect("right")
    local top = win.toolbar_side ~= 2
    x, y = x + 14, y + 14 + (top and 0 or TITLE)
    w, h = math.max(150, w - 28), math.max(40, h - 28 - STRIP - TITLE)
    local sc = 1
    if f.GetEffectiveScale and UIParent.GetEffectiveScale then sc = f:GetEffectiveScale() / UIParent:GetEffectiveScale() end
    if type(sc) ~= "number" or sc <= 0 then sc = 1 end
    if not d.detailsClear and win.SetBackgroundAlpha then
        d.detailsClear = true
        pcall(win.SetBackgroundAlpha, win, 0)
    end
    local left, bottom, wide, tall = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
    if left and bottom and wide and tall and math.abs(left * sc - x) <= 2 and math.abs(bottom * sc - y) <= 2
       and math.abs(wide * sc - w) <= 2 and math.abs(tall * sc - h) <= 2 then return false end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / sc, y / sc)
    f:SetSize(w / sc, h / sc)
    if win.SaveMainWindowPosition then pcall(win.SaveMainWindowPosition, win) end
    if not win.isLocked and win.LockInstance then pcall(win.LockInstance, win, true) end
    return true
end

-- Details' buttons stand on top of the right panel, in the same pills our own meter wears
local ROUND = "Interface\\AddOns\\" .. ADDON .. "\\media\\gabby\\chat_round"
local function Pill(b, inset, layer)
    local set, r = {}, 12 - inset
    local function Piece(l, rt)
        local x = b:CreateTexture(nil, "BACKGROUND", nil, layer)
        x:SetTexture(ROUND); x:SetTexCoord(l, rt, 0, 1); set[#set + 1] = x
        return x
    end
    local left, mid, right = Piece(0, 0.5), Piece(0.5, 0.5), Piece(0.5, 1)
    left:SetPoint("TOPLEFT", inset, -inset); left:SetPoint("BOTTOMLEFT", inset, inset); left:SetWidth(r)
    right:SetPoint("TOPRIGHT", -inset, -inset); right:SetPoint("BOTTOMRIGHT", -inset, inset); right:SetWidth(r)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT"); mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    return set
end
local function Tint(set, r, g, b, a) for _, x in ipairs(set) do x:SetVertexColor(r, g, b, a or 1) end end

local strip
local RESET = "|cffff7777Reset|r"
local function Win() return _G.Details and _G.Details.GetWindow and _G.Details:GetWindow(1) end
-- attribute 1 is damage and 2 healing; the second list of each is the per-second one
-- On this client Details reads the game's own damage meter. There its old "which fight" call does nothing at all: the
-- window wants a session type instead (0 is everything, 1 this fight). Fight and All still go by 0 and -1 here.
local function Sessions(win)
    local api = _G.Details
    if not (win and win.SetSegmentType and win.GetSegmentType) then return false end
    return not api.IsUsingBlizzardAPI or api:IsUsingBlizzardAPI(win) and true or false
end
local function Segment(win)
    if not Sessions(win) then return win:GetSegment() end
    local t = win:GetSegmentType()
    return t == 1 and 0 or t == 0 and -1 or nil      -- nil: an older fight picked in Details' own menu
end
local function Show(segment, attribute, sub)
    local win = Win()
    if not (win and win.SetDisplay) then return end
    local a, s = win:GetDisplay()
    if Sessions(win) then
        if segment then win:SetSegmentType(segment == -1 and 0 or 1, true, true) end
        win:SetDisplay(nil, attribute or a, sub or s)
        if win.RefreshWindow then win:RefreshWindow(true) end
    else
        win:SetDisplay(segment or win:GetSegment(), attribute or a, sub or s)
    end
    B.DetailsButtons()
end
local function Rate() local _, s = Win():GetDisplay(); return s == 2 and 2 or 1 end
local MORE = { { "Damage taken", 1, 3 }, { "Interrupts", 4, 3 }, { "Dispels", 4, 4 }, { "Deaths", 4, 5 } }
local function More(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        for _, c in ipairs(MORE) do root:CreateButton(c[1], function() Show(nil, c[2], c[3]) end) end
    end)
end
B.DETAILS_BUTTONS = {
    { key = "damage", label = "Damage", tip = "Damage done. Right-click for more lists.", more = true,
      run = function() Show(nil, 1, Rate()) end, on = function(a, s) return a == 1 and s < 3 end },
    { key = "healing", label = "Healing", tip = "Healing done. Right-click for more lists.", more = true,
      run = function() Show(nil, 2, Rate()) end, on = function(a, s) return a == 2 and s < 3 end },
    { key = "total", label = "Total", gap = 4, tip = "Totals", run = function() Show(nil, nil, 1) end, on = function(a, s) return a < 3 and s == 1 end },
    { key = "rate", label = "/sec", tip = "Per second", run = function() Show(nil, nil, 2) end, on = function(a, s) return a < 3 and s == 2 end },
    { key = "fight", label = "Fight", gap = 4, tip = "This fight", run = function() Show(0) end, on = function(_, _, seg) return seg == 0 end },
    { key = "all", label = "All", tip = "Everything since the last reset", run = function() Show(-1) end, on = function(_, _, seg) return seg == -1 end },
    { key = "report", icon = "Interface\\AddOns\\Details\\images\\toolbar_icons", coords = { 96 / 256, 128 / 256, 0, 1 }, gap = 4, tip = "Report to chat",
      run = function() local w = Win(); w:Reportar("INSTANCE" .. tostring(w.meu_id)) end },
    { key = "options", icon = "Interface\\Buttons\\UI-OptionsButton", tip = "Details options", run = function() _G.Details:OpenOptionsWindow(Win()) end },
    { key = "reset", label = "Reset", tip = "Clears Details' numbers. Click twice.", run = function(b)
        if not b.armed then b.armed = true; b.label:SetText("|cffff7777Sure?|r"); return end
        b.armed = nil; b.label:SetText(RESET); _G.Details:ResetSegmentData()
      end },
}

function B.DetailsButtons()
    local panel, win = _G.BoxerUIRightPanel, Win()
    if not (panel and win and win.GetDisplay and B.detailsDocked) then return end
    if not strip then
        strip = CreateFrame("Frame", "BoxerUI_DetailsButtons", panel)
        strip:SetFrameStrata("MEDIUM")
        strip:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 6, 3)
        strip.tabs = {}
        local x = 0
        for _, spec in ipairs(B.DETAILS_BUTTONS) do
            local b = CreateFrame("Button", nil, strip)
            b.spec = spec
            b.rim, b.fill = Pill(b, 0, 1), Pill(b, 1, 2)
            local wide = 26
            if spec.icon then
                local art = b:CreateTexture(nil, "ARTWORK"); art:SetSize(14, 14); art:SetPoint("CENTER"); art:SetTexture(spec.icon)
                local c = spec.coords
                if c then art:SetTexCoord(c[1], c[2], c[3], c[4]) end
            else
                b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("CENTER")
                wide = math.floor(#spec.label * 6.5 + 12)
                b.label:SetText(spec.key == "reset" and RESET or spec.label)
            end
            b:SetSize(wide, 24)
            x = x + (spec.gap or 0)
            b:SetPoint("LEFT", strip, "LEFT", x, 0)
            x = x + wide + 2
            b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            b:SetScript("OnClick", function(self, button)
                if button == "RightButton" and spec.more then More(self) return end
                local ok, err = pcall(spec.run, self)
                -- never swallowed: a button that fails says why in the error log
                if not ok and geterrorhandler then geterrorhandler()(err) end
            end)
            b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(spec.tip); GameTooltip:Show() end)
            b:SetScript("OnLeave", function(self)
                if self.armed then self.armed = nil; self.label:SetText(RESET) end
                GameTooltip:Hide()
            end)
            strip.tabs[#strip.tabs + 1] = b
        end
        strip:SetSize(x, 26)
        -- Details' own little buttons go: these are them now (its options bring them back)
        local d = BoxerUIDB
        if d and not d.detailsButtons and win.ToolbarMenuSetButtons then
            d.detailsButtons = true
            pcall(win.ToolbarMenuSetButtons, win, false, false, false, false, false, false)
        end
    end
    local a, s = win:GetDisplay()
    local seg = Segment(win)
    local away = B.ThreatShown and B.ThreatShown()          -- the threat list has the window: none of these is showing
    for _, b in ipairs(strip.tabs) do
        if not away and b.spec.on and b.spec.on(a, s, seg) then Tint(b.rim, 0.35, 0.96, 0.86); Tint(b.fill, 0.07, 0.34, 0.33)
        else Tint(b.rim, 0.13, 0.42, 0.40); Tint(b.fill, 0.05, 0.10, 0.13, 0.9) end
    end
end

local pin, waited = CreateFrame("Frame"), 0
pin:SetScript("OnUpdate", function(_, elapsed)
    waited = waited + (elapsed or 0)
    if waited < 1 then return end
    waited = 0
    if B.panelsLater and not (InCombatLockdown and InCombatLockdown()) then B.panelsLater = false; pcall(B.PlacePanels) end
    pcall(B.PinTracker)
    pcall(B.PinDetails)
    pcall(B.DetailsButtons)
end)

function B.DockAll()
    local docked = {}
    if B.DockGameChat() then docked[#docked + 1] = "Chat" end
    for _, m in ipairs(B.MODULES) do if B.Dock(m) then docked[#docked + 1] = m.name end end
    return docked
end
