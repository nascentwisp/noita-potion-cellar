-- The cellar is opened and closed with a key of its own (the one left of 1), not with the
-- inventory: asked for in play, where the panel is best wide, over most of the screen, and a
-- press on it over the inventory also took hold of what was under it. The key opens it only
-- with the inventory closed. Open, the game's world is darkened as the game darkens it for
-- the inventory, fading in and out, with nothing of the interface darkened; and the player's
-- controls are off, so that a click on the panel doesn't fire the held wand. The panel appears
-- as the game's wand panels do (the kit's part): inside the game's fade-in, its box growing
-- to its size and a little past it, both started anew each time the key opens it.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
-- (how dark the game draws its world: its own value, after its step of the frame)
local function dark() return comps[INVENTORY_GUI].f.mBackgroundOverlayAlpha end
local function covers()
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w.sx and w.sy and w.sx * 20 >= 600 and w.sy * 20 >= 340 then return w end
  end
end
local function controls() return comps[CONTROLS].f.enabled end
local function log() return globals["potion_cellar_debug_log"] or "" end

-- Not with the inventory ------------------------------------------------------------------------
step(2)
inventory_open = true; step(2)
check(panel() == nil and #gui_log == 0 and controls() == true, "the inventory opened: the cellar's panel is not drawn with it")
inventory_open = false; step(200)
check(dark() < 0.0001, "(and closed again, its darkening faded out)")

-- The key -----------------------------------------------------------------------------------------
comps[CONTROLS].f.mButtonDownRight, comps[CONTROLS].f.mButtonDownFire = true, true   -- (held as the key is pressed)
tap(KEY_CELLAR); step()
check(panel() ~= nil and drawn("text", "POTION CELLAR") and PC.cellar_open, "the key pressed: the panel is drawn, the inventory closed")
check(covers() == nil, "the mod draws nothing over the screen: the wands, items and bars are not darkened")
local function appearing()
  local o = {}
  for i, a in ipairs(anim_log) do o[i] = a[1] end
  return table.concat(o, " "), anim_log[2] and anim_log[2][5]
end
local calls, fade_anew = appearing()
check(calls == "begin fade end" and fade_anew == true and anim_log[2][3] == 0.1,
  "the panel appears inside the game's fade-in, with the game's number, started anew (" .. calls .. ")")
check(math.abs(dark() - 0.5 * 7 / 60) < 1e-6, "the game's own darkening of its world begins, as it does for the inventory: after one frame " .. dark())
local before = dark(); step()
calls, fade_anew = appearing()
check(calls == "begin fade end" and fade_anew == false, "which goes on the next frame, not started anew")
check(math.abs(dark() - (before + (0.5 - before) * 7 / 60)) < 1e-6, "and goes on at the game's own pace: " .. dark())
step(60)
check(math.abs(dark() - 0.5) < 0.001, "to the strength the inventory's has: " .. dark())
check(controls() == false and globals["potion_cellar_controls_off"] == "1", "the player's controls are off, and the run notes it (a run saved now gets them back)")
check(comps[CONTROLS].f.mButtonDownRight == false and comps[CONTROLS].f.mButtonDownFire == false, "what was held down as it opened is let go")
step(5)
check(panel() ~= nil and math.abs(dark() - 0.5) < 0.001 and controls() == false, "the key let go: it stays open, and as dark")
keys_down[KEY_CELLAR] = true; step(); step(3)
check(PC.cellar_open == false and panel() == nil, "the key pressed and held: closed once, not opened again while it is held")
keys_down[KEY_CELLAR] = nil; step()
check(#anim_log == 0, "closed: no animation is asked for")
check(panel() == nil and #gui_log == 0 and controls() == true and globals["potion_cellar_controls_off"] == "", "closed: nothing drawn, the controls back on")
check(dark() < 0.5 * (1 - 7 / 60) ^ 3 + 1e-6 and dark() > 0.2, "and the darkening fades out, the game's own way: " .. dark())
step(120)
check(dark() < 0.0001, "to nothing: " .. dark())
tap(KEY_CELLAR); step()
calls, fade_anew = appearing()
check(calls == "begin fade end" and fade_anew == true, "opened again: the panel's fade-in starts anew")
step(); tap(KEY_CELLAR); step(200)
check(PC.cellar_open == false and controls() == true and dark() < 0.0001, "(closed again)")
-- the box, at the game's pace: it grows to its size, is a little larger for a few frames (never
-- more than 8, across or down, however large the panel is), and has its size after 15 frames
PC.widgets.APPEAR_STEP = APPEAR_STEP_GAME
settings["potion_cellar.panel_width"] = "500"
local function box() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
tap(KEY_CELLAR)
local seen = {}
for i = 1, 20 do step(); seen[i] = { w = box()[4], h = box()[5] } end
local full, over_w, over_h = seen[20], 0, 0
for i = 1, 20 do over_w, over_h = math.max(over_w, seen[i].w - full.w), math.max(over_h, seen[i].h - full.h) end
check(full.w >= 500 and seen[1].w < full.w / 2 and seen[7].w < full.w and seen[11].w > full.w and seen[15].w == full.w and seen[15].h == full.h,
  "opened at the game's pace: the panel's box grows, is larger than its size for a while, and has its size after 15 frames")
check(over_w > 7 and over_w <= 8 and over_h <= 8, "a panel 500 wide: never more than 8 larger (" .. over_w .. " across, " .. over_h .. " down; the game's twentieth would be " .. full.w / 20 .. ")")
settings["potion_cellar.panel_width"] = nil
PC.widgets.APPEAR_STEP = 1
step(); tap(KEY_CELLAR); step(200)
check(PC.cellar_open == false and dark() < 0.0001, "(closed again)")

-- The filter box --------------------------------------------------------------------------------
tap(KEY_CELLAR); step(2)
PC.focus_search(PLAYER); step()
tap(KEY_CELLAR); step(2)
check(PC.cellar_open and panel() ~= nil, "the key pressed while the filter box has the keyboard: the cellar stays open")
keys_down[41] = true; step(); keys_down[41] = nil; step()   -- Escape
check(PC.ui.search_focus == false and controls() == false, "the box gives the keyboard back: the controls stay off while the cellar is open")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "closed: the controls back on")

-- With the inventory open -------------------------------------------------------------------------
inventory_open = true; step(2)
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and panel() == nil and controls() == true, "the key with the inventory open: nothing, the cellar stays closed")
inventory_open = false; step(2)
tap(KEY_CELLAR); step(2)
check(PC.cellar_open and panel() ~= nil, "with the inventory closed again it opens")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "and closes")
io.write("\nall checks passed\n")
