-- The settings menu's button "Reset Panel Position And Size" (asked for in play): it empties
-- the three hidden settings a moved or resized panel keeps, so the panel is in its usual
-- place and has its usual size again. While they are empty it is grey text, not a button.
-- settings.lua is loaded here as the menu loads it: alone, with the game's own file only.
dofile("tests/support/stubs.lua")
load_mod(true)
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function panel() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end

-- (the game's file for a settings menu: only what settings.lua uses of it)
local real_dofile = dofile
dofile = function(p) if p == "data/scripts/lib/mod_settings.lua" then return end return real_dofile(p) end
MOD_SETTING_SCOPE_RUNTIME = 1
mod_setting_group_x_offset = 0
real_dofile("settings.lua")
dofile = real_dofile
local entry, at, pad_at, log_at
for i, s in ipairs(mod_settings) do
  if s.id == "reset_panel" then entry, at = s, i end
  if s.id == "panel_pad" then pad_at = i end
  if s.id == "keep_log" then log_at = i end
end
check(entry ~= nil and entry.not_setting == true and type(entry.ui_fn) == "function", "the menu has the line, drawn by the mod, not a setting of its own")
check(entry.ui_name == "Reset Panel Position And Size", "its name: " .. tostring(entry.ui_name))
check(mod_settings[at - 1].id == "column_width" and at == pad_at + 2 and at < log_at, "it is right under the panel's two measures, Panel Padding and Column Width, above Keep A Log")
for line in (entry.ui_description .. "\n"):gmatch("(.-)\n") do
  check(#line <= 74, "a tooltip line fits the screen (" .. #line .. "): " .. line)
end

-- what the line draws: the menu's GUI (the stand-in's widget log, emptied first)
local function draw()
  for i = #gui_log, 1, -1 do gui_log[i] = nil end
  entry.ui_fn("potion_cellar", 1, false, 77, entry)
  local line, tip
  for _, w in ipairs(gui_log) do
    if w[1] == "button" or w[1] == "text" then line = w end
    if w[1] == "tooltip" then tip = w end
  end
  return line, tip
end
local KEYS = { "potion_cellar.panel_pos", "potion_cellar.panel_width", "potion_cellar.panel_height" }

-- The panel as it is to begin with ----------------------------------------------------------------
tap(KEY_CELLAR); step(3)
local usual = panel()
local ux, uy, uw, uh = usual[2], usual[3], usual[4], usual[5]
local line, tip = draw()
check(line[1] == "text" and line[2] == entry.ui_name and line.color and line.color[1] < 1, "the panel never moved: grey text, not a button")
check(tip and tip[2] == entry.ui_description and tip[3] ~= "", "its tooltip says so under what the button does: " .. tostring(tip and tip[3]))
click = { match = entry.ui_name }; draw(); click = nil
for _, k in ipairs(KEYS) do check(settings[k] == nil and next_settings[k] == nil, "a click on the grey line writes nothing: " .. k) end

-- Moved and resized -----------------------------------------------------------------------------
settings["potion_cellar.panel_pos"], settings["potion_cellar.panel_width"], settings["potion_cellar.panel_height"] = "40,80", "300", "200"
step(3)
local p = panel()
check(p[2] == 40 and p[3] == 80 and p[5] == 200 and p[4] < uw, "(the panel moved and resized: " .. p[2] .. "," .. p[3] .. ", " .. p[4] .. " x " .. p[5] .. ")")
line, tip = draw()
check(line[1] == "button" and line[2] == entry.ui_name and line[5] == 77, "now it is a button, with the widget id the menu gives it")
check(tip and tip[2] == entry.ui_description and tip[3] == "", "with its tooltip alone")
for _, k in ipairs(KEYS) do check(settings[k] ~= nil, "drawn, not clicked: nothing changes: " .. k) end
click = { match = entry.ui_name }
draw()
for _, k in ipairs(KEYS) do
  check(settings[k] == "" and next_settings[k] == "", "clicked: the setting is emptied, for the game now and for the menu's own copy: " .. k)
end
step(3)
p = panel()
check(p[2] == ux and p[3] == uy and p[4] == uw and p[5] == uh, "the panel is in its usual place and has its usual size again: " .. p[2] .. "," .. p[3] .. ", " .. p[4] .. " x " .. p[5])
line = draw()
check(line[1] == "text", "and the line is grey text again")

-- One of the three alone --------------------------------------------------------------------------
for _, k in ipairs(KEYS) do
  settings[k], next_settings[k] = "50,60", nil
  if k ~= KEYS[1] then settings[k] = "250" end
  check(draw()[1] == "button", "a button with only this one kept: " .. k)
  click = { match = entry.ui_name }; draw()
  check(settings[k] == "", "and a click empties it")
end
print = io.write
io.write("all checks passed\n")
