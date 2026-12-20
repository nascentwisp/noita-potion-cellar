-- A material no run can give has no line (asked for in play): Steam - Trailer, whose only
-- maker is Pressurized Wood, which nothing puts in the world (read in the game's data). It
-- still gets one when the cellar or a carried flask is found to hold some (another mod could
-- make it), as any material the list hadn't does.
-- (The materials are this test's own.)
dofile("tests/support/stubs.lua")
local LIQUIDS = { { "water", "water" } }
local GASES = { { "steam", "steam" }, { "steam_trailer", "steam" } }
local ALL = { LIQUIDS[1], GASES[1], GASES[2] }
local function ids(t) local o = {}; for i, m in ipairs(t) do o[i] = m[1] end; return o end
function CellFactory_GetAllLiquids() return ids(LIQUIDS) end
function CellFactory_GetAllGases() return ids(GASES) end
function CellFactory_GetAllSands() return {} end
function CellFactory_GetType(id) for n, m in ipairs(ALL) do if m[1] == id then return n end end return -1 end
function CellFactory_GetUIName(n) return ALL[n][2] end
-- (a reaction here makes both steams, so it isn't for want of one that the trailer's has no
-- line: a gas no reaction makes has none either, tests/gases_made.lua)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" />
  <CellData name="steam" cell_type="gas" density="2" />
  <CellData name="steam_trailer" cell_type="gas" density="3" />
  <Reaction probability="50" input_cell1="water" input_cell2="water" output_cell1="steam" output_cell2="steam_trailer" />
</Materials>
]]
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function listed()
  local t = {}
  for _, s in ipairs(PC.substances()) do t[#t + 1] = s.id end
  table.sort(t)
  return table.concat(t, ", ")
end
check(listed() == "steam, water", "the game's lists give it, and it has no line: " .. listed())
check(PC.substance_know("steam_trailer") and listed() == "steam, steam_trailer, water", "found in a flask or the cellar: it has a line then: " .. listed())
io.write("\nall checks passed\n")
