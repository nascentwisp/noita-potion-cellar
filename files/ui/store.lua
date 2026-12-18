-- Potion Cellar: what the inventory holds, and storing it, on the pages that put items in it
-- (asked for in play: the panel covers the game's inventory, so these pages show it; a page
-- of its own for storing wasn't needed then): Mix Potions, Mix Powders, Retrieve Misc Items.
-- Their lines under the page names (the part of the panel between its title bar and its
-- options is the mod's own: files/ui/pages.lua) begin with this part (PC.carry):
--   Containers: (flask)  Potion Flask        how many empty ones the cellar has of each
--               (large)  2x                  container, with its picture at twice the list's
--                                            size and its name, also of the ones it has none
--                                            of, which are faded; on a next line, under the
--                                            first, where the panel's width hasn't room. While
--                                            the mouse is on a Store button below, in each
--                                            number in green how many more empty ones storing
--                                            would give, "3+1x" (also with everything
--                                            unlimited); while it is on what makes a new one
--                                            (a Mix page's), in red the one it takes, "3-1x"
--                                            (none with everything unlimited: none is taken).
--                                            On Mix Potions a press on another flask's cell
--                                            chooses what the new potion is made in
--   [ (picture) ] [ ... ] [ ... ] [ ... ]    [ Store All ]   (a Mix page's new flask)
--   [ Store Water ]                          a large square button for each of the inventory's
--   [ Potion (66% ]                          four slots for items, in their order, with its
--   [ Full)       ]                          item's picture and "Store" and the name the game
--                                            gives it while it is held (PC.game_item_name),
--                                            on as many lines as it takes; and, a little
--                                            apart, one that stores every item. A slot with
--                                            nothing in it is "Empty Slot": white on the one
--                                            a new item goes in (PC.target_slot), grey on the
--                                            others, which a click chooses (asked for in play:
--                                            choosing where a new item goes); while the mouse
--                                            is on what would give one, its picture is in that
--                                            slot, faded. All five are one size. A page's own
--                                            part goes on after Store All, a little apart, on
--                                            the same line while there is room (beside)
--
-- A large button is lit while the mouse is on it and it can be used, with the mod's own
-- tooltip of what its item holds (or has of its own) when there is any. Otherwise it is grey
-- with the game's tooltip that says why it can't be used: only that. A button that a click
-- on it has just greyed out doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one), as the Mix page's text button Reset (Part.button).

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

-- (the large buttons: twenty for each, from the first slot's to Store All: the inside, the
-- four edges, the picture's three, then the area for the mouse, up to ten squares)
W.ID.STORE_BUTTON = 2300

PC.part = {}
local Part = PC.part

-- A text button (the Mix page's Reset): { id, key (its name in PC.ui.store_clicked), label(),
-- can(player): true, or nil and why (nil for no tooltip), act(player) }.
function Part.button(gui, player, b, x, y, plain)
	local can, why = b.can(player)
	local label, hovered = b.label(), nil
	if can then
		local clicked
		clicked, hovered = W.button(gui, b.id, x, y, label, W.WHITE, plain)
		if clicked then
			b.act(player)
			PC.ui.store_clicked = b.key
			return
		end
		-- (plain text has no mouse on it as far as the game says: the note is kept meanwhile)
		if plain then return end
	else
		hovered = W.label(gui, x, y, label, W.DIM)
		if why and PC.ui.store_clicked ~= b.key then W.tooltip(gui, why) end
	end
	if PC.ui.store_clicked == b.key and not hovered then PC.ui.store_clicked = nil end
end

-- How many of a container the cellar has, as text in three parts: before the change, the
-- change (what storing would add, "+1", or making would take, "-1"; "" for none), and after
-- it ("3", "+1", "x": T.empty_count's {n}, {added}). With everything unlimited (PC.infinite)
-- the number is the sign for that.
local ADDED = { 0.45, 1, 0.45 }   -- the "+1"'s green
local TAKEN = { 1, 0.45, 0.45 }   -- the "-1"'s red
local MOST_ADDED = 4                -- (storing gives at most four: the inventory's item slots)
local function count_parts(kind, added)
	local n = PC.infinite() and T.infinite or tostring(PC.empties[kind])
	added = added or 0
	local plus = (added > 0 and PC.fill(T.empty_added, { n = added })) or (added < 0 and PC.fill(T.empty_taken, { n = -added })) or ""
	local at = string.find(T.empty_count, "{added}", 1, true)
	if not at then return PC.fill(T.empty_count, { n = n }), plus, "" end
	return PC.fill(string.sub(T.empty_count, 1, at - 1), { n = n }), plus, PC.fill(string.sub(T.empty_count, at + #"{added}"), { n = n })
end
local function count_width(gui, kind, added)
	local a, b, c = count_parts(kind, added)
	return W.text_width(gui, a) + W.text_width(gui, b) + W.text_width(gui, c)
end
-- Draws them one after another from x; the change in its green or red, the rest in color
-- (one text while nothing changes).
local function draw_count(gui, x, y, kind, added, color)
	local a, b, c = count_parts(kind, added)
	if b == "" then return W.text(gui, x, y, a .. c, color) end
	W.text(gui, x, y, a, color)
	x = x + W.text_width(gui, a)
	if b ~= "" then W.text(gui, x, y, b, added > 0 and ADDED or TAKEN); x = x + W.text_width(gui, b) end
	if c ~= "" then W.text(gui, x, y, c, color) end
end

-- Every container has a tooltip when it holds another amount than a flask (its name is in
-- its cell).
local function container_tip(kind)
	local same = PC.CAPACITY[kind] == PC.CAPACITY[PC.FILLED_AS[kind]]
	return { T.container[kind], same and "" or PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) }) }
end

-- The containers ---------------------------------------------------------------------------------
-- The label, then for each container a cell: its picture at twice the list's size, the padding,
-- and beside it its name and under that its number (with room for what storing would add, so
-- nothing moves when it is shown). Every cell is as wide as the widest; twice the padding
-- between two, and where the part hasn't room for the next one it goes on on a next line,
-- under the first, the padding between two lines. A container that holds another amount than
-- a flask has a tooltip saying so (its name is in its cell).
-- choose (Mix Potions: what the new potion is made in): { kinds (the ones it can be made
-- in, by name), chosen, pick(container) }. The chosen one is white, the others it can be
-- made in grey, lit while the mouse is on one there is an empty one of, which a press
-- chooses.
local BIG = 2                                   -- the pictures here: twice the list's
local CELL_PICTURE = 16 * BIG
-- (ten for each container, in PC.CONTAINERS' order: its outline's, its picture's, then its area)
W.ID.STORE_EMPTY = 2400
local CELL_ID = {}
for i, c in ipairs(PC.CONTAINERS) do CELL_ID[c] = W.ID.STORE_EMPTY + 10 * (i - 1) end
local function cell_layout(gui, kinds, w)
	local pad = PC.list.padding()
	local first = W.text_width(gui, T.empties) + pad
	local text_w = 0
	for _, kind in ipairs(kinds) do
		text_w = math.max(text_w, W.text_width(gui, T.container[kind]), count_width(gui, kind, MOST_ADDED))
	end
	local width = CELL_PICTURE + pad + text_w
	local places, at, line = {}, first, 0
	for i, kind in ipairs(kinds) do
		if i > 1 then
			if w and at + 2 * pad + width > w then line, at = line + 1, first else at = at + 2 * pad end
		end
		places[i] = { kind = kind, x = at, line = line, width = width }
		at = at + width
	end
	return places, line + 1, first + width
end
local function cells_height(gui, kinds, w)
	local _, lines = cell_layout(gui, kinds, w)
	return lines * (CELL_PICTURE + PC.list.padding()) - PC.list.padding()
end
-- (the name's letters and the number's, the padding between them, in the picture's middle)
local function cell_text_top()
	return math.floor((CELL_PICTURE - (2 * TEXT_INK + PC.list.padding())) / 2)
end
local function draw_cells(gui, kinds, x, y, w, adds, choose)
	local pad = PC.list.padding()
	local top = cell_text_top()
	W.text(gui, x, y + top - TEXT_TOP, T.empties, W.LABEL)
	for _, p in ipairs((cell_layout(gui, kinds, w))) do
		local kind, px, py = p.kind, x + p.x, y + p.line * (CELL_PICTURE + pad)
		local has = PC.has_empty(kind)
		local color = has and W.WHITE or W.DIM
		if choose and choose.kinds[kind] and kind ~= choose.chosen then
			color = W.DIM
			if has and W.mouse_in(px, py, p.width, CELL_PICTURE) then
				color = W.VIEW
				if PC.buttons.pressed then choose.pick(kind) end
			end
		end
		PC.list.draw_empty(gui, CELL_ID[kind], px, py, kind, nil, has and 1 or PC.list.UNOWNED_ALPHA, BIG)
		local tx = px + CELL_PICTURE + pad
		W.text(gui, tx, py + top - TEXT_TOP, T.container[kind], color)
		draw_count(gui, tx, py + top + TEXT_INK + pad - TEXT_TOP, kind, adds and adds[kind], color)
		local tip = container_tip(kind)
		W.hit_area(gui, CELL_ID[kind] + 2, px, py, p.width, CELL_PICTURE, W.z - 2, tip[2] ~= "" and tip or nil)
	end
end

-- The large Store buttons ---------------------------------------------------------------------------

local PICTURE = 16 * BIG                      -- the item's picture: twice the list's
local EDGE, LIT, BACK = W.PANEL_EDGE, W.VIEW, 0.1   -- as the Mix page's button
local UNUSABLE_ALPHA = PC.list.UNOWNED_ALPHA  -- the picture of an item that can't be stored
local PREVIEW_ALPHA = 0.5                     -- the picture of what would come into an empty slot

-- A title's lines in a width: its words, as many on a line as fit (a word wider than that
-- on a line of its own).
local function wrap(gui, text, width)
	local lines = {}
	for word in string.gmatch(text, "%S+") do
		local last = lines[#lines]
		if last and W.text_width(gui, last .. " " .. word) <= width then lines[#lines] = last .. " " .. word
		else lines[#lines + 1] = word end
	end
	return lines
end
local function line_pitch() return TEXT_INK + PC.list.padding() end
-- How tall a button's picture and title are, the padding between them (none for no picture).
local function content_h(lines, picture)
	local text_h = #lines > 0 and TEXT_INK + (#lines - 1) * line_pitch() or 0
	return (picture and PICTURE + PC.list.padding() or 0) + text_h
end

-- The five buttons as they are this frame: { key (its name in PC.ui.store_clicked), slot (an
-- item slot's, from 1), which (what PC.to_store takes), title, item (the carried item, or
-- nil) }.
local function buttons_now(player)
	local found = {}
	for slot, c in ipairs(player and PC.item_slots(player) or { false, false, false, false }) do
		local title = c and PC.fill(T.store_item, { name = c.held_name }) or T.empty_slot
		found[slot] = { key = "slot" .. slot, slot = slot, which = c and c.entity or nil, title = title, item = c or nil }
	end
	found[#found + 1] = { key = "every", which = "all", title = T.store_every }
	return found
end
-- The buttons' one size (they are square): the least at which each one's picture and title
-- fit inside, the padding around them, its title on as many lines as it takes. Each button's
-- title lines are kept in it (b.lines).
local function size_of(gui, found)
	local pad = PC.list.padding()
	local size = 2 * pad + PICTURE
	for _, b in ipairs(found) do
		for word in string.gmatch(b.title, "%S+") do size = math.max(size, W.text_width(gui, word) + 2 * pad) end
	end
	while true do
		local fits = true
		for _, b in ipairs(found) do
			b.lines = wrap(gui, b.title, size - 2 * pad)
			-- (an empty slot as if it had a picture: the size stays as items come and go, and
			-- there is room for the faded picture of what would come)
			if content_h(b.lines, b.key ~= "every") + 2 * pad > size then fits = false end
		end
		if fits then return size end
		size = size + 1
	end
end
-- Where each goes in a part w wide (nil: all on one line), and a page's own part after them
-- (beside: { w, h }, or nil): x from the part's left, line from 0; twice the padding between
-- two buttons, four times before Store All and before the page's part (a little apart: asked
-- for in play). Each line is as tall as the tallest thing on it, the padding between two.
-- Returns the lines' tops (from the first's, 0) and the height of them all; the page's part's
-- place is in beside (beside.x, beside.y).
local function place_buttons(found, size, w, beside)
	local pad, at, line = PC.list.padding(), 0, 0
	local heights = { 0 }
	local function put(thing, width, height, gap, first)
		if not first then
			if w and at + gap + width > w then
				line, at = line + 1, 0
				heights[line + 1] = 0
			else
				at = at + gap
			end
		end
		thing.x, thing.line = at, line
		heights[line + 1] = math.max(heights[line + 1], height)
		at = at + width
	end
	for i, b in ipairs(found) do put(b, size, size, (b.key == "every" and 4 or 2) * pad, i == 1) end
	if beside then put(beside, beside.w, beside.h, 4 * pad, false) end
	local tops, y = {}, 0
	for i, h in ipairs(heights) do
		tops[i] = y
		y = y + h + pad
	end
	for _, b in ipairs(found) do b.y = tops[b.line + 1] end
	if beside then beside.y = tops[beside.line + 1] end
	return tops, y - pad
end

-- How many more empty ones of each container a button's items would give.
local function adds_of(found)
	local adds = {}
	for _, c in ipairs(found or {}) do
		if c.kind ~= "misc" then adds[c.kind] = (adds[c.kind] or 0) + 1 end
	end
	return adds
end

-- look: "can" (white, the tan edges), "lit" (the mouse on it: the game's yellow), "grey".
-- preview(gui, id, x, y, alpha): draws the faded picture of what would come into an empty
-- slot, where an item's picture is.
local function draw_button(gui, b, id, x, y, size, look, preview)
	local pad = PC.list.padding()
	local z = W.z
	local line = (look == "grey" and W.DIM) or (look == "lit" and LIT) or EDGE
	W.rect(gui, id, x, y, size, size, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x, y, size, 1, 1, z, line)
	W.rect(gui, id + 2, x, y + size - 1, size, 1, 1, z, line)
	W.rect(gui, id + 3, x, y + 1, 1, size - 2, 1, z, line)
	W.rect(gui, id + 4, x + size - 1, y + 1, 1, size - 2, 1, z, line)
	local color = (look == "grey" and W.DIM) or (look == "lit" and LIT) or W.WHITE
	-- (the picture and the title in the button's middle: an empty slot's title and Store All's
	-- alone there, but for the picture of what would come)
	local c = b.item
	local picture = c ~= nil or preview ~= nil
	local top = y + math.floor((size - content_h(b.lines, picture)) / 2)
	if picture then
		local px = x + math.floor((size - PICTURE) / 2)
		if preview then
			preview(gui, id + 5, px, top, PREVIEW_ALPHA)
		elseif c.kind ~= "misc" then
			PC.list.draw_container(gui, id + 5, px, top, c.kind, c.contents, z - 1, look == "grey" and UNUSABLE_ALPHA or 1, BIG)
		elseif c.sprite then
			Part.sprite(gui, id + 5, px, top, c.sprite, look == "grey" and UNUSABLE_ALPHA or 1)
		end
		top = top + PICTURE + pad
	end
	for _, text in ipairs(b.lines) do
		W.text(gui, x + math.floor((size - W.text_width(gui, text)) / 2), top - TEXT_TOP, text, color, z - 1)
		top = top + line_pitch()
	end
end
-- An item's picture from the inventory at twice its size; one not 16 x 16 in the middle of
-- the square.
function Part.sprite(gui, id, x, y, sprite, alpha)
	local sw, sh = GuiGetImageDimensions(gui, sprite, BIG)
	W.image(gui, id, x + math.floor((PICTURE - (sw or PICTURE)) / 2), y + math.floor((PICTURE - (sh or PICTURE)) / 2), sprite, alpha, W.z - 1, nil, BIG)
end

-- The part ----------------------------------------------------------------------------------------
-- The containers' lines, twice the padding, and the buttons' lines (with a page's own part:
-- beside { w, h }): from the first one's top to the last one's bottom.
PC.carry = {}
local Carry = PC.carry

function Carry.height(gui, player, w, beside)
	local found = buttons_now(player)
	local _, h = place_buttons(found, size_of(gui, found), w, beside and { w = beside.w, h = beside.h })
	return cells_height(gui, PC.containers_shown(), w) + 2 * PC.list.padding() + h
end

function Carry.min_width(gui, player, beside)
	local _, _, w = cell_layout(gui, PC.containers_shown(), nil)
	return math.max(w, size_of(gui, buttons_now(player)), beside and beside.w or 0)
end

-- Where a page's own part goes (beside: { w, h }) when the part is drawn at x, y, w wide: its
-- left and top.
function Carry.beside_at(gui, player, x, y, w, beside)
	local found = buttons_now(player)
	local place = { w = beside.w, h = beside.h }
	place_buttons(found, size_of(gui, found), w, place)
	return x + place.x, y + cells_height(gui, PC.containers_shown(), w) + 2 * PC.list.padding() + place.y
end

-- x, y: the left and top of the containers' first line. more: { beside, taken (by container,
-- how many making would take), preview (as draw_button's), choose (as draw_cells') }, or nil.
function Carry.draw(gui, player, x, y, w, more)
	more = more or {}
	local pad = PC.list.padding()
	local kinds = PC.containers_shown()
	local found = buttons_now(player)
	local size = size_of(gui, found)
	place_buttons(found, size, w, more.beside and { w = more.beside.w, h = more.beside.h })
	local top = y + cells_height(gui, kinds, w) + 2 * pad
	local target = player and PC.target_slot(player)
	-- which button the mouse is on, and what it would store, before the containers are drawn
	-- with what that would add
	local on, changes = nil, nil
	for i, b in ipairs(found) do
		b.y = top + b.y
		if b.which then b.found, b.why = PC.to_store(player, b.which) end
		if W.mouse_in(x + b.x, b.y, size, size) then on = i end
	end
	local pressed = on and PC.buttons.pressed
	if on and found[on].found then changes = adds_of(found[on].found) end
	if more.taken then
		changes = changes or {}
		for kind, n in pairs(more.taken) do changes[kind] = (changes[kind] or 0) - n end
	end
	draw_cells(gui, kinds, x, y, w, changes, more.choose)
	for i, b in ipairs(found) do
		local id = W.ID.STORE_BUTTON + 20 * (i - 1)
		local can = b.found ~= nil
		local why = not can and b.why or nil
		-- (greyed out by a press on it: no tooltip until the mouse has moved off)
		if PC.ui.store_clicked == b.key then
			if on ~= i then PC.ui.store_clicked = nil else why = nil end
		end
		local look = (on == i and can and "lit") or (can and "can") or "grey"
		local preview = nil
		if b.slot and not b.item then
			-- an empty slot: the one a new item goes in white, with the faded picture of what
			-- would come; another lit under the mouse, and a press on it chooses it
			if target == b.slot - 1 then
				look, preview = "can", more.preview
			elseif target and on == i then
				look = "lit"
				if pressed then
					PC.chosen_slot = b.slot - 1
					PC.log("new items go in item slot " .. PC.chosen_slot)
				end
			end
		end
		draw_button(gui, b, id, x + b.x, b.y, size, look, preview)
		W.hit_area(gui, id + 10, x + b.x, b.y, size, size, W.z - 2, why and { why } or nil)
		-- what its item holds, in the mod's own tooltip (its lines aligned to the left)
		if on == i and can and b.item and not pressed then
			local state = PC.carried_state(b.item.entity)
			if state then
				local lines = {}
				for n, text in ipairs(state) do lines[n] = T.tip_indent .. text end
				PC.tooltip.show("store " .. b.item.entity, b.item.held_name, lines, { x = x + b.x, y = b.y, w = size, h = size })
			end
		end
	end
	if pressed and found[on].found then
		PC.store(player, found[on].which)
		PC.ui.store_clicked = found[on].key
	end
end

-- The Retrieve Misc Items page's lines: the part alone. While the mouse is on a line of the
-- list, its item's picture is in the slot it would go in, faded (the list is drawn after this:
-- it is the line it was on in the last frame, PC.ui.retrieve_on).
PC.retrieve_lines = {}
local Retrieve = PC.retrieve_lines
-- (they are laid out for the width the part was last drawn at, as the pages' names are:
-- files/ui/pages.lua)
local laid_w = nil
function Retrieve.height()
	laid_w = PC.ui.top_w
	return Carry.height(PC.gui_now, PC.player_now, laid_w)
end
function Retrieve.min_width(gui) return Carry.min_width(gui, PC.player_now) end
function Retrieve.draw(gui, player, x, y, w, plain)
	local g = PC.ui.retrieve_on
	local preview = g and g.sprite and function(gui, id, px, py, alpha) Part.sprite(gui, id, px, py, g.sprite, alpha) end or nil
	Carry.draw(gui, player, x, y, laid_w, { preview = preview })
end
