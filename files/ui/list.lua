-- Potion Cellar: the list in the panel: one line for each substance the filter box's text
-- and the panel's boxes leave: its picture (a flask or a pouch of it: asked for in play), then
-- its name in grey (nothing is stored yet, so every one is as a thing you have none of). A
-- line has no tooltip: one with the material's id covered the names under it (taken out in
-- play). The panel (the panel kit's: files/kit/panel.lua) gives the list its place and size and
-- draws what is around it; what it uses from here is PC.list, which files/ui/panel.lua hands
-- to it. The list's scrolling and its scroll bar are the kit's too (files/kit/list_view.lua).

local W = PC.widgets
local View = PC.list_view

PC.list = PC.list or {}
local List = PC.list

local TEXT_TOP, TEXT_INK = W.TEXT_TOP, W.TEXT_INK
local TEXT_SEEN = TEXT_INK + 2   -- what is seen of a line, from its letters' top: the letters and the tails of g and p
local USUAL_TEXT_W = 56          -- the least width for the names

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

-- A line's pictures: two IDs for each substance, by its place among all of them: its
-- outline's, then its picture's.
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
local fitted, fitted_w = {}, nil
local function fit(gui, name, w)
	if fitted_w ~= w then fitted, fitted_w = {}, w end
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

-- The lines to draw: the substances the boxes and the filter leave, each { key (its
-- material), height, name, n (its place among all the substances), icon and tint (its
-- picture: PC.substances) }.
function List.rows(gui, width)
	local rows = {}
	for _, s in ipairs(PC.substances_shown()) do
		if PC.listed(s) then
			rows[#rows + 1] = { key = s.id, height = LINE_H, name = s.name, n = s.n, icon = s.icon, tint = s.tint }
		end
	end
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

-- Draws the list: its lines and, when they don't all fit, its scroll bar (area: as the kit's
-- View.set takes it). No line is selected, so the list never scrolls by itself.
-- A line's picture and its name are each drawn once all that is seen of them is above the
-- list's bottom edge (the kit's rule: nothing is under the list to hide the rest).
-- With no line, the list says why: both of "Show potions" and "Show powders" unticked, or
-- the filter box's text.
function List.draw(gui, player, rows, area, focus)
	View.set(area)
	local x, w = area.x + area.inset, area.w - 2 * area.inset
	if #rows == 0 then
		local hidden = not PC.box("show_potions") and not PC.box("show_powders")
		W.text(gui, x, area.y + PAD - TEXT_TOP, hidden and PC.text.panel.list_hidden or PC.text.panel.list_empty, W.DIM, area.z)
	end
	local scroll = View.scroll(gui, rows, List.height(rows), focus, nil)
	local y = area.y + PAD - scroll   -- the top of what is seen of the first line's picture
	for _, row in ipairs(rows) do
		if View.shown(y, ICON_SEEN) then
			-- (the outline's pixels are all outside the picture's, so the two are on one layer)
			W.image(gui, W.ID.LINE_ICON + 2 * row.n, x, y, OUTLINE[row.icon], 1, area.z, OUTLINE_TINT)
			W.image(gui, W.ID.LINE_ICON + 2 * row.n + 1, x, y, ICON[row.icon], 1, area.z, row.tint)
		end
		if View.shown(y + TEXT_DOWN, TEXT_SEEN) then
			W.text(gui, x + ICON_W, y + TEXT_DOWN - TEXT_TOP, fit(gui, row.name, w - ICON_W), W.DIM, area.z)
		end
		y = y + row.height
	end
end
