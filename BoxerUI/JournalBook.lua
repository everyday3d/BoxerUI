-- The journal's window: the ledger's leather book with two tabs. "My story" shows two days to a spread; "People" has the
-- names on the left and one person's page on the right, with a line for your own note. Our own window throughout.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\ledger_"
local ROWS = 9
local ROOM = 206                                          -- how tall the writing on one page may be
local INK, FAINT, RED, GOLD = { 0.16, 0.08, 0.02 }, { 0.27, 0.16, 0.05 }, { 0.5, 0.15, 0.1 }, { 1, 0.85, 0.48 }

local book
local view, spread, top, chosen = "story", 0, 0, nil

local function Say(f, size, x, y, anchor, colour, width)
    local s = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    s:SetPoint(anchor or "TOPLEFT", f, "TOPLEFT", x, -y)
    if s.SetFont then
        if size >= 16 then s:SetFont("Fonts\\MORPHEUS.TTF", size, "")
        else s:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", math.max(size, 11), "") end
    end
    s:SetTextColor(colour[1], colour[2], colour[3])
    s:SetShadowColor(0, 0, 0, 0)
    if width then s:SetWidth(width); s:SetJustifyH("LEFT"); s:SetJustifyV("TOP") end
    return s
end

local function Word(f, label, size, point, x, y, colour, fn)
    local b = CreateFrame("Button", nil, f)
    b.tile = true
    b:SetSize(120, 20)
    b:SetPoint(point, f, "TOPLEFT", x, -y)
    local t = Say(b, size, 0, 0, "TOPLEFT", colour)
    t:ClearAllPoints(); t:SetPoint(point == "TOPRIGHT" and "RIGHT" or point == "TOPLEFT" and "LEFT" or "CENTER")
    t:SetText(label)
    b.words = t
    b:SetScript("OnClick", fn)
    return b
end

-- the people, the ones seen last at the top
local function People()
    local out = {}
    for name, p in pairs(B.JournalBook().people) do out[#out + 1] = { name = name, p = p } end
    table.sort(out, function(a, b) if (a.p.last or 0) ~= (b.p.last or 0) then return (a.p.last or 0) > (b.p.last or 0) end return a.name < b.name end)
    return out
end

-- A long day runs on over as many pages as it needs, so nothing is cut off with "..."
local cache = setmetatable({}, { __mode = "k" })
local function Height(text)
    book.measure:SetText(text)
    local h = book.measure.GetStringHeight and book.measure:GetStringHeight()
    if type(h) == "number" and h > 0 then return h end
    local rows = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do rows = rows + math.max(1, math.ceil(#line / 28)) end
    return rows * 15
end

local function Sheets(d)
    local lines = B.JournalDay(d)
    local key = table.concat(lines, "\n")
    local c = cache[d]
    if c and c.key == key then return c end
    c = { key = key }
    local text
    for _, line in ipairs(lines) do
        local longer = text and (text .. "\n" .. line) or line
        if text and Height(longer) > ROOM then
            c[#c + 1] = { d = d, text = text }
            text = line
        else
            text = longer
        end
    end
    c[#c + 1] = { d = d, text = text or "", last = true }
    for i = 2, #c do c[i].more = true end
    cache[d] = c
    return c
end

local function SaveNote()
    if book and chosen then B.JournalNote(chosen, book.note:GetText()) end
end

local function Build()
    local f = CreateFrame("Frame", "BoxerUIJournal", UIParent)
    f:SetSize(512, 512)
    f:SetScale(1.1)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        if view == "story" then spread = spread + delta else top = top - delta end
        B.JournalDraw()
    end)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(MEDIA .. "book"); bg:SetAllPoints()
    if UISpecialFrames then
        local n, sc = "BoxerUIJournal", securecallfunction or function(fn, ...) return fn(...) end
        if _G[n] then sc(rawset, _G, n, _G[n]) end
        sc(table.insert, UISpecialFrames, n)
    end
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -36)

    f.title = Say(f, 19, 256, 36, "CENTER", GOLD); f.title:SetText("Adventure Journal")
    f.storyTab = Word(f, "My story", 14, "TOPLEFT", 58, 446, GOLD, function() SaveNote(); view = "story"; B.JournalDraw() end)
    f.peopleTab = Word(f, "People", 14, "TOPRIGHT", 454, 446, GOLD, function() view = "people"; B.JournalDraw() end)

    f.nearTab = Word(f, "Nearby", 14, "TOP", 320, 446, GOLD, function() SaveNote(); view, top = "near", 0; B.JournalDraw() end)
    f.keepTab = Word(f, "Keepsakes", 14, "TOP", 194, 446, GOLD, function() SaveNote(); view, top = "keeps", 0; B.JournalDraw() end)
    for _, tab in ipairs({ f.storyTab, f.peopleTab, f.nearTab, f.keepTab }) do
        tab:SetSize(86, 20)
        tab.words:SetShadowColor(0, 0, 0, 1); if tab.words.SetShadowOffset then tab.words:SetShadowOffset(1, -1) end
    end

    -- keepsakes: pressed things and the best friend on the left, the zone stamps on the right
    local art = "Interface\\AddOns\\BoxerUI\\media\\keep_"
    f.keeps = {}                                        -- everything that belongs to this tab only
    local function Own(o) f.keeps[#f.keeps + 1] = o; return o end
    local function Picture(file, w, h, x, y)
        local t = Own(f:CreateTexture(nil, "ARTWORK", nil, 3))
        t:SetTexture(art .. file); t:SetSize(w, h); t:SetPoint("TOPLEFT", x, -y)
        return t
    end
    Own(Say(f, 16, 46, 100, "TOPLEFT", RED)):SetText("Pressed in the pages")
    f.pressed = {}
    for i, k in ipairs(B.KEEPSAKES or {}) do
        local x = 46 + (i - 1) * 64
        f.pressed[i] = { art = Picture(k.art, 58, 58, x, 124), word = Own(Say(f, 10, x + 29, 184, "TOP", INK)) }
        f.pressed[i].word:SetWidth(62)
    end
    Own(Say(f, 16, 46, 220, "TOPLEFT", RED)):SetText("Best friend of the week")
    f.rosette = Picture("ribbon", 92, 92, 40, 246)
    f.friend = Own(Say(f, 16, 134, 262, "TOPLEFT", INK, 100))
    f.friendWhy = Own(Say(f, 11, 134, 300, "TOPLEFT", FAINT, 100))
    Own(Say(f, 16, 280, 100, "TOPLEFT", RED)):SetText("Places I have been")
    f.stamps = {}
    for i = 1, 6 do
        local x, y = 276 + ((i - 1) % 2) * 96, 126 + math.floor((i - 1) / 2) * 90
        -- an old Polaroid: the card, the place in its window, the years on top and the name underneath
        local function Layer(level, w, h, dx, dy)
            local t = Own(f:CreateTexture(nil, "ARTWORK", nil, level))
            t:SetSize(w, h); t:SetPoint("TOPLEFT", x + dx, -(y + dy))
            return t
        end
        local card, photo, age = Layer(2, 88, 86, 0, 0), Layer(3, 76, 54, 6, 6), Layer(6, 88, 86, 0, 0)
        card:SetTexture(art .. "polaroid"); card:SetTexCoord(0, 1, 0, 0.5)
        age:SetTexture(art .. "polaroid"); age:SetTexCoord(0, 1, 0.5, 1)
        photo:SetTexture(art .. "stamps")
        local word = Own(Say(f, 10, x + 44, y + 72, "CENTER", INK))
        if word.SetFont then word:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 9, "") end
        f.stamps[i] = { art = photo, card = card, age = age, word = word, x = x, y = y, bits = {}, glow = {}, own = Own }
    end
    for _, slot in ipairs(f.stamps) do slot.word:SetWidth(82) end
    f.stampPage = Own(Say(f, 11, 372, 420, "TOP", FAINT))

    f.mark = Word(f, "", 13, "TOPLEFT", 280, 420, RED, function() if chosen then B.JournalNextMark(chosen); B.JournalDraw() end end)

    f.did = Word(f, "what we did", 11, "TOPRIGHT", 466, 100, FAINT, function() f.history = not f.history; B.JournalDraw() end)
    f.spots = Word(f, "where we meet", 11, "TOPRIGHT", 466, 300, FAINT, function()
        if not chosen then return end
        B.mapPerson = B.mapPerson ~= chosen and chosen or nil
        B.Print(B.mapPerson and ("open the world map: the blue dots are where you met " .. chosen) or "the meeting dots are off the map")
        B.JournalDraw()
    end)

    -- story: a day on each page, running on to the next when it was a busy one
    f.measure = Say(f, 12, 46, 146, "TOPLEFT", INK, 186)
    f.measure:SetSpacing(2); f.measure:SetAlpha(0)
    f.days = {}
    for i, x in ipairs({ 46, 280 }) do
        local d = {}
        d.head = Say(f, 18, x, 100, "TOPLEFT", RED)
        d.where = Say(f, 11, x, 124, "TOPLEFT", FAINT, 186)
        d.body = Say(f, 12, x, 146, "TOPLEFT", INK, 186)
        d.body:SetHeight(208); d.body:SetSpacing(2)
        d.paws = {}
        for n = 1, 3 do
            local art = f:CreateTexture(nil, "ARTWORK", nil, 3)
            art:SetTexture("Interface\\AddOns\\BoxerUI\\media\\keep_paw"); art:SetSize(40, 40)
            art:SetPoint("TOPLEFT", x + (n - 1) * 62 + 9, n == 2 and -361 or -356)
            local word = Say(f, 10, x + (n - 1) * 62 + 29, 402, "TOP", FAINT)
            d.paws[n] = { art = art, word = word }
        end
        f.days[i] = d
    end
    f.earlier = Word(f, "< earlier", 12, "TOPLEFT", 46, 420, FAINT, function() spread = spread + 1; B.JournalDraw() end)
    f.later = Word(f, "later >", 12, "TOPRIGHT", 466, 420, FAINT, function() spread = spread - 1; B.JournalDraw() end)

    -- people: names down the left
    f.rows = {}
    for i = 1, ROWS do
        local row = Word(f, "", 14, "TOPLEFT", 46, 100 + (i - 1) * 32, INK, function(self)
            SaveNote()
            if view == "near" and self.name then B.JournalKeep(self.name); view = "people" end
            chosen = self.name; B.JournalDraw()
        end)
        row:SetSize(186, 30)
        row.words:SetWidth(186); row.words:SetJustifyH("LEFT")
        f.rows[i] = row
    end
    f.add = Word(f, "+ add my target", 13, "TOPLEFT", 46, 412, RED, function()
        SaveNote(); chosen = B.JournalAddTarget() or chosen; B.JournalDraw()
    end)
    -- and one person's page on the right
    f.who = Say(f, 19, 280, 100, "TOPLEFT", RED, 186)
    f.about = Say(f, 12, 280, 132, "TOPLEFT", INK, 186)
    f.about:SetHeight(180); f.about:SetSpacing(3)
    f.noteHead = Say(f, 13, 280, 320, "TOPLEFT", FAINT); f.noteHead:SetText("My note (press Enter)")
    local note = CreateFrame("EditBox", nil, f)
    note:SetSize(186, 60); note:SetPoint("TOPLEFT", 280, -340)
    note:SetMultiLine(true); note:SetAutoFocus(false); note:SetMaxLetters(200)
    note:SetFontObject(GameFontNormalSmall)
    note:SetTextColor(INK[1], INK[2], INK[3])
    note:SetScript("OnEnterPressed", function(self) SaveNote(); self:ClearFocus() end)
    note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    note:SetScript("OnEditFocusLost", SaveNote)
    f.note = note
    f.noteLine = f:CreateTexture(nil, "ARTWORK")
    f.noteLine:SetColorTexture(0.45, 0.32, 0.14, 0.5); f.noteLine:SetSize(186, 1); f.noteLine:SetPoint("TOPLEFT", 280, -404)
    f.forget = Word(f, "tear out this page", 11, "TOPRIGHT", 466, 420, FAINT, function()
        if chosen then B.JournalForget(chosen); chosen = nil; B.JournalDraw() end
    end)
    f:Hide()
    return f
end

function B.JournalDraw()
    if not (book and book:IsShown()) then return end
    local story = view == "story"
    book.storyTab.words:SetTextColor(story and 1 or 0.7, story and 1 or 0.6, story and 1 or 0.35)
    local near = view == "near"
    local folk = view == "people"
    book.peopleTab.words:SetTextColor(folk and 1 or 0.7, folk and 1 or 0.6, folk and 1 or 0.35)
    book.nearTab.words:SetTextColor(near and 1 or 0.7, near and 1 or 0.6, near and 1 or 0.35)
    local keeps = view == "keeps"
    book.keepTab.words:SetTextColor(keeps and 1 or 0.7, keeps and 1 or 0.6, keeps and 1 or 0.35)

    local days, pages = B.JournalBook().days, {}
    if story then
        for _, d in ipairs(days) do for _, sheet in ipairs(Sheets(d)) do pages[#pages + 1] = sheet end end
    end
    local last = math.max(0, math.ceil(#pages / 2) - 1)
    if story then spread = math.max(0, math.min(spread, last)) end
    -- spread 0 is the newest pair of pages
    local first = math.max(1, #pages - 1 - spread * 2)
    for i, page in ipairs(book.days) do
        local sheet = pages[first + i - 1]
        local d = sheet and sheet.d
        page.head:SetText(d and ("Day " .. d.n) or "")
        page.where:SetText(d and (d.date .. ", " .. d.zone .. (sheet.more and " (more)" or "")) or "")
        page.body:SetText(sheet and sheet.text or (#days == 0 and i == 1 and "Nothing written yet. Off you go!" or ""))
        for _, part in ipairs({ page.head, page.where, page.body }) do part:SetShown(story) end
        local paws = sheet and sheet.last and B.JournalPaws and B.JournalPaws(d) or {}
        for n, paw in ipairs(page.paws) do
            local mark = story and paws[n]
            paw.art:SetShown(mark and true or false); paw.word:SetShown(mark and true or false)
            if mark then paw.art:SetVertexColor(mark.colour[1], mark.colour[2], mark.colour[3]); paw.word:SetText(mark.label) end
        end
    end
    book.earlier:SetShown(story and first > 1)
    book.later:SetShown(story and spread > 0)

    for _, o in ipairs(book.keeps) do o:SetShown(keeps) end
    if keeps then
        for _, o in ipairs(book.rows) do o:SetShown(false) end
        for _, o in ipairs({ book.add, book.who, book.about, book.noteHead, book.note, book.noteLine, book.forget, book.mark, book.did, book.spots }) do o:SetShown(false) end
        B.JournalDrawKeeps()
        return
    end

    local list = near and B.JournalNearby() or People()
    top = math.max(0, math.min(top, math.max(0, #list - ROWS)))
    local found
    for _, e in ipairs(list) do if e.name == chosen then found = e end end
    if near then found = nil elseif not found then found = list[1]; chosen = found and found.name end
    for i, row in ipairs(book.rows) do
        local e = list[top + i]
        row.name = e and e.name
        row:SetShown(not story and e ~= nil)
        if e then
            if near then row.words:SetText("+ " .. e.name .. (e.level and e.level > 0 and (" (" .. e.level .. ")") or ""))
            else row.words:SetText((e.name == chosen and "> " or "") .. e.name .. (e.p.mark == "foe" and "  (foe)" or e.p.mark == "friend" and "  (friend)" or "")) end
        end
    end
    book.add:SetShown(folk)
    local p = folk and found and found.p
    book.who:SetShown(not story); book.about:SetShown(not story)
    book.noteHead:SetShown(p and true or false); book.note:SetShown(p and true or false)
    book.noteLine:SetShown(p and true or false); book.forget:SetShown(p and true or false); book.mark:SetShown(p and true or false)
    book.did:SetShown(p and true or false); book.spots:SetShown(p and p.spots and true or false)
    if story then return end
    if near then
        book.who:SetText("Passed by lately")
        book.about:SetText(#list == 0 and "Nobody new since you logged in. Nameplates need to be on to spot people you haven't targeted." or "Click a name to keep them in your book.")
        return
    end
    if p then book.mark.words:SetText(p.mark == "friend" and "friend (change)" or p.mark == "foe" and "foe (change)" or "mark friend or foe") end
    book.who:SetText(p and chosen or "Nobody yet")
    if not p then book.about:SetText("Group, trade or duel with someone, or target them and add them."); return end
    local lines = { "First met " .. p.first .. " in " .. p.zone .. ".", "" }
    local function Count(n, one, many) if (n or 0) > 0 then lines[#lines + 1] = n == 1 and one or many:format(n) end end
    Count(p.grouped, "Grouped together on one day.", "Grouped together on %d days.")
    Count(p.dungeons, "Braved a dungeon together.", "Dungeon days together: %d.")
    Count(p.trades, "Traded once.", "Traded on %d days.")
    Count(p.duels, "Duelled once.", "Duelled on %d days.")
    if (p.won or 0) + (p.lost or 0) > 0 then lines[#lines + 1] = "Duels: " .. (p.won or 0) .. " won, " .. (p.lost or 0) .. " lost." end
    if p.level then lines[#lines + 1] = p.metLevel and p.level > p.metLevel and ("Level " .. p.level .. ", was " .. p.metLevel .. " when you met.") or ("Level " .. p.level .. ".") end
    if (p.chats or 0) > 0 then lines[#lines + 1] = "Days we chatted: " .. p.chats .. "." end
    if book.history then
        lines = {}
        local m = p.moments or {}
        for i = #m, math.max(1, #m - 5), -1 do lines[#lines + 1] = m[i].d:sub(6) .. "  " .. m[i].t end
        if #lines == 0 then lines[1] = "Nothing written under this name yet." end
    end
    book.did.words:SetText(book.history and "about them" or "what we did")
    book.spots.words:SetText(B.mapPerson == chosen and "hide the dots" or "where we meet")
    book.about:SetText(table.concat(lines, "\n"))
    if not (book.note.HasFocus and book.note:HasFocus()) then book.note:SetText(p.note or "") end
end

-- the zone's own map in the Polaroid's window
local function Paint(slot, zone)
    local art = zone and B.JournalZoneArt and B.JournalZoneArt(zone, 76, 54)
    for i, p in ipairs(art or {}) do
        local t = slot.bits[i]
        if not t then
            t = slot.own(book:CreateTexture(nil, "ARTWORK", nil, 4))
            slot.bits[i] = t
        end
        t:SetDrawLayer("ARTWORK", p.level == 1 and 5 or 4)
        t:SetTexture(p.file); t:SetVertexColor(1, 0.97, 0.92); t:SetTexCoord(p.l, p.r, p.t, p.b); t:SetSize(p.w, p.h)
        t:ClearAllPoints(); t:SetPoint("TOPLEFT", book, "TOPLEFT", slot.x + 6 + p.x, -(slot.y + 6 + p.y))
        t:SetShown(true)
        local g = slot.glow[i]
        if not g then
            g = slot.own(book:CreateTexture(nil, "ARTWORK", nil, 5))
            g:SetBlendMode("ADD"); g:SetAlpha(0.08)
            slot.glow[i] = g
        end
        g:SetTexture(p.file); g:SetTexCoord(p.l, p.r, p.t, p.b); g:SetSize(p.w, p.h)
        g:ClearAllPoints(); g:SetPoint("TOPLEFT", book, "TOPLEFT", slot.x + 6 + p.x, -(slot.y + 6 + p.y))
        g:SetShown(true)
    end
    for i = #(art or {}) + 1, #slot.bits do slot.bits[i]:SetShown(false); slot.glow[i]:SetShown(false) end
    return art ~= nil
end

function B.JournalDrawKeeps()
    local kept = B.JournalBook().keeps or {}
    for i, slot in ipairs(book.pressed) do
        local k = B.KEEPSAKES[i]
        local have = kept[k.key]
        slot.art:SetAlpha(have and 1 or 0.35)
        slot.word:SetText(have and have.name or k.label)
    end
    local friend, days = B.JournalBestFriend()
    book.rosette:SetAlpha(friend and 1 or 0.35)
    book.friend:SetText(friend or "Nobody yet")
    book.friendWhy:SetText(friend and (days == 1 and "1 day together" or (days .. " days together")) or "Group with someone.")
    local places = B.JournalStamps()
    local pages = math.max(1, math.ceil(#places / 6))
    top = math.max(0, math.min(top, pages - 1))
    for i, slot in ipairs(book.stamps) do
        local zone = places[top * 6 + i]
        for _, part in ipairs({ slot.card, slot.age, slot.word }) do part:SetShown(zone ~= nil) end
        -- the game's map is the photo; somewhere it has none gets our painted picture of the place
        local mapped = Paint(slot, zone)
        slot.art:SetShown(zone ~= nil and not mapped)
        if zone then
            local l, r, t, b = B.JournalStampAt(zone)
            slot.art:SetTexCoord(l + 26 / 1024, r - 26 / 1024, t + 30 / 1024, b - 30 / 1024)
            slot.word:SetText(zone)
        end
    end
    book.stampPage:SetText(#places == 0 and "Go somewhere new!" or pages > 1 and ("page " .. (top + 1) .. " of " .. pages .. " (mouse wheel)") or "")
end

function B.Journal()
    book = book or Build()
    if book:IsShown() then SaveNote(); book:Hide(); return end
    spread, top = 0, 0
    book:Show()
    B.JournalDraw()
end

function B.JournalCommand(rest)
    local word, text = (rest or ""):match("^%s*(%S*)%s*(.-)%s*$")
    word = word:lower()
    if word == "add" then B.JournalAddTarget()
    elseif word == "note" then
        local name = B.JournalAddTarget()
        if name and text ~= "" then B.JournalNote(name, text) end
    elseif word == "friend" or word == "foe" then
        local name = B.JournalAddTarget()
        if name then B.JournalMark(name, word); B.Print(name .. " marked " .. word) end
    elseif word == "on" or word == "off" then B.SetJournal(word == "on"); B.Print("journal: " .. word)
    else B.Journal() end
end
