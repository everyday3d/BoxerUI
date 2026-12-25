BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's welcome tour: a short walk round the screen, one card at a time, with a glowing outline round the part being talked
-- about. Opens once on a first run (before What's new), and any time with /boxer welcome or the Tour button in the BoxerUI window.
local ADDON, ns = ...
local B = ns.B

local teal = BoxerUIAccent
local gold = { 0.96, 0.78, 0.38 }

local function Named(...)
    for _, n in ipairs({ ... }) do
        local f = _G[n]
        if f and f.IsShown and f:IsShown() then return f end
    end
end

local STEPS = {
    { title = "Welcome to BoxerUI",
      woof = "Oh! A new friend! Follow me, I know where everything is. Mostly.",
      text = "One glass-style home for your whole screen: chat, the damage meter, unit frames, bags, action bars, tooltips and more, all in the same look and all in one place.\n\nThis tour takes about a minute. It points at each part as it goes. You can leave any time, and it is always back with /boxer welcome." },
    { title = "The left panel: chat",
      woof = "This is where people bark at each other.",
      text = "Your chat lives here, in its own glass window with tabs: General, Guild, Party and Trade.\n\nThe box at the bottom has a channel button: pick Say, Party, Guild and so on, and it remembers. Click the Guild or Party tab and it speaks there; any other tab goes back to Say.\n\nWhen things are quiet the panel fades away. Move the mouse over it, or start typing, and it comes back.",
      target = function() return Named("BoxerUILeftPanel") end },
    { title = "The right panel: meter and icons",
      woof = "It counts who bit the hardest. I vote you.",
      text = "The damage meter sits in the right panel. Switch between damage, healing and more, this fight or overall. Live bars show while you fight.\n\nAlong its top is a strip of icons: Heyo (whispers), your hearthstone, your bags and the game menu. Drag any of them left or right to put them in the order you like.",
      target = function() return Named("BoxerUIRightStrip", "BoxerUIRightPanel") end },
    { title = "The hearthstone",
      woof = "The go-home rock. My favourite word is home. After dinner.",
      text = "A green tick on the hearthstone means it is ready. If it is on cooldown, the time left is shown on it instead. Click it to go home.",
      target = function() return Named("BoxerUIHearthButton") end },
    { title = "Your frames",
      woof = "That's your face in the circle. Very handsome. Needs more jowl.",
      text = "Your player frame is a slim pill with a round portrait. The ring round the portrait is your experience: hover the ring or the bar under your health for the details, including rested XP, how long Bonus XP has left and what your finished quests would give.\n\nBuffs sit above the frame, with debuffs stacked above them, clear of your action bars.",
      target = function() return Named("PillboxUF_playerFrame") end },
    { title = "Action bars and experience",
      woof = "Buttons! I'm not allowed to press them. Paws too big.",
      text = "BoxerUI has its own action bars. They use the spells already on your bars and your key bindings. The stance or form buttons sit beside them, and a thin experience bar runs along the bottom.\n\nQuick keybind: point at a button and press a key to put it there (/boxer keys).",
      target = function() return Named("BoxerUIBar1", "BoxerUIXPBar") end },
    { title = "Quests and the minimap",
      woof = "Walkies list on the side. I'm ready. I've been ready.",
      text = "Your quest tracker lives in a drawer on the right edge. Point at the handle and it slides out; move away and it tucks back. Right-click its Quests header to keep it out, and drag the header to move it up or down.\n\nThe little buttons on the minimap (tracking, calendar, the sun and the rest) can be dragged round its rim. They stay where you drop them. /boxer mapicons reset puts them back.",
      target = function() return Named("BoxerUITracker", "BoxerUITrackerTab", "Questie_BaseFrame", "Minimap") end },
    { title = "Paladin and shaman drawers",
      woof = "A secret drawer! No treats in it. I checked.",
      text = "Paladins get their blessings, and shamans their totems and buffs, in a drawer on the left edge.\n\nPoint at the handle and it slides out; move away and it tucks back. Right-click the handle to keep it out, and drag the handle to move it up or down.\n\nIn a fight it opens and shuts at once, without the slide: the game insists. Other classes do not get this drawer.",
      target = function() return Named("ForeverLazyBlessings_Panel", "LazyShaman_Shaman", "ForeverLazyBlessings_PanelTab", "LazyShaman_ShamanTab") end },
    { title = "The BoxerUI window",
      woof = "My toy box. You can move things. I won't chew them.",
      text = "Open it with the gear icon, or /boxer. The Home page is a set of tiles, one for each part. Click a tile for its options, and Home to come back. Search finds settings, items, recipes and quests. Hover over anything and it tells you what it does.\n\nLayout mode lets you drag frames wherever you want. The Per character tile lets one character have its own settings.",
      button = { "Open the BoxerUI window", function() if B.Toggle then B.Toggle() end end } },
    { title = "Nap time",
      woof = "You wander off, I curl up. Somebody has to keep your spot warm.",
      text = "When the game marks you away, the screen dims and I go to sleep on it, with your name, how long you have been gone and how many whispers came in.\n\nMove or click and I wake up. /boxer afk shows it any time, and /boxer afk off turns it off.",
      button = { "Show me the nap", function() if B.AfkCommand then B.AfkCommand("") end end } },
    { title = "Saying yes for you",
      woof = "Friends? I LOVE friends. I would say yes before they finished asking.",
      text = "I can accept group invites for you: from friends (your list or Battle.net), from guildmates, or both. Each has its own tick box, and both are off until you tick them.\n\nInvites from anyone else are left for you to answer. The ticks are in the BoxerUI window, with the other features.",
      button = { "Open the BoxerUI window", function() if B.Toggle then B.Toggle() end end } },
    { title = "Dog tags",
      woof = "I have a tag. It has my name on it. Yours say sillier things.",
      text = "Silly badges for the things that happen to you: falling to your death, jumping far too much, fishing, dancing, going home.\n\nOne pops up with a woof when you earn it, and your newest shows on your level-up card. /boxer tags lists them all with how close you are.",
      button = { "Show my tags", function()
          if not B.ShowTags then return end
          B.ShowTags()
          -- in front of the tour card, which sits over the middle of the screen
          local f = _G.BoxerUITags
          if f then f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetFrameLevel(200) end
      end } },
    { title = "Good to know",
      woof = "Good human. You did the whole walk. Biscuit?",
      text = "/boxer             open the BoxerUI window\n/boxer new         what changed in this version\n/boxer welcome     this tour again\n/boxer tags        your dog tags\n/boxer afk         a look at the nap screen\n/boxer fade off    stop the panels fading when quiet\n/boxer why         shows which parts are running and why\n\nYour old settings were copied the first time BoxerUI ran. /boxer restore puts them back.\n\nThat is the tour. Enjoy." },
}

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\"
local card, index
local spot

local function Spotlight(target)
    if not spot then
        spot = CreateFrame("Frame", nil, UIParent)
        spot:SetFrameStrata("TOOLTIP")
        spot.edges = {}
        for i = 1, 4 do
            local t = spot:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(teal[1], teal[2], teal[3], 1)
            spot.edges[i] = t
        end
        local e = spot.edges
        e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(3)
        e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(3)
        e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(3)
        e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(3)
        spot.glow = spot:CreateTexture(nil, "BACKGROUND")
        spot.glow:SetAllPoints(); spot.glow:SetColorTexture(teal[1], teal[2], teal[3], 0.12)
        spot.t = 0
        spot:SetScript("OnUpdate", function(self, el)
            self.t = self.t + el
            self:SetAlpha(0.55 + 0.45 * math.sin(self.t * 4))
        end)
    end
    spot:ClearAllPoints()
    if target then
        spot:SetPoint("TOPLEFT", target, "TOPLEFT", -5, 5)
        spot:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 5, -5)
        spot:Show()
    else
        spot:Hide()
    end
end

local function Button(parent, label, w, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 30)
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.back:SetAllPoints()
    if primary then b.back:SetColorTexture(gold[1], gold[2], gold[3], 1) else b.back:SetColorTexture(0.10, 0.14, 0.20, 1) end
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("CENTER"); b.text:SetText(label)
    if primary then b.text:SetTextColor(0.1, 0.07, 0.02) else b.text:SetTextColor(0.9, 0.95, 0.95) end
    b.SetEnabled = function(self, on) self:EnableMouse(on and true or false); self.text:SetAlpha(on and 1 or 0.35) end
    return b
end

local function Render()
    local s = STEPS[index]
    if not (card and s) then return end
    card.title:SetText(s.title)
    card.body:SetText(s.text)
    card.woof:SetText(s.woof or "")
    card.count:SetText(string.format("%d / %d", index, #STEPS))
    card.back:SetEnabled(index > 1)
    local last = index == #STEPS
    card.next.text:SetText(last and "Finish" or "Next >")
    if s.button then card.extra.text:SetText(s.button[1]); card.extra:Show() else card.extra:Hide() end
    card.skip:SetShown(not last)
    for i, d in ipairs(card.dots) do
        -- a paw print per card: the ones walked so far are lit
        if i == index then d:SetVertexColor(gold[1], gold[2], gold[3], 1); d:SetSize(18, 18)
        else d:SetVertexColor(teal[1], teal[2], teal[3], i < index and 0.9 or 0.3); d:SetSize(13, 13) end
    end
    local target = s.target and s.target() or nil
    Spotlight(target)
    if s.target and not target then
        card.body:SetText(s.text .. "\n\n(That part is not on your screen right now, so there is nothing to point at.)")
    end
end

function B.Welcome(step)
    if not card then
        card = CreateFrame("Frame", "BoxerUIWelcome", UIParent, "BackdropTemplate")
        card:Hide()          -- a new frame counts as shown already: without this the first opening never tells the panels to stay up
        card:SetSize(580, 430)
        card:SetPoint("CENTER", 0, 100)
        card:SetFrameStrata("FULLSCREEN_DIALOG")
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        card:SetBackdropColor(0.05 * BoxerUITint[1], 0.07 * BoxerUITint[2], 0.11 * BoxerUITint[3], 0.98); card:SetBackdropBorderColor(teal[1], teal[2], teal[3], 0.7)
        card:EnableMouse(true); card:SetMovable(true); card:RegisterForDrag("LeftButton")
        card:SetScript("OnDragStart", function(self) self:StartMoving() end)
        card:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "BoxerUIWelcome") end
        card:SetScript("OnShow", function() B.touring = true end)
        card:SetScript("OnHide", function() B.touring = nil; if spot then spot:Hide() end end)

        card.icon = card:CreateTexture(nil, "ARTWORK")
        card.icon:SetSize(96, 96); card.icon:SetPoint("CENTER", card, "TOP", 0, -2)       -- the dog, peeking over the top
        card.icon:SetTexture(MEDIA .. "icon")
        local mark = card:CreateTexture(nil, "BORDER")
        mark:SetTexture(MEDIA .. "watermark")
        mark:SetSize(230, 230); mark:SetPoint("CENTER", 0, -6); mark:SetAlpha(0.07)
        card.title = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        card.title:SetPoint("TOP", 0, -56)
        card.title:SetTextColor(gold[1], gold[2], gold[3])
        card.count = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        card.count:SetPoint("TOPRIGHT", -20, -22); card.count:SetTextColor(teal[1], teal[2], teal[3])
        local rule = card:CreateTexture(nil, "ARTWORK")
        rule:SetPoint("TOPLEFT", 20, -86); rule:SetPoint("TOPRIGHT", -20, -86); rule:SetHeight(1)
        rule:SetColorTexture(teal[1], teal[2], teal[3], 0.4)

        card.body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        card.body:SetPoint("TOPLEFT", 22, -102); card.body:SetPoint("RIGHT", card, "RIGHT", -22, 0)
        card.body:SetJustifyH("LEFT"); card.body:SetJustifyV("TOP"); card.body:SetSpacing(3)

        -- what the dog has to say about it, a paw either side
        card.woof = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.woof:SetPoint("BOTTOM", 0, 84); card.woof:SetWidth(480)
        card.woof:SetTextColor(teal[1], teal[2], teal[3])
        for _, x in ipairs({ 18, 544 }) do
            local paw = card:CreateTexture(nil, "OVERLAY")
            paw:SetTexture(MEDIA .. "paw")
            paw:SetSize(18, 18); paw:SetPoint("BOTTOMLEFT", x, 82)
        end

        card.dots = {}
        for i = 1, #STEPS do
            local d = card:CreateTexture(nil, "ARTWORK")
            d:SetTexture(MEDIA .. "paw")
            d:SetSize(13, 13); d:SetPoint("CENTER", card, "BOTTOM", (i - (#STEPS + 1) / 2) * 22, 66)
            card.dots[i] = d
        end

        card.back = Button(card, "< Back", 100)
        card.back:SetPoint("BOTTOMLEFT", 20, 18)
        card.back:SetScript("OnClick", function() if index > 1 then index = index - 1; Render() end end)
        card.skip = Button(card, "Skip tour", 100)
        card.skip:SetPoint("LEFT", card.back, "RIGHT", 8, 0)
        card.skip:SetScript("OnClick", function() card:Hide() end)
        card.next = Button(card, "Next >", 120, true)
        card.next:SetPoint("BOTTOMRIGHT", -20, 18)
        card.next:SetScript("OnClick", function()
            if index >= #STEPS then card:Hide() else index = index + 1; Render() end
        end)
        card.extra = Button(card, "", 200)
        card.extra:SetPoint("RIGHT", card.next, "LEFT", -8, 0)
        card.extra:SetScript("OnClick", function()
            local s = STEPS[index]
            if s and s.button then s.button[2]() end
        end)
    end
    index = math.max(1, math.min(#STEPS, tonumber(step) or 1))
    Render()
    card:Show()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local d = B.DB()
    if not d.welcomeSeen then
        d.welcomeSeen = true
        if C_Timer and C_Timer.After then C_Timer.After(5, function() B.Welcome(1) end) end
    end
end)