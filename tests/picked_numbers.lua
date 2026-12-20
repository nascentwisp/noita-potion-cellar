-- The numbers shown for the parts of one mixture add up to the number shown for all of it
-- (asked for in play, in place of each rounded up on its own as the game's are: all of an
-- alcohol, 609 of a flask's 1000, and the rest of the flask in oil, 391, read 61 and 40
-- beside the button's 100%). PC.shares: each part rounded down, then one more given to the
-- parts that lost most, until they add up to the whole rounded up. A part there is some of
-- is never 0% (asked for in play: it would look like none of it, or a bug): it is 1 at
-- least, and what that adds is taken from the largest parts. On the Mix page the lines'
-- red numbers add up to the mixture's share of a flask (the button's number for a container
-- that holds what a flask does), and the new container's tooltip to the button's number, of
-- what the chosen one holds. A carried or kept flask's tooltip is listed by the same rule
-- (tests/store_tips.lua).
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
    if w[1] == "text" and w[2] == "Mix New Potion" then button = gui_log[i + 1][2] end
  end
  table.sort(parts)
  return table.concat(parts, " ") .. " Mix " .. tostring(button)
end
-- (the new flask's: not the containers' own, nor the Store buttons')
local OTHERS = { ["Potion"] = true, ["Powder pouch"] = true, ["Jar"] = true, ["Kaljapullo"] = true, ["Alchemist Potion"] = true, ["Cocktail"] = true }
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
-- The rule --------------------------------------------------------------------------------------
local function shares(amounts, base) return table.concat(PC.shares(amounts, base), ",") end
check(shares({ 609, 391 }, 1000) == "61,39", "609 and 391 of 1000: 61 and 39, 100 together: " .. shares({ 609, 391 }, 1000))
check(shares({ 600, 400 }, 1000) == "60,40" and shares({ 250 }, 1000) == "25", "whole hundredths as they are")
check(shares({ 658, 301 }, 1000) == "66,30", "658 and 301 (959: 96): the one that lost most gets the one more: " .. shares({ 658, 301 }, 1000))
check(shares({ 333, 333, 334 }, 1000) == "33,33,34", "three thirds: 100: " .. shares({ 333, 333, 334 }, 1000))
check(shares({ 335, 335, 330 }, 1000) == "34,33,33", "two that lost the same: the first of them: " .. shares({ 335, 335, 330 }, 1000))
check(shares({ 400, 1 }, 401) == "99,1", "400 and 1 of a cocktail's 401 (seen in play as 0% of the 1): the 1 is 1%, taken from the 400's: " .. shares({ 400, 1 }, 401))
check(shares({ 996, 2, 2 }, 1000) == "98,1,1", "two tiny parts: 1% each, both taken from the largest: " .. shares({ 996, 2, 2 }, 1000))
check(shares({ 3, 3, 3 }, 1000) == "1,1,1", "parts too small to add up to the whole's 1%: still 1% each, never 0: " .. shares({ 3, 3, 3 }, 1000))
check(shares({ 500, 0, 500 }, 1000) == "50,0,50", "none of a part: 0")
-- (asked for in play: 100% looks like all of the flask)
check(shares({ 999, 1 }, 1000) == "99,1" and shares({ 1000 }, 1000) == "100" and shares({ 1499, 1 }, 1500) == "99,1",
  "a part reads 100 only when it is all of a full one: with the least of another beside it, 99: " .. shares({ 999, 1 }, 1000))
check(shares({}, 1000) == "", "nothing: nothing")

-- On the Mix page ---------------------------------------------------------------------------------
settings["potion_cellar.page"] = "mix"
globals["potion_cellar_amounts"] = "alcohol=609;bone=301;oil=658;sand=658;water=301;water_temp=600"
globals["potion_cellar_empties"] = "2,1"
tap(KEY_CELLAR)
step(2)

-- As in play: all of the one, and the flask filled up with the other.
pick("alcohol", 609); pick("oil", 1000)
check(PC.picked.alcohol == 609 and PC.picked.oil == 391, "(all 609 of the one picked, and 391 of the other: one flask's 1000)")
check(numbers() == "61-61% 66-39% Mix 100%", "they read 61 and 39, the button's 100 together: " .. numbers())
check(new_flask_tip() == "Potion 100% Full / Contains: / Whiskey 61% / Oil 39%", "and so does the new flask's tooltip: " .. tostring(new_flask_tip()))

-- A whole number of hundredths is shown as it is.
PC.reset_picked(); pick("water_temp", 600); pick("oil", 391)
check(numbers() == "60-60% 66-40% Mix 100%", "600 and 391 (991: 100): 60 and 40, the one more to the one that lost most: " .. numbers())

-- All of a substance picked can read one less than its line's own number.
PC.reset_picked(); pick("oil", 658); pick("water", 301)
check(numbers() == "31-30% 66-66% Mix 96%", "all of 658 and of 301: 66 and 30, the button's 96 together: " .. numbers())

-- A pouch chosen: the lines' numbers are still of a flask, the button's of the pouch's 1500;
-- any material goes in it.
PC.reset_picked(); PC.choose_container("pouch"); step(2)
pick("sand", 658); pick("bone", 301)
check(numbers() == "31-30% 66-66% Mix 64%", "a pouch of 658 and 301 (959 of 1500: 64): the lines read 66 and 30, of a flask, together the 96 the mixture is of one: " .. numbers())
pick("oil", 658)
check(PC.picked.oil == 541 and numbers() == "31-30% 66-54% 66-66% Mix 100%", "and a liquid with them, as much as the pouch still holds (541): 150 together, a full pouch's share of a flask: " .. numbers())
check(new_flask_tip() == "Powder pouch 100% Full / Contains: / Sand 44% / Bone Dust 20% / Oil 36%", "the new pouch's tooltip, of what it holds: 100 together: " .. tostring(new_flask_tip()))
io.write("\nall checks passed\n")
