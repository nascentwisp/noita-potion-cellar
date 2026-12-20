-- The Mix Potions page's "Filter By Type:" line (asked for in play: Browse Collection's, without
-- Misc, which that page doesn't list): Gas, Fire, Liquid, Powder, Solid, the same boxes and
-- settings as Browse Collection's, so a box unticked on one page is unticked on the other. The
-- page has no other boxes; Manage Items has none.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="oil" density="2" wang_color="ff3B3B3C" > <Graphics color="00000000" /> </CellData>
  <CellData name="sand" density="3" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function owned_line(name)
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.color and w.color[1] == 1 then return w end end
end
local function boxes()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "button" and w[2]:match("^%[.%] ") then t[#t + 1] = w[2] end end
  return table.concat(t, ", ")
end

PC.panel_parts.usual.w = 300
screen_ui = { 640, 1400 }
PC.panel_parts.usual.h = 1355
settings["potion_cellar.page"] = "mix"
-- (Fire and Solid ticked, as they begin in the game: the stand-in has them unticked)
settings["potion_cellar.show_fire"] = true
settings["potion_cellar.show_static"] = true
globals["potion_cellar_amounts"] = "oil=1000;sand=1307;water=658"
globals["potion_cellar_empties"] = "2,1"
tap(KEY_CELLAR)
step(2)

check(boxes() == "[x] Gas, [x] Fire, [x] Liquid, [x] Powder, [x] Solid", "Mix Potions: the five type boxes, no Misc, no Display Options: " .. boxes())
check(drawn("text", PC.text.panel.show) ~= nil and not drawn("text", PC.text.panel.options), "with the line's label, Filter By Type:, and not Display Options:")
check(owned_line("Water") and owned_line("Oil") and owned_line("Sand"), "all ticked: every material there is some of")

click = { match = "[x] Powder" }; step(2); click = nil
check(settings["potion_cellar.show_solids"] == false and drawn("button", "[ ] Powder"), "a click unticks Powder: its setting, the same as Browse Collection's")
check(owned_line("Water") and owned_line("Oil") and not owned_line("Sand"), "the powders are gone from the list, the liquids stay")

PC.set_page("view"); step(2)
check(drawn("button", "[ ] Powder") and drawn("button", "[x] Misc") and drawn("button", "[x] Show Unowned"), "Browse Collection: Powder unticked there too, with its own Misc and Display Options")
PC.set_box("show_solids", true); PC.set_box("show_liquids", false); step()
PC.set_page("mix"); step(2)
check(drawn("button", "[x] Powder") and drawn("button", "[ ] Liquid") and owned_line("Sand") and not owned_line("Water") and not owned_line("Oil"),
  "and back on Mix Potions: as Browse Collection left them")

PC.set_page("retrieve"); step(2)
check(boxes() == "", "Manage Items: no boxes: " .. boxes())
