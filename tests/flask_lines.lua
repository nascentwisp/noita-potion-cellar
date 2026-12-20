-- The empty containers on the Browse Collection page (asked for in play: the page shows what
-- is collected): with "Show Misc Items" ticked (asked for in play: they are misc items to a
-- player), a line for each of the six kinds the cellar has an
-- empty one of, its picture, its name and how many ("x 2"); with "Show Unowned" ticked the
-- others too, faded, "x 0". They are among the other lines by name. Each line's tooltip names
-- its file in the game, as an item's does, so that it can be looked up.
dofile("tests/support/stubs.lua")
globals["potion_cellar_amounts"] = "oil=1000"
globals["potion_cellar_empties"] = "2,1"
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
-- (the mouse at a place in the panel's units, the screen taller than the game's here)
local function mouse_at(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
-- (each with "Empty" before its name: asked for in play)
local NAMES = { "Empty Potion", "Empty Powder pouch", "Empty Jar", "Empty Kaljapullo", "Empty Alchemist's Flask", "Empty Cocktail" }
-- the containers' lines drawn, as the list is read (across, then down): "name x n" and, when
-- the name is grey, "#grey"
local function lines()
  local t = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.z and w.z > -1100 then
      -- (a name cut short, ".." at its end, counts: the longest is wider than a narrow column)
      for _, n in ipairs(NAMES) do if w[2] == n or (w[2]:sub(-2) == ".." and n:sub(1, #w[2] - 2) == w[2]:sub(1, -3)) then t[#t + 1] = w end end
    end
  end
  table.sort(t, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
  local s = {}
  for i, w in ipairs(t) do
    local count
    for _, v in ipairs(gui_log) do if v[1] == "text" and v[4] == w[4] and v[3] > w[3] and v[2]:find("^x ") and (not count or v[3] < count[3]) then count = v end end
    s[i] = w[2] .. " " .. (count and count[2] or "?") .. (w.color[1] < 1 and "#grey" or "")
  end
  return table.concat(s, ", ")
end
-- (a taller panel, so that every line is in view)
PC.panel_parts.usual.h = 435
screen_ui = { 640, 480 }
tap(KEY_CELLAR)
step(3)
check(PC.page() == "view", "(Browse Collection)")
check(lines() == "Empty Alchemist'.. x 0#grey, Empty Cocktail x 0#grey, Empty Jar x 0#grey, Empty Kaljapullo x 0#grey, Empty Potion x 2, Empty Powder pouch x 1",
  "every kind, by name among the other lines: the two the cellar has white with their numbers, the others grey, x 0: " .. lines())
-- (their pictures' IDs: PC.widgets.ID.LINE_CONTAINER and on, two for each, in the grid's order)
local function picture(n) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.LINE_CONTAINER + 2 * (n - 1) then return w end end end
local outline, pouch = picture(4), picture(2)
check(outline and outline[2]:find("jar_outline", 1, true) and outline[5] < 1 and pouch and pouch[2]:find("pouch_outline", 1, true) and pouch[5] == 1 and (pouch.sx or 1) == 1, "each with its empty picture at the list's size, faded for the jar the cellar has none of")

-- the tooltip: the name and the game's file
local jar = drawn("text", "Empty Jar")
mouse_at(jar[3] + 2, jar[4] + 3); step(2)
local tip = own_tip()
check(tip and tip.title == "Empty Jar" and #tip.lines == 1 and tip.lines[1] == "(jar)", "the mouse on it: its name and its file in the game: " .. tostring(tip and tip.lines[1]))
local bottle = drawn("text", "Empty Kaljapullo")
mouse_at(bottle[3] + 2, bottle[4] + 3); step(2)
check(own_tip() and own_tip().lines[1] == "(beer_bottle)", "the beer bottle's: " .. tostring(own_tip() and own_tip().lines[1]))
mouse_at(1, 479); step(2)

-- "Show Unowned" unticked: the ones the cellar has
PC.set_box("show_unowned", false); step(2)
check(lines() == "Empty Potion x 2, Empty Powder pouch x 1", "Show Unowned unticked: only the ones the cellar has: " .. lines())
-- the filter box's text
PC.set_filter("pouch"); step(2)
check(lines() == "Empty Powder pouch x 1", "the filter box's text is looked for in their names: " .. lines())
PC.set_filter("empty"); step(2)
check(lines() == "Empty Potion x 2, Empty Powder pouch x 1", "the word Empty too: " .. lines())
PC.set_filter(""); step(2)
-- "Show Misc Items" unticked: none
PC.set_box("show_misc", false); step(2)
check(lines() == "" and drawn("text", "Oil"), "Show Misc Items unticked: none, the rest as it was")
PC.set_box("show_misc", true); PC.set_box("show_unowned", true); step(2)
-- (no box of their own: asked for in play)
check(not drawn("button", "[x] Flask") and not drawn("button", "[ ] Flask"), "no box of their own")

-- with nothing else in the cellar but an empty container, the list says all are hidden when
-- the boxes leave nothing
PC.amounts = {}; PC.set_box("show_unowned", false); PC.set_box("show_misc", false); step(2)
check(drawn("text", "All Items Hidden"), "an empty container in the cellar, its box unticked: the list says all are hidden")
PC.set_box("show_misc", true); PC.set_box("show_unowned", true); PC.load_cellar(); step(2)

-- the other pages have no such lines
PC.set_page("mix"); step(3)
check(lines() == "", "Mix Potions: no containers' lines in the list (they are in FLASKS)")
PC.set_page("retrieve"); step(3)
check(lines() == "", "Manage Items: none either")

-- everything unlimited: every kind, with the sign
PC.set_page("view"); step(3)
PC.INFINITE_SETTING = true; settings["potion_cellar.infinite"] = true; step(2)
-- (the stand-in counts the sign's three bytes as three letters, so the longest name is cut
-- short: the pictures say which are there)
local all_whole = true
for n = 1, 6 do all_whole = all_whole and picture(n) ~= nil and picture(n)[5] == 1 end
check(all_whole and lines():find("Empty Cocktail x ∞, Empty Jar x ∞, Empty Kaljapullo x ∞, Empty Potion x ∞, Empty Powder p.. x ∞", 1, true),
  "Infinite Cellar: every kind, not faded, with the sign: " .. lines())
