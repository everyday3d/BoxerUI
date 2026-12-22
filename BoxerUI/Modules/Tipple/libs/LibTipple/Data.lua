-- Made from Tipple\libs\LibTipple\Data.lua by tools/sync_boxerui.ps1: change it there, not here.
-- lib-tipple's shelves. The data\*.lua files (shared with BoxerUI) fill them: each record is text, parsed when asked for.
local ADDON, host = ...
if host.B.ModuleSkip('Tipple', 'tipple') then return end
host.mods = host.mods or {}
host.mods.Tipple = host.mods.Tipple or { embeddedIn = 'BoxerUI', host = host }
local ns = host.mods.Tipple
ns.dataset = { quests = {}, npcs = {}, objects = {}, items = {}, fields = {}, count = {} }
