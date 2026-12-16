-- Potion Cellar: the list in the panel: the substances the filter box's text and the panel's
-- boxes leave, each with its picture (a flask or a pouch of it: asked for in play), then its
-- name, and right after the name how full it is (it was at the column's right end, nearer
-- the next column's picture than its own name: moved in play). One there is none of is faded, its name grey, with
-- no number (asked for in play: as a spell you have none of is in the sister mod). They are
-- in as many columns as the panel's width has room for (asked for in play), read across and
-- then down. A substance has no tooltip: one with the material's id covered the names under
-- it (taken out in play). The panel (the panel kit's: files/kit/panel.lua) gives the list its place and size and
-- draws what is around it; what it uses from here is PC.list, which files/ui/panel.lua hands
-- to it. The list's scrolling and its scroll bar are the kit's too (files/kit/list_view.lua).

local W = PC.widgets
local View = PC.list_view

PC.list = PC.list or {}
local List = PC.list

local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK
local TEXT_SEEN = TEXT_INK + 2   -- what is seen of a line, from its letters' top: the letters and the tails of g and p
local USUAL_TEXT_W = 56          -- the least width for the names
-- A column: the list has as many as its width has room for with the names this wide in each
-- (the panel's usual width is one such column: files/ui/panel.lua), PAD between one column's
-- names and the next one's pictures. The columns share the list's width alike, so the names
-- have this much or more, but in a list narrower than one such column.
List.COLUMN_TEXT_W = 110

-- A line's picture. The game's flask and the mod's pouch are both 16 x 16 with clear edges:
-- the pouch is the middle 14 x 14, the flask less (10 x 12, in the middle too). Around each
-- is a line one pixel wide, in the tan of the panel's border, so that a dark one is seen on
-- the panel's black (asked for in play: a flask of Instant Deathium is black); it is a
-- picture of its own, of the same size, and with it the pouch fills the 16 x 16. So a line is
-- 16 tall and its picture's column 16 wide, and the name's letters, 6 tall, are in the
-- middle of the 16.
local ICON = { flask = "data/ui_gfx/items/potion.png", pouch = PC.kit.gfx .. "pouch.png" }
local OUTLINE = { flask = PC.kit.gfx .. "flask_outline.png", pouch = PC.kit.gfx .. "pouch_outline.png" }
local OUTLINE_TINT = W.PANEL_EDGE
local ICON_SEEN = 16
local TEXT_DOWN = 5
local BUTTONS_W = 14             -- the title bar's two buttons, 7 wide each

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

-- A line's pictures: three IDs for each substance, by its place among all of them: its
-- outline's, then its picture's (one there is none of), or its picture's two parts'.
W.ID.LINE_ICON = 3000

-- What depends on the panel's padding, PAD (a mod setting; the panel gives it here each frame).
local PAD          -- the measure itself
local LINE_H       -- from one line's picture to the next's: PAD between what is seen of them
local ICON_W       -- the picture's column and PAD between it and the name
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

-- The lines to draw in a list this wide: the substances the boxes and the filter leave, in
-- their order, as many to a line as there are columns (rows.cols, each rows.col_w wide). A
-- line is { key (its first substance's material), height, cells }, and a cell { name, n (the
-- substance's place among all of them), icon and tint (its picture: PC.substances), percent
-- (how full it is: PC.percent; 0 for one there is none of) }. rows.none_by_name: there are
-- no lines only because of the filter box's text.
function List.rows(gui, width)
	local cols = math.max(1, math.floor((width + PAD) / (ICON_W + List.COLUMN_TEXT_W + PAD)))
	local rows = { cols = cols, col_w = math.floor((width - (cols - 1) * PAD) / cols) }
	local row
	for _, s in ipairs(PC.substances_shown()) do
		if PC.listed(s) then
			if not row or #row.cells == cols then
				row = { key = s.id, height = LINE_H, cells = {} }
				rows[#rows + 1] = row
			end
			row.cells[#row.cells + 1] = { name = s.name, n = s.n, icon = s.icon, tint = s.tint, percent = PC.percent(s) }
		elseif PC.boxes_list(s) then
			rows.none_by_name = true
		end
	end
	rows.none_by_name = rows.none_by_name and #rows == 0
	return rows
end

-- The list's least width: room for a picture and the names' least, and for the panel's title beside the
-- title bar's two buttons (the panel has PAD - 1 at each side of the list; the title bar has
-- PAD before the title, between it and the buttons, between them and after them).
function List.min_width(gui)
	local for_title = W.text_width(gui, PC.text.panel.title) + BUTTONS_W + 4 * PAD - 2 * (PAD - 1)
	return math.max(ICON_W + USUAL_TEXT_W, for_title)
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

-- An empty flask's or pouch's picture, as the list has a line's (its outline, and the
-- picture in its own greys, as the game shows an empty flask), for the count of empty ones
-- under the title bar. kind: "flask" or "pouch"; id: the first of its two widget IDs. Text
-- beside it is List.PICTURE_TEXT_DOWN under its top, as a line's name is.
List.PICTURE_SIZE, List.PICTURE_TEXT_DOWN = ICON_SEEN, TEXT_DOWN
function List.draw_empty(gui, id, x, y, kind, z)
	W.image(gui, id, x, y, OUTLINE[kind], 1, z, OUTLINE_TINT)
	W.image(gui, id + 1, x, y, ICON[kind], 1, z, GLASS)
end

-- Draws the list: its lines and, when they don't all fit, its scroll bar (area: as the kit's
-- View.set takes it). No line is selected, so the list never scrolls by itself.
-- A line's picture and its name are each drawn once all that is seen of them is above the
-- list's bottom edge (the kit's rule: nothing is under the list to hide the rest).
-- With no line, the list says why: the filter box's text (the boxes alone would leave some),
-- or the boxes.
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
		W.text(gui, x, area.y + PAD - TEXT_TOP, rows.none_by_name and PC.text.panel.list_empty or PC.text.panel.list_hidden, W.DIM, area.z)
	end
	local scroll = View.scroll(gui, rows, List.height(rows), focus, nil)
	local y = area.y + PAD - scroll   -- the top of what is seen of the first line's picture
	for _, row in ipairs(rows) do
		local icons, names = View.shown(y, ICON_SEEN), View.shown(y + TEXT_DOWN, TEXT_SEEN)
		for i, cell in ipairs(row.cells) do
			local cx = x + (i - 1) * (rows.col_w + PAD)
			local owned = cell.percent > 0
			if icons then
				-- (the outline's pixels are all outside the picture's, and the picture's two parts
				-- are different rows of it, so all are on one layer)
				local id = W.ID.LINE_ICON + 3 * cell.n
				W.image(gui, id, cx, y, OUTLINE[cell.icon], owned and 1 or UNOWNED_ALPHA, area.z, OUTLINE_TINT)
				if owned then
					local at = fill_row(cell.percent / 100)
					local t = cell.tint or W.WHITE
					W.image(gui, id + 1, cx, y, cut(cell.icon, at, "top"), 1, area.z, GLASS)
					W.image(gui, id + 2, cx, y, cut(cell.icon, at, "fill"), 1, area.z, { t[1] * DIMMED, t[2] * DIMMED, t[3] * DIMMED })
				else
					W.image(gui, id + 1, cx, y, ICON[cell.icon], UNOWNED_ALPHA, area.z, cell.tint)
				end
			end
			if names then
				local name_w = rows.col_w - ICON_W
				local percent, percent_w
				if owned then
					-- how full it is, the padding after the name; the name is cut to leave it room
					percent = PC.fill(PC.text.panel.percent, { percent = cell.percent })
					percent_w = W.text_width(gui, percent)
					name_w = name_w - percent_w - PAD
				end
				local name = fit(gui, cell.name, name_w)
				W.text(gui, cx + ICON_W, y + TEXT_DOWN - TEXT_TOP, name, owned and W.WHITE or W.DIM, area.z)
				if owned then
					W.text(gui, cx + ICON_W + W.text_width(gui, name) + PAD, y + TEXT_DOWN - TEXT_TOP, percent, W.LABEL, area.z)
				end
			end
		end
		y = y + row.height
	end
end
