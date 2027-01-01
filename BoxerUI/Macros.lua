BoxerUIAccent = BoxerUIAccent or { 0.31, 0.82, 0.77, hex = "4fd1c4" }; BoxerUITint = BoxerUITint or { 1, 1, 1 }
-- Starter macros for your class, written for BoxerUI: look at them, add the ones you want, take them off again.
-- Only the macros we made are ever removed: one of yours with the same name is left alone. Nothing happens in combat.
local ADDON, ns = ...
local B = ns.B

local function Secret(v) return issecretvalue and issecretvalue(v) end

-- { name (16 letters at most), what it does, body (255 at most) }
local EVERYONE = {
    { "Assist", "Targets what your target is fighting.", "/assist" },
    { "Focus this", "Sets your focus to what you point at, or your target.", "/focus [@mouseover,exists][]" },
}

local CLASS = {
    WARRIOR = {
        { "Charge", "Charge from Battle Stance, Intercept from Berserker.", "#showtooltip\n/cast [stance:3] Intercept; Charge\n/startattack" },
        { "Interrupt", "Shield Bash in Defensive or Battle, Pummel in Berserker.", "#showtooltip\n/cast [stance:3] Pummel; Shield Bash" },
        { "Taunt point", "Taunts what you point at, or your target.", "#showtooltip Taunt\n/cast [@mouseover,harm,nodead][] Taunt" },
        { "Sunder", "Sunder Armor and start swinging.", "#showtooltip\n/startattack\n/cast Sunder Armor" },
        { "Rend", "Rend and start swinging.", "#showtooltip\n/startattack\n/cast Rend" },
    },
    PALADIN = {
        { "Heal point", "Holy Light on who you point at, else your target, else you.", "#showtooltip Holy Light\n/cast [@mouseover,help,nodead][help,nodead][@player] Holy Light" },
        { "Flash point", "Flash of Light the same way.", "#showtooltip Flash of Light\n/cast [@mouseover,help,nodead][help,nodead][@player] Flash of Light" },
        { "Cleanse point", "Cleanses who you point at.", "#showtooltip Cleanse\n/cast [@mouseover,help,nodead][help,nodead][@player] Cleanse" },
        { "Judge", "Judgement and start swinging.", "#showtooltip Judgement\n/startattack\n/cast Judgement" },
        { "Freedom", "Blessing of Freedom on who you point at, else you.", "#showtooltip Blessing of Freedom\n/cast [@mouseover,help,nodead][@player] Blessing of Freedom" },
    },
    HUNTER = {
        { "Mark and send", "Hunter's Mark and your pet attacks.", "#showtooltip Hunter's Mark\n/cast Hunter's Mark\n/petattack" },
        { "Pet", "Calls, revives or mends your pet, whichever it needs.", "#showtooltip\n/cast [@pet,dead] Revive Pet; [nopet] Call Pet; Mend Pet" },
        { "Pet back", "Calls your pet off.", "/petfollow\n/petpassive" },
        { "Shoot", "Auto Shot that a second press will not switch off.", "#showtooltip Auto Shot\n/cast !Auto Shot" },
        { "Melee", "Raptor Strike and start swinging.", "#showtooltip Raptor Strike\n/startattack\n/cast Raptor Strike" },
    },
    ROGUE = {
        { "Strike", "Sinister Strike and start swinging.", "#showtooltip Sinister Strike\n/startattack\n/cast Sinister Strike" },
        { "Sneak", "Stealth that a second press will not drop.", "#showtooltip Stealth\n/cast !Stealth" },
        { "Kick focus", "Kicks your focus if you have one, else your target.", "#showtooltip Kick\n/cast [@focus,harm,nodead][] Kick" },
        { "Open", "Cheap Shot from stealth, Sinister Strike otherwise.", "#showtooltip\n/cast [stealth] Cheap Shot; Sinister Strike" },
        { "Sap point", "Saps what you point at, or your target.", "#showtooltip Sap\n/cast [@mouseover,harm,nodead][] Sap" },
    },
    PRIEST = {
        { "Heal point", "Flash Heal on who you point at, else your target, else you.", "#showtooltip Flash Heal\n/cast [@mouseover,help,nodead][help,nodead][@player] Flash Heal" },
        { "Renew point", "Renew the same way.", "#showtooltip Renew\n/cast [@mouseover,help,nodead][help,nodead][@player] Renew" },
        { "Shield point", "Power Word: Shield the same way.", "#showtooltip Power Word: Shield\n/cast [@mouseover,help,nodead][help,nodead][@player] Power Word: Shield" },
        { "Dispel point", "Dispel Magic on who you point at, or your target.", "#showtooltip Dispel Magic\n/cast [@mouseover,exists,nodead][] Dispel Magic" },
        { "Wand", "Wand that a second press will not switch off.", "#showtooltip Shoot\n/cast !Shoot" },
    },
    SHAMAN = {
        { "Heal point", "Healing Wave on who you point at, else your target, else you.", "#showtooltip Healing Wave\n/cast [@mouseover,help,nodead][help,nodead][@player] Healing Wave" },
        { "Quick heal", "Lesser Healing Wave the same way.", "#showtooltip Lesser Healing Wave\n/cast [@mouseover,help,nodead][help,nodead][@player] Lesser Healing Wave" },
        { "Shock", "Earth Shock your focus or target, and start swinging.", "#showtooltip Earth Shock\n/startattack\n/cast [@focus,harm,nodead][] Earth Shock" },
        { "Wolf", "Ghost Wolf that a second press will not drop.", "#showtooltip Ghost Wolf\n/cast !Ghost Wolf" },
    },
    MAGE = {
        { "Counter", "Counterspells your focus if you have one, else your target.", "#showtooltip Counterspell\n/stopcasting\n/cast [@focus,harm,nodead][] Counterspell" },
        { "Sheep point", "Polymorphs what you point at, or your target.", "#showtooltip Polymorph\n/cast [@mouseover,harm,nodead][] Polymorph" },
        { "Sheep focus", "Left: sheep your target and focus it. Right: resheep focus. |cffffd35aSHIFT-CLICK clears it.|r", "#showtooltip Polymorph\n/clearfocus [mod:shift]\n/stopmacro [mod:shift]\n/focus [nobtn:2,harm,nodead] target\n/cast [@focus,harm,nodead] Polymorph",
          hint = "Left-click sheeps your target and focuses it. Right-click resheeps the focus. Shift-click clears it.",
          old = { "#showtooltip Polymorph\n/focus [mod:shift][@focus,noexists][@focus,dead][@focus,help] target\n/cast [@focus,harm,nodead] Polymorph",
                  "#showtooltip Polymorph\n/clearfocus [mod:shift]\n/stopmacro [mod:shift]\n/focus [@focus,noexists][@focus,dead][@focus,help] target\n/cast [@focus,harm,nodead] Polymorph" } },
        { "Ice Block", "Stops your cast and blocks; press again to step out.", "#showtooltip Ice Block\n/stopcasting\n/cancelaura Ice Block\n/cast Ice Block" },
        { "Blink now", "Stops your cast and Blinks.", "#showtooltip Blink\n/stopcasting\n/cast Blink" },
        { "Wand", "Wand that a second press will not switch off.", "#showtooltip Shoot\n/cast !Shoot" },
        { "Decurse point", "Remove Lesser Curse on who you point at, else you.", "#showtooltip Remove Lesser Curse\n/cast [@mouseover,help,nodead][help,nodead][@player] Remove Lesser Curse" },
    },
    WARLOCK = {
        { "Send pet", "Your pet attacks your target.", "/petattack" },
        { "Pet back", "Calls your pet off.", "/petfollow\n/petpassive" },
        { "Bolt and send", "Shadow Bolt and your pet attacks.", "#showtooltip Shadow Bolt\n/petattack\n/cast Shadow Bolt" },
        { "Spell Lock", "Your felhunter locks your focus or target.", "#showtooltip Spell Lock\n/cast [@focus,harm,nodead][] Spell Lock" },
        { "Fear point", "Fears what you point at, or your target.", "#showtooltip Fear\n/cast [@mouseover,harm,nodead][] Fear" },
        { "Wand", "Wand that a second press will not switch off.", "#showtooltip Shoot\n/cast !Shoot" },
    },
    DRUID = {
        { "Heal point", "Healing Touch on who you point at, else your target, else you.", "#showtooltip Healing Touch\n/cast [@mouseover,help,nodead][help,nodead][@player] Healing Touch" },
        { "Rejuv point", "Rejuvenation the same way.", "#showtooltip Rejuvenation\n/cast [@mouseover,help,nodead][help,nodead][@player] Rejuvenation" },
        { "Uncurse point", "Remove Curse on who you point at, else you.", "#showtooltip Remove Curse\n/cast [@mouseover,help,nodead][help,nodead][@player] Remove Curse" },
        { "Bear", "Into Bear Form, and stays there on a second press.", "#showtooltip Bear Form\n/cast !Bear Form" },
        { "Travel", "Aquatic Form in water, Travel Form on land.", "#showtooltip\n/cast [swimming] !Aquatic Form; !Travel Form" },
    },
}

-- each macro's own picture, by class. Gems use the gem item's picture
local ICONS = {
    WARRIOR = { ["Charge"] = "Ability_Warrior_Charge", ["Interrupt"] = "Ability_Warrior_ShieldBash", ["Taunt point"] = "Spell_Nature_Reincarnation", ["Sunder"] = "Ability_Warrior_Sunder", ["Rend"] = "Ability_Gouge" },
    PALADIN = { ["Heal point"] = "Spell_Holy_HolyBolt", ["Flash point"] = "Spell_Holy_FlashHeal", ["Cleanse point"] = "Spell_Holy_Renew", ["Judge"] = "Spell_Holy_RighteousFury", ["Freedom"] = "Spell_Holy_SealOfValor" },
    HUNTER = { ["Mark and send"] = "Ability_Hunter_SniperShot", ["Pet"] = "Ability_Hunter_BeastCall", ["Pet back"] = "Ability_Hunter_Pet_Wolf", ["Shoot"] = "Ability_Whirlwind", ["Melee"] = "Ability_MeleeDamage" },
    ROGUE = { ["Strike"] = "Spell_Shadow_RitualOfSacrifice", ["Sneak"] = "Ability_Stealth", ["Kick focus"] = "Ability_Kick", ["Open"] = "Ability_CheapShot", ["Sap point"] = "Ability_Sap" },
    PRIEST = { ["Heal point"] = "Spell_Holy_FlashHeal", ["Renew point"] = "Spell_Holy_Renew", ["Shield point"] = "Spell_Holy_PowerWordShield", ["Dispel point"] = "Spell_Holy_DispelMagic", ["Wand"] = "Ability_ShootWand" },
    SHAMAN = { ["Heal point"] = "Spell_Nature_MagicImmunity", ["Quick heal"] = "Spell_Nature_HealingWaveLesser", ["Shock"] = "Spell_Nature_EarthShock", ["Wolf"] = "Spell_Nature_SpiritWolf" },
    MAGE = { ["Counter"] = "Spell_Frost_IceShock", ["Sheep point"] = "Spell_Nature_Polymorph", ["Sheep focus"] = "Spell_Nature_Polymorph", ["Ice Block"] = "Spell_Frost_Frost", ["Blink now"] = "Spell_Arcane_Blink", ["Wand"] = "Ability_ShootWand", ["Decurse point"] = "Spell_Nature_RemoveCurse" },
    WARLOCK = { ["Send pet"] = "Ability_GhoulFrenzy", ["Pet back"] = "Spell_Shadow_Cripple", ["Bolt and send"] = "Spell_Shadow_ShadowBolt", ["Spell Lock"] = "Spell_Shadow_MindRot", ["Fear point"] = "Spell_Shadow_Possession", ["Wand"] = "Ability_ShootWand" },
    DRUID = { ["Heal point"] = "Spell_Nature_HealingTouch", ["Rejuv point"] = "Spell_Nature_Rejuvenation", ["Uncurse point"] = "Spell_Holy_RemoveCurse", ["Bear"] = "Ability_Racial_BearForm", ["Travel"] = "Ability_Druid_TravelForm" },
    ALL = { ["Assist"] = "Ability_DualWield", ["Focus this"] = "Ability_EyeOfTheOwl" },
}
local GEM_ITEM = { Agate = 5514, Jade = 5513, Citrine = 8007, Ruby = 8008 }

local function Picture(m)
    if m.bodies then
        local get = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
        return (get and get(GEM_ITEM[m.gem])) or "INV_Misc_Gem_Emerald_01"
    end
    local class = select(2, UnitClass("player"))
    return (ICONS[class] and ICONS[class][m[1]]) or ICONS.ALL[m[1]] or "INV_Misc_QuestionMark"
end

local function Knows(name)
    if C_Spell and C_Spell.GetSpellInfo then return C_Spell.GetSpellInfo(name) ~= nil end
    return GetSpellInfo and GetSpellInfo(name) ~= nil
end

-- What the macro is made with. Once you know the spell, the question mark lets the game follow it (and swap between
-- two, like Charge and Intercept). Before that, and for gems and plain commands, it gets its own picture
function B.MacroIcon(m)
    if not m.bodies and m[3]:find("#showtooltip", 1, true) then
        local named = m[3]:match("#showtooltip[ \t]+([^\n]+)")
        local casts = named or m[3]:match("/cast ([^\n]+)") or ""
        for spell in casts:gsub("%b[]", ""):gmatch("[^;]+") do
            if Knows((spell:gsub("^[%s!]+", ""):gsub("%s+$", ""))) then return "INV_Misc_QuestionMark" end
        end
    end
    return Picture(m)
end

-- the mage's mana gem: one macro, for whichever gem you pick. Left click uses it, right click conjures it
B.GEMS = { { "Agate", 759 }, { "Jade", 3552 }, { "Citrine", 10053 }, { "Ruby", 10054 } }
local function GemBody(gem)
    return ("#showtooltip Mana %s\n/cast [btn:2] Conjure Mana %s\n/use [nobtn:2] Mana %s"):format(gem, gem, gem)
end
local function BestGem()
    local known = IsPlayerSpell or IsSpellKnown
    for i = #B.GEMS, 1, -1 do if known and known(B.GEMS[i][2]) then return B.GEMS[i][1] end end
    return B.GEMS[1][1]
end
function B.GemMacro()
    local m = { "Mana gem", "Left click uses the gem, right click conjures it. Pick which gem first.", gem = (B.DB and B.DB().manaGem) or BestGem(), bodies = {} }
    for _, g in ipairs(B.GEMS) do m.bodies[g[1]] = GemBody(g[1]) end
    m[3] = m.bodies[m.gem]
    return m
end

-- what is offered to this character: class first, then the ones for everyone
function B.StarterMacros(class)
    if not class then class = select(2, UnitClass("player")) end
    local out = {}
    if class == "MAGE" then out[1] = B.GemMacro() end
    for _, m in ipairs(CLASS[class] or {}) do out[#out + 1] = m end
    for _, m in ipairs(EVERYONE) do out[#out + 1] = m end
    return out
end

local function Trim(s) return (tostring(s or ""):gsub("%s+$", "")) end

-- "added": ours and on your list. "yours": another of that name. nil: not there
function B.MacroState(m)
    local i = GetMacroIndexByName and GetMacroIndexByName(m[1]) or 0
    if not i or i == 0 then return nil end
    local body = GetMacroBody(i)
    if Secret(body) then return "yours", i end
    for gem, ours in pairs(m.bodies or {}) do
        if Trim(body) == Trim(ours) then m.gem, m[3] = gem, ours; return "added", i end       -- the one it holds now
    end
    for _, was in ipairs(m.old or {}) do if Trim(body) == Trim(was) then return "added", i end end     -- one we made before: brought up to date
    return Trim(body) == Trim(m[3]) and "added" or "yours", i
end

local function Fighting()
    if InCombatLockdown and InCombatLockdown() then B.Print("Macros can be changed after the fight."); return true end
end

function B.MacroAdd(m)
    if Fighting() or B.MacroState(m) then return false end
    local _, mine = GetNumMacros()
    if (mine or 0) >= (MAX_CHARACTER_MACROS or 18) then B.Print("Your character's macro list is full: take one off first."); return false end
    CreateMacro(m[1], B.MacroIcon(m), m[3], true)
    B.Print(m[1] .. " added. Press Pick up, then click a button on your bar.")
    if m.hint then B.Print(m.hint) end
    return true
end

function B.MacroRemove(m)
    if Fighting() then return false end
    local state, i = B.MacroState(m)
    if state ~= "added" then return false end
    DeleteMacro(i)
    B.Print(m[1] .. " removed.")
    return true
end

-- choose the gem; one already on a bar changes where it sits
function B.SetGem(m, gem)
    if not (m.bodies and m.bodies[gem]) then return false end
    local state, i = B.MacroState(m)
    if state == "added" then
        if Fighting() then return false end
        EditMacro(i, nil, B.MacroIcon({ m[1], m[2], m.bodies[gem], bodies = m.bodies, gem = gem }), m.bodies[gem])
    end
    m.gem, m[3] = gem, m.bodies[gem]
    if B.DB then B.DB().manaGem = gem end
    return true
end

-- the game counts a gem macro as usable with no gem in your bags, so its button on our bars is greyed by us.
-- Looks only at our own buttons and only colours their picture
local dimmed = {}
local function Hidden(v) return issecretvalue and issecretvalue(v) end
local function GemMissing(slot)
    local kind = GetActionInfo(slot)
    if Hidden(kind) or kind ~= "macro" then return false end
    local name = GetActionText(slot)
    if not name or Hidden(name) then return false end
    local body = GetMacroBody(name)
    if not body or Hidden(body) then return false end
    local item = GEM_ITEM[body:match("^#showtooltip Mana (%a+)") or ""]
    if not item then return false end
    local have = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(item)
    return have ~= nil and not Hidden(have) and have == 0
end

function B.GemDim(button)
    local who = button.GetName and button:GetName()
    if not (button.icon and who and who:find("^BoxerUI")) then return end
    local slot = button._state_type == "action" and not Hidden(button._state_action) and tonumber(button._state_action)
    local ok, gone = false, false
    if slot then ok, gone = pcall(GemMissing, slot) end
    if ok and gone then
        dimmed[button] = true
        button.icon:SetDesaturated(true)
        button.icon:SetVertexColor(0.4, 0.4, 0.4)
    elseif dimmed[button] then
        dimmed[button] = nil
        button.icon:SetDesaturated(false)
        button.icon:SetVertexColor(1, 1, 1)
    end
end

function B.GemDimStart()
    local bars = LibStub and LibStub("LibActionButton-1.0", true)
    if not bars then return end
    local function All() for button in pairs(bars.buttonRegistry or {}) do B.GemDim(button) end end
    bars.RegisterCallback(B, "OnButtonUsable", function(_, button) B.GemDim(button) end)
    bars.RegisterCallback(B, "OnButtonUpdate", function(_, button) B.GemDim(button) end)
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "BAG_UPDATE_DELAYED")
    pcall(f.RegisterEvent, f, "PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", All)
    All()
end

local ui

local function Show()
    if not ui then return end
    local list = B.StarterMacros()
    local y = 0
    for i, m in ipairs(list) do
        local c = ui.cards[i]
        if not c then
            c = B.Card(ui.page, 672, 96)
            c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(36, 36); c.icon:SetPoint("TOPLEFT", 12, -10)
            c.name = B.Text(c, "GameFontNormalLarge", 58, 8, 150)
            c.about = B.Text(c, "GameFontHighlightSmall", 58, 30, 400, 2)
            c.body = B.Text(c, "GameFontDisableSmall", 14, 56, 672, 3)
            c.go = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
            c.go:SetSize(100, 22); c.go:SetPoint("TOPRIGHT", -10, -8)
            c.take = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
            c.take:SetSize(90, 22); c.take:SetPoint("RIGHT", c.go, "LEFT", -6, 0)
            c.take:SetText("Pick up")
            if B.GlassButton then B.GlassButton(c.go); B.GlassButton(c.take) end
            c.go:SetScript("OnClick", function()
                if B.MacroState(c.macro) == "added" then B.MacroRemove(c.macro) else B.MacroAdd(c.macro) end
                Show()
            end)
            c.take:SetScript("OnClick", function()
                local state, at = B.MacroState(c.macro)
                if state == "added" and not Fighting() then PickupMacro(at) end
            end)
            ui.cards[i] = c
        end
        c.macro = m
        if m.bodies and not c.gems then
            c.gems = {}
            for n, g in ipairs(B.GEMS) do
                local pick = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
                pick:SetSize(58, 20); pick:SetPoint("TOPLEFT", 214 + (n - 1) * 62, -9)
                if B.GlassButton then B.GlassButton(pick) end
                pick:SetScript("OnClick", function() B.SetGem(c.macro, g[1]); Show() end)
                c.gems[n] = pick
            end
        end        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y); c:SetPoint("RIGHT", ui.page, "RIGHT", -2, 0); c:Show()     -- the page's full width
        y = y + 100
        local state = B.MacroState(m)
        -- one already made gets the right picture too
        if state == "added" and not (InCombatLockdown and InCombatLockdown()) then
            local _, at = B.MacroState(m)
            EditMacro(at, nil, B.MacroIcon(m), m[3])
        end
        local art = Picture(m)
        c.icon:SetTexture(type(art) == "number" and art or "Interface\\Icons\\" .. art)
        c.name:SetText(m[1])
        c.about:SetText(state == "yours" and "|cffffd35aYou already have a macro by this name, so this one is left alone.|r" or m[2])
        c.body:SetText((m[3]:gsub("\n", "  |cff" .. BoxerUIAccent.hex .. "/|r  ")))
        c.go:SetText(state == "added" and "Remove" or "Add")
        for n, pick in ipairs(c.gems or {}) do
            local on = m.gem == B.GEMS[n][1]
            pick:SetText((on and "|cff" .. BoxerUIAccent.hex .. "" or "|cff8a93a0") .. B.GEMS[n][1] .. "|r")
            if on then pick:LockHighlight() else pick:UnlockHighlight() end
            pick:SetShown(m.bodies ~= nil)
        end
        c.go:SetShown(state ~= "yours")
        c.take:SetShown(state == "added")
    end
end

B.pages = B.pages or {}
B.pages[#B.pages + 1] = {
    key = "macros", label = "Starter macros", icon = "keybind",
    about = "Macros for your class. Add the ones you want, then pick one up and drop it on a bar.",
    build = function(f) ui = { page = f, cards = {} } end,
    refresh = Show,
}
