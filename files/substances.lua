-- Potion Cellar: the game's substances: every liquid, powder and gas, with the name the game
-- shows for it: the lines of the panel's list (how much the cellar has of each is
-- files/cellar.lua's). (Gases are here though nothing in the game takes one up into a flask:
-- a liquid's gas is looked for beside it; asked for in play, when Healium wasn't in the list.
-- Only the gases a flask's reactions can make of the liquids and powders, though (chosen in
-- play too): reactions are the one way a gas comes to be in a flask (read in the game's
-- files: no item takes a gas up, no script fills a flask with one), so a gas no reaction
-- makes could never be owned. In the game's own files those are Unicorn Farts and two of
-- the smokes, which only effects give off.)
-- And what a flask can come to hold besides (asked for in play, when a flask of lava and
-- Greed Cursed Liquid had turned to cursed rock): the game runs its reactions inside a flask,
-- so the list also has every material those can make of the others (PC.reaction_products,
-- files/materials.lua: the solids, as rock, and the fires), and any other material the game
-- knows that the cellar or a carried flask is found to hold (PC.substance_know).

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
-- here calls them variants of one another, and no box lists them as one).
-- What tells one apart is what the Noita wiki calls it among the materials of its name
-- (chosen in play: the wiki is the reference for these names): files/wiki_labels.lua has
-- it for each of the game's own, "" for the one that is the name alone ("Water", "Water -
-- Temp", "Slimy Meat - Unstable" for gunpowder_unstable_boss_limbs).
-- A material that table hasn't (one another mod adds) is told apart by its id: the words of
-- the id (it has "_" between them) that aren't in the name already, each with a capital,
-- and the name alone when the id has no other word. (How a word of an id is spelled can be
-- given in the text: "TNT".) Two materials of a name that would read the same each get
-- their whole id for what tells them apart.
-- Nothing in a line says which materials are the same stuff and only look different (chosen
-- in play: brackets did, but only among the materials of one name, and such materials can
-- have different names): that is the box "Merge Visual Variants", below.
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
-- The id's words that a line hasn't.
local function words_left(name, id)
	local has, left = {}, {}
	for word in string.gmatch(string.lower(name), "[^ %-()]+") do has[word] = true end
	for _, word in ipairs(id_words(id)) do
		if not has[string.lower(word)] then left[#left + 1] = word end
	end
	return left
end
-- What a substance's line reads: its name alone for the plain one (s.form nil), or the text's
-- form of it with what tells it apart.
local function line(s)
	if not s.form then return s.material end
	return PC.fill(PC.text.substance.form[s.form], { name = s.material, variant = s.variant })
end
-- Gives each of the materials that share a name (group: substances) its label and the form
-- of its line.
local function tell_apart(group)
	for _, s in ipairs(group) do
		s.label = PC.wiki_labels[s.id] or words_shown(words_left(s.material, s.id))
	end
	-- (two with the same label, or both with none: each has its whole id for one)
	local times = {}
	for _, s in ipairs(group) do times[s.label] = (times[s.label] or 0) + 1 end
	for _, s in ipairs(group) do
		if times[s.label] > 1 then s.label = words_shown(id_words(s.id)) end
	end
	for _, s in ipairs(group) do
		if s.label ~= "" then s.form, s.variant = "variant", s.label end
	end
end

-- A substance's picture in the list: what holds it in the game, tinted with its colour.
--   * A liquid has the game's flask, tinted as the game tints a flask of it (the material's
--     colour in a flask: files/materials.lua).
--   * A gas has the flask too: nothing in the game takes a gas up from the world, but a flask
--     can hold one (its own definition says what a gas in it does when it is poured). The
--     gases have a box of their own all the same, "Show Gases" (asked for in play).
--   * A solid and a fire have the flask too: only a flask's reactions make them.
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

-- A powder's second line, the one with a flask: its own line as the text's form has it.
local function potion_line(own) return PC.fill(PC.text.substance.form.potion, { line = own }) end

-- The list with the display variants as one line ("Merge Visual Variants"): the
-- materials that behave exactly alike by the game's material files and have the same picture
-- (a flask or a pouch) are one line, whatever their names (chosen in play: Sand, Volcanic
-- Sand and Blue Sand are one stuff in the game's files, and one line here). The line is the
-- first of them by first_of_set: one whose name is the game's alone before one with something
-- to tell it apart, then the shortest line, so "Sand" of those three and "Molten Metal" of
-- the molten metals that are alike. It reads as that one's line, with that one's picture;
-- ids has all of their materials, that one's first. One case reads otherwise (asked for in
-- play): several materials of one name, none of them the name alone, are the name alone
-- when no other line reads so ("Fungus" for Fungus - Green and Fungus - Yellow, beside
-- Fungus - Secret); where the name alone is another line's ("Magical Liquid"), or two such
-- sets of one name would both read it, the set keeps its first one's line. A material the
-- files don't have is a line by itself.
-- The box that lists a material: "Show Powders" for a powder (its line with the pouch),
-- "Show Gases" for a gas, "Show Liquids" for a liquid and for the flask's line of a powder
-- the game fills flasks with.
-- "Show Solids" for a solid (its setting is show_static: show_solids was the powders' before
-- there were solids) and "Show Fire" for a fire.
local OWN_BOX = { gas = "show_gases", solid = "show_static", fire = "show_fire" }
local function show_box(s)
	if s.kind == "powder" and not s.potion then return "show_solids" end
	return OWN_BOX[s.kind] or "show_liquids"
end

local function merged_line(s)
	local own = line(s)
	return s.potion and potion_line(own) or own
end
local function first_of_set(a, b)
	if (a.form == nil) ~= (b.form == nil) then return a.form == nil end
	local la, lb = merged_line(a), merged_line(b)
	if #la ~= #lb then return #la < #lb end
	if la ~= lb then return la < lb end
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
	-- the lines that read as a name alone, and how many sets would like to (see above)
	local taken, wanted = {}, {}
	local function alone(s) return s.potion and potion_line(s.material) or s.material end
	local function wants(set)
		if #set < 2 or set[1].form == nil then return nil end
		for _, s in ipairs(set) do
			if s.material ~= set[1].material then return nil end
		end
		return alone(set[1])
	end
	for _, set in ipairs(sets) do
		table.sort(set, first_of_set)
		if set[1].form == nil then taken[merged_line(set[1])] = true end
		local name = wants(set)
		if name then wanted[name] = (wanted[name] or 0) + 1 end
	end
	local merged = {}
	for _, set in ipairs(sets) do
		local m = {}
		for k, v in pairs(set[1]) do m[k] = v end
		m.name = merged_line(set[1])
		local name = wants(set)
		if name and not taken[name] and wanted[name] == 1 then
			m.name, m.form, m.variant, m.label = name, nil, nil, ""
		end
		m.lower, m.ids, m.shows = string.lower(m.name), {}, {}
		-- (members: the lines it is, as the list has them unmerged, for its tooltip, by name;
		-- member_ids: each one's material, in the same order)
		local members = {}
		for _, s in ipairs(set) do
			m.ids[#m.ids + 1] = s.id
			m.shows[show_box(s)] = true
			members[#members + 1] = { merged_line(s), s.id }
		end
		table.sort(members, function(a, b)
			if string.lower(a[1]) ~= string.lower(b[1]) then return string.lower(a[1]) < string.lower(b[1]) end
			return a[2] < b[2]
		end)
		m.members, m.member_ids = {}, {}
		for i, member in ipairs(members) do m.members[i], m.member_ids[i] = member[1], member[2] end
		merged[#merged + 1] = m
	end
	table.sort(merged, function(a, b)
		if a.lower ~= b.lower then return a.lower < b.lower end
		return a.id < b.id
	end)
	return merged
end

local list, display_merged, by_id = nil, nil, nil
-- (the materials with a line because the cellar or a carried flask holds them)
local extra = {}
-- What kind of substance a material outside the game's three lists is, by what the game's
-- files say it is: a fire, a gas, a powder, a liquid, and "solid" for the rest (what stays
-- where it is, as rock, and the stuff of bodies).
local KIND = { fire = "fire", gas = "gas", powder = "powder", liquid = "liquid" }
local function kind_of(id)
	local facts = PC.material_facts(id)
	return facts and KIND[facts.type] or "solid"
end
-- Materials no run can give, left out of the game's lists (asked for in play): Steam - Trailer,
-- whose only maker is Pressurized Wood (wood_static_gas), which nothing in the game's data puts
-- in the world. One still has a line when the cellar or a carried flask holds some
-- (PC.substance_know), as any material does.
PC.NEVER_IN_RUN = { steam_trailer = true }
local function read()
	local found, by_name, by_line, has = {}, {}, {}, {}
	local function add(kind, ids, held)
		for _, id in ipairs(ids or {}) do
			if has[id] or (PC.NEVER_IN_RUN[id] and not held) then goto next end
			has[id] = true
			local name = GameTextGetTranslatedOrNot(CellFactory_GetUIName(CellFactory_GetType(id)))
			if name == nil or name == "" then name = id end
			name = capitals(name)
			local s = { id = id, kind = kind, name = name, material = name, label = "" }
			found[#found + 1] = s
			by_name[name] = by_name[name] or {}
			table.insert(by_name[name], s)
			::next::
		end
	end
	add("liquid", CellFactory_GetAllLiquids(false, false))
	add("powder", CellFactory_GetAllSands(false, false))
	-- what the game's reactions can make of those: of the game's gases the ones among it
	-- (the header has why), then the rest, and what was found in a flask
	local listed, made = {}, {}
	for i, s in ipairs(found) do listed[i] = s.id end
	local products = PC.reaction_products(listed)
	for _, id in ipairs(products) do made[id] = true end
	for _, id in ipairs(CellFactory_GetAllGases(false, false) or {}) do
		if made[id] then add("gas", { id }) end
	end
	for _, id in ipairs(products) do add(kind_of(id), { id }) end
	for _, id in ipairs(extra) do add(kind_of(id), { id }, true) end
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

-- Every substance, in the order the panel lists them: { id, kind ("liquid", "powder", "gas",
-- "solid" or "fire"), name
-- (what its line reads), material (the game's name alone), label (what tells it apart from the
-- others of that name, "" for the plain one), and for a line that isn't the name alone: form
-- (the text's form of it) with variant (what the form is filled with), icon
-- ("flask" or "pouch": its picture) and tint (the picture's colour, { red, green, blue }, or
-- nil for none), n (its place in this list), ids (its material, in a list) and shows (the
-- box that lists it, as a set: show_liquids, show_gases, show_solids (a powder), show_static
-- (a solid) or show_fire) }.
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
		local made = 0
		for _, s in ipairs(list) do if s.kind == "solid" or s.kind == "fire" then made = made + 1 end end
		PC.log("the game has " .. materials(list) .. " substances (" .. made .. " of them solids and fires, which a flask can come to hold), " .. materials(display_merged) .. " with the ones that behave alike as one")
		if PC.POTION_LINES then PC.log((#list - materials(list)) .. " powders the game fills flasks with have a line with a flask too") end
	end
	return list
end

-- The substances as the panel lists them: all of them; with "Merge Visual Variants"
-- ticked, the ones that behave alike as one. One that stands for several is as PC.substances
-- has the first of them, with its line without its colour for its name, all of their
-- materials in ids and all of their boxes in shows.
function PC.substances_shown()
	PC.substances()
	local view = PC.view()
	if view.merge_display then return display_merged end
	return list
end

-- Whether the boxes leave a line in the list: its own box is ticked ("Show Liquids" for a
-- liquid and for the flask's line of a powder the game fills flasks with, "Show Gases" for a
-- gas, "Show Powders" for a powder; a line that stands for materials of several of these,
-- as "Smoke" does with its gases and its one liquid, while any of their boxes is), and
-- there is some of it or "Show Unowned" is ticked, or (coming) the Store button under the
-- mouse would give some (asked for in play: files/ui/list.lua).
function PC.boxes_list(s, coming)
	local view, shown = PC.view(), false
	for box in pairs(s.shows) do shown = shown or view[box] end
	if not shown then return false end
	return view.show_unowned or coming or PC.owned(s)
end

-- Whether a line is in the list: the boxes leave it, and its name holds the filter box's
-- text, in any case.
function PC.listed(s, coming)
	if not PC.boxes_list(s, coming) then return false end
	if PC.filter_text == "" then return true end
	return string.find(s.lower, string.lower(PC.filter_text), 1, true) ~= nil
end

-- A material's own line: the substance of the whole list that stands for it alone (for a
-- powder with a second line, its own, with the pouch), or nil.
function PC.substance_of(id)
	if not by_id then
		by_id = {}
		for _, s in ipairs(PC.substances()) do
			if not s.potion then by_id[s.id] = s end
		end
	end
	return by_id[id]
end

-- Whether a material has a line, giving it one if the game knows the material: what a flask
-- is found to hold that the lists and the reactions didn't give (another mod's reaction, a
-- flask filled by a script). The list is then read anew, with it. False for a material the
-- game doesn't know.
function PC.substance_know(id)
	if PC.substance_of(id) then return true end
	local n = CellFactory_GetType(id)
	if not n or n < 0 then return false end
	extra[#extra + 1] = id
	list, display_merged, by_id = nil, nil, nil
	PC.log("a material the list hadn't, given a line: " .. id)
	return PC.substance_of(id) ~= nil
end
