-- The list with as many substances as the game has: more than fit, so it scrolls. The mouse
-- wheel scrolls it while the panel has focus (from a press on it), and the game's change of
-- the held item on that wheel turn is undone.
dofile("tests/support/stubs.lua")
-- (sixty liquids, m01 to m60, each with its own name)
function CellFactory_GetAllLiquids() local o = {}; for i = 1, 60 do o[i] = string.format("m%02d", i) end; return o end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetType(id) return tonumber(id:sub(2)) end
function CellFactory_GetUIName(n) return string.format("Liquid %02d", n) end
function GameTextGetTranslatedOrNot(s) return s end
dofile(MOD_ROOT .. "init.lua")
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

inventory_open = true
step(2)
local p = panel()
-- (seven lines of 20 and 4 above them: the list is 144 tall; the scroll bar makes the panel 6 wider.
-- The stand-in's letters are all 5 wide, so its widest line, the Store all buttons' 155 with 3
-- at each side, is wider than the usual width, 136: in the game that line is 120 wide and the
-- panel its usual width)
check(p[2] == 212 and p[4] == 167 and p[2] + p[4] + 2 == 381,
  "more lines than fit: the panel is wider by the scroll bar's gutter, its border ending at 381, left of the sister mod's panel: " .. p[4])
check(drawn("text", "Liquid 01") and drawn("text", "Liquid 07") and not drawn("text", "Liquid 08") and not drawn("text", "Liquid 60"),
  "its usual height has room for seven lines: the first seven are drawn")
check(p[3] == 50 and p[3] + p[5] + 2 <= 360, "and the panel, with its options shown, ends on the game's screen (360 tall): " .. p[3] + p[5] + 2)
local first_y = drawn("text", "Liquid 01")[4]

-- the wheel does nothing to the list without focus
wheel = 1; step(); wheel = 0; step(10)
check(drawn("text", "Liquid 01")[4] == first_y, "the wheel with no focus: the list stays")

-- a press on the panel gives it focus; the wheel then scrolls a line a notch
local mx, my = p[2] + 30, first_y + 30
mouse_at_ui(mx, my); mouse_point = { mx, my }; step()
mouse_down = true; step(); mouse_down = false; step()
check(PC.ui.panel_focus == true, "a press on the panel: it has focus")
local inv2 = EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")
comps[inv2].f.mActiveItem = WAND
step()
local other = new_entity("flask", INV_QUICK)
wheel = 1; comps[inv2].f.mActiveItem = other; step(); wheel = 0; step(12)
check(drawn("text", "Liquid 02")[4] == first_y and drawn("text", "Liquid 08") and not drawn("text", "Liquid 09"),
  "a notch of the wheel: the list is a line further (the second line where the first was, the eighth in view)")
check(comps[inv2].f.mActiveItem == WAND, "and the item held before the wheel turned is held again")
for _ = 1, 70 do wheel = 1; step(); wheel = 0; step() end
step(20)
check(drawn("text", "Liquid 60") and drawn("text", "Liquid 54")[4] == first_y and not drawn("text", "Liquid 53"),
  "scrolled to its end, and no further: the last seven lines")

-- a press elsewhere takes the focus away
mouse_at_ui(20, 300); mouse_point = { 20, 300 }; step()
mouse_down = true; step(); mouse_down = false; step()
check(PC.ui.panel_focus == false, "a press elsewhere: no focus")
io.write("\nall checks passed\n")
