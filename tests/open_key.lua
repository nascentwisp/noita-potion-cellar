-- The cellar is opened and closed with a key of its own (the one left of 1), not with the
-- inventory: asked for in play, where the panel is best wide, over most of the screen, and a
-- press on it over the inventory also took hold of what was under it. The key opens it only
-- with the inventory closed. Open, the game's world is darkened as the game darkens it for
-- the inventory, fading in and out, with nothing of the interface darkened. The player's
-- controls stay on, as with the inventory open (asked for in play: the player can go on
-- walking), and an unseen square as large as the screen is under the mouse, in a GUI of its
-- own: a widget the mouse is on takes the left click from the game, so no wand fires
-- (measured in play; the stand-in doesn't fire wands). The inventory opening closes the
-- cellar. The panel appears
-- as the game's wand panels do (the kit's part): inside the game's fade-in, its box growing
-- to its size and a little past it, both started anew each time the key opens it. It opens
-- and closes with the game's own sounds for its inventory opening and closing (asked for in
-- play); closed by the inventory opening it has none, the game's own being played then.
dofile("tests/support/stubs.lua")
-- (how many frames each GUI has had started)
local frames_started = {}
local start_frame = GuiStartFrame
function GuiStartFrame(g) frames_started[g] = (frames_started[g] or 0) + 1; return start_frame(g) end
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
-- (how dark the game draws its world: its own value, after its step of the frame)
local function dark() return comps[INVENTORY_GUI].f.mBackgroundOverlayAlpha end
-- a picture that covers the screen: one that is seen, and the unseen square (the kit's
-- picture for an area, 18 x 18, drawn larger)
local function covers(unseen)
  for _, w in ipairs(gui_log) do
    local is_unseen = w[1] == "image" and w[2]:find("hit_area", 1, true) ~= nil
    if w[1] == "image" and w.sx and w.sy and is_unseen == unseen and w.sx * (unseen and 18 or 20) >= 600 and w.sy * (unseen and 18 or 20) >= 340 then return w end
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
local sounds_before = #sounds
tap(KEY_CELLAR); step()
check(panel() ~= nil and drawn("text", "POTION CELLAR") and PC.cellar_open, "the key pressed: the panel is drawn, the inventory closed")
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/inventory_open", "with the game's sound of its inventory opening (asked for in play): " .. sounds_since(sounds_before))
check(covers(false) == nil, "the mod draws nothing to see over the screen: the wands, items and bars are not darkened")
local cover = covers(true)
check(cover and cover[3] == 0 and cover[4] == 0 and cover.sx * 18 >= 640 and cover.sy * 18 >= 640,
  "an unseen square is under the mouse wherever it is: from the screen's corner, as wide and as tall as the screen is wide")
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
check(controls() == true and (globals["potion_cellar_controls_off"] or "") == "", "the player's controls stay on: the player can go on walking, as with the inventory open")
check(comps[CONTROLS].f.mButtonDownRight == true and comps[CONTROLS].f.mButtonDownFire == true, "and the mod writes nothing into what was held down as it opened (a held fire button: tests/held_fire.lua)")
step(5)
check(panel() ~= nil and covers(true) and math.abs(dark() - 0.5) < 0.001 and controls() == true, "the key let go: it stays open, and as dark, the square under the mouse each frame")
sounds_before = #sounds
keys_down[KEY_CELLAR] = true; step(); step(3)
check(PC.cellar_open == false and panel() == nil, "the key pressed and held: closed once, not opened again while it is held")
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/inventory_close", "with the game's sound of its inventory closing, once: " .. sounds_since(sounds_before))
keys_down[KEY_CELLAR] = nil; step()
check(#anim_log == 0, "closed: no animation is asked for")
check(panel() == nil and #gui_log == 0 and controls() == true, "closed: nothing drawn, the square neither (a click fires the wand again)")
check(dark() < 0.5 * (1 - 7 / 60) ^ 3 + 1e-6 and dark() > 0.2, "and the darkening fades out, the game's own way: " .. dark())
step(120)
check(dark() < 0.0001, "to nothing: " .. dark())
local guis_now, least = 0, math.huge
for _, n in pairs(frames_started) do guis_now = guis_now + 1; least = math.min(least, n) end
local before_frames = least
step(10)
least = math.huge
for _, n in pairs(frames_started) do least = math.min(least, n) end
check(guis_now == 2 and least == before_frames + 10, "the square's GUI is one of its own, and its frame is started every frame, the cellar closed too: it never keeps a square of a frame before")
PC.paused_changed(true, false); PC.paused_frame(); PC.paused_changed(false, false)
least = math.huge
for _, n in pairs(frames_started) do least = math.min(least, n) end
check(least == before_frames + 11, "while the game is paused too")
tap(KEY_CELLAR); step()
calls, fade_anew = appearing()
check(calls == "begin fade end" and fade_anew == true, "opened again: the panel's fade-in starts anew")
step(); tap(KEY_CELLAR); step(200)
check(PC.cellar_open == false and controls() == true and dark() < 0.0001, "(closed again)")
-- the box, at the game's pace: it grows to its size, is a little larger for a few frames (never
-- more than 8, across or down, however large the panel is), and has its size after 15 frames
PC.widgets.APPEAR_STEP = APPEAR_STEP_GAME
PC.panel_parts.usual.w = 500
local function box() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
tap(KEY_CELLAR)
local seen = {}
for i = 1, 20 do step(); seen[i] = { w = box()[4], h = box()[5] } end
local full, over_w, over_h = seen[20], 0, 0
for i = 1, 20 do over_w, over_h = math.max(over_w, seen[i].w - full.w), math.max(over_h, seen[i].h - full.h) end
check(full.w >= 500 and seen[1].w < full.w / 2 and seen[7].w < full.w and seen[11].w > full.w and seen[15].w == full.w and seen[15].h == full.h,
  "opened at the game's pace: the panel's box grows, is larger than its size for a while, and has its size after 15 frames")
check(over_w > 7 and over_w <= 8 and over_h <= 8, "a panel 500 wide: never more than 8 larger (" .. over_w .. " across, " .. over_h .. " down; the game's twentieth would be " .. full.w / 20 .. ")")
PC.panel_parts.usual.w = nil
PC.widgets.APPEAR_STEP = 1
step(); tap(KEY_CELLAR); step(200)
check(PC.cellar_open == false and dark() < 0.0001, "(closed again)")

-- The filter box --------------------------------------------------------------------------------
tap(KEY_CELLAR); step(2)
PC.focus_search(PLAYER); step()
check(controls() == false, "(the box has the keyboard: the controls are off)")
keys_down[4] = true; step(); keys_down[4] = nil; step()   -- (the letter a)
check(PC.panel_parts.filter.text() == "a", "(a letter typed into it)")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and panel() == nil, "the key pressed while the filter box has the keyboard: the cellar closes (asked for in play: it stayed open)")
check(PC.ui.search_focus == false and controls() == true and (globals["potion_cellar_controls_off"] or "") == "", "the box gives the keyboard back: the controls are on again")
check(PC.panel_parts.filter.text() == "a", "the key types nothing into the box, and the box keeps its text")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open and PC.ui.search_focus ~= true and controls() == true, "opened again: the box hasn't the keyboard")
PC.focus_search(PLAYER); step()
keys_down[41] = true; step(); keys_down[41] = nil; step()   -- Escape
check(PC.ui.search_focus == false and controls() == true and PC.cellar_open, "Escape: the box gives the keyboard back, the cellar still open")
PC.panel_parts.filter.set(PLAYER, ""); step()
PC.focus_search(PLAYER); step()
check(controls() == false, "(while the box has the keyboard the controls are off: typing isn't walking)")
keys_down[41] = true; step(); keys_down[41] = nil; step()
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "closed: the controls on")

-- With the inventory open -------------------------------------------------------------------------
-- The key closes the inventory and opens the cellar (asked for in play: the inventory's key
-- already did the other way round). The inventory is closed the game's own way: the game is
-- told its inventory key was pressed this frame, as a press of that key would tell it (read
-- in the game's program: closing, it also does what it does to a wand edited in it). The
-- cellar opens once the game says the inventory is closed. In play the game's inventory
-- update came before the mod in each frame, so the mod writes the next frame's number: then
-- the next update closes it whichever comes first.
inventory_update_first = true
inventory_open = true; step(2)
tap(KEY_CELLAR); step()
check(comps[CONTROLS].f.mButtonFrameInventory == frame_num + 1 and inventory_open == false and not PC.cellar_open,
  "the key with the inventory open: the game told its inventory key was pressed, for the next frame, and its next update closes the inventory")
step()
check(PC.cellar_open and panel() ~= nil and controls() == true, "the next frame, the inventory closed: the cellar opens")
check(log():find("the key with the inventory open", 1, true), "the log says so")
tap(KEY_CELLAR); step(2)
check(not PC.cellar_open, "(closed again)")
-- (the update after the mod in the frame: it closes the next frame)
inventory_update_first = nil
inventory_open = true; step(2)
tap(KEY_CELLAR); step()
check(inventory_open and not PC.cellar_open, "the game's update after the mod's frame: not closed this frame")
step()
check(not inventory_open, "closed the next frame")
step()
check(PC.cellar_open, "and the cellar opens")
tap(KEY_CELLAR); step(2)
-- (a counter standing still, as it might while the game is paused: the mod writes it as it is)
inventory_open = true; step(2)
comps[CONTROLS].f.mButtonFrameInventory = 5   -- (the inventory key's last real press)
frozen_frame = frame_num
tap(KEY_CELLAR); step(2)
check(not inventory_open and comps[CONTROLS].f.mButtonFrameInventory == frozen_frame, "the game's frame counter not moving: the mod writes its number as it is, and the inventory closes")
step(3)
check(PC.cellar_open and not inventory_open and comps[CONTROLS].f.mButtonFrameInventory == 5,
  "the cellar opens, and the field gets back what it held, so the game doesn't open the inventory again")
frozen_frame = nil
tap(KEY_CELLAR); step(2)
check(not PC.cellar_open, "(closed again)")
-- a mouse button held (a drag in the inventory): the key does nothing
inventory_open = true; step(2)
local asked = comps[CONTROLS].f.mButtonFrameInventory
mouse_down = true; step(); tap(KEY_CELLAR); step(3); mouse_down = false; step()
check(inventory_open and not PC.cellar_open and comps[CONTROLS].f.mButtonFrameInventory == asked, "a mouse button held: the key does nothing, the inventory stays open")
-- a game that doesn't close it: the cellar isn't opened over the inventory, and the mod asks once
inventory_stuck = true
tap(KEY_CELLAR); step(10)
check(inventory_open and not PC.cellar_open and log():find("the inventory did not close", 1, true) and log():find("frame numbers", 1, true), "the inventory not closed: the cellar stays closed, and the log says so, with the frame numbers")
inventory_stuck = nil
step(5)
check(inventory_open and not PC.cellar_open, "(and nothing more is asked of the game)")
inventory_open = false; step(2)
tap(KEY_CELLAR); step(2)
check(PC.cellar_open and panel() ~= nil, "with the inventory closed again it opens")
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and controls() == true, "and closes")
-- (the controls are on while the cellar is open, so the inventory's key works)
tap(KEY_CELLAR); step(2)
check(PC.cellar_open, "(opened again)")
sounds_before = #sounds
inventory_open = true; step()
check(PC.cellar_open == false and panel() == nil and covers(true) == nil and log():find("the inventory opened", 1, true), "the inventory opened while the cellar is open: the cellar closes, its square gone")
check(sounds_since(sounds_before) == "", "with no sound of the mod's: the game plays its own for the inventory opening")
inventory_open = false; step(2)
check(PC.cellar_open == false, "and stays closed when the inventory is closed again")

-- The body Entangled Worlds gives a dead player ----------------------------------------------------
-- Read in that mod's files: when its player dies it keeps the player's entity in a run value,
-- kills it, and gives the player another entity, tagged ew_notplayer and with the player's
-- tag too, which it kills in turn on a revive. What the cellar keeps is under the player's own
-- entity, and an item kept under the other one would go with it. So the cellar isn't opened
-- in that body, and closes when the player comes to be in it (asked for in play).
add_tag(PLAYER, "ew_notplayer")
printed = {}
sounds_before = #sounds
tap(KEY_CELLAR); step(2)
check(PC.cellar_open == false and panel() == nil, "the key in that body: the cellar isn't opened")
check(printed[#printed] == "Potion Cellar: Panel can't be opened while dead" and sounds_since(sounds_before) == "" and log():find("the key in another mod's body for a dead player (ew_notplayer): not opened", 1, true),
  "a message says so, with no sound, and the log has it: " .. tostring(printed[#printed]))
inventory_open = true; step(2)
local asked_before = comps[CONTROLS].f.mButtonFrameInventory
tap(KEY_CELLAR); step(2)
check(inventory_open and comps[CONTROLS].f.mButtonFrameInventory == asked_before, "with the inventory open: the key doesn't close it either")
inventory_open = false; step(2)
tags[PLAYER].ew_notplayer = nil
tap(KEY_CELLAR); step(2)
check(PC.cellar_open, "the player's own body again: the key opens it")
add_tag(PLAYER, "ew_notplayer")
sounds_before = #sounds
step()
check(PC.cellar_open == false and panel() == nil and covers(true) == nil and log():find("the player is in another mod's body for a dead player (ew_notplayer)", 1, true),
  "open as the player comes to be in that body: it closes, its square gone")
check(sounds_since(sounds_before) == "data/audio/Desktop/ui.bank ui/inventory_close", "with its closing sound")
tags[PLAYER].ew_notplayer = nil
io.write("\nall checks passed\n")
