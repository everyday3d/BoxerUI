-- The cards of the tour and of the screen setup (Welcome.lua draws them). Every switch and choice reads and writes a real
-- setting. A card or a row carries "since", the version it came in with: after an update the tour shows only those.
-- To tell people about something new, add a card or a row here with since = the version it ships in.
local ADDON, ns = ...
local B = ns.B

local function Mod(name) local m = ns.mods and ns.mods[name]; return m and m.addon end
local function Pill() local m = ns.mods and ns.mods.PillboxUF; return m and m.F end
local function DB() return B.DB() end
local function Named(...)
    for _, n in ipairs({ ... }) do
        local f = _G[n]
        if f and f.IsShown and f:IsShown() then return f end
    end
end
local function Class() local ok, _, c = pcall(UnitClass, "player"); return ok and c or nil end

-- one switch: its words, how to read it, how to set it, and anything else about it (has, since, reload)
local function Row(label, get, set, more)
    local r = more or {}
    r.label, r.get, r.set = label, get, set
    return r
end
-- a setting of BoxerUI's own that is on unless it says false
local function Plain(label, key, more) return Row(label, function() return DB()[key] ~= false end, function(v) DB()[key] = v end, more) end
-- a function of BoxerUI's: B.SomethingOn and B.SetSomething
local function Own(label, get, set, more)
    more = more or {}
    more.has = more.has or function() return B[get] ~= nil and B[set] ~= nil end
    return Row(label, function() return B[get]() end, function(v) B[set](v) end, more)
end
-- a part that is switched on and off as a whole: takes a reload
local function Part(label, key, more)
    more = more or {}
    more.reload = true
    more.has = more.has or function() return B.SetEmbedded ~= nil and (not B.ClassOK or B.ClassOK(key)) end
    return Row(label, function() return B.EmbedOn(key) end, function(v) B.SetEmbedded(key, v) end, more)
end
-- a setting of the unit frames
local function Frames(label, key, more)
    more = more or {}
    more.has = function() return Pill() ~= nil end
    return Row(label, function() return Pill().DB()[key] == true end,
        function(v) local F = Pill(); F.DB()[key] = v; if F.Apply then F.Apply() end end, more)
end
-- a setting of a built-in part that keeps its own list of settings
local function Kept(name, label, get, set, more)
    more = more or {}
    more.has = function() local a = Mod(name); return a ~= nil and a.GetDB ~= nil and a.GetDB() ~= nil end
    return Row(label, function() return get(Mod(name).GetDB()) end, function(v) set(Mod(name).GetDB(), v, Mod(name)) end, more)
end

local function Bar(id, on) if B.SetBar then B.SetBar(id, "show", on) end end
local function Shown(id) return B.BarDB and B.BarDB(id).show and true or false end

local function MapAt()
    if B.MapLowOn and B.MapLowOn() then return 2 end
    if B.MapPanelOn and B.MapPanelOn() then return 3 end
    return 1
end
local function PutMap(i)
    -- only what changes; the round map comes back from the corner panel after a reload
    if B.SetMapPanel and B.MapPanelOn() ~= (i == 3) then
        B.SetMapPanel(i == 3)
        if i ~= 3 and B.TourReload then B.TourReload() end
    end
    if B.SetMapLow and B.MapLowOn() ~= (i == 2) then B.SetMapLow(i == 2) end
end

local function InfoAt(bottom)
    B.InfoDB().bottom = bottom
    B.SetInfoBar(B.InfoOn())
end

B.TOUR = {
    { key = "walk", title = "Which walk?", line = "How far are we going?", art = "walk", short = true,
      where = "Always here: /boxer welcome, or the Tour button in the BoxerUI window." },
    { key = "newtour", title = "A new walk", line = "I learned to flip switches!", since = "1.27.0", short = true,
      where = "Screen setup: /boxer quicksetup. The tour: /boxer welcome.",
      rows = { Plain("Show what's new after updates", "newsTour") }, show = { "Set up screen", function() B.QuickSetup() end } },
    { key = "chat", title = "The chat panel", line = "This is where people bark.", short = true, move = true,
      where = "BoxerUI window > Panels, and Add-ons > Chat.",
      target = function() return Named("BoxerUILeftPanel") end,
      rows = { Own("Glass bottom panels", "PanelsOn", "SetPanels"),
               Kept("Gabby", "Hide chat when quiet", function(d) return d.chatHideIdle ~= false end,
                    function(d, v) d.chatHideIdle = v and true or false end),
               Part("Whispers in Heyo", "heyo") } },
    { key = "meter", title = "The meter", line = "Who bit the hardest?", short = true, move = true,
      where = "Right panel, and BoxerUI window > Combat.",
      target = function() return Named("BoxerUIRightStrip", "BoxerUIRightPanel") end,
      rows = { Kept("Deepster", "Damage meter", function(d) return d.meterOn == true end,
                    function(d, v, a) if a.MeterSet then a.MeterSet(v) else d.meterOn = v end end),
               Kept("Deepster", "Live bars while you fight", function(d) return d.meterLive ~= false end,
                    function(d, v, a) d.meterLive = v; if not v and a.MeterLiveOff then a.MeterLiveOff() end end),
               Own("Scrolling combat text", "CombatTextOn", "SetCombatText") } },
    { key = "threat", title = "Who has its attention?", line = "I can count the growls.", since = "1.33.0", short = true, move = false,
      where = "The threat icon on the bottom right window, or /boxer threat.",
      target = function() return Named("BoxerUIThreat", "BoxerUIThreatButton") end,
      rows = { Row("Threat list open", function() return B.ThreatShown() and true or false end, function(v) B.ThreatShow(v) end,
                   { has = function() return B.ThreatShow ~= nil and B.ThreatShown ~= nil end }),
               Plain("Warning sound before you pull", "threatSound", { has = function() return B.ThreatShow ~= nil end }) } },
    { key = "alerts", title = "When something goes off", line = "I bark when you proc!", since = "1.36.0", short = true, move = false,
      where = "Choose which ones: /boxer alerts, or Settings > Combat.",
      rows = { Own("Proc alerts round you", "AlertsOn", "SetAlerts"),
               Row("Chime when one appears", function() return B.AlertSwitch("alertSound") end, function(v) B.AlertSet("alertSound", v) end,
                   { has = function() return B.AlertSwitch ~= nil end }),
               Row("Picture shrinks as time runs out", function() return B.AlertSwitch("alertDrain") end, function(v) B.AlertSet("alertDrain", v) end,
                   { has = function() return B.AlertSwitch ~= nil end }),
               Row("Ready abilities glow", function() return B.AlertSwitch("alertGlows") end, function(v) B.AlertSet("alertGlows", v) end,
                   { has = function() return B.AlertSwitch ~= nil end }) },
      show = { "Choose alerts", function()
          if _G.BoxerUIWelcome then _G.BoxerUIWelcome:Hide() end        -- the tour stands over the window
          if B.AlertWindow then B.AlertWindow() end end } },
    { key = "friends", title = "Your pack", line = "All my friends, sorted!", since = "1.36.0", short = true, move = false,
      where = "Your social key or /boxer friends. Who, Guild, Ignore and Raid are the tabs under it; looks are in Options.",
      rows = { Row("The social key opens it", function() return B.FriendsData().key ~= false end,
                   function(v) B.FriendsData().key = v and true or false; B.FriendsBindKey() end, { has = function() return B.FriendsData ~= nil end }),
               Row("Streamer mode: hide real names", function() return B.FriendsData().streamer == true end,
                   function(v) B.FriendsData().streamer = v or nil; B.FriendsDraw() end, { has = function() return B.FriendsData ~= nil end }),
               Row("Compact rows", function() return B.FriendsData().compact == true end,
                   function(v) B.FriendsData().compact = v or nil; B.FriendsDraw() end, { has = function() return B.FriendsData ~= nil end }),
               Row("Group friends by their tags", function() return B.FriendsData().byTag == true end,
                   function(v) B.FriendsData().byTag = v or nil; B.FriendsDraw() end, { has = function() return B.FriendsData ~= nil end }) },
      show = { "Open friends", function()
          if _G.BoxerUIWelcome then _G.BoxerUIWelcome:Hide() end
          if B.Friends then B.Friends() end end } },
    { key = "guild", title = "The whole pack", line = "Roll call!", since = "1.37.0", short = true, move = false,
      where = "Your guild key, or the Guild tab under the friends window.",
      rows = { Row("The guild key opens it", function() return B.FriendsData().guildKey ~= false end,
                   function(v) B.FriendsData().guildKey = v and true or false; B.GuildBindKey() end, { has = function() return B.GuildBindKey ~= nil end }),
               Row("Tell guild mates my professions", function() return B.FriendsData().guildShare ~= false end,
                   function(v) B.FriendsData().guildShare = v and true or false end, { has = function() return B.GuildOpen ~= nil end }) },
      show = { "Open guild", function()
          if _G.BoxerUIWelcome then _G.BoxerUIWelcome:Hide() end
          if B.GuildOpen then B.GuildOpen() end end } },
    { key = "mapmates", title = "Lost pups", line = "I can find them!", since = "1.37.0", short = true, move = false,
      where = "The lower right map tab: arrows on its edge point at pack members too far away to show.",
      rows = {} },
    { key = "frames", title = "Your frames", line = "That's your handsome face.", short = true, move = true,
      where = "BoxerUI window > Add-ons > Unit frames.",
      target = function() return Named("PillboxUF_playerFrame") end,
      rows = { Part("BoxerUI unit frames", "pillbox"), Frames("Experience ring", "playerXPRing"),
               Frames("Buffs by your frame", "playerBuffs"), Own("Hide the game's buffs", "GameBuffsHidden", "SetGameBuffsHidden") } },
    { key = "bars", title = "Action bars", line = "Buttons! Paws too big.", short = true, move = true,
      where = "BoxerUI window > Settings > Action bars.",
      target = function() return Named("BoxerUIBar1", "BoxerUIXPBar") end,
      picks = { names = { "One row", "Two rows", "Sides too" },
        get = function() if Shown(4) or Shown(5) then return 3 end return Shown(2) and 2 or 1 end,
        set = function(i) Bar(1, true); Bar(2, i >= 2); Bar(4, i == 3); Bar(5, i == 3) end },
      rows = { Own("BoxerUI action bars", "BarsOn", "SetBars", { reload = true }),
               Own("Experience bar", "XPOn", "SetXP"), Own("Button glows", "GlowsOn", "SetGlows"), Own("Proc alerts", "AlertsOn", "SetAlerts") } },
    { key = "casts", title = "Cast bars and effects", line = "Ooh, sparks.",
      where = "Add-ons > Unit frames, and Settings > Panels.",
      rows = { Frames("Your cast bar", "playerCast"), Frames("Your target's cast bar", "targetCast"),
               Own("Cracked glass when hurt", "HealthArtOn", "SetHealthArt"),
               Own("Bubbles when mana is low", "ManaArtOn", "SetManaArt") } },
    { key = "colour", title = "What colour?", line = "Pick a gem, reload once.", art = "gems",
      where = "BoxerUI window > Theme." },
    { key = "map", title = "Where does the map go?", line = "Pick a spot. I will guard it.", art = "map", short = true, move = true,
      where = "BoxerUI window > Settings > Minimap.",
      target = function() return Named("BoxerUIMapPanel", "Minimap") end,
      picks = { names = { "Top corner", "Lower right", "Corner panel" }, get = MapAt, set = PutMap },
      rows = { Own("Zone map in the panel", "ZoneMapOn", "SetZoneMap"), Own("Fade it while you move", "MapFadeOn", "SetMapFade") } },
    { key = "quests", title = "The quest list", line = "Walkies list, your way.", short = true, move = true,
      where = "BoxerUI window > Settings > Quests.",
      target = function() return Named("BoxerUITracker", "BoxerUITrackerTab", "Questie_BaseFrame") end,
      picks = { names = { "BoxerUI's", "Forever Lazy's" }, has = function() return B.LazyHere and B.LazyHere() end,
        get = function() return B.LazyTrackerChosen() and 2 or 1 end, set = function(i) B.SetLazyTracker(i == 2) end },
      rows = { Own("Our quest tracker", "TrackerOn", "SetTracker"), Own("Accept quests for you", "AcceptOn", "SetAccept"),
               Own("Mark the best reward", "BestRewardOn", "SetBestReward") } },
    { key = "tooltips", title = "Tooltips", line = "Where should they pop up?",
      where = "BoxerUI window > Settings > Tooltips & screen.",
      picks = { names = { "By the mouse", "Game corner", "My own spot" },
        get = function() local w = B.TooltipWhere(); return w == "mouse" and 1 or w == "spot" and 3 or 2 end,
        set = function(i)
            if i == 3 then if B.TooltipMoveSpot then B.TooltipMoveSpot() end; B.SetTooltipWhere("spot")
            else B.SetTooltipWhere(i == 1 and "mouse" or nil) end
        end },
      rows = { Own("Always compare with worn gear", "CompareAlways", "SetCompare"),
               Own("Show who they are targeting", "TargetLineOn", "SetTargetLine") } },
    { key = "info", title = "Info bar and timers", line = "I hear the boat first.",
      where = "Settings > Panels, and Cooldowns & timers.",
      picks = { names = { "Bottom", "Top" }, has = function() return B.InfoDB ~= nil end,
        get = function() return B.InfoDB().bottom and 1 or 2 end, set = function(i) InfoAt(i == 1) end },
      rows = { Own("Info bar", "InfoOn", "SetInfoBar"), Own("Boat and zeppelin timer", "TransportOn", "SetTransport"),
               Own("Flight path alert", "FlightAlertOn", "SetFlightAlert") } },
    { key = "drawer", title = "Your class drawer", line = "A secret drawer!", move = true,
      has = function() local c = Class(); return c == "PALADIN" or c == "SHAMAN" end,
      where = "The handle on the left edge.",
      target = function() return Named("ForeverLazyBlessings_Panel", "LazyShaman_Shaman", "ForeverLazyBlessings_PanelTab", "LazyShaman_ShamanTab") end,
      rows = { Part("Blessings drawer", "pallyative", { has = function() return Class() == "PALADIN" end }),
               Part("Totem and buff drawer", "lazyshaman", { has = function() return Class() == "SHAMAN" end }) } },
    { key = "bags", title = "Bags and bank", line = "I sniffed every pocket.", short = true,
      where = "BoxerUI window > Add-ons > Bags.",
      rows = { Kept("Bagtastic", "Our bag window", function(d) return d.bagsReplace == true end,
                    function(d, v, a) d.bagsReplace = v or nil; if a.BagSyncWrappers then a.BagSyncWrappers(true) end end),
               Kept("Bagtastic", "Sell grey junk", function(d) return d.sellGray ~= false end, function(d, v) d.sellGray = v end),
               Kept("Bagtastic", "Satchel when bags are full", function(d) return d.tossPrompt == true end,
                    function(d, v) d.tossPrompt = v or nil end, { since = "1.26.0" }),
               Kept("Bagtastic", "Bank bag slots", function(d) return d.bankSlots ~= false end,
                    function(d, v) if v then d.bankSlots = nil else d.bankSlots = false end end) } },
    { key = "loot", title = "Loot and ledger", line = "Fetch!", since = "1.26.0", move = false,
      where = "/boxer ledger, and Alike Items and Leftovers on your bank window.",
      rows = { Own("Our loot window", "LootArtOn", "SetLootArt"),
               Kept("Bagtastic", "Faster auto loot", function(d) return d.fastLoot == true end, function(d, v) d.fastLoot = v or nil end) },
      show = { "Show ledger", function() if B.Ledger then B.Ledger() end end } },
    { key = "journal", title = "Your adventure journal", line = "I wrote it all down!", since = "1.38.0",
      where = "/boxer journal. /boxer journal add keeps the player you have targeted.",
      rows = { Own("Keep a journal", "JournalOn", "SetJournal"), Own("Ink my path on the map", "PathsOn", "SetPaths"),
               Own("Campfire mode", "CampfireOn", "SetCampfire") },
      show = { "Open the book", function() if B.Journal then B.Journal() end end } },
    { key = "folks", title = "Friends you meet", line = "I never forget a smell.", since = "1.38.0",
      where = "/boxer journal, the People and Nearby tabs. /boxer journal friend or foe marks your target.",
      rows = { Own("Pop-up when I see someone I know", "PopupsOn", "SetPopups"), Own("Add them to their tooltip", "TipsOn", "SetTips"),
               Own("Count the days we whisper", "TalkOn", "SetTalk"),
               Own("Paw stamps and keepsakes", "KeepsOn", "SetKeeps") },
      show = { "Open the book", function() if B.Journal then B.Journal() end end } },
    { key = "snaps", title = "Holiday snaps", line = "Say cheese!", since = "1.39.0", short = true, move = false,
      where = "/boxer journal, the Keepsakes tab: a photo of each place you've been.",
      rows = { Own("Keepsakes and Polaroids", "KeepsOn", "SetKeeps") },
      show = { "Open the book", function() if B.Journal then B.Journal() end end } },
    { key = "coats", title = "New coats for your bags", line = "I tried them all on!", since = "1.39.1", short = true, move = false,
      where = "Open your bags, then the \"...\" button: Bag look steps through glass, leather, tackle box and strongbox.",
      rows = {} },
    { key = "death", title = "If you keel over", art = "tomb", since = "1.26.0",
      where = "/boxer tombstone. Spirit healers are on your maps.",
      rows = { Plain("Tombstone when you die", "deathArt") },
      show = { "Show me", function() if B.DeathPreview then B.DeathPreview() end end } },
    { key = "rares", title = "Quests and rares", line = "Good find!", since = "1.26.0",
      where = "/boxer stamp and /boxer wanted.",
      rows = { Plain("Paw stamp on hand-ins", "questStamp"), Plain("Wanted poster for rares", "wanted") },
      show = { "Show me", function() if B.StampCommand then B.StampCommand("") end; if B.WantedCommand then B.WantedCommand("") end end } },
    { key = "nap", title = "Nap time", line = "I keep your spot warm.",
      where = "/boxer afk.",
      rows = { Own("Nap screen when you are away", "AfkOn", "SetAfk"),
               Kept("BoxerExtras", "Level up card", function(d) return d.levelCard ~= false end, function(d, v) d.levelCard = v end) },
      show = { "Show me", function() if B.AfkCommand then B.AfkCommand("") end end } },
    { key = "yes", title = "Saying yes for you", line = "Friends? I LOVE friends.",
      where = "BoxerUI window > Settings > Social & mail.",
      rows = { Own("Say yes to friends", "InviteFriendsOn", "SetInviteFriends"),
               Own("Say yes to guildmates", "InviteGuildOn", "SetInviteGuild"),
               Own("Say no to duels", "DuelsOn", "SetNoDuels") } },
    { key = "tags", title = "Dog tags", line = "Yours say sillier things.",
      where = "/boxer tags.",
      rows = { Own("Tags pop up", "TagPopupOn", "SetTagPopup") },
      show = { "Show my tags", function()
          if not B.ShowTags then return end
          B.ShowTags()
          local f = _G.BoxerUITags          -- in front of the tour card
          if f then f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetFrameLevel(200) end
      end } },
    { key = "moving", title = "Move anything", line = "Grab it. Drag it. Good.", move = true,
      where = "/boxer layout.",
      rows = { Row("Unlock everything to drag", function() return DB().layout == true end, function(v) B.SetLayout(v) end),
               Own("Drag the game's windows too", "MoveOn", "SetMove") } },
    { key = "fading", title = "Quiet panels", line = "Shh. The panels are napping.", move = true,
      where = "BoxerUI window > Settings > Panels.",
      rows = { Plain("Panels fade when quiet", "panelFade"), Own("Lower right slides away", "RightTuckOn", "SetRightTuck"),
               Own("Lower right goes faint", "RightDimOn", "SetRightDim") } },
    { key = "buttons", title = "Minimap buttons", line = "All in one basket.",
      where = "BoxerUI window > Add-ons > Minimap buttons.",
      rows = { Part("One button for other addons", "cubbyhole"), Part("Compass and quest arrows", "truenorth") } },
    { key = "plates", title = "Nameplates and threat", line = "Who is it looking at?",
      where = "Settings > Combat, and Add-ons > Unit frames.",
      rows = { Own("Slim nameplates (reload)", "PlatesOn", "SetPlates", { reload = true }),
               Own("Threat glow for tanks", "GlowOn", "SetGlow"), Frames("Dispel buttons", "cureButtons") } },
    { key = "dungeons", title = "Dungeons and groups", line = "A pack walk!",
      where = "/boxer find for groups.",
      rows = { Own("Dungeon window", "DungeonWindowOn", "SetDungeonWindow"), Own("Route maps in dungeons", "RoutesOn", "SetMapRoutes") },
      show = { "Group finder", function() if B.Finder then B.Finder.Toggle() end end } },
    { key = "errands", title = "Mail and shopping", line = "The postman. My rival.",
      where = "Settings > Social & mail, and Chores.",
      rows = { Own("Mail helper", "MailOn", "SetMail"), Own("Restock what runs low", "RestockOn", "SetRestock"),
               Own("Repair at merchants", "RepairOn", "SetRepair") } },
    { key = "keys", title = "Keys and reminders", line = "Sit. Stay. Press 1.",
      where = "/boxer keys, and Settings > Combat.",
      rows = { Own("Quick keybind mode", "KeyBindOn", "SetKeyBind"), Own("Buff reminder", "BuffsOn", "SetBuffs"),
               Own("Old spell rank check", "RanksOn", "SetRanks") } },
    { key = "helpers", title = "Timers and helpers", line = "Good at tricks.",
      where = "Settings > Combat, and Cooldowns & timers.",
      rows = { Own("Cooldown timeline", "CooldownsOn", "SetCooldowns"), Own("Sleeping bag bar", "SleepOn", "SetSleepBar"),
               Own("Sheep timer", "SheepOn", "SetSheep", { has = function() return Class() == "MAGE" end }),
               Own("Tell the party if it breaks", "SheepCallOn", "SetSheepCall", { has = function() return Class() == "MAGE" end }) } },
    { key = "done", title = "Good dog. You too.", line = "You did the whole walk!", art = "tag", short = true,
      where = "/boxer welcome brings it back." },
}

-- the screen setup: a start, a layout, what you play, and done
local function Layout(i)
    DB().tourLayout = i
    local function Do(name, v) if B[name] then B[name](v) end end
    if i == 1 then          -- Boxer: both panels, the map in the lower right
        Do("SetPanels", true); Do("SetInfoBar", false); Do("SetRightTuck", false); Do("SetRightDim", false); PutMap(2)
    elseif i == 2 then      -- Clean: little on screen, panels fade and tuck
        Do("SetPanels", true); Do("SetInfoBar", false); Do("SetRightTuck", true); Do("SetCombatText", false); PutMap(1); DB().panelFade = true
    else                    -- Raid: map out of the way up top, timers on
        Do("SetPanels", true); Do("SetRightTuck", false); Do("SetRightDim", true); Do("SetCooldowns", true); Do("SetDungeonWindow", true); PutMap(1)
    end
end
local function Role(i)
    DB().tourRole = i
    if B.SetGlow then B.SetGlow(i == 1) end
    local F = Pill()
    if F then
        local d = F.DB()
        d.tankMode, d.threatLine = i == 1, i ~= 2
        if i == 2 then d.cureButtons, d.heals = true, true end
        if F.Apply then F.Apply() end
    end
end

B.SETUP = {
    { key = "start", title = "Set up your screen", line = "First day in a new house!", art = "start",
      where = "Any time: /boxer quicksetup." },
    { key = "layout", title = "Pick a layout", line = "Start here, move things later.", art = "layout", move = true,
      where = "Picking one sets your panels and map.",
      picks = { names = { "Boxer", "Clean", "Raid" }, get = function() return DB().tourLayout or 0 end, set = Layout },
      rows = { Own("BoxerUI action bars", "BarsOn", "SetBars", { reload = true }) } },
    { key = "role", title = "What do you do?", line = "I will set out your toys.",
      where = "Change any of it later in the BoxerUI window.",
      picks = { names = { "Tank", "Healer", "Damage" }, get = function() return DB().tourRole or 0 end, set = Role },
      rows = { Frames("Dispel buttons on party", "cureButtons"), Frames("Party frames by BoxerUI", "group", { reload = true }),
               Own("Threat glow", "GlowOn", "SetGlow") } },
    { key = "allset", title = "All set", line = "Sniffed it all. Looks right.",
      where = "A change that needs a reload is offered below.",
      rows = { Row("Lock everything in place", function() return DB().layout ~= true end, function(v) B.SetLayout(not v) end),
               Plain("Show what's new after updates", "newsTour") } },
}
