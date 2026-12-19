-- Potion Cellar: what the game's material files say of each material, read to tell which
-- materials of one name behave exactly alike and only look different (asked for in play: the
-- list writes those as colours of one material). The game gives a mod no way to ask for a material's properties, but it
-- gives the files' text (ModMaterialFilesGet, ModTextFileGetContent: data/materials.xml and
-- the files other mods add). What is here: PC.material_facts(id).
-- The same files say how a material looks, which the list's pictures are tinted with.
--
-- The files, as the game reads them (read in the game's program):
--   * <CellData name=...> is a material with the game's own value for every property it
--     doesn't give. A _parent written on a CellData is not read (a few have one).
--   * <CellDataChild name=... _parent=...> starts as a copy of its parent and takes the
--     properties it gives; _inherit_reactions="1" gives it the parent's reactions too.
--   * <Reaction> and <ReqReaction> name what goes in and comes out, a material by its name or
--     any material with a [tag].
-- Two materials behave alike here when every property has the same value for both (after a
-- child has taken its parent's), apart from how they look, and the same reactions name them.
-- A property a material doesn't give has the game's own value (material_defaults.lua), so one
-- that gives exactly that value is alike with one that leaves it out (asked for in play). For
-- the few properties whose own value isn't known, giving it and leaving it out count as
-- different: this errs to "not alike". Numbers are compared as numbers ("1.0" is "1"), and
-- the tags whatever their order.
--
-- A material's colour in a flask (read in the game's program: what the game tints a flask's
-- picture with, and what GameGetPotionColorUint goes by): the color of its Graphics where
-- that is given and isn't 0, otherwise its wang_color; a child that gives no such color has
-- its parent's colour, whatever its own wang_color. Written "aarrggbb"; the flask's colour
-- has none of the first two.

-- How a material looks, and what says nothing of what it does: not compared.
local LOOKS = { color = true, gfx_glow = true, gfx_glow_color = true }
local LOOKS_INSIDE = { Graphics = true, ParticleEffect = true }
local NO_MATTER = { name = true, ui_name = true, wang_color = true, show_in_creative_mode = true, _parent = true, _inherit_reactions = true }

local function squeezed(text) return (string.gsub(string.gsub(text, "%s+", " "), "^ ?(.-) ?$", "%1")) end

-- The element that begins at or after pos: its start, tag, attributes, what is inside it, and
-- where the text goes on after it. Nil when there is none.
local function element(text, pos)
	local from, name_end, tag = string.find(text, "<([%a_][%w_]*)", pos)
	if not from then return nil end
	local open_end = string.find(text, ">", name_end + 1, true)
	if not open_end then return nil end
	local open = string.sub(text, name_end + 1, open_end - 1)
	local attrs = {}
	for key, value in string.gmatch(open, '([%w_]+)%s*=%s*"([^"]*)"') do attrs[key] = value end
	if string.sub(open, -1) == "/" then return from, tag, attrs, "", open_end + 1 end
	local close_from, close_end = string.find(text, "</" .. tag .. ">", open_end + 1, true)
	if not close_from then return from, tag, attrs, "", open_end + 1 end
	return from, tag, attrs, string.sub(text, open_end + 1, close_from - 1), close_end + 1
end

-- The elements directly inside a text: { tag, attrs, inside, text (all of it, spaces squeezed) }.
local function elements(text)
	local found, pos = {}, 1
	while true do
		local from, tag, attrs, inside, after = element(text, pos)
		if not from then return found end
		found[#found + 1] = { tag = tag, attrs = attrs, inside = inside, text = squeezed(string.sub(text, from, after - 1)) }
		pos = after
	end
end

-- A property's value as it is compared.
local function value_text(key, value)
	local number = tonumber(value)
	if number then return tostring(number) end
	if key == "tags" then
		local tags = {}
		for tag in string.gmatch(value, "%[[^%]]*%]") do tags[#tags + 1] = tag end
		table.sort(tags)
		return table.concat(tags, ",")
	end
	return value
end

-- A colour written "aarrggbb" as { red, green, blue }, each 0 to 1. Nil for text that isn't
-- such a number, and for 0.
local function colour(text)
	local n = text and string.match(text, "^%x+$") and tonumber(text, 16)
	if not n or n == 0 then return nil end
	n = n % 0x1000000
	return { math.floor(n / 0x10000) / 255, math.floor(n / 0x100) % 0x100 / 255, n % 0x100 / 255 }
end

local function sorted_pairs_text(t, skip)
	local parts = {}
	for key, value in pairs(t) do
		if not skip[key] then parts[#parts + 1] = key .. "=" .. value_text(key, value) end
	end
	table.sort(parts)
	return table.concat(parts, "\n")
end

local facts = nil   -- by material id: { behaviour, color, texture, type, tags }
local reacting = {}  -- the files' reactions: { ins, outs }, each a list of what the file names

-- What the files say a material is: "fire" and "gas" (its cell_type), "box" (cell_type solid:
-- the stuff of things that move as bodies), and of the rest (cell_type liquid, also where none
-- is given) "static" for one that stays where it is (liquid_static: rock), "powder" for one
-- that piles up (liquid_sand), else "liquid".
local function type_of(attrs)
	local cell = attrs.cell_type or "liquid"
	if cell == "fire" or cell == "gas" then return cell end
	if cell == "solid" then return "box" end
	if attrs.liquid_static == "1" then return "static" end
	return attrs.liquid_sand == "1" and "powder" or "liquid"
end

local function read()
	local materials, reactions, files = {}, {}, 0
	for _, file in ipairs(ModMaterialFilesGet and ModMaterialFilesGet() or {}) do
		local text = ModTextFileGetContent(file)
		if text and text ~= "" then
			files = files + 1
			text = string.gsub(text, "<!%-%-.-%-%->", "")
			local _, tag, _, inside = element(text, 1)
			for _, e in ipairs(elements(tag == "Materials" and inside or text)) do
				if (e.tag == "CellData" or e.tag == "CellDataChild") and e.attrs.name then
					-- (a material written again, by a later file, is the later one)
					materials[e.attrs.name] = { child = e.tag == "CellDataChild", attrs = e.attrs, inside = elements(e.inside) }
				elseif e.tag == "Reaction" or e.tag == "ReqReaction" then
					reactions[#reactions + 1] = e
				end
			end
		end
	end

	-- A material's properties and the elements inside it, a child's on top of its parent's.
	local resolved = {}
	local function resolve(id, depth)
		if resolved[id] then return resolved[id] end
		local m = materials[id]
		local r = { attrs = {}, inside = {} }
		local parent = m.child and m.attrs._parent
		if parent and materials[parent] and depth < 20 then
			local from = resolve(parent, depth + 1)
			for key, value in pairs(from.attrs) do r.attrs[key] = value end
			for tag, text in pairs(from.inside) do r.inside[tag] = text end
		end
		for key, value in pairs(m.attrs) do r.attrs[key] = value end
		for _, e in ipairs(m.inside) do r.inside[e.tag] = e.text end
		if depth == 0 then resolved[id] = r end
		return r
	end

	-- How a material looks: { color (in a flask), texture (the picture it is drawn with in the
	-- world, by its file) }, a child's from its parent's where it gives none.
	local function look(id, depth)
		local m = materials[id]
		local graphics = {}
		for _, e in ipairs(m.inside) do
			if e.tag == "Graphics" then graphics = e.attrs end
		end
		local parent = m.child and m.attrs._parent
		local from = nil
		if parent and materials[parent] and depth < 20 then from = look(parent, depth + 1) end
		local found = { color = colour(graphics.color), texture = graphics.texture_file }
		if from then
			found.color = found.color or from.color
			found.texture = found.texture or from.texture
		end
		found.color = found.color or colour(m.attrs.wang_color)
		return found
	end

	-- The reactions that name a material as something that goes in, the material written "@".
	local named = {}
	for _, e in ipairs(reactions) do
		local ins = {}
		for key, value in pairs(e.attrs) do
			if string.find(key, "^input_cell") and string.sub(value, 1, 1) ~= "[" then ins[value] = true end
		end
		for id in pairs(ins) do
			local parts = {}
			for key, value in pairs(e.attrs) do parts[#parts + 1] = key .. "=" .. (value == id and "@" or value) end
			table.sort(parts)
			named[id] = named[id] or {}
			table.insert(named[id], e.tag .. " " .. table.concat(parts, " ") .. " " .. squeezed(e.inside))
		end
	end
	-- (a list of them: its own, and its parent's where it has those)
	local function reactions_of(id, depth)
		local all = {}
		for i, text in ipairs(named[id] or {}) do all[i] = text end
		local m = materials[id]
		local parent = m and m.child and m.attrs._parent
		if parent and materials[parent] and depth < 20 then
			local from = reactions_of(parent, depth + 1)
			if m.attrs._inherit_reactions == "1" then
				for _, text in ipairs(from) do all[#all + 1] = text end
			elseif m.attrs._inherit_reactions == nil and #from > 0 then
				-- (not said: whether it has its parent's isn't known, so it is alike only with
				-- another child of that parent that doesn't say either)
				all[#all + 1] = "?" .. parent
			end
		end
		return all
	end

	local function reactions_text(id)
		local all = reactions_of(id, 0)
		table.sort(all)
		return table.concat(all, "\n")
	end

	local found, count = {}, 0
	for id in pairs(materials) do
		local r = resolve(id, 0)
		-- (what it doesn't give has the game's own value)
		local attrs = {}
		for key, value in pairs(PC.material_defaults) do attrs[key] = value end
		for key, value in pairs(r.attrs) do attrs[key] = value end
		local skip = {}
		for key in pairs(LOOKS) do skip[key] = true end
		for key in pairs(NO_MATTER) do skip[key] = true end
		local looks = look(id, 0)
		found[id] = {
			behaviour = sorted_pairs_text(attrs, skip) .. "\n--\n" .. sorted_pairs_text(r.inside, LOOKS_INSIDE) .. "\n--\n" .. reactions_text(id),
			color = looks.color, texture = looks.texture,
			type = type_of(r.attrs), tags = {},
		}
		for tag in string.gmatch(r.attrs.tags or "", "%[[^%]]*%]") do found[id].tags[tag] = true end
		count = count + 1
	end
	reacting = {}
	for _, e in ipairs(reactions) do
		local ins, outs = {}, {}
		for n = 1, 3 do
			ins[#ins + 1] = e.attrs["input_cell" .. n]
			outs[#outs + 1] = e.attrs["output_cell" .. n]
		end
		reacting[#reacting + 1] = { ins = ins, outs = outs }
	end
	PC.log("the game's material files read: " .. files .. " files, " .. count .. " materials, " .. #reactions .. " reactions")
	return found
end

-- What the files say of a material: { behaviour (a text: the same text for two materials that
-- behave alike), color (its colour in a flask, { red, green, blue }, each 0 to 1; nil when
-- the files give none), texture (the file of the picture it is drawn with in the world, or
-- nil) }. Nil for a material the files don't have. Read once, the first time it is
-- asked for.
function PC.material_facts(id)
	if not facts then facts = read() end
	return facts[id]
end

-- What the files' reactions can make of a set of materials (ids, a list) that the set hasn't:
-- their ids, by the alphabet. A flask runs the game's reactions among what it holds (read in
-- the game's files: its MaterialInventoryComponent has do_reactions; the pouch's hasn't), so
-- this is what a flask can come to hold that nothing takes up from the world: lava and water
-- are rock and steam. A reaction counts when the set, with what was made already, has a
-- material for each thing it names going in; one that needs air doesn't (a flask has none).
-- What goes in or comes out is a material's name, "[tag]" (any material with the tag) or
-- "[tag]_molten" (the material named so after one with the tag). A tag coming out that also
-- went in is the materials that went in; one that didn't is every material with it. That is
-- what the game's loader does (read in noita.exe, the build of 2025-02-27, at 0x703790: it
-- looks for a tag in what goes in and in what comes out, and makes one reaction for each
-- material with the tag, the tag replaced by that material everywhere; 0x7065c0 keeps every
-- one of them, leaving out only a reaction that is the same in everything). So whiskey and
-- lava, "[fire]" coming out, are 18 reactions, one for each fire and spark. How the game
-- chooses among the reactions of one pair wasn't read.
function PC.reaction_products(ids)
	if not facts then facts = read() end
	local has, made = {}, {}
	for _, id in ipairs(ids) do has[id] = true end
	-- the materials a name stands for: { [material] = the one it is named after }
	local function named(spec)
		local tag, rest = string.match(spec, "^(%[[^%]]*%])(.*)$")
		if not tag then return facts[spec] and { [spec] = spec } or {} end
		local found = {}
		for id, f in pairs(facts) do
			if f.tags[tag] and facts[id .. rest] then found[id .. rest] = id end
		end
		return found
	end
	local changed = true
	while changed do
		changed = false
		for _, r in ipairs(reacting) do
			local went, fits = {}, true
			for _, spec in ipairs(r.ins) do
				local any = false
				if spec ~= "air" then
					local tag = string.match(spec, "^(%[[^%]]*%])")
					for id, base in pairs(named(spec)) do
						if has[id] then
							any = true
							if tag then
								went[tag] = went[tag] or {}
								went[tag][base] = true
							end
						end
					end
				end
				fits = fits and any
			end
			if fits then
				for _, spec in ipairs(r.outs) do
					local tag, rest = string.match(spec, "^(%[[^%]]*%])(.*)$")
					local new = {}
					if tag and went[tag] then
						for base in pairs(went[tag]) do
							if facts[base .. rest] then new[base .. rest] = true end
						end
					elseif spec ~= "air" then
						for id in pairs(named(spec)) do new[id] = true end
					end
					for id in pairs(new) do
						if not has[id] then
							has[id] = true
							made[#made + 1] = id
							changed = true
						end
					end
				end
			end
		end
	end
	table.sort(made)
	return made
end
