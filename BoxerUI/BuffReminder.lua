-- Your own long buffs: it learns the ones you put on yourself (five minutes or longer), and shows an icon when one is about
-- to run out or has gone. Click it to cast it again, right click to be left alone about it until you next cast it.
-- Out of combat only (the game hides buffs and refuses new buttons in a fight). Off to start with.
local ADDON, ns = ...
local B = ns.B

local WARN, LONG, MOST = 60, 300, 4

function B.BuffsOn() return B.DB().buffRemind == true end

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function Mine()
    local db = B.DB()
    db.buffs = db.buffs or {}
    local who = tostring(UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName() or "")
    db.buffs[who] = db.buffs[who] or {}
    return db.buffs[who]
end

local function Known(id)
    local f = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell
    return f and f(id) and true or false
end

local snoozed = {}

-- learn what is up, and say what is missing or nearly gone: { { name, icon, left } }
function B.BuffsDue()
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return {} end
    -- asking while buffs are hidden is an error in itself, so ask first whether they are
    if InCombatLockdown and InCombatLockdown() then return {} end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return {} end
    local have, list = {}, Mine()
    for i = 1, 40 do
        local a = get("player", i, "HELPFUL")
        if not a then break end
        if Secret(a.name) or Secret(a.duration) or Secret(a.expirationTime) or Secret(a.spellId) then return {} end
        have[a.name] = (a.expirationTime or 0) > 0 and a.expirationTime - GetTime() or math.huge
        if (a.duration or 0) >= LONG and a.isFromPlayerOrPlayerPet and Known(a.spellId) then
            list[a.name] = a.icon
            snoozed[a.name] = nil
        end
    end
    local due = {}
    for name, icon in pairs(list) do
        local left = have[name]
        if not snoozed[name] and (not left or left < WARN) then due[#due + 1] = { name = name, icon = icon, left = left } end
    end
    table.sort(due, function(a, b) return a.name < b.name end)
    return due
end

local holder, buttons = nil, {}

local function Build()
    holder = CreateFrame("Frame", "BoxerUIBuffs", UIParent)
    holder:SetSize(MOST * 44, 40); holder:SetPoint("CENTER", 0, -90)
    for i = 1, MOST do
        local b = CreateFrame("Button", "BoxerUIBuff" .. i, holder, "SecureActionButtonTemplate")
        b:SetSize(36, 36); b:SetPoint("LEFT", (i - 1) * 42, 0)
        b:RegisterForClicks("AnyUp", "AnyDown")
        b:SetAttribute("type1", "spell"); b:SetAttribute("unit", "player")
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints(); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.word = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.word:SetPoint("TOP", b, "BOTTOM", 0, -2)
        b:HookScript("OnClick", function(self, button)
            if button == "RightButton" and self.spell then snoozed[self.spell] = true; B.BuffCheck() end
        end)
        b:SetScript("OnEnter", function(self)
            if not self.spell then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.spell)
            GameTooltip:AddLine("Click to cast it again. Right click to drop the reminder until you next cast it.", 0.8, 0.85, 0.9, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        buttons[i] = b
    end
    -- the game itself puts the whole row away when a fight starts
    if RegisterStateDriver then RegisterStateDriver(holder, "visibility", "[combat] hide; show") end
end

function B.BuffCheck()
    if InCombatLockdown and InCombatLockdown() then return end
    local due = B.BuffsOn() and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) and B.BuffsDue() or {}
    if not holder then
        if #due == 0 then return end
        Build()
    end
    for i, b in ipairs(buttons) do
        local d = due[i]
        b.spell = d and d.name
        if d then
            b:SetAttribute("spell", d.name)
            b.icon:SetTexture(d.icon)
            if b.icon.SetDesaturated then b.icon:SetDesaturated(not d.left) end
            b.word:SetText(d.left and (math.max(0, math.floor(d.left)) .. "s") or "gone")
            b:Show()
        else b:Hide() end
    end
end

function B.SetBuffs(on)
    B.DB().buffRemind = on and true or false
    B.Print("Buff reminder " .. (on and "on: cast your buffs once and I'll remember them" or "off"))
    B.BuffCheck()
end

function B.BuffsStart()
    local acc = 0
    local clock = CreateFrame("Frame")
    clock:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 1 then return end
        acc = 0
        if B.BuffsOn() or holder then B.BuffCheck() end
    end)
end
