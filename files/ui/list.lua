-- Potion Cellar: the list in the panel: what the page shown lists (PC.view: files/core.lua)
-- and the filter box's text leaves, one list by name, the same on every page (asked for in
-- play), in a grid of cells (see The grid, below): as many columns as the panel's width has
-- room for (asked for in play), read across a line and then across the next (chosen in play,
-- after a try at reading down the columns).
--   * A substance's cell has its picture (a flask or a pouch of it: asked for in play), its
--     name, and at the cell's right end how full it is, "66%" (asked for in play: the numbers
--     of a column end in one line). One there is none of is faded, its name and its "0%" grey
--     (as a spell you have none of is in the sister mod). On the Mix page a cell there is some
--     of is a slider (asked for in play: see Picking, below).
--   * A stored item that isn't a flask or a pouch has its picture from the inventory, its
--     name, and how many of it there are, "x 2"; on the Retrieve page a click on it puts one
--     back in the inventory (asked for in play). Where what there is none of is listed, the
--     game's own such items none is stored of are listed too, faded (asked for in play:
--     files/game_items.lua).
-- A cell has a tooltip while its name is cut short: the whole name (asked for in play, as
-- many names are longer than a column; one on every line, with the material's id, covered the
-- names under it and was taken out in play); and one that is several things as one, or a
-- stored item with something of its own, has one with them too (see A line's tooltip, below).
-- How many cells the list has (the count) is drawn by files/ui/pages.lua, in the title bar.
-- The panel (the panel kit's: files/kit/panel.lua) gives the list its place and size and
-- draws what is around it; what it uses from here is PC.list, which files/ui/panel.lua hands
-- to it. The list's scrolling and its scroll bar are the kit's too (files/kit/list_view.lua).

local W = PC.widgets
local View = PC.list_view

PC.list = PC.list or {}
local List = PC.list

local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK
local TEXT_SEEN = TEXT_INK + 2   -- what is seen of a line, from its letters' top: the letters and the tails of g and p
local USUAL_TEXT_W = 56          -- the least width for the names
-- A column: the list has as many as its width has room for at the least width of a column,
-- its picture and names, PAD between one column's names and the next one's pictures. The
-- columns share the list's width alike, so a column is that wide or wider, but in a list
-- narrower than one such column.
-- That least width is the mod setting "Column Width" (asked for in play): a whole number
-- from COLUMN_MIN to COLUMN_MAX (the menu's slider gives fractions). Its usual value was set
-- in play: the panel's usual width then has four columns on the game's screen, and the
-- names of the gases, liquids and solids are whole in them. The game gives the setting
-- that value in the menu (settings.lua has the same number: tests/columns.lua); where the
-- setting holds no number it is the one here.
List.COLUMN_USUAL = 130
local COLUMN_MIN, COLUMN_MAX = 70, 320
local ICON_W       -- the picture's column and PAD between it and the name
local function column_w()
	local w = tonumber(PC.setting("column_width")) or List.COLUMN_USUAL
	return math.max(COLUMN_MIN, math.min(math.floor(w + 0.5), COLUMN_MAX))
end

-- A line's picture. The game's flask and the mod's pouch are both 16 x 16 with clear edges:
-- the pouch is the middle 14 x 14, the flask less (10 x 12, in the middle too). Around each
-- is a line one pixel wide, in the tan of the panel's border, so that a dark one is seen on
-- the panel's black (asked for in play: a flask of Instant Deathium is black); it is a
-- picture of its own, of the same size, and with it the pouch fills the 16 x 16. So a line is
-- 16 tall and its picture's column 16 wide, and the name's letters, 6 tall, are in the
-- middle of the 16.
-- (the game's other flasks' are for the count of empty ones and the Mix page's large
-- picture: no line of the list has them. The jar's and the alchemist's flask's are the
-- game's own pictures, in greys as its flask's is; the beer bottle's the mod's grey copy;
-- the cocktail has the flask's, as in the game.)
local ICON = {
	flask = "data/ui_gfx/items/potion.png", pouch = PC.kit.gfx .. "pouch.png", jar = "data/ui_gfx/items/jar.png",
	bottle = PC.kit.gfx .. "bottle.png", alchemist = "data/ui_gfx/items/potion_alchemist.png", cocktail = "data/ui_gfx/items/potion.png",
}
local OUTLINE = {
	flask = PC.kit.gfx .. "flask_outline.png", pouch = PC.kit.gfx .. "pouch_outline.png", jar = PC.kit.gfx .. "jar_outline.png",
	bottle = PC.kit.gfx .. "bottle_outline.png", alchemist = PC.kit.gfx .. "alchemist_outline.png", cocktail = PC.kit.gfx .. "flask_outline.png",
}
local OUTLINE_TINT = W.PANEL_EDGE
local ICON_SEEN = 16
local TEXT_DOWN = 5

-- How full a substance's picture is (asked for in play: as the game shows it). The game draws
-- a carried flask's picture with a shader of its own (data/shaders/imgui_potion_icon.frag):
-- every pixel at 0.85 of its brightness, and in the substance's colour only from the fill
-- level down, the rest in the picture's own greys. A pixel is in the colour when, with v its
-- height in the picture from 0 at the top to 1 at the bottom, and a how full the flask is
-- (0.1 at the least, so a flask with a drop in it still shows its colour):
--     v >= 0.18 + (1 - a) * 0.67
-- so a full flask's rim stays grey, and the level goes down the 16 rows from row 3 (full) to
-- row 13 (a tenth or less). The game draws the level to the screen's pixel; here it is at
-- one of the picture's rows, the first whose middle is in the colour. The pouch is drawn by
-- the same rule (the game draws every pouch alike, with no level to see).
-- A mod can't draw part of a picture, so each of the two is here cut in two at every such
-- row (files/gfx/fill/, made by dev/game_looks.py): the rows above it, and the rows from it
-- down.
local DIMMED = 0.85
local GLASS = { DIMMED, DIMMED, DIMMED }
local FULL_ROW, LEAST_ROW = 3, 13
local function fill_row(full)
	local a = math.max(0.1, math.min(full, 1))
	local row = math.ceil(16 * (0.18 + (1 - a) * 0.67) - 0.5)
	return math.max(FULL_ROW, math.min(row, LEAST_ROW))
end
local function cut(icon, row, part) return PC.kit.gfx .. string.format("fill/%s_%02d_%s.png", icon, row, part) end

-- One there is none of: its picture and its outline faded, as the sister mod draws the icon
-- of a spell you have none of.
local UNOWNED_ALPHA = 0.3

-- Picking (asked for in play: a slider for each substance). A line there is some of is a
-- slider for how much of it goes into the new mixture. Its track is the whole cell, inside
-- the grid's lines around it (asked for in play), and stands for what the container chosen
-- holds (asked for in play: a flask's worth, the whole track for any container before, left
-- no way to fill a pouch, which holds 150%; so the bars are longer for an alchemist's flask
-- and shorter for a pouch, and the numbers the same): behind the picture and the name a faint
-- bar reaches as far as there is of the substance, and an amber one as far as is picked. The
-- mouse's place across the track is the amount, in whole hundredths of a flask (the track's
-- end: all the container holds), and no more than PC.pick_max allows (what there is, and what
-- the other lines leave of the container); at that most it is all of it. The number after the
-- name then reads "66-50%": what there is, and in red what is picked of it, both of a flask.
-- A press anywhere in the cell takes its slider (the cells' areas meet with no gap: see A
-- cell's area, below) and sets it where the mouse is (asked for in play: a click alone sets
-- it), and while the button is held the amount follows the mouse across, also off the cell:
-- no other slider moves (asked for in play). The mouse is held meanwhile, as by the panel's
-- other dragged controls ("pick": n, the line's substance); files/game.lua lets it go.
local BAR_HAS, BAR_PICKED = { 1, 1, 1 }, { 1, 0.7, 0.2 }
local BAR_HAS_ALPHA, BAR_PICKED_ALPHA = 0.12, 0.5

-- The amount for the mouse at mx on a track from x, w wide (its last pixel the most), for a
-- line's substance.
local function amount_at(s, mx, x, w)
	local at = math.max(0, math.min((mx - x) / math.max(1, w - 1), 1))
	local room, step, most = PC.room(), PC.MEASURE / 100, PC.pick_max(s)
	local amount = at >= 1 and room or math.floor(at * room / step + 0.5) * step
	return amount >= most and most or amount
end

-- A line's pictures: five IDs for each substance, by its place among all of them: its
-- outline's, then its picture's (one there is none of) or its picture's two parts', then its
-- two bars' (what there is, what is picked). A stored item's picture has one, given to its
-- line (name and picture) the first time it is drawn.
W.ID.LINE_ICON = 3000
local IDS = 5
W.ID.ITEM_ICON = 6000
local item_ids, item_ids_given = {}, 0
local function item_id(key)
	if not item_ids[key] then
		item_ids[key] = W.ID.ITEM_ICON + item_ids_given
		item_ids_given = item_ids_given + 1
	end
	return item_ids[key]
end

-- The count (asked for in play): how many things the page, its boxes and the filter box's
-- text leave, "36 Items Displayed", drawn at the right end of the pages' names' line
-- (files/ui/pages.lua; it had a line of its own above the list, which took the list's room:
-- moved in play. The lines themselves had numbers for a while, taken out in play). What it
-- counts is the list's lines as List.rows last made them.
local listed_now = 0
function List.listed() return listed_now end

-- The grid (asked for in play: lines that mark the list's rows and columns, on every page).
-- A line one wide in the tan of the panel's border, faint, in the space between
-- each two rows and between each two columns (in its middle, or one short of it where the
-- padding is even). The rows' lines are as long as the list's lines are wide, each drawn
-- once it is above the list's bottom edge; the columns' go from the list's top to its end,
-- or to the bottom edge when the list goes on past it. They are behind everything else of the
-- list, the two kinds on a layer each (they cross).
local GRID_TINT, GRID_ALPHA = W.PANEL_EDGE, 0.5
W.ID.GRID_COLUMN = 7900   -- + 1..: the line after that column
W.ID.GRID_ROW = 8000      -- + 1..: the line under that row

-- A line's tooltip, while the mouse is on the line (its picture and its name's room, in the
-- list's view): the whole name, and under it (each asked for in play):
--   * on the Browse Collection page, a substance's line: the game's id of its material (so that
--     it can be looked up; a line that is several as one: each of them with its id, under
--     "Includes:");
--   * a line that is several things as one (Merge Visual Variants: only the Browse Collection page
--     merges): "Includes:" and each of them, by name;
--   * on the Manage Items page, a stored item with something of its own that the line
--     doesn't say (PC.retrieve_state: a runestone on or off, what a kept flask holds, ...):
--     that of the one a click gives back.
-- Without either, only while the name is cut short. It is the mod's own tooltip
-- (files/ui/tooltip.lua: the game's aligns its lines to the right past the middle of the
-- screen), at the square of the line's area the mouse is in, as the game's tooltip is at the
-- widget the mouse is on (the line was squares of the game's, for its tooltip). more() gives
-- what is under the name (asked only for the line under the mouse).
local function under(head, lines)
	if not lines then return nil end
	local T = PC.text.panel
	local out = { head }
	for _, l in ipairs(lines) do out[#out + 1] = T.tip_indent .. l end
	return out
end
-- (a merged line's members, when they are other than the line alone)
local function includes(name, members)
	if not members or #members == 0 or (#members == 1 and members[1] == name) then return nil end
	return under(PC.text.panel.includes, members)
end
-- (a substance's line on Browse Collection: its material's id, or its members with theirs)
local function with_ids(name, s)
	local T = PC.text.panel
	local members = s.members
	if not members or #members == 0 or (#members == 1 and members[1] == name) then
		return { PC.fill(T.line_id, { id = s.ids and s.ids[1] or s.id }) }
	end
	local lines = {}
	for i, member in ipairs(members) do lines[i] = PC.fill(T.member_id, { name = member, id = s.member_ids[i] }) end
	return under(T.includes, lines)
end
-- (an item's line on Browse Collection: its files' names, or its members with theirs; a file's
-- name without its folders and extension, each name once)
local function file_names(files)
	local names, seen = {}, {}
	for _, file in ipairs(files) do
		local n = string.match(file, "([^/\\]+)$") or file
		n = string.gsub(n, "%.[^.]*$", "")
		if n ~= "" and not seen[n] then
			seen[n] = true
			names[#names + 1] = n
		end
	end
	return names
end
local function with_files(name, g)
	local T = PC.text.panel
	if g.member_files and #g.members > 0 and not (#g.members == 1 and g.members[1] == name) then
		local lines = {}
		for i, member in ipairs(g.members) do
			local files = file_names(g.member_files[member] or {})
			lines[i] = #files > 0 and PC.fill(T.member_file, { name = member, file = table.concat(files, ", ") }) or member
		end
		return under(T.includes, lines)
	end
	-- (several files on one line: Notes On Grand Alchemy is five of the game's, one name and
	-- picture with five texts, seen in play)
	local names = file_names(PC.line_files(g))
	return #names > 0 and { PC.fill(T.line_file, { file = table.concat(names, ", ") }) } or nil
end
-- (on: the mouse is in the line's cell, up to the grid's lines: asked for in play, so that no
-- place between two cells has no tooltip)
local function line_tip(key, name, shown, more, x, y, w, on)
	if not (View.mouse_in() and on) then return end
	local lines = more and more()
	if shown == name and not lines then return end
	local n = math.max(1, math.ceil(w / ICON_SEEN - 0.001))
	local i = math.max(0, math.min(math.floor((PC.mouse[1] - x) / ICON_SEEN), n - 1))
	PC.tooltip.show(key, name, lines, { x = math.min(x + i * ICON_SEEN, x + w - ICON_SEEN), y = y, w = ICON_SEEN, h = ICON_SEEN })
end

-- A line that is several things as one (it has Includes in its tooltip) has its name in a
-- colour a little warmer than the other lines' (asked for in play: "subtly"): white with a
-- touch of gold, and for one there is none of the grey with the same touch.
local MERGED, MERGED_DIM = { 1, 0.9, 0.72 }, { 0.66, 0.6, 0.5 }

-- What depends on the panel's padding, PAD (a mod setting; the panel gives it here each frame).
local PAD          -- the measure itself
local LINE_H       -- from one line's picture to the next's: PAD between what is seen of them
function List.set_padding(pad)
	PAD = pad
	LINE_H = ICON_SEEN + pad
	ICON_W = ICON_SEEN + pad
	-- (above the first line's picture PAD, as below every line's)
	View.set_padding(pad, LINE_H, pad)
end

function List.begin() end

-- A name as it is drawn in a list w wide: whole when it fits, otherwise its beginning and
-- ".." (the game doesn't cut text off at the panel's edge). Kept for each name until the
-- width changes.
local fitted_at = {}   -- by width, then by name
local function fit(gui, name, w)
	local fitted = fitted_at[w]
	if not fitted then
		-- (the widths change only as the panel is resized or a number gets longer: not kept for ever)
		local n = 0
		for _ in pairs(fitted_at) do n = n + 1 end
		if n > 40 then fitted_at = {} end
		fitted = {}
		fitted_at[w] = fitted
	end
	local s = fitted[name]
	if s == nil then
		s = name
		local n = #name
		while n > 1 and W.text_width(gui, s) > w do
			n = n - 1
			-- (never between the bytes of one letter: a name in another language can have such)
			while n > 1 and string.byte(name, n + 1) >= 128 and string.byte(name, n + 1) < 192 do n = n - 1 end
			s = string.sub(name, 1, n) .. ".."
		end
		fitted[name] = s
	end
	return s
end

-- The items the page and the filter box's text leave, by name: the stored ones
-- (PC.kept_items' lines) and, where what there is none of is listed, the game's items none
-- is stored of (PC.known_items' lines: their count is 0). Where display variants are merged,
-- the items that are one item reading differently (a family: files/game_items.lua) are one
-- line, and the filter box's text is looked for in that line's name.
-- With everything unlimited (PC.infinite) the game's items are all listed, and a line the
-- game has a file for (PC.item_give) is one there is no end of: unlimited[line] is true.
local function by_name(a, b)
	if a.lower ~= b.lower then return a.lower < b.lower end
	return a.key < b.key
end
local function items_listed()
	local found, view, unlimited = {}, PC.view(), {}
	if not view.show_misc then return found, unlimited end
	local infinite = PC.infinite()
	local lines, has, families = {}, {}, {}
	for _, g in ipairs(PC.kept_items(PC.player_now)) do
		has[g.key] = true
		lines[#lines + 1] = g
	end
	if view.show_unowned or infinite then
		for _, g in ipairs(PC.known_items()) do
			if not has[g.key] then lines[#lines + 1] = g end
		end
	end
	if infinite then
		for _, g in ipairs(lines) do
			if PC.item_give(g.key) then
				unlimited[g] = true
				if g.family then families[g.family] = true end
			end
		end
	end
	if view.merge_display then
		lines = PC.items_merged(lines)
		for _, g in ipairs(lines) do
			if g.family and families[g.family] then unlimited[g] = true end
		end
	end
	local filter = string.lower(PC.filter_text)
	for _, g in ipairs(lines) do
		if filter == "" or string.find(g.lower, filter, 1, true) then found[#found + 1] = g end
	end
	table.sort(found, by_name)
	return found, unlimited
end

-- The empty containers the cellar has, as lines of the Browse Collection page (asked for in
-- play: the page shows all that is collected), with "Show Misc Items" ticked (asked for in
-- play: they are misc items to a player, though the cellar keeps only their number): each
-- kind there is one of, and with "Show Unowned" ticked the others too, faded; with everything unlimited all
-- of them. The filter box's text is looked for in the name. Each { key, lower, name,
-- container (its kind), count, owned }, in PC.MIX_CONTAINERS' order (List.rows puts them in
-- their places by name).
W.ID.LINE_CONTAINER = 7800   -- + 2 * (its place in PC.MIX_CONTAINERS - 1): its picture's two
local function containers_listed()
	local found, view = {}, PC.view()
	if view.page ~= "view" or not view.show_misc then return found end
	local infinite, filter = PC.infinite(), string.lower(PC.filter_text)
	for i, kind in ipairs(PC.MIX_CONTAINERS) do
		local count = PC.empties[kind] or 0
		local owned = infinite or count > 0
		-- ("Empty" before its name: asked for in play, as a sign of what the line is)
		local name = PC.fill(PC.text.panel.empty_line, { name = PC.text.panel.container[kind] })
		local lower = string.lower(name)
		if (owned or view.show_unowned) and (filter == "" or string.find(lower, filter, 1, true)) then
			found[#found + 1] = { key = "container " .. kind, lower = lower, name = name, container = kind, count = count, owned = owned, n = i }
		end
	end
	return found
end

-- The lines to draw in a list this wide: the substances and the stored items the page and
-- the filter leave, by name, as many to a line as there are columns (rows.cols, each
-- rows.col_w wide). A line is { key (its first cell's), height, cells }. A substance's cell
-- is { name, n (the substance's place among all of them), icon and tint (its picture:
-- PC.substances), percent (how full it is: PC.percent; 0 for one there is none of), owned
-- (whether the cellar has some: PC.owned), s (the substance itself) }; a stored item's
-- { name, item (its line: PC.kept_items), unlimited (there is no end of it) }.
-- The cells are read across a line, then across the next (chosen in play: read down the
-- columns, a list that scrolls up and down had to be scrolled to its end and back to its top
-- for each column).
-- While the mouse is on a Store button, a substance there is none of that storing would give
-- some of is listed too (asked for in play), faded as one there is none of, "0+20%": from what
-- the button under the mouse would give in the last frame (the Store buttons are under the
-- list, drawn after it: PC.ui.store_adds, below).
local function coming(s, adds)
	if not adds then return false end
	for _, id in ipairs(s.ids) do if (adds.materials[id] or 0) > 0 then return true end end
	return false
end
function List.rows(gui, width)
	local cols = math.max(1, math.floor((width + PAD) / (column_w() + PAD)))
	local rows = { cols = cols, col_w = math.floor((width - (cols - 1) * PAD) / cols) }
	local cells = {}
	local hover = PC.ui.store_adds
	for _, s in ipairs(PC.substances_shown()) do
		if PC.listed(s, coming(s, hover)) then
			cells[#cells + 1] = { key = s.id, lower = s.lower, name = s.name, n = s.n, icon = s.icon, tint = s.tint, percent = PC.percent(s), owned = PC.owned(s), s = s }
		end
	end
	-- (the substances are by name already: the items and the containers, put in order by name
	-- among themselves, take their places among them)
	local items, unlimited = items_listed()
	local others = {}
	for _, g in ipairs(items) do others[#others + 1] = { key = "item " .. g.key, lower = g.lower, name = g.name, item = g, unlimited = unlimited[g] == true } end
	for _, c in ipairs(containers_listed()) do others[#others + 1] = c end
	table.sort(others, by_name)
	local at, merged = 1, {}
	for _, cell in ipairs(cells) do
		while others[at] and others[at].lower < cell.lower do
			merged[#merged + 1] = others[at]
			at = at + 1
		end
		merged[#merged + 1] = cell
	end
	for i = at, #others do merged[#merged + 1] = others[i] end
	listed_now = #merged
	local row
	for _, cell in ipairs(merged) do
		if not row or #row.cells == cols then
			row = { key = cell.key, height = LINE_H, cells = {} }
			rows[#rows + 1] = row
		end
		row.cells[#row.cells + 1] = cell
	end
	return rows
end

-- The list's least width: room for a picture and the names' least.
function List.min_width(gui)
	return ICON_W + USUAL_TEXT_W
end

function List.width_for_text(text_w) return ICON_W + text_w end

-- Heights, each with the space above the first line: what these lines take; the least a list
-- of them is given (room for one line); and what n lines take.
function List.height(rows) return #rows * LINE_H + PAD end
function List.least_height(rows) return LINE_H + PAD end
function List.height_of_lines(n) return n * LINE_H + PAD end

function List.gutter() return View.gutter() end

-- The panel's padding, for what else the mod draws in the panel (files/ui/store.lua).
function List.padding() return PAD end

-- An empty container's picture, as the list has a line's (its outline, and the picture in
-- its own greys, as the game shows an empty flask), for the count of empty ones in a Mix
-- page's row (files/ui/store.lua). kind: one of PC.CONTAINERS; id: the first of its two widget
-- IDs.
-- (For the large picture of the Mix page, files/ui/mix.lua: the outlines' files and their tint,
-- and how bright the game draws a flask's picture; for what else is faded as one there is
-- none of, how faded.)
List.OUTLINE, List.OUTLINE_TINT, List.DIMMED = OUTLINE, OUTLINE_TINT, DIMMED
List.UNOWNED_ALPHA = UNOWNED_ALPHA
-- On the Mix page (the containers' grid and the large picture) the beer bottle and the pouch
-- are drawn as tall as the flask (asked for in play): what is seen of each, its outline
-- included, is 14 rows of the flask's 16, 10 of the bottle's and 16 of the pouch's, all
-- centred on the picture's middle. List.matched(kind, x, y, scale): where to draw the
-- picture of a square 16 * scale wide at x, y, and at what scale, for that.
local MATCHED = { bottle = 14 / 10, pouch = 14 / 16 }
function List.matched(kind, x, y, scale)
	local k = MATCHED[kind] or 1
	local off = 8 * scale * (1 - k)
	return x + off, y + off, scale * k
end
-- (alpha: 1 unless given; one the cellar has none of is faded. outline: the outline's tint, the
-- list's unless given)
function List.draw_empty(gui, id, x, y, kind, z, alpha, scale, outline, matched)
	if matched then x, y, scale = List.matched(kind, x, y, scale or 1) end
	W.image(gui, id, x, y, OUTLINE[kind], alpha or 1, z, outline or OUTLINE_TINT, scale)
	W.image(gui, id + 1, x, y, ICON[kind], alpha or 1, z, GLASS, scale)
end

-- A flask or pouch with something in it (kind: one of PC.CONTAINERS) as a line's picture is
-- drawn, filled with what it holds (contents: by material id, how much) to how full it is, in
-- the colour of what it holds most of; scale times its size. The jar, the beer bottle and the
-- alchemist's flask have no pictures cut at the fill levels: they are drawn whole, in the colour.
-- id: the first of its three widget IDs.
function List.draw_container(gui, id, x, y, kind, contents, z, alpha, scale)
	local most, total = nil, 0
	for mid, n in pairs(contents) do
		total = total + n
		if not most or n > contents[most] or (n == contents[most] and mid < most) then most = mid end
	end
	if total <= 0 then return List.draw_empty(gui, id, x, y, kind, z, alpha, scale) end
	local s = PC.substance_of(most)
	local t = s and s.tint or W.WHITE
	local tint = { t[1] * DIMMED, t[2] * DIMMED, t[3] * DIMMED }
	local icon = ({ flask = "flask", cocktail = "flask", pouch = "pouch" })[kind]
	W.image(gui, id, x, y, OUTLINE[kind], alpha or 1, z, OUTLINE_TINT, scale)
	if icon then
		local at = fill_row(total / PC.CAPACITY[kind])
		W.image(gui, id + 1, x, y, cut(icon, at, "top"), alpha or 1, z, GLASS, scale)
		W.image(gui, id + 2, x, y, cut(icon, at, "fill"), alpha or 1, z, tint, scale)
	else
		W.image(gui, id + 1, x, y, ICON[kind], alpha or 1, z, tint, scale)
	end
end

-- A number with what something would change in it after it (asked for in play: more in
-- green, less in red): template's {change} is where the changes go ("{percent}{change}%":
-- "66-50%", "66-50+40%"), values fill the rest, changes is a list of signed numbers (0 left
-- out). Returns its parts, each { text, color } (one part while nothing changes).
List.ADDED, List.TAKEN = { 0.45, 1, 0.45 }, { 1, 0.45, 0.45 }
function List.changed(template, values, changes, color)
	local at = string.find(template, "{change}", 1, true)
	if not at then return { { PC.fill(template, values), color } } end
	local parts, after = { { PC.fill(string.sub(template, 1, at - 1), values), color } }, PC.fill(string.sub(template, at + #"{change}"), values)
	for _, n in ipairs(changes or {}) do
		if n > 0 then parts[#parts + 1] = { PC.fill(PC.text.panel.added, { n = n }), List.ADDED }
		elseif n < 0 then parts[#parts + 1] = { PC.fill(PC.text.panel.taken, { n = -n }), List.TAKEN } end
	end
	if #parts == 1 then parts[1][1] = parts[1][1] .. after
	elseif after ~= "" then parts[#parts + 1] = { after, color } end
	return parts
end
function List.changed_width(gui, parts)
	local w = 0
	for _, p in ipairs(parts) do w = w + W.text_width(gui, p[1]) end
	return w
end
function List.draw_changed(gui, x, y, parts, z)
	for _, p in ipairs(parts) do
		if p[1] ~= "" then W.text(gui, x, y, p[1], p[2], z) end
		x = x + W.text_width(gui, p[1])
	end
end
-- What the list says with no line (asked for in play). That all items are hidden (on another
-- page than Browse Collection: all materials or misc items), only when some are: on the Browse Collection page with "Show Unowned" ticked (its boxes or the filter
-- box's text leave nothing of all there is), and on any page while the cellar holds something
-- of what the page is for (Browse Collection: anything; the Mix page: any material;
-- Retrieve: the misc items), which the boxes or the text then leave out. Otherwise what the
-- cellar has none of, by the page: what a page lists by itself is no filter here.
local TYPE_BOXES = { "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }
local function none_text()
	local view = PC.view()
	local hidden = PC.text.panel.list_hidden[view.page]
	if view.page == "view" and view.show_unowned then return hidden end
	local lists = {}   -- the page's kinds, whatever its boxes say
	for _, box in ipairs(TYPE_BOXES) do lists[box] = view.page == "view" or view[box] end
	if lists.show_misc and #PC.kept_items(PC.player_now) > 0 then return hidden end
	if view.page == "view" then
		for _, kind in ipairs(PC.MIX_CONTAINERS) do
			if (PC.empties[kind] or 0) > 0 then return hidden end
		end
	end
	for _, s in ipairs(PC.substances()) do
		if PC.owned(s) then
			for box in pairs(s.shows) do
				if lists[box] then return hidden end
			end
		end
	end
	return PC.text.panel.list_none[view.page]
end

-- What a Store button under the mouse would add to the list's lines (files/ui/store.lua sets
-- it as it draws the Store buttons, which are under the list, so in the last frame):
-- { materials (by id, how much), items (by a line's key, how many) }, or nil.
PC.ui.store_adds = nil

-- Draws the list: its lines and, when they don't all fit, its scroll bar (area: as the kit's
-- View.set takes it). No line is selected, so the list never scrolls by itself.
-- A line's picture and its name are each drawn once all that is seen of them is above the
-- list's bottom edge (the kit's rule: nothing is under the list to hide the rest).
-- With no line, the list says why (none_text, below).
-- When the panel is made wider or narrower and the number of columns changes, the list stays
-- at the substance that was at its top left: the line that one is in now is the top one (the
-- kit keeps how far the list is scrolled in PC.ui.list_goal and PC.ui.list_scroll).
function List.draw(gui, player, rows, area, focus)
	View.set(area)
	local x = area.x + area.inset
	local was = PC.ui.list_cols
	if was and was ~= rows.cols and PC.ui.list_goal then
		local first = math.floor(PC.ui.list_goal / LINE_H + 0.5) * was   -- how many substances are above the top line
		local to = math.floor(first / rows.cols) * LINE_H
		PC.ui.list_goal, PC.ui.list_scroll = to, to
	end
	PC.ui.list_cols = rows.cols
	if #rows == 0 then
		W.text(gui, x, area.y + PAD - TEXT_TOP, none_text(), W.DIM, area.z)
	end
	local scroll = View.scroll(gui, rows, List.height(rows), focus, nil)
	local y = area.y + PAD - scroll   -- the top of what is seen of the first line's picture
	local col_w = rows.col_w
	local pick, m = W.grabbed("pick"), PC.mouse
	local view = PC.view()
	local picking, retrieving = view.pick == true, view.page == "retrieve"
	-- (the Retrieve line under the mouse, for the picture of it in the slot it would go in:
	-- files/ui/store.lua, drawn after the list)
	local retrieve_on = nil
	local infinite = PC.infinite()
	-- (the numbers shown for what is picked, by material id: worked out once a frame, and
	-- again after a slider has changed what is picked)
	local picked_shares = nil
	local adds = PC.ui.store_adds
	PC.ui.store_adds = nil
	local grid_at = math.floor((PAD - 1) / 2)   -- a grid line's place in the space between two rows or columns
	-- A cell's area (asked for in play: moving the mouse across the list goes from one cell to
	-- the next with no gap between them and no place in two): from the grid line before it to
	-- the one after, the line before counted in it, and the same down; the first column's and
	-- row's from the list's own edge, the last column's to it. The last row's ends where a
	-- grid line after it would be: the room under a list shorter than its space is no cell's
	-- (a press there moved the last line's bar, or gave its item back). Its box, the slider's
	-- track: the same inside the grid's lines.
	local function cell_area(i, at, cx, cy)
		local left = i == 1 and area.x or cx - PAD + grid_at
		local right = i == rows.cols and area.x + area.w or cx + col_w + grid_at
		local top = at == 1 and area.y or cy - PAD + grid_at
		local bottom = cy + ICON_SEEN + grid_at
		return left, top, right, bottom
	end
	local function in_area(mx, my, l, t, r, b)
		return mx >= math.max(l, area.x) and mx < math.min(r, area.x + area.w) and my >= math.max(t, area.y) and my < math.min(b, area.y + area.h)
	end
	local box_w, box_h = col_w + PAD - 1, ICON_SEEN + PAD - 1
	if #rows > 0 then
		local bottom = math.min(area.y + area.h, area.y + List.height(rows) - scroll)
		for i = 1, rows.cols - 1 do
			local lx = x + i * (rows.col_w + PAD) - PAD + grid_at
			if bottom > area.y then W.rect(gui, W.ID.GRID_COLUMN + i, lx, area.y, 1, bottom - area.y, GRID_ALPHA, area.z + 4, GRID_TINT) end
		end
	end
	local list_w = rows.cols * rows.col_w + (rows.cols - 1) * PAD
	for at, row in ipairs(rows) do
		if at < #rows and View.shown(y + ICON_SEEN + grid_at, 1) then
			W.rect(gui, W.ID.GRID_ROW + at, x, y + ICON_SEEN + grid_at, list_w, 1, GRID_ALPHA, area.z + 5, GRID_TINT)
		end
		local icons, names = View.shown(y, ICON_SEEN), View.shown(y + TEXT_DOWN, TEXT_SEEN)
		local box_y = y - PAD + grid_at + 1
		-- (a bar: drawn as far as it is above the list's bottom, cut there, so that a line at
		-- the bottom edge whose slider can be set has it, seen in play: its box is a pixel
		-- taller than its picture. What is above the list's top is hidden behind the panel's
		-- top part)
		local bar_h = math.min(box_h, area.y + area.h - box_y)
		local bars = bar_h > 0 and box_y + box_h > area.y
		for i, cell in ipairs(row.cells) do
			local cx = x + (i - 1) * (rows.col_w + PAD)
			local l, t, r, b = cell_area(i, at, cx, y)
			local box_x = cx - PAD + grid_at + 1
			if cell.container then
				-- an empty container (Browse Collection): its picture as the list's flask and
				-- pouch are drawn, empty; its name; how many there are, or the sign for no end
				-- of them; one there is none of faded, its name and number grey, as an item's.
				-- Its tooltip names its file in the game, as an item's names its own
				local owned = cell.owned
				if icons then
					List.draw_empty(gui, W.ID.LINE_CONTAINER + 2 * (cell.n - 1), cx, y, cell.container, area.z, owned and 1 or UNOWNED_ALPHA)
				end
				if names then
					local count = List.changed(PC.text.panel.item_count, { n = infinite and PC.text.panel.infinite or cell.count }, {}, owned and W.LABEL or W.DIM)
					local name = fit(gui, cell.name, col_w - ICON_W - List.changed_width(gui, count) - PAD)
					W.text(gui, cx + ICON_W, y + TEXT_DOWN - TEXT_TOP, name, owned and W.WHITE or W.DIM, area.z)
					List.draw_changed(gui, cx + col_w - List.changed_width(gui, count), y + TEXT_DOWN - TEXT_TOP, count, area.z)
					line_tip(cell.key, cell.name, name, function()
						local names = file_names({ PC.CONTAINER_FILES[cell.container] })
						return #names > 0 and { PC.fill(PC.text.panel.line_file, { file = names[1] }) } or nil
					end, cx, y, col_w, m ~= nil and in_area(m[1], m[2], l, t, r, b))
				end
			elseif cell.item then
				-- an item: its picture as large as fits the 16 x 16, in their middle; its
				-- name; how many there are, or the sign for no end of it; one there is none
				-- of faded, its name and its number, x0, grey. The number is at the cell's
				-- right end, as a substance's is. On the Retrieve page the line under the mouse is lit, and a press on
				-- it gives one back
				local g = cell.item
				local owned = g.count > 0 or cell.unlimited
				local on = owned and retrieving and View.mouse_in() and m ~= nil and in_area(m[1], m[2], l, t, r, b)
				if on then retrieve_on = g end
				if on and PC.buttons.pressed then PC.retrieve(player, g.key) end
				if icons and g.sprite then
					local w, h = GuiGetImageDimensions(gui, g.sprite, 1)
					local scale = math.min(1, ICON_SEEN / math.max(w or 1, h or 1, 1))
					W.image(gui, item_id(g.key), cx + (ICON_SEEN - (w or 0) * scale) / 2, y + (ICON_SEEN - (h or 0) * scale) / 2, g.sprite, owned and 1 or UNOWNED_ALPHA, area.z, nil, scale)
				end
				if names then
					-- (with what storing would add, and the one a click on it would give back)
					local changes = { adds and adds.items[g.key] or 0, on and -1 or 0 }
					local count = List.changed(PC.text.panel.item_count, { n = cell.unlimited and PC.text.panel.infinite or g.count }, changes, owned and W.LABEL or W.DIM)
					local name_w = col_w - ICON_W - List.changed_width(gui, count) - PAD
					local name = fit(gui, g.name, name_w)
					local merged = not retrieving and includes(g.name, g.members) ~= nil
					W.text(gui, cx + ICON_W, y + TEXT_DOWN - TEXT_TOP, name, (not owned and (merged and MERGED_DIM or W.DIM)) or (on and W.VIEW) or (merged and MERGED) or W.WHITE, area.z)
					List.draw_changed(gui, cx + col_w - List.changed_width(gui, count), y + TEXT_DOWN - TEXT_TOP, count, area.z)
					line_tip(cell.key, g.name, name, function()
						if retrieving then
							-- (every item's tooltip there ends with what a click does: asked for in play)
							if not owned then return nil end
							local lines = under(PC.text.panel.next_out, PC.retrieve_state(g)) or {}
							lines[#lines + 1] = PC.text.panel.click_retrieve
							return lines
						end
						if picking then return includes(g.name, g.members) end
						return with_files(g.name, g)
					end, cx, y, col_w, m ~= nil and in_area(m[1], m[2], l, t, r, b))
				end
			else
				local owned = cell.owned
				if picking and owned and m then
					-- the slider: a press in the cell holds the mouse, and the amount follows it
					-- from then
					if not pick and PC.buttons.pressed and View.mouse_in() and in_area(m[1], m[2], l, t, r, b) then
						pick = { n = cell.n }
						W.grab("pick", pick)
						PC.sound("slider")
					end
					if pick and pick.n == cell.n and PC.buttons.left then
						-- (a tick for each tenth of the container crossed, PC.SOUNDS: files/core.lua)
						local holds = PC.room()
						local tenth = math.floor(PC.picked_of(cell.s) * 10 / holds)
						PC.set_picked(cell.s, amount_at(cell.s, m[1], box_x, box_w))
						picked_shares = nil
						if pick.tenth and math.floor(PC.picked_of(cell.s) * 10 / holds) ~= tenth then PC.sound("slider") end
						pick.tenth = true
					end
				end
				local picked = picking and owned and PC.picked_of(cell.s) or 0
				if picking and owned and bars then
					-- (each bar on a layer of its own, behind the picture and the name)
					local holds = PC.room()
					local id = W.ID.LINE_ICON + IDS * cell.n
					local has_w = infinite and box_w or math.max(1, math.floor(box_w * math.min(PC.amount(cell.s) / holds, 1) + 0.5))
					W.rect(gui, id + 3, box_x, box_y, has_w, bar_h, BAR_HAS_ALPHA, area.z + 3, BAR_HAS)
					if picked > 0 then
						local picked_w = math.max(1, math.floor(box_w * math.min(picked / holds, 1) + 0.5))
						W.rect(gui, id + 4, box_x, box_y, picked_w, bar_h, BAR_PICKED_ALPHA, area.z + 2, BAR_PICKED)
					end
				end
				if icons then
					-- (the outline's pixels are all outside the picture's, and the picture's two parts
					-- are different rows of it, so all are on one layer)
					local id = W.ID.LINE_ICON + IDS * cell.n
					W.image(gui, id, cx, y, OUTLINE[cell.icon], owned and 1 or UNOWNED_ALPHA, area.z, OUTLINE_TINT)
					if owned then
						-- (as full as the container drawn would be, a pouch by what a pouch holds:
						-- asked for in play, full only at 150%; the number beside it is of a Potion)
						local holds = PC.CAPACITY[cell.icon == "pouch" and "pouch" or "flask"]
						local at = fill_row(infinite and 1 or PC.amount(cell.s) / holds)
						local t = cell.tint or W.WHITE
						W.image(gui, id + 1, cx, y, cut(cell.icon, at, "top"), 1, area.z, GLASS)
						W.image(gui, id + 2, cx, y, cut(cell.icon, at, "fill"), 1, area.z, { t[1] * DIMMED, t[2] * DIMMED, t[3] * DIMMED })
					else
						W.image(gui, id + 1, cx, y, ICON[cell.icon], UNOWNED_ALPHA, area.z, cell.tint)
					end
				end
				if names then
					-- how full it is, at the cell's right end (asked for in play: the numbers of a
					-- column end in one line, now that the cells have lines between them), with
					-- how much is picked before it if any is; the name is cut to leave it room and
					-- the padding. One there is none of: 0%, grey as its name is
					-- (with no end of it: the sign for that in place of the number)
					-- (what is picked of it in red, what storing would add in green)
					local full = infinite and PC.text.panel.infinite or cell.percent
					local added = 0
					if adds then
						for _, id in ipairs(cell.s.ids) do added = added + (adds.materials[id] or 0) end
					end
					-- (what is picked: the lines' numbers add up to the mixture's share of a
					-- flask, PC.shares; a line of several materials has theirs together)
					local picked_shown = 0
					if picked > 0 then
						picked_shares = picked_shares or PC.picked_shares(PC.MEASURE)
						for _, id in ipairs(cell.s.ids) do picked_shown = picked_shown + (picked_shares[id] or 0) end
					end
					local changes = { -picked_shown, added > 0 and PC.percent_of(added) or 0 }
					local percent = List.changed(PC.text.panel.percent, { percent = full }, changes, owned and W.LABEL or W.DIM)
					local name = fit(gui, cell.name, col_w - ICON_W - List.changed_width(gui, percent) - PAD)
					local merged = includes(cell.name, cell.s.members) ~= nil
					W.text(gui, cx + ICON_W, y + TEXT_DOWN - TEXT_TOP, name, owned and (merged and MERGED or W.WHITE) or (merged and MERGED_DIM or W.DIM), area.z)
					List.draw_changed(gui, cx + col_w - List.changed_width(gui, percent), y + TEXT_DOWN - TEXT_TOP, percent, area.z)
					line_tip(cell.key, cell.name, name, function()
						if picking then return includes(cell.name, cell.s.members) end
						return with_ids(cell.name, cell.s)
					end, cx, y, col_w, m ~= nil and in_area(m[1], m[2], l, t, r, b))
				end
			end
		end
		y = y + row.height
	end
	PC.ui.retrieve_on = retrieve_on
end
