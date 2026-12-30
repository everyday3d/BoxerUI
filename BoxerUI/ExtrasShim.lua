BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Extras: a few small helpers (action button range colours, the hand-in ping, the lag report, the
-- hunter pet reminder, the fishing helpers), here as one BoxerUI module. Their files are copied by
-- tools\sync_boxerui.ps1; this file is what they stand on: a saved-settings table, printing, and /boxer commands.
-- With the full set (the ForeverLazy addon) installed and enabled it does the same jobs itself, so this stays out.
-- This file is BoxerUI's own, kept as it is: the sync script copies it to Modules\BoxerExtras\Shim.lua.
local ADDON, host = ...
if host.B.ModuleSkip('BoxerExtras', 'extras') then return end
host.mods = host.mods or {}
local ns = { embeddedIn = "BoxerUI", host = host }
host.mods.BoxerExtras = ns
local B = host.B

local tn = host.mods.TrueNorth          -- its quest data and map library, for the hand-in ping
ns.L = function(s) return s end
ns.api = {
    hbd = (tn and tn.api and tn.api.hbd) or (LibStub and LibStub("HereBeDragons-2.0", true)),
    D2 = function(x1, y1, x2, y2) local dx, dy = x1 - x2, y1 - y2; return dx * dx + dy * dy end,
}
ns.data = (tn and tn.data) or { Field = function() return nil end }

local addon = { loaded = {}, version = B.Version and B.Version() or "" }
ns.addon = addon

function addon.Print(msg) B.Print(tostring(msg)) end
function addon.GetDB()
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.extras = BoxerUIDB.extras or {}
    BoxerUIDB.extras.pos = BoxerUIDB.extras.pos or {}
    return BoxerUIDB.extras
end
function addon.ModuleOn() return true end
function addon.ApplyLayout() end
function addon:HandleExtraCommand() return false end
function addon.RefreshOptions() end
-- what is kept for the whole account (level cards, what the Hive learned)
function addon.GetRoot()
    BoxerUIDB = BoxerUIDB or {}
    BoxerUIDB.extrasRoot = BoxerUIDB.extrasRoot or {}
    local r = BoxerUIDB.extrasRoot
    r.levelCards = r.levelCards or {}
    return r
end
function addon.SpellsKnown() return {} end

-- the look of these windows, in Glass Skin's glass when that is built in
local function G() return _G.GlassSkin end
addon.Look = {
    Skin = function(b) local g = G(); if g and g.Button then pcall(g.Button, b) end return b end,
    SkinClose = function(b) local g = G(); if g and g.Close then pcall(g.Close, b) end return b end,
    Panel = function(f) local g = G(); if g and g.Panel then pcall(g.Panel, f, 0, 0, 0, 0) end end,
    Backdrop = function(f, a)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
            f:SetBackdropColor(0.06 * BoxerUITint[1], 0.09 * BoxerUITint[2], 0.14 * BoxerUITint[3], a or 0.95)
            f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7)
        end
    end,
}

-- the level-up card, boxer style: the dog's face on top, a paw by every line, and a word from him
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
-- one heading and one saying for every level from 2 to 60, in the dog's own words
local LEVELS = {
    [2]  = { "FIRST DING!", "You did a level! I did a spin. We are both very talented." },
    [3]  = { "LOOK AT YOU!", "Three! That is as many treats as I deserve right now." },
    [4]  = { "FOUR PAWS UP!", "One for each of my paws. I counted. Twice." },
    [5]  = { "HIGH PAW!", "Five! Don't leave me hanging. My paw is getting tired." },
    [6]  = { "WIGGLE TIME!", "My whole back end is so happy for you." },
    [7]  = { "GOOD HUMAN!", "I always tell the other dogs you're the best one." },
    [8]  = { "BORK BORK!", "I barked at the mail carrier in your honour." },
    [9]  = { "ALMOST TEN!", "I can smell double digits. They smell like bacon." },
    [10] = { "DOUBLE DIGITS!", "Ten! You're so big now. I still fit on your lap. Don't argue." },
    [11] = { "ZOOMIES!", "Stand back. I have to run round the sofa about this." },
    [12] = { "SUCH SKILL!", "You hit things so well. I only hit my head on the table." },
    [13] = { "LUCKY YOU!", "Thirteen is lucky if you are holding a biscuit. Are you?" },
    [14] = { "TAIL WAGS!", "My tail is small but it is doing its very best." },
    [15] = { "SNACK BREAK?", "Fifteen levels is a lot of work. We should both eat." },
    [16] = { "SO PROUD!", "I'd cry, but I'm busy drooling on your boot." },
    [17] = { "WOW, HUMAN!", "I tilted my head so far I nearly fell over." },
    [18] = { "BIG STRETCH!", "Play bow! That's the highest honour I have." },
    [19] = { "ONE MORE!", "Next one is twenty. I've already started barking." },
    [20] = { "TWENTY!!", "Get a ride! I'll run beside it. Or nap on it." },
    [21] = { "ALL GROWN UP!", "You may now sit on the good furniture. I have been for ages." },
    [22] = { "NOSE BOOP!", "You've earned one boop. Right here. Go on." },
    [23] = { "HERO STUFF!", "You save the world. I save the crumbs. Team." },
    [24] = { "STILL HERE!", "I waited by the door the whole level. Worth it." },
    [25] = { "QUARTER BONE!", "Twenty-five! I dug a hole to celebrate. You're welcome." },
    [26] = { "WHO'S GOOD?", "It's you. I checked. It was nearly me." },
    [27] = { "SNIFF SNIFF!", "You smell stronger. Also a bit like murloc." },
    [28] = { "HAPPY SNORTS!", "Snorf. Snorf snorf. That means congratulations." },
    [29] = { "THIRTY NEXT!", "I'm vibrating. This is normal. Keep going." },
    [30] = { "THIRTY!!!", "Half way there! Half way to what? Snacks, I hope." },
    [31] = { "ONWARD!", "Walkies to the next zone! I'll carry the stick." },
    [32] = { "MIGHTY HUMAN!", "I would not fight you. I would roll over at once." },
    [33] = { "BOOF!", "That was a small boof, so you don't get a big head." },
    [34] = { "TOP DOG!", "You're top dog today. I'm lending you the title." },
    [35] = { "GOOD HUSTLE!", "You ran all over. I watched from the warm spot." },
    [36] = { "SHAKE ON IT!", "Paw. Other paw. Both paws. I don't know when to stop." },
    [37] = { "SUPER SNIFF!", "I found your lost level. It was right in front of you." },
    [38] = { "PLAY BOW!", "Butt up, chin down, hooray for you." },
    [39] = { "FORTY SOON!", "Do not stop now. I have the party hat half on." },
    [40] = { "FORTY!!!!", "A MOUNT! Go get it! I'll race you. I will win." },
    [41] = { "STILL ZOOMING!", "You keep going and so do my legs. Mostly in my sleep." },
    [42] = { "THE ANSWER!", "I asked the big question. The answer was 'treat'." },
    [43] = { "WHAT A UNIT!", "Big. Strong. Excellent ear scratcher. My human." },
    [44] = { "DOUBLE FOURS!", "Two fours! Like my paws, then my paws again." },
    [45] = { "LEGEND-ISH!", "The squirrels speak of you. I chased them for it." },
    [46] = { "HOT DOG!", "You're on fire. Not really. I'd have barked." },
    [47] = { "LEAN ON ME!", "I'm leaning on your leg. It's how boxers clap." },
    [48] = { "SO CLOSE!", "A dozen to go. I know numbers when they're biscuits." },
    [49] = { "FIFTY NEXT!", "I'm holding my breath. I'm a boxer. Hurry up." },
    [50] = { "FIFTY!!!!!", "FIFTY! I knocked over the lamp. No regrets." },
    [51] = { "HOME STRETCH!", "Nine more. I'll keep your seat warm. With all of me." },
    [52] = { "GRAND PAW!", "You're so wise now. Where is the peanut butter?" },
    [53] = { "UNSTOPPABLE!", "Like me when I hear a cheese wrapper." },
    [54] = { "GLORIOUS!", "I did the sideways run. You know the one." },
    [55] = { "FIVE TO GO!", "I can count to five on one paw. Nearly." },
    [56] = { "SNUGGLE WIN!", "Victory cuddle. You can't get up. That's the rule." },
    [57] = { "EPIC BORK!", "BORK. The neighbours know now. Everyone knows." },
    [58] = { "BRAVE HUMAN!", "Braver than me with the vacuum. Much braver." },
    [59] = { "ONE MORE!!!", "One. More. I've stopped blinking." },
    [60] = { "SIXTY!!!!!!", "THE TOP! Best human there ever was. Now it's belly rub time." },
}
addon.LevelSayings = LEVELS
function addon.LevelCardHeading(card)
    local entry = card.done and LEVELS[card.level]
    return entry and entry[1] or nil
end
function addon.LevelCardCheer(card)
    if not card.done then return "Keep going, human. I'm guarding your spot." end
    local entry = LEVELS[card.level]
    return entry and entry[2] or "BORK! Good human. Best human."
end
-- dog biscuits: they burst out of the dog's face, tumble down and are gone
local PIECES, LIFE, GRAVITY = 36, 3.5, 260
local function Between(a, b) return a + math.random() * (b - a) end
function addon.BiscuitStep(c, dt)
    c.age = c.age + dt
    local life = c.life or LIFE
    if c.age >= life then c:Hide(); return end
    local fade = c.age > life - 1 and (life - c.age) or 1
    for _, p in ipairs(c.pieces) do
      if c.age < (p.delay or 0) or p.off then
        p.tex:SetAlpha(0)
      else
        p.vy = math.max(p.vy - GRAVITY * dt, -130)
        p.vx = p.vx * (1 - math.min(1, 1.4 * dt))
        p.x, p.y, p.turn = p.x + p.vx * dt, p.y + p.vy * dt, p.turn + p.spin * dt
        p.tex:ClearAllPoints()
        p.tex:SetPoint("CENTER", c, "TOP", p.x, p.y)
        if p.tex.SetRotation then p.tex:SetRotation(p.turn) end
        p.tex:SetAlpha(fade)
      end
    end
end
-- count: how many; waves: how many bursts, a little over a second apart (every third one of a big burst is golden)
function addon.Biscuits(f, count, waves)
    count, waves = count or PIECES, waves or 1
    local c = f.biscuits
    if not c then
        c = CreateFrame("Frame", nil, f)
        c:SetAllPoints()
        c:SetFrameStrata("DIALOG")
        c.pieces = {}
        c:SetScript("OnUpdate", addon.BiscuitStep)
        f.biscuits = c
    end
    for i = #c.pieces + 1, count do
        local tex = c:CreateTexture(nil, "OVERLAY")
        tex:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\media\\biscuit")
        c.pieces[i] = { tex = tex }
    end
    c.life = LIFE + (waves - 1) * 1.2
    for i, p in ipairs(c.pieces) do
        p.off = i > count
        p.delay = ((i - 1) % waves) * 1.2
        if waves > 1 and i % 3 == 0 then p.tex:SetVertexColor(1, 0.85, 0.25) else p.tex:SetVertexColor(1, 1, 1) end
        p.x, p.y = Between(-20, 20), Between(-15, 10)
        p.vx, p.vy = Between(-260, 260), Between(30, 220)
        p.turn, p.spin = Between(0, 6.28), Between(-5, 5)
        local size = Between(16, 24)
        p.tex:SetSize(size, size)
    end
    c.age = 0
    c:Show()
    addon.BiscuitStep(c, 0)
end
-- a soft woof, on the sound effects slider
function addon.Woof()
    if PlaySoundFile then pcall(PlaySoundFile, "Interface\\AddOns\\" .. ADDON .. "\\media\\woof.ogg", "SFX") end
end

-- the road to 60: a boxer-coat bar with a white blaze, the dog trotting along it towards the biscuit at the end
local BAR_W, BAR_H, BAR_TIME = 222, 12, 1.2
function addon.LevelFraction(level) return math.max(0, math.min(1, ((level or 1) - 1) / 59)) end
function addon.LevelToGo(level)
    local left = 60 - (level or 1)
    if left <= 0 then return "TOP DOG! You made it to 60." end
    return left .. (left == 1 and " level" or " levels") .. " to 60. Fetch that biscuit!"
end
function addon.LevelBarStep(b, dt)
    b.age = b.age + dt
    local t = math.min(1, b.age / BAR_TIME)
    local ease = 1 - (1 - t) * (1 - t)
    local at = b.from + (b.to - b.from) * ease
    local w = math.max(1, BAR_W * at)
    b.fill:SetWidth(w); b.blaze:SetWidth(w)
    local hop = t < 1 and math.abs(math.sin(b.age * 16)) * 4 or 0          -- he bounces as he trots
    b.dog:ClearAllPoints(); b.dog:SetPoint("CENTER", b, "LEFT", BAR_W * at, hop)
    if t >= 1 then b:SetScript("OnUpdate", nil) end
end
function addon.LevelBar(f, card)
    local b = f.xpbar
    if not b then
        b = CreateFrame("Frame", nil, f)
        b:SetSize(BAR_W, BAR_H)
        b:SetPoint("BOTTOM", f, "BOTTOM", -4, 82)
        local rim = b:CreateTexture(nil, "BACKGROUND")
        rim:SetPoint("TOPLEFT", -2, 2); rim:SetPoint("BOTTOMRIGHT", 2, -2)
        rim:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)                      -- a teal collar round it
        local back = b:CreateTexture(nil, "BORDER")
        back:SetAllPoints(); back:SetColorTexture(0.08 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.07 * BoxerUITint[3], 1)
        b.fill = b:CreateTexture(nil, "ARTWORK")
        b.fill:SetPoint("TOPLEFT"); b.fill:SetPoint("BOTTOMLEFT"); b.fill:SetColorTexture(0.76, 0.48, 0.22, 1)   -- fawn
        b.blaze = b:CreateTexture(nil, "ARTWORK", nil, 1)
        b.blaze:SetPoint("LEFT", 0, 2); b.blaze:SetHeight(3); b.blaze:SetColorTexture(1, 0.97, 0.9, 0.75)
        for i = 1, 5 do                                                  -- a mark every ten levels
            local tick = b:CreateTexture(nil, "ARTWORK", nil, 2)
            tick:SetSize(1, BAR_H); tick:SetPoint("LEFT", BAR_W * addon.LevelFraction(i * 10), 0)
            tick:SetColorTexture(0, 0, 0, 0.55)
        end
        local goal = b:CreateTexture(nil, "OVERLAY")
        goal:SetTexture(MEDIA .. "biscuit"); goal:SetSize(22, 22); goal:SetPoint("LEFT", b, "RIGHT", -4, 0)
        b.dog = b:CreateTexture(nil, "OVERLAY", nil, 2)
        b.dog:SetTexture(MEDIA .. "icon"); b.dog:SetSize(24, 24)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("BOTTOM", b, "TOP", 0, 7)
        f.xpbar = b
    end
    local level = card.level or 1
    b.from = card.done and addon.LevelFraction(level - 1) or 0
    b.to, b.age = addon.LevelFraction(level), 0
    b.text:SetText(addon.LevelToGo(level))
    b:SetScript("OnUpdate", addon.LevelBarStep)
    addon.LevelBarStep(b, 0)
end

-- how my gold stands against the next mount, as a second bar under the road: about 100 gold for the one at 40,
-- about 1000 for the fast one from 41 to 60
local GOLD = 10000                                        -- copper
function addon.MountFund(card, copper)
    if not copper then return nil end
    local level = card.level or 1
    local fast = level > 40                                              -- at 40 it is still about that mount
    local cost = fast and 1000 or 100
    local fraction = math.max(0, math.min(1, copper / (cost * GOLD)))
    if fraction >= 1 then
        return 1, fast and "Fast mount money's ready! Faster than me?" or "Mount money's ready! Walkies, but FAST."
    end
    local g, s = math.floor(copper / GOLD), math.floor(copper / 100) % 100
    local have = g > 0 and (g .. "g " .. s .. "s") or (s .. "s " .. (copper % 100) .. "c")
    return fraction, (fast and "Fast mount fund: " or "Mount fund: ") .. have .. " of about " .. cost .. "g"
end
function addon.MountBar(f, card)
    local fraction, words = addon.MountFund(card, GetMoney and GetMoney())
    local b = f.mountbar
    if not fraction then
        if b then b:Hide() end
        if f.xpbar then f.xpbar:ClearAllPoints(); f.xpbar:SetPoint("BOTTOM", f, "BOTTOM", -4, 82) end
        return 0
    end
    if not b then
        b = CreateFrame("Frame", nil, f)
        b:SetSize(BAR_W, BAR_H)
        b:SetPoint("BOTTOM", f, "BOTTOM", -4, 82)
        local rim = b:CreateTexture(nil, "BACKGROUND")
        rim:SetPoint("TOPLEFT", -2, 2); rim:SetPoint("BOTTOMRIGHT", 2, -2)
        rim:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        local back = b:CreateTexture(nil, "BORDER")
        back:SetAllPoints(); back:SetColorTexture(0.08 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.07 * BoxerUITint[3], 1)
        b.fill = b:CreateTexture(nil, "ARTWORK")
        b.fill:SetPoint("TOPLEFT"); b.fill:SetPoint("BOTTOMLEFT"); b.fill:SetColorTexture(1, 0.78, 0.18, 1)      -- gold
        local goal = b:CreateTexture(nil, "OVERLAY")
        goal:SetTexture("Interface\\Icons\\Ability_Mount_RidingHorse"); goal:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        goal:SetSize(20, 20); goal:SetPoint("LEFT", b, "RIGHT", -2, 0)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("BOTTOM", b, "TOP", 0, 5)
        f.mountbar = b
    end
    b.fill:SetWidth(math.max(1, BAR_W * fraction))
    b.text:SetText(words)
    b:Show()
    if f.xpbar then f.xpbar:ClearAllPoints(); f.xpbar:SetPoint("BOTTOM", f, "BOTTOM", -4, 118) end       -- the road moves up
    return 36
end

-- 40 and 60 are the big ones: a gold card, a bigger dog with turning rays behind him, a banner, biscuits in three
-- waves, three woofs, and it stays up twice as long
local BIG = { [40] = "MOUNT DAY!", [60] = "TOP DOG!" }
local BIG_STAY, TOP_STAY = 16, 30
-- 60 only: biscuits rain down the whole screen and fireworks go off
local RAIN, BOOMS, PARTY_TIME = 90, 10, 9
local BOOM_COLORS = { { 1, 0.8, 0.25 }, { 0.35, 0.95, 0.85 }, { 1, 0.45, 0.65 }, { 0.55, 0.75, 1 }, { 0.6, 1, 0.4 } }
local function Spread(a, b) return a + math.random() * (b - a) end
function addon.PartyStep(c, dt)
    c.age = c.age + dt
    if c.age >= PARTY_TIME then c:Hide(); return end
    local w, h = c:GetWidth(), c:GetHeight()
    if type(w) ~= "number" or w == 0 then w, h = 1600, 900 end
    local fade = c.age > PARTY_TIME - 1.5 and (PARTY_TIME - c.age) / 1.5 or 1
    for _, p in ipairs(c.rain) do
        p.turn = p.turn + p.spin * dt
        p.tex:ClearAllPoints()
        p.tex:SetPoint("CENTER", c, "TOPLEFT", p.x * w, p.start - p.speed * c.age)
        if p.tex.SetRotation then p.tex:SetRotation(p.turn) end
        p.tex:SetAlpha(fade)
    end
    for _, b in ipairs(c.booms) do
        local k = (c.age - b.delay) / 1.2
        if k < 0 or k > 1 then
            b.tex:SetAlpha(0)
        else
            local size = 30 + 300 * (1 - (1 - k) * (1 - k))
            b.tex:ClearAllPoints()
            b.tex:SetPoint("CENTER", c, "TOPLEFT", b.x * w, -b.y * h)
            b.tex:SetSize(size, size)
            if b.tex.SetRotation then b.tex:SetRotation(k * 0.6) end
            b.tex:SetAlpha(1 - k)
        end
    end
end
function addon.Party(f)
    local c = f.party
    if not c then
        c = CreateFrame("Frame", nil, f)          -- goes away with the card, and never catches the mouse
        c:SetAllPoints(UIParent)
        c.rain, c.booms = {}, {}
        for i = 1, RAIN do
            local tex = c:CreateTexture(nil, "OVERLAY")
            tex:SetTexture(MEDIA .. "biscuit")
            if i % 2 == 0 then tex:SetVertexColor(1, 0.85, 0.25) end
            c.rain[i] = { tex = tex }
        end
        for i = 1, BOOMS do
            local tex = c:CreateTexture(nil, "ARTWORK")
            tex:SetTexture("Interface\\Cooldown\\star4")
            tex:SetBlendMode("ADD")
            local color = BOOM_COLORS[(i - 1) % #BOOM_COLORS + 1]
            tex:SetVertexColor(color[1], color[2], color[3])
            c.booms[i] = { tex = tex }
        end
        c:SetScript("OnUpdate", addon.PartyStep)
        f.party = c
    end
    for _, p in ipairs(c.rain) do
        p.x, p.start, p.speed = Spread(0.02, 0.98), Spread(20, 900), Spread(180, 330)
        p.turn, p.spin = Spread(0, 6.28), Spread(-4, 4)
        local size = Spread(18, 34)
        p.tex:SetSize(size, size)
    end
    for i, b in ipairs(c.booms) do
        b.x, b.y, b.delay = Spread(0.1, 0.9), Spread(0.08, 0.6), (i - 1) * 0.6
    end
    c.age = 0
    c:Show()
    addon.PartyStep(c, 0)
end
function addon.MilestoneWords(card) return card.done and BIG[card.level] or nil end
function addon.MilestoneStep(t, dt)
    t.age = t.age + dt
    local f = t:GetParent()
    for i, ray in ipairs(f.rays) do
        if ray.SetRotation then ray:SetRotation(t.age * (i == 1 and 0.5 or -0.35)) end
    end
    f.banner:SetAlpha(0.75 + 0.25 * math.sin(t.age * 5))
    if t.top then
        -- the border and the banner shimmer between gold and white, the crown rocks
        local s = 0.5 + 0.5 * math.sin(t.age * 6)
        if f.SetBackdropBorderColor then f:SetBackdropBorderColor(1, 0.75 + 0.25 * s, 0.15 + 0.75 * s, 1) end
        f.banner:SetTextColor(1, 0.82 + 0.18 * s, 0.2 + 0.7 * s)
        if f.crown and f.crown.SetRotation then f.crown:SetRotation(math.sin(t.age * 3) * 0.18) end
    end
end
function addon.Milestone(f, card)
    local words = addon.MilestoneWords(card)
    local top = words ~= nil and card.level == 60
    f.stay = words and (top and TOP_STAY or BIG_STAY) or nil
    if f.SetScale then f:SetScale(top and 1.25 or words and 1.15 or 1) end
    -- the big ones come up in the middle of the screen; the everyday card goes back to its own spot
    if words and f.ClearAllPoints then
        f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 0, top and -10 or 20); f.moved = true
    elseif rawget(f, "moved") then
        local db = addon.GetDB()
        local pos = db.pos and db.pos.levelcard or { point = "TOP", x = 0, y = -150 }
        f:ClearAllPoints(); f:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y); f.moved = false
    end
    if not top then
        if f.crown then f.crown:Hide() end
        if f.party then f.party:Hide() end
    end
    if f.SetBackdropBorderColor then
        if words then f:SetBackdropBorderColor(1, 0.82, 0.2, 1) else f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.7) end
    end
    if f.face then
        local size = words and 108 or 84
        f.face:SetSize(size, size)
        if f.face.ClearAllPoints then f.face:ClearAllPoints(); f.face:SetPoint("CENTER", f, "TOP", 0, words and 12 or -2) end
    end
    if f.title and f.title.SetAlpha then f.title:SetAlpha(words and 0 or 1) end       -- the banner stands where the heading was
    local t = f.ticker
    if not words then
        if t then
            t:Hide(); f.banner:Hide()
            for _, ray in ipairs(f.rays) do ray:Hide() end
        end
        return false
    end
    if not t then
        f.rays = {}
        for i = 1, 2 do
            local ray = f:CreateTexture(nil, "ARTWORK", nil, -1)       -- under the plate
            ray:SetTexture("Interface\\Cooldown\\star4")
            ray:SetBlendMode("ADD")
            ray:SetVertexColor(1, 0.8, 0.25, 0.6)
            ray:SetSize(i == 1 and 210 or 156, i == 1 and 210 or 156)
            ray:SetPoint("CENTER", f, "TOP", 0, 12)
            f.rays[i] = ray
        end
        f.banner = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        f.banner:SetPoint("TOP", f, "TOP", 0, -48)
        if f.banner.SetShadowOffset then f.banner:SetShadowOffset(2, -2); f.banner:SetShadowColor(0, 0, 0, 1) end
        f.banner:SetTextColor(1, 0.85, 0.2)
        if f.banner.SetTextScale then f.banner:SetTextScale(1.25) end
        t = CreateFrame("Frame", nil, f)
        f.ticker = t
    end
    f.banner:SetText(words); f.banner:Show()
    for _, ray in ipairs(f.rays) do ray:Show() end
    f.banner:SetTextColor(1, 0.85, 0.2)
    if top then
        if not f.crown then
            f.crown = f:CreateTexture(nil, "OVERLAY", nil, 3)
            f.crown:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
            f.crown:SetSize(62, 62)
            f.crown:SetPoint("CENTER", f, "TOP", 0, 72)
        end
        f.crown:Show()
        addon.Party(f)
    end
    t.top = top
    t.age = 0
    t:SetScript("OnUpdate", addon.MilestoneStep)
    t:Show()
    return true
end

-- the spell panel hangs below the card: lift the card far enough that the panel clears the bars and unit frames. Only
-- this showing moves; the spot saved for the card stays as it is.
local CLEAR = 210
function addon.ClearBars(f)
    local panel = f.spellPanel
    if not (panel and panel:IsShown() and f.GetBottom and UIParent.GetHeight) then return end
    local scale = f.GetScale and f:GetScale() or 1
    local bottom, top, high = f:GetBottom(), f:GetTop(), UIParent:GetHeight()
    if not (type(bottom) == "number" and type(top) == "number" and type(high) == "number") then return end
    local low = (bottom - panel:GetHeight() - 4) * scale
    local lift = math.min(CLEAR - low, high - (top + 50) * scale)          -- 50: the face on top of the card
    if lift <= 0 then return end
    local point, to, rel, x, y = f:GetPoint()
    f:ClearAllPoints(); f:SetPoint(point, to or UIParent, rel or point, x or 0, (y or 0) + lift / scale)
    f.moved = true                                                   -- the next card starts from the saved spot again
end

function addon.DressLevelCard(f, card, rows)
    if not f.boxer then
        f.boxer = true
        f:SetSize(280, 300)
        local mark = f:CreateTexture(nil, "BORDER")
        mark:SetTexture(MEDIA .. "watermark")
        mark:SetSize(170, 170); mark:SetPoint("CENTER", 0, -10); mark:SetAlpha(0.06)
        local face = f:CreateTexture(nil, "OVERLAY")
        face:SetTexture(MEDIA .. "icon")
        face:SetSize(84, 84); face:SetPoint("CENTER", f, "TOP", 0, -2)
        f.face = face
        f.title:ClearAllPoints(); f.title:SetPoint("TOP", 0, -50)
        f.under:ClearAllPoints(); f.under:SetPoint("TOP", 0, -76)
        f.under:SetTextColor(0.95, 0.96, 0.98)
        local plate = f:CreateTexture(nil, "ARTWORK", nil, 1)
        plate:SetColorTexture(0.02 * BoxerUITint[1], 0.03 * BoxerUITint[2], 0.05 * BoxerUITint[3], 0.88)
        plate:SetSize(262, 44); plate:SetPoint("TOP", 0, -45)
        for i, line in ipairs(f.rows) do
            local y = -78 - i * 18
            line[1]:ClearAllPoints(); line[1]:SetPoint("TOPLEFT", 36, y)
            line[2]:ClearAllPoints(); line[2]:SetPoint("TOPRIGHT", -24, y)
        end
        f.cheer = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.cheer:SetPoint("BOTTOM", 0, 44)
        f.cheer:SetWidth(228)
        f.cheer:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        for _, x in ipairs({ 8, 256 }) do
            local paw = f:CreateTexture(nil, "OVERLAY")
            paw:SetTexture(MEDIA .. "paw")
            paw:SetSize(16, 16); paw:SetPoint("BOTTOMLEFT", x, 42)
        end
    end
    local sheep = B.SheepRow and B.SheepRow(card)
    if sheep and #rows < #f.rows then
        local line = f.rows[#rows + 1]
        rows[#rows + 1] = sheep
        line[1]:SetText(sheep[1]); line[2]:SetText(sheep[2]); line[3]:SetTexture(sheep[3]); line[3]:Show()
    end
    -- the dog tags get a line of their own, if there is one left
    if B.TagRow and #rows < #f.rows then
        local tag, line = B.TagRow(), f.rows[#rows + 1]
        rows[#rows + 1] = tag
        line[1]:SetText(tag[1]); line[2]:SetText(tag[2]); line[3]:SetTexture(tag[3]); line[3]:Show()
    end
    f:SetHeight(300 + math.max(0, #rows - 5) * 18)
    local heading = addon.LevelCardHeading(card)
    if heading then
        f.title:SetText(heading)
        f.under:SetText("Level " .. card.level .. "! Here's how level " .. (card.level - 1) .. " went"
            .. (card.whole and "" or " (part of it)"))
    end
    f.cheer:SetText(addon.LevelCardCheer(card))
    addon.LevelBar(f, card)
    local more = addon.MountBar(f, card)
    if more > 0 then f:SetHeight(300 + math.max(0, #rows - 5) * 18 + more) end
    -- what the new level teaches hangs under the card (NewSpells.lua); a card read mid-level looks one ahead
    if B.NewSpellStrip then pcall(B.NewSpellStrip, f, card.done and card.level or card.level + 1) end
    if addon.Milestone(f, card) then
        local top = card.level == 60
        addon.Biscuits(f, top and 160 or 96, top and 5 or 3)
        addon.Woof()
        if C_Timer and C_Timer.After then
            for i = 1, (top and 4 or 2) do C_Timer.After(i * 1.2, addon.Woof) end
        end
    else
        addon.Biscuits(f)
        addon.Woof()
    end
    pcall(addon.ClearBars, f)
end

-- a small window of lines (reports): addon.ReportWindow(title, lines)
local report
function addon.ReportWindow(title, lines)
    if not report then
        report = CreateFrame("Frame", "BoxerUI_ExtrasReport", UIParent, "BackdropTemplate")
        report:SetSize(460, 320)
        report:SetPoint("CENTER")
        report:SetFrameStrata("DIALOG")
        addon.Look.Backdrop(report, 0.96)
        report:EnableMouse(true); report:SetMovable(true)
        report:RegisterForDrag("LeftButton")
        report:SetScript("OnDragStart", report.StartMoving)
        report:SetScript("OnDragStop", report.StopMovingOrSizing)
        report.title = report:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        report.title:SetPoint("TOPLEFT", 14, -12)
        report.body = report:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        report.body:SetPoint("TOPLEFT", 14, -42)
        report.body:SetWidth(430); report.body:SetJustifyH("LEFT"); report.body:SetJustifyV("TOP")
        local close = CreateFrame("Button", nil, report, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        addon.Look.SkinClose(close)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUI_ExtrasReport") end
    end
    report.title:SetText(title or "")
    report.body:SetText(table.concat(lines or {}, "\n"))
    report:Show()
end

-- Sparkles: the game's own loot sparkle (console variable below) shows on things you can loot. It is one switch for the game,
-- so it cannot tell a quest item from a node: it is on when quest item sparkles are ticked, and for mining nodes and herbs when
-- Find Minerals or Find Herbs is switched on in the minimap tracking menu. The idea of the variable comes from Forever Loot
-- Sparkles by Ashtar Senior (GPL-3.0-or-later). If that addon is installed too, it does the job and this stays out of the way.
local SPARKLE_CVAR = "outlineModeShowLootEffectWhenDisabled"
local function SpellNameOf(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end
function B.GatherTracking()
    local on = {}
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return on end
    local minerals, herbs = SpellNameOf(2580), SpellNameOf(2383)
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local ok, a, b, c = pcall(C_Minimap.GetTrackingInfo, i)
        if ok then
            local name, active = a, c
            if type(a) == "table" then name, active = a.name, a.active end
            if active and name then
                if name == minerals then on.ore = true elseif name == herbs then on.herb = true end
            end
        end
    end
    return on
end
function B.SparkleWanted()
    local db = addon.GetDB()
    if _G.ForeverLootSparkles or (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ForeverLootSparkles")) then return nil end
    if db.questSparkles ~= false then return true end
    if db.nodeSparkles ~= false then
        local t = B.GatherTracking()
        if t.ore or t.herb then return true end
    end
    return false
end
local sparkleApplying, sparklePending
function B.SparkleApply()
    local want = B.SparkleWanted()
    if want == nil then return end
    if InCombatLockdown and InCombatLockdown() then sparklePending = true; return end
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then return end
    local cur = C_CVar.GetCVar(SPARKLE_CVAR)
    local value = want and "1" or "0"
    if cur == nil or cur == value then return end
    sparkleApplying = true
    pcall(C_CVar.SetCVar, SPARKLE_CVAR, value)
    sparkleApplying = false
end
local sparkle = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED", "MINIMAP_UPDATE_TRACKING", "CVAR_UPDATE" }) do pcall(sparkle.RegisterEvent, sparkle, e) end
sparkle:SetScript("OnEvent", function(_, event, arg1)
    if event == "CVAR_UPDATE" then
        if sparkleApplying or type(arg1) ~= "string" then return end
        local k = arg1:lower()
        if not (k == "graphicsquality" or k == "raidgraphicsquality" or k == SPARKLE_CVAR:lower()) then return end
    elseif event == "PLAYER_REGEN_ENABLED" and not sparklePending then
        return
    end
    sparklePending = false
    if C_Timer and C_Timer.After then C_Timer.After(1, B.SparkleApply) else B.SparkleApply() end
end)

-- /boxer range | ping | pet | fish | lag ...
function B.ExtraCommand(cmd, rest)
    if not host.mods.BoxerExtras then return false end
    local ok, handled = pcall(addon.HandleExtraCommand, addon, cmd, rest)
    return ok and handled and true or false
end

-- its options page, a tab in BoxerUI's window: one tick for each thing, the game's key bindings window has the fishing keys
B.EXTRAS = {
    -- text, key, "on" = on unless unticked / "off" = off unless ticked, what to call when it changes, what hovering says
    { "Colour action buttons: red out of range, blue no mana, grey cannot use", "rangeColor", "off", function() if addon.RangeColorRefresh then addon.RangeColorRefresh() end end,
      "Tints an action button red when your target is out of range, blue when you lack the mana, and grey when you cannot use it." },
    { "Ping when I reach the person who takes a finished quest", "handInPing", "on", nil,
      "When you walk up to the person who takes a quest you have finished, a message flashes, a sound plays and the minimap pings. Needs TrueNorth for the quest data." },
    { "Hunter: remind me when my pet needs feeding or is gone", "petRemind", "on", nil,
      "Hunters only: a reminder appears when your pet is unhappy or missing." },
    { "Hunter: warn me when my ammo runs low", "ammoRemind", "on", nil,
      "Hunters only: a warning when your ammo is getting low." },
    { "Sparkle on quest items I can loot (the game's own sparkle)", "questSparkles", "on", function() B.SparkleApply() end,
      "Keeps the game's own loot sparkle on, so you never walk past a quest item. Graphics presets switch it off; this puts it back." },
    { "Sparkle mining nodes and herbs while Find Minerals / Find Herbs is on", "nodeSparkles", "on", function() B.SparkleApply() end,
      "The game has one sparkle switch for lootable things. With this ticked it is also on while Find Minerals or Find Herbs is switched on in the minimap tracking menu." },
    { "Show the level-up card by itself when I level (/boxer levelcard shows the last one)", "levelCard", "on", nil,
      "A card when you level that says how the level went: time, quests handed in, distance walked, money and deaths. The numbers are kept either way." },
    { "Coach and pace: learn from my own play, kept on this computer only (/boxer coach, /boxer pace)", "hiveOn", "off", nil,
      "Measures how much XP you really earn per hour, per zone, from your own play. Nothing is sent to anyone. The coach needs this to have anything to say." },
    { "Pedometer: count the distance I walk", "pedometer", "on", nil,
      "Adds up the distance you cover on foot (not mounted, not on a flight). /boxer steps shows it." },
    { "Fishing: louder bobber splash", "fishSound", "off", nil, "Turns the effects up and the music down while you fish, so you hear the splash." },
    { "Fishing: pole button (pole on, weapons back)", "fishSwap", "off", nil, "A button: one click puts your fishing pole on, the next puts your weapons back." },
    { "Fishing: lure button and a warning when the lure is gone", "fishLure", "off", nil, "A lure button, and a warning when your pole has no lure or it is about to wear off." },
    { "Fishing: pick up what I fish up by itself", "fishAutoLoot", "off", nil, "Loots what you fish up without you clicking." },
    { "Fishing: catch log for each zone (/boxer fish log)", "fishLog", "off", nil, "Keeps a count of what you catch in each zone." },
    { "Fishing: show my skill and the points gained", "fishSkill", "off", nil, "Shows your fishing skill and the points you gained this session on the fishing bar." },
    { "Fishing: show what I can cook from my catch", "fishCook", "off", nil, "Shows what you could cook from your catch on the fishing bar." },
    { "Fishing: show what I have earned this session", "fishValue", "off", nil, "Shows about how much your catch is worth on the fishing bar." },
    { "Fishing: double right-click casts while the pole is on", "fishDoubleClick", "off", nil, "Casts your line when you right-click twice while the pole is on." },
}function B.ExtraGet(key)
    for _, e in ipairs(B.EXTRAS) do
        if e[2] == key then
            local v = addon.GetDB()[key]
            if e[3] == "on" then return v ~= false end
            return v == true
        end
    end
end
function B.ExtraSet(key, on)
    for _, e in ipairs(B.EXTRAS) do
        if e[2] == key then
            local db = addon.GetDB()
            if e[3] == "on" then
                if on then db[key] = nil else db[key] = false end
            else
                if on then db[key] = true else db[key] = nil end
            end
            if e[4] then pcall(e[4]) end
            return true
        end
    end
    return false
end

local panel = CreateFrame("Frame", "BoxerUI_ExtrasOptions", UIParent)
panel:Hide()
local built
local boxes = {}
local function Build()
    if built then return end
    built = true
    local page = EverydayKit.Page(panel, "Extras")
    if page.note then page.note:SetText("Small helpers. Fishing keys are in the game's Key Bindings window, under Fishing.") end
    for i, e in ipairs(B.EXTRAS) do
        local box = page:Switch((i - 1) % 2 + 1, e[1], nil, function(self) B.ExtraSet(e[2], self:GetChecked() and true or false) end)
        if B.Tip then B.Tip(box, e[1], e[5] or ("On or off. (" .. e[2] .. ")")) end
        boxes[e[2]] = box
    end
    page:Finish()
end
panel:SetScript("OnShow", function()
    Build()
    for key, box in pairs(boxes) do box:SetChecked(B.ExtraGet(key) and true or false) end
end)
