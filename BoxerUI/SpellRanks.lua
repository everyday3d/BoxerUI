BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Old spell ranks on your action bars: after a trainer visit (and at login) it looks for a button holding a lower rank than
-- you know, and offers to put the best one there. Nothing changes without a click; "Keep these" stops it asking about ranks
-- you hold low on purpose. Out of combat only. The idea is from OneForAll (Smoergi, GPL-3.0).
--   /boxer ranks
local ADDON, ns = ...
local B = ns.B

function B.RanksOn() return B.DB().rankCheck ~= false end
function B.SetRanks(on) B.DB().rankCheck = on and true or false; B.Print("Old spell rank check " .. (on and "on" or "off")) end

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function RankOf(sub) return tonumber(type(sub) == "string" and not Secret(sub) and sub:match("(%d+)") or nil) end

-- the highest rank of every spell in the book: name -> { rank, id }
local function Best()
    local best = {}
    local book = C_SpellBook
    if not (book and book.GetNumSpellBookSkillLines) then return best end
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    for line = 1, book.GetNumSpellBookSkillLines() do
        local li = book.GetSpellBookSkillLineInfo(line)
        for i = (li and li.itemIndexOffset or 0) + 1, (li and (li.itemIndexOffset or 0) + (li.numSpellBookItems or 0) or 0) do
            local info = book.GetSpellBookItemInfo(i, bank)
            local rank = info and RankOf(info.subName)
            local id = info and (info.spellID or info.actionID)
            local future = info and Enum and Enum.SpellBookItemType and info.itemType == Enum.SpellBookItemType.FutureSpell
            if rank and id and info.name and not future and not Secret(info.name) and (not best[info.name] or best[info.name].rank < rank) then
                best[info.name] = { rank = rank, id = id }
            end
        end
    end
    return best
end

-- the spell a slot really casts: the game's action info can name the first rank, the slot's tooltip names the right one
local function SlotSpell(slot, id)
    if C_TooltipInfo and C_TooltipInfo.GetAction then
        local ok, d = pcall(C_TooltipInfo.GetAction, slot)
        if ok and d and d.id and not Secret(d.id) then return d.id end
    end
    return id
end

local function Keep() local db = B.DB(); db.rankKeep = db.rankKeep or {}; return db.rankKeep end

-- { id, name, rank, newID, newRank, slots } for each lower rank on the bars
function B.RankScan()
    local out, byID = {}, {}
    if not (GetActionInfo and C_Spell) then return out end
    local best, keep = Best(), Keep()
    for slot = 1, 180 do
        -- 121-144 are the game's override pages, not bars of yours
        local kind, id
        if slot <= 120 or slot >= 145 then kind, id = GetActionInfo(slot) end
        if not Secret(kind) and kind == "spell" and not Secret(id) then
            id = SlotSpell(slot, id)
            if not keep[id] then
                local e = byID[id]
                if not e then
                    local name = C_Spell.GetSpellName(id)
                    local rank = RankOf(C_Spell.GetSpellSubtext(id))
                    local top = name and not Secret(name) and best[name]
                    if rank and top and top.rank > rank and top.id ~= id then
                        e = { id = id, name = name, rank = rank, newID = top.id, newRank = top.rank, slots = {} }
                        byID[id] = e; out[#out + 1] = e
                    end
                end
                if e then e.slots[#e.slots + 1] = slot end
            end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- put the best rank where the old one was; returns how many buttons changed
function B.RankUpdate(list)
    if InCombatLockdown and InCombatLockdown() then B.Print("After the fight."); return 0 end
    local n = 0
    for _, e in ipairs(list) do
        for _, slot in ipairs(e.slots) do
            ClearCursor()
            C_Spell.PickupSpell(e.newID)
            if GetCursorInfo() then PlaceAction(slot); n = n + 1 end
            ClearCursor()      -- the old rank lands on the cursor: let it go
        end
    end
    return n
end

local card, current
local seen = {}

local function Button(parent, label, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 24); b:SetText(label)
    return b
end

local function Show(list)
    current = list
    if not card then
        card = CreateFrame("Frame", "BoxerUIRanks", UIParent, "BackdropTemplate")
        card:SetWidth(420); card:SetPoint("CENTER", 0, 120); card:SetFrameStrata("FULLSCREEN_DIALOG"); card:EnableMouse(true)
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        card:SetBackdropColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.11 * BoxerUITint[3], 0.97); card:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.8)
        local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -14); title:SetText("Woof! Old spell ranks on your bars")
        card.body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        card.body:SetPoint("TOPLEFT", 16, -44); card.body:SetWidth(388); card.body:SetJustifyH("LEFT"); card.body:SetSpacing(3)
        local update = Button(card, "Update all", 120)
        update:SetPoint("BOTTOMRIGHT", -14, 14)
        update:SetScript("OnClick", function()
            local n = B.RankUpdate(current)
            if n > 0 then B.Print(n .. (n == 1 and " button" or " buttons") .. " now on the best rank."); card:Hide() end
        end)
        local keep = Button(card, "Keep these", 110)
        keep:SetPoint("RIGHT", update, "LEFT", -8, 0)
        keep:SetScript("OnClick", function() for _, e in ipairs(current) do Keep()[e.id] = true end; card:Hide() end)
        local later = Button(card, "Later", 80)
        later:SetPoint("RIGHT", keep, "LEFT", -8, 0)
        later:SetScript("OnClick", function() card:Hide() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIRanks") end
    end
    local lines = {}
    for i = 1, math.min(10, #list) do
        local e = list[i]
        lines[#lines + 1] = string.format("%s   rank %d  >  |cffffd35a%d|r%s", e.name, e.rank, e.newRank, #e.slots > 1 and ("  (" .. #e.slots .. " buttons)") or "")
    end
    if #list > 10 then lines[#lines + 1] = "and " .. (#list - 10) .. " more" end
    card.body:SetText(table.concat(lines, "\n"))
    card:SetHeight(100 + #lines * 17)
    card:Show()
end

local function Key(e) return e.id .. ">" .. e.newID end

-- asked for by name: always answers; by itself: only about something not asked before
function B.RankCheck(asked, list)
    if InCombatLockdown and InCombatLockdown() then if asked then B.Print("After the fight.") end return end
    list = list or B.RankScan()
    if #list == 0 then
        if card then card:Hide() end
        if asked then B.Print("Every button is on the best rank you know.") end
        return
    end
    local new = false
    for _, e in ipairs(list) do if not seen[Key(e)] then new = true; seen[Key(e)] = true end end
    if new or asked then Show(list) end
end

local token = 0
local function Later(delay, login)
    if not (C_Timer and C_Timer.After) then return end
    token = token + 1
    local mine = token
    C_Timer.After(delay, function()
        if mine ~= token or not B.RanksOn() then return end
        if not login then B.RankCheck(); return end
        -- just after login the bars can still read as rank 1: look twice and believe only what both looks saw
        local first = {}
        for _, e in ipairs(B.RankScan()) do first[Key(e)] = true end
        C_Timer.After(12, function()
            local both = {}
            for _, e in ipairs(B.RankScan()) do if first[Key(e)] then both[#both + 1] = e end end
            B.RankCheck(false, both)
        end)
    end)
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event)
    if not B.RanksOn() then return end
    if event == "PLAYER_ENTERING_WORLD" then ev:UnregisterEvent(event); Later(10, true)
    else Later(4) end
end)

function B.RanksStart()
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "LEARNED_SPELL_IN_TAB", "TRAINER_CLOSED" }) do pcall(ev.RegisterEvent, ev, e) end
end
