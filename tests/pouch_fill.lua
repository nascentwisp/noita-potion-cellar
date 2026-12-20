-- A line's picture is filled as full as its container would be (asked for in play: "the
-- pouches should only look visibly full when we have 150% of the powder"): a powder's pouch by
-- what a Powder pouch holds, 1500, a flask by what a Potion holds, 1000, on Browse Collection
-- and on Mix Potions alike. The number beside it is still of a Potion.
dofile("tests/support/stubs.lua")
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="water" density="1" wang_color="902F554C" > <Graphics color="A0376259" /> </CellData>
  <CellData name="sand" density="3" liquid_sand="1" wang_color="ffebcd00" > <Graphics texture_file="data/materials_gfx/sand.png" color="ffb89e57" /> </CellData>
</Materials>
]]
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function fills()
  local t = {}
  for _, w in ipairs(gui_log) do
    local icon, row = tostring(w[2]):match("fill/(%a+)_(%d+)_fill%.png$")
    if w[1] == "image" and icon then t[#t + 1] = icon .. " " .. row end
  end
  table.sort(t)
  return table.concat(t, ", ")
end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end

PC.panel_parts.usual.w = 300
screen_ui = { 640, 1400 }
PC.panel_parts.usual.h = 1355
settings["potion_cellar.page"] = "view"
globals["potion_cellar_amounts"] = "sand=1000;water=1000"
tap(KEY_CELLAR)
step(2)
-- (the list's lines alone: the flasks' grid and the Store buttons draw no fill/ pictures)
check(drawn("text", "100%") and fills() == "flask 03, pouch 06", "Browse Collection: 1000 of each, both 100%, the Potion full, the pouch two thirds full: " .. fills())
globals["potion_cellar_amounts"] = "sand=1500;water=1000"; PC.load_cellar(); step(2)
check(drawn("text", "150%") and fills() == "flask 03, pouch 03", "1500 of the powder: 150%, the pouch full: " .. fills())
PC.set_page("mix"); step(2)
check(fills() == "flask 03, pouch 03", "Mix Potions the same: " .. fills())
globals["potion_cellar_amounts"] = "sand=750;water=500"; PC.load_cellar(); step(2)
check(fills() == "flask 08, pouch 08", "half of each container: both half full: " .. fills())
