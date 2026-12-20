-- Keyboard shortcuts (asked for in play), each a line of the mod settings under "Keyboard
-- Shortcuts": the cellar's own key (the tilde key to begin with, and another can be set; a
-- right-click puts the tilde back), Previous Page and Next Page (round the three pages), Filter
-- By Name, Mix New Potion and Reset Mixture (on the Mix page), and each of Browse
-- Cellar's boxes. Only the cellar's key has one to begin with. The others act only with the
-- cellar open, not while the filter box has the keyboard and not while a mouse button is held;
-- the cellar's key is typed in the filter box instead when it is a key the box reads.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function press(code) tap(code); step(2) end
local KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_F2 = 9, 10, 11, 13, 14, 15, 59

-- The menu --------------------------------------------------------------------------------------
local env = setmetatable({ dofile = function() end, MOD_SETTING_SCOPE_RUNTIME = 1, MOD_SETTING_SCOPE_NEW_GAME = 0 }, { __index = _G })
local fn = assert(loadfile("settings.lua")); setfenv(fn, env); fn()
local keys, usual, names = {}, {}, {}
for _, s in ipairs(env.mod_settings) do
  if tostring(s.id):find("^key_") then keys[#keys + 1] = s.id:sub(5); usual[s.id:sub(5)] = s.value_default; names[s.id:sub(5)] = s.ui_name end
end
check(table.concat(keys, ",") == table.concat(PC.SHORTCUTS, ","), "the menu has a line for each shortcut, in the mod's order: " .. table.concat(keys, ","))
local others_none = true
for id, v in pairs(usual) do if id ~= "open" and v ~= "" then others_none = false end end
check(usual.open == "53" and others_none, "the cellar's key is the tilde key to begin with; the others have none")
-- the Browse Collection page's boxes are kept in settings with no line in the menu (asked for
-- in play: their lines were unneeded); their shortcuts stay, saying where the box is
local BOXES = { show_unowned = true, merge_display = true, show_gases = true, show_fire = true, show_liquids = true, show_solids = true, show_static = true, show_misc = true }
local all_hidden, seen, tips_ok = true, 0, true
for _, s in ipairs(env.mod_settings) do
  if BOXES[s.id] then seen = seen + 1; all_hidden = all_hidden and s.hidden == true and s.value_default == true end
  if BOXES[tostring(s.id):gsub("^key_", "")] and tostring(s.id):find("^key_") then
    -- (the type boxes but Misc are on Mix Potions too: tests/mix_types.lua)
    local both = ({ key_show_gases = true, key_show_fire = true, key_show_liquids = true, key_show_solids = true, key_show_static = true })[s.id]
    tips_ok = tips_ok and s.ui_description == "Triggers '" .. s.ui_name .. (both and "' on Mix Potions if shown, else on Browse Collection" or "' on the Browse Collection page")
  end
end
check(seen == 8 and all_hidden, "the eight boxes' settings are there, ticked to begin with, and hidden from the menu")
check(tips_ok, "each box's shortcut says the pages it is on")
-- (the game's font has no tilde: seen in play, it drew something like a double quote)
local menu = io.open("settings.lua", "rb"):read("*a")
check(menu:find('[53] = "Tilde"', 1, true) and not menu:find('"~', 1, true), "the tilde key is named Tilde in the menu")
check(names.open == "Open or close the Cellar" and names.show_unowned == "Show Unowned" and names.page_next == "Next Page", "their names")

-- The cellar's key -----------------------------------------------------------------------------
globals["potion_cellar_amounts"] = "water=500;oil=300"
globals["potion_cellar_empties"] = "2,0"
step(2)
press(KEY_CELLAR)
check(PC.cellar_open, "the tilde key opens it, with no setting written")
press(KEY_CELLAR)
check(not PC.cellar_open, "and closes it")
settings["potion_cellar.key_open"] = tostring(KEY_F2)
press(KEY_CELLAR)
check(not PC.cellar_open, "another key set: the tilde key does nothing")
press(KEY_F2)
check(PC.cellar_open, "the key set opens it")
press(KEY_F2)
settings["potion_cellar.key_open"] = ""
press(KEY_CELLAR)
check(PC.cellar_open, "none set: the tilde key again")

-- Pages ----------------------------------------------------------------------------------------
check(PC.page() == "view", "(Browse Collection)")
press(KEY_G)
check(PC.page() == "view", "a key with no shortcut does nothing")
settings["potion_cellar.key_page_next"], settings["potion_cellar.key_page_prev"] = tostring(KEY_G), tostring(KEY_H)
press(KEY_G); check(PC.page() == "mix", "Next Page, from the last page round to the first: Mix Potions")
press(KEY_G); check(PC.page() == "retrieve", "then Manage Items")
press(KEY_G); check(PC.page() == "view", "then Browse Collection")
press(KEY_H); check(PC.page() == "retrieve", "Previous Page: Manage Items")
press(KEY_H); check(PC.page() == "mix", "and Mix Potions")

-- Not while a mouse button is held, nor with the cellar closed ----------------------------------
mouse_down = true; step()
press(KEY_G); check(PC.page() == "mix", "not while a mouse button is held")
mouse_down = false; step(2)
press(KEY_CELLAR); check(not PC.cellar_open, "(closed)")
press(KEY_G); check(PC.page() == "mix", "not with the cellar closed")
press(KEY_CELLAR); check(PC.cellar_open, "(open again)")

-- Mixing ---------------------------------------------------------------------------------------
settings["potion_cellar.key_mix"], settings["potion_cellar.key_reset"] = tostring(KEY_J), tostring(KEY_K)
PC.set_page("mix"); step(2)
PC.picked.water = 200; PC.save_cellar(); step()
press(KEY_K)
check(PC.picked_total() == 0 and globals["potion_cellar_picked"] == "", "Reset Mixture: nothing picked, and saved")
PC.picked.water = 200; PC.save_cellar(); step()
press(KEY_J)
check(PC.empties.flask == 1 and PC.amounts.water == 300, "Mix New Potion: one of the two empty flasks made with what was picked")
press(KEY_J); press(KEY_J)
check(PC.empties.flask == 0, "(the other)")
local before = #printed
press(KEY_J)
check(PC.empties.flask == 0 and printed[#printed] ~= nil and #printed > before and printed[#printed]:find(PC.text.mix.no_empty, 1, true),
  "none left: a message says why, as the grey button does: " .. tostring(printed[#printed]))
PC.set_page("view"); step(2)
local empties = PC.empties.flask
press(KEY_J)
check(PC.empties.flask == empties, "not on Browse Collection: nothing to mix there")

-- The boxes ------------------------------------------------------------------------------------
settings["potion_cellar.key_show_gases"] = tostring(KEY_L)
local was = PC.box("show_gases")
press(KEY_L)
check(PC.box("show_gases") == not was and printed[#printed]:find("Show Gases", 1, true), "a box's shortcut ticks or unticks it, with the box's message")
press(KEY_L)
check(PC.box("show_gases") == was, "and back")

-- The filter box -------------------------------------------------------------------------------
settings["potion_cellar.key_search"] = tostring(KEY_F2)
settings["potion_cellar.key_open"] = ""
press(KEY_F2)
check(PC.ui.search_focus == true, "Filter By Name: the box has the keyboard")
press(KEY_G)
check(PC.page() == "view" and PC.filter_text == "g", "a shortcut's key is typed there, not acted on: " .. tostring(PC.filter_text))
settings["potion_cellar.key_open"] = tostring(KEY_F)
press(KEY_F)
check(PC.cellar_open and PC.filter_text == "gf", "the cellar's key set to a letter: typed there too, the cellar stays open")
settings["potion_cellar.key_open"] = ""
press(KEY_CELLAR)
check(not PC.cellar_open, "the tilde key, which the box doesn't read, closes it")
io.write("\nall checks passed\n")
