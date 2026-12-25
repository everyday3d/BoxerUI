-- Made from GlassSkin\Core.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- GlassSkin: the game's own windows in frosted glass. This file holds the settings and the pieces every skin is made of:
--   G.Panel(frame, l, t, r, b)   a glass panel behind a frame (l, t, r, b: how far in from each edge; negative goes out)
--   G.Strip(frame)               hide a frame's own art (its texture regions)
--   G.Button / G.Close / G.Tab   the game's buttons, close buttons and tabs in glass
--   G.Slot(button) + G.SlotQuality(button, quality)   an item button with its quality as a soft glow
--   G.Paint(fn)                  something drawn in the accent colour (fn(r, g, b) runs again when the colour changes)
local ADDON, host = ...
if host.B.ModuleSkip('GlassSkin', 'glass') then return end
host.mods = host.mods or {}
host.mods.GlassSkin = host.mods.GlassSkin or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.GlassSkin
local G = {}
ns.G = G
GlassSkin = G               -- so our other addons can dress their windows the same way

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\glass\\"
G.MEDIA = MEDIA
G.FILL = { 0.060, 0.090, 0.140, 0.97 }
G.ACCENTS = {
    { 0.498, 0.878, 0.831 },   -- teal
    { 0.957, 0.549, 0.729 },   -- pink
    { 0.663, 0.545, 0.941 },   -- violet
    { 0.949, 0.827, 0.545 },   -- gold
    { 0.494, 0.878, 0.494 },   -- green
    { 0.941, 0.478, 0.478 },   -- red
    { 0.435, 0.690, 1.000 },   -- blue
}
G.WINDOWS = {
    { key = "character", name = "Character sheet" },
    { key = "bags", name = "Bags" },
    { key = "tooltips", name = "Tooltips" },
    { key = "quests", name = "Quest log" },
    { key = "spells", name = "Spellbook and talents" },
    { key = "map", name = "World map frame" },
    { key = "chat", name = "Chat window" },
    { key = "minimap", name = "Minimap: a thin teal ring instead of the bronze one" },
    { key = "buffs", name = "Buffs and debuffs at the top of the screen" },
    { key = "dominos", name = "Dominos bars and menu" },
    { key = "npc", name = "NPC windows: vendor, trainer, bank, mail, auction, stable" },
    { key = "social", name = "Friends, guild, group finder, trade and inspect" },
    { key = "menus", name = "Game menu, options, macros, loot and popups" },
    { key = "crafting", name = "Profession windows" },
    { key = "addons", name = "Other addons' windows (Place Story, Action Book, Leatrix Plus, Polestar)" },
}

function G.Print(msg)
    local line = "|cff7fe0d4GlassSkin:|r " .. tostring(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(line) else print(line) end
end

--------------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------------
function G.InitDB()
    GlassSkinDB = GlassSkinDB or {}
    local db = GlassSkinDB
    if db.accent == nil then db.accent = 1 end
    db.windows = db.windows or {}
    for _, w in ipairs(G.WINDOWS) do if db.windows[w.key] == nil then db.windows[w.key] = true end end
    db.insets = db.insets or {}
    G.db = db
    return db
end
function G.On(key) return G.db and G.db.windows[key] ~= false end

function G.Accent()
    local db = G.db or {}
    if db.classColour and UnitClass then
        local _, class = UnitClass("player")
        local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    local a = G.ACCENTS[tonumber(db.accent) or 1] or G.ACCENTS[1]
    return a[1], a[2], a[3]
end

local painted = {}
function G.Paint(fn)
    painted[#painted + 1] = fn
    pcall(fn, G.Accent())
end
function G.Repaint()
    local r, g, b = G.Accent()
    for _, fn in ipairs(painted) do pcall(fn, r, g, b) end
end

--------------------------------------------------------------------------------
-- Nine pieces cut from one texture: fixed corners, stretched edges and middle
--------------------------------------------------------------------------------
local function Own(parent, layer, sub)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t.glassOwn = true
    return t
end
G.Own = Own

function G.Slice(parent, file, layer, sub, corner, cut)
    cut = cut or 0.25
    local s = { parts = {}, parent = parent }
    local function Piece(l, r, t, b)
        local tex = Own(parent, layer, sub)
        tex:SetTexture(file)
        tex:SetTexCoord(l, r, t, b)
        s.parts[#s.parts + 1] = tex
        return tex
    end
    local c, k = cut, 1 - cut
    local tl, tr, bl, br = Piece(0, c, 0, c), Piece(k, 1, 0, c), Piece(0, c, k, 1), Piece(k, 1, k, 1)
    for _, x in ipairs({ tl, tr, bl, br }) do x:SetSize(corner, corner) end
    local top, bottom = Piece(c, k, 0, c), Piece(c, k, k, 1)
    local left, right, mid = Piece(0, c, c, k), Piece(k, 1, c, k), Piece(c, k, c, k)
    top:SetPoint("TOPLEFT", tl, "TOPRIGHT"); top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
    bottom:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
    left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
    right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT"); right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    mid:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT"); mid:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
    s.top, s.mid, s.bottom = { tl, top, tr }, { left, mid, right }, { bl, bottom, br }
    -- l, t, r, b: how far in from each edge of the parent (negative reaches outside it)
    function s:Place(l, t, r, b)
        tl:ClearAllPoints(); tl:SetPoint("TOPLEFT", parent, "TOPLEFT", l, -t)
        tr:ClearAllPoints(); tr:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -r, -t)
        bl:ClearAllPoints(); bl:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", l, b)
        br:ClearAllPoints(); br:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -r, b)
    end
    function s:SetColor(r, g, b, a) for _, p in ipairs(self.parts) do p:SetVertexColor(r, g, b, a or 1) end end
    function s:SetShown(on) for _, p in ipairs(self.parts) do p:SetShown(on) end end
    s:Place(0, 0, 0, 0)
    return s
end

local function Fade(tex, top, bottom)
    tex:SetColorTexture(1, 1, 1, 1)
    if tex.SetGradient and CreateColor then
        if pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(1, 1, 1, bottom), CreateColor(1, 1, 1, top)) then return end
    end
    if tex.SetGradientAlpha then pcall(tex.SetGradientAlpha, tex, "VERTICAL", 1, 1, 1, bottom, 1, 1, 1, top); return end
    tex:SetColorTexture(1, 1, 1, (top + bottom) / 2)
end
G.Fade = Fade

--------------------------------------------------------------------------------
-- The glass panel
--------------------------------------------------------------------------------
function G.Panel(f, l, t, r, b, fill)
    if f.glass then f.glass:Place(l, t, r, b); return f.glass end
    local p = {}
    p.shadow = G.Slice(f, MEDIA .. "soft", "BACKGROUND", -8, 26, 0.5)
    p.shadow:SetColor(0, 0, 0, 0.75)
    -- a soft glow in the accent colour all round the outside
    p.glow = G.Slice(f, MEDIA .. "soft", "BACKGROUND", -8, 26, 0.5)
    G.Paint(function(r_, g_, b_) p.glow:SetColor(r_, g_, b_, 0.30) end)
    p.fill = G.Slice(f, MEDIA .. "panel", "BACKGROUND", -7, 12)
    local c = fill or G.FILL
    p.fill:SetColor(c[1], c[2], c[3], c[4])
    -- frost: lighter at the top, fading down the window
    p.frost = Own(f, "BACKGROUND", -6)
    Fade(p.frost, 0.07, 0.0)
    p.sheen = Own(f, "BACKGROUND", -6)
    Fade(p.sheen, 0.16, 0)
    p.line = Own(f, "BACKGROUND", -5)
    p.line:SetColorTexture(1, 1, 1, 0.22); p.line:SetHeight(1)
    p.edge = G.Slice(f, MEDIA .. "edge", "BACKGROUND", -5, 12)
    -- the edge is bright on top, softer down the sides and takes the accent colour along the bottom
    for _, x in ipairs(p.edge.top) do x:SetVertexColor(1, 1, 1, 0.60) end
    for _, x in ipairs(p.edge.mid) do x:SetVertexColor(1, 1, 1, 0.28) end
    G.Paint(function(r_, g_, b_) for _, x in ipairs(p.edge.bottom) do x:SetVertexColor(r_, g_, b_, 0.75) end end)
    function p:Place(l_, t_, r_, b_)
        l_, t_, r_, b_ = l_ or 0, t_ or 0, r_ or 0, b_ or 0
        self.shadow:Place(l_ - 12, t_ - 6, r_ - 12, b_ - 16)
        self.glow:Place(l_ - 9, t_ - 9, r_ - 9, b_ - 9)
        self.frost:ClearAllPoints()
        self.frost:SetPoint("TOPLEFT", f, "TOPLEFT", l_ + 3, -(t_ + 3)); self.frost:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(r_ + 3), b_ + 3)
        self.fill:Place(l_, t_, r_, b_)
        self.edge:Place(l_, t_, r_, b_)
        self.sheen:ClearAllPoints()
        self.sheen:SetPoint("TOPLEFT", f, "TOPLEFT", l_ + 3, -(t_ + 2)); self.sheen:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(r_ + 3), -(t_ + 2))
        self.sheen:SetHeight(110)
        self.line:ClearAllPoints()
        self.line:SetPoint("TOPLEFT", f, "TOPLEFT", l_ + 12, -(t_ + 1)); self.line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(r_ + 12), -(t_ + 1))
    end
    function p:SetEdge(r_, g_, b_, a_) self.edge:SetColor(r_, g_, b_, a_) end
    p:Place(l, t, r, b)
    f.glass = p
    return p
end

-- where a window's panel sits: the player's own numbers (/glass fit) win over ours
function G.Insets(key, l, t, r, b)
    local own = G.db and G.db.insets and G.db.insets[key]
    if own then return own[1], own[2], own[3], own[4] end
    return l, t, r, b
end

--------------------------------------------------------------------------------
-- Hiding the game's art
--------------------------------------------------------------------------------
local function Quiet(r) if r and r.SetAlpha then r:SetAlpha(0) end end
G.Quiet = Quiet

-- hide a piece of game art for good: the game sometimes shows it again or sets its alpha back (the model's shadow layer, per race)
local function Gone(r)
    if not r or not r.SetAlpha then return end
    r:SetAlpha(0)
    if r.Hide then r:Hide() end
    if r.glassGone or not hooksecurefunc then return end
    r.glassGone = true
    local busy
    local function Again(self)
        if busy then return end
        busy = true; self:SetAlpha(0); if self.Hide then self:Hide() end; busy = false
    end
    for _, m in ipairs({ "Show", "SetShown", "SetAlpha" }) do if r[m] then pcall(hooksecurefunc, r, m, Again) end end
end
G.Gone = Gone
local function Named(f, suffix)
    local name = f.GetName and f:GetName()
    return f[suffix] or (name and _G[name .. suffix])
end
G.Named = Named
-- a lighter glass card inside a window, behind one part of it (a stats column, a list)
function G.Card(f, l, t, r, b)
    if not f or f.glassCard then return end
    local fill = G.Slice(f, MEDIA .. "panel", "BACKGROUND", -4, 10)
    fill:SetColor(1, 1, 1, 0.045)
    local edge = G.Slice(f, MEDIA .. "edge", "BACKGROUND", -3, 10)
    edge:SetColor(1, 1, 1, 0.16)
    fill:Place(l or 4, t or 4, r or 4, b or 4); edge:Place(l or 4, t or 4, r or 4, b or 4)
    f.glassCard = { fill = fill, edge = edge }
end

-- a glass title bar along the top of a window, tinted with the accent colour
function G.TitleBar(f, height)
    if not f or f.glassTitle then return end
    local t = Own(f, "BACKGROUND", -4)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -3); t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -3); t:SetHeight(height or 24)
    local line = Own(f, "BACKGROUND", -3)
    line:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 10, 0); line:SetPoint("TOPRIGHT", t, "BOTTOMRIGHT", -10, 0); line:SetHeight(1)
    G.Paint(function(r_, g_, b_)
        t:SetColorTexture(r_, g_, b_, 1)
        if t.SetGradient and CreateColor then pcall(t.SetGradient, t, "VERTICAL", CreateColor(r_, g_, b_, 0.04), CreateColor(r_, g_, b_, 0.20)) else t:SetAlpha(0.12) end
        line:SetColorTexture(r_, g_, b_, 0.55)
    end)
    f.glassTitle = t
end
-- the art frames the newer window templates put on top of their own background (a border, an inset, a portrait ring)
local ART = { "NineSlice", "Bg", "Background", "Inset", "InsetBg", "TopTileStreaks", "PortraitContainer", "PortraitFrame",
    "TitleBg", "TopBorder", "Border", "Shadows", "BorderFrame", "LeftInset", "RightInset", "InsetBorderTop" }

local function StripRegions(f, keep)
    if not (f and f.GetRegions) then return end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" and not r.glassOwn and not (keep and keep[r]) then Quiet(r) end
    end
end

-- true when the frame is one of the newer kind (its art is on child frames, and the window fills the whole frame)
function G.Modern(f) return f and (f.NineSlice or f.Inset or f.Bg or f.TitleContainer) and true or false end

function G.Strip(f, keep)
    if not f then return end
    StripRegions(f, keep)
    for _, k in ipairs(ART) do
        local a = f[k] or Named(f, k)
        if a and a ~= f and not (keep and keep[a]) then
            if a.GetObjectType and a:GetObjectType() == "Texture" then Quiet(a)
            elseif a.GetRegions then
                -- an art frame: hide its own pieces and the pieces of the art frames inside it (an inset's border)
                StripRegions(a, keep)
                for _, k2 in ipairs(ART) do local b = a[k2]; if b and b.SetAlpha then b:SetAlpha(0) end end
                -- a frame that is only art goes; a frame that also holds buttons and the title (BorderFrame) keeps them and loses its border
                if k == "NineSlice" or k == "Bg" or k == "Background" or k == "TitleBg" or k == "TopTileStreaks" or k == "Border" or k == "Shadows" then
                    a:SetAlpha(0)
                elseif a.NineSlice and a.NineSlice.SetAlpha then
                    a.NineSlice:SetAlpha(0)
                    if a.SetAlpha then a:SetAlpha(1) end
                end
            end
        end
    end
    local tc = f.TitleContainer
    if tc then StripRegions(tc) end
    local pc = f.PortraitContainer
    if pc then pc:SetAlpha(0) end
    local portrait = f.portrait or f.Portrait or Named(f, "Portrait")
    if portrait and portrait.SetAlpha then portrait:SetAlpha(0) end
end

--------------------------------------------------------------------------------
-- A report of what each window is made of, kept in the saved settings so it can be read after a reload
--------------------------------------------------------------------------------
function G.Diag(key, f, note)
    if not G.db then return end
    G.db.report = G.db.report or {}
    local d = { found = f and true or false, note = note }
    if f then
        d.name = f.GetName and f:GetName()
        d.size = f.GetWidth and string.format("%dx%d", f:GetWidth() or 0, f:GetHeight() or 0)
        d.modern = G.Modern(f)
        local parts = {}
        for _, k in ipairs(ART) do if f[k] then parts[#parts + 1] = k end end
        if f.TitleContainer then parts[#parts + 1] = "TitleContainer" end
        d.art = table.concat(parts, ",")
        local regions, hidden = 0, 0
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                regions = regions + 1
                if r.GetAlpha and r:GetAlpha() == 0 then hidden = hidden + 1 end
            end
        end
        d.textures = regions .. " (" .. hidden .. " hidden)"
        local kids = {}
        for _, c in ipairs(f.GetChildren and { f:GetChildren() } or {}) do
            local n = c.GetName and c:GetName()
            if #kids < 40 then kids[#kids + 1] = (n or "?") .. ":" .. (c.GetObjectType and c:GetObjectType() or "") end
        end
        d.children = table.concat(kids, " ")
    end
    G.db.report[key] = d
end



--------------------------------------------------------------------------------
-- Buttons, close buttons and tabs
--------------------------------------------------------------------------------
local function ButtonArt(b, all)
    for _, k in ipairs({ "Left", "Middle", "Right" }) do Quiet(Named(b, k)) end
    if all and b.GetRegions then
        for _, r in ipairs({ b:GetRegions() }) do
            if not r.glassOwn and r.GetObjectType and r:GetObjectType() == "Texture" then Quiet(r) end
        end
    end
    for _, fn in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
        if b[fn] then Quiet(b[fn](b)) end
    end
end

function G.Button(b)
    if not b or b.glassDone then return b end
    b.glassDone = true
    ButtonArt(b)
    local fill = G.Slice(b, MEDIA .. "panel", "BACKGROUND", -7, 8)
    local edge = G.Slice(b, MEDIA .. "edge", "BACKGROUND", -6, 8)
    local function Rest() fill:SetColor(1, 1, 1, 0.07); edge:SetColor(1, 1, 1, 0.28) end
    Rest()
    b:HookScript("OnEnter", function(self)
        if self.IsEnabled and not self:IsEnabled() then return end
        local r, g, bl = G.Accent(); fill:SetColor(r, g, bl, 0.16); edge:SetColor(r, g, bl, 0.9)
    end)
    b:HookScript("OnLeave", Rest)
    b:HookScript("OnMouseDown", function() ButtonArt(b) end)
    return b
end

function G.Close(b)
    if not b then return b end
    -- the game may put the red art back (new textures, or alpha), so a close button is cleared again every time it is dressed
    ButtonArt(b, true)
    if b.glassDone then return b end
    b.glassDone = true
    local fill = G.Slice(b, MEDIA .. "panel", "BACKGROUND", -7, 11, 0.5)
    local edge = G.Slice(b, MEDIA .. "edge", "BACKGROUND", -6, 11, 0.5)
    fill:Place(6, 6, 6, 6); edge:Place(6, 6, 6, 6)
    local x = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x:SetPoint("CENTER", 0, 1); x:SetText("x")
    local function Rest() fill:SetColor(1, 1, 1, 0.08); edge:SetColor(1, 1, 1, 0.25); x:SetTextColor(0.80, 0.84, 0.90) end
    Rest()
    b:HookScript("OnEnter", function() local r, g, bl = G.Accent(); edge:SetColor(r, g, bl, 0.9); x:SetTextColor(r, g, bl) end)
    b:HookScript("OnLeave", Rest)
    b:HookScript("OnMouseDown", function() ButtonArt(b, true) end)
    b:HookScript("OnShow", function() ButtonArt(b, true) end)
    return b
end

-- every close button inside a frame, however it is named
function G.CloseAll(f, depth)
    depth = depth or 0
    if not f or depth > 4 or not f.GetChildren or f.glassSkip then return end
    for _, ch in ipairs({ f:GetChildren() }) do
        local name = ch.GetName and ch:GetName() or ""
        local ok, pk = pcall(function() return ch.GetParentKey and ch:GetParentKey() end)
        if ch.GetObjectType and ch:GetObjectType() == "Button" and (name:find("CloseButton") or (ok and pk == "CloseButton")) then G.Close(ch) end
        G.CloseAll(ch, depth + 1)
    end
end

-- tabs: the game disables the tab that is chosen, so a disabled tab is the selected one
local tabs = {}
local function TabLook(tab)
    local sel = tab.IsEnabled and not tab:IsEnabled()
    local r, g, b = G.Accent()
    -- tabs often hang over the game world (the auction house, the bank), so they need a solid dark body to be readable
    if sel then tab.glassFill:SetColor(r * 0.45, g * 0.45, b * 0.45, 0.97); tab.glassEdge:SetColor(r, g, b, 0.95)
    elseif tab.glassHover then tab.glassFill:SetColor(0.20, 0.25, 0.32, 0.96); tab.glassEdge:SetColor(r, g, b, 0.8)
    else tab.glassFill:SetColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.10 * BoxerUITint[3], 0.94); tab.glassEdge:SetColor(1, 1, 1, 0.30) end
    local fs = tab.GetFontString and tab:GetFontString()
    if fs then
        if sel then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.92, 0.95, 1) end
        fs:SetShadowColor(0, 0, 0, 1); fs:SetShadowOffset(1, -1)
    end
end
function G.RefreshTabs() for _, t in ipairs(tabs) do pcall(TabLook, t) end end

function G.Tab(tab, l, t, r, b)
    if not tab or tab.glassDone then return tab end
    tab.glassDone = true
    G.Strip(tab)
    ButtonArt(tab)
    for _, k in ipairs({ "LeftDisabled", "MiddleDisabled", "RightDisabled", "HighlightTexture", "LeftActive", "MiddleActive", "RightActive",
        "LeftHighlight", "MiddleHighlight", "RightHighlight" }) do Quiet(Named(tab, k)) end
    tab.glassFill = G.Slice(tab, MEDIA .. "panel", "BACKGROUND", -7, 11, 0.5)
    tab.glassEdge = G.Slice(tab, MEDIA .. "edge", "BACKGROUND", -6, 11, 0.5)
    tab.glassFill:Place(l or 8, t or 6, r or 8, b or 6); tab.glassEdge:Place(l or 8, t or 6, r or 8, b or 6)
    tab:HookScript("OnEnter", function(self) self.glassHover = true; TabLook(self) end)
    tab:HookScript("OnLeave", function(self) self.glassHover = false; TabLook(self) end)
    tab:HookScript("OnShow", TabLook)
    tabs[#tabs + 1] = tab
    TabLook(tab)
    return tab
end
G.Paint(G.RefreshTabs)
if hooksecurefunc then
    for _, fn in ipairs({ "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_UpdateTabs", "PanelTemplates_SetTab" }) do
        if _G[fn] then pcall(hooksecurefunc, fn, G.RefreshTabs) end
    end
end

--------------------------------------------------------------------------------
-- Item buttons: a dark well, a thin edge, and the item's quality as a soft glow around it
--------------------------------------------------------------------------------
function G.Slot(b, icon)
    if not b then return end
    if b.glassSlot then return b.glassSlot end
    local s = {}
    icon = icon or b.icon or b.Icon or Named(b, "IconTexture") or Named(b, "Icon")
    if icon and icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    Quiet(b.GetNormalTexture and b:GetNormalTexture())
    Quiet(b.IconBorder)
    s.glow = Own(b, "BACKGROUND", -8)
    s.glow:SetTexture(MEDIA .. "soft")
    s.glow:SetPoint("TOPLEFT", -10, 10); s.glow:SetPoint("BOTTOMRIGHT", 10, -10)
    s.glow:Hide()
    s.well = Own(b, "BACKGROUND", -7)
    s.well:SetColorTexture(0, 0, 0, 0.45); s.well:SetAllPoints()
    s.edge = G.Slice(b, MEDIA .. "edge", "OVERLAY", 6, 7)
    s.edge:Place(-1, -1, -1, -1)
    s.edge:SetColor(1, 1, 1, 0.18)
    b.glassSlot = s
    return s
end

function G.SlotQuality(b, q)
    local s = b and b.glassSlot
    if not s then return end
    Quiet(b.GetNormalTexture and b:GetNormalTexture())
    Quiet(b.IconBorder)
    q = tonumber(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and q >= 2 then
        s.edge:SetColor(c.r, c.g, c.b, 0.95)
        s.glow:SetVertexColor(c.r, c.g, c.b, 0.6); s.glow:Show()
    elseif q == 1 then
        s.edge:SetColor(1, 1, 1, 0.42); s.glow:Hide()
    elseif q == 0 then
        s.edge:SetColor(0.62, 0.62, 0.62, 0.55); s.glow:Hide()
    else
        s.edge:SetColor(1, 1, 1, 0.18); s.glow:Hide()
    end
end

-- text that was meant for parchment, made readable on dark glass
function G.Light(fs, dim)
    if fs and fs.SetTextColor then
        if dim then fs:SetTextColor(0.78, 0.82, 0.88) else fs:SetTextColor(0.95, 0.96, 0.98) end
        if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.8); fs:SetShadowOffset(1, -1) end
    end
end


-- every piece of a window, a line each: how deep, its key or name, its kind, size, and for pictures the atlas or file
function G.Dump(key, root)
    if not (G.db and root) then return end
    G.db.dumps = G.db.dumps or {}
    local lines, MAX = {}, 3000
    local function Label(o)
        local n = o.GetName and o:GetName()
        local ok, pk = pcall(function() return o.GetParentKey and o:GetParentKey() end)
        return (ok and pk and ("." .. pk)) or n or "?"
    end
    local function Line(depth, o, extra)
        if #lines >= MAX then return end
        local w, h = 0, 0
        if o.GetSize then local ok, a, b = pcall(o.GetSize, o); if ok then w, h = a or 0, b or 0 end end
        local shown = (o.IsShown and o:IsShown()) and "" or " hidden"
        local alpha = o.GetAlpha and o:GetAlpha() or 1
        lines[#lines + 1] = string.format("%s%s %s %dx%d%s%s%s", string.rep("  ", depth), Label(o), o.GetObjectType and o:GetObjectType() or "",
            w, h, shown, alpha < 1 and string.format(" a%.1f", alpha) or "", extra or "")
    end
    local function Walk(f, depth)
        if depth > 12 or #lines >= MAX then return end
        Line(depth, f, f.glassOwn and " OURS" or "")
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if not r.glassOwn then
                local t = r.GetObjectType and r:GetObjectType()
                if t == "Texture" then
                    local atlas = r.GetAtlas and r:GetAtlas()
                    local file = (r.GetTextureFilePath and r:GetTextureFilePath()) or (r.GetTexture and r:GetTexture())
                    local layer = r.GetDrawLayer and r:GetDrawLayer()
                    Line(depth + 1, r, string.format(" [%s] %s", tostring(layer), atlas and ("atlas=" .. atlas) or ("file=" .. tostring(file))))
                elseif t == "FontString" then
                    local ok, s = pcall(function()
                        local words = r:GetText()
                        if issecretvalue and issecretvalue(words) then return nil end      -- some words are hidden from addons
                        return words:sub(1, 24)
                    end)
                    Line(depth + 1, r, " text=" .. (ok and s or "(hidden)"))
                end
            end
        end
        for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do Walk(ch, depth + 1) end
    end
    Walk(root, 0)
    G.db.dumps[key] = lines
end

-- windows that load later (the first time they are opened): dump each once when it first shows, and skin it then
G.WATCH = { "CharacterFrame", "ContainerFrameCombinedBags", "ContainerFrame1", "QuestLogFrame", "QuestMapFrame", "WorldMapFrame",
    "SpellBookFrame", "PlayerSpellsFrame", "ClassTalentFrame", "TalentFrame", "PlayerTalentFrame", "GameTooltip" }
local watched = {}
function G.Watch()
    for _, n in ipairs(G.WATCH) do
        local f = _G[n]
        if f and not watched[n] and f.HookScript then
            watched[n] = true
            local once
            f:HookScript("OnShow", function(self)
                if once then return end
                once = true
                if C_Timer and C_Timer.After then C_Timer.After(0.3, function() pcall(G.Dump, n, self) end) else pcall(G.Dump, n, self) end
            end)
        end
    end
end
--------------------------------------------------------------------------------
-- Skins register here and run at login; a failure in one does not stop the rest
--------------------------------------------------------------------------------
G.skins, G.problems, G.done = {}, {}, {}
function G.Skin(key, fn) G.skins[#G.skins + 1] = { key = key, fn = fn } end
function G.ApplyAll()
    for _, s in ipairs(G.skins) do
        if G.On(s.key) and not G.done[s.key] then
            local ok, err = pcall(s.fn)
            if ok and err ~= false then G.done[s.key] = true elseif not ok then G.problems[s.key] = tostring(err) end
        end
    end
    if G.db then
        G.db.report = G.db.report or {}
        G.db.report.problems = G.problems
        G.db.report.when = date and date("%Y-%m-%d %H:%M") or "?"
    end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON then G.InitDB(); return end
        if G.loggedIn then
            if G.db then G.db.loads = G.db.loads or {}; if #G.db.loads < 60 then G.db.loads[#G.db.loads + 1] = arg end end
            G.ApplyAll(); pcall(G.Watch)
        end
        return
    end
    if not G.db then G.InitDB() end
    G.loggedIn = true
    G.db.dumps, G.db.loads = {}, {}
    G.ApplyAll(); pcall(G.Watch)
end)
