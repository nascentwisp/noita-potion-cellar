-- Potion Cellar: which materials the game itself fills a flask with. A flask in the world
-- takes up liquids only, but the game's own flasks come filled by its scripts, and those
-- name a few powders too (unstable gunpowder is one of the usual ones; gold, snow and salt
-- are among the rare). The list has a second line for such a powder, with a flask (asked for
-- in play). What is here: PC.flask_fill(id).
--
-- The game gives a mod the text of its files (ModTextFileGetContent), so the scripts are read
-- in the game: a material is one a flask is filled with when one of them has its name in
-- double quotes, outside a comment. That is how they all name what they pick from
-- (material="gold", return "gold", potion_material = "purifying_powder"); the other words
-- they have in quotes are no material's name.
--   * potion.lua: the flasks found in the world and in shops.
--   * potion_starting.lua: the one the player starts with.
--   * potion_aggressive.lua: the ones an alchemist throws.
--   * potion_secret.lua: one of the things a chest can hold.
-- Left out, as it would make every powder one: potion_random_material.lua, another of the
-- things a chest can hold, which takes any one of the game's liquids or any one of its
-- powders. And the flasks with one fixed material (beer, milk and such) are all liquids.
-- A pouch's script (powder_stash.lua) names powders only, so there is no pouch of a liquid.

-- Switched off for now (in play: the second lines' names are long). While it is off the
-- list has each powder once, with its pouch, and the scripts aren't read. The code and its
-- test (tests/flask_fills.lua, which switches it on) are kept.
PC.POTION_LINES = false

local SCRIPTS = {
	"data/scripts/items/potion.lua",
	"data/scripts/items/potion_starting.lua",
	"data/scripts/items/potion_aggressive.lua",
	"data/scripts/items/potion_secret.lua",
}

local named = nil   -- every word the scripts have in double quotes

local function read()
	named = {}
	local files, words = 0, 0
	for _, path in ipairs(SCRIPTS) do
		local text = ModTextFileGetContent and ModTextFileGetContent(path)
		if text and text ~= "" then
			files = files + 1
			text = string.gsub(text, "%-%-%[%[.-%]%]", "")
			text = string.gsub(text, "%-%-[^\n]*", "")
			for word in string.gmatch(text, '"([%w_]+)"') do
				if not named[word] then words = words + 1 end
				named[word] = true
			end
		end
	end
	PC.log("the game's flask scripts: " .. files .. " of " .. #SCRIPTS .. " read, " .. words .. " words in quotes")
end

-- Whether the game's scripts fill a flask with this material.
function PC.flask_fill(id)
	if not named then read() end
	return named[id] == true
end
