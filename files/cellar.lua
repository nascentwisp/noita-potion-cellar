-- Potion Cellar: what the cellar holds: how much of each material, and how many empty flasks
-- and pouches. No entity is read or changed here (files/items.lua does that).
--
-- An amount is in the game's own measure: a flask holds 1000, a pouch 1500. It is kept by the
-- material's id, so every line of the list that stands for a material reads the one value.
-- A flask or a pouch that is stored is taken whole: what it holds is added to the amounts, and
-- the flask or pouch itself is one more of the empty ones.
-- To take some out again, the player picks how much of each substance goes into one new
-- container, by dragging on a substance's line on the Mix Potions page: PC.picked. It is
-- one mixture of any of the materials, for whatever container is chosen (asked for in play:
-- there was one for a new flask, of the liquids and gases, and one for a new pouch, of the
-- powders, each on a page of its own). What is picked stays as it is after a container is
-- made of it, for another of the same, until it is reset (asked for in play). It is kept by
-- material id as the amounts are, and in the order the materials were added (PC.pick_order):
-- the page shows the new container filling up in layers, the first added at the bottom
-- (asked for in play).
-- All of it is saved with the run, in three of the run's values.
-- (The stored items that aren't flasks or pouches are kept as themselves: files/items.lua.)

local AMOUNTS_KEY, EMPTIES_KEY, PICKED_KEY = PC.kit.run .. "amounts", PC.kit.run .. "empties", PC.kit.run .. "picked"

-- What every number in the panel is of: one flask's worth (asked for in play: one measure for
-- every material now that any of them goes in any container, so a full pouch of sand is 150%).
PC.MEASURE = 1000
PC.amounts = {}                             -- by material id; only the ones there is some of
PC.empties = { flask = 0, pouch = 0, jar = 0, bottle = 0, alchemist = 0, cocktail = 0 }
-- The containers there are empty ones of, in the order they are saved. Beside the flask and
-- the pouch, the game's other flasks (asked for in play: each is kept with the empty flasks
-- and pouches, shown with them also while there is none, and can be chosen for a new mixture
-- in place of the flask while there is one):
--   jar        the flask with another glass and name
--   bottle     the beer bottle the game makes at midsummer
--   alchemist  the flask an alchemist throws
--   cocktail   the one a fire Hiisi throws
PC.CONTAINERS = { "flask", "pouch", "jar", "bottle", "alchemist", "cocktail" }
-- The same on the Mix page, in its grid's order, read across (asked for in play: the flask,
-- the pouch, the alchemist's flask, the jar, the beer bottle, the cocktail). A new mixture can be made in any of them. (Any
-- material goes in any of them here, the pouch too: the game's pouch takes up powders only,
-- and what it does with a liquid put in it is to be seen in play.)
PC.MIX_CONTAINERS = { "flask", "pouch", "alchemist", "jar", "bottle", "cocktail" }
-- Each one's file in the game, for its line on Browse Collection: the tooltip names it as an
-- item's line names its file, so that it can be looked up (asked for in play)
PC.CONTAINER_FILES = {
	flask = "data/entities/items/pickup/potion.xml",
	pouch = "data/entities/items/pickup/powder_stash.xml",
	jar = "data/entities/items/pickup/jar.xml",
	bottle = "data/entities/items/easter/beer_bottle.xml",
	alchemist = "data/entities/items/pickup/potion_aggressive.xml",
	cocktail = "data/entities/projectiles/cocktail.xml",
}
-- The ones the run's value has no number for while the cellar has none (they were added
-- after the flask and the pouch).
PC.RARE = { jar = true, bottle = true, alchemist = true, cocktail = true }
-- What each holds (its MaterialSuckerComponent's barrel_size in the game's files), and so the
-- most a new one takes. The game makes an alchemist's flask holding 1000, twice what it holds
-- (its 200%): a new one here still takes 500, as one that was poured out would (chosen in
-- play); all that a stored one held is added to the amounts.
PC.CAPACITY = { flask = 1000, pouch = 1500, jar = 1000, bottle = 1000, alchemist = 500, cocktail = 401 }
-- The containers in which the game runs no reactions among what they hold: the cocktail, the
-- pouch and the beer bottle (the game's potion.xml switches reactions on, do_reactions, and
-- the jar and the alchemist's flask are built on it; the cocktail's own file, the pouch's,
-- powder_stash.xml, and the beer bottle's, easter/beer_bottle.xml, aren't and haven't it;
-- the cocktail seen in play too). Their tooltips say so (asked for in play).
PC.NO_REACTIONS = { cocktail = true, pouch = true, bottle = true }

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

-- The containers the Mix page shows the count of, also the ones the cellar has none of (asked
-- for in play: the rare ones were shown only while there was one).
function PC.containers_shown() return PC.MIX_CONTAINERS end
-- Whether the cellar has an empty one of a container.
function PC.has_empty(c) return PC.infinite() or PC.empties[c] > 0 end

-- The container a new mixture is made in: the one chosen on the Mix page (at first the
-- flask). When the cellar has no empty one of it left, the next one it has, in the Mix page's
-- order from it and round, is chosen in its place (asked for in play: running out of flasks
-- left the button grey until another was chosen), the pouch only when the cellar has none of
-- the flasks either (it is the one that isn't a flask: with jars run out, the flask is next,
-- not the pouch before it); with none of any, it stays. The choice is for the session: it
-- isn't saved.
PC.chosen_container = nil
function PC.container()
	local c = PC.chosen_container or "flask"
	if PC.has_empty(c) then return c end
	local shown, at = PC.containers_shown(), 1
	for i, s in ipairs(shown) do if s == c then at = i end end
	local next_one = nil
	for k = 1, #shown - 1 do
		local n = shown[(at - 1 + k) % #shown + 1]
		if PC.has_empty(n) and (not next_one or next_one == "pouch") then next_one = n end
	end
	if not next_one then return c end
	PC.chosen_container = next_one
	PC.fit_picked(next_one)
	PC.log("no empty " .. c .. " left: a new mixture is made in: " .. next_one)
	return next_one
end
-- What a new mixture can hold: what the container chosen holds. (The numbers are of a flask
-- whatever is chosen, PC.MEASURE, asked for in play: choosing the alchemist's flask changed
-- every number; now 50% of a flask fills one, and 150% a pouch.)
function PC.room() return PC.CAPACITY[PC.container()] end
PC.picked = {}       -- for one new container: by material id, how much
PC.pick_order = {}   -- and those materials in the order they were added

-- Keeps the order in step with what is picked: a material no longer picked leaves it, one
-- newly picked is added at its end (several at once: by their ids).
local function settle_order()
	local picked, kept, has = PC.picked, {}, {}
	for _, id in ipairs(PC.pick_order) do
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
	PC.pick_order = kept
end

-- Reads what the run has saved ("water=658;oil=300" and "3,1": flasks, pouches; "3,1,2" with
-- two jars, and so on in PC.CONTAINERS' order up to the last there is one of). What is picked
-- is read as far as it can still be made: not a material the game no longer has (a mod that
-- added it switched off since; what the cellar holds of it is kept, and no line shows it), and,
-- unless everything is unlimited, no more than the cellar holds (PC.settle_picked: the setting
-- may have been switched off since the run was saved), and no more in all than the container
-- chosen holds (the choice isn't saved: a mixture picked for a pouch is cut to a flask's).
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
	-- ("water=500;oil=200;sand=300": in the order they were added. Up to 1.0.0 there were two
	-- mixtures, "flask:water=500;flask:oil=200;pouch:sand=300": such a value is read as one,
	-- the flask's first)
	PC.picked, PC.pick_order = {}, {}
	for entry in string.gmatch(GlobalsGetValue(PICKED_KEY, ""), "[^;]+") do
		local id, n = string.match(entry, "^([^=]+)=([%d%.]+)$")
		if id then id = string.gsub(string.gsub(id, "^flask:", ""), "^pouch:", "") end
		n = tonumber(n)
		if id and n and n > 0 and not PC.picked[id] and CellFactory_GetType(id) >= 0 then
			PC.picked[id] = n
			table.insert(PC.pick_order, id)
		end
	end
	PC.settle_picked()
	PC.fit_picked(PC.container())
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
	settle_order()
	for _, id in ipairs(PC.pick_order) do parts[#parts + 1] = id .. "=" .. tostring(PC.picked[id]) end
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

-- How full that is, as the game says it of a flask: of what one flask holds (PC.MEASURE, for
-- a powder too), in hundredths rounded up (so 1 for the least there can be; over 100 for more
-- than one flask's worth).
function PC.percent_of(amount) return math.ceil(amount * 100 / PC.MEASURE) end
function PC.percent(s) return PC.percent_of(PC.amount(s)) end

-- The numbers shown for the parts of one mixture: the hundredths of base that each of the
-- amounts is, made to add up to the hundredths all of them are together, rounded up as every
-- number is (asked for in play: the parts of a full flask read 100 together, where each
-- rounded up on its own could read 101). Each is rounded down, and one more is given to the
-- parts that lost most by it (of two that lost the same, the first) until they add up. A
-- part there is some of is never 0 (asked for in play: 0% looks like none of it): it is 1
-- at least, and what that adds is taken from the parts that are most over, the largest;
-- where there is nothing to take it from (parts too small to be the whole's hundredths
-- together) they stay 1 each and add up to more.
function PC.shares(amounts, base)
	local out, exact, total, sum = {}, {}, 0, 0
	for i, a in ipairs(amounts) do
		total = total + a
		exact[i] = a * 100 / base
		out[i] = a > 0 and math.max(1, math.floor(exact[i])) or 0
		sum = sum + out[i]
	end
	local whole = math.ceil(total * 100 / base)
	while sum < whole do
		local best
		for i = 1, #out do
			if out[i] > 0 and (not best or exact[i] - out[i] > exact[best] - out[best]) then best = i end
		end
		if not best then break end
		out[best], sum = out[best] + 1, sum + 1
	end
	while sum > whole do
		local best
		for i = 1, #out do
			if out[i] > 1 and (not best or out[i] - exact[i] > out[best] - exact[best]) then best = i end
		end
		if not best then break end
		out[best], sum = out[best] - 1, sum - 1
	end
	return out
end

-- Picking -------------------------------------------------------------------------------------

-- How much is picked of a line's substance for the new mixture, and of everything.
function PC.picked_of(s)
	local n = 0
	for _, id in ipairs(s.ids) do n = n + (PC.picked[id] or 0) end
	return n
end
function PC.picked_total()
	local n = 0
	for _, amount in pairs(PC.picked) do n = n + amount end
	return n
end
-- What is picked, in the order it was added: { { id, amount }, ... }.
function PC.picked_list()
	settle_order()
	local list = {}
	for i, id in ipairs(PC.pick_order) do list[i] = { id = id, amount = PC.picked[id] } end
	return list
end

-- What is picked, as the numbers shown for it: by material id, its share of base in
-- hundredths, the shares adding up to all that is picked (PC.shares).
function PC.picked_shares(base)
	local list, amounts, by_id = PC.picked_list(), {}, {}
	for i, p in ipairs(list) do amounts[i] = p.amount end
	for i, n in ipairs(PC.shares(amounts, base)) do by_id[list[i].id] = n end
	return by_id
end

-- The most that can be picked of a line's substance: what there is of it, and no more than
-- what the other lines leave of the container chosen: all that is picked goes into one.
-- (With everything unlimited: what the other lines leave.)
function PC.pick_max(s)
	local others = PC.picked_total() - PC.picked_of(s)
	return math.max(0, math.min(PC.infinite() and math.huge or PC.amount(s), PC.room() - others))
end

-- Picks that much of a line's substance (no more than PC.pick_max). A line that stands for
-- several materials gives of them in their order, the plain one first, each as much as there
-- is of it (with everything unlimited: all of it of the first).
function PC.set_picked(s, amount)
	local left, picked = math.max(0, math.min(amount, PC.pick_max(s))), PC.picked
	local infinite = PC.infinite()
	for _, id in ipairs(s.ids) do
		local n = math.min(left, infinite and left or (PC.amounts[id] or 0))
		picked[id] = n > 0 and n or nil
		left = left - n
	end
	settle_order()
end

-- Nothing is picked any more.
function PC.reset_picked() PC.picked, PC.pick_order = {}, {} end

-- What is picked, cut to what a container holds, the last added first.
function PC.fit_picked(container)
	local room = PC.CAPACITY[container]
	for _, p in ipairs(PC.picked_list()) do
		local n = math.min(p.amount, room)
		PC.picked[p.id] = n > 0 and n or nil
		room = room - n
	end
	settle_order()
end
-- A press on a container of the Mix page: a new mixture is made in it from now on, and what
-- is picked is cut to what it holds.
function PC.choose_container(container)
	if not PC.CAPACITY[container] or PC.container() == container then return end
	PC.chosen_container = container
	PC.fit_picked(PC.container())
	PC.log("a new mixture is made in: " .. PC.container())
end

-- After the amounts have changed (a container was made): each material keeps what was picked
-- of it, as far as there is still that much (with everything unlimited: all of it).
function PC.settle_picked()
	if PC.infinite() then return end
	local picked = PC.picked
	local ids = {}
	for id in pairs(picked) do ids[#ids + 1] = id end
	for _, id in ipairs(ids) do
		local keep = math.min(picked[id], PC.amounts[id] or 0)
		picked[id] = keep > 0 and keep or nil
	end
	settle_order()
end

-- Less of a material (it went into a new container); one empty container fewer.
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
