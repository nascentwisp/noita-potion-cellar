-- While the mouse is on a Store button, a substance the cellar has none of that storing would
-- give some of is in the list too (asked for in play: it wasn't, so its "+" wasn't seen),
-- faded as one there is none of, with 0% and in green what storing would add: "0+50%". A
-- substance the page doesn't list (a powder on Mix Potions) isn't. With the mouse off the
-- button it is gone again.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function hex(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "none" end
local function line(name) for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.z and w.z > -1100 then return w end end end

PC.panel_parts.usual.w = 600
screen_ui = { 640, 800 }
PC.panel_parts.usual.h = 700
settings["potion_cellar.page"] = "mix_flask"
globals["potion_cellar_amounts"] = "oil=500"
globals["potion_cellar_empties"] = "1,0"
make_container("flask", { water = 500, oil = 250 })
make_container("pouch", { sand = 750 })
tap(KEY_CELLAR)
step(2)
check(line("Oil") and not line("Water") and not line("Sand"), "Mix Potions lists what there is some of: oil")
local function on(title)
  local b = store_button(title)
  mouse_at_ui(b.x + 20, (b.y + 20) * 360 / screen_ui[2]); step(2)
end
on("Store Water+Oil Potion (75% Full)")
local water = line("Water")
check(water and hex(water.color) == "999999", "the mouse on the potion's Store button: water is listed, faded as one there is none of")
check(line_number("Water") == "0<+50>%" and line_number("Oil") == "50<+25>%", "with 0% and in green what storing would add: " .. tostring(line_number("Water")) .. ", " .. tostring(line_number("Oil")))
local plus
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == "+50" then plus = w end end
check(plus and hex(plus.color) == "73ff73", "(its green)")
check(not line("Sand"), "not the sand, of the pouch: Mix Potions doesn't list powders")
mouse_at_ui(20, 300); step(2)
check(not line("Water") and line("Oil"), "the mouse off the button: water is gone again")

-- Mix Powders: the pouch's sand
PC.set_page("mix_pouch"); step(2)
check(not line("Sand") and not line("Oil"), "(Mix Powders: no powder there is some of)")
on("Store Sand Pouch (50% Full)")
check(line("Sand") and line_number("Sand") == "0<+50>%" and not line("Water"), "the mouse on the pouch's button: sand, 0+50%, and not the potion's water: " .. tostring(line_number("Sand")))
mouse_at_ui(20, 300); step(2)
check(not line("Sand"), "and gone again")
io.write("\nall checks passed\n")
