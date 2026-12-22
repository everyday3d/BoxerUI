-- BoxerUI's backup: the first time BoxerUI runs, before it changes anything, it keeps a copy of the saved settings of every addon it
-- works with (Pillbox, Gabby, Bagtastic, ...). `/boxer restore` puts them all back, so going back is one command and a /reload.
-- `/boxer backup` takes a newer copy ("latest") without touching the first one ("original").
local ADDON, ns = ...
local B = ns.B

-- the saved-variable tables of the addons BoxerUI works with (not the "Seen" lists, not big caches, not BoxerUI's own)
B.BACKUP_VARS = {
    "PillboxUFDB", "BagtasticDB", "LazyBagsDB", "GabbyDB", "TippleDB", "LibTippleDB", "CubbyholeDB", "DeepsterDB", "TrueNorthDB",
    "SkillbenchDB", "BragBookDB", "GlassSkinDB", "ForeverLazyDB", "ForeverLazyPillboxDB", "HeyoDB", "LazyShamanDB", "LazyRiderDB",
    "PallyativeDB",
    "QuestieConfig", "QuestieConfigCharacter",      -- Questie, when it is installed (its tracker is part of the layout)
}

local function Copy(v, seen, depth)
    if type(v) ~= "table" then
        if type(v) == "function" or type(v) == "userdata" or type(v) == "thread" then return nil end
        return v
    end
    seen = seen or {}
    if seen[v] or (depth or 0) > 40 then return nil end
    seen[v] = true
    local out = {}
    for k, x in pairs(v) do
        local ck = Copy(k, seen, (depth or 0) + 1)
        local cx = Copy(x, seen, (depth or 0) + 1)
        if ck ~= nil and cx ~= nil then out[ck] = cx end
    end
    seen[v] = nil
    return out
end
B.CopyTable = Copy

local function Stamp() return (date and date("%Y-%m-%d %H:%M")) or "" end

-- take a copy: which = "original" (only when there is none yet) or "latest"
function B.TakeBackup(which)
    local db = B.DB()
    db.backup = db.backup or {}
    which = which == "latest" and "latest" or "original"
    if which == "original" and db.backup.original then return false end
    local snap, n = { time = Stamp(), vars = {} }, 0
    for _, name in ipairs(B.BACKUP_VARS) do
        local t = _G[name]
        if type(t) == "table" then snap.vars[name] = Copy(t); n = n + 1 end
    end
    snap.count = n
    db.backup[which] = snap
    return true, n
end

function B.HasBackup(which)
    local b = B.DB().backup
    return b and b[which == "latest" and "latest" or "original"] and true or false
end

function B.BackupInfo(which)
    local b = B.DB().backup
    local s = b and b[which == "latest" and "latest" or "original"]
    if not s then return nil end
    return s.time, s.count
end

-- put a copy back: each live table is emptied and refilled in place, so the addon that holds it sees the old settings
function B.RestoreBackup(which)
    local b = B.DB().backup
    local s = b and b[which == "latest" and "latest" or "original"]
    if not s then return false end
    local n = 0
    for name, saved in pairs(s.vars) do
        local live = _G[name]
        local fresh = Copy(saved)
        if type(live) == "table" then
            for k in pairs(live) do live[k] = nil end
            for k, v in pairs(fresh) do live[k] = v end
        else
            _G[name] = fresh
        end
        n = n + 1
    end
    B.Print(string.format("%d addon(s) put back as they were on %s. Type /reload to finish.", n, s.time or "?"))
    return true, n
end

-- the first run: keep a copy before anything is changed
function B.BackupFirstRun()
    local ok, n = B.TakeBackup("original")
    if ok then B.Print(string.format("kept a copy of the settings of %d addon(s). /boxer restore puts them back.", n)) end
end
