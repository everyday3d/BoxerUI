BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Our own quest tracker, in place of     Questie's (and the game's). What it shows comes from the game's quest log; when
    -- Questie is installed it adds who to hand a finished quest to, and the quest's level where the game gives none.
    -- Off until ticked in Extras. A glass panel that waits past the right edge of the screen and slides out while the mouse is on
    -- (right-click the header to keep it out). Drag the header up or down, click it to fold the list, wheel to scroll, click a
    -- quest to open it, Shift-click to stop showing it. Items a quest wants used sit in a row under the header: left or
    -- right click uses one. Those are the game's protected buttons, so the window that holds them is protected too: in a
    -- fight it is opened and tucked by the game's secure code, and is not resized or moved.
    local ADDON, ns = ...
    local B = ns.B
    
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
    local TEAL = BoxerUIAccent
    local WIDTH, HEAD, ROOM = 252, 28, 400      -- ROOM: how tall the list may get before it scrolls
local LIMIT = 40                             -- quests the log holds
    
    local function DB()
        local db = B.DB()
        db.tracker = db.tracker or { on = false, hidden = {} }
        db.tracker.hidden = db.tracker.hidden or {}
        return db.tracker
    end
    -- Polestar's guide window in place of ours, if the player chose that and Polestar is there
    function B.PolestarGuideInstead() return DB().polestar == true and _G.Polestar ~= nil end
    function B.PolestarGuideChosen() return DB().polestar == true end
    -- and Forever Lazy's own tracker the same way, when that addon is there
    function B.LazyHere() return SlashCmdList ~= nil and SlashCmdList.FOREVERLAZY ~= nil end
    function B.LazyTrackerChosen() return DB().lazy == true end
    function B.LazyTrackerInstead() return DB().lazy == true and B.LazyHere() end
    function B.TrackerOn() return DB().on == true and not B.PolestarGuideInstead() and not B.LazyTrackerInstead() end
    function B.OtherTracker() return B.PolestarGuideInstead() or B.LazyTrackerInstead() end
    
    --------------------------------------------------------------------------------
    -- What is in the log
    --------------------------------------------------------------------------------
    local function Log()
        local out, zone = {}, nil
        local Q = C_QuestLog
        if Q and Q.GetInfo and Q.GetNumQuestLogEntries then
            for i = 1, (Q.GetNumQuestLogEntries() or 0) do
                local q = Q.GetInfo(i)
                if q and q.isHeader then zone = q.title
                elseif q and q.questID and q.questID > 0 and not q.isHidden then
                    out[#out + 1] = { id = q.questID, title = q.title, level = q.level, zone = zone, index = i }
                end
            end
        elseif GetQuestLogTitle and GetNumQuestLogEntries then
            for i = 1, (GetNumQuestLogEntries() or 0) do
                local title, level, _, header, _, _, _, id = GetQuestLogTitle(i)
                if header then zone = title
                elseif title then out[#out + 1] = { id = id or i, title = title, level = level, zone = zone, index = i } end
            end
        end
        return out
    end
    
    local function Complete(q)
        if C_QuestLog and C_QuestLog.IsComplete then return C_QuestLog.IsComplete(q.id) and true or false end
        if GetQuestLogTitle then local done = select(6, GetQuestLogTitle(q.index)); return done == 1 or done == true end
        return false
    end
    
    local function Objectives(q)
        local out = {}
        local list = C_QuestLog and C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(q.id)
        if list then
            for _, o in ipairs(list) do if o.text and o.text ~= "" then out[#out + 1] = { text = o.text, done = o.finished } end end
        elseif GetNumQuestLeaderBoards then
            for n = 1, (GetNumQuestLeaderBoards(q.index) or 0) do
                local text, _, done = GetQuestLogLeaderBoard(n, q.index)
                if text then out[#out + 1] = { text = text, done = done } end
            end
        end
        return out
    end
    
    -- Questie's database, when it is there (nil when it is not, or before it has loaded)
    local questie
    local function Questie()
        if questie then return questie end
        local loader = _G.QuestieLoader
        if not (loader and loader.ImportModule) then return nil end
        local ok, db = pcall(loader.ImportModule, loader, "QuestieDB")
        if ok and type(db) == "table" and db.QueryQuestSingle then questie = db end
        return questie
    end
    
    local function Ask(fn, ...)
        if not fn then return nil end
        local ok, v = pcall(fn, ...)
        if ok then return v end
    end
    
    -- who takes it back: an NPC or an object, by name
    function B.TrackerTurnIn(id)
        local db = Questie()
        if not db then return nil end
        local by = Ask(db.QueryQuestSingle, id, "finishedBy")
        if type(by) ~= "table" then return nil end
        local npc, thing = by[1] and by[1][1], by[2] and by[2][1]
        if npc then return Ask(db.QueryNPCSingle, npc, "name") end
        if thing then return Ask(db.QueryObjectSingle, thing, "name") end
    end
    
    --------------------------------------------------------------------------------
    -- The item a quest wants used: the game's own answer first, then Questie's, then a usable quest item in the bags
    --------------------------------------------------------------------------------
    local function Usable(id)
        if type(id) ~= "number" or id == 0 then return false end
        local count = (C_Item and C_Item.GetItemCount) or GetItemCount
        local spell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
        return count and count(id) > 0 and spell and spell(id) ~= nil or false
    end
    
    local function ItemIcon(id)
        return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
    end
    
    local function InBags(quest)
        local C = C_Container
        if not (C and C.GetContainerItemQuestInfo) then return nil end
        for bag = 0, 4 do
            for slot = 1, (C.GetContainerNumSlots(bag) or 0) do
                local q = C.GetContainerItemQuestInfo(bag, slot)
                if q and q.questID == quest then
                    local id = C.GetContainerItemID(bag, slot)
                    if Usable(id) then return id end
                end
            end
        end
    end
    
    function B.TrackerItem(q)
        if GetQuestLogSpecialItemInfo and q.index then
            local ok, link, icon, _, whenDone = pcall(GetQuestLogSpecialItemInfo, q.index)
            local id = ok and type(link) == "string" and tonumber(link:match("item:(%d+)"))
            if id then
                if q.done and not whenDone then return nil end
                return id, icon or ItemIcon(id)
            end
        end
        if q.done then return nil end
        local db = Questie()
        if db then
            local given = Ask(db.QueryQuestSingle, q.id, "sourceItemId")
            if Usable(given) then return given, ItemIcon(given) end
            local needs = Ask(db.QueryQuestSingle, q.id, "requiredSourceItems")
            for _, id in ipairs(type(needs) == "table" and needs or {}) do
                if Usable(id) then return id, ItemIcon(id) end
            end
        end
        local id = InBags(q.id)
        if id then return id, ItemIcon(id) end
    end
    --------------------------------------------------------------------------------
    -- Sorting, the clock on timed quests, and what a quest pays
    --------------------------------------------------------------------------------
    local SORTS = { { key = "zone", short = "Zone", label = "By zone" }, { key = "level", short = "Level", label = "By level" },
        { key = "ready", short = "Done", label = "Closest to done" }, { key = "new", short = "New", label = "Newest first" } }
    local function Sort()
        local key = DB().sort
        for i, s in ipairs(SORTS) do if s.key == key then return s, i end end
        return SORTS[1], 1
    end
    function B.TrackerSort() local s = Sort(); return s.key, s.short, s.label end
    function B.TrackerNextSort()
        local _, i = Sort()
        local s = SORTS[i % #SORTS + 1]
        DB().sort = s.key ~= "zone" and s.key or nil
        B.TrackerDraw()
    end

    -- when each quest was picked up, for "newest first"; kept for each character
    local function Accepted()
        local d = DB()
        local who = (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
        d.accepted = d.accepted or {}
        d.accepted[who] = d.accepted[who] or {}
        return d.accepted[who]
    end
    function B.TrackerAccepted(a, b)
        local id = b or a                  -- some clients send the log line first and the quest second
        if type(id) == "number" then Accepted()[id] = time and time() or 0 end
    end

    -- how far along, 0 to 1; only a finished quest is 1
    local function Progress(q)
        if q.done then return 1 end
        local list = C_QuestLog and C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(q.id)
        if not list or #list == 0 then return 0 end
        local sum = 0
        for _, o in ipairs(list) do
            local have, need = tonumber(o.numFulfilled), tonumber(o.numRequired)
            if o.finished then sum = sum + 1 elseif have and need and need > 0 then sum = sum + math.min(1, have / need) end
        end
        return math.min(0.999, sum / #list)
    end

    local function TimeLeft(id)
        if not (C_QuestLog and C_QuestLog.GetTimeAllowed) then return nil end
        local ok, total, gone = pcall(C_QuestLog.GetTimeAllowed, id)
        if ok and tonumber(total) and tonumber(gone) and total > 0 then return math.max(0, math.floor(total - gone)) end
    end
    local function Clock(s)
        local text = s >= 3600 and string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
            or string.format("%d:%02d", math.floor(s / 60), s % 60)
        return (s < 60 and "|cffff4040" or "|cff80d8ff") .. "Time left: " .. text .. "|r"
    end

    -- the game's own figure, or Questie's; nothing is shown when neither knows
    local function Reward(id)
        local xp = GetQuestLogRewardXP and Ask(GetQuestLogRewardXP, id)
        if not (type(xp) == "number" and xp > 0) and _G.QuestieLoader then
            local module = Ask(_G.QuestieLoader.ImportModule, _G.QuestieLoader, "QuestXP")
            if type(module) == "table" and module.GetQuestLogRewardXP then xp = Ask(module.GetQuestLogRewardXP, module, id) end
        end
        if type(xp) == "number" and xp > 0 then return math.floor(xp) end
    end

    -- the list as drawn: finished quests together at the top under their own name (the ones for this zone first), then zone
    -- by zone as the log has them, the zone you are in first; under another sort, one list after the finished ones
    local READY = "Ready to hand in"
    function B.TrackerList()
        local d, zones, order = DB(), {}, {}
        local db = Questie()
        local here = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText())
        local sort = Sort()
        local flat = sort.key ~= "zone" and {} or nil
        local ready, away = {}, {}
        B.trackerTimed = false
        for _, q in ipairs(Log()) do
            if not d.hidden[q.id] then
                q.done = Complete(q)
                q.lines = Objectives(q)
                if (not q.level or q.level <= 0) and db then q.level = Ask(db.QueryQuestSingle, q.id, "questLevel") end
                -- what the quest asks, in its own words ("speak with..."), over whatever it counts
                if not q.done and db then
                    local told = Ask(db.QueryQuestSingle, q.id, "objectivesText")
                    local at = 0
                    for _, text in ipairs(type(told) == "table" and told or {}) do
                        if type(text) == "string" and text ~= "" then
                            at = at + 1
                            table.insert(q.lines, at, { text = text })
                        end
                    end
                end
                q.item, q.art = B.TrackerItem(q)
                q.zone = q.zone or "Other"
                q.here = q.zone == here
                q.where = q.zone
                local z = not q.done and zones[q.zone]
                if not z and not q.done then
                    z = {}
                    zones[q.zone] = z
                    table.insert(order, q.here and 1 or #order + 1, z)
                end
                if q.done then
                    local who = B.TrackerTurnIn(q.id)
                    q.lines = { { text = (who and ("Hand in to " .. who) or "Ready to hand in") .. (q.where ~= "Other" and ("  (" .. q.where .. ")") or ""), done = true } }
                    local into = q.here and ready or away
                    into[#into + 1] = q
                    q.zone, q.here = READY, false
                else
                    z[#z + 1] = q
                end
                local left = not q.done and TimeLeft(q.id)
                if left then q.lines[#q.lines + 1] = { text = Clock(left) }; B.trackerTimed = true end
                local xp = Reward(q.id)
                if xp then q.lines[#q.lines + 1] = { text = "|cff9fb4c8" .. xp .. " XP|r" } end
                if flat and not q.done then flat[#flat + 1] = q end
            end
        end
        for _, q in ipairs(away) do ready[#ready + 1] = q end
        if flat then
            -- one list under the sort's own name; equals stay as the log has them
            local when, value, at = Accepted(), {}, {}
            for i, q in ipairs(flat) do
                at[q] = i
                if sort.key == "level" then value[q] = q.level or 0
                elseif sort.key == "ready" then value[q] = -Progress(q)
                else value[q] = -(when[q.id] or 0) end
                q.zone, q.here = sort.label, false
            end
            table.sort(flat, function(a, b)
                if value[a] ~= value[b] then return value[a] < value[b] end
                return at[a] < at[b]
            end)
            for _, q in ipairs(flat) do ready[#ready + 1] = q end
            return ready
        end
        for _, z in ipairs(order) do
            for _, q in ipairs(z) do ready[#ready + 1] = q end
        end
        return ready
    end
    
    --------------------------------------------------------------------------------
    -- The window
    --------------------------------------------------------------------------------
    local frame, head, body, empty, tab
    local scroller, thumb
    local cards, scroll, content, view, dirty = {}, 0, 0, 0, false
    local slide = 0                  -- 0 tucked past the edge, 1 all the way out
    local open, away = false, 0
    local items, row, pending = {}, 0, false   -- the item buttons, the height of their row, whether to start after a fight
    local function Fight() return InCombatLockdown and InCombatLockdown() and true or false end
    
    local function Glass(f, alpha, edge)
        f:SetBackdrop({ bgFile = WHITE, edgeFile = EDGE, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], alpha)
        f:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], edge)
    end
    
    local function Open(q)
        if InCombatLockdown and InCombatLockdown() then return end
        if C_QuestLog and C_QuestLog.SetSelectedQuest then pcall(C_QuestLog.SetSelectedQuest, q.id)
        elseif SelectQuestLogEntry then pcall(SelectQuestLogEntry, q.index) end
        if QuestMapFrame_OpenToQuestDetails then pcall(QuestMapFrame_OpenToQuestDetails, q.id)
        elseif ToggleQuestLog then pcall(ToggleQuestLog) end
    end
    
    function B.TrackerClick(q)
        if IsShiftKeyDown and IsShiftKeyDown() then
            DB().hidden[q.id] = true
            B.TrackerDraw()
        else
            Open(q)
        end
    end
    
    local function Card(i)
        local c = cards[i]
        if c then return c end
        c = CreateFrame("Button", nil, body, "BackdropTemplate")
        Glass(c, 0.95, 0.35)
        c:SetBackdropColor(0.09 * BoxerUITint[1], 0.13 * BoxerUITint[2], 0.19 * BoxerUITint[3], 0.95)
        c.stripe = c:CreateTexture(nil, "ARTWORK")
        c.stripe:SetPoint("TOPLEFT", 5, -6); c.stripe:SetPoint("BOTTOMLEFT", 5, 6); c.stripe:SetWidth(3)
        c.title = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        c.title:SetPoint("TOPLEFT", 14, -7); c.title:SetWidth(WIDTH - 24); c.title:SetJustifyH("LEFT")
        if c.title.SetWordWrap then c.title:SetWordWrap(false) end
        c.check = c:CreateTexture(nil, "OVERLAY")             -- the green tick: ready to hand in
        c.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        c.check:SetSize(16, 16); c.check:SetPoint("TOPRIGHT", -6, -5); c.check:Hide()
        c.lines = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        c.lines:SetPoint("TOPLEFT", 14, -23); c.lines:SetWidth(WIDTH - 24); c.lines:SetJustifyH("LEFT")
        c:SetScript("OnClick", function(self) if self.quest then B.TrackerClick(self.quest) end end)
        c:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], 0.9)
            if not (GameTooltip and self.quest) then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(self.quest.title, 1, 0.82, 0)
            if self.quest.where then GameTooltip:AddLine(self.quest.where, 0.7, 0.75, 0.8) end
            if not self.quest.done then          -- what it takes: the quest's own words, then how far along each part is
                local db = Questie()
                local told = db and Ask(db.QueryQuestSingle, self.quest.id, "objectivesText")
                for _, line in ipairs(type(told) == "table" and told or {}) do
                    if type(line) == "string" and line ~= "" then GameTooltip:AddLine(line, 1, 1, 1, true) end
                end
                for _, o in ipairs(Objectives(self.quest)) do
                    GameTooltip:AddLine((o.done and "|cff7ce38b" or "|cffd7dde4") .. "- " .. o.text .. "|r")
                end
            end
            GameTooltip:AddLine("Click to open it, Shift-click to stop tracking it.", BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
            GameTooltip:Show()
        end)
        c:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(TEAL[1], TEAL[2], TEAL[3], 0.35)
            if GameTooltip then GameTooltip:Hide() end
        end)
        cards[i] = c
        return c
    end
    
    -- the zone names between the cards
    local zoneNames = {}
    local function ZoneName(i)
        local z = zoneNames[i]
        if z then return z end
        z = CreateFrame("Button", nil, body)
        z:SetSize(WIDTH, 17)
        z.label = z:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        z.label:SetPoint("LEFT", 6, 0); z.label:SetWidth(WIDTH - 12); z.label:SetJustifyH("LEFT")
        if z.label.SetWordWrap then z.label:SetWordWrap(false) end
        local over = z:CreateTexture(nil, "HIGHLIGHT"); over:SetAllPoints(); over:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.15)
        z:SetScript("OnClick", function(self) B.TrackerFoldZone(self.zone) end)
        zoneNames[i] = z
        return z
    end
    
    function B.TrackerFoldZone(zone)
        local d = DB()
        d.closed = d.closed or {}
        d.closed[zone] = not d.closed[zone] or nil
        B.TrackerDraw()
    end
    
    local function Colour(level)
        local c = level and level > 0 and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
        if c then return c.r, c.g, c.b end
        return 1, 0.82, 0
    end
    
    local ITEM, MAXITEMS = 32, 7
    local PAD = 6
    local LEFT = 16                        -- the content starts past the part that stays showing when tucked
    local PW = LEFT + WIDTH + 8            -- the panel's width
    -- the dungeon window, while you're in one, rides at the top of the drawer and slides and tucks with it
    local guest, took = nil, 0
    local function Extra() return (guest and guest:IsShown()) and (guest:GetHeight() or 0) + 4 or 0 end

    local function ItemButton(i)
        local b = items[i]
        if b then return b end
        b = CreateFrame("Button", "BoxerUITrackerItem" .. i, frame, "SecureActionButtonTemplate")
        b:SetSize(ITEM, ITEM)
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT + (i - 1) * (ITEM + 3), -(HEAD + 4))
        b:RegisterForClicks("AnyUp", "AnyDown")          -- left or right
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints()
        if b.icon.SetTexCoord then b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        local over = b:CreateTexture(nil, "HIGHLIGHT"); over:SetAllPoints(); over:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.3)
        b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); b.count:SetPoint("BOTTOMRIGHT", -2, 2)
        b.cool = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cool:SetAllPoints()
        b:SetScript("OnEnter", function(self)
            if not (GameTooltip and self.id) then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.id) end
            GameTooltip:AddLine(self.quest, BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        items[i] = b
        return b
    end
    
    local function Cooldowns()
        local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
        local count = (C_Item and C_Item.GetItemCount) or GetItemCount
        for _, b in ipairs(items) do
            if b.id then
                if get and b.cool and b.cool.SetCooldown then pcall(function() local start, long = get(b.id); b.cool:SetCooldown(start, long) end) end
                local n = count and count(b.id) or 1
                b.count:SetText(n > 1 and n or "")
            end
        end
    end
    
    -- the row of usable items; protected buttons can only change out of a fight
    local function Items(list)
        if Fight() then return end
        local n, seen = 0, {}
        for _, q in ipairs(list) do
            if q.item and not seen[q.item] and n < MAXITEMS then
                n, seen[q.item] = n + 1, true
                local b = ItemButton(n)
                b:ClearAllPoints(); b:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT + (n - 1) * (ITEM + 3), -(HEAD + 4 + Extra()))
                b.id, b.quest = q.item, q.title
                b.icon:SetTexture(q.art)
                b:SetAttribute("type", "item")
                b:SetAttribute("item", "item:" .. q.item)
                b:Show()
            end
        end
        for i = n + 1, #items do items[i].id = nil; items[i]:Hide() end
        row = n > 0 and ITEM + 6 or 0
        scroller:ClearAllPoints(); scroller:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -(HEAD + 4 + Extra() + row))
        Cooldowns()
    end
    -- The drawer: one shape off the right edge of the screen, in the info bar's style. A flare leaves the edge, runs level,
    -- and turns a rounded corner into the front face; the bottom is the same upside down. Tucked, only the front CURVE units
    -- show, which is the handle; slid out, it is the same piece with the list on it.
    local CURVE, LINE = 14, 1.5
    local TAB_DEEP = CURVE
    local SLIDE = 0.22          -- seconds, in or out
    local panelShape, tabShape
    local function Shape(f, wide)
        local s = { all = {} }
        local function Tex(layer)
            local x = f:CreateTexture(nil, layer or "BACKGROUND")
            s.all[#s.all + 1] = x
            return x
        end
        local function Fill() local x = Tex(); x:SetColorTexture(0.039 * BoxerUITint[1], 0.051 * BoxerUITint[2], 0.086 * BoxerUITint[3], 0.933); return x end
        local function Line() local x = Tex("BORDER"); x:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 1); return x end
        local function Art(name, upsideDown)
            local x = Tex()
            x:SetTexture("Interface\\AddOns\\BoxerUI\\media\\drawer_" .. name, nil, nil, "TRILINEAR")
            x:SetSize(CURVE, CURVE)
            if upsideDown then x:SetTexCoord(0, 1, 1, 0) end
            return x
        end
        local a, b = Art("corner"), Art("corner", true)
        a:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        local mid = Fill(); mid:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -CURVE); mid:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, CURVE)
        local front = Line(); front:SetWidth(LINE)
        front:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -CURVE); front:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, CURVE)
        s.over, s.under = Art("flare"), Art("flare", true)
        if wide then
            local top, low = Fill(), Fill()
            top:SetPoint("TOPLEFT", f, "TOPLEFT", CURVE, 0); top:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -CURVE)
            low:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", CURVE, 0); low:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, CURVE)
            -- the level lines run from the corners to where the flares take over at the screen edge
            s.topLine, s.lowLine = Line(), Line()
            s.topLine:SetHeight(LINE); s.lowLine:SetHeight(LINE)
        end
        return s
    end
    
    -- the flares stay on the screen's edge while the panel slides past them
    local function Edge(s, f, top, tall, out)
        s.over:ClearAllPoints(); s.over:SetPoint("BOTTOMRIGHT", UIParent, "TOPRIGHT", 0, top - LINE)
        s.under:ClearAllPoints(); s.under:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, top - tall + LINE)
        if not s.topLine then return end
        local level = out > 2 * CURVE
        s.topLine:ClearAllPoints(); s.lowLine:ClearAllPoints()
        s.topLine:SetShown(level); s.lowLine:SetShown(level)
        if not level then return end
        s.topLine:SetPoint("TOPLEFT", f, "TOPLEFT", CURVE, 0)
        s.topLine:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -CURVE, top)
        s.lowLine:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", CURVE, 0)
        s.lowLine:SetPoint("BOTTOMRIGHT", UIParent, "TOPRIGHT", -CURVE, top - tall)
    end
    
    local tall = HEAD
    -- the handle is drawn only while the panel itself is away, so there is never one of each
    local function Handle()
        if not tabShape then return end
        local away = not frame:IsShown()
        for _, x in ipairs(tabShape.all) do x:SetShown(away) end
    end
    
    -- against the right edge, as far in as the slide has got; how far down is where it was dragged to
    -- how far down the drawer starts: where it was dragged to, but never up behind the minimap panel
    local function Top()
        local top = DB().top or -330
        local foot = B.MinimapPanelFoot and B.MinimapPanelFoot()
        if foot then top = math.min(top, -(foot + CURVE)) end
        return top
    end
    local function Place()
        if Fight() then return end
        local top = Top()
        local at = 1 - (1 - slide) * (1 - slide)          -- quick at first, gentle at the end
        local past = (1 - at) * (PW - TAB_DEEP)
        frame:ClearAllPoints()
        frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", past, top)
        tab:ClearAllPoints(); tab:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, top)
        tab:SetSize(TAB_DEEP, tall)
        Edge(panelShape, frame, top, tall, PW - past)
        Edge(tabShape, tab, top, tall, TAB_DEEP)
    end
    function B.TrackerSlide() return slide end
    function B.TrackerPlace() if frame and tab then Place() end end
    -- out (the panel) or tucked (just the little tab at the edge); "now" skips the sliding
    local function SetOpen(on, now)
        away = 0
        if not frame or Fight() then return end
        local use = B.TrackerOn()
        open = use and on and true or false
        tab:SetShown(use and true or false)
        if not use or now then slide = open and 1 or 0 end
        if open then frame:Show() end
        Place()
        if not use or (not open and slide <= 0) then frame:Hide() end
        Handle()
    end
    function B.TrackerOpen() return open end
    -- takes the window in (true), or says it cannot: no drawer of ours, or a fight before it got there
    function B.TrackerHost(f)
        if not (frame and B.TrackerOn()) then guest = nil; return false end
        if guest ~= f then
            if Fight() then return false end
            guest = f
            f:SetParent(frame); f:SetFrameStrata("LOW"); f:SetClampedToScreen(false)
            f:ClearAllPoints(); f:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -(HEAD + 4))
            f:SetWidth(WIDTH)
        end
        if Extra() ~= took then dirty = true end
        return true
    end
    -- out for a few seconds, to show what has just arrived
    function B.TrackerPeek() SetOpen(true); away = -4 end
    
    local function Step(dt)
        if not frame or Fight() then return end
        local want = open and 1 or 0
        if slide == want then return end
        if want > slide then slide = math.min(1, slide + dt / SLIDE) else slide = math.max(0, slide - dt / SLIDE) end
        if slide < 0.001 then slide = 0 end
        Place()
        if slide == 0 and not open then frame:Hide(); Handle() end
    end
    -- the handle: where the pointer goes, and what the game's secure code listens to in a fight
    local function Tab()
        tab = CreateFrame("Button", "BoxerUITrackerTab", UIParent, "SecureHandlerEnterLeaveTemplate")
        tab:SetSize(TAB_DEEP, HEAD)
        tab:SetFrameStrata("MEDIUM")
        tabShape = Shape(tab, false)
        if tab.SetFrameRef then
            tab:SetFrameRef("list", frame)
            tab:SetAttribute("_onenter", [[
                if not PlayerInCombat() then return end          -- out of a fight it is slid in by the line below
                local list = self:GetFrameRef("list")
                list:ClearAllPoints()
                list:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, 0)
                list:Show()
                if not self:GetAttribute("pinned") then
                    list:RegisterAutoHide(0.8)
                    list:AddToAutoHide(self)
                end
            ]])
        end
        if tab.HookScript then tab:HookScript("OnEnter", function() if not Fight() then SetOpen(true) end end) end
    end
    -- where the list is scrolled to, and the thin bar that says so
    local function Scroll(to)
        scroll = math.max(0, math.min(to, math.max(0, content - view)))
        if scroller.SetVerticalScroll then scroller:SetVerticalScroll(scroll) end
        if content > view and view > 0 then
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -(HEAD + 4 + Extra() + row + view * scroll / content))
            thumb:SetHeight(math.max(16, view * view / content))
            thumb:Show()
        else
            thumb:Hide()
        end
    end
    function B.TrackerScrolled() return scroll, content, view end
    
    -- how tall the list may be before it scrolls: it stops short of the bars at the bottom of the screen
    local function Room()
        local tall = UIParent:GetHeight() or 768
        local low, least = 210, 160
        -- with the map on the lower right panel that panel stands tall: the list ends above it
        if B.MapTabOpen and B.MapTabOpen() then
            local _, y, _, h = B.PanelRect("right")
            low, least = math.max(low, y + h + 34), 90
        end
        return math.max(least, math.min(ROOM, tall + Top() - HEAD - row - Extra() - low))
    end
    
    function B.TrackerDraw()
        if not frame then return end
        dirty = false
        local d = DB()
        local list = B.TrackerList()
        local held = #Log()      -- everything in the log, the ones you stopped showing too
    head.count:SetText(held .. " / " .. LIMIT)
    if held >= LIMIT then head.count:SetTextColor(1, 0.3, 0.3)
    elseif held >= LIMIT - 5 then head.count:SetTextColor(1, 0.7, 0.2)
    else head.count:SetTextColor(1, 1, 1) end
        head.fold:SetText(d.folded and "+" or "-")
        if head.sort then head.sort.text:SetText(select(2, B.TrackerSort())) end
        Items(list)
        if not Fight() then tab:SetAttribute("pinned", d.pinned and true or false) end
        local y, shown, zones, last = 0, 0, 0, nil
        local closed, held = d.closed or {}, {}
        for _, q in ipairs(list) do held[q.zone] = (held[q.zone] or 0) + 1 end
        if not d.folded then        for _, q in ipairs(list) do
                if q.zone ~= last then
                    last, zones = q.zone, zones + 1
                    local z = ZoneName(zones)
                    z.zone = q.zone
                    z.label:SetText(closed[q.zone] and ("+ " .. q.zone .. "  (" .. held[q.zone] .. ")") or ("- " .. q.zone))
                    if q.zone == READY then z.label:SetTextColor(0.49, 0.89, 0.55) elseif q.here then z.label:SetTextColor(1, 0.82, 0.3) else z.label:SetTextColor(TEAL[1], TEAL[2], TEAL[3]) end
                    z:ClearAllPoints(); z:SetPoint("TOPLEFT", 0, -y)
                    z:Show()
                    y = y + 19
                end
                if not closed[q.zone] then            local c = Card(shown + 1)
                c.quest = q
                local text = {}
                for _, l in ipairs(q.lines) do text[#text + 1] = (l.done and "|cff7ce38b" or "|cffd7dde4") .. l.text .. "|r" end
                c.title:SetText((q.level and q.level > 0 and ("[" .. q.level .. "] ") or "") .. q.title)
                c.title:SetTextColor(Colour(q.level))
                c.title:SetWidth(WIDTH - 24 - (q.done and 18 or 0))
                c.check:SetShown(q.done)
                c.lines:SetText(table.concat(text, "\n"))
                local tall = c.lines.GetStringHeight and tonumber(c.lines:GetStringHeight()) or 0
                local h = 30 + math.max(#text * 13, tall)
                c.stripe:SetColorTexture(q.done and 1 or TEAL[1], q.done and 0.82 or TEAL[2], q.done and 0.3 or TEAL[3], 0.95)
                c:SetSize(WIDTH, h)
                c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y)
                c:Show()
                y, shown = y + h + 3, shown + 1
            end
        end
    end
    for i = shown + 1, #cards do cards[i]:Hide() end
    for i = zones + 1, #zoneNames do zoneNames[i]:Hide() end
    empty:SetShown(not d.folded and #list == 0)
    if not d.folded and #list == 0 then y = 26 end
    content = y
    view = math.min(y, Room())
    body:SetSize(WIDTH, math.max(1, content))
    scroller:SetSize(WIDTH, math.max(1, view))
    if not Fight() then
        took = Extra()
        tall = HEAD + 4 + took + row + view + 10
        frame:SetSize(PW, tall)
        Place()
        Handle()
    end
    Scroll(scroll)
end
local function Build()
    frame = CreateFrame("Frame", "BoxerUITracker", UIParent, "SecureHandlerBaseTemplate")
    frame:SetSize(PW, HEAD)
    frame:SetFrameStrata("LOW")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    panelShape = Shape(frame, true)  -- the drawer everything sits on
    Tab()
    head = CreateFrame("Button", nil, frame, "BackdropTemplate")
    head:SetPoint("TOPLEFT", LEFT, -4); head:SetSize(WIDTH, HEAD - 4)
    Glass(head, 0.95, 0.35)
    head.icon = head:CreateTexture(nil, "ARTWORK")
    head.icon:SetSize(22, 22); head.icon:SetPoint("LEFT", 7, 0); head.icon:SetTexture("Interface\\AddOns\\BoxerUI\\media\\tile_prep")
    head.title = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    head.title:SetPoint("LEFT", 34, 0); head.title:SetText("Quests"); head.title:SetTextColor(TEAL[1], TEAL[2], TEAL[3])
    head.count = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); head.count:SetPoint("LEFT", head.title, "RIGHT", 8, 0)
    head.fold = head:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); head.fold:SetPoint("RIGHT", -11, 0)
    head.sort = CreateFrame("Button", nil, head)
    head.sort:SetSize(46, 18); head.sort:SetPoint("RIGHT", -26, 0)
    head.sort.text = head.sort:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); head.sort.text:SetPoint("RIGHT", 0, 0)
    head.sort:SetScript("OnClick", function() B.TrackerNextSort() end)
    head.sort:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Sorted " .. string.lower(select(3, B.TrackerSort())), BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        GameTooltip:AddLine("Click for the next way.", 0.7, 0.75, 0.8)
        GameTooltip:Show()
    end)
    head.sort:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart", function() if not Fight() then frame:StartMoving() end end)
    head:SetScript("OnDragStop", function()
        if Fight() then return end
        frame:StopMovingOrSizing()
        local here, all = frame:GetTop(), UIParent:GetTop()
        if here and all then DB().top = math.floor(here - all + 0.5) end
        Place()
        B.TrackerDraw()
    end)
    head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    head:SetScript("OnClick", function(_, button)
        local d = DB()
        if button == "RightButton" then d.pinned = not d.pinned or nil else d.folded = not d.folded end
        B.TrackerDraw()
    end)
    head:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(DB().pinned and "Staying out. Right-click to let it tuck away." or "Right-click to keep it out.", BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
        GameTooltip:AddLine("Drag to move it up or down, click to fold.", 0.7, 0.75, 0.8)
        GameTooltip:Show()
    end)
    head:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    scroller = CreateFrame("ScrollFrame", nil, frame)
    scroller:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -(HEAD + 4))
    scroller:SetSize(WIDTH, 1)
    body = CreateFrame("Frame", nil, scroller)
    body:SetSize(WIDTH, 1)
    scroller:SetScrollChild(body)
    thumb = frame:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(3); thumb:SetColorTexture(TEAL[1], TEAL[2], TEAL[3], 0.9); thumb:Hide()
    empty = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    empty:SetPoint("TOPLEFT", 10, -4); empty:SetText("No quests. Go find some, good dog.")
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, way) Scroll(scroll - way * 40) end)
    -- quest news comes in bursts: one redraw a moment later
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP",
                         "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
                         "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event, a, b)
        if event == "QUEST_ACCEPTED" then B.TrackerAccepted(a, b) end
        if event == "BAG_UPDATE_COOLDOWN" then Cooldowns()
        elseif event == "PLAYER_REGEN_DISABLED" then
            -- the last moment the panel can be touched: finish the slide, and let the game's own code tuck it in the fight
            if not B.TrackerOn() then return end
            SetOpen(open, true)
            if open and not DB().pinned and SecureHandlerExecute then
                SecureHandlerExecute(tab, [[local list = self:GetFrameRef("list"); list:RegisterAutoHide(0.8); list:AddToAutoHide(self)]])
            end
        else
            if event == "PLAYER_REGEN_ENABLED" and B.TrackerOn() then
                if SecureHandlerExecute then SecureHandlerExecute(tab, [[self:GetFrameRef("list"):UnregisterAutoHide()]]) end
                SetOpen(frame:IsShown() and true or false, true)
            elseif event == "ZONE_CHANGED_NEW_AREA" then
                Scroll(0)          -- a new zone: its quests are at the top
            end
            dirty = true
        end
    end)
    local since, second = 0, 0
    ev:SetScript("OnUpdate", function(_, dt)
        dt = dt or 0
        Handle()          -- (the game's own code may have tucked it in a fight)
        -- tucks a moment after the mouse leaves, unless it is pinned out
        if open and B.TrackerOn() and not DB().pinned and not Fight() then
            if frame:IsMouseOver() or tab:IsMouseOver() then away = 0 else away = away + dt end
            if away >= 0.8 then SetOpen(false) end
        end
        Step(dt)
        since, second = since + dt, second + dt
        if second >= 1 then second = 0; if B.trackerTimed then dirty = true end end        -- the clock ticks
        if since < 0.3 then return end
        since = 0
        if not B.TrackerOn() then return end
        B.TrackerStandIn()
        if dirty then B.TrackerDraw() end
    end)
    Place()
end
--------------------------------------------------------------------------------
-- The other trackers step aside while ours is on, and come back when it is off. Never touched in a fight.
--------------------------------------------------------------------------------
local attic
local was = {}
function B.TrackerStandIn()
    if InCombatLockdown and InCombatLockdown() then return end
    local on = B.TrackerOn() or B.OtherTracker()   -- the game's and Questie's stay aside for any of them
    for _, name in ipairs({ "Questie_BaseFrame", "WatchFrame", "ObjectiveTrackerFrame", "QuestWatchFrame", "BoxerUITrackerPanel" }) do
        local f = _G[name]
        if f and f.SetParent and f.GetParent then
            if on and f:GetParent() ~= attic then
                if not attic then attic = CreateFrame("Frame"); attic:Hide() end
                was[name] = f:GetParent() or UIParent
                f:SetParent(attic)
            elseif not on and was[name] then
                f:SetParent(was[name]); was[name] = nil
            end
        end
    end
end

function B.SetTracker(on)
    local d = DB()
    d.on = on and true or false
    if Fight() then B.Print("the quest tracker changes when the fight is over"); pending = true; B.TrackerWait(); return end
    if d.on then
        d.hidden = {}          -- ticking it again brings back anything Shift-clicked away
        if not frame then Build() end
        B.TrackerDraw()
        SetOpen(true)
        away = -3            -- just ticked: a few seconds to see where it lives
    elseif frame then
        SetOpen(false, true)
    end
    B.TrackerStandIn()
end

-- while Polestar's window is standing in, ours is not built, so something else has to keep the others aside
local ticker
local function KeepAside()
    if ticker or not (C_Timer and C_Timer.NewTicker) then return end
    ticker = C_Timer.NewTicker(1, function() if B.OtherTracker() then B.TrackerStandIn() end end)
end

-- Forever Lazy is asked through its own command, so it works with the version already installed
local function Lazy(word) if B.LazyHere() then pcall(SlashCmdList.FOREVERLAZY, "tracker " .. word) end end

local function Follow()
    if B.OtherTracker() then KeepAside() end
    if Fight() then B.Print("the quest tracker changes when the fight is over"); pending = true; B.TrackerWait(); return end
    if B.TrackerOn() then
        B.SetTracker(true)
    else
        if frame then SetOpen(false, true) end
        B.TrackerStandIn()
    end
end

function B.SetPolestarGuide(on)
    if on and DB().lazy then
        if Fight() then B.Print("the quest tracker changes when the fight is over: tick it again then"); return end
        DB().lazy = nil; Lazy("off")
    end
    DB().polestar = on and true or nil
    Follow()
end

function B.SetLazyTracker(on)
    -- Forever Lazy builds item buttons when its tracker comes on, which the game forbids in a fight
    if Fight() then B.Print("the quest tracker changes when the fight is over: tick it again then"); return end
    DB().lazy = on and true or nil
    if on then DB().polestar = nil end
    Lazy(on and "on" or "off")
    Follow()
end

local waiter
function B.TrackerWait()
    if waiter then return end
    waiter = CreateFrame("Frame")
    pcall(waiter.RegisterEvent, waiter, "PLAYER_REGEN_ENABLED")
    waiter:SetScript("OnEvent", function()
        if not pending then return end
        pending = false
        if B.TrackerOn() then B.SetTracker(true) elseif frame then SetOpen(false, true); B.TrackerStandIn() end
    end)
end

function B.TrackerStart()
    if B.OtherTracker() then KeepAside(); B.TrackerStandIn(); return end
    if not B.TrackerOn() then return end
    if Fight() then pending = true; B.TrackerWait(); return end
    if not frame then Build() end
    SetOpen(DB().pinned, true)
    dirty = true
end
