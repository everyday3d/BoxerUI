BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's welcome tour and screen setup: glass cards with switches and choices, one at a time, with a glowing outline
-- round the part being talked about. A first run opens the setup; /boxer welcome opens the tour; after an update that
-- brought something new, a short tour of just that. The cards themselves are in TourCards.lua.
local ADDON, ns = ...
local B = ns.B

local teal = BoxerUIAccent
local gold = { 0.96, 0.78, 0.38 }
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"

local card, deck, index, spot, since
local moving, reload = false, false

-- versions, newest wins
local function Newer(a, b)
    local x, y = {}, {}
    for n in tostring(a or ""):gmatch("%d+") do x[#x + 1] = tonumber(n) end
    for n in tostring(b or ""):gmatch("%d+") do y[#y + 1] = tonumber(n) end
    for i = 1, math.max(#x, #y) do
        if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
    end
    return false
end
local function IsNew(c, after)
    if c.since and Newer(c.since, after) then return true end
    for _, r in ipairs(c.rows or {}) do if r.since and Newer(r.since, after) then return true end end
    return false
end
local function Has(t) if not t.has then return true end local ok, v = pcall(t.has); return ok and v and true or false end

local function Find(list, key) for _, c in ipairs(list or {}) do if c.key == key then return c end end end

-- the cards of one walk: "full", "short", "new" (since a version) or "setup"
function B.TourDeck(kind, after)
    local out = {}
    for _, c in ipairs(kind == "setup" and B.SETUP or B.TOUR) do
        if Has(c) then
            if kind == "setup" or kind == "full" or (kind == "short" and c.short) then out[#out + 1] = c
            elseif kind == "new" and c.key ~= "walk" and c.key ~= "done" and IsNew(c, after) then out[#out + 1] = c end
        end
    end
    return out
end
local function Fighting()
    if InCombatLockdown and InCombatLockdown() then
        if B.Print then B.Print("after the fight: settings only change out of combat") end
        return true
    end
    return false
end

local function Spotlight(target)
    if not spot then
        spot = CreateFrame("Frame", nil, UIParent)
        spot:SetFrameStrata("TOOLTIP")
        spot.edges = {}
        for i = 1, 4 do
            local t = spot:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(teal[1], teal[2], teal[3], 1)
            spot.edges[i] = t
        end
        local e = spot.edges
        e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(3)
        e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(3)
        e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(3)
        e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(3)
        spot.glow = spot:CreateTexture(nil, "BACKGROUND")
        spot.glow:SetAllPoints(); spot.glow:SetColorTexture(teal[1], teal[2], teal[3], 0.12)
        spot.t = 0
        spot:SetScript("OnUpdate", function(self, el)
            self.t = self.t + el
            self:SetAlpha(0.55 + 0.45 * math.sin(self.t * 4))
        end)
    end
    spot:ClearAllPoints()
    if target then
        spot:SetPoint("TOPLEFT", target, "TOPLEFT", -5, 5)
        spot:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 5, -5)
        spot:Show()
    else
        spot:Hide()
    end
end

---------------------------------------------------------------------------------- the glass pieces: everything is placed by its top left corner on a card 512 wide and 512 tall
--------------------------------------------------------------------------------
local function Tex(parent, name, layer, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
    if name then t:SetTexture(MEDIA .. name) end
    return t
end
local function Place(o, x, y, w, h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
    if w then o:SetSize(w, h) end
end
local function Words(parent, size, flags)
    local f = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "")
    f:SetShadowOffset(1, -2); f:SetShadowColor(0, 0, 0, 0.7)
    return f
end

-- a pill in three slices, so its ends stay round at any width
local function Slices(b, name, layer, sub)
    local s = {}
    for i = 1, 3 do s[i] = Tex(b, name, layer, sub) end
    s[1]:SetTexCoord(0, 0.125, 0, 1); s[2]:SetTexCoord(0.125, 0.875, 0, 1); s[3]:SetTexCoord(0.875, 1, 0, 1)
    return s
end
local function Fit(s, b, w, h)
    local m, tall = h * 4 / 56, h * 64 / 56
    local cap = tall / 2
    for _, t in ipairs(s) do t:ClearAllPoints() end
    s[1]:SetPoint("TOPLEFT", b, "TOPLEFT", -m, m); s[1]:SetSize(cap, tall)
    s[3]:SetPoint("TOPRIGHT", b, "TOPRIGHT", m, m); s[3]:SetSize(cap, tall)
    s[2]:SetPoint("TOPLEFT", s[1], "TOPRIGHT"); s[2]:SetPoint("BOTTOMRIGHT", s[3], "BOTTOMLEFT")
end
local function Tint(s, r, g, b, a) for _, t in ipairs(s) do t:SetVertexColor(r, g, b, a) end end

local function Pill(parent)
    local b = CreateFrame("Button", nil, parent)
    b.tile = true          -- keeps the other button skin off it
    b.back = Slices(b, "tour_pill", "BACKGROUND")
    b.rim = Slices(b, "tour_pillrim", "BORDER")
    b.text = Words(b, 18)
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetPoint("TOPLEFT", 8, -4); hover:SetPoint("BOTTOMRIGHT", -8, 4); hover:SetColorTexture(1, 1, 1, 0.08)
    b.Look = function(self, x, y, w, h, words, kind, size)
        Place(self, x, y, w, h)
        Fit(self.back, self, w, h); Fit(self.rim, self, w, h)
        if kind == "gold" then
            Tint(self.back, gold[1], gold[2], gold[3], 0.95); Tint(self.rim, gold[1], gold[2], gold[3], 0.8)
            self.text:SetTextColor(0.16, 0.1, 0.01); self.text:SetShadowColor(0, 0, 0, 0)
        else
            local on = kind == "on"
            if on then
                Tint(self.back, teal[1] * 0.75, teal[2] * 0.75, teal[3] * 0.75, 0.8); Tint(self.rim, teal[1], teal[2], teal[3], 1)
            else
                Tint(self.back, 0.3, 0.38, 0.5, 0.75); Tint(self.rim, 0.6, 0.7, 0.82, 0.45)
            end
            self.text:SetTextColor(0.93, 0.98, 0.98); self.text:SetShadowColor(0, 0, 0, 0.7)
        end
        self.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 18, "")
        self.text:SetText(words)
        self:Show()
    end
    return b
end

local Render

function B.TourReload() reload = true end
-- leaving a card puts the frames it unlocked back
local function StopMoving()
    if not moving then return end
    moving = false
    if not (InCombatLockdown and InCombatLockdown()) then B.SetLayout(false) end
end

local function Switch(i)
    local r = CreateFrame("Button", nil, card)
    r.tile = true
    r.label = Words(r, 19)
    r.label:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.track = Tex(r, "tour_on", "ARTWORK")
    r.track:SetSize(68, 34); r.track:SetPoint("CENTER", r, "RIGHT", -31, 0)
    r.knob = Tex(r, "tour_knob", "OVERLAY")
    r.knob:SetSize(30, 30)
    r.badge = Words(r, 12, "OUTLINE")
    -- above the label, not after it: a long label leaves no room before the switch
    r.badge:SetPoint("BOTTOMLEFT", r.label, "TOPLEFT", 0, -1);r.badge:SetTextColor(gold[1], gold[2], gold[3]); r.badge:SetText("NEW")
    r.Draw = function(self, on)
        self.track:SetTexture(MEDIA .. (on and "tour_on" or "tour_off"))
        if on then self.track:SetVertexColor(teal[1], teal[2], teal[3], 1) else self.track:SetVertexColor(1, 1, 1, 1) end
        self.knob:ClearAllPoints()
        self.knob:SetPoint("CENTER", self, "RIGHT", on and -14 or -48, 0)
    end
    r:SetScript("OnClick", function(self)
        local row = self.row
        if not row or Fighting() then return end
        local ok, on = pcall(row.get)
        row.set(not (ok and on))
        if row.reload then reload = true end
        Render()
    end)
    return r
end

-- a little picture of the screen: where the panels and the map go
local SHOTS = {
    map = { { { 5, 66, 34, 14 }, { 85, 66, 34, 14 }, { 96, 8, 20 } }, { { 5, 66, 34, 14 }, { 85, 66, 34, 14 }, { 94, 56, 20 } },
            { { 5, 66, 34, 14 }, { 85, 66, 34, 14 }, { 52, 56, 20 } } },
    layout = { { { 5, 66, 36, 14 }, { 83, 66, 36, 14 }, { 44, 72, 36, 8 }, { 8, 8, 30, 10 } }, { { 5, 72, 28, 8 }, { 36, 72, 28, 8 }, { 94, 8, 22, 22 } },
               { { 36, 42, 52, 22 }, { 5, 66, 24, 14 }, { 95, 66, 24, 14 }, { 44, 74, 36, 7 } } },
}
local function Screen()
    local s = CreateFrame("Button", nil, card)
    s.tile = true
    s:SetSize(124, 90)
    s.back = Tex(s, "tour_screen", "BACKGROUND"); s.back:SetPoint("TOPLEFT", -4, 4); s.back:SetPoint("BOTTOMRIGHT", 4, -4)
    s.rim = Tex(s, "tour_screenrim", "BORDER"); s.rim:SetPoint("TOPLEFT", -4, 4); s.rim:SetPoint("BOTTOMRIGHT", 4, -4)
    s.bits = {}
    for i = 1, 4 do s.bits[i] = Tex(s, nil, "ARTWORK") end
    s.name = Words(s, 15)
    s.name:SetPoint("TOP", s, "BOTTOM", 0, -5)
    s.Draw = function(self, shot, on)
        for i, t in ipairs(self.bits) do
            local b = shot[i]
            if not b then t:Hide() else
                t:ClearAllPoints(); t:SetPoint("TOPLEFT", self, "TOPLEFT", b[1], -b[2])
                if b[4] then t:SetColorTexture(0.55, 0.85, 0.87, 0.5); t:SetSize(b[3], b[4])
                else t:SetTexture(MEDIA .. "tour_orb"); t:SetVertexColor(gold[1], gold[2], gold[3], 1); t:SetSize(b[3], b[3]) end
                t:Show()
            end
        end
        if on then self.rim:SetVertexColor(teal[1], teal[2], teal[3], 1) else self.rim:SetVertexColor(0.55, 0.65, 0.75, 0.4) end
    end
    return s
end

local function Build()
    card = CreateFrame("Frame", "BoxerUIWelcome", UIParent)
    card:Hide()          -- a new frame counts as shown already: without this the first opening never tells the panels to stay up
    card:SetSize(512, 512)
    card:SetScale(0.9)
    card:SetPoint("CENTER", 0, 60)
    card:SetFrameStrata("FULLSCREEN_DIALOG")
    card:SetClampedToScreen(true)
    card:EnableMouse(true); card:SetMovable(true); card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart", function(self) self:StartMoving() end)
    card:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIWelcome") end
    card:SetScript("OnShow", function() B.touring = true end)
    card:SetScript("OnHide", function()
        B.touring = nil
        if spot then spot:Hide() end
        StopMoving()
    end)

    card.glass = Tex(card, "tour_card", "BACKGROUND", 0); card.glass:SetAllPoints()
    card.pane = Tex(card, "tour_pane", "BACKGROUND", 1); card.pane:SetAllPoints()
    card.rim = Tex(card, "tour_rim", "BACKGROUND", 2); card.rim:SetAllPoints()
    -- the dog in a glowing ring
    card.icon = Tex(card, "icon", "ARTWORK"); Place(card.icon, 14, 16, 84, 84)
    card.ring = Tex(card, "tour_ring", "OVERLAY"); Place(card.ring, 8, 10, 96, 96)
    card.title = Words(card, 28); card.title:SetPoint("TOP", card, "TOP", 20, -44); card.title:SetTextColor(1, 0.84, 0.47)
    card.count = Words(card, 14); card.count:SetPoint("TOPRIGHT", card, "TOPRIGHT", -34, -82)
    card.line = Tex(card, nil, "ARTWORK"); Place(card.line, 130, 79, 260, 1)
    card.woof = Words(card, 18); card.woof:SetPoint("TOP", card, "TOP", 0, -126); card.woof:SetWidth(400)
    card.where = Words(card, 13); card.where:SetPoint("TOP", card, "TOP", 0, -386); card.where:SetWidth(400)
    card.where:SetTextColor(0.62, 0.72, 0.8)
    card.note = Words(card, 12); card.note:SetPoint("TOP", card, "BOTTOM", 0, 14); card.note:SetTextColor(gold[1], gold[2], gold[3])

    card.close = Pill(card); card.close:Look(446, 38, 30, 26, "x", nil, 14)
    card.close:SetScript("OnClick", function() card:Hide() end)

    card.paws = {}
    for i = 1, 5 do
        card.paws[i] = Tex(card, "paw", "ARTWORK")
        Place(card.paws[i], 176 + 36 * (i - 1), 412, 22, 22)
    end

    card.back = Pill(card)
    card.back:SetScript("OnClick", function() if index > 1 then StopMoving(); index = index - 1; Render() end end)
    card.next = Pill(card)
    card.next:SetScript("OnClick", function()
        if index >= #deck then card:Hide() else StopMoving(); index = index + 1; Render() end
    end)
    card.mid = Pill(card)
    card.mid:SetScript("OnClick", function(self) if self.run then self.run() end end)

    card.rows, card.picks, card.screens, card.gems, card.wide = {}, {}, {}, {}, {}
    for i = 1, 4 do card.rows[i] = Switch(i) end
    for i = 1, 3 do
        card.picks[i] = Pill(card)
        card.screens[i] = Screen()
        card.wide[i] = Pill(card)
    end
    for i = 1, 5 do
        local g = CreateFrame("Button", nil, card)
        g.tile = true; g:SetSize(58, 58)
        g.orb = Tex(g, "tour_orb", "ARTWORK"); g.orb:SetAllPoints()
        g.ring = Tex(g, "tour_ring", "OVERLAY"); g.ring:SetPoint("TOPLEFT", -6, 6); g.ring:SetPoint("BOTTOMRIGHT", 6, -6)
        g.name = Words(g, 15); g.name:SetPoint("TOP", g, "BOTTOM", 0, -8)
        card.gems[i] = g
    end
    card.stone = Tex(card, "death_stone", "ARTWORK"); Place(card.stone, 176, 112, 160, 180)
    card.medal = Tex(card, "tour_orb", "ARTWORK"); Place(card.medal, 186, 176, 140, 140); card.medal:SetVertexColor(gold[1], gold[2], gold[3], 1)
    card.medalPaw = Tex(card, "paw", "OVERLAY"); Place(card.medalPaw, 224, 214, 64, 64)
end

-- the walks offered on the first card
local function Walk(kind)
    local list
    if kind == "new" then
        -- everything that carries a version of its own
        list = B.TourDeck("new", "0")
        list[#list + 1] = Find(B.TOUR, "done")
    else
        list = B.TourDeck(kind)
        if kind ~= "setup" then table.remove(list, 1) end          -- not the walk card again
    end
    deck, index = list, 1
    Render()
end

Render = function()
    local c = deck and deck[index]
    if not (card and c) then return end
    local setup = Find(B.SETUP, c.key) == c
    for _, list in ipairs({ card.rows, card.picks, card.screens, card.gems, card.wide }) do
        for _, o in ipairs(list) do o:Hide() end
    end
    card.stone:Hide(); card.medal:Hide(); card.medalPaw:Hide()
    card.rim:SetVertexColor(teal[1], teal[2], teal[3], 1); card.ring:SetVertexColor(teal[1], teal[2], teal[3], 1)
    card.line:SetColorTexture(teal[1], teal[2], teal[3], 0.55)
    card.title:SetText(c.title)
    card.count:SetText((setup and "Setup " or "") .. index .. " / " .. #deck); card.count:SetTextColor(teal[1], teal[2], teal[3])
    card.woof:SetText(c.line or ""); card.woof:SetTextColor(teal[1], teal[2], teal[3])
    card.where:SetText(c.where or "")
    card.note:SetText(reload and "A change needs a reload: it is offered at the end." or "")

    local y = 196
    -- choices
    local picks = c.picks
    if picks and Has(picks) then
        local ok, at = pcall(picks.get)
        at = ok and at or 0
        if c.art == "map" or c.art == "layout" then
            for i, name in ipairs(picks.names) do
                local s = card.screens[i]
                Place(s, 56 + 138 * (i - 1), 164)
                s:Draw(SHOTS[c.art][i], i == at)
                s.name:SetText(name)
                s:SetScript("OnClick", function() if not Fighting() then picks.set(i); Render() end end)
                s:Show()
            end
            y = 292
        else
            local n = #picks.names
            local w = n == 2 and 188 or 124
            for i, name in ipairs(picks.names) do
                local p = card.picks[i]
                p:Look((n == 2 and 63 or 60) + (w + 10) * (i - 1), 174, w, 44, name, i == at and "on" or nil, #name > 10 and 14 or 17)
                p:SetScript("OnClick", function() if not Fighting() then picks.set(i); Render() end end)
            end
            y = 242
        end
    end
    if c.art == "gems" then
        local key = B.ThemeKey and B.ThemeKey() or "teal"
        for i, t in ipairs(B.THEMES or {}) do
            local g = card.gems[i]
            if not g then break end
            Place(g, 62 + 82 * (i - 1), 196)
            g.orb:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
            g.ring:SetShown(t.key == key)
            g.name:SetText((t.name:gsub("^Glass teal$", "Teal")))
            g:SetScript("OnClick", function()
                B.SetTheme(t.key)
                reload = not B.ThemeShown or B.ThemeShown() ~= t.key or reload
                Render()
            end)
            g:Show()
        end
    elseif c.art == "walk" or c.art == "start" then
        local choices = c.art == "start"
            and { { "Quick setup", function() index = 2; Render() end }, { "Step by step", function() Walk("full") end },
                  { "Keep what I have", function() card:Hide() end } }
            or { { "Just what's new", function() Walk("new") end }, { "Short walk", function() Walk("short") end },
                 { "The whole park", function() Walk("full") end } }
        for i, choice in ipairs(choices) do
            local p = card.wide[i]
            p:Look(86, 180 + 64 * (i - 1), 340, 48, choice[1], i == 1 and "on" or nil, 20)
            p:SetScript("OnClick", choice[2])
        end
    elseif c.art == "tomb" then
        card.stone:Show()
        y = 306
    elseif c.art == "tag" then
        card.medal:Show(); card.medalPaw:Show()
    end

    -- switches
    local n = 0
    for _, row in ipairs(c.rows or {}) do
        if Has(row) and n < #card.rows then
            local ok, on = pcall(row.get)
            if ok then
                n = n + 1
                local r = card.rows[n]
                r.row = row
                Place(r, 64, y + 46 * (n - 1), 386, 30)
                r.label:SetText(row.label)
                r.badge:SetShown(since ~= nil and IsNew({ since = row.since or c.since }, since))
                r:Draw(on and true or false)
                r:Show()
            end
        end
    end

    local lit = math.ceil(index * 5 / #deck)
    for i, p in ipairs(card.paws) do
        p:SetVertexColor(teal[1], teal[2], teal[3], i <= lit and 1 or 0.22)
    end

    if index > 1 then card.back:Look(44, 440, 118, 40, "< Back", nil, 17) else card.back:Hide() end
    card.next:Look(350, 440, 118, 40, index == #deck and "Finish" or "Next >", "gold", 17)

    -- the middle button: reload at the end, else show it, move it, or the setup
    local mid
    if index == #deck and reload then mid = { "Reload now", function() if not Fighting() and ReloadUI then ReloadUI() end end }
    elseif c.show then mid = c.show
    elseif c.move then
        mid = { moving and "Done moving" or "Move it", function()
            if Fighting() then return end
            moving = not moving
            B.SetLayout(moving)
            Render()
        end }
    elseif c.art == "walk" then mid = { "Set up screen", function() B.QuickSetup() end }
    elseif c.key == "done" and since then mid = { "All changes", function() card:Hide(); if B.WhatsNew then B.WhatsNew(1) end end }
    end
    if mid then
        card.mid.run = mid[2]
        card.mid:Look(184, 440, 144, 40, mid[1], mid[1] == "Reload now" and "on" or nil, 16)
    else
        card.mid:Hide()
    end

    Spotlight(c.target and c.target() or nil)
    if c.key == "done" and not setup and B.TagAdd then pcall(B.TagAdd, "tours", 1) end
end

local function Open(list, at)
    if not card then Build() end
    deck = list
    index = math.max(1, math.min(#list, tonumber(at) or 1))
    Render()
    card:Show()
end

function B.Welcome(step)
    since = nil
    Open(B.TourDeck("full"), step)
end

function B.QuickSetup()
    since = nil
    Open(B.TourDeck("setup"), 1)
end

-- after an update: only what is new since the version last seen. false when there is nothing to walk through
function B.NewsTour(after)
    if B.DB().newsTour == false or not after then return false end
    local list = B.TourDeck("new", after)
    if #list == 0 then return false end
    list[#list + 1] = Find(B.TOUR, "done")
    local function Go()
        since = after
        Open(list, 1)
    end
    if C_Timer and C_Timer.After then C_Timer.After(6, function() B.WhenSafe(Go) end) else B.WhenSafe(Go) end
    return true
end

-- never pops up over a fight: waits for it to end
function B.WhenSafe(fn)
    if not (InCombatLockdown and InCombatLockdown()) then return fn() end
    local wait = CreateFrame("Frame")
    wait:RegisterEvent("PLAYER_REGEN_ENABLED")
    wait:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); fn() end)
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local d = B.DB()
    if not d.welcomeSeen then
        d.welcomeSeen = true
        B.firstRun = true          -- WhatsNew.lua leaves this login alone
        if C_Timer and C_Timer.After then C_Timer.After(5, function() B.WhenSafe(B.QuickSetup) end) end
    end
end)
