-- Potion Cellar: what its panel holds. The panel itself is the panel kit's
-- (files/kit/panel.lua: its place and size, its title, the background, and the drawing of the
-- search box and the boxes); this file tells it the cellar's part: at its top the pages'
-- names and the page's own lines (pages.lua), the filter box, the Store Items page's boxes (asked for in play: "Show Gases", "Show
-- liquids", "Show Powders", "Show Misc Items", "Show Unowned", "Merge Functionally Identical Items";
-- the other pages have none), and the list (list.lua).

local W = PC.widgets

-- Its place and size, which don't change (the panel is fixed): over the screen (the panel is
-- at its best wide: said in play), its border the same way from the screen's left, right and
-- bottom edges, and its top under what the game has at the top of the screen, the money's
-- line too, with its title above it clear of that line (where it was put in play; the kit
-- works the rest out from the screen's size). The margin is the one its bottom was given in
-- play, so that on the game's own screen the list's last line in view is whole.
local PANEL_MARGIN = 10    -- from the screen's left, right and bottom edges to its border
local PANEL_TOP = 69       -- its top, in its usual place
local usual = { margin = PANEL_MARGIN, top = PANEL_TOP }

-- Its usual layer: in front of the game's own tooltips, the one of a wand in the inventory
-- among them (asked for in play: under the mouse on a wand, that tooltip covered the panel).
-- The game's tooltips are in front of layers down to -500 and behind -1000 (the kit's
-- widgets.lua), and the kit draws the panel's parts from 30 behind its layer to 60 in front.
-- The kit reads the usual layer each frame, so it is set here, for this mod.
W.Z_PANEL_USUAL = -1100

-- The boxes' widget IDs (the kit's are below 800; the list's are from 3000).
W.ID.SHOW_LIQUIDS, W.ID.SHOW_SOLIDS, W.ID.MERGE_DISPLAY, W.ID.SHOW_UNOWNED = 2100, 2101, 2102, 2104
W.ID.SHOW_GASES, W.ID.SHOW_MISC = 2105, 2106
-- (a box that says what is listed has its short name, after the line's label "Filter By Type:")
local function a_box(id, setting, group, disabled)
	return { id = id, name = PC.text.panel.show_box[setting] or PC.text.name[setting], group = group, on = function() return PC.box(setting) end,
		set = function(player, on) PC.set_box(setting, on) end, disabled = disabled }
end

-- The Store Items page's boxes, in the order asked for in play: what is listed, then how.
-- The four that say what is listed share a line, and the other two another (asked for in
-- play), each going on on the next line where the panel's width hasn't room (the kit's
-- groups of boxes). The first line reads "Filter By Type: [x] Gases  [x] Liquids  [x] Powders  [x] Misc"
-- (asked for in play: the kit's label of a group).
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
	-- (asked for in play: no title bar, the panel's title above it as the inventory's WANDS
	-- and ITEMS are; not moved, resized or collapsed; the filter box and the boxes always
	-- shown, with no line between them and the pages' part)
	fixed = true,
	filter = {
		text = function() return PC.filter_text end,
		set = function(player, text) PC.set_filter(text) end,
	},
	top = PC.top_part,
	boxes = boxes,
	list = PC.list,
})
