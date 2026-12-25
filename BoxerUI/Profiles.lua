-- Settings for one character. By default every character shares the account's settings. Here a character can keep its own for
-- BoxerUI itself (panels, bars, info bar, ...) and for any built-in module, each one on its own: the settings are swapped in
-- when the character logs in and put back when it leaves, so the module never knows (it keeps using the same saved table).
-- Everything is kept under BoxerUIDB.chars["Name-Realm"].
local ADDON, ns = ...
local B = ns.B

-- what can be per character: BoxerUI's own settings, and the saved tables of the modules
B.SCOPES = {
    { key = "boxer",      name = "BoxerUI (panels, bars, info bar, ...)", vars = nil },
    { key = "pillbox",    name = "Pillbox UF",  vars = { "PillboxUFDB" } },
    { key = "gabby",      name = "Gabby",       vars = { "GabbyDB" } },
    { key = "bagtastic",  name = "Bagtastic",   vars = { "BagtasticDB", "LazyBagsDB" } },
    { key = "tipple",     name = "Tipple",      vars = { "TippleDB" } },
    { key = "cubbyhole",  name = "Cubbyhole",   vars = { "CubbyholeDB" } },
    { key = "deepster",   name = "Deepster",    vars = { "DeepsterDB" } },
    { key = "truenorth",  name = "TrueNorth",   vars = { "TrueNorthDB" } },
    { key = "skillbench", name = "Skillbench",  vars = { "SkillbenchDB" } },
    { key = "bragbook",   name = "Brag Book",   vars = { "BragBookDB" } },
    { key = "pallyative", name = "Pallyative",  vars = { "PallyativeDB" } },
    { key = "heyo",       name = "Heyo",        vars = { "HeyoDB" } },
    { key = "lazyshaman", name = "Shaman",  vars = { "LazyShamanDB" } },
    { key = "lazyrider",  name = "Riding set",   vars = { "LazyRiderDB" } },
    { key = "glass",      name = "Glass Skin",  vars = { "GlassSkinDB" } },
}
-- these stay for the whole account: the list of characters, the backup, and which modules are built in (that has to be known
-- before anything loads)
local RESERVED = { chars = true, backup = true, embed = true, carry = true, migrated = true, handed = true,
    own = true, fetch = true, choice = true, off = true, gaveBack = true }

local stash = {}        -- scope key -> the account's settings while this character's own are in place

local function Copy(v) return B.CopyTable(v) end

function B.CharKey()
    local name = UnitName and UnitName("player") or "?"
    local realm = GetRealmName and GetRealmName() or ""
    return name .. "-" .. realm
end

local function Chars()
    local db = B.DB()
    db.chars = db.chars or {}
    return db.chars
end
local function Me()
    local c = Chars()
    local k = B.CharKey()
    c[k] = c[k] or { per = {}, data = {} }
    c[k].per, c[k].data = c[k].per or {}, c[k].data or {}
    return c[k]
end

local function Scope(key) for _, s in ipairs(B.SCOPES) do if s.key == key then return s end end end

-- the settings of a scope as they are right now (a copy)
local function Take(scope)
    local out = {}
    if scope.key == "boxer" then
        for k, v in pairs(B.DB()) do if not RESERVED[k] then out[k] = Copy(v) end end
    else
        for _, name in ipairs(scope.vars) do
            local t = _G[name]
            if type(t) == "table" then out[name] = Copy(t) end
        end
    end
    return out
end

-- add the flight times of another table to this one (a route it already has is left as it is, unless `newer` wins)
function B.MergeFlights(into, times, newer)
    if type(into) ~= "table" or type(times) ~= "table" or not next(times) then return end
    into.flightTimes = type(into.flightTimes) == "table" and into.flightTimes or {}
    for route, rec in pairs(times) do
        if type(rec) == "table" and rec.avg and (newer ~= false or not into.flightTimes[route]) then
            into.flightTimes[route] = Copy(rec)
        end
    end
end

-- Forever Lazy times flights too: take over the routes it knows while both are loaded, so none is timed twice
function B.AdoptFlights()
    local lazy = _G.ForeverLazyDB
    if type(lazy) ~= "table" or type(_G.PillboxUFDB) ~= "table" then return end
    B.MergeFlights(_G.PillboxUFDB, lazy.flightTimes, false)
    for _, group in ipairs({ { lazy.global }, lazy.chars or {}, lazy.profiles or {} }) do
        for _, p in pairs(group) do B.MergeFlights(_G.PillboxUFDB, p.flightTimes, false) end
    end
end

-- put settings in place, in the table the addon already holds
local function Put(scope, data)
    if scope.key == "boxer" then
        local db = B.DB()
        for k in pairs(db) do if not RESERVED[k] then db[k] = nil end end
        for k, v in pairs(data) do db[k] = Copy(v) end
    else
        for _, name in ipairs(scope.vars) do
            local live = _G[name]
            local fresh = data[name] and Copy(data[name]) or {}
            -- how long a flight takes is a fact, not a setting: what one character has timed, they all know
            if name == "PillboxUFDB" and type(live) == "table" then B.MergeFlights(fresh, live.flightTimes) end
            if type(live) == "table" then
                for k in pairs(live) do live[k] = nil end
                for k, v in pairs(fresh) do live[k] = v end
            else
                _G[name] = fresh
            end
        end
    end
end

local function Enter(scope)
    if stash[scope.key] then return end
    local me = Me()
    if not me.data[scope.key] then me.data[scope.key] = Take(scope) end      -- the first time: start from what it has now
    stash[scope.key] = Take(scope)
    Put(scope, me.data[scope.key])
end
local function Leave(scope)
    if not stash[scope.key] then return end
    Me().data[scope.key] = Take(scope)
    Put(scope, stash[scope.key])
    stash[scope.key] = nil
end

function B.IsPerChar(key) return Me().per[key] == true end

-- tick or untick one scope for this character; it takes effect for the module after a /reload
function B.SetPerChar(key, on)
    local scope = Scope(key)
    if not scope then return false end
    local me = Me()
    if on then me.per[key] = true; Enter(scope) else me.per[key] = nil; Leave(scope) end
    if B.Refresh then B.Refresh() end
    return true
end

-- the other characters that have their own settings to copy from, as "Name-Realm"
function B.CopySources()
    local mine, out = B.CharKey(), {}
    for k, c in pairs(Chars()) do
        if k ~= mine and c.data and next(c.data) then out[#out + 1] = k end
    end
    table.sort(out)
    return out
end

-- give this character the settings another one keeps, for the scopes this character has ticked
function B.CopyFromChar(from)
    local src = Chars()[from]
    if not (src and src.data) then return false, 0 end
    local me, n = Me(), 0
    for _, scope in ipairs(B.SCOPES) do
        if me.per[scope.key] and src.data[scope.key] then
            me.data[scope.key] = Copy(src.data[scope.key])
            if stash[scope.key] then Put(scope, me.data[scope.key]) end
            n = n + 1
        end
    end
    if n > 0 then B.Print(string.format("took %d group(s) of settings from %s. Type /reload to finish.", n, from)) end
    return true, n
end

-- on login: every ticked scope swaps in; on logout: they are saved and the account's settings go back
-- a module that now runs inside BoxerUI starts from the settings its separate addon had: the copy taken when it was handed over,
-- or else the first-run backup. Once for each saved table.
function B.Migrate()
    local d = BoxerUIDB
    if not d then return end
    if d.choice == "default" then return end          -- asked on arrival, and they wanted a fresh start (Import.lua)
    d.migrated = d.migrated or {}
    local orig = d.backup and d.backup.original and d.backup.original.vars
    for _, s in ipairs(B.SCOPES) do
        if s.vars and B.embedded[s.key] then
            for _, var in ipairs(s.vars) do
                if not d.migrated[var] then
                    local from = (d.carry and d.carry[var]) or (orig and orig[var])
                    if type(from) == "table" then _G[var] = Copy(from); d.migrated[var] = true end
                end
            end
        end
    end
end

function B.ProfilesStart()
    local me = Me()
    for _, scope in ipairs(B.SCOPES) do if me.per[scope.key] then Enter(scope) end end
end
function B.ProfilesStop()
    for _, scope in ipairs(B.SCOPES) do Leave(scope) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGOUT")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" and arg == ADDON then
        self:UnregisterEvent("ADDON_LOADED")
        if B.ImportAtLoad then pcall(B.ImportAtLoad) end
        pcall(B.Migrate)
        B.ProfilesStart()
    elseif event == "PLAYER_LOGIN" then
        pcall(B.AdoptFlights)
    elseif event == "PLAYER_LOGOUT" then
        pcall(B.AdoptFlights)
        B.ProfilesStop()
    end
end)
