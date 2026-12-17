-- Potion Cellar: the game's own items that a player carries and that are neither flasks,
-- pouches nor wands, as the list shows them: what each is called and its picture in the
-- inventory. They are for the list's faded lines: with "Show misc items" and "Show unowned"
-- ticked, the Store Items page has a line for each one there is none of (asked for in play).
-- What is here: PC.known_items(), and PC.item_key (what makes two items one line).
--
-- The game gives a mod the text of its files (ModTextFileGetContent), so each item's file
-- (files/item_files.lua has their paths) is read in the game: an item is made from the files
-- it names (<Base file=...>), each read first, and what the file itself gives is written
-- over what they gave. Its name is its ItemComponent's item_name, else its UIInfoComponent's
-- name, else its AbilityComponent's ui_name, as the game translates it, every word with a
-- capital as the list's other names are; its picture its ItemComponent's ui_sprite. That is
-- how a carried item is read too (files/items.lua), so one that is stored takes the place of
-- its faded line. Several files with one name and one picture are one line (the game's five
-- Notes on Grand Alchemy). A file that can't be read, or gives no name or no picture, has
-- no line.

local MAX_BASES = 4   -- how many files deep an item is followed into what it is made from

-- Two items are one line of the list when they have the same name and picture.
function PC.item_key(name, sprite) return name .. " | " .. (sprite or "") end

-- Every <tag ...> of a text: its attributes, a later one's written over an earlier one's.
local function attributes(text, tag, into)
	for open in string.gmatch(text, "<" .. tag .. "%f[^%w_]([^>]*)>") do
		for key, value in string.gmatch(open, '([%w_]+)%s*=%s*"([^"]*)"') do into[key] = value end
	end
end

-- What a file says of its item: { item (its ItemComponent's attributes), info (its
-- UIInfoComponent's), ability (its AbilityComponent's) }, or nil for a file that can't be read.
local function facts(path, depth)
	local text = ModTextFileGetContent and ModTextFileGetContent(path)
	if not text or text == "" then return nil end
	text = string.gsub(text, "<!%-%-.-%-%->", "")
	local f = { item = {}, info = {}, ability = {} }
	if depth < MAX_BASES then
		for base in string.gmatch(text, '<Base%s+file%s*=%s*"([^"]+)"') do
			local made_from = facts(base, depth + 1)
			for part, values in pairs(made_from or {}) do
				for key, value in pairs(values) do f[part][key] = value end
			end
		end
	end
	attributes(text, "ItemComponent", f.item)
	attributes(text, "UIInfoComponent", f.info)
	attributes(text, "AbilityComponent", f.ability)
	return f
end

local function filled(s) return s ~= nil and s ~= "" end

-- The game's items, each line once: { { key, name, lower, sprite, count = 0, entities = {} },
-- ... } (as PC.kept_items has a line of kept ones, with none). Read once.
local known = nil
function PC.known_items()
	if known then return known end
	known = {}
	local read, has = 0, {}
	for _, path in ipairs(PC.item_files or {}) do
		local f = facts(path, 0)
		if f then
			read = read + 1
			local name = (filled(f.item.item_name) and f.item.item_name) or (filled(f.info.name) and f.info.name) or f.ability.ui_name
			local sprite = f.item.ui_sprite
			if filled(name) and filled(sprite) then
				local shown = GameTextGetTranslatedOrNot(name)
				name = PC.capitals(filled(shown) and shown or name)
				local key = PC.item_key(name, sprite)
				if not has[key] then
					has[key] = true
					known[#known + 1] = { key = key, name = name, lower = string.lower(name), sprite = sprite, count = 0, entities = {} }
				end
			end
		end
	end
	PC.log("the game's items: " .. read .. " of " .. #(PC.item_files or {}) .. " files read, " .. #known .. " lines by name and picture")
	return known
end
