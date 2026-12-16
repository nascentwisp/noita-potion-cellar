-- Making: a line of the list there is some of is a slider, dragged sideways, for how much of
-- its substance goes into one new flask (a line with a pouch: one new pouch). What the lines
-- of one flask pick together is no more than the flask holds. "Make: Potion / Pouch" gives the
-- player one of the cellar's empty flasks (or pouches) holding what is picked, also with
-- nothing picked, while the cellar has an empty one and the inventory a free slot for it; what
-- is picked stays picked until "Reset: Potion / Pouch".
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function tip_of(kind, key)
  for i, w in ipairs(gui_log) do
    if w[1] == kind and w[2] == key then return gui_log[i + 1] and gui_log[i + 1][1] == "tooltip" and gui_log[i + 1][2] or nil end
  end
end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function contents(e)
  local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type
  local parts = {}
  for i, n in ipairs(c) do if n > 0 then parts[#parts + 1] = CellFactory_GetName(i - 1) .. "=" .. n end end
  table.sort(parts)
  return table.concat(parts, ";")
end
local function carried(e) return EntityGetParent(e) == INV_QUICK end

-- (two columns, so every line is in view; the stand-in's letters are 5 wide)
settings["potion_cellar.panel_width"] = "300"
globals["potion_cellar_amounts"] = "bone=30;oil=1000;sand=1307;water=658;water_temp=500"
globals["potion_cellar_empties"] = "2,1"
inventory_open = true
step(2)

-- A line's track: from its name's left to its column's right end. The bars drawn on it.
local col_w
do
  local xs = {}
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[2]:find("_outline", 1, true) and w[6] >= 3000 then xs[w[3]] = true end end
  local left, right
  for x in pairs(xs) do left, right = math.min(left or x, x), math.max(right or x, x) end
  col_w = right - left - 4
end
local track_w = col_w - 20
local function line(name)
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.color and w.color[1] == 1 then return w end end
end
local function bars(name)
  local t, found = line(name), {}
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == "data/debug/whitebox.png" and w[3] == t[3] and w[4] == t[4] + 2 - 5 + 2 then
      found[hex(w.color) == "ffffff" and "has" or "picked"] = w
    end
  end
  return found
end
-- (the stand-in's white pixel is 20 wide: a bar's width is its scale times that)
local function width(bar) return bar and math.floor(bar.sx * 20 + 0.5) or 0 end
-- Drags on a line's track: a press at one place along it (0 to 1), then the mouse moved to another, and let go.
local function drag(name, from, to, hold)
  local t = line(name)
  local y = t[4] + 3
  mouse_at_ui(t[3] + from * track_w, y); step()
  mouse_down = true; step()
  -- (a second frame: the buttons above the list are drawn before the list reads the mouse)
  mouse_at_ui(t[3] + to * track_w, y); step(2)
  -- (and off the panel again: a text button is plain text while the mouse is on the panel's other rows)
  -- (and a few frames on: a click just after a drag is let go doesn't count)
  if not hold then mouse_down = false; step(); mouse_at_ui(20, 300); step(3) end
end

-- Before anything is picked --------------------------------------------------------------------
check(drawn("text", "Make:") and drawn("button", "Potion 0%") and drawn("button", "Pouch 0%"), "under the empty ones: Make:, with the buttons Potion 0% and Pouch 0%, white: the cellar has empty ones and the inventory room")
check(drawn("text", "Reset:") and drawn("text", "Potion") and drawn("text", "Pouch") and hex(drawn("text", "Potion").color) == "999999" and tip_of("text", "Potion") == nil,
  "under that: Reset:, its two buttons grey with no tooltip while nothing is picked")
check(drawn("text", "Make:")[4] > drawn("text", "Empty:")[4] and drawn("text", "Reset:")[4] == drawn("text", "Make:")[4] + 10 and drawn("text", "Filter by name...")[4] > drawn("text", "Reset:")[4],
  "the two lines under the empty ones, above the filter box")
check(line("Water") and drawn("text", "116%"), "Water (two materials as one line) has 116 hundredths of a flask")
check(width(bars("Water").has) == track_w and not bars("Water").picked, "its line has a faint bar as far as there is of it: the whole track, for a flask's worth or more")
-- (30 of a pouch's 1500 is 2 in a hundred)
check(width(bars("Bone Dust").has) == math.floor(track_w * 0.02 + 0.5) and bars("Bone Dust").has[5] == 0.12, "Bone Dust's reaches 2 hundredths of its track")
check(bars("Water").has.z > line("Water").z, "the bar is behind the name")

-- A press alone picks nothing ------------------------------------------------------------------
drag("Water", 0.5, 0.5)
check(PC.picked_total("flask") == 0 and not drawn("text", "50/116%"), "a press on a line and letting go, the mouse not moved: nothing is picked")

-- Dragging -------------------------------------------------------------------------------------
drag("Water", 0.1, 0.5, true)
check(PC.picked.flask.water == 500 and PC.picked.flask.water_temp == nil, "dragged to the middle of the track: half a flask of it is picked, from the plain material first")
check(drawn("text", "50/116%") and not drawn("text", "116%"), "the number reads what is picked of what there is: 50/116%")
check(width(bars("Water").picked) == math.floor(track_w * 0.5 + 0.5) and hex(bars("Water").picked.color) == "ffb333" and bars("Water").picked.z < bars("Water").has.z,
  "an amber bar reaches as far as is picked, in front of the faint one")
check(drawn("text", "Potion 50%") and not drawn("button", "Potion 50%"), "the Make button reads how full the flask will be (plain text while the mouse is held)")
check(globals["potion_cellar_picked"] == nil or globals["potion_cellar_picked"] == "", "not saved while the mouse is held")
mouse_down = false; step(); mouse_at_ui(20, 300); step()
check(drawn("button", "Potion 50%") and globals["potion_cellar_picked"] == "flask:water=500", "let go: saved with the run: " .. tostring(globals["potion_cellar_picked"]))
check(drawn("button", "Potion") and drawn("text", "Pouch"), "Reset's Potion is a button now, its Pouch still grey")

drag("Water", 0.5, 1.5)
check(PC.picked.flask.water == 658 and PC.picked.flask.water_temp == 342 and drawn("text", "100/116%"),
  "dragged past the track's end: one flask's worth and no more, the second material giving what the first hasn't")
drag("Oil", 0.2, 1)
check(PC.picked.flask.oil == nil and drawn("text", "100%"), "another line of the same flask: the flask is full, nothing of it can be picked")
drag("Water", 0.9, 0.3)
check(PC.picked.flask.water == 300 and PC.picked.flask.water_temp == nil and drawn("text", "30/116%"), "dragged back: less of it")
drag("Oil", 0.2, 1)
check(PC.picked.flask.oil == 700 and drawn("text", "70/100%") and drawn("button", "Potion 100%"), "the other line then has what is left of the flask: 70 hundredths")
drag("Sand", 0, 1)
check(PC.picked.pouch.sand == 1307 and drawn("text", "88/88%") and drawn("button", "Pouch 88%") and PC.picked_total("flask") == 1000,
  "a line with a pouch is picked for a pouch, of its 1500: all the sand there is, the flask's lines as they were")

-- Make: Potion ---------------------------------------------------------------------------------
printed = {}
click = { match = "Potion 100%" }; step()
local flask = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "data/entities/items/pickup/potion_empty.xml" and carried(flask) and EntityHasTag(flask, "potion"), "a click on Make's Potion: the game's empty flask is made and given to the player")
check(contents(flask) == "oil=700;water=300", "holding what was picked: " .. contents(flask))
check(PC.amounts.water == 358 and PC.amounts.oil == 300 and PC.empties.flask == 1, "the cellar has that much less, and one empty flask fewer")
check(globals["potion_cellar_amounts"] == "bone=30;oil=300;sand=1307;water=358;water_temp=500" and globals["potion_cellar_empties"] == "1,1", "saved with the run")
check(printed[#printed] == "Potion Cellar: potion made", "with a message: " .. tostring(printed[#printed]))
step()
check(PC.picked.flask.water == 300 and PC.picked.flask.oil == 300 and drawn("text", "30/86%") and drawn("text", "30/30%") and drawn("button", "Potion 60%"),
  "what was picked stays picked, as far as there is still that much: the oil's 70 is now 30")

-- Make: Pouch ----------------------------------------------------------------------------------
click = { match = "Pouch 88%" }; step()
local pouch = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/pouch_empty.xml" and carried(pouch) and EntityHasTag(pouch, "powder_stash"), "a click on Make's Pouch: the mod's empty pouch is made and given to the player")
check(contents(pouch) == "sand=1307", "holding the sand and nothing else (the game's pouch would fill itself as it is made): " .. contents(pouch))
local log = GlobalsGetValue("potion_cellar_debug_log", "")
check(not log:find("came holding", 1, true) and not log:find("switched off", 1, true), "it came empty, its filling script off: nothing had to be undone")
check(PC.amounts.sand == nil and PC.empties.pouch == 0 and PC.picked.pouch.sand == nil, "the cellar has no sand left, no empty pouch, and nothing of it picked")
step(2)
check(drawn("text", "Pouch 0%") and not drawn("button", "Pouch 0%") and tip_of("text", "Pouch 0%") == "The cellar has no empty pouch", "Make's Pouch is grey, its tooltip saying why")
check(drawn("text", "Sand").color[1] == 0.6, "Sand's line is faded again")
-- (what the stand-in gives for the game's own pouch file: one that has filled itself)
check(contents(EntityLoad("data/entities/items/pickup/powder_stash.xml", 0, 0)) == "sand=300", "(the game's own pouch comes filled: the mod's file is what keeps a new one empty)")

-- Reset ----------------------------------------------------------------------------------------
click = { match = "Potion" }; step(2)
check(PC.picked_total("flask") == 0 and drawn("button", "Potion 0%") and drawn("text", "86%") and not bars("Water").picked and globals["potion_cellar_picked"] == "",
  "a click on Reset's Potion: nothing is picked for a flask any more")
check(drawn("text", "Potion") and not drawn("button", "Potion"), "and that button is grey again")

-- An empty one ---------------------------------------------------------------------------------
click = { match = "Potion 0%" }; step()
local empty = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(empty ~= pouch and carried(empty) and contents(empty) == "" and PC.empties.flask == 0, "Make with nothing picked: an empty flask, out of the cellar")
step(2)
check(tip_of("text", "Potion 0%") == "The cellar has no empty flask", "no empty flask left: Make's Potion is grey, its tooltip saying why")

-- No free slot ---------------------------------------------------------------------------------
PC.empties.flask = 1
step()
check(drawn("button", "Potion 0%"), "(an empty flask in the cellar, three items carried: the button is white)")
local fourth = new_entity("stone", INV_QUICK)
step()
check(tip_of("text", "Potion 0%") == "Your inventory has no free item slot", "the inventory's four slots for items taken: grey, its tooltip saying why")
PC.make(PLAYER, "flask")
check(PC.empties.flask == 1 and pickups_refused == 0 and #ents[INV_QUICK].children == 5, "and nothing is made then")
EntityKill(fourth); end_of_frame()

-- Each material its own line ---------------------------------------------------------------------
PC.set_box("merge_variants", false); step(2)
drag("Water - Temp", 0, 0.2)
check(PC.picked.flask.water_temp == 200 and PC.picked.flask.water == nil and drawn("text", "20/50%"), "Merge functional variants unticked: a material's own line picks that material")
PC.set_box("merge_variants", true); step(2)
check(drawn("text", "20/86%"), "ticked again: the name's line reads what is picked of all its materials")
click = { match = "Potion 20%" }; step()
local temp = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(contents(temp) == "water_temp=200" and PC.amounts.water_temp == 300 and PC.amounts.water == 358, "and the flask made holds the material that was picked")
check(PC.picked.flask.water_temp == 200 and PC.picked.flask.water == nil, "which stays the one picked, while there is that much of it")

-- (a name's line that the plain material can no longer fill: the next one gives the rest)
-- (two of the carried ones put down, and an empty flask in the cellar)
EntityRemoveFromParent(flask); EntityRemoveFromParent(empty)
PC.empties.flask = 1
PC.reset_picked("flask"); step()
drag("Water", 0, 0.5)
check(PC.picked.flask.water == 358 and PC.picked.flask.water_temp == 142, "(half a flask of Water picked: all of the plain one, the rest of the other)")
click = { match = "Potion 50%" }; step(2)
check(PC.amounts.water == nil and PC.amounts.water_temp == 158 and PC.picked.flask.water == nil and PC.picked.flask.water_temp == 158 and drawn("text", "16/16%"),
  "made: the plain one is gone, and the line has picked what the other still has")
PC.reset_picked("flask"); PC.amounts.water_temp = 300; PC.picked.flask.water_temp = 200; step()

-- One there is none of -------------------------------------------------------------------------
local t = drawn("text", "Whiskey")
mouse_at_ui(t[3] + 10, t[4] + 3); step(); mouse_down = true; step()
mouse_at_ui(t[3] + 60, t[4] + 3); step(); mouse_down = false; step()
check(PC.picked.flask.alcohol == nil and PC.widgets.grabbed() == nil, "a line there is none of is no slider")

-- Saved with the run -----------------------------------------------------------------------------
drag("Oil", 0, 0.1)
save_and_reopen()
PC.picked = { flask = {}, pouch = {} }
PC.load_cellar(); step()
check(PC.picked.flask.oil == 100 and PC.picked.flask.water_temp == 200 and drawn("text", "10/30%"), "after a save and quit: what was picked is picked still")
check(world_spills + world_shards + world_bursts == 0, "nothing was spilled or broken in all of it")
io.write("\nall checks passed\n")
