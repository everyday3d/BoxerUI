-- The credits page: who BoxerUI learned from, borrowed from and ships with. /boxer credits
-- The licence texts themselves are beside the code they cover, and in media\CREDITS.txt.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"

-- each card: heading, icon, then { who, what } rows
B.CREDITS = {
    { "The pack", "INV_Misc_Bone_01", {
        { "everyday3d", "Made BoxerUI." },
        { "Tucker", "The boxer on the front. Chief good boy." },
        { "Eo", "A friend of the pack." },
        { "Phan", "A friend of the pack." },
    } },
    { "Our guild", "INV_BannerPVP_02", {
        { "Leave it to Cleaver", "The best yard a dog could ask for." },
    } },
    { "My characters", "INV_Helmet_01", {
        { "Tank Hanks", "Reporting for duty." },
        { "Shiftly Antlerson", "Reporting for duty." },
        { "Bad Altitude", "Reporting for duty." },
        { "Colateral Hanks", "Reporting for duty." },
        { "Jim Mie", "Reporting for duty." },
        { "Sam Skinison", "Reporting for duty." },    } },
    { "Data I carry", "INV_Misc_Book_09", {
        { "Questie team", "Quest, creature, item and object data (GPL-3.0)." },
        { "Sveng, What's Training", "Class spells by level (MIT)." },
        { "Lo\195\175c Dupong, Forever Trainer", "The same spell list, gathered for Forever (MIT)." },
        { "WoWSims team", "Stat weights for upgrades (MIT)." },
        { "BeepBeepPhew, GearSimForever", "Caster, tank and healer weights (GPL-3.0)." },
        { "Cloverdev, Azeroth Tripview", "Boat and zeppelin timings (GPL-3.0)." },
    } },
    { "Code I fetched", "INV_Gizmo_02", {
        { "Nevcairiel and ElvUI", "LibActionButton, under the action bars (BSD)." },
        { "Nevcairiel", "HereBeDragons, for places on maps." },
        { "Ace3 team", "CallbackHandler and AceComm." },
        { "Kaelten and friends", "LibStub (public domain)." },
        { "Mikk", "ChatThrottleLib." },
        { "foxlit, Townlong Yak", "TaintLess, patching the game's own taint bugs." },
        { "Tuller, tullaRange", "Out of range colouring, adapted (MIT)." },
    } },
    { "Ideas I sniffed out", "INV_Misc_Spyglass_02", {
        { "Smoergi, OneForAll", "Dungeon tracker, run history, keys, ranks and quest prep." },
        { "Lueur (Armytille)", "How to sparkle herbs and ore." },
        { "Ashtar Senior", "Forever Loot Sparkles, for quest item sparkle." },
        { "vattiss, Glowing Bars", "Glowing buttons." },
    } },
    { "Good friends at the park", "INV_Misc_Toy_10", {
        { "Checkov23", "Forever Dungeon Routes, shown in my map tab." },
        { "Exehn", "Dungeon Journal, read for boss drops when you have it." },
        { "The Polestar authors", "A guide I dress in matching glass." },
        { "You", "For every bug you brought back to me. Good human." },
    } },
}

-- the page is a little cinema: the names roll up the screen like the end of a film, round and round. Holding the mouse
-- button on it holds the picture, and the mouse wheel winds it on or back.
local WIDE, HIGH, PACE = 672, 420, 30

local function Build(f)
    local accent = BoxerUIAccent
    local screen = CreateFrame("Frame", nil, f, "BackdropTemplate")
    screen:SetSize(WIDE, HIGH); screen:SetPoint("TOPLEFT", 0, -2)
    screen:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                         insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    screen:SetBackdropColor(0.01, 0.012, 0.025, 0.96)
    screen:SetBackdropBorderColor(accent[1], accent[2], accent[3], 0.7)
    local window = CreateFrame("Frame", nil, screen)
    window:SetPoint("TOPLEFT", 4, -4); window:SetPoint("BOTTOMRIGHT", -4, 4)
    window:SetClipsChildren(true)
    local reel = CreateFrame("Frame", nil, window)
    reel:SetSize(WIDE - 8, 10)

    local y = 0
    local function Line(font, words, gap, r, g, b)
        local s = reel:CreateFontString(nil, "OVERLAY", font)
        s:SetPoint("TOP", reel, "TOP", 0, -y); s:SetWidth(WIDE - 60); s:SetJustifyH("CENTER"); s:SetText(words)
        if r then s:SetTextColor(r, g, b) end
        y = y + gap
    end
    local function Picture(file, size, gap)
        local p = reel:CreateTexture(nil, "ARTWORK")
        p:SetTexture(file); p:SetSize(size, size); p:SetPoint("TOP", reel, "TOP", 0, -y)
        y = y + size + gap
    end

    Picture(MEDIA .. "icon", 110, 10)
    Line("GameFontNormalHuge", "BoxerUI", 30, 1, 0.86, 0.35)
    Line("GameFontHighlight", "a very good boy production", 46)
    for _, group in ipairs(B.CREDITS) do
        Picture(MEDIA .. "paw", 18, 8)
        Line("GameFontNormalLarge", group[1], 30, accent[1], accent[2], accent[3])
        for _, row in ipairs(group[3]) do
            Line("GameFontNormal", row[1], 17)
            Line("GameFontHighlightSmall", row[2], 25, 0.72, 0.76, 0.82)
        end
        y = y + 26
    end
    Line("GameFontHighlight", "No dog builds a yard alone.", 22)
    Line("GameFontNormalLarge", "Thank you, all of you!", 40, 1, 0.86, 0.35)
    Picture(MEDIA .. "paw", 40, 0)
    local long = y
    reel:SetHeight(long)

    -- the picture fades in at the bottom and out at the top
    local shade = CreateFrame("Frame", nil, window)
    shade:SetAllPoints()
    if shade.SetFrameLevel and reel.GetFrameLevel then shade:SetFrameLevel((tonumber((reel:GetFrameLevel())) or 1) + 5) end
    for _, edge in ipairs({ "TOP", "BOTTOM" }) do
        for i = 1, 6 do
            local band = shade:CreateTexture(nil, "OVERLAY")
            band:SetColorTexture(0.01, 0.012, 0.025, 1 - i * 0.15)
            band:SetSize(WIDE - 8, 8)
            band:SetPoint(edge, shade, edge, 0, (edge == "TOP" and -1 or 1) * (i - 1) * 8)
        end
    end

    -- how far up the reel has come; it starts with the title in view and, once all gone, rolls in again from below
    local at, held = HIGH - 40, false
    local function Place()
        if at > long + HIGH then at = 0 elseif at < 0 then at = long + HIGH end
        reel:ClearAllPoints(); reel:SetPoint("TOP", window, "BOTTOM", 0, at)
    end
    screen:EnableMouse(true); screen:EnableMouseWheel(true)
    -- only the button holds it: the window opens under the mouse, and pausing on that looked like it never rolled
    screen:SetScript("OnMouseDown", function() held = true end)
    screen:SetScript("OnMouseUp", function() held = false end)
    screen:SetScript("OnMouseWheel", function(_, d) at = at - d * 40; Place() end)
    screen:SetScript("OnShow", function() at, held = HIGH - 40, false; Place() end)
    screen:SetScript("OnUpdate", function(_, dt)
        if held then return end
        at = at + PACE * dt
        Place()
    end)
    Place()

    f:SetHeight(HIGH + 6)
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "credits", label = "Credits", about = "The people behind the toys in my box.", icon = "features",
    build = Build,
}
