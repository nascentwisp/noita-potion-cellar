-- Potion Cellar: the Store Items page's lines under the page names (the part of the panel
-- between its title bar and its options is the mod's own: files/ui/pages.lua). The page has
-- nothing else: no boxes, no filter box, no list (asked for in play: split from View Items),
-- and so no solid cover behind it (files/ui/list.lua, List.shown).
--   Containers: (flask)  Potion Flask        how many empty ones the cellar has of each
--               (large)  2x                  container, with its picture at twice the list's
--                                            size and its name (asked for in play: the page
--                                            has the room), also of the ones it has none of,
--                                            which are faded; on a next line, under the first,
--                                            where the panel's width hasn't room. While the
--                                            mouse is on a button below, in each number in
--                                            green how many more empty ones storing would
--                                            give, "3+1x" (asked for in play; also with
--                                            everything unlimited)
--   [ (picture) ] [ ... ] [ ... ] [ ... ]    [ Store All ]
--   [ Store Water ]                          a large square button for each of the inventory's
--   [ Potion (66% ]                          four slots for items, in their order, with its
--   [ Full)       ]                          item's picture and "Store" and the name the game
--                                            gives it while it is held (PC.game_item_name),
--                                            on as many lines as it takes; and, a little
--                                            apart, one that stores every item (asked for in
--                                            play). A slot with nothing in it has its button
--                                            grey, "Empty Slot". All five are one size
-- and what the Mix pages' line shares with them (files/ui/mix.lua): PC.part. The Mix pages'
-- line is the small one: "Containers: (flask) 2x (pouch) 1x".
--
-- A large button is lit while the mouse is on it and it can be used, with the mod's own
-- tooltip of what its item holds (or has of its own) when there is any. Otherwise it is grey
-- with the game's tooltip that says why it can't be used: only that. A button that a click
-- on it has just greyed out doesn't show that tooltip until the mouse has moved off it
-- (PC.ui.store_clicked: which one), as the Mix page's text button Reset (Part.button).

local W = PC.widgets
local T = PC.text.panel
local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK

-- (the large buttons: twenty for each, from the first slot's to Store All Items: the inside,
-- the four edges, the picture's three, then the area for the mouse, up to ten squares)
W.ID.STORE_BUTTON = 2300
-- (each container's picture has two, its outline's, then its own; then four for its tooltip's
-- area: six for each of PC.CONTAINERS, in their order)
W.ID.EMPTY = 2140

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

-- How many of a container the cellar has, as text in three parts: before what storing would
-- add, that (green, "+1"; "" for none), and after it ("3", "+1", "x": T.empty_count's {n},
-- {added}). With everything unlimited (PC.infinite) the number is the sign for that.
local ADDED = { 0.45, 1, 0.45 }   -- the "+1"'s green
local MOST_ADDED = 4                -- (storing gives at most four: the inventory's item slots)
local function count_parts(kind, added)
	local n = PC.infinite() and T.infinite or tostring(PC.empties[kind])
	local plus = (added or 0) > 0 and PC.fill(T.empty_added, { n = added }) or ""
	local at = string.find(T.empty_count, "{added}", 1, true)
	if not at then return PC.fill(T.empty_count, { n = n }), plus, "" end
	return PC.fill(string.sub(T.empty_count, 1, at - 1), { n = n }), plus, PC.fill(string.sub(T.empty_count, at + #"{added}"), { n = n })
end
local function count_width(gui, kind, added)
	local a, b, c = count_parts(kind, added)
	return W.text_width(gui, a) + W.text_width(gui, b) + W.text_width(gui, c)
end
-- Draws them one after another from x; the green part in its green, the rest in color (one
-- text while nothing is added).
local function draw_count(gui, x, y, kind, added, color)
	local a, b, c = count_parts(kind, added)
	if b == "" then return W.text(gui, x, y, a .. c, color) end
	W.text(gui, x, y, a, color)
	x = x + W.text_width(gui, a)
	if b ~= "" then W.text(gui, x, y, b, ADDED); x = x + W.text_width(gui, b) end
	if c ~= "" then W.text(gui, x, y, c, color) end
end

-- The count of empty ones on a Mix page: the label, then for each container (kinds: of
-- PC.CONTAINERS) its picture, the padding, and its number; the padding after the label, twice
-- the padding between two containers. Where a part w wide hasn't room for the next one, it
-- and the ones after it are on a next line, from under the first one (w nil: all on one line).
-- One the cellar has none of is faded, its number grey (as a substance there is none of).
-- choose (a Mix page with more than one container to make the new one in): { chosen (the
-- container it is made in), pick(container) }. The chosen one's number is white and the
-- others' grey; one of the others that there is an empty one of is lit while the mouse is on
-- its picture or number, and a press there chooses it.
-- Every container has a tooltip (asked for in play: all of them alike), its name (the
-- cocktail's picture is the flask's), and how much it holds when that isn't what a flask does.
local EMPTY_ID = {}
for i, c in ipairs(PC.CONTAINERS) do EMPTY_ID[c] = W.ID.EMPTY + 6 * (i - 1) end
local function container_tip(kind)
	local same = PC.CAPACITY[kind] == PC.CAPACITY[PC.FILLED_AS[kind]]
	return { T.container[kind], same and "" or PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) }) }
end
-- Where each is: { kind, x (from the part's left), line (from 0), width }; then how many lines
-- they take, and the least width the part needs for them (the label and the widest one).
local function lay_out(gui, kinds, w)
	local pad = PC.list.padding()
	local first = W.text_width(gui, T.empties) + pad
	local places, at, line, least = {}, first, 0, first
	for i, kind in ipairs(kinds) do
		local width = PC.list.PICTURE_SIZE + pad + count_width(gui, kind)
		if i > 1 then
			if w and at + 2 * pad + width > w then line, at = line + 1, first else at = at + 2 * pad end
		end
		places[i] = { kind = kind, x = at, line = line, width = width }
		at = at + width
		least = math.max(least, first + width)
	end
	return places, line + 1, least
end
-- Their lines' height, from the first one's pictures' top to the last one's bottom.
function Part.empties_height(gui, kinds, w)
	local _, lines = lay_out(gui, kinds, w)
	return lines * (PC.list.PICTURE_SIZE + PC.list.padding()) - PC.list.padding()
end
function Part.empties_min_width(gui, kinds)
	local _, _, least = lay_out(gui, kinds, nil)
	return least
end
function Part.empties(gui, kinds, x, y, w, choose)
	local pad, size = PC.list.padding(), PC.list.PICTURE_SIZE
	W.text(gui, x, y + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, T.empties, W.LABEL)
	for _, p in ipairs((lay_out(gui, kinds, w))) do
		local kind, px, py = p.kind, x + p.x, y + p.line * (size + pad)
		local has = PC.has_empty(kind)
		local color = has and W.WHITE or W.DIM
		if choose and kind ~= choose.chosen then
			color = W.DIM
			if has and W.mouse_in(px, py, p.width, size) then
				color = W.VIEW
				if PC.buttons.pressed then choose.pick(kind) end
			end
		end
		PC.list.draw_empty(gui, EMPTY_ID[kind], px, py, kind, nil, has and 1 or PC.list.UNOWNED_ALPHA)
		draw_count(gui, px + size + pad, py + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, kind, nil, color)
		W.hit_area(gui, EMPTY_ID[kind] + 2, px, py, p.width, size, W.z - 2, container_tip(kind))
	end
end

-- The containers on the Store Items page ---------------------------------------------------------------
-- The label, then for each container a cell: its picture at twice the list's size, the padding,
-- and beside it its name and under that its number (with room for what storing would add, so
-- nothing moves when it is shown). Every cell is as wide as the widest; twice the padding
-- between two, and where the part hasn't room for the next one it goes on on a next line,
-- under the first, the padding between two lines. A container that holds another amount than
-- a flask has a tooltip saying so (its name is in its cell).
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
local function draw_cells(gui, kinds, x, y, w, adds)
	local pad = PC.list.padding()
	local top = cell_text_top()
	W.text(gui, x, y + top - TEXT_TOP, T.empties, W.LABEL)
	for _, p in ipairs((cell_layout(gui, kinds, w))) do
		local kind, px, py = p.kind, x + p.x, y + p.line * (CELL_PICTURE + pad)
		local has = PC.has_empty(kind)
		local color = has and W.WHITE or W.DIM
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

-- The five buttons as they are this frame: { key (its name in PC.ui.store_clicked), which (what
-- PC.to_store takes), title, item (the carried item, or nil) }.
local function buttons_now(player)
	local found = {}
	for slot, c in ipairs(player and PC.item_slots(player) or { false, false, false, false }) do
		local title = c and PC.fill(T.store_item, { name = c.held_name }) or T.empty_slot
		found[slot] = { key = "slot" .. slot, which = c and c.entity or nil, title = title, item = c or nil }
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
			-- (an empty slot as if it had a picture: the size stays as items come and go)
			if content_h(b.lines, b.key ~= "every") + 2 * pad > size then fits = false end
		end
		if fits then return size end
		size = size + 1
	end
end
-- Where each goes in a part w wide (nil: all on one line): x from the part's left, line from
-- 0, twice the padding between two and four times before Store All (a little apart: asked for
-- in play), the padding between two lines. Returns how many lines.
local function place_buttons(found, size, w)
	local pad, at, line = PC.list.padding(), 0, 0
	for i, b in ipairs(found) do
		if i > 1 then
			local gap = (b.key == "every" and 4 or 2) * pad
			if w and at + gap + size > w then line, at = line + 1, 0 else at = at + gap end
		end
		b.x, b.line = at, line
		at = at + size
	end
	return line + 1
end
local function buttons_height(lines, size) return lines * (size + PC.list.padding()) - PC.list.padding() end

-- How many more empty ones of each container a button's items would give.
local function adds_of(found)
	local adds = {}
	for _, c in ipairs(found or {}) do
		if c.kind ~= "misc" then adds[c.kind] = (adds[c.kind] or 0) + 1 end
	end
	return adds
end

local function draw_button(gui, b, id, x, y, size, can, lit)
	local pad = PC.list.padding()
	local z = W.z
	local line = (not can and W.DIM) or (lit and LIT) or EDGE
	W.rect(gui, id, x, y, size, size, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x, y, size, 1, 1, z, line)
	W.rect(gui, id + 2, x, y + size - 1, size, 1, 1, z, line)
	W.rect(gui, id + 3, x, y + 1, 1, size - 2, 1, z, line)
	W.rect(gui, id + 4, x + size - 1, y + 1, 1, size - 2, 1, z, line)
	local color = (not can and W.DIM) or (lit and LIT) or W.WHITE
	-- (the picture and the title in the button's middle: an empty slot's title and Store All's
	-- alone there)
	local picture = b.item ~= nil
	local top = y + math.floor((size - content_h(b.lines, picture)) / 2)
	local c = b.item
	if picture then
		local px = x + math.floor((size - PICTURE) / 2)
		local alpha = can and 1 or UNUSABLE_ALPHA
		if c and c.kind ~= "misc" then
			PC.list.draw_container(gui, id + 5, px, top, c.kind, c.contents, z - 1, alpha, BIG)
		elseif c and c.sprite then
			-- (a picture not 16 x 16 is put in the middle of the square)
			local sw, sh = GuiGetImageDimensions(gui, c.sprite, BIG)
			W.image(gui, id + 5, px + math.floor((PICTURE - (sw or PICTURE)) / 2), top + math.floor((PICTURE - (sh or PICTURE)) / 2), c.sprite, alpha, z - 1, nil, BIG)
		end
		top = top + PICTURE + pad
	end
	for _, text in ipairs(b.lines) do
		W.text(gui, x + math.floor((size - W.text_width(gui, text)) / 2), top - TEXT_TOP, text, color, z - 1)
		top = top + line_pitch()
	end
end

PC.store_lines = {}
local Lines = PC.store_lines

-- The containers' lines, twice the padding, and the buttons' lines: from the first one's top
-- to the last one's bottom. How many lines each takes depends on the panel's width, which the
-- kit works out after it has asked for this height: so they are laid out for the width the
-- part was last drawn at, and drawn as laid out (as the pages' names are: files/ui/pages.lua).
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.top_w
	local gui = PC.gui_now
	local found = buttons_now(PC.player_now)
	local size = size_of(gui, found)
	return cells_height(gui, PC.containers_shown(), laid_w) + 2 * PC.list.padding()
		+ buttons_height(place_buttons(found, size, laid_w), size)
end

function Lines.min_width(gui)
	local _, _, w = cell_layout(gui, PC.containers_shown(), nil)
	return math.max(w, size_of(gui, buttons_now(PC.player_now)))
end

-- x, y: the left and top of the containers' first line.
function Lines.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local kinds = PC.containers_shown()
	local found = buttons_now(player)
	local size = size_of(gui, found)
	place_buttons(found, size, laid_w)
	local top = y + cells_height(gui, kinds, laid_w) + 2 * pad
	-- which button the mouse is on, and what it would store, before the containers are drawn
	-- with what that would add
	local on, adds = nil, nil
	for i, b in ipairs(found) do
		b.y = top + b.line * (size + pad)
		if b.which then b.found, b.why = PC.to_store(player, b.which) end
		if W.mouse_in(x + b.x, b.y, size, size) then on = i end
	end
	local pressed = on and found[on].found and PC.buttons.pressed
	if on and found[on].found then adds = adds_of(found[on].found) end
	draw_cells(gui, kinds, x, y, laid_w, adds)
	for i, b in ipairs(found) do
		local id = W.ID.STORE_BUTTON + 20 * (i - 1)
		local can = b.found ~= nil
		local why = not can and b.why or nil
		-- (greyed out by a press on it: no tooltip until the mouse has moved off)
		if PC.ui.store_clicked == b.key then
			if on ~= i then PC.ui.store_clicked = nil else why = nil end
		end
		draw_button(gui, b, id, x + b.x, b.y, size, can, on == i and can)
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
	if pressed then
		PC.store(player, found[on].which)
		PC.ui.store_clicked = found[on].key
	end
end
