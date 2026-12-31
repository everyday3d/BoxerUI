-- BoxerUI's own controller bars (experimental, off until "/boxer pad on").
--
-- Two glass clusters: the d-pad on the left, A B X Y on the right. Holding LT, RT or both shows another set of spells.
-- A on its own is left to the game, so it still jumps.
--
-- Built like the keyboard bars (see Bars.lua): LibActionButton makes our own secure buttons, the game's own secure state
-- driver turns the pages (so it works in a fight), and nothing of the game's is touched. The triggers are the game's own
-- "trigger counts as Shift / Ctrl" settings; what they were before is kept and put back when the bars are turned off.
-- The sets are ordinary action pages, so spells already on bars 2, 3 and 4 are there from the start.
local ADDON, ns = ...
local B = ns.B

local SIZE = 40
-- which action page each trigger state shows: none = bar 1 (and its forms), LT = bar 2, RT = bar 3, both = bar 4
local LT, RT, BOTH = 6, 5, 3
local PAGE = "[mod:shift,mod:ctrl] 3; [mod:shift] 6; [mod:ctrl] 5; [bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; 1"
local PAGES = { 1, 3, 5, 6, 7, 8, 9, 10 }
local PREFIXES = { "", "SHIFT-", "CTRL-", "CTRL-SHIFT-" }
-- button i holds the page's i-th slot; side -1 is the left cluster
local KEYS = {
    { key = "PADDUP", side = -1, x = 0, y = 1 }, { key = "PADDRIGHT", side = -1, x = 1, y = 0 },
    { key = "PADDDOWN", side = -1, x = 0, y = -1 }, { key = "PADDLEFT", side = -1, x = -1, y = 0 },
    { key = "PAD4", side = 1, x = 0, y = 1 }, { key = "PAD2", side = 1, x = 1, y = 0 },
    { key = "PAD1", side = 1, x = 0, y = -1, jump = true }, { key = "PAD3", side = 1, x = -1, y = 0 },
}
B.PAD_KEYS = KEYS
local CVARS = { GamePadEnable = "1", GamePadEmulateShift = "PADLTRIGGER", GamePadEmulateCtrl = "PADRTRIGGER" }

local bar, started, waitingEvents

function B.PadDB()
    local db = B.DB()
    db.pad = db.pad or { on = false }
    return db.pad
end

local function GetVar(name) return ((C_CVar and C_CVar.GetCVar) or GetCVar)(name) end
local function SetVar(name, value) pcall((C_CVar and C_CVar.SetCVar) or SetCVar, name, value) end

-- the game has its own controller screen, with its own bars and buttons: with that on, ours keep out of its way
function B.PadGameUI()
    if not (InputUtil and InputUtil.IsGamepadUIEnabled) then return false end
    local ok, on = pcall(InputUtil.IsGamepadUIEnabled)
    return ok and on == true
end

local function Settings(on)
    local d = B.PadDB()
    if on then
        d.before = d.before or {}
        for name, value in pairs(CVARS) do
            if d.before[name] == nil then d.before[name] = GetVar(name) or "" end
            SetVar(name, value)
        end
    elseif d.before then
        for name, value in pairs(d.before) do SetVar(name, value) end
        d.before = nil
    end
end

-- The controller layout: unit frames just over the pad bars, the keyboard bars tucked away. What the normal layout had
-- is kept and put back; anything dragged while in the controller layout is remembered for next time.
local FRAME_DBS = { "ForeverLazyPillboxDB", "PillboxUFDB" }
local SPOTS = { "playerX", "playerY", "targetX", "targetY", "totX", "totY", "petX", "petY", "swingX", "swingY", "castX", "castY", "castApart" }
local MOVED = { player = "PillboxUF_playerFrame", target = "PillboxUF_targetFrame", tot = "PillboxUF_targettargetFrame", pet = "PillboxUF_petFrame" }

local function PadBottom()
    if B.PadDB().keepKeys and B.BarsStack then return B.BarsStack(0) + 24 end
    return 14
end

local function Spots()
    local half = ((UIParent.GetHeight and UIParent:GetHeight()) or 768) / 2
    local pf = _G.PillboxUF_playerFrame
    local w, h = (pf and pf:GetWidth()) or 220, (pf and pf:GetHeight()) or 56
    local y = math.floor(-half + PadBottom() + 156 + h)
    return {
        playerX = math.floor(-90 - w), playerY = y, targetX = 90, targetY = y, totX = math.floor(100 + w), totY = y,
        petX = math.floor(-90 - w), petY = math.floor(y + h + 8), swingX = -100, swingY = y + 22,
        castX = -90, castY = math.floor(y - h / 2 + 12), castApart = true,
    }
end

local function Move(db)
    for pos, name in pairs(MOVED) do
        local f, x, y = _G[name], db[pos .. "X"], db[pos .. "Y"]
        if f and x and y then f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "CENTER", x, y) end
    end
end

local function Layout(use)
    local d = B.PadDB()
    if use and not d.layout then
        d.layout = {}
        local spots = Spots()
        for _, name in ipairs(FRAME_DBS) do
            local db = _G[name]
            if type(db) == "table" then
                local old, mine = {}, d.spots and d.spots[name] or spots
                for _, k in ipairs(SPOTS) do old[k] = db[k]; if mine[k] ~= nil then db[k] = mine[k] end end
                d.layout[name] = old
                Move(db)
            end
        end
    elseif not use and d.layout then
        d.spots = d.spots or {}
        for name, old in pairs(d.layout) do
            local db = _G[name]
            if type(db) == "table" then
                local mine = {}
                for _, k in ipairs(SPOTS) do mine[k] = db[k]; db[k] = old[k] end
                d.spots[name] = mine
                Move(db)
            end
        end
        d.layout = nil
    end
    local hide = (use and not d.keepKeys) and true or false
    if hide ~= (B.padHides or false) then
        B.padHides = hide
        if B.UpdateBars then B.UpdateBars() end
    end
end

-- what each trigger holds, small in the gap between the clusters; it makes way while a trigger is down
local PREVIEW = { { "LT", LT }, { "RT", RT } }
local function Preview()
    if not (bar and bar.preview) then return end
    for _, icon in ipairs(bar.preview.icons) do
        local texture = GetActionTexture and GetActionTexture(icon.slot)
        icon:SetTexture(texture)
        icon:SetShown(texture ~= nil)
    end
end
local function BuildPreview(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints(f)
    p.icons = {}
    for row, set in ipairs(PREVIEW) do
        local y = row == 1 and 22 or -22
        local label = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("CENTER", f, "CENTER", 0, y + 17)
        label:SetText(set[1])
        for i = 1, 8 do
            local icon = p:CreateTexture(nil, "ARTWORK")
            icon:SetSize(18, 18)
            icon:SetPoint("CENTER", f, "CENTER", (i - 4.5) * 20, y)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            icon:SetAlpha(0.7)
            icon.slot = (set[2] - 1) * 12 + i
            p.icons[#p.icons + 1] = icon
        end
    end
    return p
end

local function Cluster(side) return side * 150 end

local function Build()
    local lab = LibStub and LibStub("LibActionButton-1.0-ElvUI", true)
    if not lab then B.Print("the controller bars need LibActionButton, which did not load"); return nil end
    local f = CreateFrame("Frame", "BoxerUIPadBar", UIParent, "SecureHandlerStateTemplate")
    f:SetFrameStrata("LOW")
    f:SetSize(440, 140)
    f:SetMovable(true)
    f.buttons = {}
    for i, k in ipairs(KEYS) do
        local button = lab:CreateButton(i, "BoxerUIPadButton" .. i, f, {
            outOfRangeColoring = "button", tooltip = "enabled", showGrid = true, clickOnDown = false,
            hideElements = { macro = true, hotkey = true, equipped = false },
        })
        button:SetSize(SIZE, SIZE)
        button:SetPoint("CENTER", f, "CENTER", Cluster(k.side) + k.x * (SIZE + 4), k.y * (SIZE + 4))      -- far enough apart that corners do not touch
        for _, page in ipairs(PAGES) do
            -- A with no trigger is the jump button: no spell there
            if k.jump and page ~= LT and page ~= RT and page ~= BOTH then button:SetState(page, "empty")
            else button:SetState(page, "action", (page - 1) * 12 + i) end
        end
        local icon = button.icon or button.Icon
        if icon and icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        if button.NormalTexture then button.NormalTexture:SetAlpha(0) end
        if button.SlotBackground then button.SlotBackground:Hide() end
        local back = CreateFrame("Frame", nil, button, "BackdropTemplate")
        back:SetPoint("TOPLEFT", -2, 2)
        back:SetPoint("BOTTOMRIGHT", 2, -2)
        back:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
        back:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        back:SetBackdropColor(0.04 * BoxerUITint[1], 0.04 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.9)
        back:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.55)
        -- the game's own picture of the pad button, on the corner of the spell
        local face = CreateFrame("Frame", nil, button)
        face:SetAllPoints(button)
        face:SetFrameLevel(button:GetFrameLevel() + 3)
        button.face = face:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        button.face:SetPoint("CENTER", face, "BOTTOMRIGHT", -4, 4)
        button.face:SetText((GetBindingText and GetBindingText(k.key, "KEY_")) or k.key)
        f.buttons[i] = button
    end
    f.preview = BuildPreview(f)
    -- which set is showing
    f.set = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    f.set:SetPoint("CENTER")
    f:HookScript("OnAttributeChanged", function(self, name, value)
        if name ~= "state-page" then return end
        local page = tonumber(value)
        local text = page == LT and "LT" or page == RT and "RT" or page == BOTH and "LT + RT" or ""
        self.set:SetText(text)
        self.preview:SetShown(text == "")
    end)
    f:SetAttribute("_onstate-page", [[ self:SetAttribute("state", newstate); control:ChildUpdate("state", newstate) ]])
    RegisterStateDriver(f, "page", PAGE)
    -- a handle for layout mode
    local mover = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    mover:SetAllPoints(f)
    mover:SetFrameStrata("DIALOG")
    mover:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    mover:SetBackdropColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.35)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function() B.Safe(function() f:StartMoving() end) end)
    mover:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, _, x, y = f:GetPoint(1)
        if point then B.PadDB().pos = { point, math.floor(x + 0.5), math.floor(y + 0.5) } end
    end)
    local label = mover:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER")
    label:SetText("Controller bars")
    mover:Hide()
    f.mover = mover
    return f
end

-- place, show and bind (or unbind), out of combat
local function Apply()
    if not bar then return end
    local d = B.PadDB()
    local use = d.on and not B.PadGameUI() and true or false
    Layout(use)
    bar:ClearAllPoints()
    if d.pos then bar:SetPoint(d.pos[1], UIParent, d.pos[1], d.pos[2], d.pos[3])
    else bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, PadBottom()) end
    Preview()
    bar:SetShown(use and true or false)
    ClearOverrideBindings(bar)
    if not use then return end
    for i, k in ipairs(KEYS) do
        for _, prefix in ipairs(PREFIXES) do
            if not (k.jump and prefix == "") then
                SetOverrideBindingClick(bar, true, prefix .. k.key, bar.buttons[i]:GetName(), "LeftButton")
            end
        end
    end
end

function B.PadOn() return B.PadDB().on == true end

function B.SetPad(on)
    if InCombatLockdown and InCombatLockdown() then B.Print("the controller bars can be changed after the fight"); return false end
    B.PadDB().on = on and true or false
    if on then
        Settings(true)
        bar = bar or Build()
        Apply()
        if B.PadGameUI() then B.Print("the game's own controller screen is on, so mine stay hidden: turn that off in the game's options to use them")
        else B.Print("gamepad support on (experimental). D-pad and X, Y, B cast, A jumps; hold LT, RT or both for more. Drag spells onto them with the mouse.") end
    else
        Apply()
        Settings(false)
        B.Print("controller bars off, and your controller settings are back as they were")
    end
    return true
end

function B.PadCommand(word)
    if word == "on" then B.SetPad(true)
    elseif word == "off" then B.SetPad(false)
    elseif word == "keys" then
        if InCombatLockdown and InCombatLockdown() then B.Print("the controller bars can be changed after the fight"); return end
        local d = B.PadDB()
        d.keepKeys = not d.keepKeys
        B.Print(d.keepKeys and "the keyboard bars stay on screen with the controller bars" or "the keyboard bars hide while the controller bars are on (their keys still work)")
        -- lay the controller screen out again for the new height
        Layout(false); d.spots = nil; Apply()
    else B.SetPad(not B.PadOn()) end
end

function B.PadStart()
    if started then return end
    started = true
    local layout = B.BarsLayout
    B.BarsLayout = function(on)
        if layout then layout(on) end
        B.Safe(function() if bar then bar.mover:SetShown(on and bar:IsShown()) end end)
    end
    local function Go()
        if not B.PadOn() then return end
        B.Safe(function()
            Settings(true)
            bar = bar or Build()
            Apply()
        end)
    end
    Go()
    waitingEvents = CreateFrame("Frame")
    waitingEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
    waitingEvents:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    waitingEvents:SetScript("OnEvent", function(_, event) if event == "ACTIONBAR_SLOT_CHANGED" then Preview() else Go() end end)
end
