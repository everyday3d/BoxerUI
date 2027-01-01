-- How the friends window looks and reads: themes and your own colors, fonts, class badges, tag chips, your own name and
-- line formats, filter rules you write, and the name that follows the mouse while you drag.
local ADDON, ns = ...
local B = ns.B

-- name, accent, background
B.FRIEND_THEMES = {
    { "Glass teal", { 0.31, 0.82, 0.77 }, { 0.04, 0.05, 0.07 } },
    { "Midnight", { 0.45, 0.62, 1 }, { 0.03, 0.04, 0.10 } },
    { "Ember", { 1, 0.55, 0.22 }, { 0.09, 0.05, 0.03 } },
    { "Rose", { 1, 0.48, 0.70 }, { 0.09, 0.04, 0.07 } },
    { "Forest", { 0.45, 0.85, 0.45 }, { 0.03, 0.07, 0.04 } },
    { "Royal gold", { 1, 0.82, 0.30 }, { 0.07, 0.05, 0.10 } },
    { "Slate", { 0.72, 0.76, 0.86 }, { 0.08, 0.09, 0.11 } },
}
B.FRIEND_FONTS = { { "Game default" }, { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" }, { "Arial Narrow", "Fonts\\ARIALN.TTF" },
    { "Morpheus", "Fonts\\MORPHEUS.TTF" }, { "Skurri", "Fonts\\skurri.ttf" } }
B.FRIEND_TAG_ICONS = { { "None" },
    { "Star", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" }, { "Skull", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" },
    { "Moon", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5" }, { "Shield", "Interface\\Icons\\Ability_Defend" },
    { "Healing", "Interface\\Icons\\Spell_Holy_HolyBolt" }, { "Sword", "Interface\\Icons\\INV_Sword_04" },
    { "Anvil", "Interface\\Icons\\Trade_BlackSmithing" }, { "Drink", "Interface\\Icons\\INV_Drink_04" },
    { "Bag", "Interface\\Icons\\INV_Misc_Bag_08" }, { "Coin", "Interface\\Icons\\INV_Misc_Coin_01" } }

local function D() return B.FriendsData() end
local function Theme()
    local name = D().theme
    for _, t in ipairs(B.FRIEND_THEMES) do if t[1] == name then return t end end
    return B.FRIEND_THEMES[1]
end
function B.FriendsAccent()
    local d = D()
    if d.accent then return d.accent end
    if d.theme then return Theme()[2] end
    return BoxerUIAccent or B.FRIEND_THEMES[1][2]
end
function B.FriendsBack()
    local d = D()
    local c = d.back or Theme()[3]
    return c[1], c[2], c[3], d.alpha or 0.94
end

-- everything that takes the theme's colors signs up here and is painted again when they change
local painted = {}
function B.FriendsPaint(fn) painted[#painted + 1] = fn; fn() end
function B.FriendsRepaint()
    for _, fn in ipairs(painted) do fn() end
    if B.FriendsDraw then B.FriendsDraw() end
end

function B.FriendsPickColor(key)
    local picker = ColorPickerFrame
    if not (picker and picker.SetupColorPickerAndShow) then B.Print("The color picker isn't there on this client."); return end
    local d = D()
    local was = d[key]
    local r, g, b
    if key == "accent" then local c = B.FriendsAccent(); r, g, b = c[1], c[2], c[3] else r, g, b = B.FriendsBack() end
    picker:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false,
        swatchFunc = function() d[key] = { picker:GetColorRGB() }; B.FriendsRepaint() end,
        cancelFunc = function() d[key] = was; B.FriendsRepaint() end })
end

-- your font and size on a line of text; "Game default" at normal size leaves it as it was made
local originals = setmetatable({}, { __mode = "k" })
function B.FriendsFont(fs)
    if not (fs and fs.GetFont and fs.SetFont) then return end
    if not originals[fs] then
        local path, size, flags = fs:GetFont()
        if not path then return end
        originals[fs] = { path, size, flags }
    end
    local o, d = originals[fs], D()
    local path = o[1]
    for _, f in ipairs(B.FRIEND_FONTS) do if f[1] == d.font and f[2] then path = f[2] end end
    fs:SetFont(path, o[2] + (d.fontSize or 0), o[3])
end

-- a round class portrait, the game's own art
function B.FriendsBadge(texture, classFile)
    local coords = classFile and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if coords then
        texture:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
        texture:SetTexture("Interface\\FriendsFrame\\Battlenet-Portrait")
        texture:SetTexCoord(0, 1, 0, 1)
    end
end

function B.FriendsHex(r, g, b) return string.format("%02x%02x%02x", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255)) end

function B.FriendsChips(e)
    local d = D()
    local tags, out = {}, {}
    for tag in pairs(d.has[e.key] or {}) do tags[#tags + 1] = tag end
    table.sort(tags)
    for _, tag in ipairs(tags) do
        local style = d.tagStyle[tag] or {}
        local col = B.FRIEND_COLOURS[style.colour or 0]
        local icon = B.FRIEND_TAG_ICONS[style.icon or 0]
        local hex = col and B.FriendsHex(col[2], col[3], col[4]) or "4fd1c4"
        out[#out + 1] = (icon and icon[2] and ("|T" .. icon[2] .. ":12|t") or "") .. "|cff" .. hex .. "[" .. tag .. "]|r"
    end
    return table.concat(out, " ")
end

-- "%name% (%level%)" and the like. What turns out empty takes its brackets and separators with it
function B.FriendsFormat(text, e)
    local d = D()
    local function Token(word)
        word = word:lower()
        if word == "name" then return d.nick[e.key] or (not d.streamer and e.real) or e.tag or e.char end
        if word == "battletag" then return e.tag end
        if word == "nickname" then return d.nick[e.key] end
        if word == "character" then return e.char end
        if word == "note" then return d.note[e.key] or e.said end
        if word == "realm" then return e.realm end
        if word == "level" then return e.level end
        if word == "zone" then return e.zone end
        if word == "class" then return e.className end
        if word == "game" then return e.game end
    end
    local out = text:gsub("%%(%a+)%%", function(word) return tostring(Token(word) or "") end)
    out = out:gsub("%(%s*%)", ""):gsub("%[%s*%]", ""):gsub("  +", " ")
    out = out:gsub("^[%s,%-:/]+", ""):gsub("[%s,%-:/]+$", "")
    return out
end

-- filter rules: "level>=50 class=mage or tag=tank". Words next to each other must all fit; "or" starts another way in
local function Values(e, field)
    local d = D()
    if field == "name" then return { d.nick[e.key], e.tag, e.char } end
    if field == "character" then return { e.char } end
    if field == "level" then return { e.level } end
    if field == "class" then return { e.className } end
    if field == "zone" then return { e.zone } end
    if field == "realm" then return { e.realm } end
    if field == "game" then return { e.game } end
    if field == "faction" then return { e.faction } end
    if field == "note" then return { d.note[e.key], e.said } end
    if field == "guild" then return { e.guildmate and "yes" or "no" } end
    if field == "online" then return { e.online and "yes" or "no" } end
    if field == "away" then return { e.afk and "yes" or "no" } end
    local set = field == "tag" and d.has[e.key] or field == "group" and d.member[e.key]
    if set == nil and field ~= "tag" and field ~= "group" then return nil end
    local out = {}
    for name in pairs(set or {}) do out[#out + 1] = name end
    return out
end

local function Term(e, term)
    local field, op, want = term:match("^(%a+)([<>!]?=)(.*)$")
    if not field then field, op, want = term:match("^(%a+)([<>])(.*)$") end
    if not field then
        field, op, want = "name", "=", term
    end
    local values = Values(e, field:lower())
    if not values then return false end
    want = want:lower()
    local number = tonumber(want)
    if op == ">" or op == "<" or op == ">=" or op == "<=" then
        local v = tonumber(values[1])
        if not (v and number) then return false end
        if op == ">" then return v > number elseif op == "<" then return v < number elseif op == ">=" then return v >= number end
        return v <= number
    end
    local found = false
    for _, v in pairs(values) do
        if number and type(v) == "number" then found = found or v == number
        else found = found or tostring(v):lower():find(want, 1, true) ~= nil end
    end
    if op == "!=" then return not found end
    return found
end

function B.FriendsRule(e, rule)
    -- quotes keep words together: zone="Elwynn Forest"
    local words, held, quoted = {}, "", false
    for ch in (rule .. " "):gmatch(".") do
        if ch == '"' then quoted = not quoted
        elseif ch == " " and not quoted then
            if held ~= "" then words[#words + 1] = held end
            held = ""
        else held = held .. ch end
    end
    local all, any = true, false
    for _, w in ipairs(words) do
        if w:lower() == "or" then
            if all and any then return true end
            all, any = true, false
        elseif w:lower() ~= "and" then
            any = true
            all = all and Term(e, w)
        end
    end
    return all and any
end

-- the name under the mouse while something is dragged
local ghost
function B.FriendsGhost(text)
    if not text then if ghost then ghost:Hide() end return end
    if not ghost then
        ghost = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        ghost:SetFrameStrata("TOOLTIP")
        ghost:SetSize(180, 24)
        ghost:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        ghost.text = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ghost.text:SetPoint("CENTER")
        ghost:SetScript("OnUpdate", function(self)
            local x, y = GetCursorPosition()
            local s = UIParent:GetEffectiveScale()
            self:ClearAllPoints(); self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / s + 14, y / s)
        end)
    end
    local c = B.FriendsAccent()
    ghost:SetBackdropColor(B.FriendsBack())
    ghost:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    ghost.text:SetText(text)
    ghost:Show()
end
