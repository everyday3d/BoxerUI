BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Talent planner: plan a build ahead of time on your class's own trees, read live from the game (no lists of ours to go
-- stale). Left click adds a point, right click takes one back. The order you click in is the order to take them, so each
-- talent says which level it comes at. Share a build as a short piece of text.
--   /boxer talents
local ADDON, ns = ...
local B = ns.B
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TAG = "BXT1"
local PER_ROW = 5          -- points in a tree needed for each row further down
local FIRST = 9            -- the first point comes at level 10

local NAMES = {
    WARRIOR = { "Arms", "Fury", "Protection" }, PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" }, ROGUE = { "Assassination", "Combat", "Subtlety" },
    PRIEST = { "Discipline", "Holy", "Shadow" }, SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    MAGE = { "Arcane", "Fire", "Frost" }, WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID = { "Balance", "Feral Combat", "Restoration" },
}

--------------------------------------------------------------------------------
-- Reading the game's tree
--------------------------------------------------------------------------------
-- where one tree ends and the next begins: the two widest gaps between columns
local function Cut(nodes)
    local seen, xs = {}, {}
    for _, n in ipairs(nodes) do if not seen[n.x] then seen[n.x] = true; xs[#xs + 1] = n.x end end
    table.sort(xs)
    local gaps, step = {}, nil
    for i = 2, #xs do
        local g = xs[i] - xs[i - 1]
        gaps[#gaps + 1] = { size = g, at = xs[i] }
        step = step and math.min(step, g) or g
    end
    table.sort(gaps, function(a, b) return a.size > b.size end)
    local cuts = {}
    for i = 1, 2 do if gaps[i] and gaps[i].size > step * 1.2 then cuts[#cuts + 1] = gaps[i].at end end
    table.sort(cuts)
    return cuts, step or 1
end

local function Smallest(nodes, key)
    local seen, list = {}, {}
    for _, n in ipairs(nodes) do if not seen[n[key]] then seen[n[key]] = true; list[#list + 1] = n[key] end end
    table.sort(list)
    local step
    for i = 2, #list do step = step and math.min(step, list[i] - list[i - 1]) or list[i] - list[i - 1] end
    return list[1] or 0, step or 1
end

-- give every node its tree (1..3), row and column
function B.TalentLayout(nodes)
    local cuts, dx = Cut(nodes)
    local top, dy = Smallest(nodes, "y")
    local left = {}
    for _, n in ipairs(nodes) do
        n.tree = 1
        for _, at in ipairs(cuts) do if n.x >= at then n.tree = n.tree + 1 end end
        left[n.tree] = math.min(left[n.tree] or n.x, n.x)
    end
    local tree = { nodes = nodes, byID = {}, max = 51 }
    for _, n in ipairs(nodes) do
        n.col = math.floor((n.x - left[n.tree]) / dx + 0.5)
        n.row = math.floor((n.y - top) / dy + 0.5) + 1
        n.needs = n.needs or {}
        tree.byID[n.id] = n
    end
    for _, n in ipairs(nodes) do
        for _, to in ipairs(n.leads or {}) do
            local t = tree.byID[to]
            if t then t.needs[#t.needs + 1] = n.id end
        end
    end
    table.sort(nodes, function(a, b)
        if a.row ~= b.row then return a.row < b.row end
        if a.tree ~= b.tree then return a.tree < b.tree end
        return a.col < b.col
    end)
    return tree
end

local function ReadTree()
    local CT, T = _G.C_ClassTalents, _G.C_Traits
    if not (CT and T and CT.GetActiveConfigID and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo) then return nil end
    local cfg = CT.GetActiveConfigID()
    local ci = cfg and T.GetConfigInfo(cfg)
    if not ci then return nil end
    local nodes = {}
    for _, treeID in ipairs(ci.treeIDs or {}) do
        for _, id in ipairs(T.GetTreeNodes(treeID) or {}) do
            local ni = T.GetNodeInfo(cfg, id)
            local entry = ni and ni.entryIDs and ni.entryIDs[1]
            if entry and ni.isVisible ~= false and ni.posX and ni.posY and (ni.maxRanks or 0) > 0 then
                local info = T.GetEntryInfo(cfg, entry)
                local def = info and info.definitionID and T.GetDefinitionInfo(info.definitionID)
                if def then
                    local spell = def.spellID
                    local icon = def.overrideIcon or (spell and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell))
                    local name = def.overrideName or (spell and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell))
                    local leads = {}
                    for _, edge in ipairs(ni.visibleEdges or {}) do leads[#leads + 1] = edge.targetNode end
                    nodes[#nodes + 1] = { id = id, x = ni.posX, y = ni.posY, max = ni.maxRanks, spell = spell, icon = icon,
                        name = name, leads = leads, have = ni.ranksPurchased or ni.currentRank or 0 }
                end
            end
        end
    end
    if #nodes == 0 then return nil end
    return B.TalentLayout(nodes)
end

--------------------------------------------------------------------------------
-- The rules, and the plan: a list of talent ids in the order they are taken
--------------------------------------------------------------------------------
local function CanAdd(tree, ranks, spent, total, n)
    if total >= tree.max then return false end
    if (ranks[n.id] or 0) >= n.max then return false end
    if spent[n.tree] < (n.row - 1) * PER_ROW then return false end
    for _, id in ipairs(n.needs) do
        if (ranks[id] or 0) < tree.byID[id].max then return false end
    end
    return true
end

-- play a plan through: the steps that hold, the ranks, the points in each tree, and whether all of it held
function B.TalentPlay(tree, order)
    local good, ranks, spent = {}, {}, { 0, 0, 0 }
    local all = true
    for _, id in ipairs(order) do
        local n = tree.byID[id]
        if n and CanAdd(tree, ranks, spent, #good, n) then
            good[#good + 1] = id
            ranks[id] = (ranks[id] or 0) + 1
            spent[n.tree] = spent[n.tree] + 1
        else all = false end
    end
    return good, ranks, spent, all
end

function B.TalentAdd(tree, order, id)
    local good, ranks, spent = B.TalentPlay(tree, order)
    local n = tree.byID[id]
    if not (n and CanAdd(tree, ranks, spent, #good, n)) then return good, false end
    good[#good + 1] = id
    return good, true
end

-- take the last point back out of a talent, if the rest still stands without it
function B.TalentRemove(tree, order, id)
    local at
    for i = #order, 1, -1 do if order[i] == id then at = i; break end end
    if not at then return order, false end
    local rest = {}
    for i, v in ipairs(order) do if i ~= at then rest[#rest + 1] = v end end
    local good, _, _, all = B.TalentPlay(tree, rest)
    if all then return good, true end
    -- the points may still stand taken in another order: upper rows first
    local place = {}
    for i, v in ipairs(rest) do place[i] = { id = v, i = i, row = tree.byID[v].row } end
    table.sort(place, function(a, b) if a.row ~= b.row then return a.row < b.row end return a.i < b.i end)
    local sorted = {}
    for i, p in ipairs(place) do sorted[i] = p.id end
    good, _, _, all = B.TalentPlay(tree, sorted)
    if all then return good, true end
    return order, false
end

-- the talents you have now, as a plan
function B.TalentMine(tree)
    local order = {}
    local added = true
    while added do
        added = false
        local _, ranks = B.TalentPlay(tree, order)
        for _, n in ipairs(tree.nodes) do
            if (ranks[n.id] or 0) < (n.have or 0) then
                local nxt, ok = B.TalentAdd(tree, order, n.id)
                if ok then order, added = nxt, true; break end
            end
        end
    end
    return order
end

--------------------------------------------------------------------------------
-- Ready-made builds, and putting a plan on your own talents
--------------------------------------------------------------------------------
-- turn a build's { name, points } steps into a plan on the live tree; also says how many points found no home
function B.TalentFromSteps(tree, steps)
    local byName = {}
    for _, n in ipairs(tree.nodes) do if n.name then byName[n.name] = n end end
    local queue, lost = {}, 0
    for _, s in ipairs(steps) do
        local n = byName[s[1]]
        for _ = 1, s[2] do
            if n then queue[#queue + 1] = n.id else lost = lost + 1 end
        end
    end
    -- in the build's order, a point that is not open yet waits for the ones that open it
    local order, moved = {}, true
    while moved do
        moved = false
        for i, id in ipairs(queue) do
            local nxt, ok = B.TalentAdd(tree, order, id)
            if ok then order, moved = nxt, true; table.remove(queue, i); break end
        end
    end
    return order, lost + #queue
end

-- Put the plan's points on your talents as changes waiting to be applied. Nothing is made permanent here: the game keeps
-- them pending until you press its own Apply button. Returns how many points were placed.
function B.TalentStage(tree, order)
    local CT, T = _G.C_ClassTalents, _G.C_Traits
    if not (CT and T and T.PurchaseRank and CT.GetActiveConfigID) then return 0 end
    if InCombatLockdown and InCombatLockdown() then return 0 end
    local cfg = CT.GetActiveConfigID()
    if not cfg then return 0 end
    local need, have, queue = {}, {}, {}
    for _, id in ipairs(order) do
        if have[id] == nil then
            local ni = T.GetNodeInfo(cfg, id)
            have[id] = ni and (ni.activeRank or ni.currentRank or ni.ranksPurchased) or 0
        end
        need[id] = (need[id] or 0) + 1
        if need[id] > have[id] then queue[#queue + 1] = id end
    end
    local placed, moved = 0, true
    while moved do
        moved = false
        for i, id in ipairs(queue) do
            if T.PurchaseRank(cfg, id) then placed, moved = placed + 1, true; table.remove(queue, i); break end
        end
    end
    return placed
end

--------------------------------------------------------------------------------
-- Sharing: BXT1:CLASS:id*5,id,id*2  (a run of points in one talent is written once)
--------------------------------------------------------------------------------
function B.TalentExport(class, order)
    local parts, i = {}, 1
    while order[i] do
        local n = 1
        while order[i + n] == order[i] do n = n + 1 end
        parts[#parts + 1] = order[i] .. (n > 1 and ("*" .. n) or "")
        i = i + n
    end
    return TAG .. ":" .. class .. ":" .. table.concat(parts, ",")
end

-- returns the plan, or nil and what was wrong
function B.TalentImport(tree, class, text)
    local tag, who, body = tostring(text or ""):match("(BXT%d+):(%u+):([%d%*,]*)")
    if tag ~= TAG then return nil, "That is not a BoxerUI talent build." end
    if who ~= class then return nil, "That build is for a " .. who:lower() .. ". You can load builds for your own class." end
    local order = {}
    for part in body:gmatch("[^,]+") do
        local id, n = part:match("^(%d+)%*?(%d*)$")
        if not id then return nil, "That build is damaged: copy the whole line." end
        for _ = 1, math.min(tonumber(n) or 1, 10) do
            order[#order + 1] = tonumber(id)
            if #order > 100 then return nil, "That build has too many points." end
        end
    end
    local good, _, _, all = B.TalentPlay(tree, order)
    if not all then return good, "Some talents in that build no longer fit and were left out." end
    return good
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------
local CELL, SIZE, PANEL = 52, 36, 228
local frame, share

local function Class() local _, c = UnitClass("player"); return c end

local function Plans()
    local db = B.DB()
    db.talentPlans = db.talentPlans or {}
    return db.talentPlans
end

local function Order() return Plans()[Class()] or {} end

local function Glassy(f, a)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], a); f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.45)
end

-- our glass button: dark, thin teal edge (never the game's plain red one)
local function Button(parent, text, w, fn)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b.glassSkip = true
    b:SetSize(w, 22)
    Glassy(b, 0.95)
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER"); label:SetText(text)
    b:SetScript("OnClick", fn)
    b:SetScript("OnEnter", function() b:SetBackdropColor(0.09 * BoxerUITint[1], 0.18 * BoxerUITint[2], 0.22 * BoxerUITint[3], 1); b:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1) end)
    b:SetScript("OnLeave", function() b:SetBackdropColor(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 0.95); b:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.45) end)
    return b
end

local function Escapes(name)
    if not UISpecialFrames then return end
    local sc = securecallfunction or function(fn, ...) return fn(...) end
    if _G[name] then sc(rawset, _G, name, _G[name]) end
    sc(table.insert, UISpecialFrames, name)
end

local Draw

local function Tip(self)
    if not (GameTooltip and self.node) then return end
    local n = self.node
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if n.spell and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(n.spell) else GameTooltip:SetText(n.name or "Talent") end
    local levels = {}
    for i, id in ipairs(Order()) do if id == n.id then levels[#levels + 1] = i + FIRST end end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Planned " .. #levels .. " / " .. n.max, BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    if #levels > 0 then GameTooltip:AddLine("Taken at level " .. table.concat(levels, ", "), 1, 1, 1) end
    if (n.row - 1) > 0 then GameTooltip:AddLine("Needs " .. (n.row - 1) * PER_ROW .. " points in this tree", 0.7, 0.7, 0.75) end
    GameTooltip:AddLine("Left click: add. Right click: take back.", 0.6, 0.6, 0.65)
    GameTooltip:Show()
end

local function Click(self, button)
    if not (self.node and frame.tree) then return end
    local act = button == "RightButton" and B.TalentRemove or B.TalentAdd
    Plans()[Class()] = act(frame.tree, Order(), self.node.id)
    Draw()
    Tip(self)
end

function Draw()
    local tree = frame.tree
    local good, ranks, spent = B.TalentPlay(tree, Order())
    local total = #good
    for _, b in ipairs(frame.buttons) do
        if b.node then
            local n = b.node
            local have = ranks[n.id] or 0
            local open = have > 0 or CanAdd(tree, ranks, spent, total, n)
            b.icon:SetDesaturated(not open)
            b.icon:SetAlpha(open and 1 or 0.45)
            b.rank:SetText(have .. "/" .. n.max)
            if have >= n.max then b:SetBackdropBorderColor(1, 0.82, 0, 1); b.rank:SetTextColor(1, 0.82, 0)
            elseif open then b:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1); b.rank:SetTextColor(0.6, 1, 0.9)
            else b:SetBackdropBorderColor(0.3, 0.32, 0.38, 1); b.rank:SetTextColor(0.6, 0.6, 0.65) end
        end
    end
    local names = NAMES[Class()] or { "Tree 1", "Tree 2", "Tree 3" }
    for i, p in ipairs(frame.panels) do p.title:SetText((names[i] or "") .. "  " .. spent[i]) end
    frame.total:SetText(spent[1] .. " / " .. spent[2] .. " / " .. spent[3] .. "    " .. total .. " of " .. tree.max ..
        " points" .. (total > 0 and ("    level " .. (total + FIRST)) or ""))
end

local function Say(text) if frame and frame.note then frame.note:SetText(text or "") end end

local function ShareBox(title, text, onOK)
    if not share then
        share = CreateFrame("Frame", "BoxerUITalentShare", UIParent, "BackdropTemplate")
        share:SetSize(440, 110); share:SetPoint("CENTER", 0, 80); share:EnableMouse(true)
        Glassy(share, 1)
        share.title = share:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        share.title:SetPoint("TOP", 0, -12)
        local e = CreateFrame("EditBox", nil, share, "InputBoxTemplate")
        e:SetSize(400, 24); e:SetPoint("TOP", 0, -36); e:SetAutoFocus(false); e:SetMaxLetters(0)
        e:SetScript("OnEscapePressed", function() share:Hide() end)
        e:SetScript("OnEnterPressed", function() if share.ok then share.ok(share.edit:GetText()) end share:Hide() end)
        share.edit = e
        share.done = Button(share, "OK", 100, function() if share.ok then share.ok(share.edit:GetText()) end share:Hide() end)
        share.done:SetPoint("BOTTOM", 0, 12)
        Escapes("BoxerUITalentShare")
    end
    if B.Dress then B.Dress(share) end
    share.ok = onOK
    share.title:SetText(title)
    share:Show()
    share.edit:SetText(text or "")
    share.edit:SetFocus()
    if text and text ~= "" then share.edit:HighlightText() end
end

-- put a plan's points on the real talents, waiting for the game's own Apply, and say how it went
local function PutOn(order, text)
    local placed = B.TalentStage(frame.tree, order)
    if placed > 0 then text = text .. " " .. placed .. " points are waiting on your talents: check them, then press Apply Changes there."
    else text = text .. " Nothing was put on your talents: you have no free point that fits. Reset your talents first to change them." end
    Say(text)
    B.Print((text:gsub("^%s+", "")))
    -- with the talent window open behind, get out of its way so the waiting points can be seen
    for _, name in ipairs({ "PlayerSpellsFrame", "PlayerTalentFrame", "TalentFrame" }) do
        local f = _G[name]
        if placed > 0 and f and f.IsShown and f:IsShown() then frame:Hide() end
    end
    return placed
end

local function UseBuild(build)
    local order, lost = B.TalentFromSteps(frame.tree, build.steps)
    Plans()[Class()] = order
    Draw()
    if frame.list then frame.list:Hide() end
    local text = build.spec .. (build.solo and " solo" or " raid and dungeon") .. " loaded."
    if lost > 0 then text = text .. " " .. lost .. " points did not fit this game's tree." end
    PutOn(order, text)
end

local function Templates()
    if frame.list then
        if frame.list:IsShown() then frame.list:Hide() else frame.list:Show() end
        return
    end
    local list = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    local builds = B.TalentBuilds and B.TalentBuilds(Class()) or {}
    local specs, at = {}, {}
    for _, b in ipairs(builds) do
        if not b.solo then specs[#specs + 1] = b.spec; at[b.spec] = { raid = b } end
    end
    for _, b in ipairs(builds) do
        if b.solo then
            local hit = false
            for _, s in ipairs(specs) do
                if s == b.spec or s:find(b.spec .. " (", 1, true) == 1 then at[s].solo = b; hit = true end
            end
            if not hit then specs[#specs + 1] = b.spec; at[b.spec] = { solo = b } end
        end
    end
    list:SetSize(170, 66 + #specs * 72)
    list:SetPoint("TOPLEFT", frame, "TOPRIGHT", 4, 0)
    Glassy(list, 0.97)
    local head = list:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    head:SetPoint("TOP", 0, -10); head:SetText("Ready-made builds")
    list.buttons = {}
    for i, spec in ipairs(specs) do
        local y = -32 - (i - 1) * 72
        local name = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetPoint("TOPLEFT", 12, y); name:SetText(spec)
        local slot = 0
        for _, kind in ipairs({ { "raid", "Raid / dungeon" }, { "solo", "Solo levelling" } }) do
            local build = at[spec][kind[1]]
            if build then
                local btn = Button(list, kind[2], 146, function() UseBuild(build) end)
                btn:SetPoint("TOPLEFT", 12, y - 16 - slot * 25)
                list.buttons[#list.buttons + 1] = btn
            end
            slot = slot + 1
        end
    end
    local credit = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("BOTTOM", 0, 8); credit:SetWidth(154); credit:SetText(B.TALENT_CREDIT or "")
    frame.list = list
    list:Show()
end
B.TalentTemplates = Templates

local function Build(tree)    local f = CreateFrame("Frame", "BoxerUITalents", UIParent, "BackdropTemplate")
    local rows = 1
    for _, n in ipairs(tree.nodes) do rows = math.max(rows, n.row) end
    f:SetSize(3 * PANEL + 40, rows * CELL + 160)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH"); f:SetToplevel(true)
    f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Glassy(f, 0.97)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 40, -12); title:SetText("Talent planner"); title:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
    local x = Button(f, "x", 22, function() f:Hide() end)
    x:SetPoint("TOPRIGHT", -8, -8)
    f.close = x
    f.panels, f.buttons = {}, {}
    for i = 1, 3 do
        local p = CreateFrame("Frame", nil, f, "BackdropTemplate")
        p:SetSize(PANEL - 6, rows * CELL + 40)
        p:SetPoint("TOPLEFT", 20 + (i - 1) * PANEL, -40)
        p:SetBackdrop({ bgFile = WHITE }); p:SetBackdropColor(1, 1, 1, 0.04)
        p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        p.title:SetPoint("TOP", 0, -8)
        f.panels[i] = p
    end
    local at = {}
    for _, n in ipairs(tree.nodes) do
        local p = f.panels[n.tree]
        local b = CreateFrame("Button", nil, p, "BackdropTemplate")
        b:SetSize(SIZE, SIZE)
        b:SetPoint("TOPLEFT", p, "TOPLEFT", (PANEL - 6 - (3 * CELL + SIZE)) / 2 + n.col * CELL, -30 - (n.row - 1) * CELL)
        b:SetBackdrop({ edgeFile = WHITE, edgeSize = 2 })
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexture(n.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.rank = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.rank:SetPoint("BOTTOM", b, "BOTTOM", 0, -8)
        b.node = n
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", Click)
        b:SetScript("OnEnter", Tip)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.buttons[#f.buttons + 1] = b
        at[n.id] = b
    end
    -- a line from each talent to the one it opens
    for _, n in ipairs(tree.nodes) do
        for _, id in ipairs(n.needs) do
            local from, to = at[id], at[n.id]
            if from and to and f.panels[n.tree].CreateLine then
                local line = f.panels[n.tree]:CreateLine(nil, "BORDER")
                line:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.5); line:SetThickness(2)
                line:SetStartPoint("CENTER", from); line:SetEndPoint("CENTER", to)
            end
        end
    end
    f.total = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.total:SetPoint("BOTTOM", 0, 70)
    f.note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.note:SetPoint("BOTTOM", 0, 50)
    local mine = Button(f, "Copy my talents", 130, function()
        Plans()[Class()] = B.TalentMine(f.tree); Say(""); Draw()
    end)
    mine:SetPoint("BOTTOMLEFT", 20, 16)
    local ready = Button(f, "Templates", 100, Templates)
    ready:SetPoint("TOPRIGHT", -38, -8)
    f.templates = ready
    local clear = Button(f, "Clear", 80, function() Plans()[Class()] = {}; Say(""); Draw() end)
    clear:SetPoint("LEFT", mine, "RIGHT", 8, 0)
    local put = Button(f, "Put on my talents", 150, function() PutOn(Order(), "") end)
    put:SetPoint("BOTTOM", 0, 16)
    f.put = put
    local out = Button(f, "Export", 100, function()
        ShareBox("Press Ctrl+C to copy your build", B.TalentExport(Class(), Order()))
    end)
    out:SetPoint("BOTTOMRIGHT", -20, 16)
    local into = Button(f, "Import", 100, function()
        ShareBox("Paste a build with Ctrl+V, then OK", "", function(text)
            local order, wrong = B.TalentImport(f.tree, Class(), text)
            if order then Plans()[Class()] = order; Draw() end
            Say(wrong or "Build loaded.")
        end)
    end)
    into:SetPoint("RIGHT", out, "LEFT", -8, 0)
    Escapes("BoxerUITalents")
    f.tree = tree
    return f
end

function B.OpenTalents()
    if not frame then
        local tree = ReadTree()
        if not tree then
            B.Print("The game hasn't handed over your talent tree yet. Try again once you have talents (level 10).")
            return
        end
        frame = Build(tree)
    else
        -- your own ranks may have moved on since: keep the layout, refresh what you have
        local now = ReadTree()
        if now then for id, n in pairs(now.byID) do if frame.tree.byID[id] then frame.tree.byID[id].have = n.have end end end
        if frame:IsShown() then frame:Hide(); return end
    end
    if B.Dress then B.Dress(frame) end
    frame:SetFrameStrata("HIGH")          -- under our little share box
    Say("")
    frame:Show()
    Draw()
    return frame
end

-- opened from the talent window's tab, the planner is one of its pages: it sits over the window with a solid backing
local cover
local function Covering() return cover ~= nil and cover:IsShown() end
local function Uncover()
    if not Covering() then return end
    cover:Hide()
    if frame.close then frame.close:Show() end
    if frame.SetScale then frame:SetScale(1) end
    if frame.list then frame.list:Hide() end
    frame:ClearAllPoints(); frame:SetPoint("CENTER")
end
function B.TalentCover(f)
    if not (frame and frame:IsShown() and f and f.IsShown and f:IsShown()) then return end
    if not cover then
        cover = CreateFrame("Frame", nil, frame)
        cover:EnableMouse(true)          -- clicks must not reach the window underneath
        local back = cover:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints(); back:SetColorTexture(0.04 * BoxerUITint[1], 0.05 * BoxerUITint[2], 0.09 * BoxerUITint[3], 1)
        -- one thin teal edge round the whole page
        for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
            local line = cover:CreateTexture(nil, "BORDER")
            line:SetColorTexture(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.6)
            line:SetPoint(side[1]); line:SetPoint(side[2]); line:SetSize(1, 1)
        end
        frame:HookScript("OnHide", Uncover)
        f:HookScript("OnHide", function() if Covering() then frame:Hide() end end)
    end
    -- as big as the window allows, with the ready-made builds open beside it, and the pair in the middle
    if not (frame.list and frame.list:IsShown()) and B.TalentTemplates then B.TalentTemplates() end
    local function Get(o, method) return o and o[method] and o[method](o) or 0 end
    local own, listed = Get(frame, "GetWidth"), frame.list and (Get(frame.list, "GetWidth") + 8) or 0
    local wide, tall, room, high = own + listed, Get(frame, "GetHeight"), Get(f, "GetWidth"), Get(f, "GetHeight")
    local scale = 1
    if wide > 0 and tall > 0 and room > 0 and high > 0 then
        scale = math.min((room - 24) / wide, (high - 72) / tall)
        local ours, theirs, now = Get(frame, "GetEffectiveScale"), Get(f, "GetEffectiveScale"), Get(frame, "GetScale")
        if ours > 0 and theirs > 0 and now > 0 then scale = scale * theirs * now / ours end
    end
    if frame.SetScale then frame:SetScale(math.max(0.6, math.min(1.6, scale))) end
    frame:ClearAllPoints(); frame:SetPoint("CENTER", f, "CENTER", -listed / 2, -16)
    frame:SetFrameLevel(math.max(frame:GetFrameLevel() or 1, (f:GetFrameLevel() or 1) + 100))
    cover:ClearAllPoints()
    cover:SetPoint("TOPLEFT", f, "TOPLEFT", -2, 2); cover:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -2)
    cover:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    cover:Show()
    -- the page hides the window's own close button, so it has one in the same corner: back to the talents
    if not cover.close then
        cover.close = Button(cover, "x", 24, function() frame:Hide() end)
        cover.close:SetPoint("TOPRIGHT", -8, -8)
    end
    if frame.close then frame.close:Hide() end
end

-- a button on the game's talent window, so nobody has to remember a command
local function AddButton()
    for _, name in ipairs({ "PlayerSpellsFrame", "PlayerTalentFrame", "TalentFrame" }) do
        local f = _G[name]
        if f and not (B.talentButtons and B.talentButtons[name]) then
            B.talentButtons = B.talentButtons or {}
            -- a picture tab down the window's right side, under the ones already there
            local b = CreateFrame("Button", nil, f, "BackdropTemplate")
            b.glassSkip = true
            b:SetSize(44, 44)
            Glassy(b, 0.95)
            local icon = b:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", 3, -3); icon:SetPoint("BOTTOMRIGHT", -3, 3)
            icon:SetTexture("Interface\\AddOns\\BoxerUI\\media\\talents")
            b:SetScript("OnClick", function() if B.OpenTalents() then B.TalentCover(f) end end)
            b:SetScript("OnEnter", function()
                b:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 1)
                if GameTooltip then GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:SetText("Talent planner"); GameTooltip:Show() end
            end)
            b:SetScript("OnLeave", function()
                b:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.45)
                if GameTooltip then GameTooltip:Hide() end
            end)
            -- another addon may have a tab in that place already (Clique): then ours goes under it
            local function Place()
                local other = _G.CliqueSpellbookTabButton
                b:ClearAllPoints()
                if other and other.IsShown and other:IsShown() and other.GetParent and other:GetParent() == f then
                    b:SetPoint("TOPLEFT", other, "BOTTOMLEFT", 0, -7)
                else
                    b:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -125)
                end
            end
            if f.HookScript then
                f:HookScript("OnShow", function() Place(); if C_Timer and C_Timer.After then C_Timer.After(0.2, Place) end end)
            end
            Place()
            B.talentButtons[name] = b
        end
    end
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function() pcall(AddButton) end)
function B.TalentStart()
    pcall(ev.RegisterEvent, ev, "ADDON_LOADED")          -- the talent window is made the first time it is opened
    pcall(AddButton)
end
