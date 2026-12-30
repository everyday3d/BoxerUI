BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's AFK screen: when the game marks you away, the screen dims and a boxer curls up asleep with your name and how long
-- you have been gone. It wakes (goes away) when you are back, move, get pulled into a fight or click it.
--   /boxer afk           a look at it
--   /boxer afk on|off    show it by itself when you go away, or not (on to start with)
local ADDON, ns = ...
local B = ns.B

local ART = "Interface\\AddOns\\" .. ADDON .. "\\media\\sleeping"
local SIZE = 320

function B.AfkOn() return B.DB().afk ~= false end

local screen, since, whispers, preview, dismissed
local from = {}                 -- who whispered while I slept, in the order they first did: { name, times }

local function Heard(sender)
    if (issecretvalue and issecretvalue(sender)) or type(sender) ~= "string" or sender == "" then return end
    for _, w in ipairs(from) do if w.name == sender then w.times = w.times + 1; return end end
    from[#from + 1] = { name = sender, times = 1 }
end

-- "Ann (2), Bob and 3 more"
function B.AfkWho()
    local out = {}
    for i = 1, math.min(#from, 4) do out[i] = from[i].name .. (from[i].times > 1 and (" (" .. from[i].times .. ")") or "") end
    local text = table.concat(out, ", ")
    if #from > 4 then text = text .. " and " .. (#from - 4) .. " more" end
    return text
end

local function Away()
    local v = UnitIsAFK and UnitIsAFK("player")
    if issecretvalue and issecretvalue(v) then return false end
    return v == true
end

-- "45s", "3m 07s", "1h 02m"
function B.AfkTime(seconds)
    local s = math.floor(math.max(0, seconds))
    if s < 60 then return s .. "s" end
    if s < 3600 then return string.format("%dm %02ds", math.floor(s / 60), s % 60) end
    return string.format("%dh %02dm", math.floor(s / 3600), math.floor(s / 60) % 60)
end

local function Text(parent, font, y, r, g, b)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("CENTER", parent, "CENTER", 0, y)
    t:SetTextColor(r, g, b)
    return t
end

-- is the character going anywhere: walking, running, falling or jumping
local function Moving()
    local speed = GetUnitSpeed and GetUnitSpeed("player")
    if issecretvalue and issecretvalue(speed) then speed = nil end
    local air = IsFalling and IsFalling()
    if issecretvalue and issecretvalue(air) then air = nil end
    return (speed or 0) > 0 or air == true
end

-- the character did something: take the screen down, and do not bring it back for this same spell of being away
local function Wake()
    if not (screen and screen:IsShown()) then return end
    if Away() then dismissed = true end
    B.AfkHide()
end

local wasMoving

local function Build()
    screen = CreateFrame("Frame", "BoxerUIAfk", UIParent)
    screen:SetAllPoints(UIParent)
    screen:SetFrameStrata("FULLSCREEN_DIALOG")
    screen:EnableMouse(true)
    screen:Hide()
    local dim = screen:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints()
    dim:SetColorTexture(0.02 * BoxerUITint[1], 0.03 * BoxerUITint[2], 0.06 * BoxerUITint[3], 0.72)

    screen.dog = screen:CreateTexture(nil, "ARTWORK")
    screen.dog:SetTexture(ART)
    screen.dog:SetPoint("BOTTOM", screen, "CENTER", 0, -110)
    screen.dog:SetSize(SIZE, SIZE)

    screen.zs = {}
    for i = 1, 3 do screen.zs[i] = Text(screen, "GameFontNormalHuge", 0, BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3]); screen.zs[i]:SetText("z") end

    screen.name = Text(screen, "GameFontNormalHuge", -140, 0.95, 0.97, 1)
    screen.time = Text(screen, "GameFontNormalLarge", -172, BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    screen.note = Text(screen, "GameFontHighlight", -200, 0.95, 0.76, 0.31)
    screen.hint = Text(screen, "GameFontDisableSmall", -232, 0.6, 0.65, 0.72)
    screen.hint:SetText("Move or click to wake up")

    screen:SetScript("OnMouseDown", function() dismissed = true; B.AfkHide() end)
    local acc, clock = 1, 0
    screen:SetScript("OnUpdate", function(_, dt)
        -- not every kind of moving is announced, so look as well; only a change counts (a flight path was already under way)
        local moving = Moving()
        if moving and not wasMoving then Wake(); return end
        wasMoving = moving
        clock, acc = clock + dt, acc + dt
        -- slow breathing
        local breath = math.sin(clock * 1.6)
        screen.dog:SetSize(SIZE + breath * 3, SIZE + breath * 6)
        for i, z in ipairs(screen.zs) do
            local p = (clock * 0.28 + i / 3) % 1
            z:ClearAllPoints()
            z:SetPoint("CENTER", screen, "CENTER", -40 + p * 90 + math.sin(p * 9) * 8, 80 + p * 130)
            z:SetAlpha(math.sin(p * math.pi))
            z:SetText(p > 0.6 and "Z" or "z")
        end
        if acc < 0.5 then return end
        acc = 0
        screen.time:SetText("Gone " .. B.AfkTime(GetTime() - (since or GetTime())))
    end)
end

local function Note()
    if not screen then return end
    if (whispers or 0) == 0 then screen.note:SetText("I'm keeping your spot warm.")
    else
        local who = B.AfkWho()
        screen.note:SetText("Woof! " .. whispers .. (whispers == 1 and " whisper" or " whispers") .. " while you were gone" .. (who ~= "" and (": " .. who) or "."))
    end
end

function B.AfkShow()
    if InCombatLockdown and InCombatLockdown() then return end
    if not screen then Build() end
    if not screen:IsShown() then since, whispers, from = GetTime(), 0, {} end
    local name = UnitName and UnitName("player") or ""
    if issecretvalue and issecretvalue(name) then name = "" end
    screen.name:SetText(name ~= "" and (name .. " is away") or "Away")
    screen.time:SetText("Gone 0s")
    Note()
    wasMoving = Moving()
    screen:Show()
end

function B.AfkHide()
    -- the screen goes the moment I move, so leave the names in chat too
    if screen and screen:IsShown() and (whispers or 0) > 0 and #from > 0 then B.Print("whispers while you were away: " .. B.AfkWho()) end
    preview = nil
    if screen then screen:Hide() end
end

function B.SetAfk(on)
    B.DB().afk = on and true or false
    if not on then B.AfkHide() end
    B.Print(on and "AFK screen on: the dog curls up when you go away" or "AFK screen off")
end

function B.AfkCommand(arg)
    if arg == "on" then B.SetAfk(true)
    elseif arg == "off" then B.SetAfk(false)
    else preview = true; B.AfkShow() end
end

local ev = CreateFrame("Frame")
B.afkEvents = ev
ev:SetScript("OnEvent", function(_, event, unit, sender)
    if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_BN_WHISPER" then
        if screen and screen:IsShown() then whispers = (whispers or 0) + 1; Heard(sender); Note() end
    elseif event == "PLAYER_FLAGS_CHANGED" then
        if unit ~= "player" then return end
        if not Away() then
            dismissed = nil
            if not preview then B.AfkHide() end
        elseif B.AfkOn() and not dismissed and not (screen and screen:IsShown()) then
            B.AfkShow()
        end
    elseif event == "PLAYER_STARTED_MOVING" or event == "PLAYER_STARTED_TURNING" then
        Wake()
    else
        -- a fight or a loading screen
        B.AfkHide()
    end
end)

function B.AfkStart()
    for _, e in ipairs({ "PLAYER_FLAGS_CHANGED", "PLAYER_STARTED_MOVING", "PLAYER_STARTED_TURNING", "PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD",
                         "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    -- a jump on the spot
    if hooksecurefunc and JumpOrAscendStart then hooksecurefunc("JumpOrAscendStart", Wake) end
end
