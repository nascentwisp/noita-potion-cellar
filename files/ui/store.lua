-- Potion Cellar: the Store Items page's lines under the page names (the part of the panel
-- between its title bar and its options is the mod's own: files/ui/pages.lua). The page has
-- nothing else: no boxes, no filter box, no list (asked for in play: split from View Items).
--   Containers: (flask) x2 (pouch) x1 ..   how many empty ones the cellar has of each
--                                          container (the pictures asked for in play), also
--                                          of the ones it has none of (asked for in play),
--                                          which are faded; on a next line where the panel's
--                                          width hasn't room. The first line, as on the Mix
--                                          pages (asked for in play: in the same place on the
--                                          three pages). While the mouse is on a button below,
--                                          after each container's number in green how many
--                                          more empty ones storing would give, "+1" (asked for
--                                          in play); its room is kept so the line doesn't move
--   [ (picture) ] [ ... ] [ ... ] [ ... ] [ Store All Items ]
--   [ Store Ukkoskivi ]                    a large button for each of the inventory's four
--                                          slots for items, in their order, with its item's
--                                          picture and "Store" and its name; and one that
--                                          stores every item (asked for in play). A slot with
--                                          nothing in it has its button grey, "Empty Slot"
-- and what the Mix pages' lines share with them (files/ui/mix.lua): PC.part.
--
-- A large button is lit while the mouse is on it and it can be used, with no tooltip.
-- Otherwise it is grey with a tooltip that says why it can't be used: only that. A button
-- that a click on it has just greyed out doesn't show that tooltip until the mouse has moved
-- off it (PC.ui.store_clicked: which one), as the Mix page's text button Reset (Part.button).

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

-- The count of empty ones: the label, then for each container (kinds: of PC.CONTAINERS) its
-- picture, the padding, and its number; the padding after the label, twice the padding
-- between two containers. Where a part w wide hasn't room for the next one, it and the ones
-- after it are on a next line, from under the first one (w nil: all on one line). With
-- everything unlimited (PC.infinite) each number is the sign for that.
-- One the cellar has none of is faded, its number grey (as a substance there is none of).
-- choose (a Mix page with more than one container to make the new one in): { chosen (the
-- container it is made in), pick(container) }. The chosen one's number is white and the
-- others' grey; one of the others that there is an empty one of is lit while the mouse is on
-- its picture or number, and a press there chooses it.
-- Every container has a tooltip (asked for in play: all of them alike), its name (the
-- cocktail's picture is the flask's), and how much it holds when that isn't what a flask does.
-- adds (the Store Items page): room after each number for how many more empty ones storing
-- would give, and that many by container while the mouse is on a Store button ({ flask = 1 }).
local EMPTY_ID = {}
for i, c in ipairs(PC.CONTAINERS) do EMPTY_ID[c] = W.ID.EMPTY + 6 * (i - 1) end
local function container_tip(kind)
	local same = PC.CAPACITY[kind] == PC.CAPACITY[PC.FILLED_AS[kind]]
	return { T.container[kind], same and "" or PC.fill(T.container_holds, { percent = math.floor(PC.CAPACITY[kind] * 100 / PC.CAPACITY[PC.FILLED_AS[kind]] + 0.5) }) }
end
-- Where each is: { kind, x (from the part's left), line (from 0), n (its number, as text),
-- width }; then how many lines they take, and the least width the part needs for them (the
-- label and the widest one).
local ADDED = { 0.45, 1, 0.45 }   -- the "+1"'s green
local MOST_ADDED = 4                -- (storing gives at most four: the inventory's item slots)
local function lay_out(gui, kinds, w, adds)
	local pad = PC.list.padding()
	local room = adds and pad + W.text_width(gui, PC.fill(T.empty_added, { n = MOST_ADDED })) or 0
	local first = W.text_width(gui, T.empties) + pad
	local places, at, line, least = {}, first, 0, first
	for i, kind in ipairs(kinds) do
		local n = PC.fill(T.empty_count, { n = PC.infinite() and T.infinite or PC.empties[kind] })
		local width = PC.list.PICTURE_SIZE + pad + W.text_width(gui, n) + room
		if i > 1 then
			if w and at + 2 * pad + width > w then line, at = line + 1, first else at = at + 2 * pad end
		end
		places[i] = { kind = kind, x = at, line = line, n = n, width = width }
		at = at + width
		least = math.max(least, first + width)
	end
	return places, line + 1, least
end
-- Their lines' height, from the first one's pictures' top to the last one's bottom.
function Part.empties_height(gui, kinds, w, adds)
	local _, lines = lay_out(gui, kinds, w, adds)
	return lines * (PC.list.PICTURE_SIZE + PC.list.padding()) - PC.list.padding()
end
function Part.empties_min_width(gui, kinds, adds)
	local _, _, least = lay_out(gui, kinds, nil, adds)
	return least
end
function Part.empties(gui, kinds, x, y, w, choose, adds)
	local pad, size = PC.list.padding(), PC.list.PICTURE_SIZE
	W.text(gui, x, y + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, T.empties, W.LABEL)
	for _, p in ipairs((lay_out(gui, kinds, w, adds))) do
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
		W.text(gui, px + size + pad, py + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, p.n, color)
		if adds and (adds[kind] or 0) > 0 then
			W.text(gui, px + size + 2 * pad + W.text_width(gui, p.n), py + PC.list.PICTURE_TEXT_DOWN - TEXT_TOP, PC.fill(T.empty_added, { n = adds[kind] }), ADDED)
		end
		W.hit_area(gui, EMPTY_ID[kind] + 2, px, py, p.width, size, W.z - 2, container_tip(kind))
	end
end

-- The large Store buttons ---------------------------------------------------------------------------

local BIG = 2                                 -- the item's picture: twice the list's
local PICTURE = 16 * BIG
local EDGE, LIT, BACK = W.PANEL_EDGE, W.VIEW, 0.1   -- as the Mix page's button
local UNUSABLE_ALPHA = PC.list.UNOWNED_ALPHA  -- the picture of an item that can't be stored

-- The five buttons as they are this frame: { key (its name in PC.ui.store_clicked), which (what
-- PC.to_store takes), title, item (the carried item, or nil), w }.
local function buttons_now(gui, player)
	local pad = PC.list.padding()
	local found = {}
	for slot, c in ipairs(player and PC.item_slots(player) or { false, false, false, false }) do
		local title = c and PC.fill(T.store_item, { name = c.kind ~= "misc" and T.container[c.kind] or c.name }) or T.empty_slot
		found[slot] = { key = "slot" .. slot, which = c and c.entity or nil, title = title, item = c or nil }
	end
	found[#found + 1] = { key = "every", which = "all", title = T.store_every }
	for _, b in ipairs(found) do b.w = math.max(PICTURE, W.text_width(gui, b.title)) + 4 * pad end
	return found
end
-- A button's height: the padding, the picture, the padding, the title, the padding.
local function button_h() local pad = PC.list.padding(); return 3 * pad + PICTURE + TEXT_INK end
-- Where each goes in a part w wide (nil: all on one line): x from the part's left, line from
-- 0, twice the padding between two, the padding between two lines. Returns how many lines.
local function place_buttons(found, w)
	local pad, at, line = PC.list.padding(), 0, 0
	for i, b in ipairs(found) do
		if i > 1 then
			if w and at + 2 * pad + b.w > w then line, at = line + 1, 0 else at = at + 2 * pad end
		end
		b.x, b.line = at, line
		at = at + b.w
	end
	return line + 1
end
local function buttons_height(lines) return lines * (button_h() + PC.list.padding()) - PC.list.padding() end

-- How many more empty ones of each container a button's items would give.
local function adds_of(found)
	local adds = {}
	for _, c in ipairs(found or {}) do
		if c.kind ~= "misc" then adds[c.kind] = (adds[c.kind] or 0) + 1 end
	end
	return adds
end

local function draw_button(gui, player, b, id, x, y, can, lit)
	local pad, h = PC.list.padding(), button_h()
	local z = W.z
	local line = (not can and W.DIM) or (lit and LIT) or EDGE
	W.rect(gui, id, x, y, b.w, h, BACK, z + 1, W.WHITE)
	W.rect(gui, id + 1, x, y, b.w, 1, 1, z, line)
	W.rect(gui, id + 2, x, y + h - 1, b.w, 1, 1, z, line)
	W.rect(gui, id + 3, x, y + 1, 1, h - 2, 1, z, line)
	W.rect(gui, id + 4, x + b.w - 1, y + 1, 1, h - 2, 1, z, line)
	local color = (not can and W.DIM) or (lit and LIT) or W.WHITE
	local tw = W.text_width(gui, b.title)
	if b.key == "every" then
		-- (no picture: the title in the button's middle)
		W.text(gui, x + math.floor((b.w - tw) / 2), y + math.floor((h - TEXT_INK) / 2) - TEXT_TOP, b.title, color, z - 1)
		return
	end
	local px, py = x + math.floor((b.w - PICTURE) / 2), y + pad
	local c = b.item
	local alpha = can and 1 or UNUSABLE_ALPHA
	if c and c.kind ~= "misc" then
		PC.list.draw_container(gui, id + 5, px, py, c.kind, c.contents, z - 1, alpha, BIG)
	elseif c and c.sprite then
		-- (a picture not 16 x 16 is put in the middle of the square)
		local sw, sh = GuiGetImageDimensions(gui, c.sprite, BIG)
		W.image(gui, id + 5, px + math.floor((PICTURE - (sw or PICTURE)) / 2), py + math.floor((PICTURE - (sh or PICTURE)) / 2), c.sprite, alpha, z - 1, nil, BIG)
	end
	W.text(gui, x + math.floor((b.w - tw) / 2), py + PICTURE + pad - TEXT_TOP, b.title, color, z - 1)
end

PC.store_lines = {}
local Lines = PC.store_lines

-- The containers' lines, the padding, and the buttons' lines: from the first one's top to the
-- last one's bottom. How many lines each takes depends on the panel's width, which the kit
-- works out after it has asked for this height: so they are laid out for the width the part
-- was last drawn at, and drawn as laid out (as the pages' names are: files/ui/pages.lua).
local laid_w = nil
function Lines.height()
	laid_w = PC.ui.top_w
	local gui = PC.gui_now
	return Part.empties_height(gui, PC.containers_shown(), laid_w, true) + PC.list.padding()
		+ buttons_height(place_buttons(buttons_now(gui, PC.player_now), laid_w))
end

function Lines.min_width(gui)
	local w = Part.empties_min_width(gui, PC.containers_shown(), true)
	for _, b in ipairs(buttons_now(gui, PC.player_now)) do w = math.max(w, b.w) end
	return w
end

-- x, y: the left and top of the pictures' line.
function Lines.draw(gui, player, x, y, w, plain)
	local pad = PC.list.padding()
	local kinds = PC.containers_shown()
	local found = buttons_now(gui, player)
	place_buttons(found, laid_w)
	local top = y + Part.empties_height(gui, kinds, laid_w, true) + pad
	-- which button the mouse is on, and what it would store, before the containers' line is
	-- drawn with what that would add
	local on, adds = nil, nil
	for i, b in ipairs(found) do
		b.y = top + b.line * (button_h() + pad)
		if b.which then b.found, b.why = PC.to_store(player, b.which) end
		if W.mouse_in(x + b.x, b.y, b.w, button_h()) then on = i end
	end
	local pressed = on and found[on].found and PC.buttons.pressed
	if on and found[on].found and not PC.infinite() then adds = adds_of(found[on].found) end
	Part.empties(gui, kinds, x, y, laid_w, nil, adds or {})
	for i, b in ipairs(found) do
		local id = W.ID.STORE_BUTTON + 20 * (i - 1)
		local can = b.found ~= nil
		local why = not can and b.why or nil
		-- (greyed out by a press on it: no tooltip until the mouse has moved off)
		if PC.ui.store_clicked == b.key then
			if on ~= i then PC.ui.store_clicked = nil else why = nil end
		end
		draw_button(gui, player, b, id, x + b.x, b.y, can, on == i and can)
		W.hit_area(gui, id + 10, x + b.x, b.y, b.w, button_h(), W.z - 2, why and { why } or nil)
	end
	if pressed then
		PC.store(player, found[on].which)
		PC.ui.store_clicked = found[on].key
	end
end
