-- The cellar is opened and closed with a key of its own (the one left of 1), not with the
-- inventory: asked for in play, where the panel is best wide, over most of the screen, and a
-- press on it over the inventory also took hold of what was under it. Open, the screen is
-- darkened behind the panel and the player's controls are off, so that a click on the panel
-- doesn't fire the held wand.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local function dark() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == 2120 then return w end end end
local function controls() return comps[CONTROLS].f.enabled end
local function log() return globals["potion_cellar_debug_log"] or "" end

-- Not with the inventory ------------------------------------------------------------------------
step(2)
inventory_open = true; step(2)
check(panel() == nil and #gui_log == 0 and controls() == true, "the inventory opened: the cellar's panel is not drawn with it")
inventory_open = false; step(2)

-- The key -----------------------------------------------------------------------------------------
comps[CONTROLS].f.mButtonDownRight, comps[CONTROLS].f.mButtonDownFire = true, true   -- (held as the key is pressed)
tap(KEY_CELLAR); step()
check(panel() ~= nil and drawn("text", "POTION CELLAR") and PC.cellar_open, "the key pressed: the panel is drawn, the inventory closed")
local d = dark()
check(d and d[3] == 0 and d[4] == 0 and math.abs(d.sx * 20 - 640) < 0.01 and math.abs(d.sy * 20 - 360) < 0.01, "the whole screen is covered")
check(d[5] == 0.5 and d.color[1] == 0 and d.color[2] == 0 and d.color[3] == 0, "in black, see-through")
local furthest
for _, w in ipairs(gui_log) do if w ~= d and w.z then furthest = math.max(furthest or w.z, w.z) end end
check(d.z > furthest, "behind everything else that is drawn (the furthest back of the rest at " .. tostring(furthest) .. ", the dark screen at " .. tostring(d.z) .. ")")
check(controls() == false and globals["potion_cellar_controls_off"] == "1", "the player's controls are off, and the run notes it (a run saved now gets them back)")
check(comps[CONTROLS].f.mButtonDownRight == false and comps[CONTROLS].f.mButtonDownFire == false, "what was held down as it opened is let go")
step(5)
check(panel() ~= nil and dark() ~= nil and controls() == false, "the key let go: it stays open")
keys_down[KEY_CELLAR] = true; step(); step(3)
check(PC.cellar_open == false and panel() == nil, "the key pressed and held: closed once, not opened again while it is held")
keys_down[KEY_CELLAR] = nil; step()
check(panel() == nil and dark() == nil and #gui_log == 0 and controls() == true and globals["potion_cellar_controls_off"] == "", "closed: nothing drawn, the controls back on")

-- The filter box --------------------------------------------------------------------------------
tap(KEY_CELLAR); step(2)
PC.focus_search(PLAYER); step()
tap(KEY_CELLAR); step(2)
check(PC.cellar_open and panel() ~= nil, "the key pressed while the filter box has the keyboard: the cellar stays open")
keys_down[41] = true; step(); keys_down[41] = nil; step()   -- Escape
check(PC.ui.search_focus == false and controls() == false, "the box gives the keyboard back: the controls stay off while the cellar is open")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "closed: the controls back on")

-- Opened over the open inventory ------------------------------------------------------------------
inventory_open = true; step()
tap(KEY_CELLAR); step()
check(PC.cellar_open and panel() ~= nil and controls() == false and log():find("cellar opened (the inventory was open)", 1, true), "the key with the inventory open: the cellar opens, the controls go off, the log says the inventory was open")
step(3); inventory_open = false; step()
check(log():find("the inventory closed 4 frames after the cellar was opened", 1, true), "the log says when the inventory closed")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "and it closes with the key as ever")
io.write("\nall checks passed\n")
