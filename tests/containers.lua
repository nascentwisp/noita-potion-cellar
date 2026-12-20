-- The game's other flasks (asked for in play): the beer bottle it makes at midsummer, the flask
-- an alchemist throws and the cocktail a fire Hiisi throws are containers as the jar is
-- (tests/jar.lua): a stored one is poured into the cellar and is one more empty one of its
-- own, the cellar says nothing of them while it has none, and on Mix Potions one can be
-- chosen for the new mixture, as the pouch can (asked for in play: one page, any material in
-- any container). They don't all hold what a flask holds: an alchemist's flask holds half, a
-- cocktail 401, a pouch half as much again, and with one of them chosen a full one is what
-- that one holds, the slider's track too.
dofile("tests/support/stubs.lua")
-- (each material has a density of its own, so that none is the same stuff as another by
-- accident)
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
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function contents(e)
  local c = comps[EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")].f.count_per_material_type
  local parts = {}
  for i, n in ipairs(c) do if n > 0 then parts[#parts + 1] = CellFactory_GetName(i - 1) .. "=" .. n end end
  table.sort(parts)
  return table.concat(parts, ";")
end
local function carried(e) return EntityGetParent(e) == INV_QUICK end
local function hold(e) comps[INV2].f.mActiveItem = e end
local function item(e) return comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f end
local function press_at(x, y)
  mouse_at_ui(x, y); step()
  mouse_down = true; step(); mouse_down = false; step()
  mouse_at_ui(20, 300); step()
end
-- On Mix Potions, the flasks a new mixture can be made in (the pouch, the second cell, is
-- left out here): each one's picture and number, and a number's colour when it isn't white
-- (store_containers); where to press to choose each, its picture's middle
local function empties_drawn()
  local found, places = {}, {}
  for _, c in ipairs((store_containers())) do
    if c.kind ~= "pouch" then
      local col = c.count_widget.color
      found[#found + 1] = c.kind .. " " .. c.count .. (hex(col) ~= "ffffff" and ("#" .. hex(col)) or "")
      places[#found] = { c.picture[3] + 16, c.picture[4] + 16 }
    end
  end
  return table.concat(found, ", "), places
end
-- the tooltips on that line: each one's two parts, once
local function tips()
  local found, has = {}, {}
  for _, w in ipairs(gui_log) do
    if w[1] == "tooltip" and not has[w[2]] and not w[2]:find("^New ") and not w[2]:find("^The cellar") and not w[2]:find("^You") then
      has[w[2]] = true
      found[#found + 1] = w[2] .. (w[3] ~= "" and (" / " .. w[3]) or "")
    end
  end
  return table.concat(found, ", ")
end
-- (a place in the Mix button's body: the arrow's top edge, 5 in and 5 down)
local function arrow_at()
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_ARROW + 1 then return w[3] + 5, w[4] + 5 end end
end
local function large()
  local outline, whose = nil, nil
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] == PC.widgets.ID.MIX_OUTLINE then outline = w end
    whose = w[1] == "image" and w[2]:match("rows/(%a+)_%d+%.png$") or whose
  end
  return outline, outline and outline[2]:match("([%w_]+)%.png$"), whose
end
local function mix_percent()
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^%d+%%$") and w.z and w.z <= -1100 then return w[2] end end
end
local GREY = hex(PC.widgets.DIM)

PC.panel_parts.usual.w = 420
globals["potion_cellar_amounts"] = "oil=1000;water=2000"
globals["potion_cellar_empties"] = "2,1"
settings["potion_cellar.page"] = "mix"
tap(KEY_CELLAR)
step(2)

-- Stored -------------------------------------------------------------------------------------------
-- (as the game makes them: the bottle with no tag of the flask's; the alchemist's flask
-- holding twice what its size says; the cocktail with the flask's picture and a name of its
-- own; each with the name its file gives it while held)
local BOTTLE = { sprite = "data/items_gfx/beer_bottle.png", no_tag = true, ui_name = "$item_kaljapullo" }
local THROWN = { sprite = "data/ui_gfx/items/potion_alchemist.png", holds = 500 }
local COCKTAIL = { name = "$item_cocktail", no_tag = true, ui_name = "$item_cocktail", holds = 401 }
local bottle = make_container("flask", { water = 500 }, BOTTLE)
local thrown = make_container("flask", { water = 1000 }, THROWN)
local cocktail = make_container("flask", { oil = 200 }, COCKTAIL)
step(2)
-- Mix Potions' containers: each one's picture and number (store_containers; the flask in
-- gold, the one a new mixture is made in). The pouch, the second cell, on its own.
local function cells() return (select(2, store_containers()):gsub(", pouch x [^,]*", "")) end
local function pouch_cell() return select(2, store_containers()):match("pouch x [^,]*") end
local GOLD = "ffd966"
check(#store_containers() == 6 and store_containers()[2].kind == "pouch" and pouch_cell() == "pouch x 1#cccccc faded",
  "six containers, the pouch second, after the flask (asked for in play); the cellar has one: a click would choose it: " .. tostring(pouch_cell()))
check(cells() == "potion x 2#" .. GOLD .. ", potion_alchemist x 0#" .. GREY .. " faded, jar x 0#" .. GREY .. " faded, bottle x 0#" .. GREY .. " faded, potion x 0#" .. GREY .. " faded",
  "none of them in the cellar: every container is there all the same, the ones there is none of with a grey x 0 and their pictures faded: " .. cells())
-- a container's tooltip: the mod's own (mod_tip), with the mouse on the container's picture;
-- tip_top: how far up any of them goes; tip_above: every one's lines end 10 above its own cell
local tip_top, tip_above, tip_game = math.huge, true, false
local function tip_of(n)
  local p = store_containers()[n].picture
  mouse_at_ui(p[3] + 16, p[4] + 16); step(2)
  local tip, bottom = mod_tip(), 0
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.z == -10100 then bottom, tip_top = math.max(bottom, w[4] + 11), math.min(tip_top, w[4]) end
    tip_game = tip_game or w[1] == "tooltip"
  end
  tip_above = tip_above and bottom > 0 and bottom <= p[4] - 10 and bottom >= p[4] - 14
  mouse_at_ui(1, screen_ui[2] - 1); step(2)
  return tip
end
local tips = {}
for n = 1, #store_containers() do tips[n] = tip_of(n) end
check(not drawn("text", "Alchemist Potion") and not drawn("text", "Jar") and not drawn("text", "Kaljapullo"), "no name beside a picture (asked for in play): it is in the tooltip")
check(table.concat(tips, ", ") == "Potion / Selected, Powder pouch / Holds 150% of a Potion / Materials inside do not react / Click to use, Alchemist Potion / Holds 50% of a Potion / The Cellar has none, Jar / Holds 100% of a Potion / The Cellar has none, Kaljapullo / Holds 100% of a Potion / Materials inside do not react / The Cellar has none, Cocktail / Holds 41% of a Potion / Materials inside do not react / The Cellar has none",
  "each has a tooltip (asked for in play): its name, what it holds (asked for in play: the jar's and the beer bottle's too, not the flask's; rounded up as the slider's numbers are, the cocktail's 401 41%, asked for in play), for the cocktail, the pouch and the beer bottle that the game runs no reactions in them (asked for in play; the bottle's file, beer_bottle.xml, has no do_reactions), and whether a click chooses it: " .. table.concat(tips, ", "))
check(not tip_game and tip_top >= 7 and tip_above,
  "the mod's own tooltip, right above the container's own cell (asked for in play: the second row's read as the first row's from above the first row), so all of it is on the screen (seen in play: the game's own went down from the cell, the cocktail's off the screen's bottom): the highest line at " .. tip_top)
local first = store_containers()[1]
-- (the beer bottle and the pouch as tall as the flask (asked for in play): what is seen of
-- each is 10 and 16 rows of its picture against the flask's 14, so they are drawn 14/10 and
-- 14/16 as large, around their cell's middle; the flask as it is)
do
  local ok = true
  for _, c in ipairs((store_containers())) do
    local k = ({ bottle = 14 / 10, pouch = 14 / 16 })[c.kind] or 1
    local off = 8 * 2 * (1 - k)
    for _, w in ipairs({ c.drawn, c.outline }) do
      ok = ok and w.sx == 2 * k and w[3] == c.cell[3] + off and w[4] == c.cell[4] + off
    end
  end
  check(ok, "the beer bottle drawn larger and the pouch smaller, as tall as the flask, in their cells' middles")
end
check(first.picture.sx == 2 and first.outline.sx == 2 and first.count_widget[3] == first.picture[3] + 32 + 4 and first.count_widget[4] == first.picture[4] + 13 - PC.widgets.TEXT_TOP,
  "its picture at twice the list's size, its number the padding right of it, in the picture's middle")

-- What storing would add (asked for in play) -----------------------------------------------------
-- The mouse on a Store button: in each container's number, in green, how many more empty
-- ones storing would give ("x 2+1"); nothing moves for it (its room is always kept).
local GREEN = "73ff73"
local before = cells()
local before_x = store_containers()[6].picture[3]
check(not before:find("<", 1, true), "the mouse elsewhere: no green numbers")
hover_store("Store Kaljapullo (50% Full)")
check(cells() == "potion x 2#" .. GOLD .. ", potion_alchemist x 0#" .. GREY .. " faded, jar x 0#" .. GREY .. " faded, bottle x 0<+1>#" .. GREY .. " faded, potion x 0#" .. GREY .. " faded",
  "the mouse on the beer bottle's button (named as the game names it while held): +1 in the beer bottles' number: " .. cells())
local plus
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "+1" then plus = w end end
local zero = store_containers()[5].count_widget
check(zero[2] == "x 0" and plus[3] == zero[3] + 15 and plus[4] == zero[4] and hex(plus.color) == GREEN, "right after the number, in green (asked for in play: x before the number)")
check(store_containers()[6].picture[3] == before_x, "the containers after it where they were")
local flask2 = make_container("flask", { water = 100 })
step(2)
for slot, c in ipairs(PC.item_slots(PLAYER)) do if c and c.entity == flask2 then local b = store_buttons()[slot]; mouse_at_ui(b.x + 20, b.y + 20) end end
step(2)
check(cells():find("^potion x 2<%+1>#" .. GOLD .. ", potion_alchemist x 0#" .. GREY .. " faded, jar x 0") ~= nil, "a flask more carried, the mouse on its button: +1 in the flasks' number: " .. cells())
mouse_at_ui(20, 300); step(2)
check(cells() == before, "the mouse off the buttons: as before")
store_all(true)
check(PC.empties.flask == 3 and PC.empties.bottle == 1, "(stored: the flask and the others)")
PC.empties.flask = 2; PC.amounts.water = 2000
bottle = make_container("flask", { water = 500 }, BOTTLE)
thrown = make_container("flask", { water = 1000 }, THROWN)
cocktail = make_container("flask", { oil = 200 }, COCKTAIL)
PC.empties.bottle, PC.empties.alchemist, PC.empties.cocktail, PC.amounts.oil = 0, 0, 0, 1000
step(2)

printed = {}
store_all(true)
check(not EntityGetIsAlive(bottle) and not EntityGetIsAlive(thrown) and not EntityGetIsAlive(cocktail), "every item stored: a beer bottle, an alchemist's flask and a cocktail are taken as the flask is")
check(PC.amounts.water == 3500 and PC.amounts.oil == 1200, "what they held is added to the amounts")
check(PC.empties.bottle == 1 and PC.empties.alchemist == 1 and PC.empties.cocktail == 1 and PC.empties.flask == 2 and PC.empties.jar == 0, "and each is one more empty one of its own")
check(globals["potion_cellar_empties"] == "2,1,0,1,1,1", "saved with the run, in the containers' order: " .. tostring(globals["potion_cellar_empties"]))
step(2)
local HALF = "cccccc"
check(cells() == "potion x 2#" .. GOLD .. ", potion_alchemist x 1#" .. HALF .. " faded, jar x 0#" .. GREY .. " faded, bottle x 1#" .. HALF .. " faded, potion x 1#" .. HALF .. " faded",
  "the count has them now: the ones a click would choose half dimmed, the jar still dimmed more (the cocktail's picture is the flask's, as in the game): " .. cells())
for n, c in ipairs((store_containers())) do if c.kind == "bottle" then check(c.picture[5] == 0.65 and tip_of(n) == "Kaljapullo / Holds 100% of a Potion / Materials inside do not react / Click to use", "(half: 0.65; its tooltip: its name, and that a click chooses it)") end end
local bottle_cell
for _, c in ipairs((store_containers())) do if c.kind == "bottle" then bottle_cell = c end end
mouse_at_ui(bottle_cell.picture[3] + 16, bottle_cell.picture[4] + 16); step(2)
for _, c in ipairs((store_containers())) do
  if c.kind == "bottle" then check(c.picture[5] == 1 and hex(c.count_widget.color) == "ffffb3" and hex(c.outline.color) == "ffffb3", "the mouse on it: lit, its number and outline in the game's yellow") end
  if c.kind == "potion" and c.count_widget.color[2] > 0.8 then check(hex(c.outline.color) == GOLD, "the chosen one's outline in gold too") end
end
mouse_at_ui(20, 300); step(2)
local one = make_container("flask", {}, COCKTAIL)
hold(one); step(2)
printed = {}
local its = store_button("Store Cocktail")
check(its and its.picture and its.picture[2]:find("flask_outline", 1, true) and its.picture.sx == 2, "an empty cocktail's button: Store and the game's name for it, with its picture twice the list's size")
press_store("Store Cocktail", true)
check(PC.empties.cocktail == 2 and printed[#printed] == "Potion Cellar: Cocktail stored in the Cellar", "a press on it: one more, with a message of its own: " .. tostring(printed[#printed]))
-- a plain flask without the flask's tag and without the cocktail's name is neither
local odd = make_container("flask", { water = 10 }, { no_tag = true })
step(2); store_all(true)
check(EntityGetIsAlive(odd) and not carried(odd) and PC.empties.flask == 2 and PC.empties.cocktail == 2, "a thing with the flask's picture that is neither the flask nor the cocktail is kept whole")

-- Mix Potions: the alchemist's flask holds half ----------------------------------------------------
-- (the game makes one holding 1000, its 200%; a new one takes its 500 and no more: chosen in play)
PC.set_page("mix"); step(3)
local places
line, places = empties_drawn()
check(line == "potion x 2#" .. GOLD .. ", potion_alchemist x 1#" .. HALF .. ", jar x 0#" .. GREY .. ", bottle x 1#" .. HALF .. ", potion x 2#" .. HALF, "Mix Potions: the flask and the four, the flask chosen: " .. line)
press_at(places[3][1], places[3][2])
check(PC.container() == "flask" and empties_drawn() == line, "a press on the jar, of which there is none: nothing is chosen")
PC.set_picked(PC.substance_of("water"), 300)
PC.set_picked(PC.substance_of("oil"), 700)
step(2)
check(mix_percent() == "100%", "(water 300 and oil 700 picked: a full flask)")
press_at(places[2][1], places[2][2])
line = empties_drawn()
check(line == "potion x 2#" .. HALF .. ", potion_alchemist x 1#" .. GOLD .. ", jar x 0#" .. GREY .. ", bottle x 1#" .. HALF .. ", potion x 2#" .. HALF, "a press on the alchemist's flask: it is chosen, in gold: " .. line)
check(select(2, large()) == "alchemist_outline" and select(3, large()) == "alchemist", "the large picture is the alchemist's flask")
check(PC.picked.water == 300 and PC.picked.oil == 200, "what is picked is cut to the 500 it holds, the last added first: water " .. tostring(PC.picked.water) .. ", oil " .. tostring(PC.picked.oil))
check(globals["potion_cellar_picked"] == "water=300;oil=200", "and saved so: " .. tostring(globals["potion_cellar_picked"]))
check(line_number("Water") == "350<-30>%" and line_number("Oil") == "120<-20>%", "the list's numbers are still of a flask, whatever the new one is made in (asked for in play): water 350%, 30 of it picked; oil 120%, 20: " .. line_number("Water") .. ", " .. line_number("Oil"))
check(mix_percent() == "100%", "and half a flask's worth fills this one: the Mix button says 100% (asked for in play)")
local new_tip = new_flask_tip()
check(new_tip == "Alchemist Potion (100% Full) / Contains: / Water 60% / Oil 40%", "the new flask's tooltip: of what it holds, as the Mix button (asked for in play): " .. tostring(new_tip))
check(PC.pick_max(PC.substance_of("oil")) == 200, "no more can be picked than it holds")
-- (nothing picked: the Mix button says an empty one of it comes out, on as many lines as it
-- takes: the stand-in's letters are 5 wide)
PC.reset_picked(); step(2)
local function button_lines()
  -- (the arrow's body: its top edge and its bottom edge)
  local t, top, bottom = {}, nil, nil
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_ARROW + 1 then top = w end end
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_ARROW + 2 then bottom = w end end
  for _, w in ipairs(gui_log) do if w[1] == "text" and top and w[3] > top[3] and w[3] < top[3] + 100 and w[4] > top[4] and w[4] < bottom[4] then t[#t + 1] = w[2] end end
  return table.concat(t, " / ")
end
check(button_lines() == "Retrieve Empty / Alchemist / Potion", "nothing picked: the button reads Retrieve Empty Alchemist Potion (asked for in play): " .. button_lines())
PC.set_picked(PC.substance_of("water"), 300); PC.set_picked(PC.substance_of("oil"), 200); step(2)
check(button_lines() == "Mix New Potion / 100%", "picked again: Mix New Potion and how full: " .. button_lines())
printed = {}
press_at(arrow_at())
local made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/alchemist_empty.xml" and item(made).ui_sprite == "data/ui_gfx/items/potion_alchemist.png", "a press on the Mix button: the mod's empty alchemist's flask is made")
check(contents(made) == "oil=200;water=300" and PC.empties.alchemist == 0 and printed[#printed] == "Potion Cellar: New Alchemist Potion created", "holding the 500 picked, with its message: " .. contents(made))
step(2)
check(PC.container() == "bottle" and select(2, large()) == "bottle_outline" and mix_percent() == "50%" and PC.picked.oil == 200,
  "none left: the next container the cellar has, from it and round (asked for in play), the beer bottle (the jar has none), chosen, what is picked kept (it holds a flask's 1000): " .. tostring(mix_percent()))
PC.choose_container("flask"); step(2)
check(PC.pick_max(PC.substance_of("oil")) == 700 and mix_percent() == "50%", "(the flask chosen again: a flask's worth can be picked again)")
EntityKill(made); step(2)

-- The cocktail: made from the game's own file, which comes holding something --------------------------
line, places = empties_drawn()
check(line == "potion x 2#" .. GOLD .. ", potion_alchemist x 0#" .. GREY .. ", jar x 0#" .. GREY .. ", bottle x 1#" .. HALF .. ", potion x 2#" .. HALF, "(the alchemist's flask has a 0 on the line now: " .. line .. ")")
press_at(places[5][1], places[5][2])
check(select(2, large()) == "flask_outline" and select(3, large()) == "flask" and PC.container() == "cocktail", "the cocktail chosen: the large picture is the flask's, as the game shows a cocktail")
check(PC.picked.water == 300 and PC.picked.oil == 101, "what is picked is cut to its 401")
outline = large()
printed = {}
press_at(arrow_at())
made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "data/entities/projectiles/cocktail.xml" and item(made).item_name == "$item_cocktail" and not EntityHasTag(made, "potion"), "a press: the game's cocktail is made")
check(contents(made) == "oil=101;water=300", "what it came holding is taken out, and it holds what was picked: " .. contents(made))
check(PC.empties.cocktail == 1 and printed[#printed] == "Potion Cellar: New Cocktail created" and GlobalsGetValue("potion_cellar_debug_log", ""):find("came holding 401: emptied", 1, true), "one fewer, with its message; the log says what was taken out")
EntityKill(made); step(2)

-- The beer bottle: a flask's worth, in its own picture -------------------------------------------------
line, places = empties_drawn()
press_at(places[4][1], places[4][2])
check(select(2, large()) == "bottle_outline" and select(3, large()) == "bottle" and PC.container() == "bottle", "the beer bottle chosen: the large picture is the bottle, in its rows")
PC.set_picked(PC.substance_of("oil"), 700); step(2)
check(PC.picked.oil == 700 and mix_percent() == "100%", "it holds what a flask holds")
outline = large()
press_at(arrow_at())
made = ents[INV_QUICK].children[#ents[INV_QUICK].children]
check(entities_loaded[#entities_loaded] == "mods/potion_cellar/files/entities/bottle_empty.xml" and item(made).ui_sprite == "data/items_gfx/beer_bottle.png" and contents(made) == "oil=700;water=300", "a press: the mod's empty beer bottle, holding what was picked: " .. contents(made))
check(globals["potion_cellar_empties"] == "2,1,0,0,0,1", "saved: the cocktail left is the last of the run's numbers: " .. tostring(globals["potion_cellar_empties"]))

-- Elsewhere a full one is still a flask ----------------------------------------------------------------
PC.empties.alchemist = 1; PC.choose_container("alchemist"); step(2)
PC.set_page("view"); PC.set_box("show_unowned", false); step(3)
check(PC.amounts.water == 2600 and PC.amounts.oil == 199 and drawn("text", "260%") and drawn("text", "20%") and not drawn("text", "520%"),
  "the Browse Collection page with the alchemist's flask chosen on Mix Potions: the substances' numbers are of a flask (water 2600: 260%, oil 199: 20%)")
check(PC.MEASURE == 1000 and PC.percent_of(1500) == 150, "(every number is of a flask: what a pouch holds is 150%)")

-- The row (asked for in play) ----------------------------------------------------------------------
-- Under the list, left to right: the containers' grid, three wide and two down, read across,
-- of all six containers (a cell is a picture's 32, 4,
-- and the widest its number could be, here "x 0+4", the stand-in's letters 5 wide: 25; 4 between
-- two each way); the new flask with Reset Mixture under it; the Mix button, an arrow pointing
-- right; the item slots. Each in the middle of the part's height, the arrow's middle at the
-- screen's middle. So on a panel as wide as the game's; on a narrower one the pieces go on as
-- many lines as they take.
PC.set_page("mix"); step(2)
local function in_grid(found)
  local ok = true
  for i, c in ipairs(found) do
    local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
    ok = ok and c.picture[3] == found[1].picture[3] + col * 65 and c.picture[4] == found[1].picture[4] + row * 36
  end
  return ok
end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
-- the arrow: its body's left and top, width (the stand-in's white picture is 20 wide), height,
-- and its point's columns, the last one's left and top
local function arrow()
  local ID = PC.widgets.ID.MIX_ARROW
  local top, bottom, n = image(ID + 1), image(ID + 2), 0
  while image(ID + 6 + 3 * n + 1) do n = n + 1 end
  local tip = image(ID + 6 + 3 * (n - 1) + 1)
  return { x = top[3], y = top[4], w = math.floor(top.sx * 20 + 0.5), h = bottom[4] + 1 - top[4], point = n, tip_x = tip[3], tip_y = tip[4] }
end
-- (Reset Mixture as wide as the game's font has it, 53, measured in the game: the stand-in's 65
-- would leave the Mix button no room at the screen's middle)
local measure = GuiGetTextDimensions
function GuiGetTextDimensions(g, s) if s == "Reset Mixture" then return 53, 9 end return measure(g, s) end
PC.panel_parts.usual.x, PC.panel_parts.usual.w = 0, 640; step(3)
local found, pic, a, slots = store_containers(), image(PC.widgets.ID.MIX_OUTLINE), arrow(), store_buttons()
local size = 16 * pic.sx
-- (the grid's heading: its letters, 6, and the padding)
local HEADING = 6 + 4
local part_top = found[1].picture[4] - HEADING
local GRID_H = HEADING + 2 * 32 + 4
local PART_H = GRID_H
-- (Reset Mixture's box: its letters and the padding each side)
local RESET_W = 53 + 2 * 4
check(#found == 6 and in_grid(found), "Mix Potions: six cells, three wide in two rows (asked for in play), read across, the pouch in the second, the grid with its heading as tall as the part")
local flasks, items = drawn("text", "FLASKS"), drawn("text", "ITEMS")
check(flasks and flasks[3] == found[1].picture[3] + 1 and flasks[4] == found[1].picture[4] - HEADING - PC.widgets.TEXT_TOP and hex(flasks.color) == hex(PC.widgets.LABEL),
  "FLASKS over them, at their top left (asked for in play), in the grey of the game's headings, the padding between its foot and the first row")
check(items[4] == flasks[4], "on one line with ITEMS")
local block_x = found[1].picture[3] + 3 * 65 - 4 + 4
check(size == 48 and pic[3] == block_x + math.floor((RESET_W - size) / 2), "the new flask right of the grid, the padding between, as large as fits in the part's height with Reset Mixture under it, three times the list's: " .. size)
local reset_top, reset_right = image(PC.widgets.ID.MIX_RESET + 1), image(PC.widgets.ID.MIX_RESET + 4)
check(reset_top[4] == pic[4] + size + 4 and reset_top[3] == block_x and reset_right[3] == block_x + RESET_W - 1, "Reset Mixture under it, the padding between, as wide as its letters need, the flask in its middle")
check(pic[4] == part_top + math.floor((PART_H - (size + 4 + 14)) / 2), "the two in the middle of the part's height")
check(a.x == block_x + RESET_W + 8 and a.y == part_top + math.floor((PART_H - a.h) / 2), "then the arrow, twice the padding right, in the middle of the part's height")
check(a.point == math.floor((a.h - 1) / 4) and a.tip_x == a.x + a.w - 1 + a.point and a.tip_y == a.y + 2 * a.point, "pointing right, to the slots (asked for in play)")
-- (its back: a notch of the point's shape, as many columns, each one's arms two rows longer than
-- the one left of it, their inner edges the two rows after 2k at the top, before at the bottom;
-- the body's first column the notch's tip)
local notch_ok = true
for k = 0, a.point - 1 do
  local top_edge, bottom_edge = image(PC.widgets.ID.MIX_ARROW + 200 + 4 * k + 2), image(PC.widgets.ID.MIX_ARROW + 200 + 4 * k + 3)
  notch_ok = notch_ok and top_edge and top_edge[3] == a.x + k and top_edge[4] == a.y + 2 * k and bottom_edge[4] == a.y + a.h - 2 * (k + 1)
end
local notch_tip = image(PC.widgets.ID.MIX_ARROW + 3)
check(notch_ok and notch_tip[3] == a.x + a.point and notch_tip[4] == a.y + 2 * a.point and not image(PC.widgets.ID.MIX_ARROW + 200 + 4 * a.point + 2),
  "its back arrow-shaped too, the same arrow (asked for in play): a notch " .. a.point .. " columns deep")
-- (as tall as the label that takes the most lines needs: three, "Retrieve Empty", "Alchemist", "Potion")
check(a.h == 3 * 6 + 2 * 4 + 2 * 4 and a.h < PART_H, "smaller than the part (asked for in play): as tall as its longest label needs")
check(a.x + (a.w + a.point) / 2 == 320 or a.x + (a.w + a.point) / 2 == 319.5, "its middle at the screen's middle (asked for in play): " .. a.x + (a.w + a.point) / 2)
-- (a slot's column: as wide as its title, here 50, its box in its middle)
check(slots[1].x == a.x + a.w + a.point + 8 and slots[2].x == slots[1].x + 54 and slots[4].x == slots[1].x + 3 * 54,
  "then the slots, twice the padding right, close together (asked for in play): each as wide as its title, the padding between")
-- (with the heading over them: its letters, 6, and the padding)
check(slots[1].y == found[1].picture[4] and slots[4].y == slots[1].y, "their top level with the grid's, the two headings on one line: the slots' boxes as high as the first row")
local list_bottom = image(PC.widgets.ID.BOTTOM_DIVIDER)
check(list_bottom and list_bottom[4] + 1 + 4 == part_top and drawn("text", "Filter By Name...")[4] < list_bottom[4], "under the list (asked for in play): the divider, the padding, the part")
-- (ten or more of a container: its column alone is wider, by the number's second figure, 5
-- here; the rest of the row moves only where the arrow has no room left at the screen's middle)
local flasks_had = PC.empties.flask
PC.empties.flask = 12; step(2)
local wide, a12 = store_containers(), arrow()
check(wide[2].picture[3] == wide[1].picture[3] + 70 and wide[3].picture[3] == wide[2].picture[3] + 65 and wide[4].picture[3] == wide[1].picture[3] and wide[5].picture[3] == wide[2].picture[3],
  "twelve empty flasks: the first column wider by the number's second figure, the others as they were")
check(a12.x == math.max(a.x, wide[1].picture[3] + 70 + 2 * 65 - 4 + 4 + RESET_W + 8), "and the arrow still at the screen's middle, or as near as the grid and the new flask leave room: moved by " .. a12.x - a.x)
PC.empties.flask = flasks_had; step(2)
PC.set_page("retrieve"); step(2)
local panel_at
for _, w in ipairs(gui_log) do if w[1] == "panel" then panel_at = w end end
local b = store_buttons()
local left, right = b[1].x - panel_at[2], panel_at[2] + panel_at[4] - (b[4].x + 50)
check(b[1].y == slots[1].y and math.abs(left - right) <= 1 and #store_containers() == 0,
  "Manage Items: the slots alone, as high as on the Mix page, in the middle across (asked for in play): " .. left .. " left, " .. right .. " right")
PC.set_page("mix"); PC.panel_parts.usual.x, PC.panel_parts.usual.w = 103, 420; step(3)
found, a, slots = store_containers(), arrow(), store_buttons()
check(in_grid(found) and a.y + a.h <= found[1].picture[4] - HEADING + PART_H and slots[1].y >= found[1].picture[4] - HEADING + GRID_H,
  "a panel too narrow for all of it (420 here): the grid, the flask and the arrow on one line, the slots on the next")
PC.panel_parts.usual.w = 270; step(3)
found, a, slots = store_containers(), arrow(), store_buttons()
check(in_grid(found) and a.y > found[1].picture[4] - HEADING + GRID_H and slots[1].y > a.y + a.h, "narrower still (270): the arrow on a line of its own, then the slots")
PC.panel_parts.usual.x = 103; step(3)
io.write("\nall checks passed\n")
