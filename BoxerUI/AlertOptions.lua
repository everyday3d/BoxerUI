-- The proc alerts' page in the BoxerUI window: how they look and sound on the left, which ones you want on the right.
-- Opened from Settings > Combat, from /boxer alerts, or from the BoxerUI entry in the game's AddOns options.
local ADDON, ns = ...
local B = ns.B

local refresh = {}

-- "Name: value" over a glass track you drag
local function Slider(page, col, label, key, step, words)
    local c = BoxerUIAccent or { 0.31, 0.82, 0.77 }
    local x, y = page:Take(col, 38)
    local title = page.body:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    title:SetPoint("TOPLEFT", x + 10, y - 4)
    local s = CreateFrame("Slider", nil, page.body)
    s:SetPoint("TOPLEFT", x + 10, y - 21)
    s:SetSize(page.w - 20, 14)
    s:SetOrientation("HORIZONTAL")
    local low, high = B.ALERT_NUMBERS[key][2], B.ALERT_NUMBERS[key][3]
    s:SetMinMaxValues(low, high)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetColorTexture(1, 1, 1, 0.12); track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4)
    local knob = s:CreateTexture(nil, "OVERLAY")
    knob:SetColorTexture(c[1], c[2], c[3], 1); knob:SetSize(10, 14)
    s:SetThumbTexture(knob)
    local setting = false
    local function Say(v) title:SetText(label .. ": " .. (words and words(v) or tostring(v))) end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        Say(v)
        if not setting then B.AlertSet(key, v) end
    end)
    refresh[#refresh + 1] = function()
        setting = true
        local v = B.AlertNumber(key)
        s:SetValue(v); Say(v)
        setting = false
    end
end

local function Switch(page, col, name, desc, get, set)
    local box = page:Switch(col, name, desc, function(self) set(self:GetChecked() and true or false) end)
    refresh[#refresh + 1] = function() box:SetChecked(get() and true or false) end
end

-- each alert of this class once
local function Once(lists, wanted)
    local out, seen = {}, {}
    local class = select(2, UnitClass("player"))
    for _, all in ipairs(lists) do
        for _, e in ipairs(all[class] or {}) do
            if wanted(e) and not seen[e.key] then seen[e.key] = true; out[#out + 1] = e end
        end
    end
    return out
end

local function Build(f)
    local page = EverydayKit.Sheet(f, -4)
    page:Heading(1, "How they look")
    Switch(page, 1, "Proc alerts", "All of it, on or off.", B.AlertsOn, B.SetAlerts)
    Switch(page, 1, "Shrinking timer", "The picture closes in as the time runs out.",
        function() return B.AlertSwitch("alertDrain") end, function(v) B.AlertSet("alertDrain", v) end)
    Switch(page, 1, "Sound", "A chime when an alert that pulses appears.",
        function() return B.AlertSwitch("alertSound") end, function(v) B.AlertSet("alertSound", v) end)
    Switch(page, 1, "Button glows", "Ready abilities shine on your BoxerUI bars.",
        function() return B.AlertSwitch("alertGlows") end, function(v) B.AlertSet("alertGlows", v) end)
    local function Percent(v) return v == 0 and "off" or v .. "%" end
    Slider(page, 1, "How solid", "alertAlpha", 5, Percent)
    Slider(page, 1, "Size", "alertSize", 5, Percent)
    Slider(page, 1, "Distance out", "alertOffset", 20)
    Slider(page, 1, "Left and right", "alertX", 1)
    Slider(page, 1, "Up and down", "alertY", 1)
    Slider(page, 1, "Countdown numbers", "alertText", 0.5, function(v) return v == 0 and "off" or "size " .. v end)
    page:Button(1, "Show samples", 150, B.AlertSample)
    page:Button(1, "Play mine", 150, B.AlertTest)
    page:Button(1, "Back to how it started", 306, function() B.AlertDefaults(); for _, r in ipairs(refresh) do r() end end)

    local auras = Once({ B.ALERT_AURAS, B.ALERT_READY, B.ALERT_MOMENTS }, function(e) return e.parts ~= nil end)
    page:Heading(2, "Your alerts")
    if #auras == 0 then page:Text(2, "No pictures for your class yet.") end
    for _, e in ipairs(auras) do
        if e.from then
            -- Unsealed Wrath: pick from how many stacks, or not at all
            local words
            local function Say()
                local from = B.AlertFrom(e)
                words:SetText(e.label:gsub("Unsealed Wrath echo", "Echo") .. ": " ..
                    (not B.AlertPicked(e) and "off" or (from == 3 and "3 stacks" or from .. "+ stacks")))
            end
            words = page:Line(2, "", { { "Change", 70, function()
                if not B.AlertPicked(e) then B.AlertSetFrom(e, 1); B.AlertPick(e, true)
                elseif B.AlertFrom(e) < 3 then B.AlertSetFrom(e, B.AlertFrom(e) + 1)
                else B.AlertPick(e, false) end
                Say()
            end } })
            refresh[#refresh + 1] = Say
        else
            Switch(page, 2, e.label, nil, function() return B.AlertPicked(e) end, function(v) B.AlertPick(e, v) end)
        end
    end

    local glows = Once({ B.ALERT_READY, B.ALERT_MOMENTS }, function() return true end)
    if #glows > 0 then
        page:Heading(2, "Your button glows")
        for _, e in ipairs(glows) do
            Switch(page, 2, e.label, nil, function() return B.AlertGlowPicked(e) end, function(v) B.AlertGlowPick(e, v) end)
        end
    end
    for _, r in ipairs(refresh) do r() end
end

-- a page of the BoxerUI window, under Settings
B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "alerts", label = "Proc alerts", about = "The game's spell art round you when something goes off.", icon = "features",
    group = "settings",
    build = function(f) if EverydayKit then Build(f) end end,
    refresh = function() for _, r in ipairs(refresh) do r() end end,
}

function B.AlertWindow()
    local w = _G.BoxerUIWindow
    if not (w and w:IsShown()) then B.Toggle(); w = _G.BoxerUIWindow end
    if w and w.ShowTab then w.ShowTab("alerts") end
end

-- a way in from the game's own options, under BoxerUI
if Settings and Settings.RegisterCanvasLayoutSubcategory and B.optionsCategory then
    local panel = CreateFrame("Frame")
    panel.name = "Proc alerts"
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(200, 26); open:SetPoint("TOPLEFT", 16, -16)
    open:SetText("Open proc alerts")
    open:SetScript("OnClick", function()
        if HideUIPanel and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
        B.AlertWindow()
    end)
    pcall(Settings.RegisterCanvasLayoutSubcategory, B.optionsCategory, panel, "Proc alerts")
end