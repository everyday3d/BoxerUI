-- The BoxerUI window: one row for every module, glass style.
local ADDON, ns = ...
local B = ns.B
local win, rows = nil, {}
local ROW, W = 34, 880
local SIDE = 190           -- the list of sections down the left
local HEAD = 80          -- the strip at the top of a module's page: its name and what it does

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

-- sections are named for what they do, not for the addon they come from, and grouped down the left
local NICE = {
    pillbox = { "Unit frames", "Screen" }, bagtastic = { "Bags", "Items & crafting" }, gabby = { "Chat", "Chat & people" },
    tipple = { "Tooltips", "Items & crafting" }, cubbyhole = { "Minimap buttons", "Map & world" }, deepster = { "Damage meter", "Combat" },
    truenorth = { "Compass & quests", "Map & world" }, skillbench = { "Tradeskills", "Items & crafting" },
    bragbook = { "Bragging numbers", "More" }, pallyative = { "Paladin blessings", "Combat" }, heyo = { "Whispers", "Chat & people" },
    lazyshaman = { "Shaman totems", "Combat" }, lazyrider = { "Riding set", "Map & world" }, extras = { "Extras", "More" },
    glass = { "Window look", "Look & layout" }, questie = { "Quest tracker", "Map & world" },
}
local GROUP_ORDER = { "Start", "Look & layout", "Screen", "Chat & people", "Items & crafting", "Combat", "Map & world", "More" }
local function Label(m) return NICE[m.key] and NICE[m.key][1] or m.name end
B.ModuleLabel = Label

-- explanations for ticks whose label alone is short
local TIPS = {
    ["damage meter on"] = "Shows the damage meter as a tab in the chat window.",
    ["live bars while i fight"] = "A window of live bars over the Meter tab while you fight. It goes away when the fight ends.",
    ["start fresh in a new dungeon or raid"] = "Clears the meter when you zone into a new dungeon or raid, so the numbers are for that run.",
}

-- hovering over a tick says what it does: the label, what it is doing right now, and a line of explanation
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

local function Build()
    local w = CreateFrame("Frame", "BoxerUIWindow", UIParent, "BackdropTemplate")
    local home = CreateFrame("Frame", nil, w)
    -- the home page sits to the right of the list of sections (a place of its own, or nothing hung from it would be drawn)
    home:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE - 10, 0)
    home:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
    -- how many rows the tabs take: Home, every module with an options page, Characters
    local labels = { "Home" }
    for _, mm in ipairs(B.MODULES) do if mm.options and _G[mm.options] and B.Loaded(mm) then labels[#labels + 1] = mm.name end end
    labels[#labels + 1] = "Characters"
    local tabRows, used = 1, 0
    for _, l in ipairs(labels) do
        local tw = #l * 7 + 22 + 4
        if used + tw > W - 36 then tabRows = tabRows + 1; used = 0 end
        used = used + tw
    end
    local TOP = -82
    w:SetSize(W, 358 + #B.MODULES * ROW + (-TOP - 86))
    w:SetPoint("CENTER")
    w:SetFrameStrata("DIALOG")
    w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag("LeftButton"); w:SetClampedToScreen(true)
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    w:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    w:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
    w:SetBackdropBorderColor(0.31, 0.82, 0.77, 1)
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIWindow") end
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    -- our own artwork: a banner across the top (the round icon, speed lines, paw prints, two gloves meeting), and a faint glove
    -- in the corner. Drawn by tools\make_boxer_banner.ps1.
    local banner = w:CreateTexture(nil, "BACKGROUND", nil, 1)
    banner:SetTexture("Interface\\AddOns\\BoxerUI\\media\\banner")
    banner:SetPoint("TOPLEFT", w, "TOPLEFT", 4, -4); banner:SetSize(W - 8, (W - 8) * 70 / 880)
    local mark = w:CreateTexture(nil, "BACKGROUND", nil, 1)
    mark:SetTexture("Interface\\AddOns\\BoxerUI\\media\\watermark")
    mark:SetSize(230, 230); mark:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -16, 16)
    mark:SetVertexColor(0.31, 0.82, 0.77, 0.07)
    local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 78, -14)
    title:SetText("BoxerUI")
    local sub = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", 78, -42)
    sub:SetText("Everything in one place, grouped by what it does. Pick a section on the left.")
    for i, m in ipairs(B.MODULES) do
        local y = TOP - (i - 1) * ROW
        local name = home:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("TOPLEFT", 18, y - 6)
        name:SetText(Label(m))
        local info = home:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        info:SetPoint("TOPLEFT", 150, y - 8)
        info:SetText(m.info)
        local open = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
        open:SetSize(90, 22)
        open:SetPoint("TOPRIGHT", -18, y - 2)
        open:RegisterForClicks("AnyUp")
        open:SetScript("OnClick", function()
            -- the options are on a tab inside this window; only a module with no options page of its own opens its own window
            if not (w.GoTab and w.GoTab(m)) then B.Open(m) end
        end)
        Tip(open, m.name .. " options", "Shows " .. m.name .. "'s options here, in this window. Greyed out while it is not installed or switched on.")
        -- built-in modules: a tick to carry it inside BoxerUI (takes a /reload), and a word on who is in charge
        local tick, state
        if m.built then
            tick = CreateFrame("CheckButton", nil, home, "UICheckButtonTemplate")
            tick:SetSize(22, 22)
            tick:SetPoint("TOPRIGHT", -118, y - 2)
            tick:SetScript("OnClick", function(self) B.SetEmbedded(m.key, self:GetChecked() and true or false) end)
            Tip(tick, "Built in: " .. m.name, "Ticked: " .. m.name .. " runs inside BoxerUI, with the settings you already have. Unticked: it stays out of the way (this takes a /reload). If the separate addon is installed and enabled, that one is in charge and this does nothing.")
            state = home:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            state:SetPoint("RIGHT", tick, "LEFT", -2, 0)
        end
        rows[i] = { m = m, open = open, name = name, tick = tick, state = state }
    end
    local by = TOP - #B.MODULES * ROW - 14
    local layout = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    layout:SetSize(190, 24); layout:SetPoint("TOPLEFT", 18, by)
    layout:SetScript("OnClick", function() B.SetLayout(not B.DB().layout) end)
    local setup = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    setup:SetSize(190, 24); setup:SetPoint("LEFT", layout, "RIGHT", 10, 0)
    setup:SetText("Give them one look")
    setup:SetScript("OnClick", function() B.Setup() end)
    local panels = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    panels:SetSize(190, 24); panels:SetPoint("TOPLEFT", layout, "BOTTOMLEFT", 0, -8)
    panels:SetScript("OnClick", function() B.SetPanels(not B.PanelsOn()) end)
    local dock = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    dock:SetSize(190, 24); dock:SetPoint("LEFT", panels, "RIGHT", 10, 0)
    dock:SetText("Fit modules in the panels")
    dock:SetScript("OnClick", function() B.Print("docked: " .. table.concat(B.DockAll(), ", ")) end)
    local bars = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    bars:SetSize(190, 24); bars:SetPoint("TOPLEFT", panels, "BOTTOMLEFT", 0, -8)
    bars:SetScript("OnClick", function() B.SetBars(not B.BarsOn()) end)
    local plates = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    plates:SetSize(190, 24); plates:SetPoint("LEFT", bars, "RIGHT", 10, 0)
    plates:SetScript("OnClick", function() B.SetPlates(not B.PlatesOn()) end)
    local info = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    info:SetSize(190, 24); info:SetPoint("TOPLEFT", bars, "BOTTOMLEFT", 0, -8)
    info:SetScript("OnClick", function() B.SetInfoBar(not B.InfoOn()) end)
    local restore = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    restore:SetSize(190, 24); restore:SetPoint("LEFT", info, "RIGHT", 10, 0)
    restore:SetText("Put my old settings back")
    local armed = false
    restore:SetScript("OnClick", function(self)
        if not B.HasBackup("original") then B.Print("there is no copy to put back"); return end
        if not armed then armed = true; self:SetText("Click again to restore"); return end
        armed = false; self:SetText("Put my old settings back"); B.RestoreBackup("original")
    end)
    restore:SetScript("OnHide", function(self) armed = false; self:SetText("Put my old settings back") end)
    local offBtn = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    offBtn:SetSize(170, 24); offBtn:SetPoint("LEFT", restore, "RIGHT", 10, 0)
    offBtn:SetText("Turn BoxerUI off")
    offBtn:SetScript("OnClick", function() if B.OffWindow then B.OffWindow() end end)
    local cds = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    cds:SetSize(190, 24); cds:SetPoint("TOPLEFT", info, "BOTTOMLEFT", 0, -8)
    cds:SetScript("OnClick", function() B.SetCooldowns(not B.CooldownsOn()) end)
    local boats = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    boats:SetSize(190, 24); boats:SetPoint("LEFT", cds, "RIGHT", 10, 0)
    boats:SetScript("OnClick", function() B.SetTransport(not B.TransportOn()) end)
    local sct = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    sct:SetSize(190, 24); sct:SetPoint("TOPLEFT", cds, "BOTTOMLEFT", 0, -8)
    sct:SetScript("OnClick", function() B.SetCombatText(not B.CombatTextOn()) end)
    local keys = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    keys:SetSize(190, 24); keys:SetPoint("LEFT", sct, "RIGHT", 10, 0)
    keys:SetScript("OnClick", function() B.SetKeyBind(not B.KeyBindOn()) end)
    Tip(layout, "Layout mode", "Unlocks every frame that can be moved so you can drag them where you want. Press it again to lock them.")
    Tip(setup, "One look", "Gives the modules that have a look of their own the same glass look. Safe to press again.")
    Tip(panels, "Bottom panels", "Shows or hides the two glass panels along the bottom of the screen, where chat and the damage meter sit.")
    Tip(dock, "Fit modules in the panels", "Moves each module that can be docked (chat, quest tracker, ...) into its panel.")
    Tip(bars, "Action bars", "Our own action bars. They use the spells on your bars and your key bindings. On or off takes a /reload.")
    Tip(plates, "Nameplates", "Slim glass nameplates for enemies, with threat colours and cast bars. On or off takes a /reload.")
    Tip(info, "Info bar", "A thin bar at the top or bottom of the screen. Right-click it to choose what it shows (clock, gold, bags, ...).")
    Tip(restore, "Put my old settings back", "Puts back the settings your addons had before BoxerUI first ran. Click twice to confirm, then /reload.")
    Tip(offBtn, "Turn BoxerUI off", "Switches BoxerUI off and gives back your separate add-ons. You tick the ones you want. /boxer off does the same.")
    Tip(cds, "Cooldown timeline", "A strip where your spell cooldowns slide towards Ready. Shift-drag to move it.")
    Tip(boats, "Dock timer", "A pop-up near a boat or zeppelin dock that says when the next one arrives.")
    Tip(sct, "Combat text", "Damage and healing numbers in two small glass scroll areas. Experimental.")
    Tip(keys, "Quick keybind", "Point at an action button and press a key to put it there. Esc over a button clears its keys. Esc elsewhere finishes.")
    -- the writing in the chat window: smaller / larger
    local csLabel = home:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    csLabel:SetPoint("TOPLEFT", sct, "BOTTOMLEFT", 0, -14)
    local function CsText() csLabel:SetText("Chat text size: " .. B.ChatTextSize()) end
    local csDown = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    csDown:SetSize(26, 22); csDown:SetPoint("LEFT", csLabel, "RIGHT", 12, 0); csDown:SetText("-")
    csDown:SetScript("OnClick", function() B.ChatTextSize(B.ChatTextSize() - 1); CsText() end)
    local csUp = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    csUp:SetSize(26, 22); csUp:SetPoint("LEFT", csDown, "RIGHT", 4, 0); csUp:SetText("+")
    csUp:SetScript("OnClick", function() B.ChatTextSize(B.ChatTextSize() + 1); CsText() end)
    local newBtn = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    newBtn:SetSize(130, 24); newBtn:SetPoint("LEFT", csUp, "RIGHT", 24, 0); newBtn:SetText("What's new")
    newBtn:SetScript("OnClick", function() if B.WhatsNew then B.WhatsNew(1) end end)
    local tourBtn = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    tourBtn:SetSize(110, 24); tourBtn:SetPoint("LEFT", newBtn, "RIGHT", 8, 0); tourBtn:SetText("Tour")
    tourBtn:SetScript("OnClick", function() if B.Welcome then B.Welcome() end end)
    Tip(tourBtn, "Tour", "A short walk round BoxerUI: each part is pointed out on your screen.")
    Tip(newBtn, "What's new", "What changed in this version of BoxerUI.")
    CsText()
    Tip(csDown, "Smaller chat text", "Makes the writing in the chat window smaller.")
    Tip(csUp, "Larger chat text", "Makes the writing in the chat window larger. It stays inside its panel.")
    home:HookScript("OnShow", CsText)
    -- tabs: the home page, and one for every built-in module that has an options panel of its own
    local page = CreateFrame("Frame", nil, w)
    page:SetPoint("TOPLEFT", SIDE + 4, TOP); page:SetPoint("BOTTOMRIGHT", -12, 12)
    -- the strip at the top of a module's page: its name, and what it does
    local head = CreateFrame("Frame", nil, page)
    head:SetPoint("TOPLEFT", 0, 0); head:SetPoint("TOPRIGHT", 0, 0); head:SetHeight(HEAD - 8)
    head.name = head:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    head.name:SetPoint("TOPLEFT", 6, -2)
    head.name:SetTextColor(0.31, 0.82, 0.77)
    head.about = head:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    head.about:SetPoint("TOPLEFT", head.name, "BOTTOMLEFT", 0, -4)
    head.about:SetPoint("RIGHT", head, "RIGHT", -6, 0)
    head.about:SetJustifyH("LEFT"); head.about:SetJustifyV("TOP"); head.about:SetSpacing(2)
    head.line = head:CreateTexture(nil, "ARTWORK")
    head.line:SetColorTexture(0.31, 0.82, 0.77, 0.5); head.line:SetHeight(1)
    head.line:SetPoint("BOTTOMLEFT", 0, 0); head.line:SetPoint("BOTTOMRIGHT", 0, 0)
    head:Hide()
    local tabs, active = {}, nil
    local chars = CreateFrame("Frame", nil, page)
    chars:SetAllPoints(page)
    chars:Hide()
    -- BoxerUI's own features: a tick each, with their options under them
    local feat = CreateFrame("Frame", nil, page)
    feat:SetAllPoints(page)
    feat:Hide()
    if B.BuildFeatures then B.BuildFeatures(feat, Tip) end
    local barsPage = CreateFrame("Frame", nil, page)
    barsPage:SetAllPoints(page)
    barsPage:Hide()
    if B.BuildBarsPage then B.BuildBarsPage(barsPage, Tip) end
    local ShowTab
    ShowTab = function(key)
        active = key
        local isModule = false
        for _, t in ipairs(tabs) do if t.m.key == key then isModule = true end end
        if not isModule then head:Hide() end
        home:SetShown(key == nil)
        chars:SetShown(key == "chars")
        feat:SetShown(key == "feat")
        barsPage:SetShown(key == "bars")
        if (key == "feat" or key == "bars") and B.FeaturesRefresh then B.FeaturesRefresh() end
        for _, t in ipairs(tabs) do
            local panel = _G[t.m.options]
            if panel then
                if t.m.key == key then
                    head.name:SetText(Label(t.m)); head.about:SetText(About(t.m)); head:Show()
                    panel:SetParent(page); panel:ClearAllPoints()
                    panel:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -HEAD); panel:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT")
                    panel:Show()
                    Annotate(panel, t.m)
                    if C_Timer and C_Timer.After then C_Timer.After(0.3, function() if active == t.m.key then Annotate(panel, t.m) end end) end
                else panel:Hide() end
            end
            t.btn:SetEnabled(t.m.key ~= key)
        end
        w.homeTab:SetEnabled(key ~= nil)
        if w.charsTab then w.charsTab:SetEnabled(key ~= "chars") end
        if w.featTab then w.featTab:SetEnabled(key ~= "feat") end
        if w.barsTab then w.barsTab:SetEnabled(key ~= "bars") end
        if key == "chars" then B.Refresh() end
    end
    local order = {}
    local function AddTab(label, m, group)
        local b = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
        b:SetSize(SIDE - 24, 22)
        b.boxerW = SIDE - 24
        b.group = group or (m and m.key and NICE[m.key] and NICE[m.key][2]) or "More"
        order[#order + 1] = b
        b:SetText(label)
        b:SetScript("OnClick", function() ShowTab(m and m.key or nil) end)
        Tip(b, label, (m and m.key == "feat") and "BoxerUI's own features, each a tick with its options: cooldown timeline, combat text, nameplates, bars and more." or (m and m.key == "chars") and "Settings that belong to this character alone." or (m and "The options of " .. label .. ".") or "Back to the list of modules.")
        return b
    end
    function w.GoTab(m)
        for _, t in ipairs(tabs) do if t.m.key == m.key then ShowTab(m.key); return true end end
        return false
    end
    w.homeTab = AddTab("Home", nil, "Start")
    w.homeTab:SetEnabled(false)
    for _, m in ipairs(B.MODULES) do
        if m.options and _G[m.options] and B.Loaded(m) then tabs[#tabs + 1] = { m = m, btn = AddTab(Label(m), m) } end
    end
    w.barsTab = AddTab("Action bars", { key = "bars" }, "Screen")
    w.featTab = AddTab("Combat text, bars & timers", { key = "feat" }, "Combat")
    -- the Characters tab: which settings belong to this character alone
    w.charsTab = AddTab("Per character", { key = "chars" }, "More")
    do
        local head = chars:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        head:SetPoint("TOPLEFT", 6, -6)
        head:SetText("Settings for this character")
        local note = chars:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        note:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -4)
        note:SetWidth(520); note:SetJustifyH("LEFT")
        note:SetText("Ticked: this character keeps its own settings for it (the first time, a copy of what you have now). Unticked: it shares the account's settings. Takes a /reload.")
        w.perChar = {}
        for i, scope in ipairs(B.SCOPES) do
            local cb = CreateFrame("CheckButton", nil, chars, "UICheckButtonTemplate")
            cb:SetSize(24, 24)
            cb:SetPoint("TOPLEFT", 6, -64 - (i - 1) * 26)
            local label = chars:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
            label:SetText(scope.name)
            cb:SetScript("OnClick", function(self) B.SetPerChar(scope.key, self:GetChecked() and true or false) end)
            Tip(cb, scope.name, "Ticked: this character keeps its own " .. scope.name .. " settings, starting as a copy of what you have now. Unticked: it shares the account's settings. Takes a /reload.")
            w.perChar[scope.key] = cb
        end
        local copy = CreateFrame("Button", nil, chars, "UIPanelButtonTemplate")
        copy:SetSize(230, 24); copy:SetPoint("TOPLEFT", 6, -64 - #B.SCOPES * 26 - 14)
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
        Tip(copy, "Copy from another character", "Pick a character that has its own settings and give this one a copy, for the groups ticked above.")
        w.copyChar = copy
    end
    -- the sections down the left, under a small heading for each group
    do
        local y = -82
        for _, g in ipairs(GROUP_ORDER) do
            local first = true
            for _, b in ipairs(order) do
                if b.group == g then
                    if first and g ~= "Start" then
                        y = y - 8
                        local h = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                        h:SetPoint("TOPLEFT", w, "TOPLEFT", 18, y)
                        h:SetText(g:upper())
                        h:SetTextColor(0.31, 0.82, 0.77)
                        y = y - 14
                    end
                    first = false
                    b:ClearAllPoints(); b:SetPoint("TOPLEFT", w, "TOPLEFT", 14, y)
                    local fs = b:GetFontString()
                    if fs then fs:ClearAllPoints(); fs:SetPoint("LEFT", b, "LEFT", 10, 0); fs:SetJustifyH("LEFT") end
                    y = y - 24
                end
            end
        end
        w.sideBottom = y
    end
    w.ShowTab, w.tabs, w.keys = ShowTab, tabs, keys
    -- the glass look of Glass Skin on our own buttons, when it is there
    local G = _G.GlassSkin
    if G and G.Button then
        for _, parent in ipairs({ w, home, chars, feat }) do
            for _, child in ipairs({ parent:GetChildren() }) do
                if child.GetObjectType and child:GetObjectType() == "Button" then pcall(G.Button, child) end
            end
        end
    end
    w.layout, w.panels, w.bars, w.plates, w.info, w.restore, w.cds, w.boats, w.sct = layout, panels, bars, plates, info, restore, cds, boats, sct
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
        end
        if r.name.SetTextColor then if on then r.name:SetTextColor(0.55, 0.95, 0.6) else r.name:SetTextColor(0.7, 0.35, 0.35) end end
    end
    if B.FeaturesRefresh then B.FeaturesRefresh() end
    win.keys:SetText(B.KeyBindOn() and "Quick keybind: ON (Esc to finish)" or "Quick keybind")
    for key, cb in pairs(win.perChar or {}) do cb:SetChecked(B.IsPerChar(key)) end
    win.sct:SetText(B.CombatTextOn() and "Combat text: on (experimental)" or "Combat text: off (experimental)")
    win.boats:SetText(B.TransportOn() and "Dock timer: on" or "Dock timer: off")
    win.cds:SetText(B.CooldownsOn() and "Cooldown timeline: on" or "Cooldown timeline: off")
    win.info:SetText(B.InfoOn() and "Info bar: on" or "Info bar: off")
    win.plates:SetText(B.PlatesOn() and "Nameplates: on (experimental)" or "Nameplates: off (experimental)")
    win.bars:SetText(B.BarsOn() and "Action bars: on (experimental)" or "Action bars: off (experimental)")
    win.panels:SetText(B.PanelsOn() and "Bottom panels: on" or "Bottom panels: off")
    win.layout:SetText(B.DB().layout and "Layout mode: ON (lock again)" or "Layout mode: move the frames")
end

function B.Toggle()
    win = win or Build()
    if win:IsShown() then win:Hide() else win:Show(); B.Refresh() end
end