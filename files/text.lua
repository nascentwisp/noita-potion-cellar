-- Every piece of text a player reads in the game is here, with where it is shown above it,
-- so the wording can be changed in one place. The code asks for a piece by its name
-- (PC.text.panel.title) and writes none itself. {words} in braces are filled in by the code.
-- (The settings menu's text is in settings.lua, which can't load this file.)

local T = {}
POTION_CELLAR_TEXT = T

-- Names used in several places: a piece can have one in braces. These are the boxes of the
-- Browse Collection page (the mod settings of the same names are in settings.lua).
T.name = {
	-- lists the gases (they have a flask for their picture too)
	show_gases = "Show Gases",
	-- lists the fires, which only reactions inside a flask make
	show_fire = "Show Fire",
	-- lists the liquids
	show_liquids = "Show Liquids",
	-- lists the powders: what has a pouch
	show_solids = "Show Powders",
	-- lists the solids: what only reactions inside a flask make (rock, from lava and water)
	show_static = "Show Solids",
	-- lists the stored items that aren't flasks or pouches, and on Browse Collection the empty
	-- containers too
	show_misc = "Show Misc Items",
	-- lists the substances you have none of too, faded
	show_unowned = "Show Unowned",
	-- one line for the things that are the same thing and only look or read different: the
	-- materials that behave exactly alike, whatever their names ("Sand" for Sand, Sand -
	-- Surface, Volcanic Sand and Blue Sand); the tablets; the books
	merge_display = "Merge Visual Variants",
}

-- The panel's pages: their names in its title bar choose one, and each changes all the rest
-- of the panel.
T.page = {
	view = "Browse Collection",
	mix = "Mix Potions",
	retrieve = "Manage Items",
}

-- The panel.
T.panel = {
	-- its title bar
	title = "POTION CELLAR",
	-- the pages' names as they are listed for choosing, {page} one of T.page: the one shown,
	-- and each of the others
	page_shown = "(x) {page}",
	page_other = "( ) {page}",
	-- the filter box while it is empty
	filter_empty = "Filter By Name...",
	-- Browse Collection, the second line of boxes: this label, then the six boxes that say what is
	-- listed, each with its short name here: "Filter By Type: [x] Gas  [x] Fire  [x] Liquid
	-- [x] Powder  [x] Solid  [x] Item" (their messages and settings have the whole names, T.name
	-- above)
	show = "Filter By Type:",
	-- the same line's label on the Mix Potions page, which has the boxes but Item
	show_mix = "Filter By State:",
	show_box = {
		show_gases = "Gas",
		show_fire = "Fire",
		show_liquids = "Liquid",
		show_solids = "Powder",
		show_static = "Solid",
		show_misc = "Item",
	},
	-- in place of the list, on every page, when nothing is left to list and something is
	-- hidden: the Browse Collection page's boxes or the filter box's text leave out what the page
	-- would list (Browse Collection; Mix Potions; Manage Items)
	list_hidden = {
		view = "All Items Hidden",
		mix = "All Potions Hidden",
		retrieve = "All Misc Items Hidden",
	},
	-- and when nothing is hidden: the cellar holds nothing the page lists (Browse Collection with
	-- "Show Unowned" unticked; Mix Potions; Manage Items)
	list_none = {
		view = "No Items In The Cellar",
		mix = "No Potions In The Cellar",
		retrieve = "No Misc Items In The Cellar",
	},
	-- Mix Potions and Manage Items, in the row under the list: a button for each of the
	-- inventory's four slots for items, drawn as the game's item slot, with its item's picture
	-- in it and under it this, and while the mouse is on it the next one inside its box, over
	-- the picture, both in yellow (a click stores the item); for a slot with nothing in it, the
	-- one after (grey); the slot a
	-- new item goes in has the one after inside its box, and the next one under it, both gold;
	-- another empty one has the last inside its box while the mouse is on it, in yellow (a
	-- click chooses it)
	item_slot = "Item Slot",
	store_slot = "Store",
	empty_slot = "Empty Slot",
	selected_slot = "Selected",
	select_slot = "Select",
	-- Above those four slots, at the left of the first, in the grey of the inventory's own
	-- WANDS, ITEMS and SPELLS
	items_heading = "ITEMS",
	-- Above the containers on the Mix Potions page, at their top left, in the same grey (the
	-- Powder Pouch among them)
	flasks_heading = "FLASKS",
	-- What something would change in a number ({change} in empty_count, percent and
	-- item_count, below): more in green, less in red. While the mouse is on one of those
	-- buttons, how many more empty containers storing would give ("x 3+1") and how much more of
	-- each substance and item that is listed ("66+40%", "x 2+1"); on Mix Potions, how much is
	-- picked of each substance for the new one ("66-50%"), and while the mouse is on the Mix
	-- button, the container it takes ("x 3-1"); on Manage Items, while the
	-- mouse is on an item's line, the one a click gives back ("x 2-1"). With "Infinite Cellar"
	-- on too: "x ∞-1"
	added = "+{n}",
	taken = "-{n}",
	-- Browse Collection, the first line of boxes: this label, then the two boxes that say how
	-- things are listed: "Display Options: [x] Show Unowned  [x] Merge Visual Variants"
	options = "Display Options:",
	-- Mix Potions, at the left of that row: how many empty containers the cellar has: each
	-- container's picture and beside it its number. {change}: above
	empty_count = "x {n}{change}",
	-- with the mod setting "Infinite Cellar" on: in place of the number in how many of a
	-- container there are, above, and in how full a substance is and in how many of an item
	-- there are, below: "x ∞", "∞%", "50/∞%" (the game's font has the sign: it is 10 wide, a
	-- digit 6)
	infinite = "∞",
	-- there, a container's tooltip: its name (the flask's and the pouch's are the game's own
	-- names for them), and under it how much it holds, on every one but the flask
	-- ({percent}: of a flask's hundred). The names are also in the Mix button and in the
	-- tooltips below
	container = {
		-- (the game's own names, asked for in play: its English text has the beer bottle by
		-- its Finnish name, Kaljapullo; the pouch with a small second word, as the game has it)
		flask = "Potion",
		pouch = "Powder pouch",
		jar = "Jar",
		bottle = "Kaljapullo",
		alchemist = "Alchemist's Flask",
		cocktail = "Cocktail",
	},
	container_holds = "Holds {percent}% of a Potion",
	-- and after that, in the tooltip of a container the game runs no reactions in (the cocktail
	-- flask and the powder pouch: what is mixed in one stays as it is)
	container_no_reactions = "Materials inside do not react",
	-- the tooltip of a slot's button with a flask or a pouch in it (the mouse on it), above the
	-- slot: its first line, the container's name ({container}: as above) and how full it is, of what
	-- it holds ({percent}, rounded up as the game rounds it); then this, and a line for each
	-- material in it (as item.state.holds below, after tip_indent), the most first. An empty
	-- one: its name alone, and under it item.state.empty. (Any other item: the name the game
	-- gives it, and under it what it has of its own, as on the Retrieve page)
	store_tip_full = "{container} {percent}% Full",
	store_tip_contains = "Contains:",
	-- Mix Potions, a container's tooltip, after those: on one the mixture can be made in, on
	-- the one it is made in now, and on one the cellar has no empty one of
	container_select = "Click to use",
	container_selected = "Selected",
	container_none = "The cellar has none",
	-- at the right end of the pages' names' line, on every page: how many lines the list has
	-- ({n}), and the same for one line
	count = "{n} Items Displayed",
	count_one = "{n} Item Displayed",
	-- after a substance's name in the list: how much there is of it, of one flask (a powder
	-- too: a full pouch of it is 150); 0 for one there is none of. {change}: above
	percent = "{percent}{change}%",
	-- after a stored item's name in the list (one that isn't a flask or a pouch), and after an
	-- empty container's on Browse Collection: how many of it there are, for one too, and 0 for
	-- one there is none of. {change}: above
	item_count = "x {n}{change}",
	-- a stored item the game has no name for
	item_unnamed = "Item",
	-- A line's tooltip, the mouse on its picture or its name: its whole name first (while the
	-- name is cut short), and under it, on these lines' own lines, what follows, each line of
	-- it after tip_indent:
	-- Browse Collection, a line that is several things as one (with Merge Visual Variants ticked):
	-- this, then each of them ("Sand", "Sand - Surface", "Blue Sand", ...)
	includes = "Includes:",
	-- Browse Collection, a substance's line (always, not only while its name is cut short): under
	-- its name the game's id of its material; and for a line that is several as one, each of
	-- them under "Includes:" with its id
	line_id = "({id})",
	member_id = "{name} ({id})",
	-- the same for an item's line: the name of the game's file it is made from, without its
	-- folders and extension, and for a line that is several as one each of them with its
	-- files' ({file}: several joined with ", ", where several files give the line)
	line_file = "({file})",
	-- Browse Collection, an empty container's line: its name (T.panel.container below) with
	-- "Empty" before it, "Empty Potion"
	empty_line = "Empty {name}",
	member_file = "{name} ({file})",
	-- Manage Items, a stored item with something of its own that its line doesn't say
	-- (T.item.state below): this, then that of the one a click gives back
	next_out = "Current State:",
	-- Manage Items, the last line of every stored item's tooltip (alone for one with nothing
	-- of its own)
	click_retrieve = "Click to retrieve",
	-- (and the lines under a tooltip's first, above: the materials an item holds, or what it
	-- has of its own, T.item.state below)
	tip_indent = "    ",
}

-- Why a slot's Store button is grey: its tooltip, above the slot, and nothing else (no full
-- stop at the end; a second sentence would go on a line of its own).
T.store = {
	-- a slot's button: another mod is still doing something with its item ({mod}: that mod's
	-- name)
	other_mod = "{mod} has not finished with this item",
	-- a slot's button: its item is one the cellar never takes (the Sampo)
	fixed = "This item can't be stored",
}

-- Mix Potions: the new container drawn large, the button beside it that makes it (an
-- arrow pointing at the item slots), and the one that un-picks everything.
T.mix = {
	-- the big button: its label, and under it how full the new one will be
	button = "Mix New Potion",
	percent = "{percent}%",
	-- the big button while nothing is picked, in place of those two lines (on as many lines as
	-- it takes in the button): an empty one of the container it is made in comes out, by the
	-- container's name
	retrieve_flask = "Retrieve Empty Potion",
	retrieve_pouch = "Retrieve Empty Powder pouch",
	retrieve_jar = "Retrieve Empty Jar",
	retrieve_bottle = "Retrieve Empty Kaljapullo",
	retrieve_alchemist = "Retrieve Empty Alchemist's Flask",
	retrieve_cocktail = "Retrieve Empty Cocktail",
	-- the button under it, which un-picks everything
	reset = "Reset Mixture",
	-- the tooltip of the new container's picture, above it, as a filled item slot's
	-- (panel.store_tip_full): its first line, what the new one is made in ({container}: as
	-- panel.container) and how full it will be ({percent}, as on the button); then
	-- panel.store_tip_contains, and a line for each substance in it, bottom layer first, after
	-- panel.tip_indent ({name}, and {percent} of what the new one holds)
	tip_full = "{container} {percent}% Full",
	tip_line = "{name} {percent}%",
	-- while nothing is picked (an empty one comes out): its first line, and under it this
	tip_new = "{container}",
	tip_empty = "Empty",
	-- the big button's tooltip, above it, while it is grey because the cellar has no empty
	-- container of any kind to fill (the button then reads button alone)
	no_empty = "No Empty Containers",
	-- the big button, grey, while every one of the inventory's slots for items is taken: in
	-- place of its lines, as those, with no tooltip
	no_slot_button = "No Free Item Slots",
	-- the message when a click on the Retrieve page finds no room
	no_slot = "Your inventory has no free item slot",
}

-- The list's items that aren't flasks or pouches.
T.item = {
	-- Some of the game's items are one item that only reads differently: the emerald tablets,
	-- the stone tablets the anvil makes of them, the books (the Notes on Grand Alchemy are
	-- books too). Each such set has one name here, and where display variants are merged it
	-- is one line with that name.
	family = {
		tablet = "Emerald Tablet",
		stone_tablet = "Stone Tablet",
		book = "Book",
	},
	-- One of a set on a line of its own, as a material's variants are. {name} is the
	-- set's name above, {variant} the item's own name in the game without the set's name it
	-- begins with ("Emerald Tablet - volume II": "Vol. II"), or its whole name when it
	-- doesn't begin so ("Tabula Smaragdina", "Research Notes").
	form = {
		-- one that only reads or looks different: "Emerald Tablet - Vol. II", "Stone Tablet
		-- - Vol. II", "Book - The Key"
		display = "{name} - {variant}",
		-- one of several of the game's items with one name and picture and a text each, {n}
		-- its number in the files' order: the five Notes on Grand Alchemy, "Notes On Grand
		-- Alchemy 1" (so "Book - Notes On Grand Alchemy 1")
		part = "{name} {n}",
	},
	-- A word of a {variant} written another way (the word in small letters, then what the
	-- list has for it): the tablets' "Volume II" is "Vol. II".
	word = {
		volume = "Vol.",
	},
	-- The words left out where a {variant} would begin with one, with a space between them
	-- when there are several: "Emerald Tablet of Thoth" is "Emerald Tablet - Thoth", "Book of
	-- the Key" is "Book - The Key".
	skip = "of",
	-- What a stored item has of its own, on the Manage Items page (T.panel.next_out).
	-- The crystal key's is its description in the game, the game's own words for how far it
	-- has come ("The key remembers two songs.").
	state = {
		-- a runestone: switched on by a kick, or off
		active = "Active",
		inactive = "Inactive",
		-- the shiny orb, the cruel orb: how often it has been kicked ({n}); the more, the more
		-- likely the next kick makes it explode
		kicked = "Kicked {n} Times",
		kicked_one = "Kicked Once",
		kicked_none = "Never Kicked",
		-- what an item holds: a material ({name}) and how much, of what the item can hold
		-- ({percent}), a line for each
		holds = "{name} {percent}%",
		-- an item that can hold materials and holds none
		empty = "Empty",
	},
}

-- The list of substances.
T.substance = {
	-- Several of the game's materials can have one name (Water is water, water_temp and
	-- water_fading). Each is a substance of its own, told apart by what the Noita wiki calls
	-- it among the materials of its name (files/wiki_labels.lua, made from the wiki: nothing
	-- is set here for any one material), after a dash. One the wiki's table hasn't (another
	-- mod's) has the words of its id that the name hasn't there.
	-- {name} is the game's name, {variant} what tells the material apart.
	form = {
		-- a material of a name several have: "Water - Temp", "Slimy Meat - Unstable"
		variant = "{name} - {variant}",
		-- a powder the game itself fills flasks with has a second line, with a flask: the
		-- same stuff as its own line with the pouch. {line} is that line: "Gold Potion",
		-- "Gunpowder - Unstable Potion" (no dash before Potion: asked for in play)
		potion = "{line} Potion",
	},

	-- A word of an id that is written in its own way (otherwise it gets a capital first
	-- letter): the word as the id has it, then as it is shown.
	word = {
		tnt = "TNT",
	},
}

-- The messages at the bottom left of the screen. Every one is written as `all` says, with the
-- message in place of {message}.
T.message = {
	all = "Potion Cellar: {message}",
	-- the cellar's key pressed while the player is dead in Entangled Worlds (in the body
	-- that mod gives a dead player): the cellar isn't opened
	dead = "can't be opened while dead",
	-- a click on one of the panel's boxes, {box} its name: "Show powders unticked"
	ticked = "{box} ticked",
	unticked = "{box} unticked",
	-- a click on another page, {page} its name: "Mix Potions selected"
	page = "{page} selected",
	-- a Store button: one flask, one pouch, one other item ({name}: what it is called)
	stored_flask = "potion stored",
	stored_pouch = "pouch stored",
	stored_jar = "jar stored",
	stored_bottle = "kaljapullo stored",
	stored_alchemist = "alchemist's flask stored",
	stored_cocktail = "cocktail stored",
	stored_item = "{name} stored",
	-- the Mix button
	made_flask = "potion made",
	made_pouch = "pouch made",
	made_jar = "jar made",
	made_bottle = "kaljapullo made",
	made_alchemist = "alchemist's flask made",
	made_cocktail = "cocktail made",
	-- a click on an item of the Retrieve page
	retrieved = "{name} retrieved",
}
