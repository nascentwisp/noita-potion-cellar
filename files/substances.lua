-- Potion Cellar: the game's substances: every liquid and every powder a flask or a pouch could
-- hold, with the name the game shows for it. Nothing is stored yet: this is the list the
-- panel shows.

-- The game's own lists (without the static materials and the ones only used for particle
-- effects), each material by its id. A material's name is its ui_name translated ("$mat_water"
-- -> "Water"). The game's names begin some with a capital and most without ("Water", "oil"),
-- and a few have one on a later word too ("Hearty Porridge"): here every word begins with a
-- capital, also after a hyphen, the other letters as the game has them (chosen in play: the
-- list read as inconsistent).
local function capitals(name)
	local s = string.gsub(" " .. name, "([ %-])(%l)", function(before, letter) return before .. string.upper(letter) end)
	return string.sub(s, 2)
end

-- Several materials can share a name (Water is three: water, water_temp, water_fading). Each
-- of those is told apart by its id, in brackets after the name (asked for in play, with the
-- rules):
--   * the id's words (it has "_" between them), without the ones the name has, wherever they
--     are: "Water (Temp)" for water_temp, "Molten Plastic (Grey)" for plastic_grey_molten;
--   * without the words every material of that name begins with: "Magical Liquid (Bright)"
--     for plasma_fading_bright, as all four are plasma_fading...;
--   * each word with a capital, or as the text's list of words has it ("TNT");
--   * a material left with no word has no brackets: "Water" for water;
--   * where that doesn't read well, the text says what the brackets hold, by the material's
--     id (PC.text.substance.variant: "Molten Steel (Moss Static)" for steelmoss_static_molten);
--   * two that would still read the same each get their whole id in the brackets;
--   * one that behaves exactly as another of that name does, by the game's material files
--     (materials.lua), is written another way, so that it is seen to be the same stuff:
--     "Molten Aluminium - Oxide (Copy)" beside "Molten Aluminium" when it looks the same too,
--     "... (Color)" when it looks different. The one with no brackets is the one the others
--     are held against. Where none of those alike is without brackets they are written
--     that way only if they are all of that name's materials ("Molten Steel - Rust (Color)",
--     and so each of the five): with others of the name beside them, the line wouldn't say
--     which they are like. How each form reads is the text's (PC.text.substance.line...).
local function words_shown(words)
	local shown = {}
	for i, word in ipairs(words) do shown[i] = PC.text.substance.word[string.lower(word)] or capitals(word) end
	return table.concat(shown, " ")
end
local function id_words(id)
	local words = {}
	for word in string.gmatch(id, "[^_]+") do words[#words + 1] = word end
	return words
end
-- The id's words that the name hasn't.
local function words_left(name, id)
	local has, left = {}, {}
	for word in string.gmatch(string.lower(name), "[^ %-]+") do has[word] = true end
	for _, word in ipairs(id_words(id)) do
		if not has[string.lower(word)] then left[#left + 1] = word end
	end
	return left
end
-- How many words all of these lists of words begin with.
local function shared_start(lists)
	local n = 0
	while true do
		local word = lists[1][n + 1]
		if word == nil then return n end
		for _, list in ipairs(lists) do
			if list[n + 1] ~= word then return n end
		end
		n = n + 1
	end
end
-- What a substance's line reads: its name, and what tells it apart (s.variant) in the form
-- the text has for it (s.form).
local function line(s)
	if s.variant == "" then return s.material end
	return PC.fill(PC.text.substance[s.form], { name = s.material, variant = s.variant })
end
-- Gives each of the materials that share a name (group: substances) what tells it apart, and
-- the form of its line.
local function tell_apart(group)
	local lists = {}
	for i, s in ipairs(group) do lists[i] = words_left(s.material, s.id) end
	local start = shared_start(lists)
	for i, s in ipairs(group) do
		local words = {}
		for k = start + 1, #lists[i] do words[#words + 1] = lists[i][k] end
		s.variant = PC.text.substance.variant[s.id] or words_shown(words)
	end
	-- the ones that behave alike, by the game's files
	local alike = {}
	for _, s in ipairs(group) do
		local facts = PC.material_facts(s.id)
		if facts then
			alike[facts.behaviour] = alike[facts.behaviour] or {}
			table.insert(alike[facts.behaviour], { s = s, looks = facts.looks })
		end
	end
	for _, set in pairs(alike) do
		local base = nil
		for _, m in ipairs(set) do if m.s.variant == "" then base = m end end
		for _, m in ipairs(set) do
			if #set > 1 and m ~= base and (base or #set == #group) then
				m.s.form = (base and m.looks == base.looks) and "line_same" or "line_color"
			end
		end
	end
end

local list = nil
local function read()
	local found, by_name, by_line = {}, {}, {}
	local function add(kind, ids)
		for _, id in ipairs(ids or {}) do
			local name = GameTextGetTranslatedOrNot(CellFactory_GetUIName(CellFactory_GetType(id)))
			if name == nil or name == "" then name = id end
			name = capitals(name)
			local s = { id = id, kind = kind, name = name, material = name, variant = "", form = "line" }
			found[#found + 1] = s
			by_name[name] = by_name[name] or {}
			table.insert(by_name[name], s)
		end
	end
	add("liquid", CellFactory_GetAllLiquids(false, false))
	add("powder", CellFactory_GetAllSands(false, false))
	for _, group in pairs(by_name) do
		if #group > 1 then tell_apart(group) end
	end
	for _, s in ipairs(found) do
		s.name = line(s)
		by_line[s.name] = (by_line[s.name] or 0) + 1
	end
	for _, s in ipairs(found) do
		if by_line[s.name] > 1 then
			s.variant = words_shown(id_words(s.id))
			s.name = line(s)
		end
		s.lower = string.lower(s.name)
	end
	-- (by what is read, whatever its case; the id settles two that are the same)
	table.sort(found, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.id < b.id
	end)
	return found
end

-- Every substance, in the order the panel lists them: { id, kind ("liquid" or "powder"), name
-- (what its line reads), material (the game's name alone), variant (what tells it apart from
-- the others of that name, "" for nothing), form (the text's form of its line: "line", or
-- "line_color" or "line_same" for one that behaves as another of that name does) }.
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
