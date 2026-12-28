-- Mail between your own characters, on top of the game's own mailbox: a list of your characters and trusted names beside the
-- Send tab, a question before anything goes to a name it does not know, attaching many stacks at once, and a subject for
-- gold. Nothing of the game's is replaced or overridden: names and subjects are typed into its boxes, items are picked up
-- and put in its slots, and the question is a button of our own lying over Send.
local ADDON, ns = ...
local B = ns.B

local ROWS, ROW_H = 14, 18

local function DB()
    local db = B.DB()
    db.mail = db.mail or {}
    db.mail.chars = db.mail.chars or {}
    db.mail.contacts = db.mail.contacts or {}
    return db.mail
end

local function Other()       -- the addon of the same purpose does the job when it is there
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded and loaded("ForeverMailManager") and true or false
end
function B.MailOn() return DB().on ~= false and not Other() end
function B.SetMail(on) DB().on = on and true or false; B.MailUpdate() end
function B.MailAsks() return DB().ask ~= false end
function B.SetMailAsks(on) DB().ask = on and true or false; B.MailUpdate() end

local function Norm(name)
    return (tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower())
end

--------------------------------------------------------------------------------
-- Who is who
--------------------------------------------------------------------------------
-- this server gives a character two names ("Tank Hanks"): the second arrives as the realm part of the name
local function MyName()
    local ok, first, second
    if UnitFullName then ok, first, second = pcall(UnitFullName, "player") end
    if ok and first and second and second ~= "" then return first .. " " .. second, first end
    local name = UnitName and UnitName("player")
    return name, name
end

local function Professions()
    local out = {}
    if not (GetNumSkillLines and GetSkillLineInfo) then return out end
    local inside = false
    for i = 1, GetNumSkillLines() do
        local name, header, _, rank = GetSkillLineInfo(i)
        if header then inside = name == (TRADE_SKILLS or "Professions")
        elseif inside then out[#out + 1] = name .. " " .. (rank or 0) end
    end
    return out
end

function B.MailRecord()
    local full = MyName()
    if not full then return end
    local c = DB().chars[Norm(full)] or {}
    DB().chars[Norm(full)] = c
    c.name = full
    c.class = UnitClass and select(2, UnitClass("player")) or c.class
    c.level = UnitLevel and UnitLevel("player") or c.level
    c.faction = UnitFactionGroup and UnitFactionGroup("player") or c.faction
    local money = GetMoney and GetMoney()
    if type(money) == "number" and not (issecretvalue and issecretvalue(money)) then c.money = money end
    local profs = Professions()
    if #profs > 0 then c.profs = profs end
end

-- characters the bags already know about, so the list is not empty on the first day
local function FromBags()
    local root = _G.BagtasticDB
    for _, c in pairs(root and root.inv or {}) do
        local name = type(c) == "table" and (c.full or c.name)
        if name and not DB().chars[Norm(name)] then
            DB().chars[Norm(name)] = { name = name, class = c.class, money = c.money, faction = c.faction }
        end
    end
end

function B.MailCharacters()
    local me, out = Norm((MyName())), {}
    local side = UnitFactionGroup and UnitFactionGroup("player")
    for key, c in pairs(DB().chars) do
        if key ~= me and not c.hidden and (not c.faction or not side or c.faction == side) then out[#out + 1] = c end
    end
    table.sort(out, function(a, b) if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end return a.name < b.name end)
    return out
end

function B.MailContacts()
    local out = {}
    for _, name in pairs(DB().contacts) do out[#out + 1] = name end
    table.sort(out)
    return out
end

local confirmed = {}       -- names you said yes to, for this session
local function Friend(key)
    local f = C_FriendList
    if not (f and f.GetNumFriends and f.GetFriendInfoByIndex) then return false end
    for i = 1, f.GetNumFriends() or 0 do
        local info = f.GetFriendInfoByIndex(i)
        if info and Norm(info.name) == key then return true end
    end
    return false
end
function B.MailKnown(name)
    local key = Norm(name)
    if key == "" or confirmed[key] or DB().contacts[key] or Friend(key) then return true end
    if DB().chars[key] then return true end
    for _, c in pairs(DB().chars) do
        if Norm(c.name:match("^(%S+)")) == key then return true end
    end
    return false
end

function B.MailAddContact(name)
    if Norm(name) == "" then return end
    DB().contacts[Norm(name)] = (name:gsub("^%s+", ""):gsub("%s+$", ""))
    B.MailUpdate()
end
function B.MailRemove(name, isChar)
    if isChar then
        local c = DB().chars[Norm(name)]
        if c then c.hidden = true end
    else DB().contacts[Norm(name)] = nil end
    B.MailUpdate()
end
function B.MailUnhide()
    for _, c in pairs(DB().chars) do c.hidden = nil end
    B.MailUpdate()
end

--------------------------------------------------------------------------------
-- Many stacks at once
--------------------------------------------------------------------------------
local function Slots() return ATTACHMENTS_MAX_SEND or 12 end
local function Kind(id)
    if not (GetItemInfoInstant and id) then return end
    local _, _, _, _, _, class, sub = GetItemInfoInstant(id)
    return class, sub
end

-- mode: "item" every stack of it, "kind" everything of its kind, "others" its kind but not it
function B.MailAttach(bag, slot, mode)
    local c = C_Container
    local picked = c and c.GetContainerItemInfo(bag, slot)
    local id = picked and picked.itemID
    if not (id and ClickSendMailItemButton and GetSendMailItem) or (CursorHasItem and CursorHasItem()) then return 0 end
    local class, sub = Kind(id)
    if mode == "others" then       -- the click itself may have put it in: out again
        for i = 1, Slots() do
            local _, have = GetSendMailItem(i)
            if have == id then ClickSendMailItemButton(i, true) end
        end
    end
    local at, done, left = 1, 0, 0
    for b = 0, 4 do
        for s = 1, c.GetContainerNumSlots(b) or 0 do
            local info = c.GetContainerItemInfo(b, s)
            local match = false
            if info and not info.isLocked and not info.isBound then
                if mode == "item" then match = info.itemID == id
                else
                    local ic, is = Kind(info.itemID)
                    match = class ~= nil and ic == class and is == sub and not (mode == "others" and info.itemID == id)
                end
            end
            if match then
                while at <= Slots() and GetSendMailItem(at) do at = at + 1 end
                if at <= Slots() then
                    c.PickupContainerItem(b, s)
                    ClickSendMailItemButton(at)
                    at, done = at + 1, done + 1
                else left = left + 1 end
            end
        end
    end
    if B.Print then
        B.Print(string.format("attached %d stack%s", done, done == 1 and "" or "s")
            .. (left > 0 and string.format(", %d more did not fit: send and click again", left) or ""))
    end
    return done, left
end

local function Sending() return _G.SendMailFrame and SendMailFrame.IsVisible and SendMailFrame:IsVisible() and true or false end      -- (shown is not enough: it stays so in a closed mailbox)

-- the bag and slot of the item under the mouse, in our bag window or the game's
local function Under()
    local f
    if GetMouseFoci then f = GetMouseFoci()[1] elseif GetMouseFocus then f = GetMouseFocus() end
    if not f then return end
    if f.flBag then return f.flBag, f.flSlot end
    local name = f.GetName and f:GetName()
    if name and name:find("^ContainerFrame") then
        local bag = f.GetBagID and f:GetBagID() or (f.GetParent and f:GetParent() and f:GetParent():GetID())
        return bag, f.GetID and f:GetID()
    end
end

local function Clicked(button)
    if button ~= "RightButton" or not (B.MailOn() and Sending()) then return end
    local mode = (IsShiftKeyDown() and "item") or (IsControlKeyDown() and "kind") or (IsAltKeyDown() and "others")
    if not mode then return end
    local bag, slot = Under()
    if not (bag and slot) then return end
    local function Go()
        if StackSplitFrame and StackSplitFrame.IsShown and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end
        B.MailAttach(bag, slot, mode)
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.05, Go) else Go() end
end

--------------------------------------------------------------------------------
-- A subject for gold
--------------------------------------------------------------------------------
function B.MailGoldText(copper)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = g .. "g" end
    if s > 0 then out[#out + 1] = s .. "s" end
    if c > 0 then out[#out + 1] = c .. "c" end
    return table.concat(out, " ")
end

local written           -- the subject we put there, so one you typed is never touched
local function Subject()
    local box = _G.SendMailSubjectEditBox
    if not (box and MoneyInputFrame_GetCopper and _G.SendMailMoney) then return end
    local now = box:GetText() or ""
    if now ~= "" and now ~= written then return end
    local copper = MoneyInputFrame_GetCopper(SendMailMoney) or 0
    local items = false
    for i = 1, Slots() do if GetSendMailItem and GetSendMailItem(i) then items = true; break end end
    local cod = _G.SendMailCODButton and SendMailCODButton.GetChecked and SendMailCODButton:GetChecked()
    local want = (copper > 0 and not items and not cod) and B.MailGoldText(copper) or ""
    if want ~= now then box:SetText(want) end
    written = want
end

--------------------------------------------------------------------------------
-- The question before a new name
--------------------------------------------------------------------------------
local function Glass(f)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
    f:SetBackdropBorderColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3], 0.9)
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, -7)       -- a fill of our own, whatever the skin does to backdrops
    fill:SetPoint("TOPLEFT", 1, -1); fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(0.04, 0.04, 0.06, 0.96)
end

local guard, ask
local function Guard()
    local send, box = _G.SendMailMailButton, _G.SendMailNameEditBox
    local name = box and box:GetText() or ""
    local need = send and B.MailAsks() and Sending() and not B.MailKnown(name)
    if not need then
        if guard then guard:Hide() end
        if ask then ask:Hide() end
        return
    end
    if not guard then
        guard = CreateFrame("Button", "BoxerUIMailGuard", _G.SendMailFrame, "UIPanelButtonTemplate")
        guard:SetAllPoints(send)
        guard:SetFrameLevel((send:GetFrameLevel() or 1) + 10)
        guard:SetText("Send?")
        guard:SetScript("OnClick", function()
            if not ask then
                ask = CreateFrame("Frame", nil, guard, "BackdropTemplate")
                Glass(ask)
                ask:SetSize(250, 70)
                ask:SetPoint("BOTTOMRIGHT", guard, "TOPRIGHT", 0, 6)
                ask:SetFrameStrata("DIALOG")
                ask.text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                ask.text:SetPoint("TOPLEFT", 8, -8); ask.text:SetPoint("TOPRIGHT", -8, -8)
                local yes = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
                yes:SetSize(130, 22); yes:SetPoint("BOTTOMLEFT", 8, 8); yes:SetText("Yes, that is them")
                yes:SetScript("OnClick", function() confirmed[Norm(SendMailNameEditBox:GetText())] = true; Guard() end)
                local no = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
                no:SetSize(90, 22); no:SetPoint("BOTTOMRIGHT", -8, 8); no:SetText("No")
                no:SetScript("OnClick", function() ask:Hide() end)
            end
            ask.text:SetText("You have not mailed |cffffd100" .. (SendMailNameEditBox:GetText() or "") .. "|r before. Is the name right? Then press Send.")
            ask:Show()
        end)
    end
    guard:SetShown(send:IsShown())
end

--------------------------------------------------------------------------------
-- The list beside the mailbox
--------------------------------------------------------------------------------
local panel, rows, offset = nil, {}, 0
local function Lines()
    local out = { { head = "My characters" } }
    for _, c in ipairs(B.MailCharacters()) do out[#out + 1] = { name = c.name, c = c } end
    out[#out + 1] = { head = "Trusted" }
    for _, n in ipairs(B.MailContacts()) do out[#out + 1] = { name = n } end
    return out
end

local function Fill()
    if not panel then return end
    local lines = Lines()
    offset = math.max(0, math.min(offset, #lines - ROWS))
    for i = 1, ROWS do
        local row, line = rows[i], lines[i + offset]
        row.line = line
        if not line then row:Hide()
        else
            if line.head then
                row.text:SetText(line.head); row.text:SetTextColor(BoxerUIAccent[1], BoxerUIAccent[2], BoxerUIAccent[3])
                row.right:SetText("")
            else
                local c = line.c
                local col = c and c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
                row.text:SetText(line.name)
                if col then row.text:SetTextColor(col.r, col.g, col.b) else row.text:SetTextColor(1, 1, 1) end
                row.right:SetText(c and c.level and tostring(c.level) or "")
            end
            row:Show()
        end
    end
end

local function BuildPanel()
    panel = CreateFrame("Frame", "BoxerUIMailList", UIParent, "BackdropTemplate")
    panel:SetFrameStrata("HIGH")
    Glass(panel)
    panel:SetSize(180, ROWS * ROW_H + 40)
    panel:SetPoint("TOPLEFT", _G.MailFrame, "TOPRIGHT", 6, -10)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, way) offset = offset - way * 3; Fill() end)
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(170, ROW_H)
        row:SetPoint("TOPLEFT", 5, -6 - (i - 1) * ROW_H)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 4, 0); row.text:SetWidth(132); row.text:SetJustifyH("LEFT"); row.text:SetWordWrap(false)
        row.right = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.right:SetPoint("RIGHT", -4, 0)
        row:SetScript("OnClick", function(self, button)
            local line = self.line
            if not (line and line.name) then return end
            if button == "RightButton" then B.MailRemove(line.name, line.c ~= nil)
            elseif _G.SendMailNameEditBox then SendMailNameEditBox:SetText(line.name); Guard() end
        end)
        row:SetScript("OnEnter", function(self)
            local line = self.line
            if not (line and line.name and GameTooltip) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(line.name)
            local c = line.c
            if c and c.money and GetCoinTextureString then GameTooltip:AddLine(GetCoinTextureString(c.money), 1, 1, 1) end
            for _, p in ipairs(c and c.profs or {}) do GameTooltip:AddLine(p, 0.8, 0.8, 0.8) end
            GameTooltip:AddLine(c and "Right-click to hide" or "Right-click to remove", 0.5, 0.5, 0.5)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        rows[i] = row
    end
    local add = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    add:SetSize(100, 20); add:SetPoint("BOTTOMLEFT", 6, 6); add:SetText("Trust name")
    add:SetScript("OnClick", function() if _G.SendMailNameEditBox then B.MailAddContact(SendMailNameEditBox:GetText() or "") end end)
    local back = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    back:SetSize(64, 20); back:SetPoint("BOTTOMRIGHT", -6, 6); back:SetText("Unhide")
    back:SetScript("OnClick", function() B.MailUnhide() end)
end

function B.MailUpdate()
    if not (B.MailOn() and _G.MailFrame and Sending()) then
        if panel then panel:Hide() end
        if guard then guard:Hide() end
        return
    end
    if not panel then BuildPanel() end
    panel:Show()
    Fill()
    Guard()
end

local watch = CreateFrame("Frame")
local since, was = 0, false
watch:SetScript("OnUpdate", function(_, dt)
    since = since + (dt or 0)
    if since < 0.1 then return end
    since = 0
    local open = Sending() and B.MailOn()
    if open ~= was then was = open and true or false; B.MailUpdate() end
    if open then Subject(); Guard() end
end)
watch:SetScript("OnEvent", function(_, event, arg)
    if event == "GLOBAL_MOUSE_UP" then Clicked(arg); return end
    if event == "PLAYER_LOGIN" then FromBags() end
    B.MailRecord()
end)
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_MONEY", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "PLAYER_LOGOUT", "GLOBAL_MOUSE_UP" }) do
    pcall(watch.RegisterEvent, watch, e)
end
