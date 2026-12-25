-- The colour of the whole screen: one theme picks the accent (lines, rims, headings), the tint of the dark ground and the
-- panel artwork. Every file draws with BoxerUIAccent and BoxerUITint; they are filled in once the settings are loaded,
-- so a new pick takes a /reload.
local ADDON, ns = ...
local B = ns.B

BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }
BoxerUITint = BoxerUITint or { 1, 1, 1 }

-- tools\make_boxer_themes.ps1 draws the artwork in the same colours: change both together
B.THEMES = {
    { key = "teal",   name = "Glass teal", accent = { 0.31, 0.82, 0.77 }, tint = { 1, 1, 1 },          words = "BoxerUI as you know it." },
    { key = "frost",  name = "Frost",      accent = { 0.55, 0.80, 1.00 }, tint = { 1, 1.25, 1.5 },     words = "Icy blue, for cold noses." },
    { key = "royal",  name = "Royal",      accent = { 1.00, 0.80, 0.32 }, tint = { 0.9, 0.85, 1.55 },  words = "Gold on deep blue." },
    { key = "tavern", name = "Tavern",     accent = { 0.96, 0.60, 0.22 }, tint = { 2.1, 1.25, 0.6 },   words = "Warm oak and amber, by the fire." },
    { key = "horde",  name = "Horde",      accent = { 0.90, 0.20, 0.16 }, tint = { 2.2, 0.65, 0.55 },  words = "Blood red. Lok'tar ogar!" },
}

local function Find(key)
    for _, t in ipairs(B.THEMES) do if t.key == key then return t end end
    return B.THEMES[1]
end

-- the theme that is picked (saved), and the one on screen now
function B.ThemeKey() return Find(B.DB().theme).key end
local shown = "teal"
function B.ThemeShown() return shown end

-- the picture to draw: the theme's own copy of it, or the teal original
function BoxerUIArt(name)
    local media = "Interface\\AddOns\\BoxerUI\\media\\"
    if shown ~= "teal" then return media .. "themes\\" .. shown .. "\\" .. name end
    return media .. name
end

function B.ApplyTheme()
    local t = Find(B.DB().theme)
    shown = t.key
    local a = BoxerUIAccent
    a[1], a[2], a[3] = t.accent[1], t.accent[2], t.accent[3]
    a.hex = string.format("%02x%02x%02x", math.floor(a[1] * 255 + 0.5), math.floor(a[2] * 255 + 0.5), math.floor(a[3] * 255 + 0.5))
    for i = 1, 3 do BoxerUITint[i] = t.tint[i] end
    -- Glass Skin has its own accent choice: it keeps it under the teal theme, and wears the theme's otherwise
    local G = _G.GlassSkin
    if G and t.key ~= "teal" then
        G.Accent = function() return a[1], a[2], a[3] end
        if type(G.FILL) == "table" then for i = 1, 3 do G.FILL[i] = G.FILL[i] * t.tint[i] end end
        if G.Repaint then pcall(G.Repaint) end
    end
    if B.SkinModules then pcall(B.SkinModules) end
    return t.key
end

function B.SetTheme(key)
    B.DB().theme = Find(key).key
    return B.ThemeKey()
end

-- the page in the BoxerUI window: a card for each theme
local cards, reload = {}, nil
local function Refresh()
    local picked = B.ThemeKey()
    for _, c in ipairs(cards) do
        c.use:SetEnabled(c.key ~= picked)
        c.use:SetText(c.key == picked and "Picked" or "Use this")
    end
    if reload then reload:SetShown(picked ~= shown) end
end

B.pages = B.pages or {}
table.insert(B.pages, { key = "theme", label = "Theme", about = "The colour of the whole screen. Pick one, then reload.", icon = "look",
    refresh = Refresh,
    build = function(f, Tip)
        for i, t in ipairs(B.THEMES) do
            local card = CreateFrame("Frame", nil, f, "BackdropTemplate")
            card:SetSize(672, 56); card:SetPoint("TOPLEFT", 0, -(i - 1) * 62)
            card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                               insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            card:SetBackdropColor(0.039 * t.tint[1], 0.051 * t.tint[2], 0.086 * t.tint[3], 0.97)
            card:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1)
            local swatch = card:CreateTexture(nil, "ARTWORK")
            swatch:SetSize(34, 34); swatch:SetPoint("LEFT", 12, 0); swatch:SetColorTexture(t.accent[1], t.accent[2], t.accent[3], 1)
            local name = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            name:SetPoint("TOPLEFT", 58, -10); name:SetText(t.name); name:SetTextColor(t.accent[1], t.accent[2], t.accent[3])
            local words = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            words:SetPoint("TOPLEFT", 58, -32); words:SetText(t.words)
            local use = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
            use:SetSize(110, 24); use:SetPoint("RIGHT", -12, 0)
            use:SetScript("OnClick", function() B.SetTheme(t.key); Refresh() end)
            cards[#cards + 1] = { key = t.key, use = use }
        end
        reload = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        reload:SetSize(220, 28); reload:SetPoint("TOPLEFT", 0, -#B.THEMES * 62 - 6)
        reload:SetText("Reload to put it on")
        reload:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
        if Tip then Tip(reload, "Reload", "The screen reloads, which takes a few seconds, and comes back in the new colours.") end
        Refresh()
    end })

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON then return end
    self:UnregisterAllEvents()
    pcall(B.ApplyTheme)
end)
