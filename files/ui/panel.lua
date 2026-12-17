-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, resizing, the title bar with its two buttons, the
-- background, and the drawing of the search box and the boxes); this file tells it the
-- cellar's part: under the title bar the pages' names and the page's own lines (pages.lua),
-- the filter box, the Store Items page's boxes (asked for in play: "Show gases", "Show
-- liquids", "Show solids", "Show misc items", "Show unowned", "Merge '- Functional'
-- variants", "Merge '(Display)' variants"; the other pages have none), and the list (list.lua).

local W = PC.widgets

-- Its usual place and size, until they are chosen in play: left of where the sister mod's
-- panel begins in its usual place (x 385), and wide enough for two columns of the list (the
-- panel is at its best wide: said in play; the pages' names then take two lines). The game
-- has more substances than fit, so the list scrolls and the panel is wider by the scroll
-- bar's gutter, on its right: 6 at the usual padding, which puts its border's end at 381.
local PANEL_RIGHT = 375    -- the right end of its border, in its usual place, without the scroll bar's gutter
local PANEL_TOP = 30       -- its top, in its usual place
local COLUMNS = 2
local PANEL_TEXT_W = COLUMNS * PC.list.COLUMN_TEXT_W + (COLUMNS - 1) * (PC.list.PICTURE_SIZE + 2 * 4)   -- how wide its usual width leaves the names (at the usual padding, 4)
-- Its usual height: room for this many lines of the list. On the Store Items page with its
-- options shown, the part above the list is about 190 tall at the usual padding (the title
-- bar, the pages' names, the three lines of store.lua, the filter box, seven boxes), and a
-- line 20 (tests/scroll.lua checks the panel is on the screen).
local PANEL_LINES = 6

-- Its usual layer: in front of the game's own tooltips, the one of a wand in the inventory
-- among them (asked for in play: under the mouse on a wand, that tooltip covered the panel).
-- The game's tooltips are in front of layers down to -500 and behind -1000 (the kit's
-- widgets.lua), and the kit draws the panel's parts from 30 behind its layer to 60 in front.
-- The kit reads the usual layer each frame, so it is set here, for this mod.
W.Z_PANEL_USUAL = -1100

-- The boxes' widget IDs (the kit's are below 800; the list's are from 3000).
W.ID.SHOW_LIQUIDS, W.ID.SHOW_SOLIDS, W.ID.MERGE_DISPLAY, W.ID.MERGE_FUNCTIONAL, W.ID.SHOW_UNOWNED = 2100, 2101, 2102, 2103, 2104
W.ID.SHOW_GASES, W.ID.SHOW_MISC = 2105, 2106
-- disabled_by: the box whose tick leaves this one nothing to say; while that one is ticked
-- this one can't be changed, and is drawn faint, ticked or not as it is kept.
local function a_box(id, setting, disabled_by)
	return { id = id, name = PC.text.name[setting], on = function() return PC.box(setting) end,
		set = function(player, on) PC.set_box(setting, on) end,
		disabled = disabled_by and function() return PC.box(disabled_by) end or nil }
end

-- The Store Items page's boxes, in the order asked for in play: what is listed, then how.
local STORE_BOXES = {
	a_box(W.ID.SHOW_GASES, "show_gases"),
	a_box(W.ID.SHOW_LIQUIDS, "show_liquids"),
	a_box(W.ID.SHOW_SOLIDS, "show_solids"),
	a_box(W.ID.SHOW_MISC, "show_misc"),
	a_box(W.ID.SHOW_UNOWNED, "show_unowned"),
	a_box(W.ID.MERGE_FUNCTIONAL, "merge_functional"),
	-- (with all the materials of a name as one line, their colours are in it either way:
	-- asked for in play, with its tick kept as it is)
	a_box(W.ID.MERGE_DISPLAY, "merge_display", "merge_functional"),
}
-- The boxes of the page shown: the kit draws the ones in this list, which is filled anew
-- before each frame's drawing (files/game.lua).
local boxes = {}
function PC.page_boxes()
	for i = #boxes, 1, -1 do boxes[i] = nil end
	if PC.page() == "store" then
		for i, box in ipairs(STORE_BOXES) do boxes[i] = box end
	end
end
PC.page_boxes()

PC.set_panel({
	usual = { right = PANEL_RIGHT, top = PANEL_TOP, text_w = PANEL_TEXT_W, lines = PANEL_LINES },
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
	},
	top = PC.top_part,
	boxes = boxes,
	list = PC.list,
})
