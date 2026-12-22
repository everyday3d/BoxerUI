-- Made from Gabby\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page, under the game's own Options, AddOns. The same choices as BoxerUI's chat pages.
local ADDON, host = ...
if host.B.ModuleSkip('Gabby', 'gabby') then return end
host.mods = host.mods or {}
host.mods.Gabby = host.mods.Gabby or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Gabby
local addon = ns.addon

local panel = CreateFrame("Frame", "Gabby_Options", UIParent)
panel.name = "Gabby"
panel:Hide()

local controls, built, note, content = {}, false, nil, nil
local y = -8

local function DB() return addon.GetDB() end
local function OffFlag(v) if v then return nil end return false end   -- a choice that is on unless it was switched off
local function Changed() if addon.ChatRefresh then pcall(addon.ChatRefresh) end end
local function Applied() if addon.ChatApply then pcall(addon.ChatApply) end end

function addon.OptionsRefresh()
    if not (built and DB()) then return end
    for _, c in ipairs(controls) do c.refresh() end
    note:SetText(addon.chatQuiet and "Another of our addons is installed, so its chat is in charge and these settings are resting."
        or "Everything here is saved at once. The tweaks start off; \"Turn on the usual set\" picks the ones most people want.")
end

local function Heading(text)
    y = y - 10
    local h = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h:SetPoint("TOPLEFT", 8, y)
    h:SetText(text)
    y = y - 24
end

local function Check(text, get, set)
    local box = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", 8, y)
    box:SetSize(24, 24)
    local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", box, "RIGHT", 2, 0)
    fs:SetText(text)
    box:SetScript("OnClick", function(self)
        if not addon.chatQuiet then set(self:GetChecked() and true or false) end
        addon.OptionsRefresh()
    end)
    controls[#controls + 1] = { refresh = function() box:SetChecked(get() and true or false) end }
    y = y - 25
end

local function Button(text, width, fn)
    local b = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", 12, y)
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", function() if not addon.chatQuiet then fn(b) end; addon.OptionsRefresh() end)
    y = y - 28
    return b
end

local sliders = 0
local function Slider(text, lo, hi, step, format, get, set)
    sliders = sliders + 1
    local name = "Gabby_Slider" .. sliders
    local s = CreateFrame("Slider", name, content, "OptionsSliderTemplate")
    s:SetPoint("TOPLEFT", 16, y - 14)
    s:SetWidth(220)
    s:SetMinMaxValues(lo, hi)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local label, low, high = _G[name .. "Text"], _G[name .. "Low"], _G[name .. "High"]
    if low then low:SetText(lo) end
    if high then high:SetText(hi) end
    local setting = false
    s:SetScript("OnValueChanged", function(_, v)
        if setting then return end
        v = math.floor(v + 0.5)
        if label then label:SetText(text .. ": " .. string.format(format, v)) end
        if not addon.chatQuiet then set(v) end
    end)
    controls[#controls + 1] = { refresh = function()
        setting = true
        local v = get()
        s:SetValue(v)
        if label then label:SetText(text .. ": " .. string.format(format, v)) end
        setting = false
    end }
    y = y - 48
end

local function Build()
    if built then return end
    built = true
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Gabby")
    note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", 16, -40)
    local scroll = CreateFrame("ScrollFrame", "Gabby_OptionsScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -62)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(520, 1)
    scroll:SetScrollChild(content)

    Heading("Chat window")
    Check("Use Gabby: my own chat window", function() return DB().chat == true end,
        function(v) if addon.ChatEnable then addon.ChatEnable(v) else DB().chat = v or nil end end)
    Check("Lock the chat window in place", function() return DB().chatLock == true end, function(v) DB().chatLock = v or nil; Changed() end)
    Check("Show the time on each chat line", function() return DB().chatTimes ~= false end, function(v) DB().chatTimes = OffFlag(v) end)
    Check("Keep my chat after a reload or logout", function() return DB().chatKeep ~= false end,
        function(v) DB().chatKeep = OffFlag(v); if not v then DB().chatKept = nil end end)
    Check("Sound when someone whispers me (unless Heyo or a whisper addon is running) or says my name", function() return DB().chatAlerts ~= false end, function(v) DB().chatAlerts = OffFlag(v) end)
    Check("Hide the whole chat window when it is quiet (it comes back with a new line, the mouse or typing)", function() return DB().chatHideIdle ~= false end, function(v) DB().chatHideIdle = OffFlag(v) end)
    Slider("Hide after (seconds)", 5, 120, 5, "%d", function() return tonumber(DB().chatIdleSeconds) or 15 end, function(v) DB().chatIdleSeconds = v end)
    Check("Only dim it when it is quiet (when hiding is off)", function() return DB().chatFade ~= false end, function(v) DB().chatFade = OffFlag(v) end)
    Check("Fade the chat window in combat", function() return DB().chatCombatFade == true end, function(v) DB().chatCombatFade = v and true or nil end)
    for _, t in ipairs({ { "guild", "Guild" }, { "party", "Party" }, { "trade", "Trade" }, { "lfg", "LFG" }, { "loot", "Loot" }, { "mentions", "Mentions" } }) do
        Check("Show the " .. t[2] .. " tab (off: its lines stay in General)",
            function() return addon.ChatTabIsOn and addon.ChatTabIsOn(t[1]) end,
            function(v) if addon.ChatTabSet then addon.ChatTabSet(t[1], v and true or false) end end)
    end
    Slider("Chat window scale", 60, 180, 5, "%d%%", function() return math.floor((DB().chatScale or 1) * 100 + 0.5) end,
        function(v) if addon.ChatScale then addon.ChatScale(v / 100) else DB().chatScale = v / 100 end end)
    Slider("Chat text size", 10, 40, 1, "%d", function() return DB().chatTextSize or 13 end, function(v) DB().chatTextSize = v; Changed() end)
    Slider("Tab and button text size", 10, 28, 1, "%d", function() return DB().chatTabSize or 16 end, function(v) DB().chatTabSize = v; Changed() end)
    Slider("Chat background", 0, 100, 5, "%d%%", function() return math.floor((DB().chatAlpha or 0.92) * 100 + 0.5) end,
        function(v) DB().chatAlpha = v / 100; Changed() end)
    Button("Put the chat window back", 180, function() if addon.ChatReset then addon.ChatReset() end end)
    Button("Look: Navy", 180, function(b)
        local themes, order = addon.ChatThemes and addon.ChatThemes()
        if not themes then return end
        local at = 1
        for i, k in ipairs(order) do if k == (DB().cbTheme or "navy") then at = i end end
        local nextKey = order[(at % #order) + 1]
        DB().cbTheme = nextKey
        b:SetText("Look: " .. themes[nextKey].name)
        Changed()
    end)
    Button("Put the tabs back to the usual ones", 240, function() if addon.ChatResetTabs then addon.ChatResetTabs() end end)
    do
        local note = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        note:SetPoint("TOPLEFT", 12, y)
        note:SetText("Tabs: + adds one, right-click a tab to change it, pop it out or remove it. Find and Copy sit above the window.")
        y = y - 22
    end
    Heading("Colours (one colour for a kind of message; empty = the game's own)")
    local function PickColour(key)
        local own = DB().cbColours and DB().cbColours[key] or { 1, 1, 1 }
        local function Set(r, g, b) DB().cbColours = DB().cbColours or {}; DB().cbColours[key] = { r, g, b } end
        if ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({ r = own[1], g = own[2], b = own[3], hasOpacity = false,
                swatchFunc = function() Set(ColorPickerFrame:GetColorRGB()) end,
                cancelFunc = function(prev) if prev then Set(prev.r, prev.g, prev.b) end end })
        elseif ColorPickerFrame then
            ColorPickerFrame.func = function() Set(ColorPickerFrame:GetColorRGB()) end
            ColorPickerFrame.cancelFunc = function(prev) if prev then Set(prev.r or own[1], prev.g or own[2], prev.b or own[3]) end end
            ColorPickerFrame.hasOpacity = false
            if ColorPickerFrame.SetColorRGB then ColorPickerFrame:SetColorRGB(own[1], own[2], own[3]) end
            ColorPickerFrame:Hide(); ColorPickerFrame:Show()
        end
    end
    for _, src in ipairs(addon.ChatSources and addon.ChatSources() or {}) do
        Button("Colour: " .. src.name, 260, function() PickColour(src.key) end)
    end
    Button("Use the game's colours again", 220, function() DB().cbColours = nil end)

    if addon.SPAM_ON then
    Heading("Spam filters (beta)")
    Check("Turn on the spam filters (beta, off by default)", function() return DB().spam == true end, function(v) DB().spam = v and true or nil end)
    Check("Block gold sellers (gold, prices, websites, power-levelling ads)", function() return DB().spamGold ~= false end, function(v) DB().spamGold = OffFlag(v) end)
    Check("Block the same message said again within a minute (public chat)", function() return DB().spamRepeats ~= false end, function(v) DB().spamRepeats = OffFlag(v) end)
    Check("Block my own words (separate them with commas):", function() return DB().spamWordsOn == true end, function(v) DB().spamWordsOn = v and true or nil end)
    do
        local eb = CreateFrame("EditBox", "Gabby_SpamWords", content, "InputBoxTemplate")
        eb:SetPoint("TOPLEFT", 40, y)
        eb:SetSize(300, 20)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEnterPressed", function(s) DB().spamWords = s:GetText(); s:ClearFocus() end)
        eb:SetScript("OnEditFocusLost", function(s) DB().spamWords = s:GetText() end)
        controls[#controls + 1] = { refresh = function() eb:SetText(DB().spamWords or "") end }
        y = y - 30
    end
    Button("Show what was blocked", 180, function() if addon.SpamReport then addon.SpamReport() end end)
    local note2 = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note2:SetPoint("TOPLEFT", 12, y)
    note2:SetText("Beta: tell me about anything wrongly blocked. Friends, guild, group and you are never filtered.")
    y = y - 22
    end
    Heading("Chat tweaks (all off until you turn them on)")
    Button("Turn on the usual set", 170, function() if addon.ChatPreset then addon.ChatPreset() end end)
    local function Tweak(text, key) Check(text, function() return DB()[key] == true end, function(v) DB()[key] = v and true or false; Applied() end) end
    Tweak("Timestamps in front of every line", "chatTime")
    Button("Time format", 150, function(b)
        local formats = addon.ChatTimeFormats and addon.ChatTimeFormats() or { "%H:%M" }
        DB().chatTimeFormat = ((tonumber(DB().chatTimeFormat) or 1) % #formats) + 1
        b:SetText("Time format: " .. date(formats[DB().chatTimeFormat]))
        Applied()
    end)
    Tweak("Class-coloured names in every channel", "chatClassColor")
    Tweak("Player levels next to names (from group, guild, friends, target, /who)", "chatLevels")
    Tweak("Short channel names ([Guild] becomes [G], [1. General] becomes [1])", "chatShortChannels")
    Tweak("No brackets around channel names", "chatNoBrackets")
    Tweak("Highlight your name and these words (with a sound):", "chatWordsOn")
    do
        local eb = CreateFrame("EditBox", "Gabby_Words", content, "InputBoxTemplate")
        eb:SetPoint("TOPLEFT", 40, y)
        eb:SetSize(300, 20)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEnterPressed", function(s) DB().chatWords = s:GetText(); s:ClearFocus() end)
        eb:SetScript("OnEditFocusLost", function(s) DB().chatWords = s:GetText() end)
        controls[#controls + 1] = { refresh = function() eb:SetText(DB().chatWords or "") end }
        y = y - 30
    end
    Tweak("Click a web link to copy it, and a copy button on each window", "chatLinks")
    Check("A yellow ! in front of quest links in chat", function() return DB().chatQuestIcon ~= false end,
        function(v) DB().chatQuestIcon = v and true or false end)
    Tweak("Resize chat windows by dragging the bottom-right corner", "chatResize")
    Tweak("Input box on top of the chat window", "chatEditTop")
    Tweak("Chat text never fades", "chatNoFade")
    Tweak("Long chat history (1000 lines)", "chatHistory")
    Tweak("Hide the chat side buttons", "chatHideButtons")
    Tweak("Chat tabs never fade: General, Combat Log and the others stay fully visible", "chatTabsSolid")
    Tweak("Tabs fade away until the mouse is over them", "chatTabFade")
    Check("Sticky channels (the input box remembers say, yell, guild, raid ...)", function() return DB().chatSticky ~= false end, function(v) DB().chatSticky = v and true or false; Applied() end)
    Tweak("An extra sound when someone whispers me", "chatWhisperSound")
    Slider("Chat font size", 8, 24, 1, "%d", function() return tonumber(DB().chatFontSize) or 14 end,
        function(v) DB().chatFontSize = v; Applied() end)
    Button("Font", 150, function(b)
        local fonts = addon.ChatFonts and addon.ChatFonts() or { { "Default" } }
        DB().chatFont = ((tonumber(DB().chatFont) or 1) % #fonts) + 1
        b:SetText("Font: " .. fonts[DB().chatFont][1])
        Applied()
    end)
    Tweak("Outline the chat font", "chatFontOutline")
    Button("Copy the chat window I'm using", 220, function() if addon.ChatCopy then addon.ChatCopy() end end)
    if addon.UpdateRow then addon.UpdateRow(content, 16, y - 10, 440) end
    content:SetHeight(-y + 90)
end

panel:SetScript("OnShow", function() Build(); addon.OptionsRefresh() end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Gabby")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end
