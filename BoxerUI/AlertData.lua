-- What the proc alerts watch, per class: the spells, the art and where it stands. The list, art numbers, places, sizes and
-- which ones start switched off follow SpellActivationOverlay by Ennvina (MIT, see media\CREDITS.txt); the code is ours.
local ADDON, ns = ...
local B = ns.B

local MEDIA = "Interface\\AddOns\\BoxerUI\\media\\alerts\\"
local SIDES = "Left + Right (Flipped)"

local DAMAGE, MANA, CRIT, HASTE = { 255, 110, 60 }, { 100, 170, 255 }, { 255, 210, 80 }, { 190, 130, 255 }

-- one picture. art: the game's file number, or a file of ours. at: where. o: out (in short sides), scale, color, alpha,
-- level, still (no pulse), quiet (no countdown), n (that many stacks exactly), grey
local function P(art, at, o)
    o = o or {}
    o.art, o.at = art, at
    return o
end

-- one alert. key: how the setting is saved. id: the aura or ability. parts: its pictures
local function E(key, id, label, parts, o)
    o = o or {}
    o.key, o.id, o.label, o.parts = key, id, label, parts
    return o
end

-- the weapon enchants and trinkets every caster or fighter can have
local function Revelation(id) return E("revelation", id, "Revelation (weapon enchant)", { P(450918, SIDES, { out = 1, level = 4, color = CRIT, still = true }) }) end
local function Insight() return E("insight", 1299796, "Insight (weapon enchant)", { P(450917, SIDES, { out = 1, level = 2, color = MANA, still = true }) }) end
local function Crusader() return E("crusader", 20007, "Crusader (weapon enchant)", { P(450913, SIDES, { out = 1, level = 2, color = DAMAGE, alpha = 200, still = true }) }) end
local function Edward() return E("edward", 18803, "Edward the Odd", { P(450918, SIDES, { out = 0.9, level = 5, color = HASTE, still = true }) }) end
local function BlueDragon()
    return E("bluedragon", 23684, "Darkmoon Card: Blue Dragon", {
        P(623952, SIDES, { out = 0.9, level = 0, alpha = 192, still = true }),
        P(MEDIA .. "blue_dragon", SIDES, { out = 0.9, level = 1, alpha = 128, still = true, quiet = true }),
    })
end

-- Unsealed Wrath: six echoes, each a sword lit in its colour with Denounce over it, from a number of stacks you choose
local function Echo(id, label, color, from)
    local parts = {}
    for n = 1, 3 do
        parts[#parts + 1] = P(MEDIA .. "denounce_sword", "Top", { n = n, grey = true, color = color, alpha = 222, quiet = true, level = 5 })
        parts[#parts + 1] = P(511469, "Top", { n = n })
    end
    return E("wrath" .. id, id, label, parts, { from = from })
end

local FREEZES = { 12494, 122, 865, 6131, 10230, 27088, 42917, 3355, 14308, 14309, 33395, 55080, 44572, 428739, 49203, 83301, 83302, 82691 }

local function Maelstrom()
    local parts, grey = {}, { 128, 160, 192, 224, 255 }
    for n, art in ipairs({ 1028136, 1028137, 1028138, 1028139, 450927 }) do
        parts[n] = P(art, "Top", { n = n, color = { grey[n], grey[n], grey[n] }, level = n, still = true })
    end
    return parts
end

-- auras: drawn by the game's own aura box
B.ALERT_AURAS = {
    DRUID = {
        E("omen", 16870, "Omen of Clarity (bear or cat)", { P(510823, SIDES, { out = 0.25 }) }, { form = true }),
        E("omen", 16870, "Omen of Clarity", { P(450929, SIDES, { out = 0.25 }) }, { form = false }),
        E("eclipse", 408255, "Eclipse", {
            P(MEDIA .. "eclipse_moon", "Left", { n = 1, scale = 0.8, out = -0.16, level = 4, alpha = 192, still = true }),
            P(MEDIA .. "eclipse_moon", "Left", { n = 2, scale = 1.1, out = -0.16, level = 4, quiet = true, still = true }),
            P(MEDIA .. "eclipse_moon", "Right (Flipped)", { n = 3, scale = 0.8, out = -0.16, level = 2, alpha = 192, still = true }),
            P(MEDIA .. "eclipse_moon", "Right (Flipped)", { n = 4, scale = 1.1, out = -0.16, level = 2, quiet = true, still = true }),
        }, { also = { 441260 } }),
        E("grace", 16886, "Nature's Grace", { P(469752, "Top", { scale = 0.7 }) }, { off = true }),
        Revelation(1323400), Insight(), Crusader(), Edward(), BlueDragon(),
    },
    HUNTER = {
        E("rapidkilling", 415407, "Rapid Killing", { P(962497, SIDES, { scale = 1.2, alpha = 222, level = 1 }) }),
        Revelation(1323410), Insight(), BlueDragon(),
    },
    MAGE = {
        E("clearcasting", 12536, "Clearcasting", { P(450921, SIDES, { out = 0.75, level = 7, still = true }) }, { off = true }),
        E("witsend", 1300140, "Wit's End", { P(450921, SIDES, { out = 0.6, level = 8, color = MANA, still = true }) }),
        E("barrage", 400589, "Missile Barrage", { P(449486, SIDES, { out = 0.32, level = 5 }) }),
        E("heatinglow", 400625, "Heating Up (1-2 stacks)", {
            P(449490, SIDES, { n = 1, out = -0.25, scale = 0.5, level = 2, color = { 200, 200, 200 }, still = true, quiet = true }),
            P(449490, SIDES, { n = 2, out = -0.2, scale = 0.7, level = 3, color = { 222, 222, 222 }, still = true, quiet = true }),
        }),
        E("heatingfull", 400625, "Heating Up (3 stacks)", { P(449490, SIDES, { n = 3, out = -0.15, scale = 0.9, level = 4 }) }),
        E("freeze", 5276, "Frozen target", { P(449489, "Top (CW)", { still = true }) }, { unit = "target", also = FREEZES }),
        E("fingers", 400670, "Fingers of Frost", {
            P(449489, "Left", { n = 1, level = 1 }),
            P(449489, "Right (Flipped)", { n = 2, level = 1 }),
        }),
        Revelation(1248808), Insight(), BlueDragon(),
    },
    PALADIN = {
        E("infusion", 53672, "Infusion of Light", { P(459313, SIDES) }, { also = { 437063 } }),
        Echo(1311703, "Unsealed Wrath echo (red)", { 242, 77, 12 }, 3),
        Echo(1311701, "Unsealed Wrath echo (dark red)", { 144, 42, 4 }, 1),
        Echo(1311704, "Unsealed Wrath echo (silver)", { 190, 195, 191 }, 1),
        Echo(1311705, "Unsealed Wrath echo (brown)", { 122, 95, 74 }, 1),
        Echo(1328198, "Unsealed Wrath echo (tan)", { 213, 155, 95 }, 1),
        Echo(1328206, "Unsealed Wrath echo (blue)", { 36, 150, 214 }, 1),
        Revelation(1323419), Insight(), Crusader(), Edward(), BlueDragon(),
    },
    PRIEST = {
        E("martyrdom", 27828, "Focused Casting (Martyrdom)", { P(603339, SIDES, { scale = 1.25, color = { 32, 192, 255 }, level = 5, still = true }) }, { off = true }),
        E("searinglight", 1284536, "Searing Light", { P(459314, "Top") }),
        E("blackout", 15269, "Blackout on your target", { P(461878, "Top", { out = -0.2, scale = 0.9, level = 5, still = true }) }, { unit = "target" }),
        Revelation(1323377), Insight(), BlueDragon(),
    },
    ROGUE = {
        E("remorseless", 14143, "Remorseless Attacks", { P(962497, SIDES, { out = 0.1, scale = 1.1, alpha = 222, level = 1 }) }),
        E("ghostlyalert", 1329326, "Ghostly Strike", { P(449493, SIDES, { out = -0.1, scale = 0.9 }) }),
        Crusader(),
    },
    SHAMAN = {
        E("focus", 16246, "Elemental Focus", { P(450921, SIDES, { out = 0.5, still = true }) }),
        E("stormdebuff", 27775, "Stormstrike on your target", { P(460831, "Top", { scale = 1.28, level = 1, alpha = 222, still = true, quiet = true }) },
          { unit = "target", mine = true, also = { 17364 } }),
        E("maelstrom", 408505, "Maelstrom Weapon", Maelstrom()),
        Revelation(1323418), Insight(), Crusader(), Edward(), BlueDragon(),
    },
    WARLOCK = {
        E("kilrogg", 126, "Eye of Kilrogg", { P(450923, "Top", { color = { 64, 255, 64 }, still = true }) }),
        E("nightfall", 17941, "Shadow Trance (Nightfall)", { P(449492, SIDES) }),
        E("decimation", 440873, "Decimation", { P(457658, "Top", { scale = 0.8 }) }),
        Revelation(1323392), Insight(), BlueDragon(),
    },
    WARRIOR = {
        E("bloodthrill", 1289681, "Bloodthrill (other stances)", { P(1030393, "Top (CW)", { scale = 1.2, alpha = 234, level = 4, grey = true, still = true }) }),
        Crusader(),
    },
}

-- abilities that are only usable now and then. parts: a picture as well as the button glow. glowOff: glow starts off.
-- combat: only in a fight. foe: only against these kinds of creature
B.ALERT_READY = {
    HUNTER = {
        E("mongoose", 1495, "Mongoose Bite", { P(1030393, "Top (CW)", { scale = 1.1 }) }, { combat = true }),
        E("counterattack", 19306, "Counterattack"),
    },
    MAGE = { E("icebarrier", 11426, "Ice Barrier", nil, { combat = true, glowOff = true }) },
    PALADIN = {
        E("wrathhammer", 24275, "Hammer of Wrath"),
        E("holyshock", 20473, "Holy Shock", nil, { combat = true, glowOff = true }),
        E("exorcism", 879, "Exorcism", nil, { combat = true, glowOff = true, foe = { [3] = true, [6] = true } }),
    },
    PRIEST = { E("shadowform", 15473, "Shadowform", nil, { combat = true }) },
    ROGUE = {
        E("riposte", 14251, "Riposte", { P(1030393, "Top (CW)") }),
        E("shank", 1329283, "Shank", nil, { glowOff = true }),
    },
    SHAMAN = { E("stormstrike", 17364, "Stormstrike", nil, { combat = true, glowOff = true }) },
    WARRIOR = {
        E("overpower", 7384, "Overpower", { P(1030393, "Top (CW)", { scale = 1.2, alpha = 234, level = 6 }) }),
        E("revenge", 6572, "Revenge", { P(449494, SIDES, { scale = 1.1 }) }),
        E("victoryrush", 402927, "Victory Rush", { P(469752, "Top", { level = 4, scale = 0.9, color = { 255, 32, 32 } }) }),
        E("execute", 5308, "Execute", nil, { combat = true }),
    },
}

-- the ones that follow what you just did. Overpower's window opens when you gain a combo point (an enemy dodged)
B.ALERT_MOMENTS = {
    WARRIOR = {
        E("overzerk", 7384, "Overpower in Berserker Stance", { P(1030393, "Top (CW)", { scale = 1.2, alpha = 234, level = 4, grey = true, still = true }) },
          { kind = "window", stances = { [2458] = true, [2457] = true }, glow = { 7384 }, glowOff = true }),
        E("overdef", 7384, "Overpower in Defensive Stance", { P(1030393, "Top (CW)", { scale = 1.2, alpha = 234, level = 4, grey = true, still = true }) },
          { kind = "window", stances = { [71] = true }, glow = { 7384 } }),
    },
    ROGUE = {
        E("ghostly", 14278, "Garrote and Ambush after Ghostly Strike", nil, { kind = "follow", seconds = 7, glow = { 703, 8676 },
          after = { [14278] = true },
          spent = { [703] = true, [8631] = true, [8632] = true, [8633] = true, [11289] = true, [11290] = true, [8676] = true, [8724] = true,
                    [8725] = true, [11267] = true, [11268] = true, [11269] = true, [24337] = true } }),
    },
    SHAMAN = {
        E("instantbolt", 403, "Instant Lightning Bolt", nil, { kind = "instant", slow = 331, glow = { 403 } }),
    },
}
for id = 462718, 462730 do B.ALERT_MOMENTS.ROGUE[1].spent[id] = true end
