BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- BoxerUI's own features, a page of switches for each category down the side of the window, and the action bars' page.
-- (The modules, which are our other addons, have pages of their own.) The controls read and write the same settings the
-- slash commands do.
local ADDON, ns = ...
local B = ns.B

local updates = {}

local function Row(parent, prev, gap)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(26)
    r:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -(gap or 2))
    r:SetPoint("RIGHT", parent, "RIGHT", -6, 0)
    return r
end

-- which category is being built, and what is switched in each (for the counts down the side)
local cat, counted = "bars", {}
function B.CategoryCount(key)
    local list, on = counted[key], 0
    if not list then return nil end
    for _, get in ipairs(list) do local ok, v = pcall(get); if ok and v then on = on + 1 end end
    return on, #list
end

-- our switch (Popups.lua draws it), tied to a setting
local function Switch(row, get, set)
    local cb = CreateFrame("CheckButton", nil, row)
    cb:SetSize(36, 18)
    cb.boxerSkinned = true
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        B.FeaturesRefresh()      -- one switch can turn another off
    end)
    local Draw = B.SwitchSkin and B.SwitchSkin(cb, 36, 18)
    updates[#updates + 1] = function() cb:SetChecked(get() and true or false); if Draw then Draw() end end
    counted[cat] = counted[cat] or {}
    table.insert(counted[cat], get)
    return cb
end

-- a switch and its words on one line (the action bars' page)
local function Check(row, x, label, get, set, tip, Tip)
    local cb = Switch(row, get, set)
    cb:SetPoint("LEFT", x, 0)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", cb, "RIGHT", 8, 0)
    t:SetText(label)
    if B.Findable then B.Findable(label:gsub(" %(side%)$", ""), cat) end
    if tip and Tip then Tip(cb, label, tip) end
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

-- "Name: [ ] seconds": type a number, or step it with - and +
local function Typed(row, x, label, get, set, step, Tip, tip)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", x, 0); t:SetText(label)
    local box = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    box:SetSize(40, 22); box:SetPoint("LEFT", t, "RIGHT", 12, 0)
    box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
    local word = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    word:SetPoint("LEFT", box, "RIGHT", 6, 0); word:SetText("seconds")
    local down = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    down:SetSize(24, 22); down:SetText("-"); down:SetPoint("LEFT", word, "RIGHT", 10, 0)
    local up = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    up:SetSize(24, 22); up:SetText("+"); up:SetPoint("LEFT", down, "RIGHT", 3, 0)
    local function Show() box:SetText(tostring(get())); box:SetCursorPosition(0) end
    local function Keep() set(box:GetText()); Show() end
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", Keep)
    box:SetScript("OnEscapePressed", function(self) Show(); self:ClearFocus() end)
    down:SetScript("OnClick", function() set(get() - step); Show() end)
    up:SetScript("OnClick", function() set(get() + step); Show() end)
    if B.Findable then B.Findable(label, cat) end
    if Tip and tip then Tip(box, label, tip); Tip(down, label, tip); Tip(up, label, tip) end
    updates[#updates + 1] = Show
end

-- a heading over a group: its name in our colour, and a line running off to the right
local function Title(parent, prev, gap, label, note)
    local row = Row(parent, prev, gap)
    local c = BoxerUIAccent
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("LEFT", 2, 0)
    t:SetText(label)
    t:SetTextColor(c[1], c[2], c[3])
    local after = t
    if note then
        local n = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        n:SetPoint("LEFT", t, "RIGHT", 10, 0)
        n:SetText(note)
        after = n
    end
    if row.CreateTexture then
        local line = row:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1); line:SetColorTexture(c[1], c[2], c[3], 0.3)
        line:SetPoint("LEFT", after, "RIGHT", 10, 0); line:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    end
    return row
end

-- one setting: the switch, its name, and what it does written under it. "right" is room kept for buttons beside it.
local function Option(page, prev, label, desc, get, set, indent, right)
    indent, right = indent or 0, right or 0
    local row = Row(page, prev, 4)
    local wide = 630 - indent - right
    row:SetHeight(28 + 12 * math.max(1, math.ceil(#desc * 5.6 / wide)))
    local cb = Switch(row, get, set)
    cb:SetPoint("TOPLEFT", 8 + indent, -5)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOPLEFT", 56 + indent, -5); t:SetText(label)
    local d = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 56 + indent, -21); d:SetWidth(wide); d:SetJustifyH("LEFT"); d:SetJustifyV("TOP")
    d:SetText(desc)
    updates[#updates + 1] = function()
        local h = d.GetStringHeight and d:GetStringHeight()
        if type(h) == "number" and h > 0 then row:SetHeight(math.max(38, 27 + h)) end
    end
    if B.Findable then B.Findable((label:gsub(" |c.*$", "")), cat) end
    return row
end

local function Press(row, x, wide, label, run)
    local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    b:SetSize(wide, 22); b:SetPoint("LEFT", x, 0); b:SetText(label)
    b:SetScript("OnClick", run)
    return b
end

local function Percent(v) return math.floor(v * 100 + 0.5) .. "%" end

-- the categories down the side of the window
B.CATEGORIES = {
    { key = "panels", label = "Panels", icon = "INV_Misc_Note_01", about = "The glass panels along the bottom, the info bar, and how they fade and tuck." },
    { key = "map", label = "Minimap", icon = "INV_Misc_Map02", about = "Where the minimap lives and what is on it." },
    { key = "combat", label = "Combat", icon = "Ability_Warrior_SavageBlow", about = "Combat text, nameplates, button glows and the helpers for a fight." },
    { key = "timers", label = "Cooldowns & timers", icon = "INV_Misc_PocketWatch_01", about = "The cooldown timeline, boat and zeppelin times and flight paths." },
    { key = "tooltips", label = "Tooltips & screen", icon = "INV_Misc_Spyglass_02", about = "Tooltips, buffs, sparkle, game windows and the AFK screen." },
    { key = "quests", label = "Quests", icon = "INV_Misc_Note_02", about = "Which quest tracker leads." },
    { key = "social", label = "Social & mail", icon = "INV_Letter_15", about = "Mail, invites, duels, thanks and dog tags." },
    { key = "chores", label = "Chores", icon = "INV_Misc_Bag_08", about = "The things done for you at merchants." },
}

local PAGES = {}

function PAGES.panels(page, top, Tip)
    local r = Title(page, top, 0, "Bottom panels")
    r = Option(page, r, "Bottom panels", "The two glass panels along the bottom, where chat and the damage meter sit.", B.PanelsOn, function(v) B.SetPanels(v) end)
    r = Option(page, r, "Info bar", "A thin bar at the top or bottom of the screen. Right-click it to choose what it shows.", B.InfoOn, function(v) B.SetInfoBar(v) end)
    if B.SetBones then r = Option(page, r, "Bone Stash", "Errors are buried instead of thrown at your screen. A small counter shows when there are some: click to read them, right-click to empty, or type /bones.", B.BonesOn, function(v) B.SetBones(v) end) end
    r = Title(page, r, 12, "Lower right panel")
    r = Option(page, r, "Slide the lower right panel away", "The meter and map panel slides off the right edge. Take the mouse to that corner and it comes out. It is always out in a fight. The small tab on the panel overrides this: click it to pin the panel, and it fades instead.", B.RightTuckOn, function(v) B.SetRightTuck(v) end)
    r = Option(page, r, "Fade the lower right panel", "The meter and map panel stays put and goes faint until the mouse is on it or a fight starts. The small tab on the panel overrides this: unpin it, and the panel slides away instead.", B.RightDimOn, function(v) B.SetRightDim(v) end)
    r = Title(page, r, 12, "Screen dressing")
    r = Option(page, r, "Adventure journal", "Writes up your days and remembers who you played with. /boxer journal opens the book.", B.JournalOn, function(v) B.SetJournal(v) end)
    r = Option(page, r, "Ink my path on the world map", "A line of where you have walked, with a mark where things happened. Part of the journal.", B.PathsOn, function(v) B.SetPaths(v) end)
    r = Option(page, r, "Journal: count my whispers", "Notes on whose page you chatted, and on how many days. The words themselves are not kept.", B.TalkOn, function(v) B.SetTalk(v) end)
    r = Option(page, r, "Journal: pop-up for people I know", "A card when someone from your book comes into view. A foe also plays a warning sound.", B.PopupsOn, function(v) B.SetPopups(v) end)
    r = Option(page, r, "Journal: line on their tooltip", "What you have done together, and your note.", B.TipsOn, function(v) B.SetTips(v) end)
    r = Option(page, r, "Journal: paw stamps and keepsakes", "Paw prints on big days and pressed keepsakes for your first herb, fish and feather.", B.KeepsOn, function(v) B.SetKeeps(v) end)
    r = Option(page, r, "Campfire mode", "Stand a moment somewhere restful: warm edges, a little fire and what you did since you last rested.", B.CampfireOn, function(v) B.SetCampfire(v) end)
    r = Option(page, r, "Fancy loot window", "Stitched leather across the top, rows edged in quality colours, a shine on rares and an arrow on upgrades.", B.LootArtOn, function(v) B.SetLootArt(v) end)
    r = Option(page, r, "Low health: cracking glass", "Cracks creep in from the corners and thump like a heartbeat. The lower you drop, the further they crawl, and they pull back as you're healed. Never in the way of a click.", B.HealthArtOn, function(v) B.SetHealthArt(v) end)
    r = Option(page, r, "Low mana: rising bubbles", "Soft blue bubbles drift up the edges of your screen when your mana runs low. You feel it without looking at a bar, and they never catch a click.", B.ManaArtOn, function(v) B.SetManaArt(v) end)
    r = Title(page, r, 12, "Fading")
    local fw = Row(page, r, 4)
    Typed(fw, 8, "Panels fade after", B.FadeWait, B.SetFadeWait, 5, Tip, "How long the bottom panels and the quest tracker wait, with nothing going on, before they fade or dim. Type a number and press Enter. The chat text keeps its own timing.")
end

function PAGES.map(page, top, Tip)
    local r = Title(page, top, 0, "Where it lives")
    r = Option(page, r, "Minimap panel", "The minimap as a soft square in a panel in the upper right corner, with the zone, time, where you stand and its buttons. Off until you turn it on; turn it off and /reload for the round map.", B.MapPanelOn, function(v) B.SetMapPanel(v) end, 0, 200)
    Step(r, 510, "Size", B.MapSize, B.SetMapSize, 0.1, Tip, "How big the map and its panel are.", 80, Percent)
    r = Option(page, r, "Tuck the minimap panel away", "The panel slides off the right edge. Take the mouse to that corner and it comes out. Click the small tab to keep it out.", B.MapTuckOn, function(v) B.SetMapTuck(v) end, 24)
    r = Option(page, r, "Minimap as a tab on the lower right panel", "A Map tab on the lower right panel, in place of the map in the corner. Chosen, the panel stands taller with the map in it and does not fade; click the tab again for the meter.", B.MapLowOn, function(v) B.SetMapLow(v) end)
    r = Option(page, r, "Fade the map while you move or fight", "The corner map goes see-through while you run or fight. Point at it to bring it back.", B.MapFadeOn, function(v) B.SetMapFade(v) end)
    r = Title(page, r, 12, "What's on it")
    r = Option(page, r, "Zone map in the minimap panel  |cffff3333Beta|r", "Up close it is your minimap, tracking dots and all. Wheel out past its furthest for the zone's map, then the continent and the world. Drag to look around (it slides back to you), Ctrl+click for a waypoint, right-click for the nearest places.", B.ZoneMapOn, function(v) B.SetZoneMap(v) end)
    r = Option(page, r, "Places and zone levels on the zone map", "Flight masters, docks, rares and townsfolk in your zone (most need Questie), and each zone's level on the continent. Marks never sit on top of each other.", B.MapMarksOn, function(v) B.SetMapMarks(v) end, 24)
    Option(page, r, "Dungeon routes in place of the minimap", "With Forever Dungeon Routes installed: in a dungeon its route map, with bosses and floors, takes the minimap's place.", B.RoutesOn, function(v) B.SetMapRoutes(v) end)
end

function PAGES.combat(page, top, Tip)
    local r = Title(page, top, 0, "Combat text", "your damage and the heals on you (experimental)")
    r = Option(page, r, "Combat text", "Turns the numbers on. Move the two areas in layout mode.", B.CombatTextOn, function(v) B.SetCombatText(v) end, 0, 160)
    local test = Press(r, 540, 120, "Show samples", function() B.CombatTextTest() end)
    Tip(test, "Show samples", "Puts a few sample numbers in both areas so you can see how they look and move them.")
    local c2 = Row(page, r, 4)
    local STYLES = { "blizzard", "scroll", "pop", "fountain" }
    local styleBtn = Press(c2, 56, 200, "")
    local function StyleText() styleBtn:SetText("Movement: " .. tostring(B.CombatTextDB().style)) end
    styleBtn:SetScript("OnClick", function()
        local cur = B.CombatTextDB().style
        for i, s in ipairs(STYLES) do if s == cur then B.CombatTextSet("style", STYLES[i % #STYLES + 1]); break end end
        StyleText()
    end)
    Tip(styleBtn, "Movement", "How the numbers move: blizzard (like the game's own, rising off what you hit), or in the Out area: scroll, pop or fountain.")
    updates[#updates + 1] = StyleText
    Step(c2, 280, "Size", function() return B.CombatTextDB().size end, function(v) B.CombatTextSet("size", v) end, 2, Tip, "How big the numbers are.")
    r = Option(page, c2, "Only my damage, and heals on me", "Alone, your damage shows in our style. In a group it shows as the game's own numbers, the only ones it knows are yours. Turn off to see everything that hits your target, and you, in our styles.", function() return B.CombatTextDB().mine end, function(v) B.CombatTextSet("mine", v) end, 24)
    r = Option(page, r, "Healing", "Show heals on you (with Only mine off, heals you do too).", function() return B.CombatTextDB().heals end, function(v) B.CombatTextSet("heals", v) end, 24)
    r = Option(page, r, "Numbers on me", "The In area: heals on you (with Only mine off, what hits you too).", function() return B.CombatTextDB().incoming end, function(v) B.CombatTextSet("incoming", v) end, 24)
    r = Option(page, r, "Also show hits on enemy nameplates", "Out numbers also show for enemies you are not targeting, from their nameplates.", function() return B.CombatTextDB().nameplates end, function(v) B.CombatTextSet("nameplates", v) end, 24)
    r = Title(page, r, 12, "In a fight")
    r = Option(page, r, "Nameplates (experimental, /reload)", "Slim glass nameplates for enemies, with threat colours and cast bars.", B.PlatesOn, function(v) B.SetPlates(v) end)
    r = Option(page, r, "Threat glow on enemy nameplates", "For tanks: in a fight each enemy plate glows by threat, above and beside its health bar so the cast bar stays clear. Also /boxer glow.", B.GlowOn, function(v) B.SetGlow(v) end)
    r = Option(page, r, "Button glows", "Our bars' buttons shine: gold for a proc, teal for your buff running out, orange for an old spell rank, red for a restock item running low.", B.GlowsOn, function(v) B.SetGlows(v) end)
    r = Option(page, r, "Proc alerts", "The game's spell alert art flashes round you when a proc goes off, and ready abilities glow. Choose alerts sets the size, sound, timers and which ones show.", B.AlertsOn, function(v) B.SetAlerts(v) end, 0, 130)
    if B.AlertWindow then Press(r, 520, 110, "Choose alerts", function() B.AlertWindow() end) end
    r = Option(page, r, "Buff reminder", "An icon when one of your own long buffs is running out or gone. Click to cast it again, right click to drop the reminder.", B.BuffsOn, function(v) B.SetBuffs(v) end)
    r = Option(page, r, "Old spell rank check", "Tells you when a button holds a lower rank than you know, and offers to swap in the best one.", B.RanksOn, function(v) B.SetRanks(v) end)
    r = Option(page, r, "Sheep timer (mage)", "A small bar while your Polymorph holds, with a warning and a sound ten seconds before it ends. Drag it where you like.", B.SheepOn, function(v) B.SetSheep(v) end)
    r = Option(page, r, "Tell the party if it breaks", "Says in party chat what damage broke your sheep and who had it targeted. The game does not tell addons who did it.", B.SheepCallOn, function(v) B.SetSheepCall(v) end, 24)
    r = Option(page, r, "Sleeping bag bar", "While you nap in your Cozy Sleeping Bag, a little boxer counts your three cups of Well-Rested. Drag it where you like.", B.SleepOn, function(v) B.SetSleepBar(v) end)
    r = Option(page, r, "Dungeon window", "A small window while you are in a dungeon: time, gold, XP, deaths and each boss's face, ticked as they fall. Drag it where you like.", B.DungeonWindowOn, function(v) B.SetDungeonWindow(v) end)end

function PAGES.timers(page, top, Tip)
    local r = Title(page, top, 0, "Cooldown timeline", "a strip where your spell cooldowns slide toward Ready")
    r = Option(page, r, "Cooldown timeline", "Shows the strip. Shift-drag it to move it, or use layout mode.", B.CooldownsOn, function(v) B.SetCooldowns(v) end)
    r = Option(page, r, "Ride the XP bar (takes no extra room)", "The icons slide along BoxerUI's XP bar. Turn off for a loose strip you can drag anywhere.", function() return B.CooldownsDB().dock ~= false end, function(v) B.CooldownsSet("dock", v) end, 24)
    r = Option(page, r, "Play a sound when a spell is ready", "A short sound as each cooldown finishes.", function() return B.CooldownsDB().sound end, function(v) B.CooldownsSet("sound", v) end, 24)
    r = Option(page, r, "Show long cooldowns too", "Spells with a cooldown over fifteen minutes are left off the line. Turn this on to see them as well.", function() return B.CooldownsDB().long == true end, function(v) B.CooldownsSet("long", v) end, 24)
    local o = Row(page, r, 4)
    Step(o, 56, "Width", function() return B.CooldownsDB().width end, function(v) B.CooldownsSet("width", v) end, 40, Tip, "How long the strip is.")
    Step(o, 280, "Icon size", function() return B.CooldownsDB().size end, function(v) B.CooldownsSet("size", v) end, 2, Tip, "How big each spell icon is.")
    r = Title(page, o, 12, "Travel")
    r = Option(page, r, "Dock timer", "A pop-up near a boat or zeppelin dock that says when the next one arrives.", B.TransportOn, function(v) B.SetTransport(v) end)
    Option(page, r, "Flight path alert", "Says when your zone has a flight path you haven't learned, with a button that puts it on your compass. Open a flight master's map once on each continent so I know what you have.", B.FlightAlertOn, function(v) B.SetFlightAlert(v) end)
end

function PAGES.tooltips(page, top)
    local r = Title(page, top, 0, "Tooltips")
    r = Option(page, r, "Tooltip on the mouse", "Tooltips follow your mouse. Turn off to have them where the game puts them.", function() return B.TooltipWhere() == "mouse" end, function(v) B.SetTooltipWhere(v and "mouse" or nil) end)
    r = Option(page, r, "Tooltip at my own spot", "Tooltips show at a spot you pick. Turning it on puts up a box: drag it where you want them.", function() return B.TooltipWhere() == "spot" end, function(v) B.SetTooltipWhere(v and "spot" or nil) end, 0, 160)
    Press(r, 540, 130, "Move the spot", function() B.TooltipMoveSpot(); B.SetTooltipWhere("spot"); B.FeaturesRefresh() end)
    r = Option(page, r, "Always compare items with what you wear", "Off, the comparison shows only while you hold Shift. On, it shows whenever you hover an item.", B.CompareAlways, function(v) B.SetCompare(v) end)
    r = Option(page, r, "Show who they are targeting", "A line in the tooltip of a player or creature saying who it has targeted.", B.TargetLineOn, function(v) B.SetTargetLine(v) end)
    r = Title(page, r, 12, "Screen")
    r = Option(page, r, "Zoom the camera out farther", "Lets the mouse wheel pull the camera back further than usual. Turning it off puts your old setting back.", B.FarZoomOn, function(v) B.SetFarZoom(v) end)
    r = Option(page, r, "Hide the red error messages", "No more \"Not enough mana\" or \"Too far away\" across the middle of the screen.", B.HideErrorsOn, function(v) B.SetHideErrors(v) end)
    r = Option(page, r, "Hide the game's buffs", "Puts the buff icons by the minimap out of sight. Debuffs stay. While they are hidden you cannot right-click one to cancel it.", B.GameBuffsHidden, function(v) B.SetGameBuffsHidden(v) end)
    r = Option(page, r, "Herb, ore and quest sparkle", "Herbs and ore veins glitter as you come near, and quest things on the ground get the game's loot glow. It changes a few game settings while on, and puts them back when off.", B.SparkleOn, function(v) B.SetSparkle(v) end)
    r = Option(page, r, "Move game windows", "Drag the character, quest, vendor and other game windows by their top edge; they stay there. Ctrl+mouse wheel on the top edge resizes one, right-click there puts it back.", B.MoveOn, function(v) B.SetMove(v) end)
    local rolls = Row(page, r, 4)
    Press(rolls, 8, 180, "Place loot rolls", function() B.PlaceLootRolls() end)
    local say = rolls:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    say:SetPoint("LEFT", 198, 0); say:SetText("Where the need / greed boxes show up. Also /boxer loot.")
    r = rolls
    Option(page, r, "AFK screen", "When you go away, the screen dims and a boxer curls up asleep with your name, how long you've been gone and how many whispers came in. Move or click to wake up.", B.AfkOn, function(v) B.SetAfk(v) end)
end

function PAGES.quests(page, top)
    local r = Title(page, top, 0, "Talking to quest givers")
    r = Option(page, r, "Accept quests automatically", "Takes the quests offered when you talk to a quest giver. Hold Shift to read them and accept by hand.", B.AcceptOn, function(v) B.SetAccept(v) end)
    r = Option(page, r, "Mark the reward worth the most", "A gold coin on the quest reward choice that a vendor pays most for. You still pick.", B.BestRewardOn, function(v) B.SetBestReward(v) end)
    r = Title(page, r, 12, "Quest tracker")
    r = Option(page, r, "Quest tracker", "Our own tracker in place of Questie's and the game's. Drag its header to move it, click a quest to open it, Shift-click to drop it. With Questie installed it also says who to hand in to.", B.TrackerOn, function(v) B.SetTracker(v) end)
    if B.LazyHere and B.LazyHere() then
        r = Option(page, r, "Forever Lazy's tracker in place of ours", "Switches Forever Lazy's quest tracker on and puts ours away, with the game's and Questie's. Turn off to get ours back.", B.LazyTrackerChosen, function(v) B.SetLazyTracker(v) end)
    end
    if _G.Polestar then
        Option(page, r, "Polestar guide in place of our tracker", "Puts our quest tracker away, and the game's and Questie's with it, so Polestar's guide window is the one that leads. Turn off to get ours back.", B.PolestarGuideChosen, function(v) B.SetPolestarGuide(v) end)
    end
end

function PAGES.social(page, top, Tip)
    local r = Title(page, top, 0, "Mail")
    r = Option(page, r, "Mail helper", "Beside the Send tab: your characters and trusted names, one click to fill in. Shift, Ctrl or Alt + right-click an item to attach all its stacks, all of its kind, or its kind without it. Gold alone names its own subject.", B.MailOn, function(v) B.SetMail(v) end)
    r = Option(page, r, "Ask before mailing someone new", "A name that is not one of your characters, a friend or trusted has to be confirmed before Send works.", B.MailAsks, function(v) B.SetMailAsks(v) end, 24)
    r = Title(page, r, 12, "Other players")
    r = Option(page, r, "Auto-accept group invites from friends", "Says yes for you when someone on your friends list, in-game or Battle.net, invites you to a group.", B.InviteFriendsOn, function(v) B.SetInviteFriends(v) end)
    r = Option(page, r, "Auto-accept group invites from guildmates", "Says yes for you when someone in your guild invites you to a group.", B.InviteGuildOn, function(v) B.SetInviteGuild(v) end)
    r = Option(page, r, "Decline duels", "Says no to every duel for you.", B.DuelsOn, function(v) B.SetNoDuels(v) end)
    r = Option(page, r, "Thank players who buff you", "An emote at a player outside your group who gives you a buff lasting over two minutes. Not in combat, and once every five minutes to the same player. Stays quiet while OneForAll is on.", B.ThanksOn, function(v) B.SetThanks(v) end, 0, 200)
    Step(r, 510, "Emote", B.ThanksEmote, B.SetThanksEmote, 1, Tip, "Which emote they get.", 80, B.ThanksWord)
    r = Title(page, r, 12, "Bragging")
    r = Option(page, r, "Dog tag popups", "Silly badges for things like falling to your death or fishing. A tag pops up with a woof when you earn it, and the newest shows on your level-up card.", B.TagPopupOn, function(v) B.SetTagPopup(v) end, 0, 160)
    Press(r, 540, 130, "Show my tags", function() B.ShowTags() end)
end

-- the bag helpers' list of quest items whose quests are all done
function B.ShowLeftovers()
    local bags = ns.mods and ns.mods.Bagtastic and ns.mods.Bagtastic.addon
    if bags and bags.ShowLeftovers then bags.ShowLeftovers()
    elseif B.Print then B.Print("my bags are not the ones in charge here: try /lazy leftover or /bt leftover") end
end

function PAGES.chores(page, top)
    local r = Title(page, top, 0, "At merchants")
    r = Option(page, r, "Repair at merchants", "Repairs everything with your own gold when a merchant can. Hold Shift as you open them to skip it.", B.RepairOn, function(v) B.SetRepair(v) end)
    r = Option(page, r, "Restock", "Buys what you have run low on. To add one, pick the item up and click the dog on the strip.", B.RestockOn, function(v) B.SetRestock(v) end)
    r = Option(page, r, "Warn when gear is nearly broken", "A popup when a piece of your gear is down to 20% durability. It waits until a fight is over.", B.WearOn, function(v) B.SetWear(v) end)
    r = Title(page, r, 12, "In my bags")
    local row = Row(page, r, 4)
    Press(row, 8, 180, "Leftover quest items", function() B.ShowLeftovers() end)
    local d = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("LEFT", 198, 0); d:SetText("Quest items whose quests are all done. Also /boxer leftover.")
    r = Title(page, row, 12, "Talking")
    Option(page, r, "Skip the chat at vendors and trainers", "Opens the vendor, banker, trainer or flight map at once when that is all they have to say. Hold Shift to hear them out.", B.SkipTalkOn, function(v) B.SetSkipTalk(v) end)
end

function B.BuildCategory(key, page, Tip)
    local top = CreateFrame("Frame", nil, page)
    top:SetSize(1, 1); top:SetPoint("TOPLEFT", 4, -2)
    cat = key
    if PAGES[key] then PAGES[key](page, top, Tip) end
    cat = "bars"
    B.FeaturesRefresh()
end

-- the action bars have a page of their own: each bar is switched on by itself, with how many buttons and how many to a row
function B.BuildBarsPage(page, Tip)
    cat = "bars"
    local top = CreateFrame("Frame", nil, page)
    top:SetSize(1, 1); top:SetPoint("TOPLEFT", 4, -2)
    local head = Title(page, top, 0, "Action bars", "switch on the ones you want; the key bindings are the game's own")
    local r = Row(page, head)
    Check(r, 0, "Use BoxerUI's action bars (/reload)", B.BarsOn, function(v) B.SetBars(v) end, "Our own action bars in place of the game's. They use the spells on your bars and your key bindings.", Tip)
    local prev = r
    for _, spec in ipairs(B.BARS) do
        local id = spec.id
        local row = Row(page, prev, 4)
        Check(row, 0, spec.name .. (spec.column and " (side)" or ""), function() return B.BarDB(id).show end, function(v) B.SetBar(id, "show", v) end,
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
    local imp = Row(page, row, 4)
    local impBtn = Press(imp, 0, 260, "Bring in my Dominos bar layout", function() B.ImportDominos() end)
    Tip(impBtn, "Bring in my Dominos bar layout", "Copies where Dominos had your bars, how many buttons and how many to a row. Dominos has to be switched on for this character for one /reload for its settings to be there; switch it off afterwards.")
end

function B.FeaturesRefresh()
    for _, fn in ipairs(updates) do pcall(fn) end
    if B.CountsRefresh then B.CountsRefresh() end
end
