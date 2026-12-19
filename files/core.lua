-- Potion Cellar: what every part of the mod shares that is its own: its version, its text and
-- the filter box's text. The mod settings, the run's values, the log, messages and the mouse
-- buttons are the panel kit's (files/kit/base.lua), which adds them to PC.

PC.VERSION = POTION_CELLAR_VERSION or "?"   -- files/version.lua

-- Every piece of text a player reads in the game is in files/text.lua (POTION_CELLAR_TEXT),
-- which says where each is shown: the code asks for a piece by its name there,
-- PC.text.panel.title, and writes none itself.
PC.text = POTION_CELLAR_TEXT
PC.prepare_text(PC.text)

-- The filter box's text: only the substances whose name holds it are listed. It isn't kept
-- from game to game.
PC.filter_text = PC.filter_text or ""
function PC.set_filter(text)
	PC.filter_text = text or ""
end

-- The panel's pages (asked for in play: the first thing in the panel chooses one, and each
-- changes all the rest of it):
--   view        "Browse Cellar": the boxes, and the list of everything
--   mix_flask   "Mix Potions": what there is of the liquids and gases, each line a slider, and
--               the new flask filling up with what is picked
--   mix_pouch   "Mix Powders": the same for the powders and a new pouch
--   retrieve    "Retrieve Misc Items": the stored items that aren't flasks or pouches; a
--               click on one puts it in the inventory
-- The three that put items in the inventory also show what it holds, and store it (asked
-- for in play: the panel covers the game's inventory, and a page of its own for storing
-- wasn't needed then): how many empty containers the cellar has, a large button for each of
-- the inventory's four item slots and one for all of them (files/ui/store.lua). A Store
-- Items page of its own was there before: a page setting that names it shows Browse Cellar.
-- Which one is shown is a mod setting (hidden: it has no line in the menu), so it is kept. A
-- click on another page is taken at the start of the next frame (PC.page_frame), so that a
-- frame's drawing is all of one page.
PC.PAGES = { "view", "mix_flask", "mix_pouch", "retrieve" }
function PC.page()
	local now = PC.setting("page")
	for _, page in ipairs(PC.PAGES) do
		if page == now then return page end
	end
	return PC.PAGES[1]
end
function PC.set_page(page) PC.next_page = page end
function PC.page_frame()
	local page = PC.next_page
	PC.next_page = nil
	if not page or page == PC.page() then return end
	PC.set_setting("page", page)
	PC.log("page: " .. page)
	PC.message(PC.fill(PC.text.message.page, { page = PC.text.page[page] }))
end

-- The Browse Cellar page's boxes, each a mod setting of the same name (settings.lua), ticked
-- or not as PC.BOX_USUAL has it until it is changed: "Show Gases", "Show Liquids", "Show Powders" (the powders: what has
-- a pouch) and "Show Misc Items" (the stored items that aren't flasks or pouches) say what
-- is listed; "Show Unowned" (the substances there is none of are listed too, faded);
-- "Merge Visual Variants" (the things that are the same thing and only look or read
-- different are one line). A click on a box says so in a message.
PC.BOXES = { "show_unowned", "merge_display", "show_gases", "show_liquids", "show_solids", "show_misc" }
-- (how each is until it is changed, as settings.lua has it: the gases and the liquids are
-- listed, chosen in play)
PC.BOX_USUAL = { show_gases = true, show_liquids = true, show_solids = false, show_misc = false, show_unowned = true, merge_display = true }
function PC.box(id)
	local on = PC.setting(id)
	if on == nil then return PC.BOX_USUAL[id] end
	return on == true
end
function PC.set_box(id, on)
	PC.set_setting(id, on)
	PC.log(PC.text.name[id] .. (on and " ticked" or " unticked"))
	PC.message(PC.fill(on and PC.text.message.ticked or PC.text.message.unticked, { box = PC.text.name[id] }))
end

-- What the page shown lists, in the boxes' terms: on the Browse Cellar page, as its boxes say.
-- Every page has a list (none: false; a page with none would say so, as the Store Items
-- page did).
-- A Mix page lists as if "Show Unowned" and the Merge box were unticked, with the liquids
-- and gases (Mix Potions) or the solids (Mix Powders): asked for in play. pick is then what
-- its lines are sliders for, "flask" or "pouch". The Retrieve page lists the misc items only.
-- (One table, filled anew each time it is asked for.)
local MIXES = { mix_flask = "flask", mix_pouch = "pouch" }
local view = {}
function PC.view()
	local page = PC.page()
	view.page, view.pick, view.none = page, MIXES[page], false
	for _, box in ipairs(PC.BOXES) do
		if page == "view" then view[box] = PC.box(box) else view[box] = false end
	end
	if view.pick == "flask" then view.show_gases, view.show_liquids = true, true end
	if view.pick == "pouch" then view.show_solids = true end
	if page == "retrieve" then view.show_misc = true end
	return view
end

-- The panel's sounds (asked for in play: its actions had none), the game's own, from its
-- interface's bank unless another is named, played by the kit (W.sound, files/kit/widgets.lua,
-- which plays them only for a mod with PC.ui_sounds: init.lua). Making a flask or a pouch has
-- none of these: the game's pickup gives it its sound. A sound's name, or { event, bank }.
PC.ui_sounds = true
PC.SOUNDS = {
	store = "item_move_success",       -- items stored (a slot's Store Item)
	retrieve = { "event_cues/pick_item_generic/create", "data/audio/Desktop/event_cues.bank" },   -- an item given back (the game's pickup cue; a new one, with everything unlimited, has the pickup's own)
	select = "button_click",           -- an empty slot chosen, a container chosen, Reset Mixture
	slider = "item_move_over_new_slot",   -- a press on an amount's slider, and each tenth of the container it then crosses
}
function PC.sound(name)
	local s = PC.SOUNDS[name]
	if type(s) == "table" then PC.widgets.sound(s[1], s[2]) else PC.widgets.sound(s) end
end
