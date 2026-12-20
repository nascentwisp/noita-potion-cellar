-- The list with as many substances as the game has: more than fit, so it scrolls. The mouse
-- wheel scrolls it while the panel has focus, and the game's change of the held item on that
-- wheel turn is undone. The panel has focus from the key that opens it (asked for in play: it
-- needed a click first), until a press elsewhere; a press on it gives it back.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) end
function GameTextGetTranslatedOrNot(s) return s end
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
-- (a panel 50 shorter than the tests' usual one, for six lines in view: the Browse Collection page
-- has nothing of its own above the boxes, and the title bar's count is on its pages' second
-- line)
PC.panel_parts.usual.h = 217
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

tap(KEY_CELLAR)
step(2)
local p = panel()
-- (two columns: a picture's column, 20, and names 110 wide, twice, 4 between them, 3 at each
-- side: 270; six lines of 20 and 4 above them: the list is 124 tall; the scroll bar makes the
-- panel 6 wider)
check(p[2] == 103 and p[4] == 276 and p[2] + p[4] + 2 == 381,
  "more lines than fit: the panel is wider by the scroll bar's gutter, its border ending at 381, left of the sister mod's panel: " .. p[4])
check(drawn("text", "Liquid 01") and drawn("text", "Liquid 12") and not drawn("text", "Liquid 13") and not drawn("text", "Liquid 60"),
  "its usual size has room for six lines of two: the first twelve are drawn")
check(p[3] == 30 and p[3] + p[5] + 2 <= 360, "and the panel, on its Browse Collection page with its options shown, ends on the game's screen (360 tall): " .. p[3] + p[5] + 2)
local first_y = drawn("text", "Liquid 01")[4]

-- opened by its key, the panel has focus: the wheel scrolls a line a notch, with no click before
check(PC.ui.panel_focus == true, "opened by its key: the panel has focus")
local inv2 = EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")
comps[inv2].f.mActiveItem = WAND
step()
local other = new_entity("flask", INV_QUICK)
wheel = 1; comps[inv2].f.mActiveItem = other; step(); wheel = 0; step(12)
check(drawn("text", "Liquid 03")[4] == first_y and drawn("text", "Liquid 14") and not drawn("text", "Liquid 15"),
  "a notch of the wheel: the list is a line further (the second line where the first was, the seventh in view)")
check(comps[inv2].f.mActiveItem == WAND, "and the item held before the wheel turned is held again")
for _ = 1, 70 do wheel = 1; step(); wheel = 0; step() end
step(20)
check(drawn("text", "Liquid 60") and drawn("text", "Liquid 49")[4] == first_y and not drawn("text", "Liquid 48"),
  "scrolled to its end, and no further: the last six lines")

-- a press elsewhere takes the focus away, and the wheel does nothing to the list then
mouse_at_ui(20, 300); mouse_point = { 20, 300 }; step()
mouse_down = true; step(); mouse_down = false; step()
check(PC.ui.panel_focus == false, "a press elsewhere: no focus")
wheel = -1; step(); wheel = 0; step(10)
check(drawn("text", "Liquid 49")[4] == first_y, "the wheel with no focus: the list stays")
-- a press on the panel gives it back
local mx, my = p[2] + 30, first_y + 30
mouse_at_ui(mx, my); mouse_point = { mx, my }; step()
mouse_down = true; step(); mouse_down = false; step()
check(PC.ui.panel_focus == true, "a press on the panel: it has focus again")
wheel = -1; step(); wheel = 0; step(12)
check(drawn("text", "Liquid 47")[4] == first_y, "and the wheel scrolls the list again")
-- closed and opened again: focus again, whatever it was
mouse_at_ui(20, 300); mouse_point = { 20, 300 }; step()
mouse_down = true; step(); mouse_down = false; step()
tap(KEY_CELLAR); step(2)
check(panel() == nil and not PC.ui.panel_focus, "(closed: no focus)")
tap(KEY_CELLAR); step(2)
check(panel() and PC.ui.panel_focus == true, "closed and opened again: the panel has focus")
io.write("\nall checks passed\n")
