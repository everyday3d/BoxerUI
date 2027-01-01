BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- The BoxerUI window, glass style: tabs across the top, a list of pages down the left, the page's switches on the right.
local ADDON, ns = ...
local B = ns.B
local win, rows = nil, {}
local W = 960
local HEAD = 64          -- the strip at the top of a page: its name and what it does
local SIDE = 192         -- the list of pages down the left
local TOPS = { { "general", "General" }, { "settings", "Settings" }, { "addons", "Add-ons" }, { "journal", "Journal" } }

-- what each part does, shown at the top of its page
local ABOUT = {
    pillbox = "Unit frames for you, your target, your pet and your party and raid, drawn as slim glass pills with a round portrait. Health, power, buffs and debuffs, an experience ring and the dispel and interrupt helpers are all built in.",
    bagtastic = "All your bags in one window, with search, sorting, categories, a junk seller and a bank window to match. Right-click uses an item as usual.",
    gabby = "A chat window of its own with tabs (General, Guild, Party, Trade), a channel box that remembers where you last spoke, and a copy button. Replaces the game's chat frames.",
    tipple = "Better tooltips: where an item drops, what a quest gives, what a spell does and who sells what, in the same glass style.",
    cubbyhole = "One button by the minimap that holds the minimap buttons of your other addons, so the edge of the map stays clear.",
    deepster = "A damage meter that sits in a tab of the chat window. It shows damage, healing and more, for this fight or overall, and live bars while you fight.",
    truenorth = "A compass bar and quest helper: arrows to your quest objectives, turn-in markers and a quest tracker in the same glass style.",
    skillbench = "A tradeskill planner and recipe finder: what you can make now, what to level next and what each recipe needs.",
    bragbook = "A little book of your best moments: biggest hits, boss kills, funny lines and maps of your runs, ready to share.",
    pallyative = "A blessings helper for paladins: pick a blessing per class and re-cast with one button.",
    lazyshaman = "A helper for shamans: totems and shields on one bar, with a reminder when one is missing.",
    lazyrider = "A riding helper: saves sets of mounts and picks the right one for where you are.",
    glassskin = "Gives the game's own windows (character, spellbook, bags, vendors, auction house) the same frosted glass look, in one accent colour.",
    heyo = "A whisper messenger: chat bubbles per person, contact photos, message effects and typing notices.",
}
local function About(m) return ABOUT[m.key] or m.info end

-- pages are named for what they do, not for the addon they come from
local NICE = {
    pillbox = "Unit frames", bagtastic = "Bags", gabby = "Chat", tipple = "Tooltips", cubbyhole = "Minimap buttons",
    deepster = "Damage meter", truenorth = "Compass & quests", skillbench = "Tradeskills", bragbook = "Bragging numbers",
    pallyative = "Paladin blessings", heyo = "Whispers", lazyshaman = "Shaman totems", lazyrider = "Riding set",
    extras = "Extras", glass = "Window look", questie = "Quest tracker",
}
local function Label(m) return NICE[m.key] or m.name end
B.ModuleLabel = Label

-- explanations for ticks whose label alone is short
local TIPS = {
    ["damage meter on"] = "Shows the damage meter as a tab in the chat window.",
    ["live bars while i fight"] = "A window of live bars over the Meter tab while you fight. It goes away when the fight ends.",
    ["start fresh in a new dungeon or raid"] = "Clears the meter when you zone into a new dungeon or raid, so the numbers are for that run.",
}

-- hovering over a switch says what it does: the label, what it is doing right now, and a line of explanation
local function Annotate(root, m)
    local seen = 0
    local function Label(box)
        local fs = box.Text or box.text or (box.GetName and box:GetName() and _G[box:GetName() .. "Text"])
        if not (fs and fs.GetText) then
            for _, r in ipairs({ box:GetRegions() }) do
                if r.GetObjectType and r:GetObjectType() == "FontString" and r:GetText() and r:GetText() ~= "" then fs = r; break end
            end
        end
        local t = fs and fs.GetText and fs:GetText()
        if type(t) == "string" and t ~= "" then return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    end
    local function Walk(f, depth)
        if depth > 7 or seen > 400 then return end
        for _, c in ipairs({ f:GetChildren() }) do
            seen = seen + 1
            if c.IsObjectType and c:IsObjectType("CheckButton") and not c.boxerTip then
                c.boxerTip = true
                c:HookScript("OnEnter", function(self)
                    local label = Label(self) or "Option"
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(label, 1, 0.82, 0.3, 1, true)
                    local extra = TIPS[label:lower()]
                    if extra then GameTooltip:AddLine(extra, 0.85, 0.9, 1, true) end
                    local on = self:GetChecked() and true or false
                    GameTooltip:AddLine(on and "On right now. Click to turn it off." or "Off right now. Click to turn it on.",
                        on and 0.4 or 0.9, on and 1 or 0.5, on and 0.5 or 0.5, true)
                    GameTooltip:AddLine("Part of " .. m.name .. ": " .. (m.info or ""), 0.6, 0.65, 0.7, true)
                    GameTooltip:Show()
                end)
                c:HookScript("OnLeave", function() GameTooltip:Hide() end)
            end
            Walk(c, depth + 1)
        end
    end
    pcall(Walk, root, 0)
end

-- hovering over anything you can click or tick says what it does
local function Tip(f, title, text)
    f:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 0.8, 0.85, 0.9, true) end
        GameTooltip:Show()
    end)
    f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
B.Tip = Tip

-- the picture for each page (media\tile_*.tga, drawn by tools\make_boxer_tiles.ps1)
local ICON = {
    pillbox = "units", gabby = "chat", heyo = "whisper", bagtastic = "bags", tipple = "tooltips", skillbench = "trades",
    deepster = "meter", pallyative = "paladin", lazyshaman = "totem", cubbyhole = "minimap", truenorth = "compass",
    lazyrider = "riding", bragbook = "brag", extras = "extras", glass = "look", bars = "bars", feat = "features",
    chars = "chars", parts = "parts",
}
local function Picture(name) return "Interface\\AddOns\\BoxerUI\\media\\tile_" .. name end

-- how far down a page's contents reach, so it can scroll that far
local function Reach(frame, depth, seen)
    local low
    local function Take(o)
        if type(o) ~= "table" or seen[o] then return end
        seen[o] = true
        if o.IsShown and o:IsShown() == false then return end
        local b = o.GetBottom and o:GetBottom()
        if type(b) == "number" and (not low or b < low) then low = b end
        if depth < 3 and not o.boxerClip and o.GetChildren then
            local deeper = Reach(o, depth + 1, seen)
            if deeper and (not low or deeper < low) then low = deeper end
        end
    end
    if frame.GetChildren then for _, c in ipairs({ frame:GetChildren() }) do Take(c) end end
    if frame.GetRegions then for _, r in ipairs({ frame:GetRegions() }) do Take(r) end end
    return low
end

local function Build()
    local w = CreateFrame("Frame", "BoxerUIWindow", UIParent, "BackdropTemplate")
    local H, TOP = 660, -114
    w:SetSize(W, H)
    w:SetPoint("CENTER")
    w:SetFrameStrata("DIALOG")
    w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag("LeftButton"); w:SetClampedToScreen(true)
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    w:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    w:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.96)
    w:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIWindow") end
    -- our own close button, inside the corner: a glass square that warms up under the mouse
    local close = CreateFrame("Button", nil, w)
    close.tile = true
    close:SetSize(24, 24); close:SetPoint("TOPRIGHT", -12, -12)
    if close.SetFrameLevel and w.GetFrameLevel then close:SetFrameLevel((tonumber(w:GetFrameLevel()) or 1) + 5) end
    local back = close:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints(); if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(back) end back:SetColorTexture(0, 0, 0, 0.45)
    local warm = close:CreateTexture(nil, "HIGHLIGHT")
    warm:SetAllPoints(); warm:SetColorTexture(0.9, 0.25, 0.25, 0.5)
    local cross = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cross:SetPoint("CENTER", 0, 0); cross:SetText("X")
    close:SetScript("OnClick", function() w:Hide() end)
    -- our own artwork: a banner across the top (the round icon, speed lines, paw prints, the dog), and a faint boxer face
    -- in the corner. Drawn by tools\make_boxer_banner.ps1.
    local banner = w:CreateTexture(nil, "BACKGROUND", nil, 1)
    banner:SetTexture("Interface\\AddOns\\BoxerUI\\media\\banner")
    banner:SetPoint("TOPLEFT", w, "TOPLEFT", 4, -4); banner:SetSize(W - 8, (W - 8) * 70 / 880)
    local mark = w:CreateTexture(nil, "BACKGROUND", nil, 1)
    mark:SetTexture("Interface\\AddOns\\BoxerUI\\media\\watermark")
    mark:SetSize(170, 170); mark:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -30, 14)
    mark:SetVertexColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.045)
    -- clear of the round face at the left of the banner, which grows with the window's width
    local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 98, -16)
    title:SetText("BoxerUI")
    title:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    -- the search box, on every page: typing in it goes to what it finds (Search.lua)
    local find = CreateFrame("EditBox", "BoxerUIFind", w, "InputBoxTemplate")
    find:SetSize(270, 20); find:SetPoint("TOPLEFT", 104, -46)
    find:SetAutoFocus(false)
    local ghost = find:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ghost:SetPoint("LEFT", 2, 0); ghost:SetText("Search settings, bags, quests, items...")
    local function Ghost() ghost:SetShown((find:GetText() or "") == "") end
    find:SetScript("OnTextChanged", function(_, typed) Ghost(); if B.SearchTyped then B.SearchTyped(typed) end end)
    find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    B.searchBox = find
    -- which version this is, and the newer one if another player has it: what is in it, before updating
    local version = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    version:SetPoint("BOTTOMLEFT", 18, 16)       -- quietly, under the list
    local news = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    news:SetSize(200, 22); news:SetPoint("TOPRIGHT", -200, -32)
    -- a green arrow that pulses while there is one
    local arrow = CreateFrame("Frame", nil, w)
    arrow:SetSize(22, 22); arrow:SetPoint("RIGHT", news, "LEFT", -6, 0)
    local tip = arrow:CreateTexture(nil, "OVERLAY")
    tip:SetTexture("Interface\\AddOns\\BoxerUI\\media\\uparrow"); tip:SetPoint("CENTER"); tip:SetSize(22, 22)
    local clock = 0
    arrow:SetScript("OnUpdate", function(_, dt)
        clock = clock + dt
        local beat = (math.sin(clock * 5) + 1) / 2
        tip:SetAlpha(0.45 + 0.55 * beat)
        tip:SetSize(20 + 6 * beat, 20 + 6 * beat)
    end)
    local function VersionText()
        local u = B.UpdateInfo and B.UpdateInfo()
        version:SetText("Version " .. (B.Version and B.Version() or "?"))
        news:SetShown(u ~= nil)
        arrow:SetShown(u ~= nil)
        if u then news:SetText(u.version .. " is out: see what's new") end
    end
    local OpenNews      -- set below, once the pages exist
    news:SetScript("OnClick", function() local u = B.UpdateInfo(); if u and OpenNews then OpenNews(u) end end)
    Tip(news, "A newer BoxerUI", "What is in it, as told by a guild or group member who has it. Get it on CurseForge, then restart the game.")
    B.UpdateOnChange = VersionText
    w:HookScript("OnShow", VersionText)
    VersionText()

    local page = CreateFrame("Frame", nil, w)
    page:SetPoint("TOPLEFT", w, "TOPLEFT", 14 + SIDE + 8, TOP); page:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -14, 12)
    -- the strip at the top of a page: its picture, its name and what it does
    local head = CreateFrame("Frame", nil, page)
    head:SetPoint("TOPLEFT", 0, 0); head:SetPoint("TOPRIGHT", 0, 0); head:SetHeight(HEAD - 8)
    head.icon = head:CreateTexture(nil, "ARTWORK")
    head.icon:SetSize(46, 46); head.icon:SetPoint("TOPLEFT", 4, -2)
    head.name = head:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    head.name:SetPoint("TOPLEFT", 60, -4)
    head.name:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    head.about = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    head.about:SetPoint("TOPLEFT", head.name, "BOTTOMLEFT", 0, -4)
    head.about:SetPoint("RIGHT", head, "RIGHT", -6, 0)
    head.about:SetJustifyH("LEFT"); head.about:SetJustifyV("TOP"); head.about:SetSpacing(2)
    head.line = head:CreateTexture(nil, "ARTWORK")
    head.line:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5); head.line:SetHeight(1)
    head.line:SetPoint("BOTTOMLEFT", 0, 0); head.line:SetPoint("BOTTOMRIGHT", 0, 0)
    local scroll = CreateFrame("ScrollFrame", "BoxerUIPageScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -HEAD); scroll:SetPoint("BOTTOMRIGHT", -26, 0)
    local body = CreateFrame("Frame", nil, scroll)
    local VIEW = H + TOP - 12 - HEAD
    body:SetSize(W - SIDE - 62, VIEW)
    scroll:SetScrollChild(body)
    body.boxerHost = true
    -- the bar down the side only when there is something further down
    local function Bar(needed)
        local bar = scroll.ScrollBar or _G.BoxerUIPageScrollScrollBar
        if type(bar) == "table" and bar.SetShown then bar:SetShown(needed) end
    end

    local tabs, active = {}, nil
    local pages, order = {}, {}       -- key -> page, and the pages in order
    local function Fit(frame, key)
        if not (C_Timer and C_Timer.After) then return end
        C_Timer.After(0.05, function()
            if active ~= key then return end
            local top, low = body:GetTop(), Reach(frame, 0, {})
            local h = VIEW
            if type(top) == "number" and type(low) == "number" then h = math.max(VIEW, top - low + 12) end
            body:SetHeight(h)
            Bar(h > VIEW + 1)
            if frame ~= body then frame:SetHeight(h) end
        end)
    end
    local ShowTab
    -- the tabs across the top, and under each its own list down the side
    local groups, tops, shownGroup = {}, {}, "general"
    local function Plate(b)
        local c = BoxerUIAccent
        b.tile = true       -- keeps the glass button skin off it
        b.fill = b:CreateTexture(nil, "BACKGROUND"); b.fill:SetAllPoints()
        b.fill:SetColorTexture(c[1], c[2], c[3], 0.18); b.fill:Hide()
        b.mark = b:CreateTexture(nil, "ARTWORK"); b.mark:SetColorTexture(c[1], c[2], c[3], 1); b.mark:Hide()
        local hover = b:CreateTexture(nil, "HIGHLIGHT"); hover:SetAllPoints(); hover:SetColorTexture(c[1], c[2], c[3], 0.1)
    end
    local function Art(p) return p.art and ("Interface\\Icons\\" .. p.art) or Picture(p.icon) end
    -- "3 of 5 switched on" beside each category
    local function Counts()
        for _, g in pairs(groups) do
            for _, b in ipairs(g.list) do
                local on, of
                if B.CategoryCount then on, of = B.CategoryCount(b.key) end
                b.count:SetText(on and string.format("%d/%d", on, of) or "")
            end
        end
    end
    local function Light()
        for key, t in pairs(tops) do
            local on = key == shownGroup
            t.fill:SetShown(on); t.mark:SetShown(on)
            if on then t.word:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
            else t.word:SetTextColor(0.72, 0.76, 0.82) end
        end
        for key, g in pairs(groups) do
            g.frame:SetShown(key == shownGroup)
            local at = pages[active] and pages[active].under or active       -- a page opened from another keeps that one lit
            for _, b in ipairs(g.list) do b.fill:SetShown(b.key == at); b.mark:SetShown(b.key == at) end
        end
        Counts()
    end
    B.CountsRefresh = Counts
    ShowTab = function(key)
        key = key or "home"
        if key == "feat" then key = "panels" end
        local p = pages[key]
        if not p then key, p = "home", pages.home end
        active = key
        if p.group then shownGroup = p.group end
        for k, other in pairs(pages) do if other.frame then other.frame:SetShown(k == key) end end
        for _, t in ipairs(tabs) do
            local panel = _G[t.m.options]
            if panel and t.m.key ~= key then panel:Hide() end
        end
        head.name:SetText(p.label); head.about:SetText(p.about or ""); head.icon:SetTexture(Art(p))
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
        body:SetHeight(VIEW)
        Bar(false)
        if p.m then
            local panel = _G[p.m.options]
            panel:SetParent(body); panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0); panel:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
            panel:SetHeight(VIEW)
            panel:Show()
            Annotate(panel, p.m)
            if w.Skin then w.Skin(panel) end
            if C_Timer and C_Timer.After then C_Timer.After(0.3, function() if active == key then Annotate(panel, p.m); Fit(panel, key); if w.Skin then w.Skin(panel) end end end) end
        else
            if B.FeaturesRefresh then B.FeaturesRefresh() end
            if p.refresh then p.refresh() end
            if key == "chars" or key == "parts" then B.Refresh() end
            Fit(p.frame, key)
        end
        if p.frame and w.Skin then w.Skin(p.frame) end
        Light()
    end
    function w.GoTab(m)
        if pages[m.key] then ShowTab(m.key); return true end
        return false
    end

    local function AddPage(p)
        pages[p.key] = p
        order[#order + 1] = p
        return p
    end
    local function Own(key, label, about, fill)
        local f = CreateFrame("Frame", nil, body)
        f:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0); f:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0); f:SetHeight(VIEW)
        f:Hide()
        if fill then fill(f) end
        return AddPage({ key = key, label = label, about = about, frame = f, icon = ICON[key] })
    end

    local home = Own("home", "Home", "The things you do, rather than set.").frame
    pages.home.group, pages.home.icon = "general", "features"
    for _, m in ipairs(B.MODULES) do
        if m.options and _G[m.options] and B.Loaded(m) then
            tabs[#tabs + 1] = { m = m }
            AddPage({ key = m.key, label = Label(m), about = About(m), m = m, icon = ICON[m.key] or "parts", group = "addons" })
        end
    end
    for _, c in ipairs(B.CATEGORIES or {}) do
        local f = Own(c.key, c.label, c.about, function(f) B.BuildCategory(c.key, f, Tip) end)
        f.group, f.art = "settings", c.icon
    end
    Own("bars", "Action bars", "Our own action bars: switch on the ones you want, and how many buttons each has.", function(f) if B.BuildBarsPage then B.BuildBarsPage(f, Tip) end end).group = "settings"
    -- the pages other files bring: quest prep, keys, run history, search, theme
    for _, extra in ipairs(B.pages or {}) do
        local f = Own(extra.key, extra.label, extra.about, function(f) extra.build(f, Tip) end)
        f.icon, f.refresh = extra.icon, extra.refresh
        -- search is reached by typing in the box, not from a list; a page may say which list it belongs to
        f.group = extra.group
        if not f.group then if extra.key == "theme" or extra.key == "credits" then f.group = "general" elseif extra.key ~= "search" then f.group = "journal" end end
    end

    -- what's new, opened from the home page (not on any list: Back returns there)
    local showNews
    local newsPage = Own("news", "What's new", "What changed in each version of BoxerUI.", function(f)
        if B.WhatsNewPage then
            showNews = B.WhatsNewPage(f, function() ShowTab("home") end, function()
                if scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
                if active == "news" then Fit(f, "news") end
            end)
        end
    end)
    newsPage.under, newsPage.art = "home", "INV_Misc_Note_01"
    OpenNews = function(which)
        if not showNews then return end
        ShowTab("news"); showNews(which)
        w.Skin(newsPage.frame)
    end

    -- which settings belong to this character alone
    local chosen = Own("chars", "Per character", "Settings that belong to this character alone.", function(chars)
        local note = chars:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        note:SetPoint("TOPLEFT", 6, -4)
        note:SetWidth(640); note:SetJustifyH("LEFT")
        note:SetText("On: this character keeps its own settings for it (the first time, a copy of what you have now). Off: it shares the account's settings. Takes a /reload.")
        w.perChar = {}
        -- your class, from the game's own class pictures
        local _, class
        if UnitClass then _, class = UnitClass("player") end
        local at = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if at then
            local face = chars:CreateTexture(nil, "OVERLAY")
            face:SetSize(30, 30); face:SetPoint("TOPRIGHT", -6, 0)
            face:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles"); face:SetTexCoord(unpack(at))
        end
        if B.Card then
            local card = B.Card(chars, 672, #B.SCOPES * 26 + 16)
            card:SetPoint("TOPLEFT", 0, -34)
            if card.SetFrameLevel and chars.GetFrameLevel then card:SetFrameLevel(math.max(0, (tonumber(chars:GetFrameLevel()) or 1))) end
        end
        for i, scope in ipairs(B.SCOPES) do
            local cb = CreateFrame("CheckButton", nil, chars, "UICheckButtonTemplate")
            cb:SetSize(24, 24)
            if EverydayKit and EverydayKit.Tick then EverydayKit.Tick(cb) end   -- a glass switch, not a tick box
            cb:SetPoint("TOPLEFT", 14, -42 - (i - 1) * 26)
            if cb.SetFrameLevel and chars.GetFrameLevel then cb:SetFrameLevel((tonumber(chars:GetFrameLevel()) or 1) + 3) end
            local label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:SetPoint("LEFT", cb, "RIGHT", 8, 0)
            label:SetText(scope.name)
            cb:SetScript("OnClick", function(self) B.SetPerChar(scope.key, self:GetChecked() and true or false) end)
            Tip(cb, scope.name, "On: this character keeps its own " .. scope.name .. " settings, starting as a copy of what you have now. Off: it shares the account's settings. Takes a /reload.")
            w.perChar[scope.key] = cb
        end
        local copy = CreateFrame("Button", nil, chars, "UIPanelButtonTemplate")
        copy:SetSize(230, 24); copy:SetPoint("TOPLEFT", 0, -34 - #B.SCOPES * 26 - 28)
        copy:SetText("Copy from another character...")
        copy:SetScript("OnClick", function(self)
            local list = B.CopySources()
            if #list == 0 then B.Print("no other character has its own settings yet"); return end
            if MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(self, function(_, root)
                    for _, name in ipairs(list) do root:CreateButton(name, function() B.CopyFromChar(name) end) end
                end)
            else
                B.Print("other characters: " .. table.concat(list, ", ") .. "  (/boxer char copy Name-Realm)")
            end
        end)
        Tip(copy, "Copy from another character", "Pick a character that has its own settings and give this one a copy, for the groups switched on above.")
        w.copyChar = copy
    end)
    chosen.group = "general"

    -- every part of the set: carried inside BoxerUI or not
    local parts = Own("parts", "Add-ons", "Which of our add-ons BoxerUI carries. A switch takes a /reload.", function(f)
        for i, m in ipairs(B.MODULES) do
            local card = B.Card and B.Card(f, 333, 62) or CreateFrame("Frame", nil, f)
            card:SetPoint("TOPLEFT", ((i - 1) % 2) * 339, -math.floor((i - 1) / 2) * 66)
            local art = card:CreateTexture(nil, "ARTWORK")
            art:SetSize(40, 40); art:SetPoint("LEFT", 9, 0); art:SetTexture(Picture(ICON[m.key] or "parts"))
            local name = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            name:SetPoint("TOPLEFT", 56, -9)
            name:SetText(Label(m))
            local info = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            info:SetPoint("TOPLEFT", 56, -27)
            info:SetWidth(170); info:SetJustifyH("LEFT"); info:SetJustifyV("TOP"); if info.SetMaxLines then info:SetMaxLines(2) end
            info:SetText(m.info)
            local open = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
            open:SetSize(94, 22)
            open:SetPoint("BOTTOMRIGHT", -8, 7)
            open:RegisterForClicks("AnyUp")
            open:SetScript("OnClick", function()
                -- the options are a page of this window; only a module with no options page of its own opens its own window
                if not w.GoTab(m) then B.Open(m) end
            end)
            Tip(open, m.name .. " options", "Shows " .. m.name .. "'s options. Greyed out while it is not installed or switched on.")
            local tick, state
            if m.built then
                tick = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
                tick:SetSize(24, 24)
                if EverydayKit and EverydayKit.Tick then EverydayKit.Tick(tick) end   -- a glass switch, not a tick box
                tick:SetPoint("TOPRIGHT", -12, -5)
                tick:SetScript("OnClick", function(self) B.SetEmbedded(m.key, self:GetChecked() and true or false) end)
                Tip(tick, "Built in: " .. m.name, "On: " .. m.name .. " runs inside BoxerUI, with the settings you already have. Off: it stays out of the way (this takes a /reload). If the separate addon is installed and enabled, that one is in charge and this does nothing.")
                state = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                state:SetPoint("RIGHT", tick, "LEFT", -8, 0)
            end
            -- pointing anywhere on the card says what the add-on is for, and where it stands
            if card.EnableMouse then
                card:EnableMouse(true)
                card:SetScript("OnEnter", function(self)
                    if not GameTooltip then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(Label(m), 1, 0.82, 0.3)
                    GameTooltip:AddLine(About(m), 0.85, 0.9, 1, true)
                    local stands = state and state:GetText()
                    if stands and stands ~= "" then GameTooltip:AddLine("Now: " .. stands, BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], true) end
                    GameTooltip:Show()
                end)
                card:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            end
            rows[i] = { m = m, open = open, name = name, tick = tick, state = state }
        end
    end)
    parts.group = "general"

    -- the tabs along the top, then each tab's list
    for i, spec in ipairs(TOPS) do
        local key = spec[1]
        local b = CreateFrame("Button", nil, w)
        b:SetSize(130, 26); b:SetPoint("TOPLEFT", 14 + (i - 1) * 134, -83)
        Plate(b)
        b.mark:SetPoint("BOTTOMLEFT"); b.mark:SetPoint("BOTTOMRIGHT"); b.mark:SetHeight(2)
        local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        t:SetPoint("CENTER"); t:SetText(spec[2])
        b.word = t
        b:SetScript("OnClick", function()
            for _, p in ipairs(order) do if p.group == key then ShowTab(p.key); return end end
        end)
        tops[key] = b
        local frame = CreateFrame("Frame", nil, w)
        frame:SetPoint("TOPLEFT", 14, TOP); frame:SetSize(SIDE, H + TOP - 12)
        frame:Hide()
        groups[key] = { frame = frame, list = {} }
    end
    local rule = w:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.35); rule:SetWidth(1)
    rule:SetPoint("TOPLEFT", w, "TOPLEFT", 14 + SIDE + 2, TOP); rule:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 14 + SIDE + 2, 12)
    for _, p in ipairs(order) do
        local g = groups[p.group or ""]
        if g then
            local b = CreateFrame("Button", nil, g.frame)
            b:SetSize(SIDE - 6, 29); b:SetPoint("TOPLEFT", 0, -#g.list * 30)
            b.key = p.key
            Plate(b)
            b.mark:SetPoint("TOPLEFT"); b.mark:SetPoint("BOTTOMLEFT"); b.mark:SetWidth(3)
            local art = b:CreateTexture(nil, "ARTWORK")
            art:SetSize(22, 22); art:SetPoint("LEFT", 8, 0); art:SetTexture(Art(p))
            local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            t:SetPoint("LEFT", 36, 0); t:SetText(p.label)
            b.count = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            b.count:SetPoint("RIGHT", -6, 0)
            b:SetScript("OnClick", function() ShowTab(p.key) end)
            Tip(b, p.label, p.about)
            g.list[#g.list + 1] = b
        end
    end

    -- on the home page: the few things that are done rather than set, each a card with what it does written on it
    local function Act(col, row, icon, label, run, what, hover)
        local c = BoxerUIAccent
        local b = CreateFrame("Button", nil, home)
        b.tile = true
        b:SetSize(343, 66); b:SetPoint("TOPLEFT", 2 + col * 351, -6 - row * 74)
        if not b.SetBackdrop and Mixin and BackdropTemplateMixin then Mixin(b, BackdropTemplateMixin) end
        if b.SetBackdrop then     -- rounded corners
            b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            b:SetBackdropColor(0.06 * BoxerUITint[1], 0.08 * BoxerUITint[2], 0.12 * BoxerUITint[3], 1)
            b:SetBackdropBorderColor(c[1], c[2], c[3], 0.5)
        end
        local glow = b:CreateTexture(nil, "HIGHLIGHT"); glow:SetPoint("TOPLEFT", 3, -3); glow:SetPoint("BOTTOMRIGHT", -3, 3); glow:SetColorTexture(c[1], c[2], c[3], 0.14)
        local art = b:CreateTexture(nil, "ARTWORK")
        art:SetSize(34, 34); art:SetPoint("LEFT", 14, 0); art:SetTexture("Interface\\Icons\\" .. icon)
        if art.SetTexCoord then art:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        local name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("TOPLEFT", 60, -10); name:SetText(label)
        local d = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        d:SetPoint("TOPLEFT", 60, -28); d:SetWidth(270); d:SetJustifyH("LEFT"); d:SetJustifyV("TOP"); d:SetText(what)
        b.SetText = function(_, t) name:SetText(t) end       -- some change what they say
        b:SetScript("OnClick", run)
        Tip(b, label, hover or what)
        return b
    end
    local layout = Act(0, 0, "INV_Misc_Wrench_01", "Layout mode", function() B.SetLayout(not B.DB().layout) end, "Unlock every frame that moves and drag it where you want it.", "Unlocks every frame that can be moved, so you can drag your unit frames, bars and panels where you want them. Click again to lock them.")
    local keys = Act(1, 0, "INV_Misc_Key_03", "Quick keybind", function() B.SetKeyBind(not B.KeyBindOn()) end, "Point at a button and press a key. Esc elsewhere finishes.", "Point at an action button and press a key to put it there. Esc over a button clears its keys. Esc elsewhere finishes.")
    Act(0, 1, "INV_Misc_Note_01", "What's new", function() OpenNews(1) end, "What changed in this version of BoxerUI.", "Opens the list of what is new, changed and fixed in the version you have.")
    Act(1, 1, "INV_Misc_Map_01", "Tour", function() if B.Welcome then B.Welcome() end end, "A short walk round: each part is pointed out on your screen.", "Shows the welcome tour again, one part at a time. Close it whenever you like.")
    Act(0, 2, "INV_Misc_Gem_Variety_01", "Give them one look", function() B.Setup() end, "The same glass look for every part that has a look of its own.", "Sets chat, bags, unit frames and the rest to the same glass style. Safe to press again.")
    Act(1, 2, "INV_Misc_Gear_01", "Fit modules in the panels", function() B.Print("docked: " .. table.concat(B.DockAll(), ", ")) end, "Moves chat, the quest tracker and the rest back into their panels.", "Handy if something has wandered off: every part that can sit in a panel is put back in it.")
    local armed = false
    local restore = Act(0, 3, "INV_Misc_Book_09", "Put my old settings back", function(self)
        if not B.HasBackup("original") then B.Print("there is no copy to put back"); return end
        if not armed then armed = true; self:SetText("Click again to restore"); return end
        armed = false; self:SetText("Put my old settings back"); B.RestoreBackup("original")
    end, "As they were before BoxerUI first ran. Click twice, then /reload.", "Puts back the settings your add-ons had before BoxerUI first ran. Click twice to confirm, then /reload.")
    restore:SetScript("OnHide", function(self) armed = false; self:SetText("Put my old settings back") end)
    Act(1, 3, "Spell_Nature_Sleep", "Turn BoxerUI off", function() if B.OffWindow then B.OffWindow() end end, "Switches it off and gives back your separate add-ons.", "You tick which of your own add-ons to switch back on. /boxer off does the same.")
    -- the writing in the chat window: smaller / larger
    local csLabel = home:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    csLabel:SetPoint("TOPLEFT", 8, -312)
    local function CsText() csLabel:SetText("Chat text size: " .. B.ChatTextSize()) end
    local csDown = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    csDown:SetSize(26, 22); csDown:SetPoint("LEFT", csLabel, "RIGHT", 12, 0); csDown:SetText("-")
    csDown:SetScript("OnClick", function() B.ChatTextSize(B.ChatTextSize() - 1); CsText() end)
    local csUp = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    csUp:SetSize(26, 22); csUp:SetPoint("LEFT", csDown, "RIGHT", 4, 0); csUp:SetText("+")
    csUp:SetScript("OnClick", function() B.ChatTextSize(B.ChatTextSize() + 1); CsText() end)
    CsText()
    Tip(csDown, "Smaller chat text", "Makes the writing in the chat window smaller.")
    Tip(csUp, "Larger chat text", "Makes the writing in the chat window larger. It stays inside its panel.")
    home:HookScript("OnShow", CsText)

    w.ShowTab, w.tabs, w.keys, w.layout, w.pages = ShowTab, tabs, keys, layout, pages
    -- one glass style for every button and switch, ours and the modules'
    w.Skin = function(f) if B.Polish then pcall(B.Polish, f) end end
    w.Skin(home); w.Skin(head)
    ShowTab("home")
    w:Hide()
    return w
end
function B.Refresh()
    if not win then return end
    for _, r in ipairs(rows) do
        local on = B.Loaded(r.m)
        r.open:SetText(on and "Options" or "Not installed")
        r.open:SetEnabled(on and r.m.slash ~= nil)
        if r.tick then
            r.tick:SetChecked(B.EmbedOn(r.m.key))
            local word = B.standalone[r.m.key] and "separate addon in charge" or (B.embedded[r.m.key] and "built in" or (B.EmbedOn(r.m.key) and "built in after /reload" or "built in: off"))
            r.state:SetText(word)
            if not B.ClassOK(r.m.key) then
                r.tick:SetChecked(false); r.tick:SetEnabled(false)
                r.state:SetText("only for " .. B.CLASS_ONLY[r.m.key][2])
                r.open:SetText("Not for you"); r.open:SetEnabled(false)
            else r.tick:SetEnabled(true) end
            if r.m.key == "deepster" and B.detailsCarries then
                r.state:SetText(B.ModuleStandalone("Details") and "Details has the job" or "Details is unticked")
            end
        end
        if r.name.SetTextColor then if on then r.name:SetTextColor(0.55, 0.95, 0.6) else r.name:SetTextColor(0.7, 0.35, 0.35) end end
    end
    if B.FeaturesRefresh then B.FeaturesRefresh() end
    win.keys:SetText(B.KeyBindOn() and "Quick keybind: ON (Esc to finish)" or "Quick keybind")
    for key, cb in pairs(win.perChar or {}) do cb:SetChecked(B.IsPerChar(key)) end
    win.layout:SetText(B.DB().layout and "Layout mode: ON (lock again)" or "Layout mode: move the frames")
end
function B.Toggle()
    win = win or Build()
    if win:IsShown() then win:Hide() else win:Show(); B.Refresh() end
end
