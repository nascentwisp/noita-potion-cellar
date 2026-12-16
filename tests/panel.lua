-- The panel as the mod opens it: drawn only with the inventory open, in its usual place, with
-- the mod's title, the filter box and the game's substances by name; the filter box's text
-- leaving the ones it names; collapsing; and what the mod keeps under its own name.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

check(SB == nil and type(PC) == "table", "the mod has its own table, and none of the sister mod's")
local f = assert(io.open("settings.lua", "rb")); local settings_text = f:read("*a"); f:close()
check(POTION_CELLAR_VERSION:match("^%d+%.%d+%.%d+$") and settings_text:find('local VERSION = "' .. POTION_CELLAR_VERSION .. '"', 1, true),
  "the version is three numbers, the same in files/version.lua and settings.lua: " .. POTION_CELLAR_VERSION)

step(3)
check(panel() == nil and #gui_log == 0, "the inventory closed: nothing is drawn")
-- (a panel made taller than its usual ten lines, as a player drags it: all thirteen of the
-- stand-in's substances fit, so the list doesn't scroll here; tests/scroll.lua has the usual height)
settings["potion_cellar.panel_height"] = "300"
inventory_open = true
step(2)
local p = panel()
-- (its usual width: a picture's column 14 wide and 4 after it, the names 110 wide, and 3 at each side: 134; its border ends at 375, 2 outside its area)
check(p and p.sprite == "mods/potion_cellar/files/gfx/panel.png" and p[2] == 239 and p[3] == 50 and p[4] == 134,
  "the inventory open: the panel in its usual place, with the mod's own picture: " .. tostring(p and (p[2] .. "," .. p[3] .. " " .. p[4] .. " wide")))
check(drawn("text", "POTION CELLAR"), "its title")
check(drawn("text", "Filter by name..."), "its filter box, empty")
-- (the names have 110: 22 of the stand-in's letters. A longer one is cut, and ends "..")
-- The game's own names begin some with a capital and most without ("Water", "oil"), and a few
-- have one on a later word too: every one is listed with a capital on each word (also after a
-- hyphen), and no other letter changed. A name two materials share is followed by what the
-- material's id has that the name hasn't (tests/names.lua).
local names = { "Bone Dust", "Chilly Water", "Exceedingly Unstable..", "Greed-Cursed Liquid", "Gunpowder", "Gunpowder - Explosive", "Healium", "Oil", "Sand",
  "Teleportatium", "Water", "Water - Temp", "Whiskey" }
local last_y, in_order = -1, true
for _, name in ipairs(names) do
  local w = drawn("text", name)
  check(w ~= nil, "a line for " .. name)
  if w[4] <= last_y then in_order = false end
  last_y = w[4]
end
check(in_order, "the lines in the order of their names, whatever their case")
check(not drawn("text", "oil") and not drawn("text", "bone dust") and not drawn("text", "Bone dust"), "no name is listed as the game has it, with a word without a capital")
check(not drawn("text", "Exceedingly Unstable Teleportatium"), "a name wider than the list is cut to what fits: it doesn't run past the panel's edge")
local shown_names = 0
for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 0.6 and w[2] ~= "Filter by name..." then shown_names = shown_names + 1 end end
check(shown_names == #names, "one line for each of the game's liquids, powders and gases: " .. shown_names)

-- the filter box
PC.focus_search(PLAYER)
check(comps[CONTROLS].f.enabled == false and globals["potion_cellar_controls_off"] == "1", "the filter box given the keyboard: the player's controls off")
for _, code in ipairs({ 26, 4 }) do keys_down[code] = true; step(); keys_down[code] = nil; step() end   -- w, a
check(PC.filter_text == "wa", "typed into: " .. PC.filter_text)
check(drawn("text", "Water") and drawn("text", "Water - Temp") and drawn("text", "Chilly Water") and not drawn("text", "Oil") and not drawn("text", "Whiskey"),
  "only the substances with that in their name are listed, in any case")
keys_down[41] = true; step(); keys_down[41] = nil   -- Escape
check(comps[CONTROLS].f.enabled == true and globals["potion_cellar_controls_off"] == "", "Escape: the controls back on")
PC.set_filter("zzz"); step()
check(drawn("text", "Nothing by that name"), "text that names nothing: the list says so")
PC.set_filter(""); step()
check(drawn("text", "Oil"), "emptied: all of them again")

-- the line under the mouse has a tooltip with its material's id; no other line has
-- (the area that has it is made of squares, each with the tooltip: the different tooltips are counted)
local function tips()
  local t, seen = {}, {}
  for _, w in ipairs(gui_log) do
    if w[1] == "tooltip" and not seen[w[2]] then seen[w[2]] = true; t[#t + 1] = w[2] end
  end
  return t
end
check(#tips() == 0, "the mouse nowhere near: no tooltip")
local at = drawn("text", "Water - Temp")
mouse_at_ui(at[3] + 20, at[4] + 5); mouse_point = { at[3] + 20, at[4] + 5 }; step(2)
check(#tips() == 1 and tips()[1] == "Material id: water_temp", "the mouse on a line: a tooltip with its material's id: " .. tostring(tips()[1]))
at = drawn("text", "Exceedingly Unstable..")
mouse_at_ui(at[3] + 2, at[4] + 5); mouse_point = { at[3] + 2, at[4] + 5 }; step(2)
check(#tips() == 1 and tips()[1] == "Material id: magic_liquid_unstable_teleportation", "on another line: that line's, also for a name that is cut")
at = drawn("text", "POTION CELLAR")
mouse_at_ui(at[3] + 2, at[4] + 5); mouse_point = { at[3] + 2, at[4] + 5 }; step(2)
check(#tips() == 0, "on the title bar: none")
mouse_at_ui(20, 300); mouse_point = nil; step(2)

-- collapsed, and the options hidden
printed = {}
PC.set_panel_collapsed(PLAYER, true); step()
check(settings["potion_cellar.panel_collapsed"] == true and printed[#printed] == "Potion Cellar: panel collapsed",
  "collapsed: kept in the mod's setting, with a message: " .. tostring(printed[#printed]))
check(drawn("text", "POTION CELLAR") and not drawn("text", "Oil"), "only the title bar is drawn")
PC.set_panel_collapsed(PLAYER, false)
PC.set_show_options(PLAYER, false); step()
check(not drawn("text", "Filter by name...") and drawn("text", "Oil"), "the options hidden: no filter box, the list still there")
PC.set_show_options(PLAYER, true); step()

-- closed again
inventory_open = false
step(2)
check(panel() == nil, "the inventory closed again: not drawn")

-- what it keeps
local log = globals["potion_cellar_debug_log"] or ""
check(log:find("---- game started: Potion Cellar " .. POTION_CELLAR_VERSION, 1, true) and log:find("the game has 13 substances (liquids, powders and gases)", 1, true),
  "the log begins with the mod's name and version, and says how many substances the game has")
local others = {}
for key in pairs(globals) do if key:sub(1, 14) ~= "potion_cellar_" then others[#others + 1] = key end end
for key in pairs(settings) do if key:sub(1, 14) ~= "potion_cellar." then others[#others + 1] = key end end
check(#others == 0, "every run value and setting written is the mod's own" .. (#others > 0 and (": not " .. table.concat(others, ", ")) or ""))
-- a save and quit can't lose the run: no value holds a character the save file can't (the stand-in fails one that does)
OnPausedChanged(true, false); OnPausePreUpdate(); OnPausedChanged(false, false)
check(tostring(settings["potion_cellar.log_view"]):find("^Potion Cellar " .. POTION_CELLAR_VERSION:gsub("%.", "%%."), 1), "paused: the log's last lines handed to the settings")
io.write("\nall checks passed\n")
