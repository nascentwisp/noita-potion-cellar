-- The mod's version (files/version.lua): three numbers, the same as the newest heading of
-- docs/CHANGELOG.md, and shown as the last line of the mod settings.
-- settings.lua has the version written in it too, and can't take it from files/version.lua:
-- for a Workshop subscriber the settings menu can't load the mod's own files (seen with the
-- sister mod, whose line read "Version ?" for every subscriber of three releases). So here
-- settings.lua is run as the game runs it, and every file it asks for is noted.
dofile("tests/support/stubs.lua")
load_mod()
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
check(type(POTION_CELLAR_VERSION) == "string" and POTION_CELLAR_VERSION:match("^%d+%.%d+%.%d+$"), "the version is three numbers: " .. tostring(POTION_CELLAR_VERSION))
check(PC.VERSION == POTION_CELLAR_VERSION, "the mod knows it")
local newest
for line in io.lines("docs/CHANGELOG.md") do
  newest = newest or line:match("^## (%d+%.%d+%.%d+)%s*$")
end
check(newest == POTION_CELLAR_VERSION, "docs/CHANGELOG.md's newest heading is this version: " .. tostring(newest))

-- the mod settings, read without the mod's files: no global of the mod's is there to lean on
local asked = {}
local function note(path) asked[#asked + 1] = tostring(path) end
local env = setmetatable({ dofile = note, dofile_once = note, loadfile = note, ModTextFileGetContent = note,
  MOD_SETTING_SCOPE_RUNTIME = 1, MOD_SETTING_SCOPE_NEW_GAME = 0, POTION_CELLAR_VERSION = false, PC = false }, { __index = _G })
local fn = assert(loadfile("settings.lua")); setfenv(fn, env); fn()
check(table.concat(asked, ", ") == "data/scripts/lib/mod_settings.lua", "settings.lua loads the game's menu library and none of the mod's own files: " .. table.concat(asked, ", "))
local last = env.mod_settings[#env.mod_settings]
check(last.id == "version" and last.not_setting and last.ui_name == "Version " .. POTION_CELLAR_VERSION,
  "the mod settings end with the version, the same one as files/version.lua, without loading that file: " .. tostring(last.ui_name))
io.write("\nall checks passed\n")
