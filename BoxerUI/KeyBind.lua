BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Quick keybind mode for BoxerUI's action bars: /boxer keys (or the button in the window), hover a button, press the key you
-- want on it. Escape over a button clears its keys; Escape anywhere else (or the same command again) leaves the mode.
-- The keys are the game's own bindings for that button (ACTIONBUTTON1, MULTIACTIONBAR1BUTTON3, ...), so they stay what the
-- player already had, show in the game's key bindings window, and follow the character the way the game's do.
local ADDON, ns = ...
local B = ns.B

local MODIFIER_ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }

local frame, hint, mark, markText, active
local hovered     -- { command = "ACTIONBUTTON3", button = <frame> }

-- every button of ours with the game's binding command that goes with it
local function EachButton(fn)
    for _, spec in ipairs(B.BARS) do
        local bar = B.barFrames and B.barFrames[spec.id]
        if bar and bar.IsShown and bar:IsShown() then
            for i, button in ipairs(bar.buttons or {}) do fn(button, spec.bind .. i) end
        end
    end
end

local function Under()
    local found
    EachButton(function(button, command)
        if not found and button.IsMouseOver and button:IsMouseOver() then found = { button = button, command = command } end
    end)
    return found
end

local function Keys(command)
    local a, b = GetBindingKey(command)
    local out = {}
    if a then out[#out + 1] = a end
    if b then out[#out + 1] = b end
    return out
end

-- "ALT-CTRL-SHIFT-Q" in the order the game writes them
function B.KeyCombo(key)
    if not key or MODIFIER_ONLY[key] then return nil end
    local s = ""
    if IsAltKeyDown and IsAltKeyDown() then s = s .. "ALT-" end
    if IsControlKeyDown and IsControlKeyDown() then s = s .. "CTRL-" end
    if IsShiftKeyDown and IsShiftKeyDown() then s = s .. "SHIFT-" end
    return s .. key
end

local function Save()
    if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
end

-- give the button the key; the game fires UPDATE_BINDINGS and the bars pick it up
function B.BindQuick(command, combo)
    if InCombatLockdown and InCombatLockdown() then return false end
    local have = Keys(command)
    -- a button holds two keys: the oldest one goes when a third comes
    if #have >= 2 then SetBinding(have[1]) end
    SetBinding(combo, command)
    Save()
    return true
end
function B.ClearQuick(command)
    if InCombatLockdown and InCombatLockdown() then return false end
    for _, key in ipairs(Keys(command)) do SetBinding(key) end
    Save()
    return true
end

local function Build()
    frame = CreateFrame("Frame", "BoxerUIKeyBind", UIParent)
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("TOOLTIP")
    frame:EnableKeyboard(true)
    frame:EnableMouse(false)
    if frame.SetPropagateKeyboardInput then frame:SetPropagateKeyboardInput(false) end
    hint = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hint:SetPoint("TOP", UIParent, "TOP", 0, -120)
    hint:SetText("Quick keybind: point at a button and press a key.  Esc clears the button's keys.  Esc elsewhere finishes.")
    mark = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    mark:SetFrameStrata("TOOLTIP")
    mark:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    mark:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    markText = mark:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    markText:SetPoint("BOTTOM", mark, "TOP", 0, 4)
    mark:Hide()
    frame:SetScript("OnUpdate", function()
        hovered = Under()
        if hovered then
            mark:ClearAllPoints()
            mark:SetPoint("TOPLEFT", hovered.button, "TOPLEFT", -2, 2)
            mark:SetPoint("BOTTOMRIGHT", hovered.button, "BOTTOMRIGHT", 2, -2)
            local keys = Keys(hovered.command)
            markText:SetText(#keys > 0 and table.concat(keys, ", ") or "no key")
            mark:Show()
        else
            mark:Hide()
        end
    end)
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            if hovered then
                B.ClearQuick(hovered.command)
                B.Print("cleared the keys of " .. hovered.command)
            else
                B.SetKeyBind(false)
            end
            return
        end
        local combo = B.KeyCombo(key)
        if not combo or not hovered then return end
        if B.BindQuick(hovered.command, combo) then B.Print(combo .. " is now " .. hovered.command) end
    end)
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_REGEN_DISABLED")
    watch:SetScript("OnEvent", function() if active then B.SetKeyBind(false) end end)
    frame:Hide()
end

function B.KeyBindOn() return active == true end
function B.SetKeyBind(on)
    on = on and true or false
    if on then
        if InCombatLockdown and InCombatLockdown() then B.Print("not in combat: finish the fight first"); return false end
        local any
        EachButton(function() any = true end)
        if not any then B.Print("quick keybind works on BoxerUI's action bars: turn them on (and /reload) first"); return false end
        if not frame then Build() end
        frame:Show()
    elseif frame then
        frame:Hide()
        hovered = nil
    end
    active = on
    if B.Refresh then B.Refresh() end
    return true
end
