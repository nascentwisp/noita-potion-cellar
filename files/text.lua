-- Every piece of text a player reads in the game is here, with where it is shown above it,
-- so the wording can be changed in one place. The code asks for a piece by its name
-- (PC.text.panel.title) and writes none itself. {words} in braces are filled in by the code.
-- (The settings menu's text is in settings.lua, which can't load this file.)

local T = {}
POTION_CELLAR_TEXT = T

-- Names used in several places: a piece can have one in braces. These are the panel's boxes
-- (the mod settings of the same names are in settings.lua).
T.name = {
	-- lists the substances you have none of too, faded
	show_unowned = "Show unowned",
	-- lists the liquids
	show_potions = "Show potions",
	-- lists the gases (they have a flask for their picture too)
	show_gases = "Show gases",
	-- lists the powders: what has a pouch
	show_powders = "Show powders",
	-- one line for all the materials of a name ("Gunpowder" for the five of them)
	merge_variants = "Merge functional variants",
	-- one line for a material and its colours ("Sand" for Sand and Sand (Surface))
	merge_colors = "Merge color variants",
}

-- The panel.
T.panel = {
	-- its title bar
	title = "POTION CELLAR",
	-- the filter box while it is empty
	filter_empty = "Filter by name...",
	-- in place of the list, when the filter box's text leaves nothing
	list_empty = "Nothing by that name",
	-- in place of the list, when the boxes leave nothing ("Show potions", "Show gases" and
	-- "Show powders" all unticked, or "Show unowned" unticked with nothing stored)
	list_hidden = "All substances hidden",
	-- under the title bar: "Store all:" on a line of its own, then the two buttons with
	-- {between} between them: "Held substance / All substances"
	store_all = "Store all:",
	held = "Held substance",
	between = "/",
	all = "All substances",
	-- under the buttons: how many empty flasks and pouches the cellar has: this label, then a
	-- flask's picture with its number and a pouch's with its number
	empties = "Empty:",
	empty_count = "{n}",
	-- under those: the two buttons that make a new flask or pouch of what is picked in the
	-- list, with {between} between them: "Make: Potion 50% / Pouch 0%" ({percent}: how full
	-- the new one will be)
	make = "Make:",
	make_flask = "Potion {percent}%",
	make_pouch = "Pouch {percent}%",
	-- under those: the two buttons that un-pick everything: "Reset: Potion / Pouch"
	reset = "Reset:",
	reset_flask = "Potion",
	reset_pouch = "Pouch",
	-- after a substance's name in the list: how full it is, of one flask (or one pouch)
	percent = "{percent}%",
	-- the same while some of it is picked for a new flask or pouch ({picked}: how much, in
	-- the same measure): "50/66%"
	percent_picked = "{picked}/{percent}%",
}

-- Why a Store all button is grey: its tooltip, and nothing else (no full stop at the end; a
-- second sentence would go on a line of its own).
T.store = {
	-- Held substance: the item in your hand isn't a flask or a pouch
	no_held = "You have no held flask or pouch. Equip one first",
	-- All substances: you carry no flask and no pouch
	none = "You have no flasks or pouches",
	-- Held substance: the held one holds a material the list has no line for
	unlisted_held = "Your held item holds a material that is not in the list",
	-- All substances: every one you carry does
	unlisted_all = "Your flasks and pouches hold materials that are not in the list",
	-- Held substance: another mod is still doing something with it ({mod}: that mod's name)
	other_mod_held = "{mod} has not finished with your held item",
}

-- Why a Make button is grey: its tooltip, and nothing else.
T.make = {
	-- the cellar has no empty flask (or pouch) to fill
	no_empty_flask = "The cellar has no empty flask",
	no_empty_pouch = "The cellar has no empty pouch",
	-- every one of the inventory's slots for items is taken
	no_slot = "Your inventory has no free item slot",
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
	-- a Store all button: one flask, one pouch, or several of them ({n}: how many)
	stored_flask = "flask stored",
	stored_pouch = "pouch stored",
	stored_many = "{n} flasks and pouches stored",
	-- a Make button
	made_flask = "potion made",
	made_pouch = "pouch made",
}
