-- Bone Stash: errors are written down, not thrown at the screen. A small counter appears when there is something to read;
-- click it for the text, right-click it to empty the stash. /bones does the same. Loaded right after Core.lua, so errors
-- from the rest of BoxerUI are caught too.
local ADDON, ns = ...
local B = ns.B

-- another catcher already has this job (BugGrabber, or the separate Bone Stash addon)
local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
if _G.BugGrabber or (loaded and loaded("!BoneStash")) then return end

local MAX = 60
local early = {}             -- errors before the saved settings arrive
local errors = early
local button, window, before
local busy, off = false, false

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

local function Total()
    local n = 0
    for _, e in ipairs(errors) do n = n + e.count end
    return n
end

local function Show()
    if not button then return end
    local n = Total()
    button.text:SetText(n > 999 and "999+" or tostring(n))
    button:SetShown(n > 0 and not off)
end

-- where an error happened. In a fight the game can hide the whole trail: then each step is asked for on its own, and the
-- ones it will tell are kept
local function Trail(level)
    if not debugstack then return "" end
    local all = debugstack(level + 1)
    if not Secret(all) and all ~= "" then return all end
    local out = {}
    for i = level + 1, level + 12 do
        local ok, line = pcall(debugstack, i, 1, 0)
        if ok and not Secret(line) and type(line) == "string" and line ~= "" then out[#out + 1] = (line:gsub("\n+$", "")) end
    end
    if #out == 0 then out[1] = "(the game hid where this happened)" end
    if InCombatLockdown and InCombatLockdown() then out[#out + 1] = "(in combat)" end
    return table.concat(out, "\n")
end

local function Keep(message, stack)
    if busy or off then return end
    busy = true
    pcall(function()
        message = Secret(message) and "(a message the game keeps hidden)" or tostring(message)
        local now = date and date("%m/%d %H:%M:%S") or ""
        for _, e in ipairs(errors) do
            if e.message == message then
                e.count, e.last = e.count + 1, now
                if (e.stack or "") == "" and not Secret(stack) then e.stack = stack end
                return
            end
        end
        if #errors >= MAX then table.remove(errors, 1) end
        errors[#errors + 1] = { message = message, stack = (not Secret(stack) and stack) or "", count = 1, first = now, last = now }
    end)
    pcall(Show)
    busy = false
end

local function Handler(message)
    Keep(message, Trail(3))
end
local function Install()
    if not seterrorhandler then return end
    local now = geterrorhandler and geterrorhandler()
    if now ~= Handler then before = now end
    seterrorhandler(Handler)
end
local function Uninstall()
    if seterrorhandler and before then seterrorhandler(before) end
end
Install()

local function Text()
    if #errors == 0 then return "The stash is empty. Good dog." end
    local out = {}
    for i = #errors, 1, -1 do
        local e = errors[i]
        out[#out + 1] = string.format("%dx   first %s   last %s\n%s\n%s", e.count, e.first, e.last, e.message, e.stack)
    end
    return table.concat(out, "\n----------\n")
end

local function Empty()
    for i = #errors, 1, -1 do errors[i] = nil end
    Show()
    if window then window:Hide() end
end

local function Panel(f)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.04, 0.05, 0.08, 0.94)
    f:SetBackdropBorderColor(0.31, 0.82, 0.77, 0.9)
end

local function Open()
    if not window then
        window = CreateFrame("Frame", "BoxerUIBoneStashWindow", UIParent, "BackdropTemplate")
        window:SetSize(640, 400)
        window:SetPoint("CENTER")
        window:SetFrameStrata("DIALOG")
        Panel(window)
        local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 12, -10)
        title:SetText("Bone Stash")
        local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        local empty = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
        empty:SetSize(90, 22); empty:SetPoint("BOTTOMRIGHT", -10, 8); empty:SetText("Empty it")
        empty:SetScript("OnClick", Empty)
        local scroll = CreateFrame("ScrollFrame", "BoxerUIBoneStashScroll", window, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 12, -34); scroll:SetPoint("BOTTOMRIGHT", -32, 38)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true); box:SetAutoFocus(false); box:SetFontObject(ChatFontNormal); box:SetWidth(590)
        box:SetScript("OnEscapePressed", function() window:Hide() end)
        scroll:SetScrollChild(box)
        window.box = box
    end
    window.box:SetText(Text())
    window:Show()
end

local function Build()
    if button then return end
    button = CreateFrame("Button", "BoxerUIBoneStashButton", UIParent, "BackdropTemplate")
    button:SetSize(30, 22)
    button:SetFrameStrata("HIGH")
    Panel(button)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.text:SetPoint("CENTER")
    local at = B.DB().bonesAt or { "TOP", "TOP", 190, -6 }
    button:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    button:SetMovable(true); button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("AnyUp")
    button:SetScript("OnDragStart", button.StartMoving)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint(1)
        B.DB().bonesAt = { point, rel, x, y }
    end)
    button:SetScript("OnClick", function(_, mouse) if mouse == "RightButton" then Empty() else Open() end end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Errors buried", 1, 1, 1)
        GameTooltip:AddLine("Click to read them, right-click to empty, drag to move.", 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:Hide()
end

function B.BonesOn() return B.DB().bones ~= false end
function B.SetBones(on)
    B.DB().bones = on and true or false
    off = not on
    if on then Install() else Uninstall() end
    Show()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
pcall(frame.RegisterEvent, frame, "ADDON_ACTION_BLOCKED")
pcall(frame.RegisterEvent, frame, "ADDON_ACTION_FORBIDDEN")
frame:SetScript("OnEvent", function(_, event, a, b)
    if event == "ADDON_LOADED" then
        if a ~= ADDON then return end
        -- each session starts with an empty stash; the one before is kept beside it
        local d = B.DB()
        d.bonesBefore, d.bonesErrors = d.bonesErrors, {}
        if not B.BonesOn() then off = true; Uninstall(); return end
        for _, e in ipairs(early) do d.bonesErrors[#d.bonesErrors + 1] = e end
        errors = d.bonesErrors
        Build(); Show()
    elseif event == "PLAYER_LOGIN" then
        if not off then Install() end          -- again, in case something took the handler while loading
    else
        Keep(event .. ": " .. tostring(a) .. " " .. tostring(b), Trail(2))
    end
end)

SLASH_BOXERUIBONES1 = "/bones"
SlashCmdList = SlashCmdList or {}
SlashCmdList.BOXERUIBONES = Open
