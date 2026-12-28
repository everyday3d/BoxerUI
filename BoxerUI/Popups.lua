BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- One boxer look for every popup: dark glass, a teal edge, the dog peeking over the top left corner and his face faint in
-- the bottom right. Also the small list of lines our window's pages are written with.
local ADDON, ns = ...
local B = ns.B
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- the popups by name: ours, and the ones the built-in modules open
B.POPUPS = {
    "BoxerUIReport", "BoxerUI_ExtrasReport", "BoxerUIWhatsNew", "BoxerUIWelcome", "BoxerUIRanks", "BoxerUIOff", "BoxerUITagPop",
    "BoxerUITags", "BoxerUIInfoMenu", "BoxerUIBoneStashWindow", "BoxerUITalentShare", "BoxerUIMapAsk", "BoxerUICompareAsk", "CubbyholeMenu", "ForeverLazy_LevelCard", "ForeverLazy_BankSlots", "ForeverLazyTossFrame",
    "ForeverBagtasticCatName", "BoxerUIRideSet", "BragBookToast", "BoxerUI_SkillUp", "PillboxUFOptions",
}

local function Glass(f)
    if not f.SetBackdrop then
        if not (BackdropTemplateMixin and Mixin) then return end
        Mixin(f, BackdropTemplateMixin)
    end
    f:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.98)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
end

-- THE BoxerUI look, the one every window gets: the main window's dark glass, its rounded teal edge and the boxer faint in
-- the bottom right. A new window calls this (or goes in B.WINDOWS / B.POPUPS below) and matches the rest by default.
function B.Skin(f, mark)
    if not f or f.boxerSkinned then return end
    -- a window with secure buttons in it is left alone while the game has it locked
    if f.IsProtected and f:IsProtected() and InCombatLockdown and InCombatLockdown() then return end
    f.boxerSkinned = true
    Glass(f)
    if mark ~= false then
        local m = f:CreateTexture(nil, "BORDER")
        m:SetTexture(MEDIA .. "watermark")
        m:SetSize(mark or 90, mark or 90); m:SetPoint("BOTTOMRIGHT", -6, 6)
        m:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.06)
    end
    if f.HookScript then f:HookScript("OnShow", Glass) end
end

function B.Dress(f)
    if not f then return end
    Glass(f)
    -- popups sit over the BoxerUI window, never tangled in it (the tour and the tag pop keep their own place)
    local name = f.GetName and f:GetName()
    if name ~= "BoxerUITagPop" and name ~= "BoxerUIWelcome" then
        if f.SetFrameStrata then f:SetFrameStrata("FULLSCREEN_DIALOG") end
        if f.SetToplevel then f:SetToplevel(true) end
    end
    if f.boxerDressed then return end
    f.boxerDressed = true
    f.boxerSkinned = true      -- a popup has the dog and his face of its own, below
    local dog = CreateFrame("Frame", nil, f)
    dog:SetSize(46, 46); dog:SetPoint("CENTER", f, "TOPLEFT", 6, -4)
    if dog.SetFrameLevel and f.GetFrameLevel then dog:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 8) end
    local face = dog:CreateTexture(nil, "OVERLAY")
    face:SetAllPoints(); face:SetTexture(MEDIA .. "tile_home")
    local mark = f:CreateTexture(nil, "BORDER")
    mark:SetTexture(MEDIA .. "watermark")
    mark:SetSize(90, 90); mark:SetPoint("BOTTOMRIGHT", -6, 6); mark:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.07)
    f.boxerDog = dog
    if f.HookScript then f:HookScript("OnShow", Glass) end
end

function B.DressAll()
    for _, name in ipairs(B.POPUPS) do
        local f = _G[name]
        if f and not f.boxerDressed then B.Dress(f) end
    end
    for _, name in ipairs(B.WINDOWS or {}) do
        local f = _G[name]
        -- the main window and the group finder are drawn with the look already
        if f and not f.boxerSkinned and name ~= "BoxerUIWindow" then B.Skin(f, 150) end
    end
end

-- Every other window of the set, and ours. Two windows in the same layer at the same height draw through each other, so
-- each is made to come to the front as one piece whenever it opens.
B.WINDOWS = {
    "BoxerUIWindow", "ForeverBagtasticFrame", "ForeverBagtasticFrame2", "ForeverLazy_Report", "ForeverLazy_Coach", "BragBook_Window",
    "BragBook_CardsWindow", "BragBook_OldWindow", "ForeverLazy_UrlBox", "GabbySpamWindow", "GabbyCopy", "GabbyTabEditor",
    "BoxerUI_Window", "PillboxUFManaWindow", "BoxerUITalents", "BragBook_Records",
}

function B.Front(f)
    if not f or f.boxerFront then return end
    f.boxerFront = true
    -- one that sat lower would open out of sight behind the BoxerUI window
    local strata = f.GetFrameStrata and f:GetFrameStrata()
    if (strata == "HIGH" or strata == "MEDIUM") and not (f.IsProtected and f:IsProtected()) then f:SetFrameStrata("DIALOG") end
    if f.SetToplevel then f:SetToplevel(true) end
    if f.HookScript then f:HookScript("OnShow", function(self) if self.Raise and not (InCombatLockdown and InCombatLockdown()) then self:Raise() end end) end
    if f.Raise and f.IsShown and f:IsShown() and not (InCombatLockdown and InCombatLockdown()) then f:Raise() end
end

function B.FrontAll()
    if InCombatLockdown and InCombatLockdown() then return end
    for _, name in ipairs(B.WINDOWS) do
        local f = _G[name]
        if f and not f.boxerFront then B.Front(f) end
    end
    for _, name in ipairs(B.POPUPS) do
        local f = _G[name]
        if f and not f.boxerFront and name ~= "BoxerUITagPop" then B.Front(f) end
    end
end
-- the popups are only made when first needed, so keep looking for new ones
local acc = 0
local watch = CreateFrame("Frame")
watch:SetScript("OnUpdate", function(_, dt)
    acc = acc + (dt or 0)
    if acc < 0.1 then return end
    acc = 0
    B.DressAll()
    B.FrontAll()
end)

-- a run of text lines down a page: returns Set(list of strings)
function B.Lines(parent, x, y, width)
    local pool = {}
    return function(list)
        local at = y
        for i, text in ipairs(list) do
            local fs = pool[i]
            if not fs then
                fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                fs:SetWidth(width or 660); fs:SetJustifyH("LEFT")
                pool[i] = fs
            end
            fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -at)
            fs:SetText(text); fs:Show()
            local h = fs.GetStringHeight and tonumber(fs:GetStringHeight())
            at = at + math.max(17, (h or 0) + 4)
        end
        for i = #list + 1, #pool do pool[i]:Hide() end
        return at
    end
end

---------------------------------------------------------------- the look of our pages
local TEAL = BoxerUIAccent

function B.Card(parent, w, h)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.07 * BoxerUITint[1], 0.10 * BoxerUITint[2], 0.15 * BoxerUITint[3], 0.95); f:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], 0.25)
    if w then f:SetSize(w, h) end
    f.stripe = f:CreateTexture(nil, "ARTWORK")
    f.stripe:SetPoint("TOPLEFT", 3, -3); f.stripe:SetPoint("BOTTOMLEFT", 3, 3); f.stripe:SetWidth(3)
    f.stripe:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.9)
    return f
end

function B.Text(parent, font, x, y, width, lines)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, -y); fs:SetJustifyH("LEFT")
    if width then fs:SetWidth(width) end
    if fs.SetWordWrap then fs:SetWordWrap((lines or 1) > 1) end
    if fs.SetMaxLines then fs:SetMaxLines(lines or 1) end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    return fs
end

-- the dog and a few words, for a page with nothing on it yet
function B.Empty(parent, y)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", 0, -(y or 20)); f:SetSize(704, 170)
    local dog = f:CreateTexture(nil, "ARTWORK")
    dog:SetSize(110, 110); dog:SetPoint("TOP", 0, 0); dog:SetTexture(MEDIA .. "tile_home")
    local words = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    words:SetPoint("TOP", dog, "BOTTOM", 0, -10); words:SetWidth(520)
    f.words = words
    return f
end

local function Box(b, edge)
    local function Line(a, c, w, h)
        local t = b:CreateTexture(nil, "BORDER")
        t:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], edge)
        t:SetPoint(a, b.boxerBack, a, 0, 0); t:SetPoint(c, b.boxerBack, c, 0, 0)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
    end
    Line("TOPLEFT", "TOPRIGHT", nil, 1); Line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    Line("TOPLEFT", "BOTTOMLEFT", 1, nil); Line("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

local function Clear(b)
    if b.GetRegions then
        for _, r in ipairs({ b:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
        end
    end
    for _, k in ipairs({ "Left", "Middle", "Right" }) do
        local t = b[k]
        if type(t) == "table" and t.SetAlpha then t:SetAlpha(0) end
    end
end

-- a flat glass button in place of the game's red one
function B.GlassButton(b)
    Clear(b)
    if Mixin and BackdropTemplateMixin then     -- rounded corners
        Mixin(b, BackdropTemplateMixin)
        b:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
                        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        b:SetBackdropColor(0.09 * BoxerUITint[1], 0.17 * BoxerUITint[2], 0.23 * BoxerUITint[3], 0.96)
        b:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], 0.7)
        local lit = b:CreateTexture(nil, "HIGHLIGHT")
        lit:SetPoint("TOPLEFT", 2, -2); lit:SetPoint("BOTTOMRIGHT", -2, 2)
        lit:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.22)
        return
    end
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", 1, -1); back:SetPoint("BOTTOMRIGHT", -1, 1)
    back:SetColorTexture(0.09 * BoxerUITint[1], 0.17 * BoxerUITint[2], 0.23 * BoxerUITint[3], 0.96)
    b.boxerBack = back
    Box(b, 0.55)
    local over = b:CreateTexture(nil, "HIGHLIGHT")
    over:SetPoint("TOPLEFT", back, "TOPLEFT", 0, 0); over:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", 0, 0)
    over:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.22)
end

-- a tick box is shown as a switch: a glass pill with a round knob, teal and to the right when on. Underneath it is still
-- an ordinary tick box. Returns the function that draws it, for when it is set behind our back.
local ROUND = "Interface\\AddOns\\" .. ADDON .. "\\media\\gabby\\chat_round"
function B.SwitchSkin(c, wide, tall)
    wide, tall = wide or 30, tall or 16
    for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture", "GetDisabledCheckedTexture" }) do
        local t = c[getter] and c[getter](c)
        if t and t.SetAlpha then t:SetAlpha(0) end
    end
    local half = tall / 2
    local function Piece(l, r)
        local x = c:CreateTexture(nil, "BACKGROUND")
        x:SetTexture(ROUND); x:SetTexCoord(l, r, 0, 1)
        return x
    end
    local left, mid, right = Piece(0, 0.5), Piece(0.5, 0.5), Piece(0.5, 1)
    left:SetSize(half, tall); left:SetPoint("LEFT", c, "CENTER", -wide / 2, 0)
    right:SetSize(half, tall); right:SetPoint("RIGHT", c, "CENTER", wide / 2, 0)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT"); mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    local knob = c:CreateTexture(nil, "ARTWORK")
    knob:SetTexture(ROUND); knob:SetSize(tall - 4, tall - 4)
    local function Draw()
        local on = c:GetChecked() and true or false
        for _, x in ipairs({ left, mid, right }) do
            if on then x:SetVertexColor(TEAL[1], TEAL[2], TEAL[3], 0.85) else x:SetVertexColor(0.2, 0.23, 0.3, 1) end
        end
        knob:ClearAllPoints()
        if on then knob:SetPoint("CENTER", c, "CENTER", wide / 2 - half, 0); knob:SetVertexColor(1, 1, 1, 1)
        else knob:SetPoint("CENTER", c, "CENTER", half - wide / 2, 0); knob:SetVertexColor(0.6, 0.65, 0.72, 1) end
        if c.IsEnabled and c.SetAlpha then c:SetAlpha(c:IsEnabled() == false and 0.4 or 1) end
    end
    if hooksecurefunc then
        for _, method in ipairs({ "SetChecked", "SetEnabled" }) do
            if c[method] then hooksecurefunc(c, method, Draw) end
        end
    end
    if c.HookScript then c:HookScript("OnClick", Draw); c:HookScript("OnShow", Draw) end
    Draw()
    return Draw
end

-- every button and tick on a page, however deep; tiles, the close button and our own cards keep their look
function B.Polish(frame, depth)
    depth = depth or 0
    if not (frame and frame.GetChildren) then return end
    for _, child in ipairs({ frame:GetChildren() }) do
        if type(child) == "table" and child.GetObjectType then
            local kind = child:GetObjectType()
            if not child.boxerSkinned and not child.tile then
                if kind == "CheckButton" then
                    child.boxerSkinned = true
                    pcall(B.SwitchSkin, child)
                elseif kind == "Button" and child.GetText and child:GetText() and child:GetText() ~= "" then
                    child.boxerSkinned = true
                    pcall(B.GlassButton, child)
                end
            end
            if depth < 5 then B.Polish(child, depth + 1) end
        end
    end
end

function B.Who()
    return tostring(UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName() or "")
end
