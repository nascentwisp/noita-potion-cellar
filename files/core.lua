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

-- The panel's pages, in their order (asked for in play: the first thing in the panel chooses
-- one, and each changes all the rest of it; Mix Potions first):
--   mix         "Mix Potions": what there is of every material, each line a slider, and
--               the new container filling up with what is picked (asked for in play: one
--               page for all of it; up to 1.0.0 there were two, "Mix Potions" for a flask
--               of the liquids and gases and "Mix Powders" for a pouch of the powders)
--   retrieve    "Manage Items": the stored items that aren't flasks or pouches; a
--               click on one puts it in the inventory
--   view        "Browse Collection": the boxes, and the list of everything
-- The three that put items in the inventory also show what it holds, and store it (asked
-- for in play: the panel covers the game's inventory, and a page of its own for storing
-- wasn't needed then): in a row under the list, a button for each of the inventory's four
-- item slots (files/ui/store.lua), and on the Mix page how many empty containers the cellar has
-- and the new container (files/ui/mix.lua). A Store Items page of its own was there before: a
-- page setting that names it shows Browse Collection; one that names either of the two Mix pages
-- there were shows Mix Potions.
-- Which one is shown is a mod setting (hidden: it has no line in the menu), so it is kept. A
-- click on another page is taken at the start of the next frame (PC.page_frame), so that a
-- frame's drawing is all of one page.
PC.PAGES = { "mix", "retrieve", "view" }
-- The page shown until another is chosen: Mix Potions, the first (asked for in play;
-- settings.lua's default for the setting, the same).
PC.PAGE_USUAL = "mix"
local PAGE_WAS = { mix_flask = "mix", mix_pouch = "mix" }
function PC.page()
	local now = PC.setting("page")
	now = PAGE_WAS[now] or now
	for _, page in ipairs(PC.PAGES) do
		if page == now then return page end
	end
	return PC.PAGE_USUAL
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

-- The Browse Collection page's boxes, each a mod setting of the same name (settings.lua), ticked
-- or not as PC.BOX_USUAL has it until it is changed: "Show Gases", "Show Fire" (right after the gases: asked for in play),
-- "Show Liquids", "Show Powders" (the powders: what has a pouch; its setting is show_solids), "Show Solids"
-- (Fire and Solids: what only a flask's reactions make; the settings show_fire and show_static) and "Show Misc Items"
-- (the stored items that aren't flasks or pouches, and on this page the empty containers too:
-- asked for in play) say what is listed; "Show Unowned" (the substances there is none of are listed too, faded);
-- "Merge Visual Variants" (the things that are the same thing and only look or read
-- different are one line). A click on a box says so in a message.
PC.BOXES = { "show_unowned", "merge_display", "show_gases", "show_fire", "show_liquids", "show_solids", "show_static", "show_misc" }
-- (how each is until it is changed, as settings.lua has it: all ticked, the settings in use
-- in play when they were made the usual ones, asked for in play)
PC.BOX_USUAL = { show_gases = true, show_liquids = true, show_solids = true, show_static = true, show_fire = true, show_misc = true, show_unowned = true, merge_display = true }
-- The Mix Potions page has the type boxes but Misc, kept apart from Browse Collection's (asked
-- for in play): settings of their own, "mix_" and the box's setting, ticked to begin with.
PC.MIX_BOXES = { show_gases = true, show_fire = true, show_liquids = true, show_solids = true, show_static = true }
for box in pairs(PC.MIX_BOXES) do PC.BOX_USUAL["mix_" .. box] = true end
-- (a box's setting by its name on the page shown: Mix Potions' own there, Browse Collection's
-- on the other pages)
function PC.page_box(box)
	if PC.page() == "mix" and PC.MIX_BOXES[box] then return "mix_" .. box end
	return box
end
function PC.box(id)
	local on = PC.setting(id)
	if on == nil then return PC.BOX_USUAL[id] end
	return on == true
end
function PC.set_box(id, on)
	PC.set_setting(id, on)
	local name = PC.text.name[(id:gsub("^mix_", ""))]
	PC.log(name .. (id:find("^mix_") and " (Mix Potions)" or "") .. (on and " ticked" or " unticked"))
	PC.message(PC.fill(on and PC.text.message.ticked or PC.text.message.unticked, { box = name }))
end

-- What the page shown lists, in the boxes' terms: on the Browse Collection page, as its boxes say.
-- The Mix page lists as if "Show Unowned" and the Merge box were unticked, with the kinds of
-- material its own "Filter By Type:" boxes say, Browse Collection's without Misc (asked for
-- in play); pick is then true: its lines are sliders. The Manage Items page lists
-- the misc items only.
-- (One table, filled anew each time it is asked for.)
local view = {}
function PC.view()
	local page = PC.page()
	view.page, view.pick = page, page == "mix"
	for _, box in ipairs(PC.BOXES) do
		if page == "view" then view[box] = PC.box(box)
		elseif page == "mix" and PC.MIX_BOXES[box] then view[box] = PC.box("mix_" .. box)
		else view[box] = false end
	end
	if page == "retrieve" then view.show_misc = true end
	return view
end

-- The panel's sounds (asked for in play: its actions had none), the game's own, from its
-- interface's bank unless another is named, played by the kit (W.sound, files/kit/widgets.lua,
-- which plays them only for a mod that sets ui_sounds, as here). Making a new container has
-- none of these: the game's pickup gives it its sound. A sound's name, or { event, bank }.
PC.ui_sounds = true
PC.SOUNDS = {
	store = "item_move_success",       -- items stored (a press on a slot with an item)
	retrieve = { "event_cues/potion/create", "data/audio/Desktop/event_cues.bank" },   -- an item given back, also made new with everything unlimited (the game's cue of its potion_effect.xml: asked for in play, the generic pickup's cue being too faint)
	select = "button_click",           -- an empty slot chosen, a container chosen, Reset Mixture
	slider = "item_move_over_new_slot",   -- a press on an amount's slider, and each tenth of the container it then crosses
	open = "inventory_open",           -- the cellar opened: the game's sound of its inventory opening (asked for in play)
	close = "inventory_close",         -- and closed by its key: the inventory's closing
}
function PC.sound(name)
	local s = PC.SOUNDS[name]
	if type(s) == "table" then PC.widgets.sound(s[1], s[2]) else PC.widgets.sound(s) end
end
