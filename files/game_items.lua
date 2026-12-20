-- Potion Cellar: the game's own items that a player carries and that are neither flasks,
-- pouches nor wands, as the list shows them: what each is called and its picture in the
-- inventory. They are for the list's faded lines: with "Show Misc Items" and "Show Unowned"
-- ticked, the Browse Collection page has a line for each one there is none of (asked for in play).
-- What is here: PC.known_items(), PC.item_key (what makes two items one line), and
-- PC.item_state (what a stored item has of its own that its line doesn't say).
--
-- The game gives a mod the text of its files (ModTextFileGetContent), so each item's file
-- (files/item_files.lua has their paths) is read in the game: an item is made from the files
-- it names (<Base file=...>), each read first, and what the file itself gives is written
-- over what they gave. Its name is its ItemComponent's item_name, else its UIInfoComponent's
-- name, else its AbilityComponent's ui_name, as the game translates it, every word with a
-- capital as the list's other names are; its picture its ItemComponent's ui_sprite. That is
-- how a carried item is read too (files/items.lua), so one that is stored takes the place of
-- its faded line. Several files with one name and one picture are one line, but where their
-- texts (the ItemComponent's ui_description) differ: then they are different items, a line
-- each, numbered in the files' order, the number after the name (asked for in play: the
-- game's five Notes on Grand Alchemy, book_s_a to book_s_e, are five parts of one text:
-- "Book - Notes On Grand Alchemy 1" to "... 5"). A stored item is known by the file it was
-- made from (PC.item_part), not by the text it has now: the crystal key's changes as it is
-- used. A file that can't be read, or gives no name or no picture, has no line.
--
-- Display variants (asked for in play). Some of the game's items are one item that only reads
-- differently: in the game's files the emerald tablets are one definition with another name
-- and text each (eight of them also have the tag by which the anvil reforges them, and one
-- gives off other sparks), the books are one definition with another name and text each, the
-- Notes on Grand Alchemy are that book with another picture, and a stone tablet is one
-- definition that the anvil gives the name of the tablet it was. Each such set is a family
-- here, known by a tag of the game's, and its items are named as the substances that only
-- look different are, the family's name with what tells the item apart after a dash (asked
-- for in play: it was in brackets): "Emerald Tablet - Volume II", "Book - The Key". Where display variants are merged
-- (PC.items_merged) a family is one line with the family's name.
-- Items that do different things are never a family, whatever their names: the seven
-- runestones are seven items, each with the game's name for it (chosen in play).

local MAX_BASES = 4   -- how many files deep an item is followed into what it is made from

-- The families, the first an item is of being its own. An item is of one by a tag of its
-- entity (`tag`). `named`: the family whose name its items' names
-- begin with (the anvil's stone tablet keeps its emerald tablet's). A book is made from the
-- tablet's file and may have its tag too, so the book is asked first.
local FAMILIES = {
	{ key = "stone_tablet", tag = "forged_tablet", named = "tablet" },
	{ key = "book", tag = "scroll", named = "book" },
	{ key = "tablet", tag = "tablet", named = "tablet" },
}
-- The anvil (data/scripts/buildings/forge_item_convert.lua) makes a stone tablet of this file
-- from an emerald tablet and gives it that tablet's name. It goes by the tablet's name; in the
-- game's files the tablets it names are the ones with this tag.
local FORGED_FILE = "data/entities/items/books/base_forged.xml"
local FORGEABLE_TAG = "forgeable"

-- Two items are one line of the list when they have the same name and picture.
function PC.item_key(name, sprite) return name .. " | " .. (sprite or "") end

-- What tells an item of a family apart: its name without the family's name it begins with and
-- without the small words after it ("Emerald Tablet Of Thoth": "Thoth"); its whole name when
-- it doesn't begin so ("Tabula Smaragdina"). A word the text has another way of writing is
-- written so (asked for in play: a tablet's "Volume II" is "Vol. II").
local function label_of(name, family)
	local I = PC.text.item
	local words, lead = {}, {}
	for w in string.gmatch(name, "%S+") do words[#words + 1] = w end
	for w in string.gmatch(I.family[family.named], "%S+") do lead[#lead + 1] = string.lower(w) end
	local begins = #words > #lead
	for i, w in ipairs(lead) do
		if string.lower(words[i] or "") ~= w then begins = false end
	end
	if not begins then return name end
	local skip = {}
	for w in string.gmatch(I.skip, "%S+") do skip[string.lower(w)] = true end
	local at = #lead + 1
	while words[at + 1] and skip[string.lower(words[at])] do at = at + 1 end
	for i = at, #words do words[i] = I.word[string.lower(words[i])] or words[i] end
	return table.concat(words, " ", at)
end

-- A line of the list for an item: { key, name (as the list shows it), lower, game_name (as
-- the game has it, with its number when it is one of several parts: PC.item_part), sprite,
-- family (its family's key, or nil), count = 0, entities = {} }. has(what, value) says
-- whether the item has a tag (what "tag"); part: its number, or nil.
function PC.item_line(game_name, sprite, has, part)
	if part then game_name = PC.fill(PC.text.item.form.part, { name = game_name, n = part }) end
	local line = { key = PC.item_key(game_name, sprite), name = game_name, game_name = game_name, sprite = sprite, count = 0, entities = {} }
	for _, family in ipairs(FAMILIES) do
		if has("tag", family.tag) then
			local I = PC.text.item
			line.family = family.key
			if string.lower(game_name) ~= string.lower(I.family[family.key]) then
				line.name = PC.fill(I.form.display, { name = I.family[family.key], variant = label_of(game_name, family) })
			end
			break
		end
	end
	line.lower = string.lower(line.name)
	return line
end

-- The lines with each family's as one: its name, the count of all its items, the
-- picture most of its lines have (the first by path of several such), and members: the
-- names of the lines it is, each once, by name (PC.name_before) (for its tooltip, files/ui/list.lua), with
-- member_files: by a member's name, the files of its lines (PC.line_files).
-- Whether one name comes before another: word by word, ignoring case, two Roman numerals
-- ("II", "IX") or two numbers by what they count (asked for in play: the Emerald Tablet's
-- volumes in order, Vol. I to Vol. X), any other words as text.
local ROMAN = { I = 1, V = 5, X = 10, L = 50, C = 100, D = 500, M = 1000 }
local function count_of(word)
	if word:match("^%d+$") then return tonumber(word) end
	if not word:match("^[IVXLCDM]+$") then return nil end
	local n = 0
	for i = 1, #word do
		local v, next_v = ROMAN[word:sub(i, i)], ROMAN[word:sub(i + 1, i + 1)] or 0
		n = n + (v < next_v and -v or v)
	end
	return n
end
function PC.name_before(a, b)
	local wa, wb = {}, {}
	for w in a:gmatch("%S+") do wa[#wa + 1] = w end
	for w in b:gmatch("%S+") do wb[#wb + 1] = w end
	for i = 1, math.min(#wa, #wb) do
		local x, y = wa[i], wb[i]
		local nx, ny = count_of(x), count_of(y)
		if nx and ny and nx ~= ny then return nx < ny end
		local lx, ly = string.lower(x), string.lower(y)
		if not (nx and ny) and lx ~= ly then return lx < ly end
	end
	if #wa ~= #wb then return #wa < #wb end
	return a < b
end

-- The key of a family's merged line.
function PC.family_key(family) return "family | " .. family end
function PC.items_merged(lines)
	local out, by_family = {}, {}
	for _, l in ipairs(lines) do
		if not l.family then
			out[#out + 1] = l
		else
			local m = by_family[l.family]
			if not m then
				local name = PC.text.item.family[l.family]
				m = { key = PC.family_key(l.family), name = name, lower = string.lower(name), game_name = name, family = l.family, count = 0, entities = {}, pictures = {}, members = {}, has_member = {}, member_files = {} }
				by_family[l.family] = m
				out[#out + 1] = m
			end
			m.count = m.count + l.count
			if not m.has_member[l.name] then
				m.has_member[l.name] = true
				m.members[#m.members + 1] = l.name
				m.member_files[l.name] = {}
			end
			local files = m.member_files[l.name]
			for _, file in ipairs(PC.line_files(l)) do
				local seen = false
				for _, f in ipairs(files) do seen = seen or f == file end
				if not seen then files[#files + 1] = file end
			end
			for _, e in ipairs(l.entities) do m.entities[#m.entities + 1] = e end
			if l.sprite then m.pictures[l.sprite] = (m.pictures[l.sprite] or 0) + 1 end
		end
	end
	for _, m in pairs(by_family) do
		table.sort(m.members, PC.name_before)
		local most = 0
		for sprite, n in pairs(m.pictures) do
			if n > most or (n == most and sprite < m.sprite) then m.sprite, most = sprite, n end
		end
	end
	return out
end

local function filled(s) return s ~= nil and s ~= "" end

-- Every <tag ...> of a text: its attributes, a later one's written over an earlier one's.
local function attributes(text, tag, into)
	for open in string.gmatch(text, "<" .. tag .. "%f[^%w_]([^>]*)>") do
		for key, value in string.gmatch(open, '([%w_]+)%s*=%s*"([^"]*)"') do into[key] = value end
	end
end

-- What a file says of its item: { item (its ItemComponent's attributes), info (its
-- UIInfoComponent's), ability (its AbilityComponent's), lua (its LuaComponents' attributes,
-- one's written over another's), tags (the entity's, and those of the files it is made from:
-- tag = true), vars (its VariableStorageComponents' value_int by name, as numbers) }, or nil
-- for a file that can't be read.
local function facts(path, depth)
	local text = ModTextFileGetContent and ModTextFileGetContent(path)
	if not text or text == "" then return nil end
	text = string.gsub(text, "<!%-%-.-%-%->", "")
	local f = { item = {}, info = {}, ability = {}, lua = {}, tags = {}, vars = {} }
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
	attributes(text, "LuaComponent", f.lua)
	for open in string.gmatch(text, "<VariableStorageComponent%f[^%w_]([^>]*)>") do
		local v = {}
		for key, value in string.gmatch(open, '([%w_]+)%s*=%s*"([^"]*)"') do v[key] = value end
		if filled(v.name) then f.vars[v.name] = tonumber(v.value_int) or 0 end
	end
	-- (the file's own entity is its first: one inside it is another entity)
	local root = string.match(text, "<Entity%f[^%w_]([^>]*)>")
	local tags = root and string.match(root, '%f[%w_]tags%s*=%s*"([^"]*)"')
	for tag in string.gmatch(tags or "", "[^,%s]+") do f.tags[tag] = true end
	return f
end

-- The game's items, each line once: PC.item_line's lines (as PC.kept_items has a line of
-- kept ones, with none). An emerald tablet the anvil reforges has a second line, its stone
-- tablet: the tablet's name with the picture of the anvil's file. Read once.
local known = nil
local gives = {}
local known_files = {}   -- by a line's key: the game's files it is made from, in the list's order
local parts = {}         -- by a file: its number, where it is one of several parts (above)
function PC.known_items()
	if known then return known end
	known = {}
	local read, has = 0, {}
	-- (give: how a new one of it is made, for PC.item_give: of several files with one line,
	-- the first's)
	local function add(name, sprite, f, give, part)
		local line = PC.item_line(name, sprite, function(what, value)
			if what == "tag" then return f.tags[value] == true end
			return f.lua.script_kick == value
		end, part)
		if not has[line.key] then
			has[line.key] = true
			known[#known + 1] = line
			give.name = line.name
			gives[line.key] = give
			known_files[line.key] = {}
		end
		local files = known_files[line.key]
		local seen = false
		for _, file in ipairs(files) do seen = seen or file == give.file end
		if not seen then files[#files + 1] = give.file end
		return line
	end
	local forged = nil
	-- (each file's item, then the parts: of the files with one name and picture, the ones
	-- with another text each are numbered, by the first file of each text)
	local items, by_look, looks = {}, {}, {}
	for _, path in ipairs(PC.item_files or {}) do
		local f = facts(path, 0)
		if f then
			read = read + 1
			local name = (filled(f.item.item_name) and f.item.item_name) or (filled(f.info.name) and f.info.name) or f.ability.ui_name
			local sprite = f.item.ui_sprite
			if filled(name) and filled(sprite) then
				local shown = GameTextGetTranslatedOrNot(name)
				local it = { path = path, f = f, game_name = name, name = PC.capitals(filled(shown) and shown or name), sprite = sprite, text = f.item.ui_description or "" }
				items[#items + 1] = it
				local look = PC.item_key(it.name, sprite)
				if not by_look[look] then by_look[look] = {}; looks[#looks + 1] = by_look[look] end
				table.insert(by_look[look], it)
			end
		end
	end
	for _, set in ipairs(looks) do
		local number, n = {}, 0
		for _, it in ipairs(set) do
			if not number[it.text] then n = n + 1; number[it.text] = n end
		end
		if n > 1 then
			for _, it in ipairs(set) do it.part = number[it.text]; parts[it.path] = it.part end
		end
	end
	for _, it in ipairs(items) do
		local path, f, sprite, name, game_name = it.path, it.f, it.sprite, it.name, it.game_name
		local line = add(name, sprite, f, { file = path, facts = f }, it.part)
		if line.family == "tablet" and f.tags[FORGEABLE_TAG] then
			if forged == nil then forged = facts(FORGED_FILE, 0) or false end
			-- (the anvil gives its stone tablet the tablet's name and, by that name,
			-- a text of its own: "$booktitle02" has "$bookdesc02_forged")
			local number = string.match(game_name, "^%$booktitle(%d+)$")
			if forged and filled(forged.item.ui_sprite) then
				add(name, forged.item.ui_sprite, forged, { file = FORGED_FILE, item_name = game_name, description = number and ("$bookdesc" .. number .. "_forged") or nil })
			end
		end
	end
	PC.log("the game's items: " .. read .. " of " .. #(PC.item_files or {}) .. " files read, " .. #known .. " lines by name and picture")
	return known
end

-- The number of the part an item made from a file is (where several of the game's files
-- have one name and picture and a text each: above), or nil.
function PC.item_part(file)
	PC.known_items()
	return file and parts[file] or nil
end

-- The files a line's items are made from, for its tooltip (files/ui/list.lua; asked for in
-- play): the game's that give its line (PC.known_items), then those of its kept items that
-- are other files (another mod's item, say), each once; an item made from no file has none.
function PC.line_files(line)
	PC.known_items()
	local files, seen = {}, {}
	local function add(file)
		if file and file ~= "" and not seen[file] then
			seen[file] = true
			files[#files + 1] = file
		end
	end
	for _, file in ipairs(known_files[line.key] or {}) do add(file) end
	for _, e in ipairs(line.entities or {}) do add(EntityGetFilename(e)) end
	return files
end

-- How a new one of a line's item is made (key: the line's), for when everything is unlimited
-- (files/items.lua): { file (the game's entity file), name (the line's), facts (what the file
-- says: facts above), and for a stone tablet item_name and description, which the anvil gives
-- it }; nil for an item the game's files here don't have (another mod's, a flask of another
-- make).
function PC.item_give(key)
	PC.known_items()
	return gives[key]
end

-- What a stored item has of its own that its line doesn't say: for the Manage Items
-- page's tooltip, of the one a click gives back (asked for in play: copies of an item are one
-- line, and can differ). Read in the game's files (the build of 2025-02-27):
--   * a runestone is on or off: its variable "active", switched by a kick
--     (runestone_activate.lua);
--   * the shiny orb and the cruel orb count their kicks, "kick_count": the more, the more
--     likely the next kick makes one explode (gold_orb.lua, gold_orb_greed.lua);
--   * the crystal key's description is the game's own words for how far it has come (the
--     kantele, the ocarina and the music machines write it: key_music.lua, kantele.lua).
-- Left out: what is set only as an item is thrown and used up soon after (the broken wand's
-- and the broken portal's spells, Kammi's health and time, a chaos die's roll). An item that
-- can hold materials (another mod's, a flask kept whole) says what it holds.
-- what: { has(what, value) (as PC.item_line's: a tag, or a kick script), var(name) (a
-- variable's value_int, or nil), description (its ItemComponent's ui_description, or nil),
-- contents (nil, or { container (it can take materials up), { id, n, holds }... }) }.
-- Returns its lines, or nil for nothing.
local STATES = {
	{ kick = "data/scripts/items/runestones/runestone_activate.lua", var = "active",
	  line = function(v, S) return v ~= 0 and S.active or S.inactive end },
	{ kick = "data/scripts/items/gold_orb.lua", var = "kick_count" },
	{ kick = "data/scripts/items/gold_orb_greed.lua", var = "kick_count" },
	{ tag = "alchemist_key", description = true },
}
local function kicked(v, S)
	if v == 0 then return S.kicked_none end
	if v == 1 then return S.kicked_one end
	return PC.fill(S.kicked, { n = v })
end
-- A material's name: the list's, else the game's.
local function material_name(id)
	local s = PC.substance_of and PC.substance_of(id)
	if s then return s.name end
	local name = CellFactory_GetUIName and CellFactory_GetType and CellFactory_GetUIName(CellFactory_GetType(id))
	if filled(name) then name = GameTextGetTranslatedOrNot(name) end
	return PC.capitals(filled(name) and name or id)
end
function PC.item_state(what)
	local S = PC.text.item.state
	local lines = {}
	for _, st in ipairs(STATES) do
		if (st.kick and what.has("kick", st.kick)) or (st.tag and what.has("tag", st.tag)) then
			if st.var then
				local v = what.var(st.var)
				if v then lines[#lines + 1] = (st.line or kicked)(v, S) end
			elseif filled(what.description) then
				lines[#lines + 1] = GameTextGetTranslatedOrNot(what.description)
			end
			break
		end
	end
	local contents = what.contents
	if contents then
		-- (the materials' numbers add up to how full it is, and what is there is never 0%:
		-- PC.shares, files/cellar.lua, as the Mix page's numbers. Reported from play: a
		-- cocktail mixed with 1% of a material read 0% of it once made.)
		local amounts, holds = {}, 1000
		for i, c in ipairs(contents) do
			amounts[i] = c.n
			if c.holds > 0 then holds = c.holds end
		end
		local shares = PC.shares(amounts, holds)
		for i, c in ipairs(contents) do
			lines[#lines + 1] = PC.fill(S.holds, { name = material_name(c.id), percent = shares[i] })
		end
		if #contents == 0 and contents.container then lines[#lines + 1] = S.empty end
	end
	return #lines > 0 and lines or nil
end

-- The same of a new one made from the game's file of a line's item (PC.item_give), as it is
-- when the game makes it; nil for nothing.
function PC.item_file_state(key)
	local give = PC.item_give(key)
	local f = give and give.facts
	if not f then return nil end
	return PC.item_state({
		has = function(what, value)
			if what == "tag" then return f.tags[value] == true end
			return f.lua.script_kick == value
		end,
		var = function(name) return f.vars[name] end,
		description = give.description or f.item.ui_description,
	})
end
