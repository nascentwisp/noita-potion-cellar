-- The numbers shown for what is picked for one flask add up to the number on its Make
-- button, which is how full the game will say the new flask is. Seen in play: all of an
-- alcohol (609 of a flask's 1000) and the rest of the flask in blood (391) read 61 and 40,
-- each rounded up on its own, beside "Potion 100%".
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
print = function() end
PC.text.substance.word, PC.text.substance.label = {}, {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end
local function numbers()
  local parts = {}
  for _, w in ipairs(gui_log) do
    if (w[1] == "text" and w[2]:find("^%d+/%d+%%$")) or (w[1] == "button" and w[2]:find("^Po[tu][ic][oh]n? %d+%%$")) then parts[#parts + 1] = w[2] end
  end
  table.sort(parts)
  return table.concat(parts, " ")
end
local function substance(id)
  for _, s in ipairs(PC.substances_shown()) do if s.ids[1] == id then return s end end
  error("no line for " .. id)
end
local function pick(id, amount) PC.set_picked(substance(id), amount); step(2) end

settings["potion_cellar.panel_width"] = "300"
settings["potion_cellar.merge_variants"] = false
globals["potion_cellar_amounts"] = "alcohol=609;bone=301;oil=658;sand=658;water=301;water_temp=600"
globals["potion_cellar_empties"] = "2,1"
inventory_open = true
step(2)

-- As in play: all of the one, and the flask filled up with the other.
pick("alcohol", 609); pick("oil", 1000)
check(PC.picked.flask.alcohol == 609 and PC.picked.flask.oil == 391, "(all 609 of the one picked, and 391 of the other: one flask's 1000)")
check(numbers() == "39/66% 61/61% Potion 100% Pouch 0%", "they read 61 and 39, which is the button's 100: " .. numbers())

-- One alone reads as the game will say of the flask: rounded up.
PC.reset_picked("flask"); pick("oil", 391)
check(numbers() == "40/66% Potion 40% Pouch 0%", "391 alone is 40, as the button says: " .. numbers())

-- A whole number of hundredths is never shown as more: the odd hundredth goes to a part
-- that has a part of one.
PC.reset_picked("flask"); pick("water_temp", 600); pick("oil", 391)
check(numbers() == "40/66% 60/60% Potion 100% Pouch 0%", "600 and 391: 60 and 40, the button's 100: " .. numbers())

-- All of two picked, 658 and 301 (959: the game's 96): the one with the larger part of a
-- hundredth reads all of its number.
PC.reset_picked("flask"); pick("oil", 658); pick("water", 301)
check(numbers() == "30/31% 66/66% Potion 96% Pouch 0%", "658 and 301: 66 and 30, the button's 96: " .. numbers())

-- A pouch's numbers are of its 1500, and add up the same way.
PC.reset_picked("flask"); pick("sand", 658); pick("bone", 301)
check(numbers() == "20/21% 44/44% Potion 0% Pouch 64%", "a pouch of 658 and 301 (959 of 1500: 64): 44 and 20: " .. numbers())
io.write("\nall checks passed\n")
