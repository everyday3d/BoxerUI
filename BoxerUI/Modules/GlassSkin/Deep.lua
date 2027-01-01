-- Made from GlassSkin\Deep.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The newer windows are built from named pieces of game art (atlases). This goes through every piece of a window and decides by
-- the art's name: hide it (frames, backgrounds, parchment), turn it into soft glass (tabs, dividers, scroll bars, search boxes),
-- or draw it in the accent colour (the chosen tab or row). Icons, talent nodes and map pins are never touched.
-- G.Window(frame, key) keeps a window dressed: when it shows, and every second while it is open (its lists build new rows as you scroll).
local ADDON, host = ...
if host.B.ModuleSkip('GlassSkin', 'glass') then return end
host.mods = host.mods or {}
host.mods.GlassSkin = host.mods.GlassSkin or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.GlassSkin
local G = ns.G

-- { pattern on the lower-case atlas name, what to do, how strong }
local RULES = {
    -- frames, backgrounds and parchment: gone, the glass panel is the background now
    { "^ui%-frame%-", "hide" }, { "^_ui%-frame", "hide" }, { "^!ui%-frame", "hide" }, { "portraitmetal", "hide" },
    { "uiframebackground", "hide" }, { "tooltip%-nineslice", "hide" },
    { "^ui%-character%-info%-.*bg", "hide" }, { "ui%-character%-info%-paladin", "hide" }, { "^ui%-character%-info%-title", "title" },
    { "ui%-character%-info%-line%-bounce", "glass", 0.05 }, { "ui%-character%-info%-itemlevel%-bounce", "glass", 0.08 },
    { "ui%-character%-info%-gearslot", "hide" }, { "common%-insideframe", "hide" },
    { "questlog%-main%-background", "hide" }, { "^questlog%-frame$", "hide" }, { "questlog%-frame%-filigree", "hide" },
    { "questlog%-frame%-gradient", "hide" }, { "questdetailsbackgrounds", "hide" }, { "questbg", "hide" }, { "parchment", "hide" }, { "campaign%-questlog%-lorebackground", "hide" },
    { "spellbook%-page%-", "hide" }, { "talents%-background", "hide" }, { "talent%-background%-", "hide" },
    { "talents%-inner%-frame", "hide" }, { "talents%-square%-box", "hide" }, { "spellbook%-list%-backplate", "hide" },
    { "questsharing%-questlog%-background", "hide" },
    -- the tabs along the bottom: hidden, and the tab gets a glass pill instead
    { "^_?uiframe%-activetab", "tabactive" }, { "^_?uiframe%-tab", "tab" },
    -- the red close button: hidden, the button gets the round glass one
    { "redbutton%-exit", "close" }, { "redbutton%-highlight", "hide" }, { "128%-redbutton", "hide" },
    -- the chosen side tab and the chosen row: the accent colour
    { "common%-sidetab%-selected", "accent", 0.9 }, { "options_list_active", "accent", 0.35 }, { "spellbook%-tab%-frame%-glow", "accent", 0.5 },
    -- ornate pieces that still do a job: turned into soft glass
    { "common%-sidetab%-hover", "glass", 0.55 }, { "common%-sidetab$", "sidetab", 0.30 },
    { "framedivider", "glass", 0.18 }, { "devider", "glass", 0.18 }, { "divider", "glass", 0.18 }, { "scrollline", "glass", 0.15 },
    { "minimal%-scrollbar%-track", "glass", 0.18 }, { "minimal%-scrollbar%-small%-thumb", "glass", 0.55 }, { "minimal%-scrollbar%-arrow", "glass", 0.5 },
    { "common%-search%-border", "glass", 0.35 }, { "common%-coinbox", "glass", 0.28 }, { "common%-currencybox", "glass", 0.28 },
    { "common%-button%-square%-gray", "glass", 0.5 }, { "ui%-character%-info%-button%-pullside", "glass", 0.5 },
    { "spellbook%-item%-backplate", "glass", 0.08 }, { "spellbook%-item%-iconframe$", "hide" }, { "spellbook%-tab%-frame%-c60", "glass", 0.4 },
    { "common%-button%-list", "glass", 0.6 }, { "questlog%-reward", "glass", 0.18 }, { "storyheader%-bg", "glass", 0.22 },
    { "common%-dropdown", "glass", 0.5 }, { "common%-button%-tertiary", "glass", 0.5 },
    { "filter%-redx", "glass", 0.8 }, { "redbutton%-expand", "glass", 0.75 }, { "redbutton%-condense", "glass", 0.75 },
}
G.RULES = RULES

local function Rule(atlas)
    local a = atlas:lower()
    for _, r in ipairs(RULES) do
        if a:find(r[1]) then return r[2], r[3] end
    end
end
G.Rule = Rule

-- tabs along the bottom: a glass pill, in the accent colour when chosen (the game shows its "active" art on the chosen one)
local pills = {}
local function PillLook(tab)
    local sel = false
    for _, t in ipairs(tab.glassActives or {}) do if t:IsShown() then sel = true end end
    local r, g, b = G.Accent()
    -- these hang over the game world, so they get a solid dark body and bright, shadowed words
    if sel then tab.glassFill:SetColor(r * 0.45, g * 0.45, b * 0.45, 0.97); tab.glassEdge:SetColor(r, g, b, 0.95)
    elseif tab.glassHover then tab.glassFill:SetColor(0.20, 0.25, 0.32, 0.96); tab.glassEdge:SetColor(r, g, b, 0.8)
    else tab.glassFill:SetColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.10 * BoxerUITint[3], 0.94); tab.glassEdge:SetColor(1, 1, 1, 0.30) end
    local fs = tab.GetFontString and tab:GetFontString()
    if fs then
        if fs.SetAlpha then fs:SetAlpha(1) end
        if sel then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.95, 0.97, 1) end
        fs:SetShadowColor(0, 0, 0, 1); fs:SetShadowOffset(1, -1)
    end
end
local function Pill(tab)
    if not tab or tab.glassFill then return end
    tab.glassFill = G.Slice(tab, G.MEDIA .. "panel", "BACKGROUND", -7, 11, 0.5)
    tab.glassEdge = G.Slice(tab, G.MEDIA .. "edge", "BACKGROUND", -6, 11, 0.5)
    tab.glassFill:Place(4, 4, 4, 2); tab.glassEdge:Place(4, 4, 4, 2)
    tab.glassActives = tab.glassActives or {}
    if tab.HookScript then
        tab:HookScript("OnEnter", function(self) self.glassHover = true; PillLook(self) end)
        tab:HookScript("OnLeave", function(self) self.glassHover = false; PillLook(self) end)
        tab:HookScript("OnClick", function()
            if C_Timer and C_Timer.After then C_Timer.After(0.05, function() for _, p in ipairs(pills) do pcall(PillLook, p) end end) end
        end)
    end
    pills[#pills + 1] = tab
end
function G.RefreshPills() for _, p in ipairs(pills) do pcall(PillLook, p) end end
G.Paint(G.RefreshPills)

-- what is drawn in the accent colour, so a new colour reaches it
local accented = setmetatable({}, { __mode = "k" })
G.Paint(function(r, g, b)
    for tex, a in pairs(accented) do pcall(tex.SetVertexColor, tex, r, g, b, a) end
end)

-- pieces that have no atlas but are known by their key: hidden
local HIDE_KEYS = { BackgroundOverlay = true, TopBackgroundStrip = true, BackgroundTopLeft = true, BackgroundTopRight = true, BackgroundBotLeft = true, BackgroundBotRight = true }

-- other addons' copies of the game's art: the game only reports a number for their pictures, so each copy is loaded once
-- into a hidden picture to learn its number, and the number is then read as the art's name
local COPIES = {
    ["Interface\\AddOns\\Spoken_Places\\Textures\\Art\\"] = { "QuestDetailsBackgrounds", "questlog-frame", "questlog-frame-filigree",
        "spellbook-divider", "spellbook-list-backplate", "spellbook-Page-Right-C60" },
}
local byNumber
local function LearnCopies()
    byNumber = {}
    local probe = UIParent and UIParent.CreateTexture and UIParent:CreateTexture()
    if not probe then return end
    probe:Hide()
    for dir, names in pairs(COPIES) do
        for _, n in ipairs(names) do
            probe:SetTexture(dir .. n)
            local id = probe:GetTexture()
            if id then byNumber[id] = n end
        end
    end
    probe:SetTexture(nil)
end

local function Apply(tex, parent)
    if tex.glassOwn or not tex.GetAtlas then return end
    local ok, pk = pcall(function() return tex.GetParentKey and tex:GetParentKey() end)
    if ok and pk and HIDE_KEYS[pk] then G.Gone(tex); return end
    local atlas = tex:GetAtlas()
    -- other addons copy the game's art into files of the same name (Spoken's ...\Textures\Art\QuestDetailsBackgrounds)
    if not atlas and (tex.GetTextureFilePath or tex.GetTexture) then
        local file = tex.GetTextureFilePath and tex:GetTextureFilePath()
        if type(file) ~= "string" then file = tex.GetTexture and tex:GetTexture() end
        if not byNumber then pcall(LearnCopies) end
        if byNumber and file and byNumber[file] then
            atlas = byNumber[file]
        elseif type(file) == "string" and file:find("[Aa]dd[Oo]ns") then
            atlas = file:match("([^\\/]+)$"); atlas = atlas and atlas:gsub("%.%w+$", "")
        end
    end
    if not atlas or atlas == tex.glassAtlas then return end
    tex.glassAtlas = atlas
    local what, amount = Rule(atlas)
    if not what then return end
    if what == "hide" then
        local w, h = 0, 0
        if tex.GetSize then local okS, a, b = pcall(tex.GetSize, tex); if okS then w, h = a or 0, b or 0 end end
        -- (the quest page is also cut into Spoken's text fade strips, whose repainting undoes a plain SetAlpha)
        if (w >= 150 and h >= 150) or atlas:lower() == "questdetailsbackgrounds" then G.Gone(tex) else tex:SetAlpha(0) end
    elseif what == "glass" then
        if tex.SetDesaturated then tex:SetDesaturated(true) end
        tex:SetVertexColor(1, 1, 1, amount or 0.3)
    elseif what == "sidetab" then
        -- these hang beside the window over the game world: soft glass alone is see-through, so a dark body goes under it
        if parent and not parent.glassBack then
            parent.glassBack = G.Slice(parent, G.MEDIA .. "panel", "BACKGROUND", -8, 11, 0.5)
            parent.glassBack:Place(3, 3, 3, 3)
            parent.glassBack:SetColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.10 * BoxerUITint[3], 0.94)
        end
        if tex.SetDesaturated then tex:SetDesaturated(true) end
        tex:SetVertexColor(1, 1, 1, amount or 0.3)
    elseif what == "accent" then
        if tex.SetDesaturated then tex:SetDesaturated(true) end
        local r, g, b = G.Accent()
        tex:SetVertexColor(r, g, b, amount or 0.8)
        accented[tex] = amount or 0.8
    elseif what == "title" then
        tex:SetAlpha(0)
        local fs = parent and (parent.Title or parent.Text or parent.Label)
        if fs and fs.SetTextColor then
            local r, g, b = G.Accent(); fs:SetTextColor(r, g, b)
            G.Paint(function(r2, g2, b2) fs:SetTextColor(r2, g2, b2) end)
        end
    elseif what == "tab" or what == "tabactive" then
        tex:SetAlpha(0)
        if parent then
            Pill(parent)
            if what == "tabactive" then table.insert(parent.glassActives, tex) end
            PillLook(parent)
        end
    elseif what == "close" then
        tex:SetAlpha(0)
        if parent and parent.GetObjectType and parent:GetObjectType() == "Button" then G.Close(parent) end
    end
end

-- text written for parchment (dark brown ink) is lightened so it reads on the dark glass; coloured text keeps its colour
local function Ink(fs)
    if fs.glassOwn or not fs.GetTextColor then return end
    local r, g, b = fs:GetTextColor()
    if not r then return end
    local lum = 0.30 * r + 0.59 * g + 0.11 * b
    if lum < 0.38 then
        local dim = lum < 0.18 and 0.92 or 0.72
        fs:SetTextColor(0.86 * dim + 0.08, 0.89 * dim + 0.08, 0.94 * dim + 0.08)
    end
end
G.Ink = Ink

-- go through a frame and everything inside it
function G.Deep(f, depth)
    depth = depth or 0
    if not f or depth > 12 or f.glassSkip then return end
    for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
        local t = r.GetObjectType and r:GetObjectType()
        if t == "Texture" then pcall(Apply, r, f) elseif t == "FontString" then pcall(Ink, r) end
    end
    for _, ch in ipairs(f.GetChildren and { f:GetChildren() } or {}) do G.Deep(ch, depth + 1) end
end

-- keep a window dressed while it is open
local windows = {}
G.dressed = windows          -- every window in glass, for the text pass in Skins.lua
function G.Window(f, key, extra)
    if not f or f.glassWindow then return end
    f.glassWindow = key
    G.Strip(f)
    G.Panel(f, G.Insets(key, 0, 0, 0, 0))
    if key ~= "bags" and not f.glassNoTitle then G.TitleBar(f, 24) end
    local function Dress()
        G.Strip(f)
        pcall(G.Deep, f)
        if extra then pcall(extra, f) end
        G.RefreshPills()
    end
    windows[#windows + 1] = { f = f, dress = Dress }
    f:HookScript("OnShow", function()
        Dress()
        -- on the next frame for what the game adds as the window opens, and once more for late arrivals
        if C_Timer and C_Timer.After then C_Timer.After(0, Dress); C_Timer.After(0.1, Dress) end
    end)
    f.glassDress = Dress
    Dress()
end

local tick = CreateFrame("Frame")
local acc = 0
tick:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 1 then return end
    acc = 0
    for _, w in ipairs(windows) do
        if w.f:IsShown() then pcall(w.dress) end
    end
end)
