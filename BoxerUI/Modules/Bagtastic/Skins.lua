-- Made from Bagtastic\Skins.lua by tools/sync_boxerui.ps1: change it there, not here.
-- The bag window's looks: frosted glass, a leather satchel, an oak tackle box and an iron strongbox. The pictures are
-- painted by tools\make_bagskins.py: a middle, top and bottom, the sides and the corners, the first three repeating.
-- Only our own frames are drawn on; nothing of the game's is touched.
local ADDON, host = ...
if host.B.ModuleSkip('Bagtastic', 'bagtastic') then return end
host.mods = host.mods or {}
host.mods.Bagtastic = host.mods.Bagtastic or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Bagtastic
local addon = ns.addon

local MEDIA = "Interface\\AddOns\\" .. tostring(ADDON) .. "\\media\\bagtastic\\skin_"
local SKINS = { { key = "glass", name = "Frosted glass" }, { key = "leather", name = "Leather satchel" },
                { key = "oak", name = "Tackle box" }, { key = "iron", name = "Strongbox" } }
addon.Skins = SKINS

local dressed = setmetatable({}, { __mode = "k" })      -- our window -> its pictures and how see-through

local function Chosen()
    local db = addon.GetDB()
    local key = db and db.bagsSkin
    for i, s in ipairs(SKINS) do if s.key == key then return s, i end end
    return SKINS[1], 1
end
addon.SkinChosen = Chosen

-- nine pictures on a frame, `edge` screen units deep at the sides; gives back how to size, paint and fade them
function addon.SkinPictures(f, edge, layer, sub)
    local e, repeats = edge or 32, edge and edge * 4 or 128          -- the repeating part is four edges long
    local p = {}
    local function New(piece, l, r, t, b)
        local x = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
        p[#p + 1] = { tex = x, piece = piece, at = { l, r, t, b } }
        return x
    end
    local tl = New("k", 0, 0.5, 0, 0.5); tl:SetSize(e, e); tl:SetPoint("TOPLEFT")
    local tr = New("k", 0.5, 1, 0, 0.5); tr:SetSize(e, e); tr:SetPoint("TOPRIGHT")
    local bl = New("k", 0, 0.5, 0.5, 1); bl:SetSize(e, e); bl:SetPoint("BOTTOMLEFT")
    local br = New("k", 0.5, 1, 0.5, 1); br:SetSize(e, e); br:SetPoint("BOTTOMRIGHT")
    local function Span(x, a, ap, b, bp) x:SetPoint("TOPLEFT", a, ap); x:SetPoint("BOTTOMRIGHT", b, bp) end
    local top = New("h", 0, 1, 0, 0.5); Span(top, tl, "TOPRIGHT", tr, "BOTTOMLEFT")
    local bottom = New("h", 0, 1, 0.5, 1); Span(bottom, bl, "TOPRIGHT", br, "BOTTOMLEFT")
    local left = New("v", 0, 0.5, 0, 1); Span(left, tl, "BOTTOMLEFT", bl, "TOPRIGHT")
    local right = New("v", 0.5, 1, 0, 1); Span(right, tr, "BOTTOMLEFT", br, "TOPRIGHT")
    local mid = New("c", 0, 1, 0, 1); Span(mid, tl, "BOTTOMRIGHT", br, "TOPLEFT")

    local set = {}
    -- the middle and the edges repeat instead of stretching, so stitches and planks keep their size
    function set.Fit(w, h)
        local across = math.max(0.01, ((tonumber(w) or 0) - 2 * e) / repeats)
        local down = math.max(0.01, ((tonumber(h) or 0) - 2 * e) / repeats)
        for _, x in ipairs(p) do
            local a = x.at
            local r = (x.piece == "h" or x.piece == "c") and across or a[2]
            local b = (x.piece == "v" or x.piece == "c") and down or a[4]
            x.tex:SetTexCoord(a[1], r, a[3], b)
        end
    end
    function set.Skin(key)
        for _, x in ipairs(p) do
            local wrapA = (x.piece == "h" or x.piece == "c") and "REPEAT" or "CLAMP"
            local wrapB = (x.piece == "v" or x.piece == "c") and "REPEAT" or "CLAMP"
            x.tex:SetTexture(MEDIA .. key .. "_" .. x.piece, wrapA, wrapB)
        end
    end
    function set.Alpha(a)
        for _, x in ipairs(p) do x.tex:SetAlpha(a) end
    end
    return set
end

-- the bag window (and the bank's) asks for this once, when it is built
function addon.SkinWindow(f)
    if not (f and f.CreateTexture) or dressed[f] then return end
    local d = { set = addon.SkinPictures(f, 32) }
    dressed[f] = d
    -- the plain ground and edge step aside; "Background" in the bag settings now fades the look instead
    if f.SetBackdropColor then
        f:SetBackdropColor(0, 0, 0, 0)
        f:SetBackdropBorderColor(0, 0, 0, 0)
        f.SetBackdropColor = function(_, _, _, _, a) d.set.Alpha(a or 1) end
        f.SetBackdropBorderColor = function() end
    end
    d.set.Skin(Chosen().key)
    d.set.Fit(f:GetWidth(), f:GetHeight())
    local db = addon.GetDB()
    d.set.Alpha((db and db.bagsAlpha) or 0.92)
    f:HookScript("OnSizeChanged", function(_, w, h) d.set.Fit(w, h) end)
end

local watchers = {}
function addon.SkinWatch(fn) watchers[#watchers + 1] = fn end

function addon.SetSkin(key)
    local db = addon.GetDB()
    if not db then return end
    db.bagsSkin = key
    local chosen = Chosen()
    for _, d in pairs(dressed) do d.set.Skin(chosen.key) end
    for _, fn in ipairs(watchers) do fn(chosen) end
end

function addon.NextSkin()
    local _, i = Chosen()
    addon.SetSkin(SKINS[i % #SKINS + 1].key)
end
