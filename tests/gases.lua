-- The gases have a box of their own, "Show Gases" (asked for in play), though a gas has the
-- flask for its picture as a liquid has. A name that both a gas and a liquid have (the game's
-- Smoke) is two substances, each listed by its own box.
-- (The materials are this test's own.)
dofile("tests/support/stubs.lua")
local LIQUIDS = { { "oil", "oil" }, { "smoke_liquid", "smoke" } }
local GASES = { { "smoke", "smoke" }, { "steam", "steam" } }
local SANDS = { { "sand", "sand" } }
local ALL = {}
for _, t in ipairs({ LIQUIDS, GASES, SANDS }) do for _, m in ipairs(t) do ALL[#ALL + 1] = m end end
local function ids(t) local o = {}; for i, m in ipairs(t) do o[i] = m[1] end; return o end
function CellFactory_GetAllLiquids() return ids(LIQUIDS) end
function CellFactory_GetAllGases() return ids(GASES) end
function CellFactory_GetAllSands() return ids(SANDS) end
function CellFactory_GetType(id) for n, m in ipairs(ALL) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return ALL[n][2] end
-- (both gases are ones a flask's reactions make: only such gases are listed)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="oil" density="1" />
  <CellData name="smoke_liquid" density="2" />
  <CellData name="sand" liquid_sand="1" density="3" />
  <CellData name="smoke" cell_type="gas" density="4" />
  <CellData name="steam" cell_type="gas" density="5" />
  <Reaction probability="50" input_cell1="oil" input_cell2="sand" output_cell1="smoke" output_cell2="steam" />
</Materials>
]]
-- (Show Misc Items unticked: the empty containers' lines, which it also lists, are
-- tests/flask_lines.lua's)
settings["potion_cellar.show_misc"] = false
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
-- (as the list is read: across a line, then the next)
local function as_read(t)
  table.sort(t, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
  local s = {}
  for i, w in ipairs(t) do s[i] = w[2] end
  return table.concat(s, ", ")
end
local function names()
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.color and w.color[1] == 0.6 and not w[2]:match("^%d+[x%%]?$") and w[2] ~= "Filter By Name..." and not w[2]:match("^Po[tu][ic][oh]n?") then t[#t + 1] = w end
  end
  return as_read(t)
end
local function boxes(potions, gases, powders)
  PC.set_box("show_liquids", potions); PC.set_box("show_gases", gases); PC.set_box("show_solids", powders); step(2)
end

tap(KEY_CELLAR)
step(2)
check(names() == "Oil, Sand, Smoke, Smoke - Liquid, Steam", "all three ticked: every material: " .. names())
boxes(true, false, true)
check(names() == "Oil, Sand, Smoke - Liquid", "Show Gases unticked: no gas: " .. names())
boxes(false, true, false)
check(names() == "Smoke, Steam", "Show Gases alone: the gases: " .. names())
boxes(true, false, false)
check(names() == "Oil, Smoke - Liquid", "Show Liquids alone: the liquids: " .. names())

-- (a name's gas and its liquid are two substances, each with its own box)
boxes(false, false, true)
check(names() == "Sand", "Show Powders alone: neither: " .. names())
boxes(false, false, false)
check(names() == "All Items Hidden", "none of the three: the list says all are hidden")
io.write("\nall checks passed\n")
