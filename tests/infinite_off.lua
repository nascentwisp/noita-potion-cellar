-- "Infinite Cellar" is switched off (asked for in play: it was for trying things out): the
-- settings menu has no such line, and a value kept from before changes nothing. The code is
-- kept: tests/infinite.lua switches it on.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
check(PC.INFINITE_SETTING == false, "the switch is off")
local menu = io.open("settings.lua", "rb"):read("*a")
check(menu:find("local INFINITE_SETTING = false", 1, true), "and settings.lua's too")
-- (the menu as the game reads it: settings.lua run with the game's menu library stood in for)
local ids = {}
local env = setmetatable({ dofile = function() end, MOD_SETTING_SCOPE_RUNTIME = 1, MOD_SETTING_SCOPE_NEW_GAME = 0, ModSettingGet = function() end,
  ModTextFileGetContent = function() return nil end }, { __index = _G })
local fn = assert(loadfile("settings.lua"))
setfenv(fn, env)
local ok = pcall(fn)
for _, s in ipairs(env.mod_settings or {}) do ids[#ids + 1] = s.id or "" end
check(ok and #ids > 5 and not table.concat(ids, ","):find("infinite", 1, true), "the menu has no Infinite Cellar line: " .. table.concat(ids, ","))
-- (a run that had it ticked)
settings["potion_cellar.infinite"] = true
globals["potion_cellar_amounts"] = "water=500"
globals["potion_cellar_empties"] = "1,0"
tap(KEY_CELLAR); step(2)
check(not PC.infinite() and not PC.owned({ ids = { "oil" }, id = "oil" }) and PC.has_empty("pouch") == false, "a kept value of it changes nothing: the cellar holds what it holds")
io.write("\nall checks passed\n")
