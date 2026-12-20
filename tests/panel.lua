-- The panel as the mod opens it, on its Browse Collection page: drawn only while the cellar is open,
-- in its usual place, with the mod's title, the filter box, the boxes and the game's substances
-- by name; the filter box's text leaving the ones it names; that it doesn't collapse or hide
-- its options; and what the mod keeps under its own name. (The pages: tests/pages.lua.)
dofile("tests/support/stubs.lua")
load_mod()
-- (a panel 40 shorter than the tests' usual one, for six lines in view: the Browse Collection page
-- has nothing of its own above the boxes)
PC.panel_parts.usual.h = 227
print = function() end
-- (the labels made from the ids, whatever the mod's text gives in their place: tests/game_names.lua has those)
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

check(SB == nil and type(PC) == "table", "the mod has its own table, and none of the sister mod's")
local f = assert(io.open("settings.lua", "rb")); local settings_text = f:read("*a"); f:close()
check(POTION_CELLAR_VERSION:match("^%d+%.%d+%.%d+$") and settings_text:find('local VERSION = "' .. POTION_CELLAR_VERSION .. '"', 1, true),
  "the version is three numbers, the same in files/version.lua and settings.lua: " .. POTION_CELLAR_VERSION)

step(3)
check(panel() == nil and #gui_log == 0, "the cellar not opened: nothing is drawn")
tap(KEY_CELLAR)
step(2)
local p = panel()
-- (its usual width: two columns of the list, each a picture's column 16 wide and 4 after it and
-- names 110 wide, 4 between the two, and 3 at each side: 270. The game's thirteen substances,
-- a line each, are more than its six lines of two: a scroll bar, 6 more. Its border ends at
-- 381, 2 outside its area)
check(p and p.sprite == "mods/potion_cellar/files/gfx/panel.png" and p[2] == 103 and p[3] == 30 and p[4] == 276,
  "the inventory open: the panel in its usual place, with the mod's own picture: " .. tostring(p and (p[2] .. "," .. p[3] .. " " .. p[4] .. " wide")))
check(p.z == -1100 + 30, "its layer is in front of the game's own tooltips, a wand's among them (those are behind -1000): its background at " .. tostring(p.z))
check(drawn("text", "POTION CELLAR"), "its title")
check(drawn("text", "Filter By Name..."), "its filter box, empty")

-- The boxes, all ticked to begin with, on the Browse Collection page, in the order asked for in
-- play: first "Display Options:", with "Show Unowned" (what there is none of is listed too) and "Merge
-- Visual Variants" (one line of the things that only look or read different); then "Filter By
-- Type:" (it was "Show:"), with "Gas", "Fire", "Liquid", "Powder", "Solid" (the names asked for
-- in play; they were "Gases", "Liquids", "Powders", "Solids"; Fire and Solid are what only a
-- flask's reactions make: tests/reaction_products.lua; unticked here, as they begin) and "Misc"
-- (the stored items that are neither a flask nor a pouch), each box's short name after the
-- label; then the filter box.
-- Twice the padding between two boxes, a group going on on the next line, under its first box,
-- where the panel's width hasn't room.
local boxes, last, in_order = { "Show Unowned", "Merge Visual Variants", "Item", "Solid", "Powder", "Liquid", "Fire", "Gas" }, nil, true
local function box(name) return drawn("button", "[x] " .. name) or drawn("button", "[ ] " .. name) end
for _, name in ipairs(boxes) do
  local w = drawn("button", ((name == "Solid" or name == "Fire") and "[ ] " or "[x] ") .. name)
  if not w or (last and (w[4] < last[4] or (w[4] == last[4] and w[3] <= last[3]))) then in_order = false end
  last = w
end
check(in_order, "the eight boxes, in their order (the type boxes the other way round: asked for in play), read across and then down: ticked, but Solids and Fire")
-- (the stand-in's letters are 5 wide: "Display Options:" is 80, then the padding, 4; its
-- boxes are 80 and 125, 8 between them: the second doesn't fit beside the first in the usual
-- panel's 264. "Filter By Type:" is 75 (a label about as wide: asked for in play, so that the
-- two lines' boxes begin about level); the first three of its boxes, Item, Solid and Powder,
-- are 40, 45 and 50; the fourth, Liquid, 50, doesn't fit with them, and begins the next line,
-- with Fire and Gas, 40 and 35, after it)
local gases, liquids, solids, misc, unowned, merge = box("Gas"), box("Liquid"), box("Powder"), box("Item"), box("Show Unowned"), box("Merge Visual Variants")
local rock, fire = box("Solid"), box("Fire")
local options, show = drawn("text", "Display Options:"), drawn("text", "Filter By Type:")
check(options and options[4] == unowned[4] and unowned[3] == options[3] + 80 + 4 and math.abs(options.color[1] - 0.8) < 0.001,
  "the first line: the label Display Options:, then Show Unowned, in the grey of the panel's labels")
check(merge[4] == unowned[4] + 10 and merge[3] == unowned[3], "Merge Visual Variants, which doesn't fit there, on the next line, under the first box")
check(show and show[4] == merge[4] + 10 and show[3] == options[3] and misc[4] == show[4] and misc[3] == show[3] + 75 + 4 and math.abs(show.color[1] - 0.8) < 0.001,
  "the next line: the label Filter By Type: before the first box, the padding between them")
check(not drawn("button", "[x] Show Gases") and not drawn("text", "[x] Show Gases"), "the boxes after it are their short names, with no Show before them")
check(rock[4] == misc[4] and solids[4] == misc[4] and rock[3] == misc[3] + 40 + 8 and solids[3] == rock[3] + 45 + 8,
  "the usual width: the first three of its boxes on one line, Item, Solid, Powder (the other way round from Gas: asked for in play), twice the padding between two")
check(liquids[4] == misc[4] + 10 and liquids[3] == misc[3], "the fourth, which doesn't fit there, on the next line, under the first box")
check(fire[4] == liquids[4] and fire[3] == liquids[3] + 50 + 8 and gases[4] == liquids[4] and gases[3] == fire[3] + 40 + 8, "the fifth and the sixth after it on that line, Fire right before Gas")
check(drawn("text", "Filter By Name...")[4] > gases[4], "the filter box under them")
PC.panel_parts.usual.w = 480; step(3)
gases, misc, unowned, merge = box("Gas"), box("Item"), box("Show Unowned"), box("Merge Visual Variants")
check(misc[4] == gases[4] and box("Solid")[4] == gases[4] and misc[4] == unowned[4] + 10 and merge[4] == unowned[4] and merge[3] == unowned[3] + 80 + 8, "a wider panel: the two options on one line, and the label's six boxes on the next")
PC.panel_parts.usual.w = nil; step(3)
click = { match = "[x] Merge Visual Variants" }; step(2); click = nil
check(settings["potion_cellar.merge_display"] == false and drawn("button", "[ ] Merge Visual Variants"), "a click on the last unticks it")
PC.set_box("merge_display", true); step()
local function names_listed()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.color and w.color[1] == 0.6 and not w[2]:match("^%d+[x%%]?$") and w[2] ~= "Filter By Name..." then t[#t + 1] = w end end
  return t
end
-- (one column from here, as narrow as the panel's widest box lets it be, 196: the names have
-- 170 less their number's room. A longer one is cut, and ends "..")
-- (the first line of boxes' label shorter, so that the panel can be this narrow: what is
-- looked at here is the names cut short, not the boxes)
PC.panel_parts.boxes[1].label = "Options:"
PC.panel_parts.usual.w = 196
-- The game's own names begin some with a capital and most without ("Water", "oil"), and a few
-- have one on a later word too: every one is listed with a capital on each word and no other
-- letter changed, a hyphen in a name as a space. A name two materials share is followed by what the
-- material's id has that the name hasn't (tests/names.lua).
local function listed_are(names, what)
  local shown, last_y, in_order = names_listed(), -1, #names_listed() == #names
  for i, name in ipairs(names) do
    if not (shown[i] and shown[i][2] == name and shown[i][4] > last_y) then in_order = false else last_y = shown[i][4] end
  end
  local got = {}
  for i, w in ipairs(shown) do got[i] = w[2] end
  check(in_order, what .. ": " .. table.concat(got, ", "))
end
-- (from here a taller screen and panel than the game's, so that every line of the list is in view)
screen_ui = { 640, 480 }
PC.panel_parts.usual.h = 435
-- (Misc unticked for the type boxes: the empty containers it lists are tests/flask_lines.lua's)
PC.set_box("show_misc", false)
printed = {}
PC.set_box("show_solids", false); step()
check(settings["potion_cellar.show_solids"] == false and printed[#printed] == "Potion Cellar: Show Powders unchecked" and drawn("button", "[ ] Powder"),
  "a box unticked: kept in the mod's setting of its name, with a message: " .. tostring(printed[#printed]))
listed_are({ "Chilly Water", "Exceedingly Unstable Teleport..", "Greed Cursed Liquid", "Healium", "Oil", "Teleportatium", "Water", "Water - Temp", "Whiskey" },
  "Show Powders unticked: the liquids and the gas, a line for each material (the two Waters apart), in the order of the names, whatever their case")
check(panel()[4] == 196, "they all fit: no scroll bar")
PC.set_box("show_solids", true); PC.set_box("show_liquids", false); step()
check(printed[#printed] == "Potion Cellar: Show Liquids unchecked", "the other box unticked: " .. tostring(printed[#printed]))
listed_are({ "Bone Dust", "Gunpowder", "Gunpowder - Explosive", "Healium", "Sand" }, "Show Liquids unticked: the powders, and the gas: it has a box of its own")
PC.set_box("show_gases", false); step()
check(printed[#printed] == "Potion Cellar: Show Gases unchecked" and settings["potion_cellar.show_gases"] == false, "Show Gases unticked: " .. tostring(printed[#printed]))
listed_are({ "Bone Dust", "Gunpowder", "Gunpowder - Explosive", "Sand" }, "Show Gases unticked too: the powders")
PC.set_box("show_liquids", true); PC.set_box("show_solids", false); step()
listed_are({ "Chilly Water", "Exceedingly Unstable Teleport..", "Greed Cursed Liquid", "Oil", "Teleportatium", "Water", "Water - Temp", "Whiskey" },
  "Show Liquids alone: the liquids, without the gas")
PC.set_box("show_liquids", false); PC.set_box("show_gases", true); step()
listed_are({ "Healium" }, "Show Gases alone: the gas")
PC.set_box("show_gases", false); PC.set_box("show_solids", true); step()
PC.set_box("show_solids", false); step()
check(#names_listed() == 1 and drawn("text", "All Items Hidden"), "all three unticked: the list says all are hidden")
PC.set_box("show_solids", true); PC.set_box("show_gases", true); PC.set_box("show_liquids", true); step()
check(printed[#printed] == "Potion Cellar: Show Liquids checked", "ticked again: " .. tostring(printed[#printed]))
-- a click on a box does the same
click = { match = "[x] Powder" }; step(2)
check(settings["potion_cellar.show_solids"] == false, "a click on a box unticks it")
PC.set_box("show_solids", true); step()
check(not drawn("text", "oil") and not drawn("text", "bone dust") and not drawn("text", "Bone dust"), "no name is listed as the game has it, with a word without a capital")
check(not drawn("text", "Exceedingly Unstable Teleportatium"), "a name wider than the list is cut to what fits: it doesn't run past the panel's edge")
PC.set_box("show_solids", false); step()   -- (so that the liquids all fit, for what follows, with a line for each material)

-- the filter box
PC.focus_search(PLAYER)
check(comps[CONTROLS].f.enabled == false and globals["potion_cellar_controls_off"] == "1", "the filter box given the keyboard: the player's controls off, so that typing isn't walking")
for _, code in ipairs({ 26, 4 }) do keys_down[code] = true; step(); keys_down[code] = nil; step() end   -- w, a
check(PC.filter_text == "wa", "typed into: " .. PC.filter_text)
check(drawn("text", "Water") and drawn("text", "Water - Temp") and drawn("text", "Chilly Water") and not drawn("text", "Oil") and not drawn("text", "Whiskey"),
  "only the substances with that in their name are listed, in any case")
keys_down[41] = true; step(); keys_down[41] = nil   -- Escape
check(PC.ui.search_focus == false and comps[CONTROLS].f.enabled == true and globals["potion_cellar_controls_off"] == "", "Escape: the box gives the keyboard back, and the controls are on again, the cellar still open")
PC.set_filter("zzz"); step()
check(drawn("text", "All Items Hidden"), "text that names nothing: the list says all are hidden, as it does when the boxes leave none")
PC.set_filter(""); step()
check(drawn("text", "Oil"), "emptied: all of them again")

-- no line has a tooltip (one with the material's id covered the names under it: taken out in play)
local at = drawn("text", "Water - Temp")
mouse_at_ui(at[3] + 20, at[4] + 3); mouse_point = { at[3] + 20, at[4] + 3 }; step(2)
-- (the grey Store buttons above the list each have theirs, saying why they are grey, and the
-- containers theirs, their names: tests/store.lua)
local tips = 0
for _, w in ipairs(gui_log) do if w[1] == "tooltip" and not w[2]:find("^You have no ") and not ({ ["Potion"] = true, ["Powder pouch"] = true, ["Jar"] = true, ["Kaljapullo"] = true, ["Alchemist Potion"] = true, ["Cocktail"] = true })[w[2]] then tips = tips + 1 end end
check(tips == 0, "the mouse on a line: no tooltip")
mouse_at_ui(20, 300); mouse_point = nil; step(2)

-- not collapsed, its options not hidden: the panel is fixed (asked for in play; tests/usual.lua)
printed = {}
PC.set_panel_collapsed(PLAYER, true); PC.set_show_options(PLAYER, false); step()
check(#printed == 0 and not PC.panel_collapsed() and PC.show_options() and drawn("text", "Oil") and drawn("text", "Filter By Name...") and drawn("button", "[x] Liquid") and drawn("text", "Filter By Type:"),
  "told to collapse or to hide its options: the panel as it was, and no message")

-- closed again
tap(KEY_CELLAR)
step(2)
check(panel() == nil and comps[CONTROLS].f.enabled == true and globals["potion_cellar_controls_off"] == "", "the cellar closed again: not drawn, the controls back on")

-- what it keeps
local log = globals["potion_cellar_debug_log"] or ""
check(log:find("---- game started: Potion Cellar " .. POTION_CELLAR_VERSION, 1, true) and log:find("the game has 13 substances (0 of them solids and fires, which a flask can come to hold), 13 with the ones that behave alike as one", 1, true),
  "the log begins with the mod's name and version, and says how many substances the game has")
local others = {}
for key in pairs(globals) do if key:sub(1, 14) ~= "potion_cellar_" then others[#others + 1] = key end end
for key in pairs(settings) do if key:sub(1, 14) ~= "potion_cellar." then others[#others + 1] = key end end
check(#others == 0, "every run value and setting written is the mod's own" .. (#others > 0 and (": not " .. table.concat(others, ", ")) or ""))
-- a save and quit can't lose the run: no value holds a character the save file can't (the stand-in fails one that does)
OnPausedChanged(true, false); OnPausePreUpdate(); OnPausedChanged(false, false)
check(tostring(settings["potion_cellar.log_view"]):find("^Potion Cellar " .. POTION_CELLAR_VERSION:gsub("%.", "%%."), 1), "paused: the log's last lines handed to the settings")
io.write("\nall checks passed\n")
