-- Two edges of the list (found by reading, not seen in play).
--   * A cell's area for the mouse ends where its row ends: the room under a list shorter than
--     its space belongs to no cell. (The last row's reached to the bottom of the list's space,
--     so a press far under the last line moved that line's bar, or gave that line's item back.)
--   * What storing would bring ("66+50%", in green, while the mouse is on a Store button) is
--     gone in the frame after the press that stores it. (It stayed for one more frame, on top
--     of the amount that already had it.)
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" density="3" wang_color="ffebcd00" > </CellData>
</Materials>
]]
load_mod(true)
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function texts(pat) local o = {} for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:match(pat) then o[#o + 1] = w end end return o end
-- (the list's numbers of what storing would bring: "+50")
local function adds() local o = {} for _, w in ipairs(texts("^%+%d")) do o[#o + 1] = w[2] end return table.concat(o, " ") end
settings["potion_cellar.page"] = "mix_flask"
globals["potion_cellar_amounts"] = "oil=1000;water=660"
globals["potion_cellar_empties"] = "2,1"
local flask = make_container("flask", { water = 500 })
tap(KEY_CELLAR)
step(3)

-- What storing would bring ------------------------------------------------------------------------
local b = texts("Store Item")[1]
mouse_at_ui(b[3] + 10, b[4] - 20); step(2)
check(adds() ~= "", "(the mouse on a Store button: the list has what storing would bring: " .. adds() .. ")")
mouse_down = true; step()
check(PC.amounts.water == 1160, "(the press stores it)")
step()
check(adds() == "", "the frame after: the list no longer has it: " .. adds())
mouse_down = false; step(2)

-- The room under the list ---------------------------------------------------------------------------
local name = texts("^Water$")[1]
local area = PC.list_view.area
check(name and area.bottom - 5 - name[4] > 100, "(the list is much shorter than its space)")
local before = PC.picked.flask.water
mouse_at_ui(name[3] + 30, area.bottom - 5); step(2)
mouse_down = true; step()
check(PC.picked.flask.water == before and not PC.widgets.grabbed("pick"), "Mix Potions, a press far under the last line: no bar is moved: " .. tostring(before) .. " then " .. tostring(PC.picked.flask.water))
mouse_down = false; step(2)
mouse_at_ui(name[3] + 30, name[4] + 3); step(2)
mouse_down = true; step()
check(PC.widgets.grabbed("pick") ~= nil, "(a press on the line itself moves its bar)")
mouse_down = false; step(2)

settings["potion_cellar.page"] = "retrieve"
local holder = new_entity("potion_cellar_items", PLAYER)
local e = new_entity("item", holder)
add_comp(e, "ItemComponent", { inventory_slot = { 0, 0 }, item_name = "Kiuaskivi", ui_sprite = "data/ui_gfx/items/k.png" })
mouse_at_ui(5, 5); step(3)
local k = texts("Kiuaskivi")[1]
mouse_at_ui(k[3] + 10, area.bottom - 3); step(2)
mouse_down = true; step(); mouse_down = false; step(2)
check(EntityGetParent(e) == holder, "Retrieve Misc Items, a press far under the only line: the item isn't given back")
mouse_at_ui(k[3] + 10, k[4] + 3); step(2)
mouse_down = true; step(); mouse_down = false; step(2)
check(EntityGetParent(e) == INV_QUICK, "(a press on the line gives it back)")
io.write("\nall checks passed\n")
