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
