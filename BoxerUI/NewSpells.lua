-- What a level teaches, on a panel under the level-up card. Two places tell me: the class trainer's window, which I
-- note down whenever it is open (for every character of that class), and the spellbook's own list of what is still to
-- come, where the game gives one. Only reads them: nothing is bought or trained for you.
local ADDON, ns = ...
local B = ns.B

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Readable(v) if v ~= nil and not Secret(v) then return v end end

local function Known()
    local class = (UnitClass and select(2, UnitClass("player"))) or "?"
    local db = B.DB()
    db.trainerSpells = db.trainerSpells or {}
    db.trainerSpells[class] = db.trainerSpells[class] or {}
    return db.trainerSpells[class]
end

-- the trainer's window is open: note every class skill in it with the level it needs
function B.ReadClassTrainer()
    if IsTradeskillTrainer and IsTradeskillTrainer() then return end          -- a profession trainer
    if not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceLevelReq) then return end
    local known = Known()
    for i = 1, (GetNumTrainerServices() or 0) do
        local name, rank, kind = GetTrainerServiceInfo(i)
        local ok, level = pcall(GetTrainerServiceLevelReq, i)
        level = ok and tonumber(level) or 0
        if Readable(name) and kind ~= "header" and level > 0 then
            local icon = GetTrainerServiceIcon and GetTrainerServiceIcon(i)
            local cost = GetTrainerServiceCost and GetTrainerServiceCost(i)
            rank = type(rank) == "string" and rank or ""
            local old = known[name .. "|" .. rank] or {}
            known[name .. "|" .. rank] = { name = name, rank = rank, level = level, icon = icon or old.icon, cost = tonumber(cost) or old.cost }
        end
    end
end

-- the spellbook's spells that are not mine yet, when the game lists them with a level
local function FromBook()
    local out = {}
    local book = C_SpellBook
    if not (book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemLevelLearned and Enum and Enum.SpellBookItemType) then return out end
    local bank = (Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    for line = 1, book.GetNumSpellBookSkillLines() do
        local li = book.GetSpellBookSkillLineInfo(line)
        local first = li and li.itemIndexOffset or 0
        for i = first + 1, first + (li and li.numSpellBookItems or 0) do
            local info = book.GetSpellBookItemInfo(i, bank)
            if info and info.itemType == Enum.SpellBookItemType.FutureSpell and Readable(info.name) then
                local ok, level = pcall(book.GetSpellBookItemLevelLearned, i, bank)
                level = ok and tonumber(Readable(level)) or 0
                if level > 0 then out[#out + 1] = { name = info.name, rank = info.subName or "", level = level, icon = info.iconID } end
            end
        end
    end
    return out
end

local function Has(id)
    local fn = IsPlayerSpell or IsSpellKnown
    if not fn or id < 0 then return false end
    local ok, v = pcall(fn, id)
    return ok and Readable(v) and true or false
end

local function Ask(fn, id)
    if not fn or id < 0 then return nil end
    local ok, v = pcall(fn, id)
    return ok and Readable(v) or nil
end

local function Among(value, list)
    for _, v in ipairs(list) do if v == value then return true end end
    return false
end

-- is this one for me: my side, my race, and a talent's ranks only once I have the talent
local function Mine(s, faction, race)
    if s.faction and s.faction ~= faction then return false end
    if s.race and s.race ~= race then return false end
    if s.races and not Among(race, s.races) then return false end
    if s.talent and not Has(s.talent) then
        for _, id in ipairs(s.needs or {}) do if Has(id) then return true end end
        return false
    end
    return true
end

-- the list that comes with BoxerUI (SpellData.lua), so a level shows its spells before any trainer visit
local function FromList()
    local out = {}
    local class = UnitClass and select(2, UnitClass("player"))
    local data = B.SpellData and class and B.SpellData[class]
    if not data then return out end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local race = UnitRace and select(3, UnitRace("player"))
    for level, list in pairs(data) do
        for _, s in ipairs(list) do
            if Mine(s, faction, race) then
                local name = Ask(C_Spell and C_Spell.GetSpellName, s.id) or s.name
                if name then
                    out[#out + 1] = { id = s.id, name = name, level = level, cost = s.cost,
                                      rank = Ask(C_Spell and C_Spell.GetSpellSubtext, s.id) or "",
                                      icon = Ask(C_Spell and C_Spell.GetSpellTexture, s.id) }
                end
            end
        end
    end
    return out
end

-- what that level brings; with nothing, the next level that brings something; known is false when I have no list at all
function B.NewSpells(level)
    local list, after, any = {}, nil, false
    local seen = {}
    local function Look(s)
        any = true
        if s.level == level and not seen[s.name .. "|" .. s.rank] then
            seen[s.name .. "|" .. s.rank] = true
            list[#list + 1] = s
        elseif s.level > level and (not after or s.level < after) then after = s.level end
    end
    -- what my own trainer and spellbook say wins over the list that came with BoxerUI
    local told = {}
    local function Told(s)
        told[s.name .. "|" .. s.rank] = true
        told[s.name .. "@" .. s.level] = true
        Look(s)
    end
    for _, s in pairs(Known()) do Told(s) end
    for _, s in ipairs(FromBook()) do Told(s) end
    for _, s in ipairs(FromList()) do
        if not (told[s.name .. "@" .. s.level] or (s.rank ~= "" and told[s.name .. "|" .. s.rank])) then Look(s) end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list, after, any
end

local function Coins(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    return ("%dg %ds %dc"):format(math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100)
end

local PER_ROW, SIZE, STEP = 7, 30, 36

local function Icon(panel, i)
    local b = panel.icons[i]
    if b then return b end
    b = CreateFrame("Button", nil, panel)
    b.tile = true                                   -- BoxerUI's skin leaves it alone
    b:SetSize(SIZE, SIZE)
    b.art = b:CreateTexture(nil, "ARTWORK"); b.art:SetAllPoints(); b.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b:SetScript("OnEnter", function(self)
        local s = self.spell
        if not (s and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(s.name)
        if s.rank ~= "" then GameTooltip:AddLine(s.rank, 0.7, 0.7, 0.7) end
        if s.cost and s.cost > 0 then GameTooltip:AddLine("Costs " .. Coins(s.cost), 1, 1, 1) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    panel.icons[i] = b
    return b
end

function B.NewSpellStrip(card, level)
    local panel = card.spellPanel
    if not panel then
        panel = CreateFrame("Frame", nil, card, "BackdropTemplate")
        panel:SetPoint("TOP", card, "BOTTOM", 0, -4)
        panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        panel:SetBackdropColor(0.02, 0.03, 0.05, 0.92)
        panel:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7)
        panel.head = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        panel.head:SetPoint("TOP", 0, -9); panel.head:SetWidth(256)
        panel.foot = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        panel.foot:SetPoint("BOTTOM", 0, 8); panel.foot:SetWidth(256)
        panel.icons = {}
        card.spellPanel = panel
    end
    local list, after, any = B.NewSpells(level)
    local shown = math.min(#list, PER_ROW * 3)
    local total = 0
    for i = 1, shown do total = total + (list[i].cost or 0) end
    for i = 1, shown do
        local b, row = Icon(panel, i), math.floor((i - 1) / PER_ROW)
        local inRow = math.min(PER_ROW, shown - row * PER_ROW)
        b.spell = list[i]
        b.art:SetTexture(list[i].icon or "Interface\\Icons\\INV_Misc_Book_09")
        b:ClearAllPoints()
        b:SetPoint("TOP", panel, "TOP", ((i - 1) % PER_ROW - (inRow - 1) / 2) * STEP, -28 - row * STEP)
        b:Show()
    end
    for i = shown + 1, #panel.icons do panel.icons[i]:Hide() end

    local head, foot = "New at your trainer", ""
    if shown > 0 then
        if total > 0 then foot = "All of it: " .. Coins(total) end
        if #list > shown then foot = foot .. " (and " .. (#list - shown) .. " more)" end
    elseif after then head = "Nothing new at " .. level .. ". Next spells at level " .. after .. "."
    elseif any then head = "Nothing new to learn. Good dog."
    else head = "Visit your class trainer once and I'll show what each level brings." end
    panel.head:SetText(head)
    panel.foot:SetText(foot)
    local rows = math.ceil(shown / PER_ROW)
    panel:SetSize(280, shown > 0 and (34 + rows * STEP + (foot ~= "" and 18 or 0)) or 44)
    panel:Show()
end

-- ask the game ahead of time for the next level's spells, so names and ranks are there when the card comes up
local function Warm()
    if not (C_Spell and C_Spell.RequestLoadSpellData and UnitLevel and UnitClass) then return end
    local class = select(2, UnitClass("player"))
    local data = B.SpellData and class and B.SpellData[class]
    local level = UnitLevel("player") or 0
    for l = level, level + 2 do
        for _, s in ipairs(data and data[l] or {}) do if s.id > 0 then pcall(C_Spell.RequestLoadSpellData, s.id) end end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TRAINER_SHOW")
ev:RegisterEvent("TRAINER_UPDATE")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:SetScript("OnEvent", function(_, event)
    if event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then pcall(B.ReadClassTrainer) else pcall(Warm) end
end)
