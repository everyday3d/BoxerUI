-- BoxerUI's own features on one page of the window: each is a tick, with its options right under it. (The modules, which are
-- our other addons, have their own tabs.) Written as controls that read and write the same settings the slash commands do.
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

-- a tick and its words
local function Check(row, x, label, get, set, tip, Tip)
    local cb = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("LEFT", x, 0)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    t:SetText(label)
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    if tip and Tip then Tip(cb, label, tip) end
    updates[#updates + 1] = function() cb:SetChecked(get() and true or false) end
    return cb, t
end

-- "Name: value" with a - and a + button
local function Step(row, x, label, get, set, step, Tip, tip)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", x, 0)
    local down = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    down:SetSize(24, 22); down:SetText("-")
    local up = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    up:SetSize(24, 22); up:SetText("+")
    local function Show() t:SetText(label .. ": " .. tostring(get())) end
    down:SetPoint("LEFT", t, "RIGHT", 8, 0)
    up:SetPoint("LEFT", down, "RIGHT", 3, 0)
    down:SetScript("OnClick", function() set(get() - step); Show() end)
    up:SetScript("OnClick", function() set(get() + step); Show() end)
    if Tip and tip then Tip(down, label, tip); Tip(up, label, tip) end
    t:SetWidth(120); t:SetJustifyH("LEFT")
    updates[#updates + 1] = Show
    return up
end

local function Title(parent, prev, gap, label, note)
    local row = Row(parent, prev, gap)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("LEFT", 0, 0)
    t:SetText(label)
    t:SetTextColor(0.31, 0.82, 0.77)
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
    local c = Title(page, o3, 14, "Combat text", "damage and healing numbers in two small glass areas (experimental)")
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
    Check(c3, 24, "Healing", function() return B.CombatTextDB().heals end, function(v) B.CombatTextSet("heals", v) end, "Show healing you do and receive.", Tip)
    Check(c3, 150, "Damage and healing on me", function() return B.CombatTextDB().incoming end, function(v) B.CombatTextSet("incoming", v) end, "The second area: what hits you and heals you.", Tip)
    local c4 = Row(page, c3)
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
    local sub = Row(page, prev)
    Check(sub, 24, "Keep the game's Cooldown Manager clear of the bars", B.CooldownClearOn, function(v) B.SetCooldownClear(v) end, "The game puts its Cooldown Manager rows where its own bars would be. This lifts them above ours and the player frame.", Tip)
    prev = sub
    Single("Info bar", B.InfoOn, function(v) B.SetInfoBar(v) end, "A thin bar at the top or bottom of the screen. Right-click it to choose what it shows.")
    Single("AFK screen (/boxer afk for a look)", B.AfkOn, function(v) B.SetAfk(v) end, "When you go away, the screen dims and a boxer curls up asleep with your name, how long you've been gone and how many whispers came in. Move or click to wake up.")
    Single("Auto-accept group invites from friends", B.InviteFriendsOn, function(v) B.SetInviteFriends(v) end, "Says yes for you when someone on your friends list, in-game or Battle.net, invites you to a group.")
    Single("Auto-accept group invites from guildmates", B.InviteGuildOn, function(v) B.SetInviteGuild(v) end, "Says yes for you when someone in your guild invites you to a group.")
    local tags = Single("Dog tag popups (/boxer tags for the list)", B.TagPopupOn, function(v) B.SetTagPopup(v) end, "Silly badges for things like falling to your death or fishing. A tag pops up with a woof when you earn it, and the newest shows on your level-up card.")
    local see = CreateFrame("Button", nil, tags, "UIPanelButtonTemplate")
    see:SetSize(130, 22); see:SetPoint("LEFT", 330, 0); see:SetText("Show my tags")
    see:SetScript("OnClick", function() B.ShowTags() end)
    Single("Dock timer", B.TransportOn, function(v) B.SetTransport(v) end, "A pop-up near a boat or zeppelin dock that says when the next one arrives.")
end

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
        Step(row, 160, "Buttons", function() return B.BarDB(id).count or 12 end, function(v) B.SetBar(id, "count", v) end, 1, Tip, "How many buttons " .. spec.name .. " has.")
        Step(row, 380, "Per row", function() return B.BarPerRow(spec) end, function(v) B.SetBar(id, "perRow", v) end, 1, Tip, "How many buttons to a row. 1 makes a column, 12 a single line.")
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
end

function B.FeaturesRefresh()
    for _, fn in ipairs(updates) do pcall(fn) end
end
