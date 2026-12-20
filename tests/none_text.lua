-- What the list says with no line (asked for in play). "All Items Hidden" (on another page
-- than Browse Collection: all potions, all powders, all misc items) only when something is hidden: on the Browse Collection page with "Show Unowned" ticked (the boxes or the filter
-- box's text leave nothing of all there is), or with it unticked while the cellar holds
-- something they leave out; on another page, while the cellar holds something the page lists
-- and the filter box's text leaves none of it. Otherwise the list says what the cellar has
-- none of: items (Browse Collection), potions, powders, misc items. What a page lists by itself
-- (a Mix page: the potions or the powders; Retrieve: the misc items) is no filter for this.
-- (The materials are this test's own.)
dofile("tests/support/stubs.lua")
local LIQUIDS = { { "oil", "oil" } }
local SANDS = { { "sand", "sand" } }
local ALL = { LIQUIDS[1], SANDS[1] }
function CellFactory_GetAllLiquids() return { "oil" } end
function CellFactory_GetAllGases() return {} end
function CellFactory_GetAllSands() return { "sand" } end
function CellFactory_GetType(id) for n, m in ipairs(ALL) do if m[1] == id then return n end end end
function CellFactory_GetUIName(n) return ALL[n][2] end
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local HIDDEN = "All Items Hidden"
local HIDDEN_ON = { mix = "All Potions Hidden", retrieve = "All Misc Items Hidden" }
local NONE = { view = "No Items In The Cellar", mix = "No Potions In The Cellar", retrieve = "No Misc Items In The Cellar" }
-- which of them the list says
local function says()
  local found = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" then
      if w[2] == HIDDEN then found[#found + 1] = w[2] end
      for _, text in pairs(HIDDEN_ON) do if w[2] == text then found[#found + 1] = text end end
      for _, text in pairs(NONE) do if w[2] == text then found[#found + 1] = text end end
    end
  end
  return table.concat(found, " + ")
end
local function page(p) PC.set_page(p); step(3) end
local function filter(text) PC.set_filter(text); step(2) end

local stone = make_item("kiuaskivi")
comps[INV2].f.mActiveItem = WAND   -- (the wand held: the item is stored at once)
tap(KEY_CELLAR)
step(3)

-- The cellar holds nothing --------------------------------------------------------------------
check(says() == "", "Browse Collection, Show Unowned ticked: everything is listed, faded: " .. says())
filter("zzz")
check(says() == HIDDEN, "the filter box's text leaving none, Show Unowned ticked: hidden: " .. says())
filter("")
for _, box in ipairs({ "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }) do PC.set_box(box, false) end
step(2)
check(says() == HIDDEN, "every type's box unticked, Show Unowned ticked: hidden: " .. says())
for _, box in ipairs({ "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }) do PC.set_box(box, true) end
PC.set_box("show_unowned", false); step(2)
check(says() == NONE.view, "Show Unowned unticked and nothing in the cellar: no items in the cellar: " .. says())
filter("zzz")
check(says() == NONE.view, "and the same with text in the filter box (nothing is there to hide): " .. says())
filter("")
page("mix")
check(says() == NONE.mix, "Mix Potions: no materials: " .. says())
page("retrieve")
check(says() == NONE.retrieve, "Manage Items: no misc items: " .. says())

-- Some sand ---------------------------------------------------------------------------------------
PC.add_amount("sand", 300)
page("view")
check(says() == "", "(some sand: Browse Collection lists it)")
PC.set_box("show_solids", false); step(2)
check(says() == HIDDEN, "its box unticked, Show Unowned unticked: the cellar holds something, hidden: " .. says())
PC.set_box("show_solids", true); filter("zzz")
check(says() == HIDDEN, "the filter box's text leaving it out: hidden: " .. says())
filter("")
page("retrieve")
check(says() == NONE.retrieve, "Retrieve with only a powder: no misc items (what the page lists is no filter): " .. says())
page("mix")
check(says() == "", "(Mix Potions lists the sand)")
filter("zzz")
check(says() == HIDDEN_ON.mix, "Mix Potions, the filter box's text leaving the sand out: all materials hidden: " .. says())
filter("")
-- (the page's own boxes, Filter By State, hide as the text does)
PC.set_box("mix_show_solids", false); step(2)
check(says() == HIDDEN_ON.mix, "Mix Potions, its Powder box unticked, the sand left out: hidden, not none in the cellar: " .. says())
PC.set_box("mix_show_solids", true); step(2)
check(says() == "", "(ticked again: the sand is listed)")

-- Some oil, and a misc item ---------------------------------------------------------------------------
PC.add_amount("oil", 200)
check((function() step(2); return says() end)() == "", "(some oil: Mix Potions lists it)")
filter("zzz")
check(says() == HIDDEN_ON.mix, "Mix Potions, the text leaving both out: all materials hidden: " .. says())
page("retrieve")
check(says() == NONE.retrieve, "Retrieve with no item kept: no misc items, whatever the text: " .. says())
filter("")
PC.store(PLAYER, stone); step(4)
check(says() == "", "(an item kept: Retrieve lists it)")
filter("zzz")
check(says() == HIDDEN_ON.retrieve, "Retrieve, the text leaving the item out: all misc items hidden: " .. says())
filter("")
io.write("\nall checks passed\n")
