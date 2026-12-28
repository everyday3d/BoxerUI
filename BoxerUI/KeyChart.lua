BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Keys and attunements: what you have, what you are part way through, and which guildmates (also running BoxerUI) have it.
-- The classic ones only; whatever Forever adds of its own is not listed yet. Idea from OneForAll (Smoergi).
--   /boxer keys
local ADDON, ns = ...
local B = ns.B
local PREFIX = "BXUKEY"

-- quest = any of these finished; item = any of these carried or banked. Order is what is sent to the guild: add at the end.
B.KEYS = {
    { name = "Gnomeregan Workshop Key", art = "Gnomeregan", item = { 6893 }, where = "Gnomeregan back door" },
    { name = "The Scarlet Key", art = "Scarlet Monastery", item = { 7146 }, where = "Scarlet Monastery armory and cathedral" },
    { name = "Mallet of Zul'Farrak", art = "Zul'Farrak", item = { 9240 }, where = "Gahz'rilla in Zul'Farrak" },
    { name = "Scepter of Celebras", art = "Maraudon", item = { 17191 }, where = "Maraudon's inner gate" },
    { name = "Shadowforge Key", art = "Blackrock Depths", item = { 11000 }, where = "Blackrock Depths" },
    { name = "Crescent Key", art = "Dire Maul", item = { 18249 }, where = "Dire Maul" },
    { name = "Key to the City", art = "Stratholme", item = { 12382 }, where = "Stratholme" },
    { name = "Skeleton Key (Scholomance)", art = "Scholomance", item = { 13704 }, quest = { 5505, 5511 }, where = "Scholomance" },
    { name = "Seal of Ascension", art = "Blackrock Spire", item = { 12344 }, quest = { 4742, 4743 }, where = "Upper Blackrock Spire" },
    { name = "Molten Core attunement", icon = "Interface\\Icons\\Spell_Fire_LavaSpawn", art = "Molten Core", quest = { 7848 }, where = "the short way into Molten Core" },
    { name = "Onyxia: Drakefire Amulet", art = "Blackrock Spire", item = { 16309 }, quest = { 6502, 6602 }, where = "Onyxia's Lair" },
    { name = "Blackwing Lair attunement", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01", art = "Blackwing Lair", quest = { 7761 }, where = "the orb in Upper Blackrock Spire" },
    { name = "Naxxramas attunement", icon = "Interface\\Icons\\Spell_Shadow_RaiseDead", art = "Naxxramas", quest = { 9121, 9122, 9123 }, where = "Naxxramas" },
}

local function Count(id)
    local f = (C_Item and C_Item.GetItemCount) or GetItemCount
    return f and f(id, true) or 0
end

function B.HasKey(k)
    for _, id in ipairs(k.item or {}) do if Count(id) > 0 then return true end end
    for _, id in ipairs(k.quest or {}) do
        if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) then return true end
    end
    return false
end

local function Working(k)
    for _, id in ipairs(k.quest or {}) do if C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id) then return true end end
end

function B.KeyString()
    local s = {}
    for i, k in ipairs(B.KEYS) do s[i] = B.HasKey(k) and "1" or "0" end
    return table.concat(s)
end

local others = {}           -- guildmate -> their string
B.keyOthers = others

local function Send(msg)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage and IsInGuild and IsInGuild()) then return end
    pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "GUILD")
end

function B.KeyHeard(msg, sender)
    if type(msg) ~= "string" or type(sender) ~= "string" then return end
    if issecretvalue and (issecretvalue(msg) or issecretvalue(sender)) then return end
    local who = sender:match("^[^-]+") or sender
    if who == UnitName("player") then return end
    if msg == "Q" then
        Send("K" .. B.KeyString())
    else
        local bits = msg:match("^K([01]+)$")
        if bits then others[who] = bits; if B.keyShow then B.keyShow() end end
    end
end

function B.KeyLines()
    local out = {}
    for i, k in ipairs(B.KEYS) do
        local mine = B.HasKey(k)
        local state = mine and "|cff7ce38bhave it|r" or (Working(k) and "|cffffd35aon the quest|r" or "|cffd98080not yet|r")
        out[#out + 1] = k.name .. "   " .. state .. "   |cff9fb0bd" .. k.where .. "|r"
        local who = {}
        for name, bits in pairs(others) do if bits:sub(i, i) == "1" then who[#who + 1] = name end end
        if #who > 0 then
            table.sort(who)
            out[#out + 1] = "      |cff" .. BoxerUIAccent.hex .. "guild:|r " .. table.concat(who, ", ", 1, math.min(#who, 8)) .. (#who > 8 and (" and " .. (#who - 8) .. " more") or "")
        end
    end
    return out
end

local ui
local function Icon(k)
    local id = k.item and k.item[1]
    local art = id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
    return art or k.icon or "Interface\\Icons\\INV_Misc_Key_14"
end

function B.keyShow()
    if not ui then return end
    local have = 0
    for i, k in ipairs(B.KEYS) do
        local c = ui.cards[i]
        local mine = B.HasKey(k)
        if mine then have = have + 1 end
        c.icon:SetTexture(Icon(k))
        local picture = B.PrepArt and B.PrepArt(k.art)
        if picture then
            c.art:SetTexture(picture); c.art:SetTexCoord(0.04, 0.96, 0.32, 0.72); c.art:SetAlpha(mine and 0.55 or 0.25); c.art:Show()
        else c.art:Hide() end
        if c.icon.SetDesaturated then c.icon:SetDesaturated(not mine) end
        local r, g, b, word = 0.55, 0.6, 0.66, "not yet"
        if mine then r, g, b, word = 0.49, 0.89, 0.55, "have it"
        elseif Working(k) then r, g, b, word = 1, 0.82, 0.35, "on the quest" end
        c.stripe:SetColorTexture(r, g, b, 0.95)
        c.check:SetShown(mine and true or false)
        c.state:SetText(word); c.state:SetTextColor(r, g, b)
        c.name:SetText(k.name); c.name:SetTextColor(mine and 1 or 0.85, mine and 0.86 or 0.88, mine and 0.4 or 0.92)
        local who = {}
        for name, bits in pairs(others) do if bits:sub(i, i) == "1" then who[#who + 1] = name end end
        table.sort(who)
        if #who > 0 then c.note:SetText("|cff" .. BoxerUIAccent.hex .. "Guild:|r " .. table.concat(who, ", ")) else c.note:SetText(k.where) end
    end
    ui.sum:SetText(have .. " of " .. #B.KEYS .. " collected")
    ui.fill:SetShown(have > 0); ui.fill:SetWidth(math.max(0.01, 702 * have / #B.KEYS))
end

local function Build(f)
    ui = { cards = {} }
    local top = B.Card(f, 704, 40)
    top:SetPoint("TOPLEFT", 0, 0)
    ui.sum = B.Text(top, "GameFontNormalLarge", 14, 9, 400)
    local track = top:CreateTexture(nil, "BORDER")
    track:SetPoint("BOTTOMLEFT", 1, 1); track:SetSize(702, 6); track:SetColorTexture(0, 0, 0, 0.7)
    ui.fill = top:CreateTexture(nil, "ARTWORK"); ui.fill:SetPoint("BOTTOMLEFT", 1, 1); ui.fill:SetHeight(6); ui.fill:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    for i in ipairs(B.KEYS) do
        local c = B.Card(f, 349, 52)
        c:SetPoint("TOPLEFT", ((i - 1) % 2) * 355, -48 - math.floor((i - 1) / 2) * 56)
        c.art = c:CreateTexture(nil, "BACKGROUND", nil, 1); c.art:SetPoint("TOPLEFT", 1, -1); c.art:SetPoint("BOTTOMRIGHT", -1, 1)
        c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(36, 36); c.icon:SetPoint("LEFT", 12, 0)
        if c.icon.SetTexCoord then c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        -- the green tick on the corner of its picture, once it is yours
        c.check = c:CreateTexture(nil, "OVERLAY"); c.check:SetSize(24, 24); c.check:SetPoint("BOTTOMRIGHT", c.icon, "BOTTOMRIGHT", 7, -5)
        c.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        c.name = B.Text(c, "GameFontNormal", 58, 8, 212)
        c.note = B.Text(c, "GameFontHighlightSmall", 58, 30, 282)
        c.state = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.state:SetPoint("TOPRIGHT", -9, -9)
        ui.cards[i] = c
    end
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "keys", label = "Keys & attunes", icon = "keybind",
    about = "Which keys and attunements you have, and who in the guild has them (they need BoxerUI too).",
    build = Build,
    refresh = function() B.keyShow(); Send("Q") end,
}

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, _, prefix, msg, _, sender)
    if prefix == PREFIX then B.KeyHeard(msg, sender) end
end)

function B.KeysStart()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
end
