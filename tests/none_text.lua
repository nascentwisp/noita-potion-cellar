-- What the list says with no line (asked for in play). "All Items Hidden" (on another page
-- than Browse Cellar: all potions, all powders, all misc items) only when something is hidden: on the Browse Cellar page with "Show Unowned" ticked (the boxes or the filter
-- box's text leave nothing of all there is), or with it unticked while the cellar holds
-- something they leave out; on another page, while the cellar holds something the page lists
-- and the filter box's text leaves none of it. Otherwise the list says what the cellar has
-- none of: items (Browse Cellar), potions, powders, misc items. What a page lists by itself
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
local HIDDEN_ON = { mix_flask = "All Potions Hidden", mix_pouch = "All Powders Hidden", retrieve = "All Misc Items Hidden" }
local NONE = { view = "No Items In The Cellar", mix_flask = "No Potions In The Cellar", mix_pouch = "No Powders In The Cellar", retrieve = "No Misc Items In The Cellar" }
-- which of the five the list says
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
check(says() == "", "Browse Cellar, Show Unowned ticked: everything is listed, faded: " .. says())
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
page("mix_flask")
check(says() == NONE.mix_flask, "Mix Potions: no potions: " .. says())
page("mix_pouch")
check(says() == NONE.mix_pouch, "Mix Powders: no powders: " .. says())
page("retrieve")
check(says() == NONE.retrieve, "Retrieve Misc Items: no misc items: " .. says())

-- Some sand ---------------------------------------------------------------------------------------
PC.add_amount("sand", 300)
page("view")
check(says() == "", "(some sand: Browse Cellar lists it)")
PC.set_box("show_solids", false); step(2)
check(says() == HIDDEN, "its box unticked, Show Unowned unticked: the cellar holds something, hidden: " .. says())
PC.set_box("show_solids", true); filter("zzz")
check(says() == HIDDEN, "the filter box's text leaving it out: hidden: " .. says())
filter("")
page("mix_flask")
check(says() == NONE.mix_flask, "Mix Potions with only a powder in the cellar: no potions (what the page lists is no filter): " .. says())
page("retrieve")
check(says() == NONE.retrieve, "Retrieve with only a powder: no misc items: " .. says())
page("mix_pouch")
check(says() == "", "(Mix Powders lists the sand)")
filter("zzz")
check(says() == HIDDEN_ON.mix_pouch, "Mix Powders, the filter box's text leaving the sand out: all powders hidden: " .. says())
page("mix_flask")
check(says() == NONE.mix_flask, "Mix Potions with that text: still no potions: " .. says())
filter("")

-- Some oil, and a misc item ---------------------------------------------------------------------------
PC.add_amount("oil", 200)
check((function() step(2); return says() end)() == "", "(some oil: Mix Potions lists it)")
filter("zzz")
check(says() == HIDDEN_ON.mix_flask, "Mix Potions, the text leaving the oil out: all potions hidden: " .. says())
page("retrieve")
check(says() == NONE.retrieve, "Retrieve with no item kept: no misc items, whatever the text: " .. says())
filter("")
PC.store(PLAYER, stone); step(4)
check(says() == "", "(an item kept: Retrieve lists it)")
filter("zzz")
check(says() == HIDDEN_ON.retrieve, "Retrieve, the text leaving the item out: all misc items hidden: " .. says())
filter("")
io.write("\nall checks passed\n")
