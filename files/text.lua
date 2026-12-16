-- Every piece of text a player reads in the game is here, with where it is shown above it,
-- so the wording can be changed in one place. The code asks for a piece by its name
-- (PC.text.panel.title) and writes none itself. {words} in braces are filled in by the code.
-- (The settings menu's text is in settings.lua, which can't load this file.)

local T = {}
POTION_CELLAR_TEXT = T

-- Names used in several places (none yet): a piece can have one in braces.
T.name = {}

-- The panel.
T.panel = {
	-- its title bar
	title = "POTION CELLAR",
	-- the filter box while it is empty
	filter_empty = "Filter by name...",
	-- in place of the list, when the filter box's text leaves nothing
	list_empty = "Nothing by that name",
}

-- The list of substances.
T.substance = {
	-- the tooltip of a line, with the mouse on it: the material's id in the game's files
	id = "Material id: {id}",

	-- How a line reads for a material that shares its name with others: {name} is the game's
	-- name, {variant} what tells this material apart (below).
	line = "{name} ({variant})",
	-- The same for a material that behaves exactly as another of that name does and only
	-- looks different (the mod works that out from the game's material files),
	line_color = "{name} - {variant} (Color)",
	-- and for one that also looks the same as that other.
	line_same = "{name} - {variant} (Copy)",

	-- Several of the game's materials can have one name (Water is water, water_temp and
	-- water_fading). Each such line is told apart by brackets after the name, which the mod
	-- makes from the material's id: its words, without the ones the name has and without the
	-- ones every material of that name begins with, each with a capital. So "Water" for
	-- water, "Water (Temp)" for water_temp, and "Magical Liquid (Bright)" for
	-- plasma_fading_bright. The two lists below are for where that doesn't read well.

	-- A word of an id that is written in its own way (otherwise it gets a capital first
	-- letter): the word as the id has it, then as it is shown.
	word = {
		tnt = "TNT",
	},

	-- What the brackets hold for one material, in place of what the mod would make: the
	-- material's id, then the text; "" for a line with no brackets (the name alone).
	variant = {
		-- Fungal Soil
		fungisoil = "",
		fungus_powder = "Powder",
		fungus_powder_bad = "Bad Powder",
		-- Molten Metal
		metal_nohit_molten = "No Hit",
		-- Molten Steel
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
}
