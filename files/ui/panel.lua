-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, resizing, the title bar with its two buttons, the
-- background, and the drawing of the search box and the boxes); this file tells it the
-- cellar's part: under the title bar the pages' names and the page's own lines (pages.lua),
-- the filter box, the Store Items page's boxes (asked for in play: "Show Gases", "Show
-- liquids", "Show Solids", "Show Misc Items", "Show Unowned", "Merge Variants";
-- the other pages have none), and the list (list.lua).

local W = PC.widgets

-- Its usual place and size, until they are chosen in play: left of where the sister mod's
-- panel begins in its usual place (x 385), and wide enough for two columns of the list (the
-- panel is at its best wide: said in play; the pages' names then take two lines). The game
-- has more substances than fit, so the list scrolls and the panel is wider by the scroll
-- bar's gutter, on its right: 6 at the usual padding, which puts its border's end at 381.
local PANEL_RIGHT = 375    -- the right end of its border, in its usual place, without the scroll bar's gutter
local PANEL_TOP = 30       -- its top, in its usual place
local COLUMNS = 2
-- (how wide its usual width leaves the names, at the usual padding, 4: worked out again once
-- the list has measured its columns, PC.usual_columns)
local usual = { right = PANEL_RIGHT, top = PANEL_TOP, text_w = 0, lines = 0 }
function PC.usual_columns()
	usual.text_w = COLUMNS * PC.list.COLUMN_TEXT_W + (COLUMNS - 1) * (PC.list.PICTURE_SIZE + 2 * 4)
end
PC.usual_columns()
-- Its usual height: room for this many lines of the list. On the Store Items page with its
-- options shown, the part above the list is about 150 tall at the usual padding (the title
-- bar, the pages' names, the two lines of store.lua, the filter box, three lines of boxes,
-- the count), and a line 20 (tests/scroll.lua checks the panel is on the screen).
local PANEL_LINES = 6
usual.lines = PANEL_LINES

-- Its usual layer: in front of the game's own tooltips, the one of a wand in the inventory
-- among them (asked for in play: under the mouse on a wand, that tooltip covered the panel).
-- The game's tooltips are in front of layers down to -500 and behind -1000 (the kit's
-- widgets.lua), and the kit draws the panel's parts from 30 behind its layer to 60 in front.
-- The kit reads the usual layer each frame, so it is set here, for this mod.
W.Z_PANEL_USUAL = -1100

-- The boxes' widget IDs (the kit's are below 800; the list's are from 3000).
W.ID.SHOW_LIQUIDS, W.ID.SHOW_SOLIDS, W.ID.MERGE_DISPLAY, W.ID.SHOW_UNOWNED = 2100, 2101, 2102, 2104
W.ID.SHOW_GASES, W.ID.SHOW_MISC = 2105, 2106
-- (a box that says what is listed has its short name, after the line's label "Show:")
local function a_box(id, setting, group, disabled)
	return { id = id, name = PC.text.panel.show_box[setting] or PC.text.name[setting], group = group, on = function() return PC.box(setting) end,
		set = function(player, on) PC.set_box(setting, on) end, disabled = disabled }
end

-- The Store Items page's boxes, in the order asked for in play: what is listed, then how.
-- The four that say what is listed share a line, and the other two another (asked for in
-- play), each going on on the next line where the panel's width hasn't room (the kit's
-- groups of boxes). The first line reads "Show: [x] Gases  [x] Liquids  [x] Solids  [x] Misc
-- Items" (asked for in play: the kit's label of a group).
local STORE_BOXES = {
	a_box(W.ID.SHOW_GASES, "show_gases", "what"),
	a_box(W.ID.SHOW_LIQUIDS, "show_liquids", "what"),
	a_box(W.ID.SHOW_SOLIDS, "show_solids", "what"),
	a_box(W.ID.SHOW_MISC, "show_misc", "what"),
	-- (with everything unlimited there is nothing the cellar has none of: the box makes no
	-- difference then, so it can't be changed, and keeps its tick)
	a_box(W.ID.SHOW_UNOWNED, "show_unowned", "how", function() return PC.infinite() end),
	a_box(W.ID.MERGE_DISPLAY, "merge_display", "how"),
}
STORE_BOXES[1].label = PC.text.panel.show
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
	usual = usual,
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
	},
	top = PC.top_part,
	boxes = boxes,
	above_list = PC.count_line,
	list = PC.list,
})
