-- The journal's people, out in the world: who I have passed lately, a pop-up and a tooltip line for someone I know,
-- friend and foe marks (a foe gets a warning sound), and their level-ups. Names are only read; the tooltip gets a line
-- through the game's own after-the-fact hook, and the pop-up is our own frame.
local ADDON, ns = ...
local B = ns.B

local MOST, QUIET = 30, 600          -- nearby list length; seconds before the same person pops up again
local function Readable(v) if v ~= nil and not (issecretvalue and issecretvalue(v)) then return v end end
local function Now() return time and time() or 0 end

local nearby, popped = {}, {}

function B.PopupsOn() return B.DB().journalPopups ~= false end
function B.SetPopups(on) B.DB().journalPopups = on and true or false end
function B.TipsOn() return B.DB().journalTips ~= false end
function B.SetTips(on) B.DB().journalTips = on and true or false end

local WORD = { friend = "Friend", foe = "Foe" }
local TINT = { friend = { 0.5, 0.88, 0.6 }, foe = { 1, 0.35, 0.3 }, known = { 1, 0.85, 0.48 } }

-- one line about someone in the book
function B.JournalKnows(p)
    local bits = { WORD[p.mark] or "In your journal" }
    if (p.grouped or 0) > 0 then bits[#bits + 1] = p.grouped == 1 and "grouped once" or ("grouped " .. p.grouped .. " days") end
    if (p.duels or 0) > 0 then bits[#bits + 1] = (p.won or 0) .. " duels won, " .. (p.lost or 0) .. " lost" end
    return table.concat(bits, ", ")
end

local toast
local function Toast(name, p)
    if not toast then
        toast = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        toast.tile = true
        toast:SetSize(340, 58); toast:SetPoint("TOP", 0, -170); toast:SetFrameStrata("HIGH")
        if toast.SetBackdrop then
            toast:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                                insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            toast:SetBackdropColor(0.06, 0.07, 0.11, 0.94)
            if EverydayRound then EverydayRound(toast, 14) end
        end
        toast.title = toast:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); toast.title:SetPoint("TOP", 0, -10)
        toast.words = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); toast.words:SetPoint("TOP", 0, -34)
        toast.words:SetWidth(316); toast.words:SetWordWrap(false)
        local left = 0
        toast:SetScript("OnShow", function() left = 6 end)
        toast:SetScript("OnUpdate", function(self, gone)
            left = left - gone
            self:SetAlpha(math.max(0, math.min(1, left)))
            if left <= 0 then self:Hide() end
        end)
        toast:Hide()
    end
    local c = TINT[p.mark or "known"]
    if toast.SetBackdropBorderColor then toast:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
    toast.title:SetText(name); toast.title:SetTextColor(c[1], c[2], c[3])
    toast.words:SetText(p.note or B.JournalKnows(p))
    toast:Hide(); toast:Show()
end

-- a level seen on someone in the book: note when it has gone up
local function Level(p, level, name)
    if not level or level <= 0 then return end
    p.metLevel = p.metLevel or level
    if p.level and level > p.level and B.JournalMoment then B.JournalMoment(name, "Reached level " .. level .. ".") end
    if not p.level or level > p.level then p.level = level end
end

-- someone has been seen: by nameplate, mouse, target or in the group
function B.JournalSeen(unit)
    if not B.JournalOn() then return end
    local name, class = B.JournalWho(unit)
    if not name then return end
    local level = UnitLevel and Readable(UnitLevel(unit))
    nearby[name] = { name = name, class = class, level = level, zone = Readable(GetRealZoneText and GetRealZoneText()), t = Now() }
    local count, oldest = 0, nil
    for n, e in pairs(nearby) do count = count + 1; if not oldest or e.t < nearby[oldest].t then oldest = n end end
    if count > MOST then nearby[oldest] = nil end

    local p = B.JournalBook().people[name]
    if not p then return end
    Level(p, level, name)
    if B.JournalMeet then B.JournalMeet(name) end
    if IsInGroup and IsInGroup() and type(unit) == "string" and unit:find("^party") then return end          -- they are right here
    if B.PopupsOn() and (not popped[name] or Now() - popped[name] >= QUIET) then
        popped[name] = Now()
        Toast(name, p)
        if p.mark == "foe" and PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master") end
    end
end

-- the latest first, without those already in the book
function B.JournalNearby()
    local out, people = {}, B.JournalBook().people
    for name, e in pairs(nearby) do if not people[name] then out[#out + 1] = e end end
    table.sort(out, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.name < b.name end)
    return out
end

function B.JournalKeep(name)
    local e = nearby[name]
    local p = B.JournalPerson(name, e and e.class)
    if e then Level(p, e.level, name) end
    return p
end

-- friend, foe or neither
function B.JournalMark(name, mark)
    local p = name and B.JournalBook().people[name]
    if not p then return end
    p.mark = (mark == "friend" or mark == "foe") and mark or nil
    popped[name] = nil
    return true
end

function B.JournalNextMark(name)
    local p = name and B.JournalBook().people[name]
    if p then B.JournalMark(name, p.mark == nil and "friend" or p.mark == "friend" and "foe" or nil) end
end

function B.JournalTooltip(tip)
    if tip ~= GameTooltip or not (B.JournalOn() and B.TipsOn() and tip.GetUnit) then return end
    local _, unit = tip:GetUnit()
    unit = Readable(unit)
    local name = unit and B.JournalWho(unit)
    local p = name and B.JournalBook().people[name]
    if not p then return end
    local c = TINT[p.mark or "known"]
    tip:AddLine(B.JournalKnows(p), c[1], c[2], c[3])
    if p.note then tip:AddLine(p.note, 0.85, 0.85, 0.85, true) end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tip) pcall(B.JournalTooltip, tip) end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "UNIT_LEVEL" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, unit)
    if event == "UPDATE_MOUSEOVER_UNIT" then pcall(B.JournalSeen, "mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then pcall(B.JournalSeen, "target")
    elseif event == "GROUP_ROSTER_UPDATE" then for i = 1, 4 do pcall(B.JournalSeen, "party" .. i) end
    elseif unit then pcall(B.JournalSeen, unit) end
end)
