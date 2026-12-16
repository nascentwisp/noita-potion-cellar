-- Potion Cellar: the game's substances: every liquid and every powder a flask or a pouch could
-- hold, with the name the game shows for it. Nothing is stored yet: this is the list the
-- panel shows.

-- The game's own lists (without the static materials and the ones only used for particle
-- effects), each material by its id. A material's name is its ui_name translated ("$mat_water"
-- -> "Water"); several materials can share one (Water is three), so a name more than one
-- material has is followed by the material's id in brackets. The game's names begin some with
-- a capital and most without ("Water", "oil"), and a few have one on a later word too
-- ("Hearty Porridge"): here every word begins with a capital, also after a hyphen, the other
-- letters as the game has them (chosen in play: the list read as inconsistent).
local function capitals(name)
	local s = string.gsub(" " .. name, "([ %-])(%l)", function(before, letter) return before .. string.upper(letter) end)
	return string.sub(s, 2)
end
local list = nil
local function read()
	local found, by_name = {}, {}
	local function add(kind, ids)
		for _, id in ipairs(ids or {}) do
			local name = GameTextGetTranslatedOrNot(CellFactory_GetUIName(CellFactory_GetType(id)))
			if name == nil or name == "" then name = id end
			name = capitals(name)
			found[#found + 1] = { id = id, kind = kind, name = name }
			by_name[name] = (by_name[name] or 0) + 1
		end
	end
	add("liquid", CellFactory_GetAllLiquids(false, false))
	add("powder", CellFactory_GetAllSands(false, false))
	for _, s in ipairs(found) do
		if by_name[s.name] > 1 then s.name = s.name .. " (" .. s.id .. ")" end
		s.lower = string.lower(s.name)
	end
	-- (by name, whatever its case; the id settles two that are the same)
	table.sort(found, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.id < b.id
	end)
	return found
end

-- Every substance, in the order the panel lists them: { id, kind ("liquid" or "powder"), name }.
-- Read from the game once, the first time it is asked for.
function PC.substances()
	if not list then
		list = read()
		PC.log("the game has " .. #list .. " substances (liquids and powders)")
	end
	return list
end

-- Whether the filter box's text leaves a substance in the list: its name holds the text, in
-- any case.
function PC.listed(s)
	if PC.filter_text == "" then return true end
	return string.find(s.lower, string.lower(PC.filter_text), 1, true) ~= nil
end
