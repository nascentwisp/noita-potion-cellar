-- Potion Cellar: what the inventory holds, and storing it, on the pages that put items in it
-- (asked for in play: the panel covers the game's inventory, so these pages show it; a page
-- of its own for storing wasn't needed then): Mix Potions, Mix Powders, Retrieve Misc Items.
-- Their lines under the page names (the part of the panel between its title bar and its
-- options is the mod's own: files/ui/pages.lua) begin with this part (PC.carry):
--   [box] [box] [box] [box]   [ooo o ]  a button for each of the inventory's four slots for
--   Store Empty Empty Empty   [Store ]  items, in their order, drawn as the game draws an item
--   Item  Slot  Slot  Slot    [ All  ]  slot, twice its size, with its item's picture in it,
--                                       and under it "Store Item" (asked for in play: the
--                                       name the game gives the item and what it holds are in
--                                       its tooltip, "Potion Flask 66% Full", "Contains:",
--                                       "Water 66%"); all the buttons one size, as tall as the
--                                       slots' titles that take the most lines (one at the
--                                       game's size), whatever the slots hold; and, a little apart,
--                                       one that stores every item, a box button (asked for in
--                                       play: not like a fifth slot) with the four items'
--                                       pictures in a row at the list's size. A slot with
--                                       nothing in it is "Empty Slot", grey; the one a new
--                                       item goes in (PC.target_slot) has "Selected" inside
--                                       its box and "Empty Slot" under it, in gold (asked for
--                                       in play), and a click on another chooses it
--                                       (asked for in play: choosing where a new item goes);
--                                       while the mouse is on what would give one, its picture
--                                       is in that slot, faded. The slots are in one place on
--                                       every page (a Mix page's new flask is right of this
--                                       part: files/ui/mix.lua)
--     (flask) Potion Flask (jar) Jar    on a Mix page, under them, the padding apart, from
--             3x               0x       the first slot's box (asked for in play): how many
--                                       empty ones the cellar has of each container the page
--                                       makes in (Mix Potions: the flask's kind, Mix
--                                       Powders: the pouch),
--                                       with its picture at twice the list's size and its name,
--                                       each as wide as it needs, also of the ones it has none
--                                       of, which are faded; on a next line where the part's
--                                       width hasn't room. While
--                                       the mouse is on a Store button, each number has in
--                                       green how many more empty ones storing would give,
--                                       "3+1x"; while it is on what makes a new one, in red
--                                       the one it takes, "3-1x" (also with everything
--                                       unlimited, asked for in play: "∞-1x"). On Mix Potions
--                                       a press on another container chooses what the new
--                                       potion is made in: the one it is made in is gold (its
--                                       name and its picture's outline) while the cellar has
--                                       one of it (asked for in play), the others it can be
--                                       made in half dimmed and lit under the mouse, the ones
--                                       the cellar has none of dimmed more; each has a
--                                       tooltip, its name and whether a click chooses it
--                                       (asked for in play)
-- While the mouse is on a Store button, the list's lines it would add to have in green how
-- much more (PC.ui.store_adds, read by files/ui/list.lua).
--
-- A Store button is lit while the mouse is on it and it can be used (the game's own picture
-- for an item slot under the mouse, its title in the game's yellow), with the mod's own
-- tooltip of what its item holds (or has of its own) when there is any. Otherwise its title
-- is grey with the game's tooltip that says why it can't be used: only that. A button that a
-- click on it has just greyed out doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one), as the Mix page's Mix button.

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

-- (the buttons: twenty for each, from the first slot's to Store All: the box, the picture's
-- three, then the area for the mouse, up to ten squares; Store All's four small pictures,
-- three for each)
W.ID.STORE_BUTTON, W.ID.STORE_ALL_PICTURES = 2300, 2470

PC.part = {}
local Part = PC.part

-- How many of a container the cellar has, as a number with its change (PC.list.changed): what
-- storing would add, "+1", or making would take, "-1". With everything unlimited
-- (PC.infinite) the number is the sign for that, and the change is still shown ("∞-1x").
local List = PC.list
local MOST_ADDED = 4                -- (storing gives at most four: the inventory's item slots)
local function count_parts(kind, change, color)
	local n = PC.infinite() and T.infinite or tostring(PC.empties[kind])
	return List.changed(T.empty_count, { n = n }, { change or 0 }, color)
end
local function count_width(gui, kind, change) return List.changed_width(gui, count_parts(kind, change)) end

-- A container's tooltip: its name, then how much it holds when that isn't what a flask holds,
-- then last (on Mix Potions: whether a click chooses it), or nil. The second part is "" for
-- nothing.
local function container_tip(kind, last)
	local lines = {}
	if PC.CAPACITY[kind] ~= PC.CAPACITY[PC.FILLED_AS[kind]] then
		lines[#lines + 1] = PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) })
	end
	if last then lines[#lines + 1] = last end
	return { T.container[kind], table.concat(lines, "\n") }
end

-- The containers ---------------------------------------------------------------------------------
-- For each container a cell: its picture at twice the list's size, the padding, and beside it
-- its name and under that its number (with room for what storing would add, so nothing moves
-- when it is shown), as wide as those need; twice the padding between two, and where the part
-- hasn't room for the next one it goes on on a next line, the padding between two lines.
-- choose (Mix Potions: what the new potion is made in): { chosen, pick(container) }.
local BIG = 2                                   -- the pictures here: twice the list's
local CELL_PICTURE = 16 * BIG
local HALF_ALPHA = 0.65                         -- a container a click would choose: its picture
local HALF = { 0.8, 0.8, 0.8 }                  -- and its name, half dimmed
-- (ten for each container, in PC.CONTAINERS' order: its outline's, its picture's, then its area)
W.ID.STORE_EMPTY = 2400
local CELL_ID = {}
for i, c in ipairs(PC.CONTAINERS) do CELL_ID[c] = W.ID.STORE_EMPTY + 10 * (i - 1) end
-- Returns the cells' places, how many lines they take, and the widest line's width.
local function cell_layout(gui, kinds, w)
	local pad = PC.list.padding()
	local places, at, line, widest = {}, 0, 0, 0
	for i, kind in ipairs(kinds) do
		local width = CELL_PICTURE + pad + math.max(W.text_width(gui, T.container[kind]), count_width(gui, kind, MOST_ADDED))
		if i > 1 then
			-- (the padding between two: their pictures have room of their own at their sides)
			if w and at + pad + width > w then line, at = line + 1, 0 else at = at + pad end
		end
		places[i] = { kind = kind, x = at, line = line, width = width }
		at = at + width
		widest = math.max(widest, at)
	end
	return places, #kinds > 0 and line + 1 or 0, widest
end
local function cells_height(gui, kinds, w)
	local _, lines = cell_layout(gui, kinds, w)
	if lines == 0 then return 0 end
	return lines * (CELL_PICTURE + PC.list.padding()) - PC.list.padding()
end
-- (the name's letters and the number's, the padding between them, in the picture's middle)
local function cell_text_top()
	return math.floor((CELL_PICTURE - (2 * TEXT_INK + PC.list.padding())) / 2)
end
local function draw_cells(gui, kinds, x, y, w, changes, choose)
	local pad = PC.list.padding()
	local top = cell_text_top()
	for _, p in ipairs((cell_layout(gui, kinds, w))) do
		local kind, px, py = p.kind, x + p.x, y + p.line * (CELL_PICTURE + pad)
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
				if W.mouse_in(px, py, p.width, CELL_PICTURE) then
					color, outline, alpha = W.VIEW, W.VIEW, 1
					if PC.buttons.pressed then choose.pick(kind) end
				end
			else
				tip = container_tip(kind, T.container_none)
			end
		end
		PC.list.draw_empty(gui, CELL_ID[kind], px, py, kind, nil, alpha, BIG, outline)
		local tx = px + CELL_PICTURE + pad
		W.text(gui, tx, py + top - TEXT_TOP, T.container[kind], color)
		List.draw_changed(gui, tx, py + top + TEXT_INK + pad - TEXT_TOP, count_parts(kind, changes and changes[kind], color))
		W.hit_area(gui, CELL_ID[kind] + 2, px, py, p.width, CELL_PICTURE, W.z - 2, (choose or tip[2] ~= "") and tip or nil)
	end
end

-- The Store buttons ---------------------------------------------------------------------------------

local SLOT = "data/ui_gfx/inventory/full_inventory_box.png"               -- the game's item slot
local SLOT_LIT = "data/ui_gfx/inventory/full_inventory_box_highlight.png" -- and under the mouse
local BOX = 20 * BIG                          -- that picture (20 x 20), twice its size
local PICTURE = 16 * BIG                      -- the item's picture: twice the list's
local COLUMN = 2 * BOX                        -- a button's width: its box in its middle, its title wrapped to it
local SMALL = 16                              -- Store All's pictures of the items: the list's size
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

-- The five buttons as they are this frame: { key (its name in PC.ui.store_clicked), slot (an
-- item slot's, from 1), which (what PC.to_store takes), title, item (the carried item, or
-- nil); Store All's items (by slot) }.
local function buttons_now(player)
	local found, items = {}, {}
	local target = player and PC.target_slot(player)
	for slot, c in ipairs(player and PC.item_slots(player) or { false, false, false, false }) do
		local title = c and T.store_item or T.empty_slot
		found[slot] = { key = "slot" .. slot, slot = slot, which = c and c.entity or nil, title = title, item = c or nil, selected = not c and target == slot - 1 }
		items[slot] = c or nil
	end
	found[#found + 1] = { key = "every", which = "all", title = T.store_every, items = items }
	return found
end
-- The buttons' one height: the box, the padding, and the lines of the slots' titles that
-- take the most, whatever the slots hold (asked for in play: nothing under the buttons
-- moves; at the game's size one line: the item's name is in the tooltip, also asked for in
-- play). Each button's title lines are kept in it (b.lines).
local function title_lines(gui)
	local most = 1
	for _, title in ipairs({ T.store_item, T.empty_slot }) do most = math.max(most, #wrap(gui, title, COLUMN)) end
	return most
end
local function lay_out(gui, found)
	local most = title_lines(gui)
	for _, b in ipairs(found) do
		b.lines = b.items and { b.title } or wrap(gui, b.title, COLUMN)
	end
	return BOX + PC.list.padding() + TEXT_INK + (most - 1) * line_pitch()
end
-- Where each goes in a part w wide (nil: all on one line): x from the part's left, line from 0;
-- the padding between two buttons, four times that before Store All (a little apart: asked for
-- in play). Each line is as tall as a button, the padding between two. Returns the height of
-- them all and the width of the widest line.
local function place_buttons(found, height, w)
	local pad, at, line, widest = PC.list.padding(), 0, 0, 0
	for i, b in ipairs(found) do
		local gap = (b.key == "every" and 4 or 1) * pad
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

-- A button drawn as a box (Store All, the Mix page's two): its inside, its four edges (id + 1 to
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
-- item goes in: gold), "grey". preview(gui, id, x, y, alpha): draws the faded picture of what
-- would come into an empty slot, where an item's picture is.
local function draw_button(gui, b, id, x, y, look, preview)
	local pad = PC.list.padding()
	local z = W.z
	if b.items then
		-- Store All: a box button as wide as a button and as tall as a box (asked for in play: not
		-- an item slot), the four items' pictures in a row, its name under them
		local color = Part.box(gui, id, x, y, COLUMN, BOX, look == "chosen" and "can" or look)
		local faded = look == "grey" and UNUSABLE_ALPHA or 1
		local top = y + math.floor((BOX - (SMALL + pad + TEXT_INK)) / 2)
		local left = x + math.floor((COLUMN - 4 * SMALL) / 2)
		for slot = 1, 4 do
			local c = b.items[slot]
			if c then item_picture(gui, W.ID.STORE_ALL_PICTURES + 3 * (slot - 1), left + (slot - 1) * SMALL, top, c, (c.fixed or c.other_mod) and UNUSABLE_ALPHA or faded, SMALL, 1) end
		end
		for _, text in ipairs(b.lines) do
			W.text(gui, x + math.floor((COLUMN - W.text_width(gui, text)) / 2), top + SMALL + pad - TEXT_TOP, text, color, z - 1)
		end
		return
	end
	local bx = x + math.floor((COLUMN - BOX) / 2)
	W.image(gui, id, bx, y, (look == "lit" or look == "chosen") and SLOT_LIT or SLOT, 1, z + 1, nil, BIG)
	local px, py = bx + math.floor((BOX - PICTURE) / 2), y + math.floor((BOX - PICTURE) / 2)
	local faded = look == "grey" and UNUSABLE_ALPHA or 1
	if preview then
		preview(gui, id + 5, px, py, PREVIEW_ALPHA)
	elseif b.item then
		item_picture(gui, id + 5, px, py, b.item, faded, PICTURE, BIG)
	end
	local color = (look == "grey" and W.DIM) or (look == "lit" and W.VIEW) or (look == "chosen" and W.GOLD) or W.WHITE
	-- (the slot a new item goes in: "Selected" inside its box, in front of what would come
	-- there; asked for in play, so that the titles under the boxes are short)
	if b.selected then
		W.text(gui, bx + math.floor((BOX - W.text_width(gui, T.selected_slot)) / 2), y + math.floor((BOX - TEXT_INK) / 2) - TEXT_TOP, T.selected_slot, W.GOLD, z - 2)
	end
	local top = y + BOX + pad
	for _, text in ipairs(b.lines) do
		W.text(gui, x + math.floor((COLUMN - W.text_width(gui, text)) / 2), top - TEXT_TOP, text, color, z - 1)
		top = top + line_pitch()
	end
end

-- The part ----------------------------------------------------------------------------------------
-- The buttons' lines, then on a Mix page (kind: the one it makes) the padding and the
-- containers' lines, which begin under the first button's box (asked for in play: not further
-- left than the item slots), each row as tall as it needs (asked for in play: less room
-- between them): from the first one's top to the last one's bottom.
PC.carry = {}
local Carry = PC.carry

local function containers(kind) return kind and PC.containers_shown(kind) or {} end
local INDENT = (COLUMN - BOX) / 2               -- (the containers' left: the first box's)
-- How far left of the part the buttons' columns begin (asked for in play: less room left of
-- the first slot): the first column's title, the wider of the slots' titles, then begins at
-- the part's left (at the game's size "Store Item", 44 wide: its box 2 in).
local function shift(gui)
	local widest = BOX
	for _, title in ipairs({ T.store_item, T.empty_slot }) do
		for _, line in ipairs(wrap(gui, title, COLUMN)) do widest = math.max(widest, W.text_width(gui, line)) end
	end
	return math.floor((COLUMN - widest) / 2)
end

-- The buttons' part's height, and the containers' part's (0 for none), in a part w wide.
local function rows(gui, found, w, kind)
	local s = shift(gui)
	local buttons = place_buttons(found, lay_out(gui, found), w and w + s)
	return buttons, cells_height(gui, containers(kind), w and w + s - INDENT)
end

function Carry.height(gui, player, w, kind)
	local a, b = rows(gui, buttons_now(player), w, kind)
	return a + (b > 0 and PC.list.padding() + b or 0)
end

-- The least width, and the width it takes with nothing on a next line.
function Carry.min_width(gui, player, kind)
	local kinds = containers(kind)
	local cell = 0
	for _, p in ipairs((cell_layout(gui, kinds, 1))) do cell = math.max(cell, INDENT + p.width) end
	return math.max(cell, COLUMN) - shift(gui)
end
function Carry.full_width(gui, player, kind)
	local found = buttons_now(player)
	local _, buttons = place_buttons(found, lay_out(gui, found), nil)
	local _, _, cells = cell_layout(gui, containers(kind), nil)
	return math.max(buttons, cells > 0 and INDENT + cells or 0) - shift(gui)
end

-- x, y: the left and top of the buttons' first line. more: { kind (a Mix page's: the
-- containers shown), taken (by container, how many making would take), preview (as
-- draw_button's), choose (as draw_cells') }, or nil.
function Carry.draw(gui, player, x, y, w, more)
	more = more or {}
	local pad = PC.list.padding()
	local found = buttons_now(player)
	local height = lay_out(gui, found)
	local row_a = rows(gui, found, w, more.kind)
	-- (the buttons' columns from left of the part: shift)
	local s = shift(gui)
	x, w = x - s, w and w + s
	place_buttons(found, height, w)
	local target = player and PC.target_slot(player)
	-- which button the mouse is on, and what it would store, before the containers and the
	-- list are drawn with what that would add (Store All's area is its box)
	local on, changes = nil, nil
	for i, b in ipairs(found) do
		b.y = y + b.y
		b.h = b.items and BOX or height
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
	if #kinds > 0 then draw_cells(gui, kinds, x + INDENT, y + row_a + pad, w and w - INDENT, changes, more.choose) end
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
					PC.chosen_slot = b.slot - 1
					PC.log("new items go in item slot " .. PC.chosen_slot)
				end
			end
		end
		draw_button(gui, b, id, x + b.x, b.y, look, preview)
		W.hit_area(gui, id + 10, x + b.x, b.y, COLUMN, b.h, W.z - 2, why and { why } or nil)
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
			if title then PC.tooltip.show("store " .. c.entity, title, lines, { x = x + b.x, y = b.y, w = COLUMN, h = b.h }) end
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
