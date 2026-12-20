-- The number shown for what is picked of a substance is rounded up on its own, as the game
-- rounds what it says of a flask: so the numbers picked for one flask can add up to more
-- than the number on its Mix button. Chosen in play, over numbers made to add up: all of an
-- alcohol (609 of a flask's 1000) and the rest of the flask in blood (391) read 61 and 40
-- beside the button's 100%, and the game's own list of what a flask holds adds up to over 100
-- in the same way. The tooltip of the new flask has the same numbers. Every line's number is
-- of a flask, a powder's too, whatever container is chosen; the Mix button's is of what the
-- chosen one holds.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
-- the numbers of the lines with something picked (how full, then in red what is picked:
-- "66-40%"), in their order, then the Mix button's
local function numbers()
  local parts, button = {}, nil
  for i, w in ipairs(gui_log) do
    if w[1] == "text" and w[2]:find("^%-%d+$") and w.color[1] == 1 and w.color[2] < 0.5 then parts[#parts + 1] = gui_log[i - 1][2] .. w[2] .. gui_log[i + 1][2] end
    if w[1] == "text" and w[2] == "Mix New Container" then button = gui_log[i + 1][2] end
  end
  table.sort(parts)
  return table.concat(parts, " ") .. " Mix " .. tostring(button)
end
-- (the new flask's: not the containers' own, nor the Store buttons')
local OTHERS = { ["Potion Flask"] = true, ["Powder Pouch"] = true, ["Jar"] = true, ["Beer Bottle"] = true, ["Alchemist's Flask"] = true, ["Cocktail Flask"] = true }
for _, why in pairs(PC.text.store) do OTHERS[why] = true end
local function tip() for _, w in ipairs(gui_log) do if w[1] == "tooltip" and not OTHERS[w[2]] then return (w[3]:gsub("\n", ", ")) end end end
local function substance(id)
  for _, s in ipairs(PC.substances_shown()) do if s.ids[1] == id then return s end end
  error("no line for " .. id)
end
local function pick(id, amount) PC.set_picked(substance(id), amount); step(2) end

PC.panel_parts.usual.w = 300
-- (taller than the screen, so that every line is in view under the containers and the Store
-- buttons)
PC.panel_parts.usual.h = 1200
settings["potion_cellar.page"] = "mix"
globals["potion_cellar_amounts"] = "alcohol=609;bone=301;oil=658;sand=658;water=301;water_temp=600"
globals["potion_cellar_empties"] = "2,1"
tap(KEY_CELLAR)
step(2)

-- As in play: all of the one, and the flask filled up with the other.
pick("alcohol", 609); pick("oil", 1000)
check(PC.picked.alcohol == 609 and PC.picked.oil == 391, "(all 609 of the one picked, and 391 of the other: one flask's 1000)")
check(numbers() == "61-61% 66-40% Mix 100%", "they read 61 and 40, each rounded up, beside the button's 100: " .. numbers())
check(new_flask_tip() == "Potion Flask 100% Full / Contains: / Whiskey 61% / Oil 40%", "and so does the new flask's tooltip: " .. tostring(new_flask_tip()))

-- A whole number of hundredths is shown as it is.
PC.reset_picked(); pick("water_temp", 600); pick("oil", 391)
check(numbers() == "60-60% 66-40% Mix 100%", "600 and 391: 60 and 40: " .. numbers())

-- All of a substance picked reads as its line's own number.
PC.reset_picked(); pick("oil", 658); pick("water", 301)
check(numbers() == "31-31% 66-66% Mix 96%", "all of 658 and of 301: 66 and 31, beside the button's 96: " .. numbers())

-- A pouch chosen: the lines' numbers are still of a flask, the button's of the pouch's 1500;
-- any material goes in it.
PC.reset_picked(); PC.choose_container("pouch"); step(2)
pick("sand", 658); pick("bone", 301)
check(numbers() == "31-31% 66-66% Mix 64%", "a pouch of 658 and 301 (959 of 1500: 64): the lines read 66 and 31, of a flask: " .. numbers())
pick("oil", 658)
check(PC.picked.oil == 541 and numbers() == "31-31% 66-55% 66-66% Mix 100%", "and a liquid with them, as much as the pouch still holds (541: 55): " .. numbers())
check(new_flask_tip() == "Powder Pouch 100% Full / Contains: / Sand 44% / Bone Dust 21% / Oil 37%", "the new pouch's tooltip, of what it holds: " .. tostring(new_flask_tip()))
io.write("\nall checks passed\n")
