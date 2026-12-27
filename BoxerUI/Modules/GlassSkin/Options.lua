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

local built
panel:SetScript("OnShow", function()
    if built then return end
    built = true
    local db = G.db or G.InitDB()
    local page = EverydayKit.Page(panel, "GlassSkin")
    page.note:SetText("The game's own windows in frosted glass.")

    -- accent colour: seven swatches, or the class colour
    page:Heading(1, "Accent colour")
    local swatches = {}
    local function Mark()
        for i, s in ipairs(swatches) do
            local on = not db.classColour and (tonumber(db.accent) or 1) == i
            s.ring:SetShown(on)
        end
    end
    local x, y = page:Take(1, 34)
    for i, c in ipairs(G.ACCENTS) do
        local s = CreateFrame("Button", nil, page.body)
        s.tile = true
        s:SetSize(26, 26)
        s:SetPoint("TOPLEFT", x + 4 + (i - 1) * 34, y - 4)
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
    panel.classBox = page:Switch(1, "Use my class colour", "Instead of the colour picked above.", function(self)
        db.classColour = self:GetChecked() and true or false; Mark(); G.Repaint()
    end)
    panel.classBox:SetChecked(db.classColour == true)
    Mark()

    page:Text(1, "Turning a window back to the game's own look needs a reload.")
    panel.reload = page:Button(1, "Reload to change the windows", 220, function() if ReloadUI then ReloadUI() end end)
    panel.reload:Hide()
    page:Text(1, "If a panel sits wrong on a window, /glass fit can move it. /glass help lists the commands.")

    -- which windows are in glass
    page:Heading(2, "Windows in glass")
    for _, w in ipairs(G.WINDOWS) do
        local box = page:Switch(2, w.name, nil, function(self)
            db.windows[w.key] = self:GetChecked() and true or false; panel.reload:Show()
        end)
        box:SetChecked(db.windows[w.key] ~= false)
    end
    page:Finish()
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
