-- Made from Gabby\Spam.lua by tools/sync_boxerui.ps1: change it there, not here.
BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Spam filters (beta, off until turned on): gold sellers first, then repeated messages and my own blocked words.
-- Lines are dropped on their way in (a chat filter), so they never reach the window. Nothing is ever hidden from friends, guild,
-- group or myself. What was dropped is counted and the last few are kept: /gabby spam shows them.
--   addon.SpamScore(text)        points and the reasons for a line of text (the gold-seller test)
--   addon.SpamBlocked()          the list of recent blocked lines, newest last
local ADDON, host = ...
if host.B.ModuleSkip('Gabby', 'gabby') then return end
host.mods = host.mods or {}
host.mods.Gabby = host.mods.Gabby or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Gabby
local addon = ns.addon
-- the spam filters are switched off and cannot be turned on until they have been proven safe in game
addon.SPAM_ON = false
if addon.chatQuiet then return end

local function DB() return addon.GetDB() end
local function Secret(v) return _G.issecretvalue and _G.issecretvalue(v) or false end

--------------------------------------------------------------------------------
-- The gold-seller test: words they use, each worth points; 3 points or more is spam.
--------------------------------------------------------------------------------
-- (a word is looked for after the letters were cleaned up: colours and links gone, g.o.l.d and g0ld read as gold)
local WORDS = {
    -- { word, points, anchor }: an anchor is a word about money or selling gold; a line needs at least one of them to count as spam
    { "gold", 1, true }, { "powerlevel", 3, true }, { "powerleveling", 3, true }, { "paypal", 3, true }, { "usd", 2, true },
    { "dollar", 2, true }, { "bitcoin", 3, true }, { "crypto", 2, true }, { "per1k", 3, true }, { "per1000", 3, true },
    { "livesupport", 3, true }, { "buygold", 3, true }, { "sellgold", 3, true }, { "1kgold", 3, true }, { "goldprice", 2, true },
    { "cheap", 1 }, { "discount", 2 }, { "coupon", 2 }, { "promo", 2 }, { "bonus", 1 }, { "delivery", 2 }, { "instock", 2 },
    { "safe", 1 }, { "secure", 1 }, { "trusted", 1 }, { "stock", 1 }, { "payment", 1 }, { "boosting", 2 }, { "orders", 1 },
    { "refund", 1 }, { "fast", 1 }, { "price", 1 }, { "service", 1 }, { "eur", 1 }, { "visa", 1 },
}
local DOMAIN = { "www", ".com", "dotcom", ".net", ".org", ".gg", ".shop", ".store", ".top", ".cc", ".io", ".ru", ".to" }

-- the line with colours and links taken out
local function Clean(text)
    text = text:lower()
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|h", ""):gsub("|H[^|]*", "")
    return text
end
-- look-alikes made plain and every separator removed, so "g.o.l.d", "g o l d" and "g0ld" all become "gold"
local LOOK = { ["0"] = "o", ["1"] = "i", ["3"] = "e", ["4"] = "a", ["5"] = "s", ["7"] = "t", ["@"] = "a", ["$"] = "s", ["!"] = "i" }
local function Squash(text)
    local out = text:gsub("[%s%.%-_%*,~`'\"%(%)%[%]{}<>|\\/:;+=#%%^&?]", "")
    return (out:gsub("[01345@$!7]", LOOK))
end
local function Escape(w) return (w:gsub("%p", "%%%0")) end

-- short words only count as a whole word ("eur" is not in "neuro"); long ones also when spaced out ("g o l d")
local function Has(plain, squashed, word)
    local letters = word:gsub("[^%w]", "")
    if #letters <= 4 then
        return plain:find("%f[%w]" .. Escape(word) .. "%f[%W]") ~= nil
    end
    return plain:find(word, 1, true) ~= nil or squashed:find(Squash(word), 1, true) ~= nil
end

function addon.SpamScore(text)
    if type(text) ~= "string" or text == "" then return 0, {} end
    local plain = Clean(text)
    local squashed = Squash(plain)
    local points, why, anchored = 0, {}, false
    local function Add(n, reason, anchor) points = points + n; why[#why + 1] = reason; if anchor then anchored = true end end
    for _, w in ipairs(WORDS) do
        if Has(plain, squashed, w[1]) then Add(w[2], w[1], w[3]) end
    end
    for _, d in ipairs(DOMAIN) do
        if plain:find(d, 1, true) then Add(2, d, true); break end
    end
    -- prices: "$12", "12$", "0.05$/k", and "1k=" or "10k for"
    if plain:find("%d+[%.,]?%d*%s?[$€£]") or plain:find("[$€£]%s?%d") then Add(2, "a price", true) end
    if plain:find("%d+%s?k%s?[=:/]") or plain:find("%d+%s?k%s?for") then Add(1, "per thousand") end
    if not anchored then return 0, {} end            -- a trade line (price, cheap, wts ...) with no gold or money in it is just trade
    return points, why
end
--------------------------------------------------------------------------------
-- What is looked at
--------------------------------------------------------------------------------
local MIN_SCORE = 3
local recent, blocked, count = {}, {}, { gold = 0, repeats = 0, words = 0, sellers = 0 }
local function Short(name) return type(name) == "string" and not Secret(name) and (name:match("^[^%-]+") or name) or nil end

-- people I blocked by hand, or who were caught twice selling: everything from them is dropped. People I said are fine are never touched.
function addon.SpamBlockName(name)
    local short = Short(name)
    if not short then return end
    local db = DB()
    db.spamSellers = db.spamSellers or {}
    db.spamSellers[short] = true
    if db.spamAllow then db.spamAllow[short] = nil end
    addon.Print(short .. " is blocked as a seller (undo: /gabby spam allow " .. short .. ")")
end
function addon.SpamAllow(name)
    local short = Short(name)
    if not short then return end
    local db = DB()
    db.spamAllow = db.spamAllow or {}
    db.spamAllow[short] = true
    if db.spamSellers then db.spamSellers[short] = nil end
    if db.spamStrikes then db.spamStrikes[short] = nil end
    addon.Print(short .. " will not be filtered any more")
end
function addon.SpamBlocked() return blocked end
function addon.SpamCounts() return count end

local function Remember(kind, author, text, why)
    count[kind] = (count[kind] or 0) + 1
    blocked[#blocked + 1] = { kind = kind, author = author, text = text, why = why }
    if #blocked > 30 then table.remove(blocked, 1) end
end

local function Me()
    local n = UnitName and UnitName("player")
    return type(n) == "string" and n or nil
end

-- friends, guild and group are never filtered
local function Trusted(guid, author)
    if type(guid) == "string" and not Secret(guid) then
        if C_FriendList and C_FriendList.IsFriend then
            local ok, yes = pcall(C_FriendList.IsFriend, guid)
            if ok and yes then return true end
        end
        if C_GuildInfo and C_GuildInfo.MemberExistsByGUID then
            local ok, yes = pcall(C_GuildInfo.MemberExistsByGUID, guid)
            if ok and yes then return true end
        end
        if IsGuildMember then
            local ok, yes = pcall(IsGuildMember, guid)
            if ok and yes then return true end
        end
    end
    local short = type(author) == "string" and author:match("^[^%-]+")
    if short and UnitInParty and UnitInParty(short) then return true end
    return false
end

local function Normal(text)
    return Squash(Clean(text)):sub(1, 120)
end

local function Words(db)
    local list = {}
    for w in tostring(db.spamWords or ""):gmatch("[^,]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if w ~= "" then list[#list + 1] = w end
    end
    return list
end

local lastCheck = 0
local function Filter(_, event, msg, author, ...)
    local db = DB()
    if not addon.SPAM_ON or not db or db.spam ~= true then return false end      -- switched off for now: see SPAM_ON
    if type(msg) ~= "string" or Secret(msg) then return false end
    if type(author) == "string" and not Secret(author) then
        local me = Me()
        if me and (author == me or author:match("^[^%-]+") == me) then return false end
    end
    local guid = select(10, ...)
    local trusted = Trusted(guid, author)
    if trusted then return false end
    local who = Short(author)
    if who and db.spamAllow and db.spamAllow[who] then return false end
    local publicEvent = (event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" or event == "CHAT_MSG_EMOTE")
    local whisperEvent = (event == "CHAT_MSG_WHISPER")
    if not (publicEvent or whisperEvent) then return false end

    -- 0. someone already known as a seller
    if who and db.spamSellers and db.spamSellers[who] and (publicEvent or whisperEvent) then
        Remember("sellers", author, msg, "a known seller")
        return true
    end
    -- 1. gold sellers (caught twice: blocked from then on)
    if db.spamGold ~= false then
        local points, why = addon.SpamScore(msg)
        if points >= MIN_SCORE then
            Remember("gold", author, msg, table.concat(why, ", "))
            if who then
                db.spamStrikes = db.spamStrikes or {}
                db.spamStrikes[who] = (db.spamStrikes[who] or 0) + 1
                if db.spamStrikes[who] >= 2 then db.spamSellers = db.spamSellers or {}; db.spamSellers[who] = true end
            end
            return true
        end
    end
    -- 2. my own words
    if db.spamWordsOn == true then
        local plain = Clean(msg)
        for _, w in ipairs(Words(db)) do
            if plain:find(w, 1, true) then
                Remember("words", author, msg, w)
                return true
            end
        end
    end
    -- 3. the same thing said again (public chat only): by anyone, within a minute
    if db.spamRepeats ~= false and publicEvent and #msg >= 12 then
        local now = GetTime and GetTime() or 0
        local key = Normal(msg)
        local when = recent[key]
        if when and now - when < (tonumber(db.spamRepeatSeconds) or 60) then
            recent[key] = now
            Remember("repeats", author, msg, "said again")
            return true
        end
        recent[key] = now
        if now - lastCheck > 120 then          -- forget what is old
            lastCheck = now
            for k, t in pairs(recent) do if now - t > 300 then recent[k] = nil end end
        end
    end
    return false
end
addon.SpamFilter = Filter

-- No message filter on the game's chat (it would taint it): Gabby's window asks this about each line it takes in.
function addon.SpamLine(line)
    if type(line) ~= "string" or (_G.issecretvalue and _G.issecretvalue(line)) then return false end
    local author, msg = line:match("|Hplayer:([^:|]+)[^|]*|h.-|h.-: (.*)$")
    if not author then return false end
    local event
    if line:find("To |Hplayer") then return false
    elseif line:find(" whispers: ") then event = "CHAT_MSG_WHISPER"
    elseif line:find(" yells: ") then event = "CHAT_MSG_YELL"
    elseif line:find(" says: ") then event = "CHAT_MSG_SAY"
    elseif line:find("|Hchannel:channel") then event = "CHAT_MSG_CHANNEL"
    else return false end
    return Filter(nil, event, msg, author) and true or false
end
--------------------------------------------------------------------------------
-- /gabby spam
--------------------------------------------------------------------------------
local win
function addon.SpamReport()
    if not CreateFrame then return end
    if not win then
        win = CreateFrame("Frame", "GabbySpamWindow", UIParent)
        win:SetSize(560, 400)
        win:SetPoint("CENTER")
        win:SetFrameStrata("DIALOG")
        win:SetMovable(true)
        win:EnableMouse(true)
        win:RegisterForDrag("LeftButton")
        win:SetScript("OnDragStart", function(self) self:StartMoving() end)
        win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        local bg = win:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        if EverydayKit and EverydayKit.Soften then EverydayKit.Soften(bg) end bg:SetColorTexture(0.04 * BoxerUITint[1], 0.06 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.96)
        win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        win.title:SetPoint("TOPLEFT", 14, -12)
        win.sub = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        win.sub:SetPoint("TOPLEFT", 14, -34)
        win.rows = {}
        for i = 1, 12 do
            local row = CreateFrame("Frame", nil, win)
            row:SetSize(530, 26)
            row:SetPoint("TOPLEFT", 14, -56 - (i - 1) * 27)
            row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.text:SetPoint("LEFT", 0, 0)
            row.text:SetWidth(430)
            row.text:SetJustifyH("LEFT")
            row.allow = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.allow:SetSize(84, 20)
            row.allow:SetPoint("RIGHT", 0, 0)
            row.allow:SetText("Not spam")
            win.rows[i] = row
        end
        local close = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        close:SetSize(80, 22)
        close:SetPoint("BOTTOMRIGHT", -14, 12)
        close:SetText("Close")
        close:SetScript("OnClick", function() win:Hide() end)
    end
    win.title:SetText("Gabby: blocked spam (beta)")
    win.sub:SetText(string.format("Since you logged in: %d gold-seller, %d repeated, %d by your words, %d from known sellers. Newest first.", count.gold, count.repeats, count.words, count.sellers))
    local shown = 0
    for i = #blocked, 1, -1 do
        shown = shown + 1
        local row = win.rows[shown]
        if not row then break end
        local b = blocked[i]
        local who = Short(b.author) or "?"
        row.text:SetText(string.format("|cffffd070%s|r [%s] %s", who, b.kind, (b.text:gsub("|", "||")):sub(1, 90)))
        row.allow:SetScript("OnClick", function() addon.SpamAllow(who); addon.SpamReport() end)
        row:Show()
    end
    if shown == 0 then win.rows[1].text:SetText("Nothing blocked yet."); win.rows[1].allow:Hide(); win.rows[1]:Show(); shown = 1 else win.rows[1].allow:Show() end
    for i = shown + 1, #win.rows do win.rows[i]:Hide() end
    win:Show()
end
-- reached the end of the file without an error
do addon.loaded = addon.loaded or {}; addon.loaded["Spam.lua"] = true end
