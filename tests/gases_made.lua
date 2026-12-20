-- Of the game's gases the list has only the ones a flask's reactions can make of the liquids
-- and powders (chosen in play). Read in the game's files: no item takes a gas up, and no
-- script fills a flask with one, so reactions inside a flask are the one way a gas comes to
-- be in one, and a gas no reaction makes could never be owned (in the game's own files:
-- Unicorn Farts and two of the smokes, which only effects give off). One made of what was
-- itself made counts; one that needs air doesn't, nor one made only of a gas that isn't
-- made. Any gas still gets a line once the cellar or a carried flask holds some.
-- (The materials and the reactions are this test's own.)
dofile("tests/support/stubs.lua")
local LIQUIDS = { { "water", "water" }, { "lava", "lava" }, { "acid", "acid" } }
local SANDS = { { "sand", "sand" } }
local GASES = { { "steam", "steam" }, { "fumes", "fumes" }, { "farts", "unicorn farts" }, { "mist", "mist" }, { "haze", "haze" } }
local ALL = {}
for _, t in ipairs({ LIQUIDS, SANDS, GASES }) do for _, m in ipairs(t) do ALL[#ALL + 1] = m end end
local function ids(t) local o = {}; for i, m in ipairs(t) do o[i] = m[1] end; return o end
function CellFactory_GetAllLiquids() return ids(LIQUIDS) end
function CellFactory_GetAllGases() return ids(GASES) end
function CellFactory_GetAllSands() return ids(SANDS) end
function CellFactory_GetType(id) for n, m in ipairs(ALL) do if m[1] == id then return n end end return -1 end
function CellFactory_GetUIName(n) return ALL[n] and ALL[n][2] or "" end
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" />
  <CellData name="lava" density="2" />
  <CellData name="acid" density="3" />
  <CellData name="sand" liquid_sand="1" density="4" />
  <CellData name="steam" cell_type="gas" density="5" />
  <CellData name="fumes" cell_type="gas" density="6" />
  <CellData name="farts" cell_type="gas" density="7" />
  <CellData name="mist" cell_type="gas" density="8" />
  <CellData name="haze" cell_type="gas" density="9" />
  <!-- two liquids make a gas; that gas and a powder make another -->
  <Reaction probability="80" input_cell1="water" input_cell2="lava" output_cell1="steam" output_cell2="lava" />
  <Reaction probability="80" input_cell1="steam" input_cell2="sand" output_cell1="fumes" output_cell2="sand" />
  <!-- one that needs air; one made only of a gas nothing makes -->
  <Reaction probability="80" input_cell1="acid" input_cell2="air" output_cell1="mist" output_cell2="air" />
  <Reaction probability="80" input_cell1="farts" input_cell2="water" output_cell1="haze" output_cell2="water" />
</Materials>
]]
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function listed()
  local t = {}
  for _, s in ipairs(PC.substances()) do t[#t + 1] = s.kind .. " " .. s.id end
  table.sort(t)
  return table.concat(t, ", ")
end
local all = listed()
check(all:find("gas steam", 1, true), "a gas two liquids make in a flask is listed: " .. all)
check(all:find("gas fumes", 1, true), "and one made of a gas that is made, with a powder")
check(not all:find("farts", 1, true), "a gas no reaction makes has no line")
check(not all:find("mist", 1, true), "nor one whose reaction needs air: a flask has none")
check(not all:find("haze", 1, true), "nor one made only of a gas that nothing makes")
check(all == "gas fumes, gas steam, liquid acid, liquid lava, liquid water, powder sand", "the liquids and the powder are all listed, as before: " .. all)
check(PC.substance_know("farts") and listed():find("gas farts", 1, true), "found in a flask or the cellar: it has a line then, as a gas")
io.write("\nall checks passed\n")
