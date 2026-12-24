-- Made from BragBook\Window.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The book: a dark window that opens on a front page (a brag of the moment, three trophies, a tile for each
-- chapter). A chapter shows a card for each number. Click a card to brag about it.
local ADDON, host = ...
if host.B.ModuleSkip('BragBook', 'bragbook') then return end
host.mods = host.mods or {}
host.mods.BragBook = host.mods.BragBook or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.BragBook
local addon = ns.addon

local WIDTH, PAD, TOP = 480, 18, 170
local CARD_W, CARD_H, GAP = 142, 76, 9
local ACCENT, ON_ACCENT = { 0.20, 0.84, 0.75 }, { 0.02, 0.14, 0.12 }
local INK, FADED = { 0.95, 0.96, 0.98 }, { 0.55, 0.58, 0.65 }
local GROUND, CARD = { 0.043, 0.059, 0.086, 0.98 }, { 0.082, 0.106, 0.149, 1 }
local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\bragbook\\"
local PLAIN = "Fonts\\FRIZQT__.TTF"
local CORNERS = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }
local TAB_NAMES = { ["Getting about"] = "Travel", Embarrassing = "Shame", ["Dungeons and raids"] = "Dungeons" }

-- the game's own pictures, one for each number
local ICONS = {
    kills = "INV_Sword_04", critters = "Ability_Hunter_BeastCall", deaths = "INV_Misc_Bone_HumanSkull_01",
    life = "INV_Misc_PocketWatch_01", bestDamage = "Ability_Warrior_SavageBlow", bestDps = "Spell_Nature_Lightning",
    bestHealing = "Spell_Holy_Heal", bestHit = "Ability_Warrior_DecisiveStrike", bestMove = "Ability_Rogue_Eviscerate", damage = "Ability_DualWield", healing = "Spell_Holy_FlashHeal", interrupts = "Ability_Kick",
    foot = "INV_Boots_05", ridden = "Ability_Mount_RidingHorse", swum = "Ability_Druid_AquaticForm", flights = "INV_Feather_01",
    airtime = "INV_Feather_02", jumps = "Ability_Rogue_Sprint", hearths = "INV_Misc_Rune_01",
    earned = "INV_Misc_Coin_01", spent = "INV_Misc_Coin_05", richest = "INV_Misc_Coin_02", bestPay = "INV_Misc_Bag_10",
    rares = "INV_Misc_Gem_Sapphire_02", epics = "INV_Misc_Gem_Amethyst_02",
    quests = "INV_Misc_Note_01", fish = "INV_Misc_Fish_02", levels = "Spell_ChargePositive", played = "INV_Misc_PocketWatch_02",
    lootMoney = "INV_Misc_Bag_09", questMoney = "INV_Misc_Note_02", vendorMoney = "INV_Misc_Coin_03", greyGold = "INV_Misc_Bone_01",
    mailMoney = "INV_Letter_02", tradeMoney = "INV_Misc_Coin_04", otherMoney = "INV_Box_01", moneyMaker = "INV_Misc_Coin_06",
    shopping = "INV_Misc_Bag_08", repairs = "Trade_BlackSmithing", training = "INV_Misc_Book_11", flightFare = "INV_Feather_01",
    auctionSpent = "INV_Hammer_15", mailSpent = "INV_Letter_15", tradeSpent = "INV_Misc_Bag_07", otherSpent = "INV_Misc_QuestionMark",
    moneyPit = "INV_Misc_Coin_17",
    auctionsSold = "INV_Hammer_16", bestSale = "INV_Misc_Bag_11", bestBuy = "INV_Misc_Bag_12", bestRepair = "Trade_BlackSmithing",
    outOfRange = "Ability_Marksmanship", facing = "Ability_Rogue_Feint", noPower = "INV_Potion_76", bagsFull = "INV_Misc_Bag_08",
    helpless = "Spell_Frost_Stun", bosses = "INV_Misc_Head_Dragon_01", wipes = "Spell_Shadow_DeathScream", notReady = "INV_Misc_QuestionMark",
    ooms = "INV_Drink_10", brbs = "INV_Misc_PocketWatch_03", gzs = "INV_Misc_Horn_01", whispersOut = "INV_Letter_04", whispersIn = "INV_Letter_06",
    longSession = "INV_Misc_Candle_01", mounts = "Ability_Mount_Kodo_01", petDeaths = "Ability_Hunter_BeastSoothe", broken = "INV_Sword_10",
    destroyed = "Spell_Shadow_SacrificialShield", shots = "INV_Misc_Spyglass_02",
    perfect = "INV_Misc_Dice_01", falls = "Spell_Magic_FeatherFall", duelsWon = "INV_BannerPVP_02",
    meals = "INV_Misc_Food_14", drinks = "INV_Drink_07", potions = "INV_Potion_51",
}

-- Brag Book's own coloured pictures (media\art), one for each number; anything not listed keeps the game's icon
local ART = {
    kills = "sword", critters = "paw", deaths = "skull", life = "heart", bestDamage = "sword", bestDps = "bolt", bestHealing = "cross", bestHit = "sword", bestMove = "bolt",
    damage = "sword", healing = "cross", interrupts = "bolt", foot = "boot", ridden = "horseshoe", swum = "wave", flights = "wing",
    airtime = "wing", jumps = "boot", hearths = "house", earned = "coin", spent = "purse", richest = "coin", bestPay = "coin",
    rares = "gem", epics = "star", quests = "scroll", fish = "wave", levels = "star", played = "clock", perfect = "dice",
    falls = "tomb", ones = "dice", drowned = "wave", deathZone = "pin", afk = "zzz", deadTime = "tomb", lootMoney = "purse",
    questMoney = "scroll", vendorMoney = "coin", greys = "trash", greyGold = "trash", mailMoney = "letter", tradeMoney = "people",
    otherMoney = "purse", auctionsSold = "anvil", bestSale = "coin", moneyMaker = "crown", shopping = "bag", repairs = "anvil",
    training = "scroll", flightFare = "wing", auctionSpent = "anvil", mailSpent = "letter", tradeSpent = "people", otherSpent = "purse",
    bestBuy = "coin", bestRepair = "anvil", moneyPit = "trash", outOfRange = "target", facing = "target", noPower = "drop",
    bagsFull = "bag", helpless = "zzz", duelsWon = "sword", duelsLost = "skull", groups = "people", dungeons = "door",
    raised = "ankh", summoned = "portal", lols = "smile", emotes = "smile", dances = "note", bosses = "crown", wipes = "tomb",
    notReady = "clock", ooms = "drop", brbs = "clock", gzs = "star", rollsWon = "dice", whispersOut = "letter", whispersIn = "letter",
    raids = "door", dungeonBosses = "crown", raidBosses = "crown", dungeonWipes = "tomb", raidWipes = "tomb", inDeaths = "skull",
    cleanRuns = "star", inTime = "clock", longRun = "clock", longFight = "clock", fastKill = "bolt", favDungeon = "key", nemesis = "skull",
    meals = "food", drinks = "cup", potions = "potion", bandages = "cross", resting = "moon", spell = "star", longFlight = "wing",
    zone = "pin", longSession = "clock", mounts = "horseshoe", petDeaths = "paw", broken = "gear", destroyed = "trash",
    bossesMet = "crown", cleared = "star", nextUp = "compass", bisLooted = "gem", shots = "camera", herbs = "leaf", ore = "gem", skins = "paw", crafted = "anvil", cooked = "pan",
}
local CHAPTER_ART = {
    Fighting = "sword", ["Getting about"] = "compass", Riches = "coin", Earning = "purse", Spending = "bag", Oops = "tomb",
    Deeds = "scroll", Embarrassing = "skull", Social = "bubble", ["Dungeons and raids"] = "door", Habits = "cup", Professions = "anvil",
}
-- a picture of mine fills its square; the game's own icons are cropped to lose their frame
local function Picture(texture, art, game)
    if art then
        texture:SetTexture(MEDIA .. "art\\" .. art)
        texture:SetTexCoord(0, 1, 0, 1)
    else
        texture:SetTexture("Interface\\Icons\\" .. game)
        texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end
local frame, who, account, chosen, featured
local cards, switches, brags = {}, {}, {}
local lettering = {}          -- every string in my own font
local today = false          -- showing this login rather than all time

local function Text(parent, font, x, y, words, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(words)
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

-- my own lettering (Inter), and the game's if that will not load
local function Face(fs, size, bold)
    if not fs:SetFont(MEDIA .. (bold and "Inter-SemiBold.ttf" or "Inter-Regular.ttf"), size, "") then fs:SetFont(PLAIN, size, "") end
end

local function Words(parent, size, color, bold)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Face(fs, size, bold)
    fs:SetTextColor(color[1], color[2], color[3])
    lettering[#lettering + 1] = fs
    return fs
end

-- The game reads a font file the first time it is wanted, and a string written before then can stay blank: its
-- words are all there but never drawn. So ask for both files as I load, and write each string afresh on a redraw
local early = CreateFrame("Frame", nil, UIParent)
for _, bold in ipairs({ false, true }) do
    local fs = early:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Face(fs, 12, bold)
    fs:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", 0, 0)          -- off the screen
    fs:SetText("Brag Book")
end

local function Rewrite()
    for _, fs in ipairs(lettering) do
        local words = fs:GetText()
        if words then fs:SetText(""); fs:SetText(words) end
    end
end

local function Tint(texture, color, alpha)
    texture:SetVertexColor(color[1], color[2], color[3], alpha or color[4] or 1)
end

-- a rounded shape: three bands and four corners. Returns how to repaint it
local function Round(f, radius, color, layer)
    local flat, curved = {}, {}
    local function Band(a, ax, ay, b, bx, by, height)
        local t = f:CreateTexture(nil, layer or "BACKGROUND")
        t:SetPoint(a, ax, ay); t:SetPoint(b, bx, by)
        if height then t:SetHeight(height) end
        flat[#flat + 1] = t
    end
    Band("TOPLEFT", 0, -radius, "BOTTOMRIGHT", 0, radius)
    Band("TOPLEFT", radius, 0, "TOPRIGHT", -radius, 0, radius)
    Band("BOTTOMLEFT", radius, 0, "BOTTOMRIGHT", -radius, 0, radius)
    for _, spot in ipairs(CORNERS) do
        local t = f:CreateTexture(nil, layer or "BACKGROUND")
        t:SetTexture(MEDIA .. "corner")
        t:SetTexCoord(spot[2], spot[3], spot[4], spot[5])
        t:SetSize(radius, radius)
        t:SetPoint(spot[1])
        curved[#curved + 1] = t
    end
    local function Paint(c)
        for _, t in ipairs(flat) do t:SetColorTexture(c[1], c[2], c[3], c[4] or 1) end
        for _, t in ipairs(curved) do Tint(t, c) end
    end
    Paint(color)
    return Paint
end

-- the outline of a picked card
local function Outline(f, radius)
    local all = {}
    local function Line(a, ax, ay, b, bx, by)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        t:SetPoint(a, ax, ay); t:SetPoint(b, bx, by)
        all[#all + 1] = t
        return t
    end
    Line("TOPLEFT", radius, 0, "TOPRIGHT", -radius, 0):SetHeight(1.5)
    Line("BOTTOMLEFT", radius, 0, "BOTTOMRIGHT", -radius, 0):SetHeight(1.5)
    Line("TOPLEFT", 0, -radius, "BOTTOMLEFT", 0, radius):SetWidth(1.5)
    Line("TOPRIGHT", 0, -radius, "BOTTOMRIGHT", 0, radius):SetWidth(1.5)
    for _, spot in ipairs(CORNERS) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetTexture(MEDIA .. "rim")
        t:SetTexCoord(spot[2], spot[3], spot[4], spot[5])
        t:SetSize(radius, radius)
        t:SetPoint(spot[1])
        Tint(t, ACCENT, 1)
        all[#all + 1] = t
    end
    return function(on) for _, t in ipairs(all) do if on then t:Show() else t:Hide() end end end
end

local function Pill(parent, words, width, height, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.paint = Round(b, height / 2, CARD)
    b.label = Words(b, 12, INK, true)
    b.label:SetPoint("CENTER")
    b.label:SetText(words)
    b.light = function(on)
        b.paint(on and ACCENT or CARD)
        local c = on and ON_ACCENT or INK
        b.label:SetTextColor(c[1], c[2], c[3])
    end
    b:SetScript("OnClick", onClick)
    return b
end

-- in the window money wears real coins; chat cannot send pictures, so brags keep the letters
local COINS = { g = "Gold", s = "Silver", c = "Copper" }
-- names too long for a card
local SHORT = { bestDps = "Best per second", mailMoney = "Gold from mail", auctionSpent = "Spent at auction" }

local function Coins(words)
    return (words:gsub("(%d)([gsc])", function(digit, coin)
        return digit .. "|TInterface\\MoneyFrame\\UI-" .. COINS[coin] .. "Icon:0|t"
    end))
end
function addon.Shows(key, how)
    local words = addon.Value(key, how, today)
    if how ~= "money" then return words end
    return Coins(words)
end

-- the chapters that have anything ticked, and the ticked rows of each
local function Chapters()
    local out = {}
    for _, page in ipairs(addon.PAGES) do
        local list = {}
        for _, row in ipairs(page[2]) do if addon.Shown(row) then list[#list + 1] = row end end
        if #list > 0 then out[#out + 1] = { name = page[1], title = TAB_NAMES[page[1]] or page[1], rows = list } end
    end
    return out
end

-- what each number is, for the card under the mouse
local ABOUT = {
    kills = "Enemies you finished off.", critters = "Harmless little animals you killed.", deaths = "Every time you hit the floor.",
    life = "Your longest stretch without dying.", bestDamage = "Your biggest total for one fight, from the game's damage meter.",
    bestDps = "Your fastest damage in one fight.", bestHealing = "Your biggest healing total for one fight.",
    bestHit = "Your hardest single hit, your pet's too. Only counted while you are on your own: the game does not say who hit.",
    bestMove = "The most damage one move has done in one fight, from the game's damage meter.",
    damage = "All the damage you have done, fight by fight.", healing = "All the healing you have done, fight by fight.",
    interrupts = "Enemy casts you stopped.",
    foot = "Distance on your own two feet.", ridden = "Distance on a mount.", swum = "Distance in the water.",
    flights = "Flight paths you have taken.", airtime = "Time spent on flight paths.", jumps = "Every hop, needed or not.",
    hearths = "Times you used your hearthstone.",
    earned = "All the money that has come your way.", spent = "All the money that has left your bags.",
    richest = "The most money you have held at once.", bestPay = "The most money you got in one go.",
    rares = "Blue items you looted.", epics = "Purple items you looted.",
    quests = "Quests you have finished.", fish = "Everything that came up on your fishing line.",
    levels = "Levels since level 1.", played = "Time played on this character.",
    perfect = "Times you rolled 100 out of 100.", falls = "Times the ground won.", ones = "Times you rolled 1 out of 100.",
    drowned = "Times you ran out of breath.", deathZone = "Where you have died the most.", afk = "Time marked away from keyboard.",
    deadTime = "Time spent dead or running back.", repairs = "Money paid to fix your gear.",
    lootMoney = "Coin looted, your share of the group's too.", tradeMoney = "Money other players handed you.",
    otherMoney = "Money that arrived some other way.", moneyMaker = "Where most of your gold has come from.",
    shopping = "Money paid to vendors for goods.", training = "Money paid to trainers.", flightFare = "Fares paid to flight masters.",
    auctionSpent = "Bids, buyouts and deposits at the auction house.", mailSpent = "Money and postage sent through the mail.",
    tradeSpent = "Money handed to other players in a trade.", otherSpent = "Money that left some other way.",
    moneyPit = "Where most of your gold has gone.",
    auctionsSold = "Auctions of yours that found a buyer.", bestSale = "Your highest sale, read as you collect it from the mail.",
    bestBuy = "The most paid in one go at a vendor or auction house.", bestRepair = "Your dearest single repair.",
    outOfRange = "Times the game told you it was too far.", facing = "Times you faced the wrong way.",
    noPower = "Times you lacked the mana, rage or energy.", bagsFull = "Times there was no room.",
    helpless = "Things you tried while dead or stunned.", bosses = "Boss fights won.", wipes = "Boss fights lost.",
    notReady = "Ready checks you answered no.", ooms = "Times you typed oom.", brbs = "Times you typed brb.",
    gzs = "Times you typed gz or grats.", whispersOut = "Whispers you sent.", whispersIn = "Whispers sent to you.",
    longSession = "Your longest stay, login to logout.", mounts = "Times you got on your mount.", petDeaths = "Times your pet died.",
    broken = "Gear that wore down to nothing.", destroyed = "Items you deleted.", shots = "Screenshots you have taken.",
    duelsWon = "Duels you have won.", duelsLost = "Duels you have lost.", groups = "Groups you have been part of.",
    dungeons = "Times you walked into a dungeon.", raised = "Resurrections you accepted.", summoned = "Summons you accepted.",
    lols = "Times you typed lol.", emotes = "Emotes you have used.", dances = "Times you danced.",
    meals = "Times you sat down to eat.", drinks = "Times you sat down to drink.", potions = "Potions you have used.",
    bandages = "Bandages you have used.", resting = "Time spent resting in inns and cities.",
    spell = "The spell you cast the most.", longFlight = "Your longest single flight.", zone = "Where you spend the most time.",
    herbs = "Herbs you have gathered.", ore = "Veins you have mined.", skins = "Hides you have skinned.",
    crafted = "Things you have made.", cooked = "Food and drink you have made.", rollsWon = "Loot rolls you have won.",
    greys = "Grey items you have sold.", greyGold = "Money made from grey items.", questMoney = "Money paid out by quests.",
    vendorMoney = "Money paid out by vendors.", mailMoney = "Money that came out of the mailbox.",
    raids = "Times you walked into a raid.", dungeonBosses = "Dungeon boss fights won.", raidBosses = "Raid boss fights won.",
    dungeonWipes = "Dungeon boss fights lost.", raidWipes = "Raid boss fights lost.", inDeaths = "Times you died inside a dungeon or raid.",
    cleanRuns = "Dungeons you left after killing a boss without a single wipe.", inTime = "Time spent inside dungeons and raids.",
    longRun = "Your longest single stay inside a dungeon or raid.", longFight = "Your longest boss fight.",
    fastKill = "Your quickest boss kill, and who it was against. /brag bosses lists every boss.",
    favDungeon = "The dungeon or raid you have entered most.", bossesMet = "Different boss fights you have won, each counted once.",
    cleared = "Dungeons where you have beaten every boss.", nextUp = "The dungeon you have started on and are nearest to finishing.",
    bisLooted = "Loot that OneForAll lists as best in slot for some class and spec (needs OneForAll).", nemesis = "The boss that has wiped you most. /brag bosses lists every boss.",
}

local function Drawn(line)
    return (line:gsub("{rt(%d)}", "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_%1:0|t"))
end

-- the numbers that only start with 0.6.0, so they do not claim to go back to the day of install
local NEWER = { lootMoney = true, tradeMoney = true, otherMoney = true, moneyMaker = true, shopping = true, training = true,
    flightFare = true, auctionSpent = true, mailSpent = true, tradeSpent = true, otherSpent = true, moneyPit = true }
for _, key in ipairs({ "auctionsSold", "bestSale", "bestBuy", "bestRepair", "outOfRange", "facing", "noPower", "bagsFull",
    "helpless", "bosses", "wipes", "notReady", "ooms", "brbs", "gzs", "whispersOut", "whispersIn", "longSession", "mounts",
    "petDeaths", "broken", "destroyed", "shots" }) do NEWER[key] = true end
for _, key in ipairs({ "raids", "dungeonBosses", "raidBosses", "dungeonWipes", "raidWipes", "inDeaths", "cleanRuns", "inTime", "longRun",
    "longFight", "fastKill", "favDungeon", "nemesis", "bossesMet", "cleared", "nextUp", "bisLooted" }) do NEWER[key] = "0.7.0" end

-- where the all time number comes from, so nobody has to guess
local function Source(row)
    local key = row[1]
    if NEWER[key] then return "Counted by Brag Book since version " .. (NEWER[key] == true and "0.6.0" or NEWER[key]) .. "." end
    if addon.FromGame(key) then return "All time is the game's own total." end
    if key == "played" then return "All time is the game's own time played." end
    if key == "levels" then return "Worked out from your level." end
    local since = addon.Since()
    local from = (date and since and since > 0) and (" since " .. date("%b %d, %Y", since)) or ""
    return "Counted by Brag Book" .. from .. "."
end

function addon.About(owner, row)
    local tip = _G.GameTooltip
    if not (tip and row) then return end
    local key, how = row[1], row[3]
    local function Read(now)
        local words = addon.Value(key, how, now)
        return how == "money" and Coins(words) or words
    end
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    tip:AddLine(row[2], ACCENT[1], ACCENT[2], ACCENT[3])
    if ABOUT[key] then tip:AddLine(ABOUT[key], 0.75, 0.78, 0.85, true) end
    tip:AddLine(" ")
    tip:AddDoubleLine("All time", Read(false), 0.6, 0.63, 0.7, 1, 1, 1)
    tip:AddDoubleLine("This login", Read(true), 0.6, 0.63, 0.7, 1, 1, 1)
    tip:AddLine(Source(row), 0.6, 0.63, 0.7, true)
    local line = addon.Sentence(row)
    if line then
        tip:AddLine(" ")
        tip:AddLine("Bragged as: " .. Drawn(line), 1, 1, 1, true)
    end
    tip:AddLine(addon.Picked(key) and "Picked. Click to drop it." or "Click to brag about it.", ACCENT[1], ACCENT[2], ACCENT[3])
    tip:Show()
end

-- a card: one number, its picture and its name. Clicking it picks it to brag about
local function Card(list, i, width)
    local c = list[i]
    if c then return c end
    c = CreateFrame("Button", nil, frame)
    c:SetSize(width, CARD_H)
    Round(c, 12, CARD)
    c.outline = Outline(c, 12)
    local glow = c:CreateTexture(nil, "HIGHLIGHT")
    glow:SetColorTexture(1, 1, 1, 0.04)
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("BOTTOMRIGHT", -4, 4)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(21, 21)
    c.icon:SetPoint("TOPLEFT", 12, -10)
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)          -- without the game's square frame
    c.value = Words(c, 19, INK, true); c.value:SetPoint("TOPLEFT", 12, -32)
    c.name = Words(c, 10, FADED); c.name:SetPoint("TOPLEFT", 12, -58)
    c.name:SetWidth(width - 18); c.name:SetJustifyH("LEFT"); c.name:SetWordWrap(false)
    c:SetScript("OnClick", function(self)
        addon.TogglePick(self.key); addon.Redraw()
        addon.About(self, self.row)
    end)
    c:SetScript("OnEnter", function(self) addon.About(self, self.row) end)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    list[i] = c
    return c
end

local function Show(c, row, x, y)
    c.key, c.row = row[1], row
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", x, y)
    local words = addon.Shows(row[1], row[3])
    Face(c.value, (row[3] == "money" or #words > 9) and 14 or 19, true)
    c.value:SetText(words)
    c.name:SetText(SHORT[row[1]] or row[2])
    Picture(c.icon, ART[row[1]], ICONS[row[1]] or "INV_Misc_Book_09")
    c.outline(addon.Picked(row[1]))
    c:Show()
end

-- the three trophies on the front page: what I picked, then the usual favourites
local FAVOURITES = { "kills", "richest", "bosses", "deaths", "quests", "foot", "jumps" }
local function Trophies()
    local out, had, byKey = {}, {}, {}
    local function Take(row)
        if row and #out < 3 and not had[row[1]] and addon.Shown(row) then had[row[1]] = true; out[#out + 1] = row end
    end
    for _, page in ipairs(addon.PAGES) do
        for _, row in ipairs(page[2]) do
            byKey[row[1]] = row
            if addon.Picked(row[1]) then Take(row) end
        end
    end
    for _, key in ipairs(FAVOURITES) do Take(byKey[key]) end
    return out
end

-- the brag of the moment: any number that has something to say. It stays put until another is asked for
local function Feature(another)
    local all = {}
    for _, page in ipairs(addon.PAGES) do
        for _, row in ipairs(page[2]) do
            if addon.Shown(row) and addon.Sentence(row) then all[#all + 1] = row end
        end
    end
    if #all == 0 then featured = nil; return nil end
    local at
    for i, row in ipairs(all) do if row == featured then at = i end end
    if not at or another then
        local pick = math.random(#all)
        if pick == at then pick = pick % #all + 1 end
        featured = all[pick]
    end
    return addon.Sentence(featured)
end
addon.Feature = Feature

-- time played: this character, and everyone on the account that the book has met
function addon.Times()
    local total, count = addon.Account()
    return "Played " .. addon.Value("played", "time") .. "  \194\183  account " .. addon.Format(total, "time")
        .. " (" .. count .. (count == 1 and " character)" or " characters)")
end

local CHAPTER_ICONS = {
    Fighting = "INV_Sword_04", ["Getting about"] = "INV_Misc_Map_01", Riches = "INV_Misc_Coin_02", Earning = "INV_Misc_Bag_09",
    Spending = "INV_Misc_Coin_05", Oops = "Spell_Shadow_DeathScream", Deeds = "INV_Misc_Note_01", Embarrassing = "INV_Misc_Bone_HumanSkull_01",
    Social = "INV_Letter_15", ["Dungeons and raids"] = "INV_Misc_Key_03", Habits = "INV_Drink_07", Professions = "Trade_BlackSmithing",
}
local TILE_W, TILE_H = 105, 54
local BODY = -62                 -- where a page starts, under the header

local front, inside, tiles, trophies = {}, {}, {}, {}
local brag, bragWords, back, heading

local function Likely() return (IsInGroup and IsInGroup()) and "party" or "say" end

local function Tile(i)
    local b = tiles[i]
    if b then return b end
    b = CreateFrame("Button", nil, frame)
    b:SetSize(TILE_W, TILE_H)
    Round(b, 12, CARD)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetColorTexture(1, 1, 1, 0.05)
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("BOTTOMRIGHT", -4, 4)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(26, 26)
    b.icon:SetPoint("TOP", 0, -8)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.label = Words(b, 11, INK, true)
    b.label:SetPoint("BOTTOM", 0, 9)
    b:SetScript("OnClick", function(self) chosen = self.chapter; addon.Redraw() end)
    tiles[i] = b
    return b
end

local function Fill()
    if not frame then return end
    local chapters = Chapters()
    local open
    for _, c in ipairs(chapters) do if c.name == chosen then open = c end end
    chosen = open and open.name or nil

    local level = UnitLevel and UnitLevel("player")
    who:SetText(((UnitName and UnitName("player")) or "") .. (level and ("  \194\183  level " .. level) or ""))
    account:SetText(addon.Times())

    for _, f in ipairs(front) do if open then f:Hide() else f:Show() end end
    for _, f in ipairs(inside) do if open then f:Show() else f:Hide() end end
    for _, t in ipairs(tiles) do t:Hide() end
    for _, c in ipairs(trophies) do c:Hide() end
    for _, c in ipairs(cards) do c:Hide() end

    if open then
        heading:SetText(open.title)
        for i, row in ipairs(open.rows) do
            Show(Card(cards, i, CARD_W), row, PAD + ((i - 1) % 3) * (CARD_W + GAP), BODY - 34 - math.floor((i - 1) / 3) * (CARD_H + GAP))
        end
    else
        local line = Feature()
        bragWords:SetText(line and Drawn(line) or "Nothing to brag about yet. Go and do something.")
        for i, row in ipairs(Trophies()) do
            Show(Card(trophies, i, CARD_W), row, PAD + (i - 1) * (CARD_W + GAP), BODY - 104)
        end
        for i, c in ipairs(chapters) do
            local b = Tile(i)
            b.chapter = c.name
            b.label:SetText(c.title)
            Picture(b.icon, CHAPTER_ART[c.name], CHAPTER_ICONS[c.name] or "INV_Misc_Book_09")
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", PAD + ((i - 1) % 4) * (TILE_W + 8), BODY - 210 - math.floor((i - 1) / 4) * (TILE_H + 8))
            b:Show()
        end
    end

    for _, s in ipairs(switches) do s.light(s.today == today) end
    -- the brag most likely wanted is lit: the party when I am in one
    for _, b in ipairs(brags) do b.light(b.where == Likely()) end

    -- as tall as the tallest page, so it does not jump about and never scrolls
    local tall = -BODY + 210 + math.ceil(#chapters / 4) * (TILE_H + 8)
    for _, c in ipairs(chapters) do tall = math.max(tall, -BODY + 34 + math.ceil(#c.rows / 3) * (CARD_H + GAP)) end
    frame:SetSize(WIDTH, tall + 52)
    Rewrite()
end
-- which window: "front" (the usual), "cards" or "list". The list used to be a tick of its own
addon.STYLES = { { "front", "Front page" }, { "cards", "Cards" }, { "list", "List" } }
function addon.Style()
    local d = BragBookDB
    local style = d and (d.style or (d.oldStyle and "list"))
    if style == "cards" or style == "list" then return style end
    return "front"
end
function addon.OldStyle() return addon.Style() == "list" end
local function Other() local s = addon.Style(); return (s == "list" and ns.old) or (s == "cards" and ns.cards) or nil end
function addon.Redraw() local w = Other(); if w then w.Fill() else Fill() end end
function addon.Chosen() return chosen end
function addon.OpenChapter(name) chosen = name; addon.Redraw() end

local function Build()
    frame = CreateFrame("Frame", "BragBook_Window", UIParent)
    frame:SetFrameStrata("HIGH")
    frame:SetPoint("CENTER")
    frame:SetSize(WIDTH, 480)
    frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    Round(frame, 20, GROUND)
    -- artwork drawn for the book: a glow over the body, a banner across the top
    local glow = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    glow:SetTexture(MEDIA .. "glow")
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("BOTTOMRIGHT", -4, 4)
    local banner = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    banner:SetTexture(MEDIA .. "header")
    banner:SetPoint("TOPLEFT"); banner:SetPoint("TOPRIGHT"); banner:SetHeight(WIDTH / 8)

    who = Words(frame, 14, INK, true)
    who:SetPoint("TOPLEFT", PAD, -16)
    account = Words(frame, 11, FADED)
    account:SetPoint("TOPLEFT", PAD, -38)

    local close = Pill(frame, "x", 22, 22, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -12, -12)
    switches = {}
    for i, words in ipairs({ "All time", "This login" }) do
        local s = Pill(frame, words, i == 1 and 68 or 80, 22, function() today = i == 2; Fill() end)
        s.today = i == 2
        s:SetPoint("TOPRIGHT", i == 1 and -124 or -40, -12)
        switches[i] = s
    end

    -- the front page: the brag of the moment, three trophies, then the chapters
    brag = CreateFrame("Button", nil, frame)
    brag:SetSize(WIDTH - 2 * PAD, 92)
    brag:SetPoint("TOPLEFT", PAD, BODY)
    Round(brag, 12, CARD)
    local rays = brag:CreateTexture(nil, "BACKGROUND", nil, 1)
    rays:SetTexture(MEDIA .. "rays")
    rays:SetAllPoints()
    Outline(brag, 12)(true)
    brag:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local head = Words(brag, 10, FADED)
    head:SetPoint("TOP", 0, -10)
    head:SetText("Today's brag")
    bragWords = Words(brag, 14, INK, true)
    bragWords:SetPoint("TOPLEFT", 14, -28); bragWords:SetPoint("BOTTOMRIGHT", -14, 24)
    bragWords:SetWordWrap(true)
    local hint = Words(brag, 10, ACCENT)
    hint:SetPoint("BOTTOM", 0, 9)
    hint:SetText("Click to shout it  \194\183  right-click for another")
    brag:SetScript("OnClick", function(_, button)
        if button == "RightButton" then Feature(true); Fill()
        elseif featured then addon.SendLine(addon.Sentence(featured), Likely()) end
    end)
    local more = Words(frame, 10, FADED)
    more:SetPoint("TOPLEFT", PAD, BODY - 192)
    more:SetText("Chapters")
    front = { brag, more }

    back = Pill(frame, "< Back", 60, 22, function() chosen = nil; Fill() end)
    back:SetPoint("TOPLEFT", PAD, BODY)
    heading = Words(frame, 14, ACCENT, true)
    heading:SetPoint("TOPLEFT", PAD + 72, BODY - 4)
    inside = { back, heading }

    brags = {}
    local wide = (WIDTH - 2 * PAD - 2 * GAP) / 3
    for i, where in ipairs({ "say", "party", "guild" }) do
        local b = Pill(frame, "Brag to " .. where, wide, 32, function() addon.Brag(where) end)
        b.where = where
        b:SetPoint("BOTTOMLEFT", PAD + (i - 1) * (wide + GAP), 14)
        -- hovering shows the very lines the click would send
        b:SetScript("OnEnter", function(self) addon.Preview(self, where) end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        brags[i] = b
    end

    -- redrawn each second, and on the very next frame after opening
    local since = 0
    frame:SetScript("OnShow", function() since = 1 end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since >= 1 then since = 0; Fill() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BragBook_Window") end
    frame:Hide()
    Fill()
end
--------------------------------------------------------------------------------
-- The Cards style: one headline number, chapters as pills and a card for each number
--------------------------------------------------------------------------------
do
local frame, who, account, hero, heroWords, chosen
local tabs, cards, switches, brags = {}, {}, {}, {}
local today = false

-- the headline: the first number I picked to brag about, else my killing blows
local function Headline()
    local first
    for _, page in ipairs(addon.PAGES) do
        for _, row in ipairs(page[2]) do
            if addon.Picked(row[1]) then return row end
            if row[1] == "kills" then first = row end
        end
    end
    return first
end

local function Card(i)    local c = cards[i]
    if c then return c end
    c = CreateFrame("Button", nil, frame)
    c:SetSize(CARD_W, CARD_H)
    local column, line = (i - 1) % 3, math.floor((i - 1) / 3)
    c:SetPoint("TOPLEFT", PAD + column * (CARD_W + GAP), -TOP - line * (CARD_H + GAP))
    Round(c, 12, CARD)
    c.outline = Outline(c, 12)
    local glow = c:CreateTexture(nil, "HIGHLIGHT")
    glow:SetColorTexture(1, 1, 1, 0.04)
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("BOTTOMRIGHT", -4, 4)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(21, 21)
    c.icon:SetPoint("TOPLEFT", 12, -10)
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)          -- without the game's square frame
    c.value = Words(c, 19, INK, true); c.value:SetPoint("TOPLEFT", 12, -32)
    c.name = Words(c, 10, FADED); c.name:SetPoint("TOPLEFT", 12, -58)
    c.name:SetWidth(CARD_W - 18); c.name:SetJustifyH("LEFT"); c.name:SetWordWrap(false)
    c:SetScript("OnClick", function(self)
        addon.TogglePick(self.key); addon.Redraw()
        addon.About(self, self.row)
    end)
    c:SetScript("OnEnter", function(self) addon.About(self, self.row) end)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    cards[i] = c
    return c
end

local function Fill()
    if not frame then return end
    local chapters = Chapters()
    local open = chapters[1]
    for _, c in ipairs(chapters) do if c.name == chosen then open = c end end
    chosen = open and open.name or nil

    local level = UnitLevel and UnitLevel("player")
    who:SetText(((UnitName and UnitName("player")) or "") .. (level and ("  \194\183  level " .. level) or ""))
    account:SetText(addon.Times())
    local head = Headline()
    hero:SetText(head and addon.Shows(head[1], head[3]) or "")
    heroWords:SetText(head and head[2]:lower() or "")

    local x, down = PAD, 0
    for i = 1, math.max(#chapters, #tabs) do
        local tab, c = tabs[i], chapters[i]
        if not tab then
            tab = Pill(frame, "", 60, 24, function(self) chosen = self.chapter; addon.Redraw() end)
            tabs[i] = tab
        end
        if c then
            tab.chapter = c.name
            tab.label:SetText(c.title)
            local width = math.floor((tab.label:GetStringWidth() or 0) + 24)
            tab:SetSize(math.max(width, 48), 24)
            tab:ClearAllPoints()
            if x + math.max(width, 48) > WIDTH - PAD then x, down = PAD, down + 28 end
            tab:SetPoint("TOPLEFT", x, -134 - down)
            x = x + math.max(width, 48) + 6
            tab.light(c.name == chosen)
            tab:Show()
        else
            tab:Hide()
        end
    end

    local list = open and open.rows or {}
    for i = 1, math.max(#list, #cards) do
        local row = list[i]
        if row then
            local c = Card(i)
            c.key, c.row = row[1], row
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", PAD + ((i - 1) % 3) * (CARD_W + GAP), -TOP - down - math.floor((i - 1) / 3) * (CARD_H + GAP))
            local words = addon.Shows(row[1], row[3])
            Face(c.value, (row[3] == "money" or #words > 9) and 14 or 19, true)
            c.value:SetText(words)
            c.name:SetText(SHORT[row[1]] or row[2])
            Picture(c.icon, ART[row[1]], ICONS[row[1]] or "INV_Misc_Book_09")
            c.outline(addon.Picked(row[1]))
            c:Show()
        else
            cards[i]:Hide()
        end
    end

    for _, s in ipairs(switches) do s.light(s.today == today) end
    -- the brag most likely wanted is lit: the party when I am in one
    local likely = (IsInGroup and IsInGroup()) and "party" or "say"
    for _, b in ipairs(brags) do b.light(b.where == likely) end

    -- as tall as the fullest chapter, so it does not jump about and never scrolls
    local most = 3
    for _, c in ipairs(chapters) do most = math.max(most, #c.rows) end
    frame:SetSize(WIDTH, TOP + down + math.ceil(most / 3) * (CARD_H + GAP) + 52)
    Rewrite()
end
local function Build()
    frame = CreateFrame("Frame", "BragBook_CardsWindow", UIParent)
    frame:SetFrameStrata("HIGH")
    frame:SetPoint("CENTER")
    frame:SetSize(WIDTH, 480)
    frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    Round(frame, 20, GROUND)
    -- artwork drawn for the book: a glow over the body, a banner across the top
    local glow = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    glow:SetTexture(MEDIA .. "glow")
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("BOTTOMRIGHT", -4, 4)
    local banner = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    banner:SetTexture(MEDIA .. "header")
    banner:SetPoint("TOPLEFT"); banner:SetPoint("TOPRIGHT"); banner:SetHeight(WIDTH / 8)

    who = Words(frame, 14, INK, true)
    who:SetPoint("TOPLEFT", PAD, -16)
    account = Words(frame, 11, FADED)
    account:SetPoint("TOPLEFT", PAD, -38)
    hero = Words(frame, 44, INK, true)
    hero:SetPoint("TOPLEFT", PAD, -60)
    heroWords = Words(frame, 13, ACCENT)
    heroWords:SetPoint("TOPLEFT", PAD, -110)

    local close = Pill(frame, "x", 22, 22, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -12, -12)
    switches = {}
    for i, words in ipairs({ "All time", "This login" }) do
        local s = Pill(frame, words, i == 1 and 68 or 80, 22, function() today = i == 2; Fill() end)
        s.today = i == 2
        s:SetPoint("TOPRIGHT", i == 1 and -124 or -40, -12)
        switches[i] = s
    end

    brags = {}
    local wide = (WIDTH - 2 * PAD - 2 * GAP) / 3
    for i, where in ipairs({ "say", "party", "guild" }) do
        local b = Pill(frame, "Brag to " .. where, wide, 32, function() addon.Brag(where) end)
        b.where = where
        b:SetPoint("BOTTOMLEFT", PAD + (i - 1) * (wide + GAP), 14)
        -- hovering shows the very lines the click would send
        b:SetScript("OnEnter", function(self) addon.Preview(self, where) end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        brags[i] = b
    end

    -- redrawn each second, and on the very next frame after opening
    local since = 0
    frame:SetScript("OnShow", function() since = 1 end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since >= 1 then since = 0; Fill() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BragBook_CardsWindow") end
    frame:Hide()
    Fill()
end

ns.cards = {
    Fill = Fill,
    Shown = function() return frame ~= nil and frame:IsShown() end,
    Hide = function() if frame then frame:Hide() end end,
    Toggle = function()
        if not frame then Build() end
        if frame:IsShown() then frame:Hide() else Fill(); frame:Show() end
    end,
}
end
function addon.Preview(owner, where)
    local tip = _G.GameTooltip
    if not tip then return end
    tip:SetOwner(owner, "ANCHOR_TOP")
    tip:AddLine("Clicking says this in " .. where .. " (all time):", ACCENT[1], ACCENT[2], ACCENT[3])
    local lines = addon.Highlights()
    if #lines == 0 then tip:AddLine("Nothing to brag about yet.", 0.6, 0.63, 0.7) end
    for _, line in ipairs(lines) do
        tip:AddLine(Drawn(line), 1, 1, 1, true)
    end
    tip:Show()
end

function addon.Toggle()
    local other = Other()
    if other then other.Toggle() return end
    if not frame then Build() end
    -- it opens on the front page, with a fresh brag
    if frame:IsShown() then frame:Hide() else chosen, featured = nil, nil; Fill(); frame:Show() end
end
-- swap the look; whichever window was open stays open, in the new one
function addon.SetStyle(style)
    local open = (frame ~= nil and frame:IsShown()) or ns.old.Shown() or ns.cards.Shown()
    if frame then frame:Hide() end
    ns.old.Hide()
    ns.cards.Hide()
    if not BragBookDB then addon.InitDB() end
    BragBookDB.style, BragBookDB.oldStyle = style, nil
    if open then addon.Toggle() end
end
function addon.SetOldStyle(on) addon.SetStyle(on and "list" or "front") end
-- the button on the minimap: click for the book, right-click for the options, drag it round the rim
local mini, category
local function Spot() return (BragBookDB and BragBookDB.minimap) or {} end
local function Keep()
    if not BragBookDB then addon.InitDB() end
    BragBookDB.minimap = BragBookDB.minimap or {}
    return BragBookDB.minimap
end
local function PlaceMini()
    local angle = math.rad(Spot().angle or 200)
    local radius = ((Minimap:GetWidth() or 140) / 2) + 6
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end
function addon.OpenOptions()
    if Settings and Settings.OpenToCategory and category then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory("Brag Book") end
end
function addon.MiniShown() return not Spot().hide end
function addon.MakeMini()
    if mini or not _G.Minimap then return mini end
    mini = CreateFrame("Button", "BragBook_MinimapButton", Minimap)
    mini:SetSize(31, 31)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(8)
    mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mini:RegisterForDrag("LeftButton")
    local icon = mini:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture(MEDIA .. "art\\scroll")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = mini:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    mini:SetScript("OnClick", function(_, button)
        if button == "RightButton" then addon.OpenOptions() else addon.Toggle() end
    end)
    mini:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            Keep().angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            PlaceMini()
        end)
    end)
    mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mini:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Brag Book", ACCENT[1], ACCENT[2], ACCENT[3])
        GameTooltip:AddLine("Click: open the book", 1, 1, 1)
        GameTooltip:AddLine("Right-click: options", 1, 1, 1)
        GameTooltip:AddLine("Drag: move the button", 1, 1, 1)
        GameTooltip:Show()
    end)
    mini:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    PlaceMini()
    if not addon.MiniShown() then mini:Hide() end
    return mini
end
function addon.SetMini(on)
    Keep().hide = (not on) or nil
    if addon.MakeMini() then
        if on then mini:Show() else mini:Hide() end
    end
end
local login = CreateFrame("Frame")
if login.RegisterEvent then login:RegisterEvent("PLAYER_LOGIN") end
login:SetScript("OnEvent", function() addon.InitDB(); addon.MakeMini() end)

-- the page under the game's own Options, AddOns: a tick for every row, two to a line
local panel = CreateFrame("Frame", "BragBook_Options", UIParent)
panel.name = "Brag Book"
panel:Hide()
local built
panel:SetScript("OnShow", function()
    if built then return end
    built = true
    Text(panel, "GameFontNormalLarge", 16, -16, "Brag Book")
    Text(panel, "GameFontHighlightSmall", 16, -40, "Tick what the book shows. Everything is counted either way.")
    Text(panel, "GameFontHighlightSmall", 16, -56, "")
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", 16, -74)
    b:SetSize(220, 22)
    b:SetText("Open my Brag Book")
    b:SetScript("OnClick", function() addon.Toggle() end)

    Text(panel, "GameFontHighlightSmall", 16, -107, "Window style")
    local picks = {}
    for i, style in ipairs(addon.STYLES) do
        local pick = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        pick:SetPoint("TOPLEFT", 120 + (i - 1) * 130, -102)
        pick:SetSize(22, 22)
        Text(panel, "GameFontHighlightSmall", 146 + (i - 1) * 130, -107, style[2])
        pick:SetChecked(addon.Style() == style[1])
        pick:SetScript("OnClick", function()
            addon.SetStyle(style[1])
            for j, other in ipairs(picks) do other:SetChecked(j == i) end
        end)
        picks[i] = pick
    end

    local dot = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    dot:SetPoint("TOPLEFT", 400, -74)
    dot:SetSize(22, 22)
    Text(panel, "GameFontHighlightSmall", 426, -79, "Minimap button")
    dot:SetChecked(addon.MiniShown())
    dot:SetScript("OnClick", function(self) addon.SetMini(self:GetChecked() and true or false) end)

    local list = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    list:SetPoint("TOPLEFT", 8, -130)
    list:SetPoint("BOTTOMRIGHT", -30, 8)
    local holder = CreateFrame("Frame", nil, list)
    list:SetScrollChild(holder)
    local y = 0
    for _, page in ipairs(addon.PAGES) do
        Text(holder, "GameFontNormal", 8, y - 4, page[1], ACCENT[1], ACCENT[2], ACCENT[3])
        y = y - 24
        for i, row in ipairs(page[2]) do
            local column = (i - 1) % 2
            local box = CreateFrame("CheckButton", nil, holder, "UICheckButtonTemplate")
            box:SetPoint("TOPLEFT", 8 + column * 250, y)
            box:SetSize(22, 22)
            Text(holder, "GameFontHighlightSmall", 32 + column * 250, y - 5, row[2])
            box:SetChecked(addon.Shown(row))
            box:SetScript("OnClick", function(self) addon.SetShown(row[1], self:GetChecked() and true or false) end)
            if column == 1 or i == #page[2] then y = y - 24 end
        end
        y = y - 6
    end
    holder:SetSize(520, -y)
end)
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "Brag Book")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end
