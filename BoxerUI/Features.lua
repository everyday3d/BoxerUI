BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's own features on one page of the window: each is a tick, with its options right under it. (The modules, which are
-- our other addons, have their own tabs.) Written as controls that read and write the same settings the slash commands do.
local ADDON, ns = ...
local B = ns.B

local updates = {}
local stripe = false

local function Row(parent, prev, gap)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(26)
    r:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -(gap or 2))
    r:SetPoint("RIGHT", parent, "RIGHT", -6, 0)
    stripe = not stripe
    if stripe and r.CreateTexture then
        local shade = r:CreateTexture(nil, "BACKGROUND")
        shade:SetAllPoints(); shade:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.05)
    end
    return r
end

-- the game's own pictures beside headings and ticks
local ICON = {
    ["Cooldown timeline"] = "INV_Misc_PocketWatch_01",
    ["Combat text"] = "Ability_Warrior_SavageBlow",
    ["The rest"] = "INV_Misc_Bag_10",
    ["Action bars"] = "INV_Misc_Book_09",
    ["Bottom panels"] = "INV_Misc_Note_01",
    ["Nameplates (experimental, /reload)"] = "Ability_Hunter_SniperShot",
    ["Action bars (experimental, /reload)"] = "INV_Misc_Book_09",
    ["Info bar"] = "INV_Misc_Coin_01",
    ["Thank players who buff you"] = "INV_ValentinesCandy",
    ["Minimap panel"] = "INV_Misc_Map02",
    ["AFK screen"] = "Spell_Nature_Sleep",
    ["Auto-accept group invites from friends"] = "INV_Misc_GroupLooking",
    ["Auto-accept group invites from guildmates"] = "INV_Shirt_GuildTabard_01",
    ["Dog tag popups"] = "INV_Jewelry_Talisman_04",
    ["Dock timer"] = "INV_Misc_PocketWatch_02",
    ["Herb, ore and quest sparkle"] = "Trade_Herbalism",
    ["Repair at merchants"] = "Trade_BlackSmithing",
    ["Restock"] = "INV_Misc_Bag_08",
    ["Decline duels"] = "Ability_DualWield",
    ["Old spell rank check"] = "INV_Misc_Book_11",
    ["Quest tracker"] = "INV_Misc_Note_02",
    ["Buff reminder"] = "Spell_Holy_WordFortitude",
    ["Move game windows"] = "INV_Misc_Map_01",
}
local function Picture(row, label, x)
    if not (ICON[label] and row.CreateTexture) then return nil end
    local t = row:CreateTexture(nil, "ARTWORK")
    t:SetSize(18, 18); t:SetPoint("LEFT", x, 0)
    t:SetTexture("Interface\\Icons\\" .. ICON[label])
    if t.SetTexCoord then t:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
    return t
end

-- a tick and its words
local function Check(row, x, label, get, set, tip, Tip)
    local cb = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("LEFT", x, 0)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if Picture(row, label, x + 28) then t:SetPoint("LEFT", cb, "RIGHT", 28, 0) else t:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
    t:SetText(label)
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    if B.Findable and label ~= "On" then B.Findable(label:gsub(" %(side%)$", ""), label:find("^Bar ") and "bars" or "feat") end
    if tip and Tip then Tip(cb, label, tip) end
    updates[#updates + 1] = function() cb:SetChecked(get() and true or false) end
    return cb, t
end

-- "Name: value" with a - and a + button
local function Step(row, x, label, get, set, step, Tip, tip, wide, words)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", x, 0)
    local down = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    down:SetSize(24, 22); down:SetText("-")
    local up = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    up:SetSize(24, 22); up:SetText("+")
    local function Show() t:SetText(label .. ": " .. (words and words(get()) or tostring(get()))) end
    down:SetPoint("LEFT", t, "RIGHT", 8, 0)
    up:SetPoint("LEFT", down, "RIGHT", 3, 0)
    down:SetScript("OnClick", function() set(get() - step); Show() end)
    up:SetScript("OnClick", function() set(get() + step); Show() end)
    if Tip and tip then Tip(down, label, tip); Tip(up, label, tip) end
    t:SetWidth(wide or 120); t:SetJustifyH("LEFT")
    updates[#updates + 1] = Show
    return up
end

local function Title(parent, prev, gap, label, note)
    local row = Row(parent, prev, gap)
    stripe = false
    if row.CreateTexture then
        local band = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        band:SetAllPoints(); band:SetColorTexture(0.08, 0.22, 0.25, 0.9)
        local bar = row:CreateTexture(nil, "ARTWORK")
        bar:SetPoint("TOPLEFT"); bar:SetPoint("BOTTOMLEFT"); bar:SetWidth(3); bar:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
    end
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("LEFT", Picture(row, label, 10) and 34 or 10, 0)
    t:SetText(label)
    t:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    if note then
        local n = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        n:SetPoint("LEFT", t, "RIGHT", 10, 0)
        n:SetText(note)
    end
    return row
end

function B.BuildFeatures(page, Tip)
    local top = CreateFrame("Frame", nil, page)
    top:SetSize(1, 1); top:SetPoint("TOPLEFT", 6, -4)

    -- the cooldown timeline
    local r = Title(page, top, 0, "Cooldown timeline", "a strip where your spell cooldowns slide toward Ready")
    local on = Row(page, r)
    Check(on, 0, "On", B.CooldownsOn, function(v) B.SetCooldowns(v) end, "Shows the strip. Shift-drag it to move it, or use layout mode.", Tip)
    local od = Row(page, on)
    Check(od, 24, "Ride the XP bar (takes no extra room)", function() return B.CooldownsDB().dock ~= false end, function(v) B.CooldownsSet("dock", v) end,
        "The icons slide along BoxerUI's XP bar. Untick for a loose strip you can drag anywhere.", Tip)
    local o = Row(page, od)
    Step(o, 28, "Width", function() return B.CooldownsDB().width end, function(v) B.CooldownsSet("width", v) end, 40, Tip, "How long the strip is.")
    local o2 = Row(page, o)
    Step(o2, 28, "Icon size", function() return B.CooldownsDB().size end, function(v) B.CooldownsSet("size", v) end, 2, Tip, "How big each spell icon is.")
    local o3 = Row(page, o2)
    Check(o3, 24, "Play a sound when a spell is ready", function() return B.CooldownsDB().sound end, function(v) B.CooldownsSet("sound", v) end, nil, Tip)

    -- combat text
    local c = Title(page, o3, 14, "Combat text", "your damage and the heals on you (experimental)")
    local c1 = Row(page, c)
    Check(c1, 0, "On", B.CombatTextOn, function(v) B.SetCombatText(v) end, "Turns the numbers on. Move the two areas in layout mode.", Tip)
    local test = CreateFrame("Button", nil, c1, "UIPanelButtonTemplate")
    test:SetSize(120, 22); test:SetPoint("LEFT", c1, "LEFT", 90, 0); test:SetText("Show samples")
    test:SetScript("OnClick", function() B.CombatTextTest() end)
    Tip(test, "Show samples", "Puts a few sample numbers in both areas so you can see how they look and move them.")
    local c2 = Row(page, c1)
    local STYLES = { "blizzard", "scroll", "pop", "fountain" }
    local styleBtn = CreateFrame("Button", nil, c2, "UIPanelButtonTemplate")
    styleBtn:SetSize(200, 22); styleBtn:SetPoint("LEFT", 28, 0)
    local function StyleText() styleBtn:SetText("Movement: " .. tostring(B.CombatTextDB().style)) end
    styleBtn:SetScript("OnClick", function()
        local cur = B.CombatTextDB().style
        for i, s in ipairs(STYLES) do if s == cur then B.CombatTextSet("style", STYLES[i % #STYLES + 1]); break end end
        StyleText()
    end)
    Tip(styleBtn, "Movement", "How the numbers move: blizzard (like the game's own, rising off what you hit), or in the Out area: scroll, pop or fountain.")
    updates[#updates + 1] = StyleText
    Step(c2, 250, "Size", function() return B.CombatTextDB().size end, function(v) B.CombatTextSet("size", v) end, 2, Tip, "How big the numbers are.")
    local c3 = Row(page, c2)
    Check(c3, 24, "Healing", function() return B.CombatTextDB().heals end, function(v) B.CombatTextSet("heals", v) end, "Show heals on you (with Only mine unticked, heals you do too).", Tip)
    Check(c3, 150, "Numbers on me", function() return B.CombatTextDB().incoming end, function(v) B.CombatTextSet("incoming", v) end, "The In area: heals on you (with Only mine unticked, what hits you too).", Tip)
    local cm = Row(page, c3)
    Check(cm, 24, "Only my damage, and heals on me", function() return B.CombatTextDB().mine end, function(v) B.CombatTextSet("mine", v) end, "Alone, your damage shows in our style. In a group it shows as the game's own numbers, the only ones it knows are yours. Untick to see everything that hits your target, and you, in our styles.", Tip)
    local c4 = Row(page, cm)
    Check(c4, 24, "Also show hits on enemy nameplates", function() return B.CombatTextDB().nameplates end, function(v) B.CombatTextSet("nameplates", v) end, "Out numbers also show for enemies you are not targeting, from their nameplates.", Tip)

    -- the rest: a tick each
    local f = Title(page, c4, 14, "The rest", "on or off; the ones marked take a /reload")
    local prev = f
    local function Single(label, get, set, tip, extra)
        local row = Row(page, prev)
        Check(row, 0, label, get, set, tip, Tip)
        prev = row
        return row
    end
    Single("Bottom panels", B.PanelsOn, function(v) B.SetPanels(v) end, "The two glass panels along the bottom, where chat and the damage meter sit.")
    Single("Nameplates (experimental, /reload)", B.PlatesOn, function(v) B.SetPlates(v) end, "Slim glass nameplates for enemies, with threat colours and cast bars.")
    Single("Action bars (experimental, /reload)", B.BarsOn, function(v) B.SetBars(v) end, "Our own action bars. They use the spells on your bars and your key bindings.")
    local imp = Row(page, prev)
    local impBtn = CreateFrame("Button", nil, imp, "UIPanelButtonTemplate")
    impBtn:SetSize(260, 22); impBtn:SetPoint("LEFT", 28, 0); impBtn:SetText("Bring in my Dominos bar layout")
    impBtn:SetScript("OnClick", function() B.ImportDominos() end)
    Tip(impBtn, "Bring in my Dominos bar layout", "Copies where Dominos had your bars, how many buttons and how many to a row. Dominos has to be switched on for this character for one /reload for its settings to be there; switch it off afterwards.")
    prev = imp
    Single("Info bar", B.InfoOn, function(v) B.SetInfoBar(v) end, "A thin bar at the top or bottom of the screen. Right-click it to choose what it shows.")
    local tm = Single("Tooltip on the mouse", function() return B.TooltipWhere() == "mouse" end, function(v) B.SetTooltipWhere(v and "mouse" or nil); B.FeaturesRefresh() end, "Tooltips follow your mouse. Untick to have them where the game puts them.")
    local ts = Single("Tooltip at my own spot", function() return B.TooltipWhere() == "spot" end, function(v) B.SetTooltipWhere(v and "spot" or nil); B.FeaturesRefresh() end, "Tooltips show at a spot you pick. Ticking it puts up a box: drag it where you want them.")
    local tsm = CreateFrame("Button", nil, ts, "UIPanelButtonTemplate")
    tsm:SetSize(130, 22); tsm:SetPoint("LEFT", 330, 0); tsm:SetText("Move the spot")
    tsm:SetScript("OnClick", function() B.TooltipMoveSpot(); B.SetTooltipWhere("spot"); B.FeaturesRefresh() end)
    Single("Always compare items with what you wear", B.CompareAlways, function(v) B.SetCompare(v) end, "Unticked, the comparison shows only while you hold Shift. Ticked, it shows whenever you hover an item.")
    Single("Flight path alert", B.FlightAlertOn, function(v) B.SetFlightAlert(v) end, "Says when your zone has a flight path you haven't learned, with a button that puts it on your compass. Open a flight master's map once on each continent so I know what you have.")
    Single("Hide the game's buffs", B.GameBuffsHidden, function(v) B.SetGameBuffsHidden(v) end, "Puts the buff icons by the minimap out of sight. Debuffs stay. While they are hidden you cannot right-click one to cancel it.")
    local mp = Single("Minimap panel", B.MapPanelOn, function(v) B.SetMapPanel(v) end, "The minimap as a soft square in a panel in the upper right corner, with the zone, time, where you stand and its buttons. Off until you tick it; untick and /reload for the round map.")
    Step(mp, 330, "Size", B.MapSize, B.SetMapSize, 0.1, Tip, "How big the map and its panel are.", 80, function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    Single("Tuck the minimap panel away", B.MapTuckOn, function(v) B.SetMapTuck(v) end, "The panel slides off the right edge. Take the mouse to that corner and it comes out. Click the small tab to keep it out.")
    Single("Minimap as a tab on the lower right panel", B.MapLowOn, function(v) B.SetMapLow(v) end, "A Map tab on the lower right panel, in place of the map in the corner. Chosen, the panel stands taller with the map in it and does not fade; click the tab again for the meter.")
    Single("Zone map in the minimap panel  |cffff3333Beta|r",B.ZoneMapOn, function(v) B.SetZoneMap(v) end, "Up close it is your minimap, tracking dots and all. Wheel out past its furthest for the zone's map, then the continent and the world. Drag to look around (it slides back to you), Ctrl+click for a waypoint, right-click for the nearest places.")
    Single("Places and zone levels on the zone map", B.MapMarksOn, function(v) B.SetMapMarks(v) end, "Flight masters, docks, rares and townsfolk in your zone (most need Questie), and each zone's level on the continent. Marks never sit on top of each other.")
    Single("Dungeon routes in place of the minimap", B.RoutesOn, function(v) B.SetMapRoutes(v) end, "With Forever Dungeon Routes installed: in a dungeon its route map, with bosses and floors, takes the minimap's place.")
    Single("Fade the map while you move or fight", B.MapFadeOn, function(v) B.SetMapFade(v) end, "The corner map goes see-through while you run or fight. Point at it to bring it back.")
    Single("Mail helper", B.MailOn, function(v) B.SetMail(v) end, "Beside the Send tab: your characters and trusted names, one click to fill in. Shift, Ctrl or Alt + right-click an item to attach all its stacks, all of its kind, or its kind without it. Gold alone names its own subject.")
    Single("Ask before mailing someone new", B.MailAsks, function(v) B.SetMailAsks(v) end, "A name that is not one of your characters, a friend or trusted has to be confirmed before Send works.")
    Single("AFK screen", B.AfkOn, function(v) B.SetAfk(v) end, "When you go away, the screen dims and a boxer curls up asleep with your name, how long you've been gone and how many whispers came in. Move or click to wake up.")
    Single("Auto-accept group invites from friends", B.InviteFriendsOn, function(v) B.SetInviteFriends(v) end, "Says yes for you when someone on your friends list, in-game or Battle.net, invites you to a group.")
    Single("Auto-accept group invites from guildmates", B.InviteGuildOn, function(v) B.SetInviteGuild(v) end, "Says yes for you when someone in your guild invites you to a group.")
    local th = Single("Thank players who buff you", B.ThanksOn, function(v) B.SetThanks(v) end, "An emote at a player outside your group who gives you a buff lasting over two minutes. Not in combat, and once every five minutes to the same player. Stays quiet while OneForAll is on.")
    Step(th, 330, "Emote", B.ThanksEmote, B.SetThanksEmote, 1, Tip, "Which emote they get.", 80, B.ThanksWord)
    local tags = Single("Dog tag popups", B.TagPopupOn, function(v) B.SetTagPopup(v) end, "Silly badges for things like falling to your death or fishing. A tag pops up with a woof when you earn it, and the newest shows on your level-up card.")
    local see = CreateFrame("Button", nil, tags, "UIPanelButtonTemplate")
    see:SetSize(130, 22); see:SetPoint("LEFT", 330, 0); see:SetText("Show my tags")
    see:SetScript("OnClick", function() B.ShowTags() end)
    local dockRow = Single("Dock timer", B.TransportOn, function(v) B.SetTransport(v) end, "A pop-up near a boat or zeppelin dock that says when the next one arrives.")
    -- the small and handy ones, two to a row
    Check(dockRow, 330, "Herb, ore and quest sparkle", B.SparkleOn, function(v) B.SetSparkle(v) end, "Herbs and ore veins glitter as you come near, and quest things on the ground get the game's loot glow. It changes a few game settings while on, and puts them back when off.", Tip)
    local h1 = Single("Repair at merchants", B.RepairOn, function(v) B.SetRepair(v) end, "Repairs everything with your own gold when a merchant can. Hold Shift as you open them to skip it.")
    Check(h1, 330, "Restock", B.RestockOn, function(v) B.SetRestock(v) end, "Buys what you have run low on. To add one, pick the item up and click the dog on the strip.", Tip)
    local h2 = Single("Decline duels", B.DuelsOn, function(v) B.SetNoDuels(v) end, "Says no to every duel for you.")
    Check(h2, 330, "Old spell rank check", B.RanksOn, function(v) B.SetRanks(v) end, "Tells you when a button holds a lower rank than you know, and offers to swap in the best one.", Tip)
    local zz = Single("Sheep timer (mage)", B.SheepOn, function(v) B.SetSheep(v) end, "A small bar while your Polymorph holds, with a warning and a sound ten seconds before it ends. Drag it where you like.")
    Check(zz, 330, "Tell the party if it breaks", B.SheepCallOn, function(v) B.SetSheepCall(v) end, "Says in party chat what damage broke your sheep and who had it targeted. The game does not tell addons who did it.", Tip)
    Single("Button glows", B.GlowsOn, function(v) B.SetGlows(v) end, "Our bars' buttons shine: gold for a proc, teal for your buff running out, orange for an old spell rank, red for a restock item running low.")
    Single("Dungeon window", B.DungeonWindowOn, function(v) B.SetDungeonWindow(v) end, "A small window while you are in a dungeon: time, gold, XP, deaths and each boss's face, ticked as they fall. Drag it where you like.")
    Single("Quest tracker", B.TrackerOn, function(v) B.SetTracker(v) end, "Our own tracker in place of Questie's and the game's. Drag its header to move it, click a quest to open it, Shift-click to drop it. With Questie installed it also says who to hand in to.")
    if B.LazyHere and B.LazyHere() then
        Single("Forever Lazy's tracker in place of ours", B.LazyTrackerChosen, function(v) B.SetLazyTracker(v) end, "Switches Forever Lazy's quest tracker on and puts ours away, with the game's and Questie's. Untick to get ours back.")
    end
    if _G.Polestar then
        Single("Polestar guide in place of our tracker", B.PolestarGuideChosen, function(v) B.SetPolestarGuide(v) end, "Puts our quest tracker away, and the game's and Questie's with it, so Polestar's guide window is the one that leads. Untick to get ours back.")
    end
    Single("Move game windows", B.MoveOn, function(v) B.SetMove(v) end, "Drag the character, quest, vendor and other game windows by their top edge; they stay there. Ctrl+mouse wheel on the top edge resizes one, right-click there puts it back.")
    Single("Buff reminder", B.BuffsOn, function(v) B.SetBuffs(v) end, "An icon when one of your own long buffs is running out or gone. Click to cast it again, right click to drop the reminder.")
end

local function Percent(v) return math.floor(v * 100 + 0.5) .. "%" end

-- the action bars have a page of their own: each bar is ticked on by itself, with how many buttons and how many to a row
function B.BuildBarsPage(page, Tip)
    local top = CreateFrame("Frame", nil, page)
    top:SetSize(1, 1); top:SetPoint("TOPLEFT", 6, -4)
    local head = Title(page, top, 0, "Action bars", "tick the ones you want; the key bindings are the game's own")
    local r = Row(page, head)
    Check(r, 0, "Use BoxerUI's action bars (/reload)", B.BarsOn, function(v) B.SetBars(v) end, "Our own action bars in place of the game's. They use the spells on your bars and your key bindings.", Tip)
    local prev = r
    for _, spec in ipairs(B.BARS) do
        local id = spec.id
        local row = Row(page, prev, 4)
        Check(row, 0, spec.name .. (spec.column and " (side)" or ""), function() return B.BarDB(id).show end, function(v) B.SetBar(id, "show", v); B.FeaturesRefresh() end,
            "Shows " .. spec.name .. ". The game calls it Action Bar " .. id .. ".", Tip)
        Step(row, 125, "Buttons", function() return B.BarDB(id).count or 12 end, function(v) B.SetBar(id, "count", v) end, 1, Tip, "How many buttons " .. spec.name .. " has.", 80)
        Step(row, 285, "Per row", function() return B.BarPerRow(spec) end, function(v) B.SetBar(id, "perRow", v) end, 1, Tip, "How many buttons to a row. 1 makes a column, 12 a single line.", 80)
        Step(row, 445, "Size", function() return B.BarScale(id) end, function(v) B.SetBar(id, "scale", v) end, 0.1, Tip, "How big " .. spec.name .. " is.", 80, Percent)
        local peek = {}
        for n = 1, 4 do
            local t = row.CreateTexture and row:CreateTexture(nil, "ARTWORK")
            if t then t:SetSize(20, 20); t:SetPoint("LEFT", 602 + (n - 1) * 23, 0); peek[n] = t end
        end
        updates[#updates + 1] = function()
            local at = 0
            for slot = spec.first, spec.first + 11 do
                local art = GetActionTexture and GetActionTexture(slot)
                if art and at < #peek then at = at + 1; peek[at]:SetTexture(art); peek[at]:Show() end
            end
            for n = at + 1, #peek do peek[n]:Hide() end
        end
        prev = row
    end
    local row = Row(page, prev, 10)
    local moving = false
    local move = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    move:SetSize(200, 22); move:SetPoint("LEFT", 0, 0); move:SetText("Move the bars")
    move:SetScript("OnClick", function()
        moving = not moving
        B.BarsLayout(moving)
        move:SetText(moving and "Done moving" or "Move the bars")
    end)
    Tip(move, "Move the bars", "Puts a handle over every bar that is showing: drag it where you want it, then click again.")
    local back = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    back:SetSize(200, 22); back:SetPoint("LEFT", move, "RIGHT", 8, 0); back:SetText("Put them back")
    back:SetScript("OnClick", function()
        for _, spec in ipairs(B.BARS) do B.BarDB(spec.id).pos = nil end
        B.UpdateBars()
    end)
    Tip(back, "Put them back", "Every bar goes back to its usual place: the bottom ones stacked, bars 4 and 5 at the right.")
    Step(row, 430, "All bars", function() return B.BarScale(1) end, function(v)
        for _, spec in ipairs(B.BARS) do B.SetBar(spec.id, "scale", v) end
        B.FeaturesRefresh()
    end, 0.1, Tip, "Sizes every bar together. While moving the bars, the mouse wheel over a bar sizes that one.", 90, Percent)
end

function B.FeaturesRefresh()
    for _, fn in ipairs(updates) do pcall(fn) end
end
