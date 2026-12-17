-- Potion Cellar: the game's substances: every liquid, powder and gas, with the name the game
-- shows for it. Nothing is stored yet: this is the list the panel shows. (Gases are here
-- though no flask holds one: a liquid's gas is looked for beside it; asked for in play, when
-- Healium wasn't in the list.)

-- The game's own lists (without the static materials and the ones only used for particle
-- effects), each material by its id. A material's name is its ui_name translated ("$mat_water"
-- -> "Water"). The game's names begin some with a capital and most without ("Water", "oil"),
-- and a few have one on a later word too ("Hearty Porridge"): here every word begins with a
-- capital, the other letters as the game has them (chosen in play: the list read as
-- inconsistent). A hyphen in a name is written as a space, its parts as words ("Greed Cursed
-- Liquid", "Gate Opener"): in the list a dash is only what comes before a variant (asked for in
-- play).
local function capitals(name)
	local s = string.gsub(" " .. string.gsub(name, "%s*%-%s*", " "), "( )(%l)", function(before, letter) return before .. string.upper(letter) end)
	return string.sub(s, 2)
end

-- Several materials can share a name (Water is three: water, water_temp, water_fading). Each
-- is a substance of its own, and its name here is the game's with what tells it apart after a
-- dash: the dash says only that the game has several of that name (chosen in play: nothing
-- here calls them variants of one another, and no box lists them as one). What tells one
-- apart is a label made from its id (asked for in play, with the rules):
--   * the id's words (it has "_" between them), without the ones the name has, wherever they
--     are: "Temp" for water_temp, "Grey" for plastic_grey_molten;
--   * without the words every material of that name begins with: "Bright" for
--     plasma_fading_bright, as all four are plasma_fading...;
--   * each word with a capital, or as the text's list of words has it ("TNT");
--   * a material left with no word is the name's plain one: "Water" for water;
--   * where that doesn't read well, the text gives the label, by the material's id
--     (PC.text.substance.label: "Moss Static" for steelmoss_static_molten).
-- Display variants are something else: materials that are the same stuff and only look
-- different. By the game's material files (materials.lua) a name's materials fall into sets
-- that behave exactly alike, and the line says so (asked for in play: "Material - Variant
-- (Color)"):
--   * the plain one's set are colours of it, in brackets: "Sand", "Sand (Surface)". Where no
--     material of the name is plain, the largest set of two or more is taken for it: "Molten
--     Steel (Rust)", "Molten Steel (Static)", all five;
--   * any other set is another material, after a dash, and the rest of the set its colours:
--     "Magical Liquid - Green", "Magical Liquid - Green (Pink)".
-- A material the files don't have is a set by itself. How each form reads is the text's
-- (PC.text.substance.form). Two materials of a name whose labels would be the same each get
-- their whole id for one.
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
-- What a substance's line reads: its name alone for the plain one (s.form nil), or the text's
-- form of it with what tells it apart.
local function line(s)
	if not s.form then return s.material end
	return PC.fill(PC.text.substance.form[s.form], { name = s.material, variant = s.variant, color = s.color })
end
local function by_label(a, b)
	if (a.label == "") ~= (b.label == "") then return a.label == "" end
	if a.label ~= b.label then return a.label < b.label end
	return a.id < b.id
end
-- Gives each of the materials that share a name (group: substances) its label and the form
-- of its line.
local function tell_apart(group)
	local lists = {}
	for i, s in ipairs(group) do lists[i] = words_left(s.material, s.id) end
	local start = shared_start(lists)
	for i, s in ipairs(group) do
		local words = {}
		for k = start + 1, #lists[i] do words[#words + 1] = lists[i][k] end
		s.label = PC.text.substance.label[s.id] or words_shown(words)
	end
	-- (two with the same label, or both with none: each has its whole id for one)
	local times = {}
	for _, s in ipairs(group) do times[s.label] = (times[s.label] or 0) + 1 end
	for _, s in ipairs(group) do
		if times[s.label] > 1 then s.label = words_shown(id_words(s.id)) end
	end
	-- the sets that behave alike, the plain one first in its set, the sets in the order of
	-- their first labels
	local sets, by_behaviour = {}, {}
	for _, s in ipairs(group) do
		local facts = PC.material_facts(s.id)
		local key = facts and facts.behaviour or ("not in the files: " .. s.id)
		if not by_behaviour[key] then
			by_behaviour[key] = {}
			sets[#sets + 1] = by_behaviour[key]
		end
		table.insert(by_behaviour[key], s)
	end
	for _, set in ipairs(sets) do table.sort(set, by_label) end
	table.sort(sets, function(a, b) return by_label(a[1], b[1]) end)
	-- the set whose materials are written as colours of the name itself
	local plain = nil
	if sets[1][1].label == "" then
		plain = sets[1]
	else
		for _, set in ipairs(sets) do
			if #set > 1 and (plain == nil or #set > #plain) then plain = set end
		end
	end
	for _, set in ipairs(sets) do
		for i, s in ipairs(set) do
			if set == plain then
				if s.label ~= "" then s.form, s.color = "color", s.label end
			elseif i == 1 then
				s.form, s.variant = "variant", s.label
			else
				s.form, s.variant, s.color = "variant_color", set[1].label, s.label
			end
		end
	end
end

-- A substance's picture in the list: what holds it in the game, tinted with its colour.
--   * A liquid has the game's flask, tinted as the game tints a flask of it (the material's
--     colour in a flask: files/materials.lua).
--   * A gas has the flask too: nothing in the game takes a gas up from the world, but a flask
--     can hold one (its own definition says what a gas in it does when it is poured). The
--     gases have a box of their own all the same, "Show gases" (asked for in play).
--   * A powder has a pouch. The game draws every pouch alike, whatever is in it, so the
--     pouch here is a grey one of the mod's own (made from the game's), tinted with what the
--     powder looks like in the world: the average colour of the picture it is drawn with
--     where that is known (files/texture_colors.lua), otherwise its colour in a flask. The
--     colour in a flask isn't used first: in the game's files a good many powders have one
--     copied from another (gunpowder and silver have sand's).
--   * A powder the game itself fills flasks with (files/flask_fills.lua: unstable gunpowder,
--     gold and a few more) has two lines: its own, with the pouch, and a second one (s.potion)
--     with the flask, tinted as the game tints a flask of it (asked for in play: there is a
--     gold potion in the game, and one put away has to come out as a potion again, with no
--     pouch at hand).
-- A material the game's files say nothing of has its picture as it is, with no tint.
local function picture(s)
	local facts = PC.material_facts(s.id)
	local pouch = s.kind == "powder" and not s.potion
	s.icon = pouch and "pouch" or "flask"
	s.tint = facts and facts.color or nil
	local known = pouch and facts and facts.texture and PC.texture_colors[facts.texture]
	if known then
		local n = tonumber(known, 16)
		s.tint = { math.floor(n / 0x10000) / 255, math.floor(n / 0x100) % 0x100 / 255, n % 0x100 / 255 }
	end
end

-- A line without its colour: the line of the material it is a colour of ("Sand" for Sand
-- (Surface), "Magical Liquid - Green" for Magical Liquid - Green (Pink)).
local function base_line(s)
	if s.form == "color" then return s.material end
	if s.form == "variant_color" then
		return PC.fill(PC.text.substance.form.variant, { name = s.material, variant = s.variant })
	end
	return s.name
end

-- A powder's second line, the one with a flask: its own line as the text's form has it.
local function potion_line(own) return PC.fill(PC.text.substance.form.potion, { line = own }) end

-- The list with the display variants as one line ("Merge '(Display)' variants"): the
-- materials that behave exactly alike by the game's material files and have the same picture
-- (a flask or a pouch) are one line, whatever their names (chosen in play: Sand, Volcanic
-- Sand and Blue Sand are one stuff in the game's files, and one line here). The line is the
-- first of them by first_of_set: one whose name is the game's alone before one with something
-- to tell it apart, then the shortest line, so "Sand" of those three and "Molten Metal" of
-- the molten metals that are alike. It reads as that one's line without its colour, with that
-- one's picture; ids has all of their materials, that one's first. A material the files
-- don't have is a line by itself.
-- The box that lists a material: "Show powders" for a powder (its line with the pouch),
-- "Show gases" for a gas, "Show potions" for a liquid and for the flask's line of a powder
-- the game fills flasks with.
local function show_box(s)
	if s.kind == "powder" and not s.potion then return "show_solids" end
	return s.kind == "gas" and "show_gases" or "show_liquids"
end

local function merged_line(s)
	local base = base_line(s)
	if s.form == nil or s.form == "variant" then base = line(s) end
	return s.potion and potion_line(base) or base
end
local function first_of_set(a, b)
	if (a.form == nil) ~= (b.form == nil) then return a.form == nil end
	local la, lb = merged_line(a), merged_line(b)
	if #la ~= #lb then return #la < #lb end
	if la ~= lb then return la < lb end
	if (a.form == "variant_color") ~= (b.form == "variant_color") then return b.form == "variant_color" end
	return a.id < b.id
end
local function merge(found)
	local sets, by_key = {}, {}
	for _, s in ipairs(found) do
		local facts = PC.material_facts(s.id)
		local key = (s.potion and "potion " or "") .. s.icon .. " " .. (facts and facts.behaviour or ("not in the files: " .. s.id))
		if not by_key[key] then
			by_key[key] = {}
			sets[#sets + 1] = by_key[key]
		end
		table.insert(by_key[key], s)
	end
	local merged = {}
	for _, set in ipairs(sets) do
		table.sort(set, first_of_set)
		local m = {}
		for k, v in pairs(set[1]) do m[k] = v end
		m.name = merged_line(set[1])
		m.lower, m.ids, m.shows = string.lower(m.name), {}, {}
		for _, s in ipairs(set) do
			m.ids[#m.ids + 1] = s.id
			m.shows[show_box(s)] = true
		end
		merged[#merged + 1] = m
	end
	table.sort(merged, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.id < b.id
	end)
	return merged
end

local list, display_merged = nil, nil
local function read()
	local found, by_name, by_line = {}, {}, {}
	local function add(kind, ids)
		for _, id in ipairs(ids or {}) do
			local name = GameTextGetTranslatedOrNot(CellFactory_GetUIName(CellFactory_GetType(id)))
			if name == nil or name == "" then name = id end
			name = capitals(name)
			local s = { id = id, kind = kind, name = name, material = name, label = "" }
			found[#found + 1] = s
			by_name[name] = by_name[name] or {}
			table.insert(by_name[name], s)
		end
	end
	add("liquid", CellFactory_GetAllLiquids(false, false))
	add("powder", CellFactory_GetAllSands(false, false))
	add("gas", CellFactory_GetAllGases(false, false))
	for _, group in pairs(by_name) do
		if #group > 1 then tell_apart(group) end
	end
	for _, s in ipairs(found) do
		s.name = line(s)
		by_line[s.name] = (by_line[s.name] or 0) + 1
	end
	for _, s in ipairs(found) do
		if by_line[s.name] > 1 then
			s.form, s.variant = "variant", words_shown(id_words(s.id))
			s.name = line(s)
		end
		s.lower = string.lower(s.name)
		picture(s)
	end
	-- a powder the game fills flasks with: a second line for the same material, with a flask
	-- (switched off for now: PC.POTION_LINES, files/flask_fills.lua)
	for i = 1, #found do
		local s = found[i]
		if PC.POTION_LINES and s.kind == "powder" and PC.flask_fill(s.id) then
			local p = {}
			for k, v in pairs(s) do p[k] = v end
			p.potion, p.name = true, potion_line(s.name)
			p.lower = string.lower(p.name)
			picture(p)
			found[#found + 1] = p
		end
	end
	-- (by what is read, whatever its case; the id settles two that are the same)
	table.sort(found, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.id < b.id
	end)
	for n, s in ipairs(found) do s.n, s.ids, s.shows = n, { s.id }, { [show_box(s)] = true } end
	return found
end

-- Every substance, in the order the panel lists them: { id, kind ("liquid", "powder" or "gas"), name
-- (what its line reads), material (the game's name alone), label (what tells it apart from the
-- others of that name, "" for the plain one), and for a line that isn't the name alone: form
-- (the text's form of it) with variant and color (what the form is filled with), icon
-- ("flask" or "pouch": its picture) and tint (the picture's colour, { red, green, blue }, or
-- nil for none), n (its place in this list), ids (its material, in a list) and shows (the
-- box that lists it, as a set: show_liquids, show_gases or show_solids) }.
-- A powder the game itself fills flasks with is in the list twice: as itself, and with
-- potion = true, the flask and a line of its own ("Gold", "Gold Potion"). The two are one
-- material, with the one id: whatever is kept of a substance (how much of it there is) is
-- kept by its material's id, so the two lines can't come to differ (asked for in play).
-- Read from the game once, the first time it is asked for.
PC.capitals = capitals

function PC.substances()
	if not list then
		list = read()
		display_merged = merge(list)
		local function materials(t) local n = 0; for _, s in ipairs(t) do if not s.potion then n = n + 1 end end; return n end
		PC.log("the game has " .. materials(list) .. " substances (liquids, powders and gases), " .. materials(display_merged) .. " with the ones that behave alike as one")
		if PC.POTION_LINES then PC.log((#list - materials(list)) .. " powders the game fills flasks with have a line with a flask too") end
	end
	return list
end

-- The substances as the panel lists them: all of them; with "Merge '(Display)' variants"
-- ticked, the ones that behave alike as one. One that stands for several is as PC.substances
-- has the first of them, with its line without its colour for its name, all of their
-- materials in ids and all of their boxes in shows.
function PC.substances_shown()
	PC.substances()
	local view = PC.view()
	if view.merge_display then return display_merged end
	return list
end

-- Whether the boxes leave a line in the list: its own box is ticked ("Show potions" for a
-- liquid and for the flask's line of a powder the game fills flasks with, "Show gases" for a
-- gas, "Show powders" for a powder; a line that stands for materials of several of these,
-- as "Smoke" does with its gases and its one liquid, while any of their boxes is), and
-- there is some of it or "Show unowned" is ticked.
function PC.boxes_list(s)
	local view, shown = PC.view(), false
	for box in pairs(s.shows) do shown = shown or view[box] end
	if not shown then return false end
	return view.show_unowned or PC.amount(s) > 0
end

-- Whether a line is in the list: the boxes leave it, and its name holds the filter box's
-- text, in any case.
function PC.listed(s)
	if not PC.boxes_list(s) then return false end
	if PC.filter_text == "" then return true end
	return string.find(s.lower, string.lower(PC.filter_text), 1, true) ~= nil
end

-- A material's own line: the substance of the whole list that stands for it alone (for a
-- powder with a second line, its own, with the pouch), or nil.
local by_id = nil
function PC.substance_of(id)
	if not by_id then
		by_id = {}
		for _, s in ipairs(PC.substances()) do
			if not s.potion then by_id[s.id] = s end
		end
	end
	return by_id[id]
end
