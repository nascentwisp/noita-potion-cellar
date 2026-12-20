-- Potion Cellar: what the cellar holds: how much of each material, and how many empty flasks
-- and pouches. No entity is read or changed here (files/items.lua does that).
--
-- An amount is in the game's own measure: a flask holds 1000, a pouch 1500. It is kept by the
-- material's id, so every line of the list that stands for a material reads the one value.
-- A flask or a pouch that is stored is taken whole: what it holds is added to the amounts, and
-- the flask or pouch itself is one more of the empty ones.
-- To take some out again, the player picks how much of each substance goes into one new
-- flask (the lines with a flask: liquids and gases) and into one new pouch (the lines with a
-- pouch: powders), by dragging on a substance's line on a Mix page: PC.picked. What is
-- picked stays as it is after a flask or pouch is made of it, for another of the same, until
-- it is reset (asked for in play). It is kept by material id as the amounts are, and in the
-- order the materials were added (PC.pick_order): the page shows the new flask filling up in
-- layers, the first added at the bottom (asked for in play).
-- All of it is saved with the run, in three of the run's values.
-- (The stored items that aren't flasks or pouches are kept as themselves: files/items.lua.)

local AMOUNTS_KEY, EMPTIES_KEY, PICKED_KEY = PC.kit.run .. "amounts", PC.kit.run .. "empties", PC.kit.run .. "picked"

PC.HOLDS = { flask = 1000, pouch = 1500 }   -- what the game's flask and pouch hold
PC.amounts = {}                             -- by material id; only the ones there is some of
PC.empties = { flask = 0, pouch = 0, jar = 0, bottle = 0, alchemist = 0, cocktail = 0 }
-- The containers there are empty ones of, in the order they are saved and shown, and what
-- each is filled as. Beside the flask and the pouch, the game's other flasks (asked for in
-- play: each is kept with the empty flasks and pouches, shown with them also while there is
-- none, and can be chosen for a new potion in place of the flask while there is one):
--   jar        the flask with another glass and name
--   bottle     the beer bottle the game makes at midsummer
--   alchemist  the flask an alchemist throws
--   cocktail   the one a fire Hiisi throws
PC.CONTAINERS = { "flask", "pouch", "jar", "bottle", "alchemist", "cocktail" }
PC.FILLED_AS = { flask = "flask", pouch = "pouch", jar = "flask", bottle = "flask", alchemist = "flask", cocktail = "flask" }
-- The ones the run's value has no number for while the cellar has none (they were added
-- after the flask and the pouch).
PC.RARE = { jar = true, bottle = true, alchemist = true, cocktail = true }
-- What each holds (its MaterialSuckerComponent's barrel_size in the game's files), and so the
-- most a new one takes. The game makes an alchemist's flask holding 1000, twice what it holds
-- (its 200%): a new one here still takes 500, as one that was poured out would (chosen in
-- play); all that a stored one held is added to the amounts.
PC.CAPACITY = { flask = 1000, pouch = 1500, jar = 1000, bottle = 1000, alchemist = 500, cocktail = 401 }
-- The containers in which the game runs no reactions among what they hold: the cocktail and
-- the pouch (the game's potion.xml switches reactions on, do_reactions, and the jar, the beer
-- bottle and the alchemist's flask are built on it; the cocktail's own file and the pouch's,
-- powder_stash.xml, aren't and haven't it; the cocktail seen in play too). Their tooltips say
-- so (asked for in play).
PC.NO_REACTIONS = { cocktail = true, pouch = true }

-- Everything unlimited (asked for in play: a mod setting, "Infinite Cellar"). While it is on
-- the cellar has every substance, every container and every item of the game's without end:
-- nothing that is made or given is taken from what it holds. What it really holds is kept as
-- it is all the while, still grows by what is stored, and is what the cellar has again once
-- the setting is off.
-- Switched off (asked for in play: it was for trying things out): the menu has no such line
-- (settings.lua's INFINITE_SETTING, the same switch) and a value kept from before is not read.
-- The code and its tests are kept (tests/infinite.lua switches it on; tests/infinite_off.lua
-- checks it is off).
PC.INFINITE_SETTING = false
function PC.infinite() return PC.INFINITE_SETTING and PC.setting("infinite") == true end

-- The containers to show the count of: of one kind of filling (kind: "flask" or "pouch") or
-- of all (nil), also the ones the cellar has none of (asked for in play: the rare ones were
-- shown only while there was one).
function PC.containers_shown(kind)
	local shown = {}
	for _, c in ipairs(PC.CONTAINERS) do
		if not kind or PC.FILLED_AS[c] == kind then shown[#shown + 1] = c end
	end
	return shown
end
-- Whether the cellar has an empty one of a container.
function PC.has_empty(c) return PC.infinite() or PC.empties[c] > 0 end

-- The container a new one of a kind is made in: the one chosen on its Mix page (at first the
-- kind's own, the flask, the pouch). When the cellar has no empty one of it left, the next one
-- it has, in the Mix page's order from it and round, is chosen in its place (asked for in
-- play: running out of flasks left the button grey until another was chosen); with none of
-- any, the kind's own. The choice is for the session: it isn't saved.
PC.chosen_container = {}
function PC.container_for(kind)
	local c = PC.chosen_container[kind]
	if not (c and PC.FILLED_AS[c] == kind) then c = kind end
	if PC.has_empty(c) then return c end
	local shown, at = PC.containers_shown(kind), 1
	for i, s in ipairs(shown) do if s == c then at = i end end
	for k = 1, #shown - 1 do
		local n = shown[(at - 1 + k) % #shown + 1]
		if PC.has_empty(n) then
			PC.chosen_container[kind] = n
			PC.fit_picked(kind, n)
			PC.log("no empty " .. c .. " left: a new " .. kind .. " is made in: " .. n)
			return n
		end
	end
	return kind
end
-- What the numbers of a kind are of: one flask, one pouch (PC.HOLDS), whatever container is
-- chosen (asked for in play: choosing the alchemist's flask changed every number; now 50% of a
-- flask fills one).
function PC.holds(kind) return PC.HOLDS[kind] end
-- What a new one of a kind holds: on that kind's Mix page, what the container chosen there
-- holds; anywhere else what the kind's own does.
function PC.room(kind)
	if PC.view().pick == kind then return PC.CAPACITY[PC.container_for(kind)] end
	return PC.HOLDS[kind]
end
PC.picked = { flask = {}, pouch = {} }     -- for one new flask, and one new pouch: by material id, how much
PC.pick_order = { flask = {}, pouch = {} } -- and those materials in the order they were added

-- Keeps the order in step with what is picked: a material no longer picked leaves it, one
-- newly picked is added at its end (several at once: by their ids).
local function settle_order(kind)
	local picked, kept, has = PC.picked[kind], {}, {}
	for _, id in ipairs(PC.pick_order[kind]) do
		if picked[id] and not has[id] then
			kept[#kept + 1] = id
			has[id] = true
		end
	end
	local new = {}
	for id in pairs(picked) do
		if not has[id] then new[#new + 1] = id end
	end
	table.sort(new)
	for _, id in ipairs(new) do kept[#kept + 1] = id end
	PC.pick_order[kind] = kept
end

-- Reads what the run has saved ("water=658;oil=300" and "3,1": flasks, pouches; "3,1,2" with
-- two jars, and so on in PC.CONTAINERS' order up to the last there is one of). What is picked
-- is read as far as it can still be made: not a material the game no longer has (a mod that
-- added it switched off since; what the cellar holds of it is kept, and no line shows it), and,
-- unless everything is unlimited, no more than the cellar holds (PC.settle_picked: the setting
-- may have been switched off since the run was saved).
function PC.load_cellar()
	PC.amounts = {}
	for id, n in string.gmatch(GlobalsGetValue(AMOUNTS_KEY, ""), "([^=;]+)=([%d%.]+)") do
		n = tonumber(n)
		if n and n > 0 then PC.amounts[id] = n end
	end
	local counts = {}
	for n in string.gmatch(GlobalsGetValue(EMPTIES_KEY, ""), "%d+") do counts[#counts + 1] = tonumber(n) end
	PC.empties = {}
	for i, c in ipairs(PC.CONTAINERS) do PC.empties[c] = counts[i] or 0 end
	-- ("flask:water=500;flask:oil=200;pouch:sand=300": each kind's in the order they were added)
	PC.picked, PC.pick_order = { flask = {}, pouch = {} }, { flask = {}, pouch = {} }
	for kind, id, n in string.gmatch(GlobalsGetValue(PICKED_KEY, ""), "(%a+):([^=;]+)=([%d%.]+)") do
		n = tonumber(n)
		if PC.picked[kind] and n and n > 0 and not PC.picked[kind][id] and CellFactory_GetType(id) >= 0 then
			PC.picked[kind][id] = n
			table.insert(PC.pick_order[kind], id)
		end
	end
	PC.settle_picked()
	-- (what the cellar holds has a line, also what neither the game's lists nor its reactions
	-- give)
	for id in pairs(PC.amounts) do PC.substance_know(id) end
	local kinds = 0
	for _ in pairs(PC.amounts) do kinds = kinds + 1 end
	local others = 0
	for c in pairs(PC.RARE) do others = others + PC.empties[c] end
	PC.log("the cellar holds " .. kinds .. " materials, " .. PC.empties.flask .. " empty flasks, " .. PC.empties.pouch .. " empty pouches and " .. others .. " other empty containers")
end

function PC.save_cellar()
	local parts = {}
	for id, n in pairs(PC.amounts) do parts[#parts + 1] = id .. "=" .. tostring(n) end
	table.sort(parts)
	PC.set_run_value(AMOUNTS_KEY, table.concat(parts, ";"))
	-- (the rare ones at the end are written only while there is one)
	local last = #PC.CONTAINERS
	while PC.RARE[PC.CONTAINERS[last]] and PC.empties[PC.CONTAINERS[last]] == 0 do last = last - 1 end
	local counts = {}
	for i = 1, last do counts[i] = tostring(PC.empties[PC.CONTAINERS[i]]) end
	PC.set_run_value(EMPTIES_KEY, table.concat(counts, ","))
	parts = {}
	for _, kind in ipairs({ "flask", "pouch" }) do
		settle_order(kind)
		for _, id in ipairs(PC.pick_order[kind]) do parts[#parts + 1] = kind .. ":" .. id .. "=" .. tostring(PC.picked[kind][id]) end
	end
	PC.set_run_value(PICKED_KEY, table.concat(parts, ";"))
end

-- More of a material; one more empty container (kind: one of PC.CONTAINERS).
function PC.add_amount(id, n)
	if n > 0 then PC.amounts[id] = (PC.amounts[id] or 0) + n end
end
function PC.add_empty(kind) PC.empties[kind] = PC.empties[kind] + 1 end

-- How much there is of a line's substance (s: one of PC.substances_shown's): of all the
-- materials the line stands for. That is what the cellar really holds; PC.owned says
-- whether it has some, which with everything unlimited it has of every one.
function PC.amount(s)
	local n = 0
	for _, id in ipairs(s.ids) do n = n + (PC.amounts[id] or 0) end
	return n
end
function PC.owned(s) return PC.infinite() or PC.amount(s) > 0 end

-- How full that is, as the game says it of a flask: of what one flask holds (one pouch, for a
-- line with a pouch), in hundredths rounded up (so 1 for the least there can be; over 100
-- for more than one flask's worth).
function PC.percent_of(amount, kind) return math.ceil(amount * 100 / PC.holds(kind)) end
function PC.percent(s) return PC.percent_of(PC.amount(s), s.icon) end

-- Picking -------------------------------------------------------------------------------------

-- How much is picked of a line's substance (for a new flask, or a new pouch: as its picture
-- is), and of everything for a new one of a kind ("flask" or "pouch").
function PC.picked_of(s)
	local n, picked = 0, PC.picked[s.icon]
	for _, id in ipairs(s.ids) do n = n + (picked[id] or 0) end
	return n
end
function PC.picked_total(kind)
	local n = 0
	for _, amount in pairs(PC.picked[kind]) do n = n + amount end
	return n
end
-- What is picked for a new one of a kind, in the order it was added: { { id, amount }, ... }.
function PC.picked_list(kind)
	settle_order(kind)
	local list = {}
	for i, id in ipairs(PC.pick_order[kind]) do list[i] = { id = id, amount = PC.picked[kind][id] } end
	return list
end

-- The most that can be picked of a line's substance: what there is of it, and no more than
-- what the other lines leave of one flask (or pouch): all that is picked goes into one.
-- (With everything unlimited: what the other lines leave.)
function PC.pick_max(s)
	local others = PC.picked_total(s.icon) - PC.picked_of(s)
	return math.max(0, math.min(PC.infinite() and math.huge or PC.amount(s), PC.room(s.icon) - others))
end

-- Picks that much of a line's substance (no more than PC.pick_max). A line that stands for
-- several materials gives of them in their order, the plain one first, each as much as there
-- is of it (with everything unlimited: all of it of the first).
function PC.set_picked(s, amount)
	local left, picked = math.max(0, math.min(amount, PC.pick_max(s))), PC.picked[s.icon]
	local infinite = PC.infinite()
	for _, id in ipairs(s.ids) do
		local n = math.min(left, infinite and left or (PC.amounts[id] or 0))
		picked[id] = n > 0 and n or nil
		left = left - n
	end
	settle_order(s.icon)
end

-- Nothing is picked for a new one of that kind any more.
function PC.reset_picked(kind) PC.picked[kind], PC.pick_order[kind] = {}, {} end

-- What is picked for a new one of a kind, cut to what a container holds, the last added
-- first.
function PC.fit_picked(kind, container)
	local room = PC.CAPACITY[container]
	for _, p in ipairs(PC.picked_list(kind)) do
		local n = math.min(p.amount, room)
		PC.picked[kind][p.id] = n > 0 and n or nil
		room = room - n
	end
	settle_order(kind)
end
-- A press on a container of a Mix page: a new one of the kind is made in it from now on, and
-- what is picked is cut to what it holds.
function PC.choose_container(kind, container)
	if PC.FILLED_AS[container] ~= kind or PC.container_for(kind) == container then return end
	PC.chosen_container[kind] = container
	PC.fit_picked(kind, PC.container_for(kind))
	PC.log("a new " .. kind .. " is made in: " .. PC.container_for(kind))
end

-- After the amounts have changed (a flask was made): each material keeps what was picked of
-- it, as far as there is still that much (with everything unlimited: all of it).
function PC.settle_picked()
	if PC.infinite() then return end
	for _, kind in ipairs({ "flask", "pouch" }) do
		local picked = PC.picked[kind]
		local ids = {}
		for id in pairs(picked) do ids[#ids + 1] = id end
		for _, id in ipairs(ids) do
			local keep = math.min(picked[id], PC.amounts[id] or 0)
			picked[id] = keep > 0 and keep or nil
		end
		settle_order(kind)
	end
end

-- Less of a material (it went into a new flask or pouch); one empty flask or pouch fewer.
function PC.take_amount(id, n)
	local left = (PC.amounts[id] or 0) - n
	PC.amounts[id] = left > 0 and left or nil
end
function PC.take_empty(kind) PC.empties[kind] = math.max(0, PC.empties[kind] - 1) end

-- Each frame: when everything was unlimited and no longer is, what is picked is cut to what
-- the cellar really holds (the setting is changed in the mod settings, while the game is
-- paused: this is the first frame after).
local was_infinite = nil
function PC.infinite_frame()
	local now = PC.infinite()
	if was_infinite ~= nil and now ~= was_infinite then
		PC.log("everything unlimited: " .. (now and "on" or "off (the cellar holds what it really holds again)"))
		if not now then
			PC.settle_picked()
			PC.save_cellar()
		end
	end
	was_infinite = now
end
