-- Made from GlassSkin\Options.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The settings page (Options, AddOns, GlassSkin) and /glass.
local ADDON, host = ...
if host.B.ModuleSkip('GlassSkin', 'glass') then return end
host.mods = host.mods or {}
host.mods.GlassSkin = host.mods.GlassSkin or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.GlassSkin
local G = ns.G

local panel = CreateFrame("Frame", "GlassSkin_Options", UIParent)
panel.name = "GlassSkin"
panel:Hide()

local function Label(parent, text, size, x, y, colour)
    local fs = parent:CreateFontString(nil, "ARTWORK", size == "large" and "GameFontNormalLarge" or (size == "small" and "GameFontHighlightSmall" or "GameFontHighlight"))
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    if colour then fs:SetTextColor(colour[1], colour[2], colour[3]) end
    return fs
end

local function Check(parent, text, x, y, get, set)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetPoint("TOPLEFT", x, y)
    local label = c.Text or c.text
    if not label then label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); label:SetPoint("LEFT", c, "RIGHT", 2, 0) end
    label:SetText(text)
    c:SetChecked(get())
    c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    return c
end

local built
panel:SetScript("OnShow", function()
    if built then return end
    built = true
    local db = G.db or G.InitDB()
    Label(panel, "GlassSkin", "large", 16, -16)
    Label(panel, "The game's own windows in frosted glass.", nil, 16, -42)

    -- accent colour: seven swatches, or the class colour
    Label(panel, "Accent colour", nil, 16, -78, { 0.5, 0.88, 0.83 })
    local swatches = {}
    local function Mark()
        for i, s in ipairs(swatches) do
            local on = not db.classColour and (tonumber(db.accent) or 1) == i
            s.ring:SetShown(on)
        end
    end
    for i, c in ipairs(G.ACCENTS) do
        local s = CreateFrame("Button", nil, panel)
        s:SetSize(26, 26)
        s:SetPoint("TOPLEFT", 18 + (i - 1) * 34, -100)
        s.ring = s:CreateTexture(nil, "BACKGROUND")
        s.ring:SetTexture(G.MEDIA .. "panel"); s.ring:SetPoint("TOPLEFT", -3, 3); s.ring:SetPoint("BOTTOMRIGHT", 3, -3)
        s.ring:SetVertexColor(1, 1, 1, 0.9)
        s.dot = s:CreateTexture(nil, "ARTWORK")
        s.dot:SetTexture(G.MEDIA .. "panel"); s.dot:SetAllPoints()
        s.dot:SetVertexColor(c[1], c[2], c[3], 1)
        s:SetScript("OnClick", function()
            db.accent = i; db.classColour = false
            if panel.classBox then panel.classBox:SetChecked(false) end
            Mark(); G.Repaint()
        end)
        swatches[i] = s
    end
    panel.classBox = Check(panel, "Use my class colour", 14, -134, function() return db.classColour == true end,
        function(on) db.classColour = on; Mark(); G.Repaint() end)
    Mark()

    -- which windows are in glass
    Label(panel, "Windows in glass", nil, 16, -178, { 0.5, 0.88, 0.83 })
    for i, w in ipairs(G.WINDOWS) do
        Check(panel, w.name, 14, -198 - (i - 1) * 24, function() return db.windows[w.key] ~= false end,
            function(on) db.windows[w.key] = on; panel.reload:Show() end)
    end
    local y = -198 - #G.WINDOWS * 24 - 8
    panel.reload = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    panel.reload:SetSize(220, 24); panel.reload:SetPoint("TOPLEFT", 18, y)
    panel.reload:SetText("Reload to change the windows")
    panel.reload:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
    panel.reload:Hide()
    Label(panel, "Turning a window back to the game's own look needs a reload.", "small", 18, y - 30, { 0.7, 0.74, 0.8 })
    Label(panel, "If a panel sits wrong on a window, /glass fit can move it. /glass help lists the commands.", "small", 18, y - 48, { 0.7, 0.74, 0.8 })
end)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "GlassSkin")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end
function G.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel) end
end

--------------------------------------------------------------------------------
-- /glass
--------------------------------------------------------------------------------
local HELP = {
    "/glass  opens the settings",
    "/glass fit <window> <left> <top> <right> <bottom>  moves a window's panel in from each edge (window: character, bags, quests, spells)",
    "/glass fit <window> reset  puts it back",
    "/glass status  which windows are in glass, and anything that went wrong",
    "/glass mouse  says what the thing under your mouse is and what it is made of",
}

local function Command(msg)
    if not G.db then G.InitDB() end
    local words = {}
    for w in (msg or ""):gmatch("%S+") do words[#words + 1] = w:lower() end
    local cmd = words[1] or ""
    if cmd == "" or cmd == "options" then
        G.OpenOptions()
    elseif cmd == "fit" and words[2] then
        local key = words[2]
        if words[3] == "reset" then
            G.db.insets[key] = nil
            G.Print(key .. ": back to the normal place (reload to see it)")
        else
            local n = { tonumber(words[3]), tonumber(words[4]), tonumber(words[5]), tonumber(words[6]) }
            if not (n[1] and n[2] and n[3] and n[4]) then G.Print(HELP[2]); return end
            G.db.insets[key] = n
            local frames = { character = "CharacterFrame", quests = "QuestLogFrame", spells = "SpellBookFrame" }
            local f = frames[key] and _G[frames[key]]
            if f and f.glass then f.glass:Place(n[1], n[2], n[3], n[4]) end
            if key == "bags" then
                for i = 1, (NUM_CONTAINER_FRAMES or 13) do
                    local b = _G["ContainerFrame" .. i]
                    if b and b.glass then b.glass:Place(n[1], n[2], n[3], n[4]) end
                end
            end
            G.Print(string.format("%s: panel %d %d %d %d in from the edges", key, n[1], n[2], n[3], n[4]))
        end
    elseif cmd == "mouse" then
        local f = GetMouseFoci and GetMouseFoci()[1] or GetMouseFocus and GetMouseFocus()
        if not f then G.Print("nothing under the mouse"); return end
        local lines = {}
        local function Label(o)
            local dn = o.GetDebugName and o:GetDebugName()
            return dn or (o.GetName and o:GetName()) or "?"
        end
        lines[#lines + 1] = Label(f) .. " (" .. (f.GetObjectType and f:GetObjectType() or "?") .. ")"
        local p, depth = f.GetParent and f:GetParent(), 0
        while p and depth < 6 do lines[#lines + 1] = "  in " .. Label(p); p = p.GetParent and p:GetParent(); depth = depth + 1 end
        for _, r in ipairs(f.GetRegions and { f:GetRegions() } or {}) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                local atlas = r.GetAtlas and r:GetAtlas()
                lines[#lines + 1] = "  picture: " .. (atlas and ("atlas " .. atlas) or ("file " .. tostring(r.GetTexture and r:GetTexture())))
            end
        end
        G.db.report = G.db.report or {}
        G.db.report.mouse = lines
        for _, l in ipairs(lines) do G.Print(l) end
    elseif cmd == "status" then
        for _, w in ipairs(G.WINDOWS) do
            local state = not G.On(w.key) and "off" or (G.done[w.key] and "in glass" or "not found")
            if G.problems[w.key] then state = "problem: " .. G.problems[w.key] end
            G.Print(w.name .. ": " .. state)
        end
    else
        for _, line in ipairs(HELP) do G.Print(line) end
    end
end
G.Command = Command
SLASH_GLASSSKIN1 = "/glass"
SLASH_GLASSSKIN2 = "/glassskin"
if SlashCmdList then SlashCmdList["GLASSSKIN"] = Command end
