BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's dog tags: silly badges for the things that happen to you. Counted per character from the day BoxerUI has them
-- (levels and money count what you already have). A tag pops up with a woof when you earn it, the newest shows on the
-- level-up card, and /boxer tags lists them all.
--   /boxer tags            the list
--   /boxer tags on|off     pop one up when it is earned, or not (on to start with; counting carries on either way)
local ADDON, ns = ...
local B = ns.B

local ART = "Interface\\AddOns\\" .. ADDON .. "\\media\\dogtag"
local POOP = "Interface\\AddOns\\" .. ADDON .. "\\media\\poop"
local WOOF = "Interface\\AddOns\\" .. ADDON .. "\\media\\woof.ogg"

-- { id, name, what it is for, stat, goal }
B.TAGS = {
    { "bonk", "Bonk", "Fall to your death", "falls", 1 },
    { "listener", "Good Listener", "Walk the welcome tour to the end", "tours", 1 },
    { "flyer", "Can't Fly", "Fall to your death 10 times", "falls", 10 },
    { "nap", "Lie Down", "Die 10 times", "deaths", 10 },
    { "nine", "Nine Lives", "Die 50 times", "deaths", 50 },
    { "paddle", "Doggy Paddle", "Drown", "drowned", 1 },
    { "catch", "First Catch", "Fish something up", "fish", 1 },
    { "fisher", "Wet Nose", "Fish up 100 things", "fish", 100 },
    { "zoom", "Zoomies", "Jump 1,000 times", "jumps", 1000 },
    { "roo", "Part Kangaroo", "Jump 10,000 times", "jumps", 10000 },
    { "good", "Good Boy", "Hand in 50 quests", "quests", 50 },
    { "best", "Very Good Boy", "Hand in 500 quests", "quests", 500 },
    { "sniff", "Sniffing Around", "Visit 20 zones", "zones", 20 },
    { "digger", "Digger", "Loot 500 times", "loots", 500 },
    { "bone", "Big Bone", "Hold 100 gold", "gold", 100 },
    { "hoard", "Treat Hoarder", "Hold 1,000 gold", "gold", 1000 },
    { "alpha", "Alpha", "Bring down 25 dungeon bosses", "bosses", 25 },
    { "home", "Homesick", "Use your hearthstone 25 times", "hearths", 25 },
    { "ride", "Car Ride!", "Take 25 flights", "flights", 25 },
    { "snooze", "Nap Time", "Go away 10 times", "afk", 10 },
    { "dance", "Tail Wagger", "Dance 25 times", "dances", 25 },
    { "leash", "Off the Leash", "Reach level 40", "level", 40 },
    { "grown", "All Grown Up", "Reach level 60", "level", 60 },
    { "pup", "Puppy", "Reach level 10", "level", 10 },
    { "teeth", "Teething", "Reach level 20", "level", 20 },
    { "gravity", "Gravity's Pet", "Fall to your death 25 times", "falls", 25 },
    { "playdead", "Play Dead", "Die 100 times", "deaths", 100 },
    { "soggy", "Soggy Dog", "Drown 10 times", "drowned", 10 },
    { "seadog", "Old Sea Dog", "Fish up 500 things", "fish", 500 },
    { "pogo", "Pogo Pup", "Jump 50,000 times", "jumps", 50000 },
    { "fetch", "Fetch!", "Hand in 10 quests", "quests", 10 },
    { "bestest", "Bestest Boy", "Hand in 1,000 quests", "quests", 1000 },
    { "smells", "New Smells", "Visit 5 zones", "zones", 5 },
    { "marked", "Marked It All", "Visit 40 zones", "zones", 40 },
    { "nose", "Nose Down", "Loot 100 times", "loots", 100 },
    { "junk", "Junkyard Dog", "Loot 2,500 times", "loots", 2500 },
    { "milk", "Milk Bone", "Hold 10 gold", "gold", 10 },
    { "topdog", "Top Dog", "Hold 5,000 gold", "gold", 5000 },
    { "guard", "Guard Dog", "Bring down a dungeon boss", "bosses", 1 },
    { "bigbad", "Big Bad Dog", "Bring down 100 dungeon bosses", "bosses", 100 },
    { "pack", "Pack Hunter", "Bring down 10 raid bosses", "raid", 10 },
    { "door", "Dog Door", "Use your hearthstone 100 times", "hearths", 100 },
    { "window", "Head Out the Window", "Take 100 flights", "flights", 100 },
    { "sleeping", "Let Sleeping Dogs Lie", "Go away 50 times", "afk", 50 },
    { "pony", "Dog and Pony Show", "Dance 100 times", "dances", 100 },
    { "speak", "Speak!", "/bark 25 times", "barks", 25 },
    { "eyes", "Puppy Eyes", "/beg 10 times", "begs", 10 },
    { "slobber", "Slobber", "/lick 10 times", "licks", 10 },
    { "cuddle", "Cuddle Bug", "/hug 25 times", "hugs", 25 },
    { "grr", "Grrr", "/growl 10 times", "growls", 10 },
    { "treats", "Treat Run", "Visit merchants 100 times", "shops", 100 },
    { "animal", "Pack Animal", "Join 25 groups", "groups", 25 },
    { "comeback", "Here, Boy!", "Be offered a resurrect 10 times", "rezzed", 10 },
    -- bad dog
    { "accident", "Had an Accident", "Die in a dungeon or raid", "indoors", 1 },
    { "chewtoy", "Chew Toy", "Die in dungeons 25 times", "indoors", 25 },
    { "mess", "Made a Mess", "Wipe on a boss", "wipes", 1 },
    { "rug", "Ruined the Rug", "Wipe on bosses 10 times", "wipes", 10 },
    { "stole", "Stole Off the Table", "Need what you can never use", "ninja", 1 },
    { "spit", "Bad Manners", "/spit 5 times", "spits", 5 },
    { "rude", "No Manners", "/rude 5 times", "rudes", 5 },
    { "chewed", "Chewed It Up", "Let a piece of gear break", "broken", 1 },
    { "whimper", "Whimper", "/cry 10 times", "cries", 10 },
    { "graveyard", "Graveyard Regular", "Die 250 times", "deaths", 250 },
    { "scorched", "Scorched the Lawn", "Wipe on bosses 50 times", "wipes", 50 },
    { "splat", "Splat", "Fall to your death 50 times", "falls", 50 },
    -- more good ones
    { "cheer", "Pom Pom Tail", "/cheer 10 times", "cheers", 10 },
    { "wave", "Shake a Paw", "/wave 25 times", "waves", 25 },
    { "salute", "Sit, Stay, Salute", "/salute 10 times", "salutes", 10 },
    { "laugh", "Happy Pup", "/laugh 25 times", "laughs", 25 },
    { "chicken", "Chased the Chicken", "/chicken 5 times", "chickens", 5 },
    { "roar", "Little Big Roar", "/roar 10 times", "roars", 10 },
    { "cheese", "Say Cheese", "Take 10 screenshots", "shots", 10 },
    { "model", "Cover Dog", "Take 100 screenshots", "shots", 100 },
    { "moon", "Jumped the Moon", "Jump 100,000 times", "jumps", 100000 },
    { "mailman", "Got the Mailman", "Open a mailbox 100 times", "mails", 100 },
    { "auction", "Sniffed the Bargains", "Visit the auction house 50 times", "auctions", 50 },
    { "bury", "Buried It", "Visit your bank 50 times", "banks", 50 },
    { "swap", "Trading Toys", "Open a trade 25 times", "trades", 25 },
    { "called", "Come When Called", "Be summoned 10 times", "summons", 10 },
    { "ready", "Ears Up", "Answer 25 ready checks", "checks", 25 },
    { "scrap", "Scrappy", "Be challenged to 10 duels", "duels", 10 },
    { "leader", "Leader of the Pack", "Bring down 250 dungeon bosses", "bosses", 250 },
    { "wolves", "Runs With Wolves", "Bring down 50 raid bosses", "raid", 50 },
    { "frequent", "Frequent Fetcher", "Take 250 flights", "flights", 250 },
    { "territory", "My Territory", "Visit 30 zones", "zones", 30 },
    { "legend", "Legendary Good Boy", "Hand in 2,500 quests", "quests", 2500 },
}
-- The Golden Collar: the harder set, out of sight until every tag above is earned. The sixth is its picture
B.GOLD_TAGS = {
    { "g_jumps", "Perpetual Motion", "Jump 250,000 times", "jumps", 250000, "Ability_Rogue_Sprint" },
    { "g_fish", "Moby Dog", "Fish up 2,500 things", "fish", 2500, "INV_Misc_Fish_14" },
    { "g_quests", "Saint Bernard", "Hand in 5,000 quests", "quests", 5000, "Spell_Holy_PrayerOfHealing" },
    { "g_zones", "Every Last Corner", "Visit 50 zones", "zones", 50, "INV_Misc_Map_01" },
    { "g_loots", "The Hoover", "Loot 25,000 times", "loots", 25000, "INV_Misc_Bag_10" },
    { "g_gold", "Golden Retriever", "Hold 10,000 gold", "gold", 10000, "INV_Misc_Coin_01" },
    { "g_bosses", "Cerberus", "Bring down 1,000 dungeon bosses", "bosses", 1000, "Ability_Hunter_BeastTaming" },
    { "g_raid", "Hellhound", "Bring down 200 raid bosses", "raid", 200, "INV_Misc_Head_Dragon_01" },
    { "g_hearths", "Always Comes Home", "Use your hearthstone 500 times", "hearths", 500, "INV_Misc_Rune_01" },
    { "g_flights", "Sky Dog", "Take 1,000 flights", "flights", 1000, "Ability_Mount_Gryphon_01" },
    { "g_afk", "Professional Napper", "Go away 250 times", "afk", 250, "Spell_Nature_Sleep" },
    { "g_dances", "Best in Show", "Dance 500 times", "dances", 500, "INV_Crown_01" },
    { "g_barks", "Never Shuts Up", "/bark 500 times", "barks", 500, "Ability_Warrior_BattleShout" },
    { "g_hugs", "Therapy Dog", "/hug 250 times", "hugs", 250, "Spell_Holy_LayOnHands" },
    { "g_waves", "Parade Dog", "/wave 250 times", "waves", 250, "Spell_Holy_PrayerOfFortitude" },
    { "g_shots", "Paparazzi Pup", "Take 500 screenshots", "shots", 500, "INV_Misc_Spyglass_03" },
    { "g_mails", "Postal Nemesis", "Open a mailbox 1,000 times", "mails", 1000, "INV_Letter_15" },
    { "g_auctions", "Dog Eat Dog", "Visit the auction house 500 times", "auctions", 500, "INV_Misc_Coin_02" },
    { "g_banks", "Bone Yard", "Visit your bank 500 times", "banks", 500, "INV_Misc_Bone_01" },
    { "g_shops", "Best Customer", "Visit merchants 1,000 times", "shops", 1000, "INV_Misc_Food_14" },
    { "g_groups", "Everybody's Friend", "Join 250 groups", "groups", 250, "Ability_Hunter_BeastCall" },
    { "g_summons", "Perfect Recall", "Be summoned 100 times", "summons", 100, "Spell_Shadow_Twilight" },
    { "g_checks", "Always Listening", "Answer 250 ready checks", "checks", 250, "INV_Misc_Ear_Human_01" },
    { "g_duels", "Yard Champion", "Be challenged to 100 duels", "duels", 100, "Ability_DualWield" },
    { "g_rezzed", "Back From the Vet", "Be offered a resurrect 100 times", "rezzed", 100, "Spell_Holy_Resurrection" },
    { "g_falls", "Terminal Velocity", "Fall to your death 200 times", "falls", 200 },
    { "g_deaths", "Nine Hundred Lives", "Die 1,000 times", "deaths", 1000 },
    { "g_wipes", "Total Chaos", "Wipe on bosses 200 times", "wipes", 200 },
}
-- the ones nobody brags about: they get the poop
B.BAD = {}
for _, id in ipairs({ "bonk", "flyer", "nap", "nine", "paddle", "gravity", "playdead", "soggy",
                      "accident", "chewtoy", "mess", "rug", "stole", "spit", "rude", "chewed",
                      "whimper", "graveyard", "scorched", "splat", "g_falls", "g_deaths", "g_wipes" }) do B.BAD[id] = true end

-- the tags in play: the first lot, and the golden ones once they are unlocked
local function Live()
    if not B.TagData().crowned then return B.TAGS end
    local all = {}
    for _, t in ipairs(B.TAGS) do all[#all + 1] = t end
    for _, t in ipairs(B.GOLD_TAGS) do all[#all + 1] = t end
    return all
end
local GOLD_ID = {}
for _, t in ipairs(B.GOLD_TAGS) do GOLD_ID[t[1]] = true end

function B.GoldCount()
    local c, n = B.TagData(), 0
    for _, t in ipairs(B.GOLD_TAGS) do if c.got[t[1]] then n = n + 1 end end
    return n, #B.GOLD_TAGS
end
local function Picture(id) return B.BAD[id] and POOP or ART end
local EMOTES = { DANCE = "dances", BARK = "barks", BEG = "begs", LICK = "licks", HUG = "hugs", GROWL = "growls", SPIT = "spits", RUDE = "rudes", CRY = "cries", CHEER = "cheers",
    WAVE = "waves", SALUTE = "salutes", LAUGH = "laughs", CHICKEN = "chickens", ROAR = "roars" }
-- things counted once each time the game says they happened
local COUNT = { SCREENSHOT_SUCCEEDED = "shots", MAIL_SHOW = "mails", AUCTION_HOUSE_SHOW = "auctions", BANKFRAME_OPENED = "banks",
    TRADE_SHOW = "trades", CONFIRM_SUMMON = "summons", READY_CHECK = "checks", DUEL_REQUESTED = "duels" }

local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

function B.TagPopupOn() return B.DB().tagPopup ~= false end

function B.TagData()
    local db = B.DB()
    db.tags = db.tags or {}
    local key = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
    local c = db.tags[key]
    if not c then c = { stats = {}, got = {}, zones = {} }; db.tags[key] = c end
    return c
end

function B.TagCount()
    local c, n = B.TagData(), 0
    for _, t in ipairs(B.TAGS) do if c.got[t[1]] then n = n + 1 end end
    return n, #B.TAGS
end

--------------------------------------------------------------------------------
-- The popup: one at a time, the rest wait their turn
--------------------------------------------------------------------------------
local queue, pop = {}, nil
local STAY, FADE = 5, 1

local function Panel(f)
    if Mixin and BackdropTemplateMixin then     -- rounded corners
        Mixin(f, BackdropTemplateMixin)
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.95)
        f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        return
    end
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.95)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local e = f:CreateTexture(nil, "BORDER")
        e:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
        e:SetPoint(side[1]); e:SetPoint(side[2])
        if side[1]:sub(1, 3) == side[2]:sub(1, 3) then e:SetHeight(1.5) else e:SetWidth(1.5) end
    end
end

local function Next()
    local tag = table.remove(queue, 1)
    if not tag then return end
    if not pop then
        pop = CreateFrame("Frame", "BoxerUITagPop", UIParent)
        pop:SetSize(280, 60)
        pop:SetPoint("TOP", UIParent, "TOP", 0, -90)
        pop:SetFrameStrata("HIGH")
        Panel(pop)
        local icon = pop:CreateTexture(nil, "ARTWORK")
        icon:SetSize(44, 44); icon:SetPoint("LEFT", 8, 0)
        pop.icon = icon
        pop.title = pop:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        pop.title:SetPoint("TOPLEFT", 62, -12)
        pop.what = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pop.what:SetPoint("TOPLEFT", 62, -34)
        pop:SetScript("OnUpdate", function(self, dt)
            self.age = self.age + dt
            if self.age >= STAY + FADE then self:Hide(); Next(); return end
            self:SetAlpha(self.age < 0.4 and self.age / 0.4 or (self.age > STAY and (STAY + FADE - self.age) / FADE or 1))
        end)
    end
    pop.icon:SetTexture(Picture(tag[1]))
    pop.title:SetText((B.BAD[tag[1]] and "Bad dog: " or (tag[1]:sub(1, 2) == "g_" and "Golden tag: " or "Dog tag: ")) .. tag[2])
    pop.what:SetText(tag[3])
    pop.age = 0
    pop:SetAlpha(0)
    pop:Show()
    if PlaySoundFile then pcall(PlaySoundFile, WOOF, "Master") end
end

local function Check(stat)
    local c = B.TagData()
    local have = c.stats[stat] or 0
    local fresh = false
    for _, t in ipairs(Live()) do
        if t[4] == stat and have >= t[5] and not c.got[t[1]] then
            c.got[t[1]] = time and time() or 1
            c.last = t[1]
            fresh = true
            B.Print("dog tag earned: " .. t[2] .. " (" .. t[3]:lower() .. ")")
            if B.TagPopupOn() then
                queue[#queue + 1] = t
                if not (pop and pop:IsShown()) then Next() end
            end
        end
    end
    if fresh and B.TagCrown then B.TagCrown() end
end

function B.TagAdd(stat, n)
    local c = B.TagData()
    c.stats[stat] = (c.stats[stat] or 0) + (n or 1)
    Check(stat)
end

-- a number that is what it is now (level, gold): the highest seen counts
function B.TagHigh(stat, value)
    local c = B.TagData()
    if type(value) ~= "number" or Secret(value) then return end
    if value > (c.stats[stat] or 0) then c.stats[stat] = value end
    Check(stat)
end

-- the line on the level-up card: { label, value, picture }
function B.TagRow()
    local c = B.TagData()
    local have, all = B.TagCount()
    local value = have .. " of " .. all
    for _, t in ipairs(Live()) do if t[1] == c.last then value = value .. ", " .. t[2] end end
    if c.crowned then value = value .. " (Best Dog Ever)" end
    return { "Dog tags", value, ART }
end

--------------------------------------------------------------------------------
-- The list: categories down the left, a badge card for each tag on the right
--------------------------------------------------------------------------------
local win
local COLS, ROWS, CW, CH = 3, 5, 272, 82
local SIDE = 186
local GOLDC, BROWN = { 1, 0.82, 0.25 }, { 0.72, 0.47, 0.24 }
local I = "Interface\\Icons\\"

-- { key, name, picture, the tags in it }. The bad ones are whatever B.BAD says
B.TAG_KINDS = {
    { "all", "All tags", "INV_Misc_Note_01" },
    { "bad", "Bad dog", nil },
    { "goof", "Goofing off", "INV_Misc_Fish_02", "catch fisher seadog zoom roo pogo moon snooze sleeping comeback cheese model" },
    { "tricks", "Tricks", "Ability_Hunter_BeastCall", "dance pony speak eyes slobber cuddle grr cheer wave salute laugh chicken roar listener" },
    { "good", "Quests & levels", "INV_Crown_01", "good best fetch bestest legend leash grown pup teeth" },
    { "out", "Out and about", "INV_Misc_Map_01", "sniff smells territory marked ride window frequent home door" },
    { "loot", "Loot & money", "INV_Misc_Coin_02", "digger nose junk bone hoard milk topdog treats mailman auction bury" },
    { "pack", "With the pack", "INV_Misc_Head_Dragon_01", "alpha guard bigbad leader pack wolves animal swap called ready scrap" },
    { "gold", "Golden Collar", "INV_Jewelry_Talisman_07" },      -- not shown until it is earned
}
local FACES = {
    catch = "INV_Misc_Fish_02", fisher = "INV_Misc_Fish_05", seadog = "INV_Misc_Fish_14", zoom = "Ability_Rogue_Sprint",
    roo = "INV_Boots_05", pogo = "INV_Boots_08", snooze = "Spell_Nature_Sleep", sleeping = "INV_Misc_PocketWatch_01",
    comeback = "Spell_Holy_Resurrection", dance = "INV_Misc_Drum_01", pony = "Ability_Mount_RidingHorse",
    speak = "Ability_Warrior_BattleShout", eyes = "Ability_EyeOfTheOwl", slobber = "INV_Drink_05", cuddle = "Spell_Holy_PrayerOfHealing",
    grr = "Ability_Druid_Maul", good = "INV_Misc_Book_09", best = "INV_Misc_Note_01", fetch = "INV_Misc_Note_02",
    bestest = "INV_Jewelry_Talisman_07", leash = "INV_Belt_03", grown = "INV_Crown_01", pup = "Ability_Hunter_Pet_Wolf",
    teeth = "INV_Misc_Bone_02", sniff = "Ability_Tracking", smells = "INV_Misc_Flower_02", marked = "INV_Misc_Map_01",
    ride = "Ability_Mount_Wyvern_01", window = "Ability_Mount_WhiteTiger", home = "INV_Misc_Rune_01", door = "INV_Misc_Key_03",
    digger = "INV_Misc_Shovel_01", nose = "INV_Misc_Bag_08", junk = "INV_Misc_Bag_10", bone = "INV_Misc_Bone_01",
    hoard = "INV_Misc_Coin_02", milk = "INV_Misc_Coin_05", topdog = "INV_Misc_Gem_Diamond_01", treats = "INV_Misc_Food_14",
    alpha = "Ability_Druid_DemoralizingRoar", guard = "Ability_Warrior_DefensiveStance", bigbad = "Ability_Hunter_BeastTaming",
    pack = "INV_Misc_Head_Dragon_01", animal = "Ability_Hunter_BeastCall", cheer = "Spell_Holy_PrayerOfFortitude",
    wave = "Spell_Holy_LayOnHands", salute = "Ability_Warrior_RallyingCry", laugh = "Spell_Shadow_UnholyFrenzy",
    chicken = "Spell_Magic_PolymorphChicken", roar = "Ability_Druid_ChallangingRoar", cheese = "INV_Misc_Spyglass_02",
    model = "INV_Misc_Spyglass_03", moon = "Spell_Nature_StarFall", mailman = "INV_Letter_15", auction = "INV_Misc_Coin_01",
    bury = "INV_Box_01", swap = "INV_Misc_Toy_07", called = "Spell_Shadow_Twilight", ready = "INV_Misc_Ear_Human_01",
    scrap = "Ability_DualWield", leader = "Ability_Hunter_AspectOfTheMonkey", wolves = "Ability_Mount_BlackDireWolf",
    frequent = "Ability_Mount_Gryphon_01", territory = "INV_Misc_Map_01", legend = "INV_Misc_Book_07",
}

function B.TagKind(id)
    if B.BAD[id] then return "bad" end
    for _, k in ipairs(B.TAG_KINDS) do
        if k[4] and (" " .. k[4] .. " "):find(" " .. id .. " ", 1, true) then return k[1] end
    end
end

-- the tags a category and a filter ("all", "got", "not") leave, and how many of the category are earned
function B.TagList(kind, show)
    local c = B.TagData()
    local out, have, all = {}, 0, 0
    for _, t in ipairs(kind == "gold" and B.GOLD_TAGS or B.TAGS) do
        if kind == "all" or kind == "gold" or B.TagKind(t[1]) == kind then
            local got = c.got[t[1]] ~= nil
            all = all + 1
            if got then have = have + 1 end
            if show == "all" or (show == "got") == got then out[#out + 1] = t end
        end
    end
    return out, have, all
end

local function Round(f, t)
    if not (f.CreateMaskTexture and t.AddMaskTexture) then return end
    local m = f:CreateMaskTexture()
    if not m then return end
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
end

local function Box(parent, w, h, kind)
    local f = CreateFrame(kind or "Frame", nil, parent, "BackdropTemplate")
    f:SetSize(w, h)
    Panel(f)
    return f
end

local function Words(f, font, x, y, width, lines)
    local fs = f:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y); fs:SetJustifyH("LEFT")
    if width then fs:SetWidth(width) end
    if fs.SetWordWrap then fs:SetWordWrap((lines or 1) > 1) end
    if fs.SetMaxLines then fs:SetMaxLines(lines or 1) end
    return fs
end

local function Edge(f, col, a) f:SetBackdropBorderColor(col[1], col[2], col[3], a) end

local Fill
function B.TagFace(id) return FACES[id] and (I .. FACES[id]) end
for _, t in ipairs(B.GOLD_TAGS) do FACES[t[1]] = t[6] end

local function Tip(card)
    local t = card.tag
    if not (t and GameTooltip) then return end
    local c = B.TagData()
    GameTooltip:SetOwner(card, "ANCHOR_RIGHT")
    GameTooltip:SetText(t[2], GOLDC[1], GOLDC[2], GOLDC[3])
    GameTooltip:AddLine(t[3], 0.9, 0.93, 1, true)
    local got = c.got[t[1]]
    if got then
        local when = date and got > 1 and date("%d %b", got)
        GameTooltip:AddLine(when and ("Earned " .. when) or "Earned", 0.4, 1, 0.5)
    elseif t[4] ~= "level" then
        GameTooltip:AddLine(math.floor(math.min(c.stats[t[4]] or 0, t[5])) .. " of " .. t[5] .. " so far", 0.7, 0.75, 0.85)
    else
        GameTooltip:AddLine("You are level " .. math.floor(c.stats.level or 1), 0.7, 0.75, 0.85)
    end
    GameTooltip:Show()
end

local function Card(i)
    local card = Box(win, CW, CH)
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    card:SetPoint("TOPLEFT", SIDE + 22 + col * (CW + 8), -104 - row * (CH + 8))
    card.ring = card:CreateTexture(nil, "ARTWORK", nil, 1); card.ring:SetSize(58, 58); card.ring:SetPoint("LEFT", 9, 0); Round(card, card.ring)
    card.face = card:CreateTexture(nil, "ARTWORK", nil, 2); card.face:SetSize(52, 52); card.face:SetPoint("CENTER", card.ring, "CENTER", 0, 0); Round(card, card.face)
    card.tick = card:CreateTexture(nil, "OVERLAY"); card.tick:SetSize(20, 20); card.tick:SetPoint("BOTTOMRIGHT", card.ring, "BOTTOMRIGHT", 4, -2)
    card.tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    card.name = Words(card, "GameFontNormalLarge", 76, -10, CW - 84)
    card.what = Words(card, "GameFontHighlightSmall", 76, -31, CW - 84, 2)
    card.back = card:CreateTexture(nil, "ARTWORK", nil, 1); card.back:SetSize(CW - 88, 12); card.back:SetPoint("BOTTOMLEFT", 76, 9)
    card.back:SetColorTexture(0, 0, 0, 0.55)
    card.bar = card:CreateTexture(nil, "ARTWORK", nil, 2); card.bar:SetSize(1, 10); card.bar:SetPoint("LEFT", card.back, "LEFT", 1, 0)
    card.count = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); card.count:SetPoint("CENTER", card.back, "CENTER", 0, 0)
    card:EnableMouse(true)
    card:SetScript("OnEnter", function(self) Edge(self, GOLDC, 1); Tip(self) end)
    card:SetScript("OnLeave", function(self) Edge(self, self.edge or BoxerUIAccent, self.glow or 0.35); if GameTooltip then GameTooltip:Hide() end end)
    return card
end

local function Scroll(by)
    win.at = math.max(0, math.min(win.most or 0, (win.at or 0) + by))
    Fill()
end

local function Build()
    win = CreateFrame("Frame", "BoxerUITags", UIParent, "BackdropTemplate")
    local wide = SIDE + 22 + COLS * (CW + 8) + 18
    win:SetSize(wide, 104 + ROWS * (CH + 8) + 8)
    win:SetPoint("CENTER")
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    if win.SetClampedToScreen then win:SetClampedToScreen(true) end
    win:EnableMouse(true); win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:SetScript("OnHide", function() B.peekGold = nil end)
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, d) Scroll(d > 0 and -1 or 1) end)
    Panel(win)
    win.kind, win.show, win.at = "all", "all", 0

    -- the header: the tag itself, the score and a long bar
    local ring = win:CreateTexture(nil, "ARTWORK", nil, 1); ring:SetSize(72, 72); ring:SetPoint("TOPLEFT", 40, -16)
    ring:SetColorTexture(GOLDC[1], GOLDC[2], GOLDC[3], 1); Round(win, ring)
    local disc = win:CreateTexture(nil, "ARTWORK", nil, 2); disc:SetSize(66, 66); disc:SetPoint("CENTER", ring, "CENTER", 0, 0)
    disc:SetColorTexture(0.05, 0.07, 0.11, 1); Round(win, disc)
    local big = win:CreateTexture(nil, "ARTWORK", nil, 3); big:SetSize(56, 56); big:SetPoint("CENTER", ring, "CENTER", 0, 0); big:SetTexture(ART)
    win.title = Words(win, "GameFontNormalHuge", 128, -20)
    win.title:SetText("Dog tags")
    win.score = Words(win, "GameFontHighlight", 128, -46, 520)
    win.long = wide - 128 - 24
    win.back = win:CreateTexture(nil, "ARTWORK", nil, 1); win.back:SetSize(win.long, 20); win.back:SetPoint("TOPLEFT", 128, -68)
    win.back:SetColorTexture(0, 0, 0, 0.6)
    win.bar = win:CreateTexture(nil, "ARTWORK", nil, 2); win.bar:SetSize(1, 18); win.bar:SetPoint("LEFT", win.back, "LEFT", 1, 0)
    win.bar:SetColorTexture(GOLDC[1], GOLDC[2], GOLDC[3], 0.95)
    for q = 1, 3 do       -- quarter marks
        local mark = win:CreateTexture(nil, "ARTWORK", nil, 3); mark:SetSize(2, 20)
        mark:SetPoint("LEFT", win.back, "LEFT", win.long * q / 4, 0); mark:SetColorTexture(1, 1, 1, 0.25)
    end
    win.percent = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); win.percent:SetPoint("CENTER", win.back, "CENTER", 0, 0)

    win.filters = {}
    for i, one in ipairs({ { "all", "All" }, { "got", "Earned" }, { "not", "To get" } }) do
        local b = Box(win, 86, 26, "Button")
        b:SetPoint("TOPRIGHT", -44 - (3 - i) * 92, -18)
        b.word = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); b.word:SetPoint("CENTER"); b.word:SetText(one[2])
        b:SetScript("OnClick", function() win.show, win.at = one[1], 0; Fill() end)
        b.key = one[1]
        win.filters[i] = b
    end
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    -- only the best dog gets this one
    win.again = Box(win, 140, 26, "Button")
    win.again:SetPoint("TOPRIGHT", -330, -18)
    Edge(win.again, GOLDC, 1)
    local again = win.again:CreateFontString(nil, "OVERLAY", "GameFontNormal"); again:SetPoint("CENTER"); again:SetText("Party again!")
    win.again:SetScript("OnClick", function() win:Hide(); B.TagParty() end)
    win.again:Hide()

    win.kinds = {}
    for i, k in ipairs(B.TAG_KINDS) do
        local b = Box(win, SIDE, 42, "Button")
        b:SetPoint("TOPLEFT", 12, -104 - (i - 1) * 50)
        b.pic = b:CreateTexture(nil, "ARTWORK"); b.pic:SetSize(30, 30); b.pic:SetPoint("LEFT", 8, 0)
        b.pic:SetTexture(k[3] and (I .. k[3]) or POOP)
        if k[3] then Round(b, b.pic) end
        b.word = Words(b, "GameFontNormal", 46, -7, SIDE - 52); b.word:SetText(k[2])
        b.count = Words(b, "GameFontHighlightSmall", 46, -24, SIDE - 52)
        b:SetScript("OnClick", function() win.kind, win.at = k[1], 0; Fill() end)
        b.key = k[1]
        win.kinds[i] = b
    end

    win.cards = {}
    for i = 1, COLS * ROWS do win.cards[i] = Card(i) end
    -- where you are down a long list
    win.track = win:CreateTexture(nil, "ARTWORK"); win.track:SetSize(5, ROWS * (CH + 8) - 8); win.track:SetPoint("TOPRIGHT", -8, -104)
    win.track:SetColorTexture(1, 1, 1, 0.07)
    win.thumb = win:CreateTexture(nil, "OVERLAY"); win.thumb:SetSize(5, 40)
    win.thumb:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.85)
    win.none = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    win.none:SetPoint("CENTER", SIDE / 2, -30)

    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUITags") end
    win:Hide()
end

Fill = function()
    local c = B.TagData()
    local have, all = B.TagCount()
    local _, bad = B.TagList("bad", "all")
    local crowned = (c.crowned or B.peekGold) and true or false
    win.title:SetText(c.crowned and "Best Dog Ever" or (crowned and "Golden Collar: sneak peek" or "Dog tags"))
    win:SetBackdropBorderColor(crowned and GOLDC[1] or BoxerUIAccent[1], crowned and GOLDC[2] or BoxerUIAccent[2], crowned and GOLDC[3] or BoxerUIAccent[3], 1)
    win.again:SetShown(crowned)
    if c.legend then win.title:SetText("Legend of the Park") end
    win.score:SetText("|cffffd35a" .. have .. " of " .. all .. "|r earned,  " .. (all - have) .. " to go for them all    " .. bad .. " for being a bad dog")
    win.bar:SetWidth(math.max(1, (win.long - 2) * have / math.max(1, all))); win.bar:SetShown(have > 0)
    win.percent:SetText(have == all and "Every last one. Best dog there is!" or (math.floor(100 * have / math.max(1, all)) .. "%"))

    if crowned then       -- the long bar now counts the golden ones
        local g, ga = B.GoldCount()
        win.score:SetText((c.crowned and ("All " .. all .. " earned.") or ("Unlocks at " .. all .. " of " .. all .. ". You have " .. have .. ".")) .. "  |cffffd35aGolden Collar: " .. g .. " of " .. ga .. "|r,  " .. (ga - g) .. " to go")
        win.bar:SetWidth(math.max(1, (win.long - 2) * g / ga)); win.bar:SetShown(g > 0)
        win.percent:SetText(g == ga and "Legend of the park!" or (math.floor(100 * g / ga) .. "%"))
    end

    for _, b in ipairs(win.kinds) do
        b:SetShown(b.key ~= "gold" or crowned)
        local _, h, a = B.TagList(b.key, "all")
        b.count:SetText(h .. " of " .. a)
        local on = b.key == win.kind
        Edge(b, on and GOLDC or BoxerUIAccent, on and 1 or 0.25)
    end
    for _, b in ipairs(win.filters) do
        local on = b.key == win.show
        Edge(b, on and GOLDC or BoxerUIAccent, on and 1 or 0.3)
    end

    local list = B.TagList(win.kind, win.show)
    local rows = math.ceil(#list / COLS)
    win.most = math.max(0, rows - ROWS)
    win.at = math.max(0, math.min(win.at or 0, win.most))
    for i, card in ipairs(win.cards) do
        local t = list[win.at * COLS + i]
        card.tag = t
        if t then
            local got = c.got[t[1]] ~= nil
            local bad = B.BAD[t[1]] and true or false
            local at = math.min(c.stats[t[4]] or 0, t[5])
            local col = bad and BROWN or (got and GOLDC or BoxerUIAccent)
            card.edge, card.glow = col, got and 0.9 or 0.3
            Edge(card, col, card.glow)
            if got then card:SetBackdropColor(col[1] * 0.2, col[2] * 0.2, col[3] * 0.2, 0.96)
            else card:SetBackdropColor(0.05, 0.07, 0.11, 0.96) end
            if got then card.ring:SetColorTexture(col[1], col[2], col[3], 1) else card.ring:SetColorTexture(0.25, 0.28, 0.35, 1) end
            card.face:SetTexture(bad and POOP or (FACES[t[1]] and (I .. FACES[t[1]])) or ART)
            card.face:SetDesaturated(not got); card.face:SetAlpha(got and 1 or 0.5)
            card.tick:SetShown(got)
            card.name:SetText(t[2])
            if got then card.name:SetTextColor(GOLDC[1], GOLDC[2], GOLDC[3]) else card.name:SetTextColor(0.75, 0.8, 0.88) end
            card.what:SetText(t[3])
            local part = got and 1 or at / t[5]
            card.bar:SetColorTexture(col[1], col[2], col[3], got and 0.9 or 0.75)
            card.bar:SetWidth(math.max(1, (CW - 90) * part)); card.bar:SetShown(part > 0)
            if got then card.count:SetText("EARNED")
            elseif t[4] == "level" then card.count:SetText("level " .. math.floor(c.stats.level or 1) .. " / " .. t[5])
            else card.count:SetText(math.floor(at) .. " / " .. t[5]) end
            card:Show()
        else
            card:Hide()
        end
    end

    win.none:SetText(#list == 0 and (win.show == "got" and "Nothing earned here yet. Go on, fetch!" or "All earned. Good dog!") or "")
    local tall = ROWS * (CH + 8) - 8
    win.track:SetShown(win.most > 0); win.thumb:SetShown(win.most > 0)
    if win.most > 0 then
        local h = math.max(30, tall * ROWS / rows)
        win.thumb:SetHeight(h); win.thumb:ClearAllPoints()
        win.thumb:SetPoint("TOPRIGHT", -8, -104 - (tall - h) * win.at / win.most)
    end
end

-- anything already at its goal when a tag is new to the list is handed over quietly, without a pile of popups
function B.TagsCatchUp()
    local c = B.TagData()
    local names = {}
    for _, t in ipairs(Live()) do
        if not c.got[t[1]] and (c.stats[t[4]] or 0) >= t[5] then
            c.got[t[1]] = time and time() or 1
            names[#names + 1] = t[2]
        end
    end
    if #names > 0 then B.Print("dog tags you had already earned: " .. table.concat(names, ", ")) end
    B.TagCrown()
end

function B.ShowTags()
    if not win then Build() end
    if win:IsShown() then win:Hide(); return end
    B.TagsCatchUp()
    Fill()
    win:Show()
end

--------------------------------------------------------------------------------
-- Every tag earned: BEST DOG EVER. An Easter egg, so it is not in the help or the release notes
--------------------------------------------------------------------------------
local party
local Ultimate, Legendary
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local RAIN = { "paw", "biscuit", "dogtag", "biscuit", "paw" }
local DROPS, RAYS, PI = 110, 12, math.pi
-- one of the sixteen pictures on the boxer's sheet: 0-7 running, 8-15 his face
local function Frame16(tex, f)
    local col, row = f % 4, math.floor(f / 4)
    tex:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
end

local function Busy() return InCombatLockdown and InCombatLockdown() and true or false end

function B.BestDog()
    local have, all = B.TagCount()
    return all > 0 and have == all
end

-- out quickly, a touch too far, then settle
local function Bounce(x)
    if x >= 1 then return 1 end
    if x <= 0 then return 0 end
    local k = x - 1
    return 1 + 2.7 * k * k * k + 1.7 * k * k
end

local function Drop(d, wide, tall, anywhere)
    d.x = math.random() * wide
    d.y = anywhere and math.random() * tall or -40 - math.random() * 200
    d.speed = 120 + math.random() * 260
    d.turn = (math.random() - 0.5) * 4
    d.sway = math.random() * 6
    local size = 18 + math.random() * 34
    d.tex:SetSize(size, size)
end

local function Animate(self, dt)
    self.age = self.age + dt
    local t, W, H = self.age, self.wide, self.tall
    self.dim:SetAlpha(math.min(0.86, t * 1.4))
    for i, ray in ipairs(self.rays) do
        ray:SetRotation((i - 1) * PI / RAYS + t * 0.18)
        ray:SetAlpha(math.min(1, t) * (0.09 + 0.05 * math.sin(t * 2 + i)))
    end
    -- the medal drops in, then breathes
    local s = Bounce((t - 0.4) / 0.7) * (1 + 0.025 * math.sin(t * 3))
    self.ring:SetSize(math.max(1, 252 * s), math.max(1, 252 * s))
    self.disc:SetSize(math.max(1, 236 * s), math.max(1, 236 * s))
    self.hero:SetSize(math.max(1, 232 * s), math.max(1, 232 * s))
    Frame16(self.hero, 8 + math.floor(t * 7) % 8)
    -- every badge you earned, going round him in two rings
    local out = math.min(1, math.max(0, (t - 1) / 1.6))
    local shown = self.legend and #self.badges or #B.TAGS
    for i, b in ipairs(self.badges) do
        local ring = self.legend and (i % 3) or (i % 2)
        local a = i / shown * 2 * PI + t * ((ring == 0 and 0.35) or (ring == 1 and -0.25) or 0.15)
        local far = ((ring == 0 and 205) or (ring == 1 and 285) or 350) * out
        b:SetShown(i <= shown)
        b:ClearAllPoints()
        b:SetPoint("CENTER", self, "CENTER", math.cos(a) * far * 1.5, 40 + math.sin(a) * far * 0.85)
        b:SetAlpha(out)
    end
    for _, d in ipairs(self.drops) do
        d.y = d.y + d.speed * dt
        if d.y > H + 40 then Drop(d, W, H) end
        d.tex:ClearAllPoints()
        d.tex:SetPoint("CENTER", self, "TOPLEFT", d.x + math.sin(t * 1.5 + d.sway) * 22, -d.y)
        d.tex:SetRotation(t * d.turn)
    end
    self.title:SetAlpha(math.min(1, math.max(0, (t - 1.2) * 2)))
    self.title:SetTextColor(1, 0.78 + 0.18 * math.sin(t * 4), 0.2)
    if self.legend then Legendary(self, t, dt) end
    self.sub:SetAlpha(math.min(1, math.max(0, (t - 2.0) * 2)))
    self.gift:SetAlpha(math.min(1, math.max(0, (t - 3.0) * 2)))
    self.hint:SetAlpha(t > 6 and 0.7 or 0)
    -- the pup trots across the bottom, again and again
    local run = ((t - 2) % 6) / 6
    self.pup:ClearAllPoints()
    self.pup:SetPoint("BOTTOM", self, "BOTTOMLEFT", -130 + run * (W + 260), 0)
    Frame16(self.pup, math.floor(t * 14) % 8)
    self.pup:SetAlpha(t > 2 and 1 or 0)
    -- five woofs, the last three in a hurry
    local when = self.woofs[self.next]
    if when and t >= when then
        self.next = self.next + 1
        if PlaySoundFile then pcall(PlaySoundFile, WOOF, "Master") end
    end
end

local function Text(f, size, y)
    local fs = f.front:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    if STANDARD_TEXT_FONT and fs.SetFont then fs:SetFont(STANDARD_TEXT_FONT, size, "THICKOUTLINE") end
    fs:SetPoint("CENTER", f, "CENTER", 0, y)
    return fs
end

local function BuildParty()
    party = CreateFrame("Frame", "BoxerUIBestDog", UIParent)
    party:SetAllPoints(UIParent)
    party:SetFrameStrata("FULLSCREEN_DIALOG")
    party:SetFrameLevel(200)
    party:EnableMouse(true)
    party:SetScript("OnMouseUp", function(self) if (self.age or 0) > 3 then self:Hide() end end)
    party.dim = party:CreateTexture(nil, "BACKGROUND"); party.dim:SetAllPoints(); party.dim:SetColorTexture(0.02, 0.015, 0.05, 1)
    party.rays = {}
    for i = 1, RAYS do
        local ray = party:CreateTexture(nil, "BORDER")
        ray:SetSize(34, 1500); ray:SetPoint("CENTER", 0, 40); ray:SetColorTexture(1, 0.78, 0.25, 1); ray:SetBlendMode("ADD")
        party.rays[i] = ray
    end
    party.drops = {}
    for i = 1, DROPS do
        local tex = party:CreateTexture(nil, "ARTWORK", nil, 1)
        tex:SetTexture(MEDIA .. RAIN[(i - 1) % #RAIN + 1])
        if i % 3 == 0 then tex:SetVertexColor(1, 0.82, 0.3) end
        party.drops[i] = { tex = tex }
    end
    party.badges = {}
    local every = {}
    for _, t in ipairs(B.TAGS) do every[#every + 1] = t end
    for _, t in ipairs(B.GOLD_TAGS) do every[#every + 1] = t end
    for i, t in ipairs(every) do
        local b = party:CreateTexture(nil, "ARTWORK", nil, 3)
        b:SetSize(38, 38)
        b:SetTexture(B.BAD[t[1]] and POOP or (B.TagFace and B.TagFace(t[1])) or ART)
        Round(party, b)
        party.badges[i] = b
    end
    -- the medal and the words sit above the parade
    local front = CreateFrame("Frame", nil, party)
    front:SetAllPoints()
    front:SetFrameLevel(210)
    party.front = front
    party.ring = front:CreateTexture(nil, "ARTWORK", nil, 1); party.ring:SetPoint("CENTER", party, "CENTER", 0, 40)
    party.ring:SetColorTexture(1, 0.8, 0.22, 1); Round(front, party.ring)
    party.disc = front:CreateTexture(nil, "ARTWORK", nil, 2); party.disc:SetPoint("CENTER", party, "CENTER", 0, 40)
    party.disc:SetColorTexture(0.10, 0.24, 0.30, 1); Round(front, party.disc)
    party.hero = front:CreateTexture(nil, "ARTWORK", nil, 3); party.hero:SetPoint("CENTER", party, "CENTER", 0, 40)
    party.hero:SetTexture(MEDIA .. "boxer_anim"); Round(front, party.hero)
    party.title = Text(party, 68, 250)
    party.title:SetText("BEST DOG EVER")
    party.sub = Text(party, 26, -150)
    party.gift = Text(party, 20, -190)
    party.gift:SetTextColor(1, 0.86, 0.4)
    party.gift:SetText("The Golden Collar is yours.")
    party.hint = Text(party, 14, -232)
    party.hint:SetTextColor(0.75, 0.8, 0.9)
    party.hint:SetText("click, or press Escape")
    party.pup = front:CreateTexture(nil, "OVERLAY"); party.pup:SetSize(210, 210); party.pup:SetTexture(MEDIA .. "boxer_anim")
    party:SetScript("OnUpdate", Animate)
    if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIBestDog") end
    party:Hide()
end

---------------------------------------------------------------- the ultimate one: every golden tag as well
local PACK, BURSTS, SPARKS = 10, 6, 18
local HUES = { { 1, 0.3, 0.35 }, { 1, 0.8, 0.2 }, { 0.3, 1, 0.5 }, { 0.3, 0.8, 1 }, { 0.8, 0.45, 1 }, { 1, 0.55, 0.15 } }

-- the extra pieces are made the first time, and hidden again for the ordinary party
function Ultimate(f, on)
    f.legend = on
    if on and not rawget(f, "pack") then
        f.pack, f.bursts = {}, {}
        for i = 1, PACK do
            local tex = f.front:CreateTexture(nil, "ARTWORK", nil, 5)
            tex:SetTexture(MEDIA .. "boxer_anim")
            local size = 110 + (i * 37) % 90
            tex:SetSize(size, size)
            f.pack[i] = { tex = tex, size = size, back = i % 2 == 0, high = i % 4 >= 2, speed = 0.11 + (i % 5) * 0.035, at = i / PACK }
        end
        for i = 1, BURSTS do
            local sparks = {}
            for n = 1, SPARKS do
                local s = f:CreateTexture(nil, "ARTWORK", nil, 2)
                s:SetTexture(MEDIA .. "paw"); s:SetSize(22, 22); s:SetBlendMode("ADD")
                sparks[n] = s
            end
            f.bursts[i] = { sparks = sparks, start = (i - 1) * 0.55 }
        end
        f.crown = f.front:CreateTexture(nil, "OVERLAY", nil, 3); f.crown:SetTexture(MEDIA .. "crown")
        f.flash = f.front:CreateTexture(nil, "OVERLAY", nil, 7); f.flash:SetAllPoints(f); f.flash:SetColorTexture(1, 0.93, 0.7, 1)
    end
    if not rawget(f, "pack") then return end
    for _, p in ipairs(f.pack) do p.tex:SetShown(on) end
    for _, b in ipairs(f.bursts) do for _, s in ipairs(b.sparks) do s:SetShown(on) end end
    f.crown:SetShown(on); f.flash:SetShown(on)
end

function Legendary(f, t)
    local W, H = f.wide, f.tall
    f.flash:SetAlpha(math.max(0, 1 - t * 1.6))
    -- the words run through every colour
    f.title:SetTextColor(0.65 + 0.35 * math.sin(t * 3), 0.65 + 0.35 * math.sin(t * 3 + 2.1), 0.65 + 0.35 * math.sin(t * 3 + 4.2))
    -- the crown drops on his head and tips as he does
    local tilt = math.sin(math.floor(t * 7) % 8 / 8 * 2 * PI) * 8 * PI / 180
    local drop = math.max(0, 1 - Bounce((t - 1.4) / 0.8))
    local s = Bounce((t - 0.4) / 0.7)
    f.crown:SetSize(math.max(1, 108 * s), math.max(1, 108 * s))
    f.crown:ClearAllPoints()
    f.crown:SetPoint("CENTER", f, "CENTER", math.sin(tilt) * 112, 40 + 112 * s + drop * 500)
    f.crown:SetRotation(-tilt)
    f.crown:SetAlpha(t > 1.4 and 1 or 0)
    -- the whole pack, stampeding both ways, top and bottom
    for i, p in ipairs(f.pack) do
        local run = (p.at + t * p.speed) % 1
        local x = -160 + run * (W + 320)
        if p.back then x = W - x end
        p.tex:ClearAllPoints()
        p.tex:SetPoint("BOTTOM", f, "BOTTOMLEFT", x, p.high and (H - p.size - 20) or 0)
        local n = (math.floor(t * 14) + i * 3) % 8
        local col, row = n % 4, math.floor(n / 4)
        if p.back then p.tex:SetTexCoord((col + 1) / 4, col / 4, row / 4, (row + 1) / 4)
        else p.tex:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4) end
        p.tex:SetAlpha(t > 1 and 1 or 0)
    end
    -- paw fireworks
    for i, b in ipairs(f.bursts) do
        local age = t - b.start
        if age >= 0 then
            if not b.x or age > 1.6 then
                b.start, age = t, 0
                b.x, b.y = (math.random() - 0.5) * W * 0.9, (math.random() - 0.3) * H * 0.6
                b.hue = HUES[math.random(#HUES)]
            end
            local far = 190 * (1 - (1 - age / 1.6) ^ 3)
            for n, spark in ipairs(b.sparks) do
                local a = n / SPARKS * 2 * PI + i
                spark:ClearAllPoints()
                spark:SetPoint("CENTER", f, "CENTER", b.x + math.cos(a) * far, b.y + math.sin(a) * far - age * age * 45)
                spark:SetVertexColor(b.hue[1], b.hue[2], b.hue[3], math.max(0, 1 - age / 1.6))
                spark:SetRotation(a - PI / 2)
            end
        else
            for _, spark in ipairs(b.sparks) do spark:SetAlpha(0) end
        end
    end
end

-- the prize that stays: a little boxer who lives on your screen. Drag him anywhere; click for a woof
local pet
local function PetFrame(n)
    local col, row = n % 4, math.floor(n / 4)
    pet.tex:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
end

function B.Pup()
    local db = B.DB()
    if not (B.TagData().legend or B.peekLegend) then return nil end
    if not pet then
        pet = CreateFrame("Button", "BoxerUIPup", UIParent)
        pet:SetSize(96, 96)
        local at = db.pupPos
        if at then pet:SetPoint(at[1], UIParent, at[1], at[2], at[3]) else pet:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 430, 160) end
        pet:SetClampedToScreen(true); pet:SetMovable(true); pet:EnableMouse(true)
        pet:RegisterForDrag("LeftButton")
        pet:SetScript("OnDragStart", pet.StartMoving)
        pet:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local point, _, _, x, y = self:GetPoint()
            if type(x) == "number" then B.DB().pupPos = { point, x, y } end
        end)
        pet.tex = pet:CreateTexture(nil, "ARTWORK"); pet.tex:SetAllPoints(); pet.tex:SetTexture(MEDIA .. "boxer_anim")
        pet.age, pet.zoom = 0, 0
        pet:SetScript("OnClick", function(self)
            self.zoom = 2      -- zoomies on the spot
            if PlaySoundFile then pcall(PlaySoundFile, WOOF, "Master") end
        end)
        pet:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("The Park Pup", 1, 0.82, 0.25)
            GameTooltip:AddLine("Drag to move. Click for a woof. /boxer tags pup puts him away.", 0.85, 0.9, 1, true)
            GameTooltip:Show()
        end)
        pet:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        pet:SetScript("OnUpdate", function(self, dt)
            self.age = self.age + dt
            self.zoom = math.max(0, self.zoom - dt)
            -- mostly sits and pants; every so often, and when clicked, has a run about
            if self.zoom > 0 or self.age % 45 > 42 then PetFrame(math.floor(self.age * 14) % 8)
            else PetFrame(8 + math.floor(self.age * 5) % 8) end
        end)
    end
    if db.pupOff then pet:Hide() else pet:Show() end
    PetFrame(8)
    return pet
end

function B.TagParty(kind)
    if Busy() then B.partyWaiting = kind or true; return end      -- never over a fight
    kind = kind or (type(B.partyWaiting) == "string" and B.partyWaiting) or (B.TagData().legend and "legend") or "best"
    B.partyWaiting = nil
    if not party then BuildParty() end
    local w, h = UIParent.GetWidth and UIParent:GetWidth(), UIParent.GetHeight and UIParent:GetHeight()
    party.wide, party.tall = type(w) == "number" and w or 1366, type(h) == "number" and h or 768
    party.age, party.next, party.woofs = 0, 1, { 0.6, 1.8, 4.0, 4.35, 4.7 }
    for _, d in ipairs(party.drops) do Drop(d, party.wide, party.tall) end
    local _, all = B.TagCount()
    local legend = kind == "legend"
    Ultimate(party, legend)
    party.title:SetText(legend and "LEGEND OF THE PARK" or "BEST DOG EVER")
    party.sub:SetText(legend and "Every golden tag too. Nobody is a gooder boy." or ("All " .. all .. " dog tags. You absolute good boy."))
    party.gift:SetText(legend and "There is nothing left to sniff." or ("The Golden Collar is yours, with " .. #B.GOLD_TAGS .. " harder tags."))
    Animate(party, 0)
    party:Show()
end

function B.TagPartyHide() if party then party:Hide() end end

-- the first time the last one lands
function B.TagCrown()
    local c = B.TagData()
    if not c.crowned then
        if not B.BestDog() then return end
        c.crowned = time and time() or 1
        B.Print("every dog tag earned. BEST DOG EVER! Something golden just appeared in your tags.")
        B.TagParty()
        B.TagsCatchUp()
    elseif not c.legend then
        local g, ga = B.GoldCount()
        if g < ga then return end
        c.legend = time and time() or 1
        B.Print("every golden tag earned. LEGEND OF THE PARK!")
        B.TagParty("legend")
        B.Pup()
    end
end

function B.TagCommand(arg)
    if arg == "golden" then        -- another secret word: a look at the golden set
        B.peekGold = true
        if not (win and win:IsShown()) then B.ShowTags() end
        win.kind, win.at = "gold", 0
        Fill()
    elseif arg == "bestdog" then       -- a secret word, to see the party without earning it
        B.TagParty("best")
    elseif arg == "legend" then        -- and the ultimate one
        B.peekLegend = true
        B.TagParty("legend")
        B.Pup()
    elseif arg == "pup" then
        B.DB().pupOff = not B.DB().pupOff
        B.Pup()
    elseif arg == "on" or arg == "off" then
        B.DB().tagPopup = arg == "on"
        B.Print("dog tag popups " .. arg)
    else
        B.ShowTags()
    end
end

function B.SetTagPopup(on) B.DB().tagPopup = on and true or false end

--------------------------------------------------------------------------------
-- Counting
--------------------------------------------------------------------------------
local fallFrom, lastFall, fallFor = nil, 0, 0
local breathEnds, onTaxi, wasAway

function B.TagWatchFall(now)
    if IsFalling and IsFalling() then
        fallFrom = fallFrom or now
        lastFall, fallFor = now, now - fallFrom
    else
        fallFrom = nil
    end
end

local function Died()
    local now = GetTime()
    B.TagAdd("deaths")
    local kind = IsInInstance and select(2, IsInInstance())
    if kind == "party" or kind == "raid" then B.TagAdd("indoors") end
    -- a fall long enough to kill, that ended just now
    if now - lastFall < 1 and fallFor > 1.2 then B.TagAdd("falls")
    elseif breathEnds and now >= breathEnds then B.TagAdd("drowned") end
    breathEnds, fallFor = nil, 0
end

local function Now()
    B.TagHigh("level", UnitLevel and UnitLevel("player"))
    local money = GetMoney and GetMoney()
    if type(money) == "number" and not Secret(money) then B.TagHigh("gold", math.floor(money / 10000)) end
end

local function Zone()
    local z = GetRealZoneText and GetRealZoneText()
    if type(z) ~= "string" or Secret(z) or z == "" then return end
    local c = B.TagData()
    if not c.zones[z] then c.zones[z] = true; B.TagAdd("zones") end
end

-- counted when a piece goes to nothing, not for every moment it stays that way
local wasBroken
function B.TagBroken()
    if not GetInventoryItemDurability then return end
    local n = 0
    for slot = 1, 18 do
        local now = GetInventoryItemDurability(slot)
        if now and not Secret(now) and now == 0 then n = n + 1 end
    end
    if wasBroken and n > wasBroken then B.TagAdd("broken", n - wasBroken) end
    wasBroken = n
end

local ev = CreateFrame("Frame")
B.tagEvents = ev
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5)
    if event == "PLAYER_LOGIN" or event == "PLAYER_MONEY" or event == "PLAYER_LEVEL_UP" then
        Now()
        if event == "PLAYER_LEVEL_UP" then B.TagHigh("level", tonumber(a1)) end
        if event == "PLAYER_LOGIN" then Zone(); B.TagsCatchUp(); B.Pup() end
    elseif event == "PLAYER_DEAD" then Died()
    elseif event == "QUEST_TURNED_IN" then B.TagAdd("quests")
    elseif event == "ZONE_CHANGED_NEW_AREA" then Zone()
    elseif event == "LOOT_OPENED" then
        if IsFishingLoot and IsFishingLoot() then B.TagAdd("fish") else B.TagAdd("loots") end
    elseif event == "ENCOUNTER_END" then
        local _, kind = (IsInInstance or function() end)()
        if a5 == 1 and kind == "party" then B.TagAdd("bosses")
        elseif a5 == 1 and kind == "raid" then B.TagAdd("raid")
        elseif a5 == 0 and (kind == "party" or kind == "raid") then B.TagAdd("wipes") end
    elseif event == "UPDATE_INVENTORY_DURABILITY" then B.TagBroken()
    elseif event == "MERCHANT_SHOW" then B.TagAdd("shops")
    elseif COUNT[event] then B.TagAdd(COUNT[event])
    elseif event == "PLAYER_REGEN_DISABLED" then B.TagPartyHide()
    elseif event == "PLAYER_REGEN_ENABLED" then if B.partyWaiting then B.TagParty() end
    elseif event == "GROUP_JOINED" then B.TagAdd("groups")
    elseif event == "RESURRECT_REQUEST" then B.TagAdd("rezzed")
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 == "player" and not Secret(a3) and a3 == 8690 then B.TagAdd("hearths") end
    elseif event == "PLAYER_FLAGS_CHANGED" then
        if a1 ~= "player" then return end
        local v = UnitIsAFK and UnitIsAFK("player")
        if Secret(v) then return end
        if v and not wasAway then B.TagAdd("afk") end
        wasAway = v and true or false
    elseif event == "MIRROR_TIMER_START" then
        -- breath: what is left (ms) and how fast it runs down
        if a1 == "BREATH" and type(a2) == "number" and type(a4) == "number" and not Secret(a2) and a4 < 0 then
            breathEnds = GetTime() + a2 / 1000 / -a4
        elseif a1 == "BREATH" then
            breathEnds = nil
        end
    elseif event == "MIRROR_TIMER_STOP" then
        if a1 == "BREATH" then breathEnds = nil end
    end
end)

function B.TagsStart()
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_MONEY", "PLAYER_LEVEL_UP", "PLAYER_DEAD", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA",
                         "LOOT_OPENED", "ENCOUNTER_END", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_FLAGS_CHANGED", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
                         "MERCHANT_SHOW", "GROUP_JOINED", "RESURRECT_REQUEST", "UPDATE_INVENTORY_DURABILITY",
                         "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    for e in pairs(COUNT) do pcall(ev.RegisterEvent, ev, e) end
    if hooksecurefunc then
        if _G.JumpOrAscendStart then
            hooksecurefunc("JumpOrAscendStart", function()
                if not (IsFalling and IsFalling()) and not (IsSwimming and IsSwimming()) and not (IsFlying and IsFlying()) then B.TagAdd("jumps") end
            end)
        end
        local function Emote(token)
            local stat = type(token) == "string" and not Secret(token) and EMOTES[token:upper()]
            if stat then B.TagAdd(stat) end
        end
        if C_ChatInfo and C_ChatInfo.PerformEmote then hooksecurefunc(C_ChatInfo, "PerformEmote", Emote)
        elseif _G.DoEmote then hooksecurefunc("DoEmote", Emote) end
    end
    local acc = 0
    local watch = CreateFrame("Frame")
    watch:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        B.TagWatchFall(GetTime())
        local taxi = UnitOnTaxi and UnitOnTaxi("player")
        if Secret(taxi) then return end
        if taxi and not onTaxi then B.TagAdd("flights") end
        onTaxi = taxi and true or false
    end)
    B.TagBroken()
    Now()
end

-- short for the secret looks: /woof, /woof 2, /woof 3, /woof 0
if SlashCmdList then
    SLASH_BOXERWOOF1 = "/woof"
    SlashCmdList.BOXERWOOF = function(msg)
        local n = (msg or ""):match("%d") or "1"
        B.TagCommand(({ ["0"] = "pup", ["1"] = "bestdog", ["2"] = "legend", ["3"] = "golden" })[n] or "bestdog")
    end
end
