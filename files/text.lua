-- Every piece of text a player reads in the game is here, with where it is shown above it,
-- so the wording can be changed in one place. The code asks for a piece by its name
-- (PC.text.panel.title) and writes none itself. {words} in braces are filled in by the code.
-- (The settings menu's text is in settings.lua, which can't load this file.)

local T = {}
POTION_CELLAR_TEXT = T

-- Names used in several places: a piece can have one in braces. These are the boxes of the
-- Store Items page (the mod settings of the same names are in settings.lua).
T.name = {
	-- lists the gases (they have a flask for their picture too)
	show_gases = "Show gases",
	-- lists the liquids
	show_liquids = "Show liquids",
	-- lists the powders: what has a pouch
	show_solids = "Show solids",
	-- lists the stored items that aren't flasks or pouches
	show_misc = "Show misc items",
	-- lists the substances you have none of too, faded
	show_unowned = "Show unowned",
	-- one line for all the materials of a name ("Gunpowder" for the five of them): the ones
	-- the list writes after a dash
	merge_functional = "Merge '- Functional' variants",
	-- one line for a material and its colours ("Sand" for Sand and Sand (Surface)): the ones
	-- the list writes in brackets
	merge_display = "Merge '(Display)' variants",
}

-- The panel's pages: the first thing under its title bar chooses one, and each changes all
-- the rest of the panel.
T.page = {
	store = "Store Items",
	mix_flask = "Mix Potions",
	mix_pouch = "Mix Powders",
	retrieve = "Retrieve Misc Items",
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
	filter_empty = "Filter by name...",
	-- in place of the list, on every page, when nothing is left to list: the page's boxes
	-- leave nothing, the filter box's text does, or the cellar holds nothing the page lists
	list_hidden = "All items hidden",
	-- Store Items: "Store all:" on a line of its own, then the two buttons with {between}
	-- between them: "Held item / All items"
	store_all = "Store all:",
	held = "Held item",
	between = "/",
	all = "All items",
	-- Store Items, under the buttons: how many empty flasks and pouches the cellar has: this
	-- label, then a flask's picture with its number and a pouch's with its number. A Mix page
	-- has the same line with its one kind
	empties = "Containers:",
	empty_count = "{n}",
	-- on that line, the tooltip of a container that is only there while the cellar has one
	-- (the game's other flasks): its name, and under it how much it holds when that isn't
	-- what a flask holds ({percent}: of a flask's hundred)
	container = {
		jar = "Jar",
		bottle = "Beer bottle",
		alchemist = "Alchemist's flask",
		cocktail = "Cocktail",
	},
	container_holds = "Holds {percent}% of a potion",
	-- after a substance's name in the list: how full it is, of one flask (or one pouch)
	percent = "{percent}%",
	-- the same on a Mix page while some of it is picked for the new flask or pouch
	-- ({picked}: how much, in the same measure): "50/66%"
	percent_picked = "{picked}/{percent}%",
	-- after a stored item's name in the list (one that isn't a flask or a pouch): how many
	-- of it there are
	item_count = "x{n}",
	-- a stored item the game has no name for
	item_unnamed = "Item",
}

-- Why a Store all button is grey: its tooltip, and nothing else (no full stop at the end; a
-- second sentence would go on a line of its own).
T.store = {
	-- Held item: you hold no item (a wand isn't one)
	no_held = "You have no held item. Equip one first",
	-- All items: you carry no item
	none = "You have no items",
	-- Held item: another mod is still doing something with it ({mod}: that mod's name)
	other_mod_held = "{mod} has not finished with your held item",
	-- Held item: it is one the cellar never takes (the Sampo)
	fixed_held = "Your held item can't be stored",
	-- All items: every one you carry is such a one
	fixed_all = "None of your items can be stored",
}

-- A Mix page: the new flask (or pouch) drawn large, the button beside it that makes it, and
-- the one that un-picks everything.
T.mix = {
	-- the big button: its label, and under it how full the new one will be
	button = "Mix",
	percent = "{percent}%",
	-- the button under it
	reset = "Reset",
	-- the tooltip of the new flask's picture and of the Mix button: its first line, then a
	-- line for each substance in it, bottom layer first ({name}, and {percent} of one flask)
	tip_flask = "New potion",
	tip_pouch = "New pouch",
	tip_jar = "New jar",
	tip_bottle = "New beer bottle",
	tip_alchemist = "New alchemist's flask",
	tip_cocktail = "New cocktail",
	tip_line = "{name} {percent}%",
	-- in place of those lines while nothing is picked (an empty one is then made)
	tip_empty = "Empty",
	-- why the Mix button is grey: its tooltip then, and nothing else
	-- the cellar has no empty flask (or pouch) to fill
	no_empty_flask = "The cellar has no empty flask",
	no_empty_pouch = "The cellar has no empty pouch",
	-- every one of the inventory's slots for items is taken (also the message when a click
	-- on the Retrieve page finds no room)
	no_slot = "Your inventory has no free item slot",
}

-- The list's items that aren't flasks or pouches.
T.item = {
	-- Some of the game's items are one item that only reads differently: the emerald tablets,
	-- the stone tablets the anvil makes of them, the books (the Notes on Grand Alchemy are
	-- books too). Each such set has one name here, and where display variants are merged it
	-- is one line with that name. The runestones are one stone that does another thing each:
	-- one line with their set's name where functional variants are merged.
	family = {
		tablet = "Emerald Tablet",
		stone_tablet = "Stone Tablet",
		book = "Book",
		runestone = "Runestone",
	},
	-- One of a set on a line of its own, as the substances of one name are. {name} is the
	-- set's name above, {variant} the item's own name in the game without the set's name it
	-- begins with ("Emerald Tablet - volume II": "Volume II"), or its whole name when it
	-- doesn't begin so ("Tabula Smaragdina", "Research Notes").
	form = {
		-- one that only reads or looks different: "Emerald Tablet (Volume II)", "Stone Tablet
		-- (Volume II)", "Book (The Key)"
		display = "{name} ({variant})",
		-- one that does another thing: "Runestone - Edges"
		functional = "{name} - {variant}",
	},
	-- The words left out where a {variant} would begin with one, with a space between them
	-- when there are several: "Emerald Tablet of Thoth" is "Emerald Tablet (Thoth)", "Book of
	-- the Key" is "Book (The Key)", "Runestone of Edges" is "Runestone - Edges".
	skip = "of",
}

-- The list of substances.
T.substance = {
	-- Several of the game's materials can have one name (Water is water, water_temp and
	-- water_fading). Their lines are told apart in two ways, which say what the mod worked out
	-- from the game's material files:
	--   * after a dash, a material that is not the same stuff as the name's plain one;
	--   * in brackets, a material that behaves exactly as another does and only looks
	--     different (or not even that): a colour of it.
	-- {name} is the game's name, {variant} and {color} what tells this material apart (below).
	form = {
		-- another material than the plain one: "Molten Metal - Steel"
		variant = "{name} - {variant}",
		-- a colour of the plain one: "Sand (Surface)"
		color = "{name} ({color})",
		-- a colour of another material than the plain one: "Magical Liquid - Green (Pink)"
		variant_color = "{name} - {variant} ({color})",
		-- a powder the game itself fills flasks with has a second line, with a flask: the
		-- same stuff as its own line with the pouch. {line} is that line: "Gold Potion",
		-- "Gunpowder - Unstable Potion" (no dash before Potion: asked for in play, so that
		-- with the materials of a name as one line no line has a dash)
		potion = "{line} Potion",
	},

	-- What tells a material apart is made from its id: the id's words, without the ones the
	-- name has and without the ones every material of that name begins with, each with a
	-- capital. So "Temp" for water_temp, and "Bright" for plasma_fading_bright. A material
	-- left with no word is the plain one: "Water" for water. The two lists below are for where
	-- that doesn't read well.

	-- A word of an id that is written in its own way (otherwise it gets a capital first
	-- letter): the word as the id has it, then as it is shown.
	word = {
		tnt = "TNT",
	},

	-- What tells one material apart, in place of what the mod would make: the material's id,
	-- then the text; "" for the plain one (the name alone).
	-- A name has a plain one wherever one of its materials is plainly the usual one: its id
	-- only says the name again (fungisoil, spore), or it is the form of the thing the game
	-- calls by the name alone (molten "steel", "slimy meat" as a powder), or it was chosen in
	-- play (Plastic, Fungus). One name has none, as neither of its two is: Barren Soil (Dark,
	-- Dead).
	label = {
		-- Blood (blood_fading goes at once in air; blood_fading_slow lasts a few seconds)
		blood_fading_slow = "Slow Fading",
		-- Fungal Soil
		fungisoil = "",
		fungus_powder = "Powder",
		fungus_powder_bad = "Bad Powder",
		-- Fungus
		fungi_green = "",
		-- Gunpowder (gunpowder_unstable_big is gunpowder_unstable with a larger explosion: three
		-- times the damage, two and a half times as far)
		gunpowder_unstable_big = "Unstable Big Blast",
		-- Molten Metal
		metal_nohit_molten = "No Hit",
		metal_sand_molten = "Dust",
		-- Molten Steel (steel_static is the game's "steel"; the others melt from its rusted,
		-- mossy and smoking steels)
		steel_static_molten = "",
		steelmoss_slanted_molten = "Moss Slanted",
		steelmoss_static_molten = "Moss Static",
		steelsmoke_static_molten = "Smoke Static",
		-- Plastic
		plastic_red = "",
		-- Seed
		spore = "",
		ceiling_plant_material = "Ceiling",
		plant_material_red = "Red",
		-- Slimy Meat
		meat_slime_sand = "",
		gunpowder_unstable_boss_limbs = "Boss Limbs",
		-- Water (water_temp doesn't go away: it is water in all but a few details, and nothing
		-- in the game's own files was found to make it)
		water_temp = "Alternate",
		-- Swamp (water_swamp is what swamp and water make together: it runs, freezes and boils
		-- as water does; the game calls both "swamp")
		water_swamp = "Watery",
	},
}

-- The messages at the bottom left of the screen. Every one is written as `all` says, with the
-- message in place of {message}.
T.message = {
	all = "Potion Cellar: {message}",
	-- the title bar's arrow, and the button beside it
	collapsed = "panel collapsed",
	expanded = "panel expanded",
	options_shown = "panel options shown",
	options_hidden = "panel options hidden",
	-- a click on one of the panel's boxes, {box} its name: "Show powders unticked"
	ticked = "{box} ticked",
	unticked = "{box} unticked",
	-- a click on another page, {page} its name: "Mix Potions selected"
	page = "{page} selected",
	-- a Store all button: one flask, one pouch, one other item ({name}: what it is called),
	-- or several items ({n}: how many)
	stored_flask = "flask stored",
	stored_pouch = "pouch stored",
	stored_jar = "jar stored",
	stored_bottle = "beer bottle stored",
	stored_alchemist = "alchemist's flask stored",
	stored_cocktail = "cocktail stored",
	stored_item = "{name} stored",
	stored_many = "{n} items stored",
	-- the Mix button
	made_flask = "potion made",
	made_pouch = "pouch made",
	made_jar = "jar made",
	made_bottle = "beer bottle made",
	made_alchemist = "alchemist's flask made",
	made_cocktail = "cocktail made",
	-- a click on an item of the Retrieve page
	retrieved = "{name} retrieved",
}
