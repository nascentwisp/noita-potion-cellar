-- Potion Cellar: what the inventory holds, and storing it, on the pages that put items in it
-- (asked for in play: the panel covers the game's inventory, so these pages show it; a page
-- of its own for storing wasn't needed then): Mix Potions, Mix Powders, Retrieve Misc Items.
-- Their row under the list (the panel's bottom part is the mod's own: files/ui/pages.lua) has
-- this part (PC.carry), under the heading "ITEMS" (asked for in play: as the inventory has
-- over its own slots):
--   [box] [box] [box] [box]   a button for each of the inventory's four slots for items, in
--   Item  Empty Empty Empty   their order, drawn as the game draws an item slot, two and a
--   Slot  Slot  Slot  Slot    half times its size (asked for in play: room for "Selected"),
--                             with its item's picture in it, and under it "Item Slot", with
--                             the word "Store" over the picture while the mouse is on it
--                             (asked for in play: the name the game gives the item and what it
--                             holds are in its tooltip, "Potion Flask 66% Full", "Contains:",
--                             "Water 66%"); all the buttons one size, as tall as the slots'
--                             titles that take the most lines (one at the game's size),
--                             whatever the slots hold. A slot with nothing in it is "Empty
--                             Slot", grey; the one a new item goes in (PC.target_slot) has
--                             "Selected" inside its box (not while the faded picture of what
--                             would come is in it) and "Empty Slot" under it, in gold, and
--                             another has "Select" inside its box while the mouse is on it, in
--                             yellow (asked for in play), and a click on it chooses it (asked
--                             for in play: choosing where a new item goes); while the mouse is
--                             on what would give one, its picture is in that slot, faded. The
--                             slot's outer edge is gold for the slot a new item goes in and the
--                             game's yellow under the mouse (asked for in play: one shape and
--                             one kind of mark for both, as the containers' outlines are; the
--                             game's own picture for a slot under the mouse is of another
--                             shape), with the edge's dark marks kept (asked for in play). The slots are in one place on both Mix pages, and in the
--                             middle of their row on Retrieve Misc Items (asked for in play).
--                             (A button that stored every item was taken out, asked for in
--                             play.)
-- On a Mix page the part also draws, where the page puts it (files/ui/mix.lua: at the row's
-- left), how many empty ones the cellar has of each container the page makes in (Mix
-- Potions: the flask's kind, Mix Powders: the pouch), in a grid two wide and three down (asked
-- for in play: six places, one for each container there is), read across (the pouch alone on
-- Mix Powders in the middle of that room, asked for in play):
--   (flask) x 3  (jar) x 0     each its picture at twice the list's size and beside it its
--   (bottle) x 1 (...)         number, with no name (asked for in play: the name is in its
--                              tooltip), also of the ones it has none of, which are faded.
--                              While the mouse is on a Store button, each number has in green
--                              how many more empty ones storing would give, "x 3+1"; while it
--                              is on what makes a new one, in red the one it takes, "x 3-1"
--                              (also with everything unlimited, asked for in play: "x ∞-1"). On
--                              Mix Potions a press on another container chooses what the new
--                              potion is made in: the one it is made in is gold (its number and
--                              its picture's outline) while the cellar has one of it (asked for
--                              in play), the others it can be made in half dimmed and lit under
--                              the mouse, the ones the cellar has none of dimmed more; each has
--                              a tooltip, its name and whether a click chooses it (asked for in
--                              play)
-- While the mouse is on a Store button, the list's lines it would add to have in green how
-- much more (PC.ui.store_adds, read by files/ui/list.lua).
--
-- A Store button is lit while the mouse is on it and it can be used (its edge and its title
-- in the game's yellow), with the mod's own tooltip of what its item holds (or has of its own)
-- when there is any. Otherwise its title is grey with the mod's tooltip that says why it
-- can't be used: only that. Both tooltips are above the slot (asked for in play). A button that a
-- click on it has just greyed out doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one), as the Mix page's Mix button.

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

-- (the buttons: twenty for each, from the first slot's: the box, the picture's three, then the
-- area for the mouse, up to ten squares)
W.ID.STORE_BUTTON = 2300

PC.part = {}
local Part = PC.part

-- How many of a container the cellar has, as a number with its change (PC.list.changed): what
-- storing would add, "+1", or making would take, "-1". With everything unlimited
-- (PC.infinite) the number is the sign for that, and the change is still shown ("x ∞-1").
local List = PC.list
local MOST_ADDED = 1                -- (the room kept for a change's number: a button stores one item, "+1")
local function count_parts(kind, change, color)
	local n = PC.infinite() and T.infinite or tostring(PC.empties[kind])
	return List.changed(T.empty_count, { n = n }, { change or 0 }, color)
end
local function count_width(gui, kind, change) return List.changed_width(gui, count_parts(kind, change)) end

-- A container's tooltip: its name, then the lines under it: how much it holds when that isn't
-- what a flask holds, then, for one the game runs no reactions in (PC.NO_REACTIONS: the
-- cocktail and the pouch), that it doesn't, then last (on Mix Potions: whether a click chooses it), or nil.
local function container_tip(kind, last)
	local lines = {}
	if PC.CAPACITY[kind] ~= PC.CAPACITY[PC.FILLED_AS[kind]] then
		lines[#lines + 1] = PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) })
	end
	if PC.NO_REACTIONS[kind] then lines[#lines + 1] = T.container_no_reactions end
	if last then lines[#lines + 1] = last end
	return { T.container[kind], lines }
end

-- The containers ---------------------------------------------------------------------------------
-- A grid of cells, COLUMNS wide (three, in two rows: asked for in play), as many rows as the
-- six containers take, the padding between two each way; a cell is a container's picture at
-- twice the list's size, the padding, and its number (with room for what storing would add,
-- so nothing moves when it is shown), every cell of a column as wide as the column's widest
-- needs (not all the cells alike: the grid is then no wider than its numbers make it, and the
-- Mix button, right of it and the new flask, keeps its place at the screen's middle with ten
-- or more of one container). Above it a
-- heading, as the item slots have (asked for in play: FLASKS at the top left), which the
-- grid's room always has. choose (Mix Potions: what the new potion is made in): { chosen,
-- pick(container) }. A cell's tooltip is the mod's own, above the cell as an item slot's is
-- (the second row's over the first row then: above the first row it read as the first
-- row's, seen in play): the game's own went down from the cell, off the screen's bottom
-- with the cocktail's four lines (seen in play).
local BIG = 2                                   -- the pictures here: twice the list's
local CELL_PICTURE = 16 * BIG
local COLUMNS = 3
-- A heading: its letters in the grey of the game's WANDS, ITEMS and SPELLS, 1 right of what
-- it is over, the padding between their foot and that. Its height, with that padding.
local HEADING_IN = 1
local function heading_h() return TEXT_INK + PC.list.padding() end
local HALF_ALPHA = 0.65                         -- a container a click would choose: its picture
local HALF = { 0.8, 0.8, 0.8 }                  -- and its number, half dimmed
-- (ten for each container, in PC.CONTAINERS' order: its outline's, its picture's, then its area)
W.ID.STORE_EMPTY = 2400
local CELL_ID = {}
for i, c in ipairs(PC.CONTAINERS) do CELL_ID[c] = W.ID.STORE_EMPTY + 10 * (i - 1) end
-- The grid's columns ({ x from its left, w } each), and its width and height: laid out for
-- Mix Potions' containers, so that it is the same on both Mix pages.
local function grid(gui)
	local pad = PC.list.padding()
	local kinds = PC.containers_shown("flask")
	local cols = {}
	for i, kind in ipairs(kinds) do
		local c = (i - 1) % COLUMNS + 1
		cols[c] = cols[c] or { w = 0 }
		cols[c].w = math.max(cols[c].w, CELL_PICTURE + pad + count_width(gui, kind, MOST_ADDED))
	end
	local at = 0
	for c, col in ipairs(cols) do
		col.x = at + (c > 1 and pad or 0)
		at = col.x + col.w
	end
	local rows = math.ceil(#kinds / COLUMNS)
	return cols, at, heading_h() + rows * CELL_PICTURE + (rows - 1) * pad
end
function Part.grid_size(gui)
	local _, w, h = grid(gui)
	return w, h
end
local function draw_cells(gui, kinds, x, y, changes, choose, heading)
	local pad = PC.list.padding()
	local cols, gw, gh = grid(gui)
	-- (one alone, the pouch: in the middle of the grid's room, its picture and its number as
	-- they are with nothing to change, and no heading)
	if #kinds == 1 then
		local w = CELL_PICTURE + pad + count_width(gui, kinds[1], 0)
		x, y = x + math.floor((gw - w) / 2), y + math.floor((gh - CELL_PICTURE) / 2)
	else
		if heading then W.text(gui, x + HEADING_IN, y - TEXT_TOP, heading, W.LABEL, W.z - 1) end
		y = y + heading_h()
	end
	for i, kind in ipairs(kinds) do
		-- (the pouch alone: its own cell, as wide as it is drawn)
		local col = #kinds > 1 and cols[(i - 1) % COLUMNS + 1] or { x = 0, w = CELL_PICTURE + pad + count_width(gui, kind, MOST_ADDED) }
		local cell = col.w
		local px = x + col.x
		local py = y + math.floor((i - 1) / COLUMNS) * (CELL_PICTURE + pad)
		local has = PC.has_empty(kind)
		local color, alpha, outline = has and W.WHITE or W.DIM, has and 1 or PC.list.UNOWNED_ALPHA, nil
		local tip = container_tip(kind)
		if choose then
			-- (the one chosen, while there is one of it: with none, a new potion isn't made in it)
			if kind == choose.chosen and has then
				color, outline = W.GOLD, W.GOLD
				tip = container_tip(kind, T.container_selected)
			elseif has then
				color, alpha = HALF, HALF_ALPHA
				tip = container_tip(kind, T.container_select)
				if W.mouse_in(px, py, cell, CELL_PICTURE) then
					color, outline, alpha = W.VIEW, W.VIEW, 1
					if PC.buttons.pressed then PC.sound("select"); choose.pick(kind) end
				end
			else
				tip = container_tip(kind, T.container_none)
			end
		end
		PC.list.draw_empty(gui, CELL_ID[kind], px, py, kind, nil, alpha, BIG, outline)
		List.draw_changed(gui, px + CELL_PICTURE + pad, py + math.floor((CELL_PICTURE - TEXT_INK) / 2) - TEXT_TOP, count_parts(kind, changes and changes[kind], color))
		W.hit_area(gui, CELL_ID[kind] + 2, px, py, cell, CELL_PICTURE, W.z - 2)
		if W.mouse_in(px, py, cell, CELL_PICTURE) then
			PC.tooltip.show("container " .. kind, tip[1], tip[2], { x = px, y = py, w = cell, h = CELL_PICTURE, above = true })
		end
	end
end

-- The Store buttons ---------------------------------------------------------------------------------

local SLOT = "data/ui_gfx/inventory/full_inventory_box.png"               -- the game's item slot
-- (that picture's outer edge, in its own pixels: the top and bottom rows 1 and 18 from column
-- 2 to 17, the left and right columns 1 and 18 from row 2 to 17, the corners cut; in each the
-- pixels 5, 8, 11 and 14 are dark marks, as the inside is, and stay so: the edge is the five
-- runs between them)
local RUNS = { { 2, 3 }, { 6, 2 }, { 9, 2 }, { 12, 2 }, { 15, 3 } }
local RING = {}
for _, r in ipairs(RUNS) do
	RING[#RING + 1] = { r[1], 1, r[2], 1 }
	RING[#RING + 1] = { r[1], 18, r[2], 1 }
	RING[#RING + 1] = { 1, r[1], 1, r[2] }
	RING[#RING + 1] = { 18, r[1], 1, r[2] }
end
-- (the edges' widgets: twenty for each button, from the first slot's)
W.ID.STORE_RING = 2500
-- (that picture (20 x 20) at two and a half times its size, a little larger than the item
-- pictures in it, so that "Selected" has room inside the box: asked for in play; one of its
-- pixels is 15 of a 4K screen's)
local SLOT_SCALE = 2.5
local BOX = 20 * SLOT_SCALE
local PICTURE = 16 * BIG                      -- the item's picture: twice the list's
local EDGE, BACK = W.PANEL_EDGE, 0.1          -- a box button's edges, and its inside: white, this strong
local UNUSABLE_ALPHA = PC.list.UNOWNED_ALPHA  -- the picture of an item that can't be stored
local PREVIEW_ALPHA = 0.5                     -- the picture of what would come into an empty slot

-- A word wider than the width in pieces that fit: after each "+" (the game joins a potion's
-- materials with it), and where a piece is still too wide, letter by letter.
local function pieces(gui, word, width)
	local out = {}
	for part in string.gmatch(word, "[^+]+%+?") do
		local last = out[#out]
		if last and W.text_width(gui, last .. part) <= width then out[#out] = last .. part
		elseif W.text_width(gui, part) <= width then out[#out + 1] = part
		else
			for ch in string.gmatch(part, "[%z\1-\127\194-\244][\128-\191]*") do
				last = out[#out]
				if last and W.text_width(gui, last .. ch) <= width then out[#out] = last .. ch else out[#out + 1] = ch end
			end
		end
	end
	return out
end
-- A title's lines in a width: its words, as many on a line as fit (a word wider than that in
-- pieces, each on a line of its own).
local function wrap(gui, text, width)
	local lines = {}
	for word in string.gmatch(text, "%S+") do
		local last = lines[#lines]
		if last and W.text_width(gui, last .. " " .. word) <= width then lines[#lines] = last .. " " .. word
		elseif W.text_width(gui, word) <= width then lines[#lines + 1] = word
		else for _, piece in ipairs(pieces(gui, word, width)) do lines[#lines + 1] = piece end end
	end
	return lines
end
PC.part.wrap = wrap

local function line_pitch() return TEXT_INK + PC.list.padding() end
-- A button's width: its box, or its title where that is wider (asked for in play: the slots
-- close together), the box in its middle. (At the game's size the box, 50: "Empty Slot" is
-- 43 there.)
local function column(gui)
	local widest = BOX
	for _, title in ipairs({ T.item_slot, T.empty_slot }) do widest = math.max(widest, W.text_width(gui, title)) end
	return widest
end

-- The four buttons as they are this frame: { key (its name in PC.ui.store_clicked), slot (an
-- item slot's, from 1), which (what PC.to_store takes), title, item (the carried item, or
-- nil), selected (the one a new item goes in) }.
local function buttons_now(player)
	local found = {}
	local target = player and PC.target_slot(player)
	for slot, c in ipairs(player and PC.item_slots(player) or { false, false, false, false }) do
		local title = c and T.item_slot or T.empty_slot
		found[slot] = { key = "slot" .. slot, slot = slot, which = c and c.entity or nil, title = title, item = c or nil, selected = not c and target == slot - 1 }
	end
	return found
end
-- The buttons' one height: the box, the padding, and the lines of the slots' titles that
-- take the most, whatever the slots hold (asked for in play: nothing under the buttons
-- moves; at the game's size one line: the item's name is in the tooltip, also asked for in
-- play). Each button's title lines are kept in it (b.lines).
local function title_lines(gui)
	local most = 1
	for _, title in ipairs({ T.item_slot, T.empty_slot }) do most = math.max(most, #wrap(gui, title, column(gui))) end
	return most
end
local function lay_out(gui, found)
	local most = title_lines(gui)
	for _, b in ipairs(found) do
		b.lines = wrap(gui, b.title, column(gui))
	end
	return BOX + PC.list.padding() + TEXT_INK + (most - 1) * line_pitch()
end
-- Where each goes in a part w wide (nil: all on one line): x from the part's left, line from 0;
-- the padding between two buttons. Each line is as tall as a button, the padding between two.
-- Returns the height of them all and the width of the widest line.
local function place_buttons(gui, found, height, w)
	local pad, at, line, widest = PC.list.padding(), 0, 0, 0
	local COLUMN = column(gui)
	for i, b in ipairs(found) do
		local gap = pad
		if i > 1 then
			if w and at + gap + COLUMN > w then line, at = line + 1, 0 else at = at + gap end
		end
		b.x, b.line = at, line
		b.y = line * (height + pad)
		at = at + COLUMN
		widest = math.max(widest, at)
	end
	return (line + 1) * height + line * pad, widest
end

-- How many more empty ones of each container a button's items would give.
local function adds_of(found)
	local adds = {}
	for _, c in ipairs(found or {}) do
		if c.kind ~= "misc" then adds[c.kind] = (adds[c.kind] or 0) + 1 end
	end
	return adds
end
-- And how much more of each material and of each kept item's line (PC.ui.store_adds).
local function adds_listed(found)
	local adds = { materials = {}, items = {} }
	for _, c in ipairs(found) do
		if c.kind ~= "misc" then
			for id, n in pairs(c.contents) do adds.materials[id] = (adds.materials[id] or 0) + n end
		else
			for _, key in ipairs({ c.key, c.family and PC.family_key(c.family) }) do
				if key then adds.items[key] = (adds.items[key] or 0) + 1 end
			end
		end
	end
	return adds
end

-- A button drawn as a box (Reset Mixture on the Mix pages): its inside, its four edges (id + 1 to
-- + 4), in the tan of the panel's border, the game's yellow while lit, grey while it can't be
-- used. look: "can", "lit", "grey". Returns the colour for its text.
function Part.box(gui, id, x, y, w, h, look)
	local z = W.z
	local line = (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or EDGE
	W.rect(gui, id, x, y, w, h, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x, y, w, 1, 1, z, line)
	W.rect(gui, id + 2, x, y + h - 1, w, 1, 1, z, line)
	W.rect(gui, id + 3, x, y + 1, 1, h - 2, 1, z, line)
	W.rect(gui, id + 4, x + w - 1, y + 1, 1, h - 2, 1, z, line)
	return (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or W.WHITE
end

-- An item's picture from the inventory, as large as fits a square size wide (at most scale
-- times its own size), in the square's middle.
local function item_sprite(gui, id, x, y, sprite, alpha, size, scale)
	local sw, sh = GuiGetImageDimensions(gui, sprite, 1)
	sw, sh = sw or 16, sh or 16
	scale = math.min(scale, size / math.max(sw, sh, 1))
	W.image(gui, id, x + math.floor((size - sw * scale) / 2), y + math.floor((size - sh * scale) / 2), sprite, alpha, W.z - 1, nil, scale)
end
function Part.sprite(gui, id, x, y, sprite, alpha) item_sprite(gui, id, x, y, sprite, alpha, PICTURE, BIG) end
-- A carried item's picture, size wide: a flask or a pouch as the list draws one, filled.
local function item_picture(gui, id, x, y, c, alpha, size, scale)
	if c.kind ~= "misc" then
		PC.list.draw_container(gui, id, x, y, c.kind, c.contents, W.z - 1, alpha, scale)
	elseif c.sprite then
		item_sprite(gui, id, x, y, c.sprite, alpha, size, scale)
	end
end

-- look: "can" (white), "lit" (the mouse on it: the game's yellow), "chosen" (the slot a new
-- item goes in: gold), "grey". An empty slot that is lit is one a click would choose. The two
-- marked have the slot's outer edge in their colour (W.ID.STORE_RING, as id is from
-- W.ID.STORE_BUTTON). preview(gui, id, x, y,
-- alpha): draws the faded picture of what would come into an empty slot, where an item's
-- picture is.
local function draw_button(gui, b, id, x, y, look, preview)
	local pad = PC.list.padding()
	local COLUMN = column(gui)
	local z = W.z
	local bx = x + math.floor((COLUMN - BOX) / 2)
	W.image(gui, id, bx, y, SLOT, 1, z + 1, nil, SLOT_SCALE)
	local ring = (look == "lit" and W.VIEW) or (look == "chosen" and W.GOLD) or nil
	if ring then
		local ring_id = W.ID.STORE_RING + (id - W.ID.STORE_BUTTON)
		for k, r in ipairs(RING) do W.rect(gui, ring_id + k - 1, bx + r[1] * SLOT_SCALE, y + r[2] * SLOT_SCALE, r[3] * SLOT_SCALE, r[4] * SLOT_SCALE, 1, z, ring) end
	end
	local px, py = bx + math.floor((BOX - PICTURE) / 2), y + math.floor((BOX - PICTURE) / 2)
	local faded = look == "grey" and UNUSABLE_ALPHA or 1
	if preview then
		preview(gui, id + 5, px, py, PREVIEW_ALPHA)
	elseif b.item then
		item_picture(gui, id + 5, px, py, b.item, faded, PICTURE, BIG)
	end
	local color = (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or (look == "chosen" and W.GOLD) or W.WHITE
	-- (the slot a new item goes in: "Selected" inside its box, asked for in play, so that the
	-- titles under the boxes are short; not while the picture of what would come is there,
	-- also asked for in play)
	-- (a slot with an item, the mouse on it: "Store" over its picture, asked for in play)
	local inside = (b.selected and not preview and T.selected_slot) or (b.slot and not b.item and look == "lit" and T.select_slot)
		or (b.item and look == "lit" and T.store_slot) or nil
	if inside then
		W.text(gui, bx + math.floor((BOX - W.text_width(gui, inside)) / 2), y + math.floor((BOX - TEXT_INK) / 2) - TEXT_TOP, inside, b.selected and W.GOLD or W.VIEW, z - 2)
	end
	local top = y + BOX + pad
	for _, text in ipairs(b.lines) do
		W.text(gui, x + math.floor((COLUMN - W.text_width(gui, text)) / 2), top - TEXT_TOP, text, color, z - 1)
		top = top + line_pitch()
	end
end

-- The part ----------------------------------------------------------------------------------------
-- The buttons' lines.
PC.carry = {}
local Carry = PC.carry

local function containers(kind) return kind and PC.containers_shown(kind) or {} end

-- Above the slots, a heading as the inventory has over its own (asked for in play): 1 right
-- of the first slot's box, as the game's is of its first item slot (measured in a
-- screenshot); heading_h, above.

-- The buttons' height in a part w wide (nil: on one line), with the heading.
function Carry.height(gui, player, w)
	local found = buttons_now(player)
	return heading_h() + (place_buttons(gui, found, lay_out(gui, found), w))
end

-- The least width, and the width it takes with nothing on a next line.
function Carry.min_width(gui, player) return column(gui) end
function Carry.full_width(gui, player)
	local found = buttons_now(player)
	local _, buttons = place_buttons(gui, found, lay_out(gui, found), nil)
	return buttons
end

-- x, y: the left and top of the heading over the buttons' first line. more: { kind (a Mix page's: the
-- containers shown), cells ({ x, y }: where their grid goes), taken (by container, how many
-- making would take), preview (as draw_button's), choose (as draw_cells') }, or nil.
function Carry.draw(gui, player, x, y, w, more)
	more = more or {}
	local found = buttons_now(player)
	local height = lay_out(gui, found)
	local COLUMN = column(gui)
	place_buttons(gui, found, height, w)
	W.text(gui, x + math.floor((COLUMN - BOX) / 2) + HEADING_IN, y - TEXT_TOP, T.items_heading, W.LABEL, W.z - 1)
	y = y + heading_h()
	local target = player and PC.target_slot(player)
	-- which button the mouse is on, and what it would store, before the containers and the
	-- list are drawn with what that would add
	local on, changes = nil, nil
	for i, b in ipairs(found) do
		b.y = y + b.y
		b.h = height
		if b.which then b.found, b.why = PC.to_store(player, b.which) end
		if W.mouse_in(x + b.x, b.y, COLUMN, b.h) then on = i end
	end
	local pressed = on and PC.buttons.pressed
	if on and found[on].found then
		changes = adds_of(found[on].found)
		PC.ui.store_adds = adds_listed(found[on].found)
	end
	if more.taken then
		changes = changes or {}
		for kind, n in pairs(more.taken) do changes[kind] = (changes[kind] or 0) - n end
	end
	local kinds = containers(more.kind)
	if #kinds > 0 and more.cells then draw_cells(gui, kinds, more.cells.x, more.cells.y, changes, more.choose, more.kind == "flask" and T.flasks_heading or nil) end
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
			-- an empty slot: the one a new item goes in gold, with the faded picture of what
			-- would come; another lit under the mouse, and a press on it chooses it
			if target == b.slot - 1 then
				look, preview = "chosen", more.preview
			elseif target and on == i then
				look = "lit"
				if pressed then
					PC.sound("select")
					PC.chosen_slot = b.slot - 1
					PC.log("new items go in item slot " .. PC.chosen_slot)
				end
			end
		end
		draw_button(gui, b, id, x + b.x, b.y, look, preview)
		W.hit_area(gui, id + 10, x + b.x, b.y, COLUMN, b.h, W.z - 2, nil)
		if why and on == i then PC.tooltip.show("store why " .. b.key, why, nil, { x = x + b.x, y = b.y, w = COLUMN, h = b.h, above = true }) end
		-- what its item is and holds, in the mod's own tooltip (its lines aligned to the left;
		-- asked for in play): a flask or a pouch "Potion Flask 66% Full", "Contains:" and its
		-- materials; any other item its name and what it has of its own
		if on == i and can and b.item and not pressed then
			local c = b.item
			local state = PC.carried_state(c.entity)
			local title, lines = c.held_name, {}
			if c.kind ~= "misc" then
				local full = PC.carried_fullness(c.entity)
				title = T.container[c.kind] or c.held_name
				if full then
					title = PC.fill(T.store_tip_full, { container = title, percent = full })
					lines[1] = T.store_tip_contains
				else
					state = { PC.text.item.state.empty }
				end
			end
			for _, text in ipairs(state or {}) do lines[#lines + 1] = T.tip_indent .. text end
			if title then PC.tooltip.show("store " .. c.entity, title, lines, { x = x + b.x, y = b.y, w = COLUMN, h = b.h, above = true }) end
		end
	end
	if pressed and found[on].found then
		PC.store(player, found[on].which)
		-- (the amounts have it now: the next frame's list isn't to show it as still to come)
		PC.ui.store_adds = nil
		PC.ui.store_clicked = found[on].key
	end
end

-- The Retrieve Misc Items page's lines: the slots alone, in the middle of the part across
-- (asked for in play) and as high as they are on the Mix pages (PC.part_layout:
-- files/ui/mix.lua), the part as tall as it is there. While the mouse is on a line of the list, its item's picture
-- is in the slot it would go in, faded (the list is drawn before this: it is the line it was
-- on in this frame or the last, PC.ui.retrieve_on).
PC.retrieve_lines = {}
local Retrieve = PC.retrieve_lines
-- (they are laid out for the width the part was last drawn at, as the pages' names are:
-- files/ui/pages.lua)
local laid_w = nil
function Retrieve.height()
	laid_w = PC.ui.part_w
	return PC.part_layout(PC.gui_now, PC.player_now, laid_w).height
end
function Retrieve.min_width(gui) return PC.part_min_width(gui, PC.player_now) end
function Retrieve.draw(gui, player, x, y, w, plain)
	local L = PC.part_layout(gui, player, laid_w, PC.screen_middle(gui) - x)
	local g = PC.ui.retrieve_on
	local preview = g and g.sprite and function(gui, id, px, py, alpha) Part.sprite(gui, id, px, py, g.sprite, alpha) end or nil
	local sx = L.slots.w < w and math.floor((w - L.slots.w) / 2) or L.slots.x
	Carry.draw(gui, player, x + sx, y + L.slots.y, L.slots.w, { preview = preview })
end
