-- Stand-ins for the parts of the Noita API that the mod uses, so its logic can be run outside
-- the game with LuaJIT (the Lua Noita uses). Run the tests from the mod folder:
--   sh tests/run_tests.sh
-- Begun from the sister mod Spellbook Inventory's tests, with the game's substances and items
-- added.
--
-- Entities, components, globals and mod settings are plain tables. GUI calls record what
-- would be drawn into `gui_log`, and tests "click" or "hover" widgets by label or sprite
-- (`click`, `hover_label`, `hover_xy`). Mouse buttons: `mouse_down`, `right_down`.
-- These stand-ins are a model of the game, not the game.
MOD_ROOT = "./"  -- tests are run from the mod folder
globals, settings, printed = {}, {}, {}
-- What the mod hands the game to save, in every test: the run's values (world_state.xml) and
-- what it writes into entities (player.xml). The game writes them into the save as they are,
-- and a double quote in one loses the rest of the file when it is read back (save_and_reopen,
-- below); <, > and & aren't known to be read back either. So writing one fails the test.
function saveable(what, v)
  if type(v) == "table" then for _, x in pairs(v) do saveable(what, x) end end
  if type(v) == "string" and string.find(v, '["<>&]') then
    error("FAIL: " .. what .. " written with a character the save file can't hold: " .. v, 3)
  end
end
function GlobalsSetValue(k, v) saveable("the run's value " .. k, v); globals[k] = v end
function GlobalsGetValue(k, d) local v = globals[k]; if v == nil then return d end; return v end
-- A save and quit, and the game opened again, as seen in play: the game writes the run's values
-- into the save's world_state.xml in the order of their keys, as they are, and reading it back
-- stops at a value with a double quote in it: that value and every value after it are gone.
function save_and_reopen()
  local keys = {}
  for k in pairs(globals) do keys[#keys + 1] = k end
  table.sort(keys)
  local lost = false
  for _, k in ipairs(keys) do
    if string.find(globals[k], '"', 1, true) then lost = true end
    if lost then globals[k] = nil end
  end
end
function ModSettingGet(k) return settings[k] end
-- (the game's translation of a text key: here the key itself; the substances' and the items'
-- names are added further down, and a test can have its own)
function GameTextGetTranslatedOrNot(s) return s end
function GamePrint(s) printed[#printed+1] = s end
frame_num = 0
-- (frozen_frame: the game's frame counter standing still at that number while it is set)
function GameGetFrameNum() return frozen_frame or frame_num end
inventory_open = false
function GameIsInventoryOpen() return inventory_open end
keys_down = {}
function InputIsKeyDown(k) return keys_down[k] == true end
-- (a key pressed for the next frame only: end_of_frame lets it go. KEY_CELLAR: the key that
-- opens and closes the cellar)
local tapped = {}
function tap(k) keys_down[k] = true; tapped[k] = true end
KEY_CELLAR = 53

local loaded = {}
function dofile_once(p)
  if loaded[p] then return end; loaded[p] = true
  if p:match("^mods/potion_cellar/") then dofile(MOD_ROOT .. p:gsub("^mods/potion_cellar/", "")) end
end

-- Entities
ents, comps, next_ent, next_comp = {}, {}, 1, 1
function new_entity(name, parent)
  local e = next_ent; next_ent = next_ent + 1
  ents[e] = { name = name or "", parent = parent, children = {}, comps = {}, x = 0, y = 0 }
  if parent then table.insert(ents[parent].children, e) end
  return e
end
function add_comp(e, type_, fields)
  local c = next_comp; next_comp = next_comp + 1
  comps[c] = { type = type_, f = fields or {} }
  table.insert(ents[e].comps, c); return c
end
function EntityGetIsAlive(e) return ents[e] ~= nil and not ents[e].dead end
function EntityGetParent(e) return ents[e].parent or 0 end
function EntityAddComponent2(e, t, f) saveable("a " .. t, f); return add_comp(e, t, f) end
function EntityRemoveComponent(e, c) for i, x in ipairs(ents[e].comps) do if x == c then table.remove(ents[e].comps, i) break end end end
function EntityGetComponentIncludingDisabled(e, t) local o = {} for _, c in ipairs(ents[e].comps) do if comps[c].type == t then o[#o+1] = c end end if #o == 0 then return nil end return o end
mouse_down = false
right_down = false
function InputIsMouseButtonDown(b) if b == 1 then return mouse_down end if b == 2 then return right_down end return false end
-- the mouse wheel: wheel = 1 for a notch down this frame, -1 for a notch up (buttons 5 and 4)
wheel = 0
function InputIsMouseButtonJustDown(b) return (b == 5 and wheel == 1) or (b == 4 and wheel == -1) end
function set_parent(e, p)
  EntityRemoveFromParent(e)
  if p and p ~= 0 then ents[e].parent = p; table.insert(ents[p].children, e) end
end
function EntityGetAllChildren(e) if not ents[e] or #ents[e].children == 0 then return nil end; local o = {}; for i,c in ipairs(ents[e].children) do o[i]=c end; return o end
function EntityGetName(e) return ents[e].name end
function EntityGetTransform(e) return ents[e].x, ents[e].y end
function EntityGetFirstComponentIncludingDisabled(e, t) for _, c in ipairs(ents[e].comps) do if comps[c].type == t then return c end end end
-- (a field that is a list comes as a table, as the game gives a flask's amounts; one of two numbers as two values)
function ComponentGetValue2(c, k) local v = comps[c].f[k]; if k == "count_per_material_type" then return v end; if type(v) == "table" then return v[1], v[2] end; return v end
function ComponentSetValue2(c, k, a, b) saveable("a component's " .. k, a); saveable("a component's " .. k, b); if b ~= nil then comps[c].f[k] = { a, b } else comps[c].f[k] = a end end
function EntityRemoveFromParent(e) local p = ents[e].parent; if p then for i,c in ipairs(ents[p].children) do if c == e then table.remove(ents[p].children, i) break end end end; ents[e].parent = nil end
-- as in the game, a killed entity is only removed at the end of the frame: until then
-- EntityGetWithTag still lists it (seen in play: the cards killed while loading were found again)
killed_this_frame = {}
-- What a flask or pouch does as it dies, as the game's have it: it spills what it holds
-- (on_death_spill), throws glass shards (a LuaComponent with a script_death) and can burst
-- (ExplodeOnDamageComponent). Counted here, for a test to see that none of it happened.
world_spills, world_shards, world_bursts = 0, 0, 0
function EntityKill(e)
  for _, c in ipairs(ents[e].comps) do
    local comp = comps[c]
    if comp.type == "MaterialInventoryComponent" and comp.f.on_death_spill then
      for _, n in ipairs(comp.f.count_per_material_type or {}) do if n > 0 then world_spills = world_spills + 1 break end end
    elseif comp.type == "LuaComponent" and (comp.f.script_death or "") ~= "" then world_shards = world_shards + 1
    elseif comp.type == "ExplodeOnDamageComponent" then world_bursts = world_bursts + 1 end
  end
  ents[e].dead = true; ents[e].listed = true; killed_this_frame[#killed_this_frame + 1] = e; EntityRemoveFromParent(e)
end
-- The game's inventory opens and closes when ControlsComponent.mButtonFrameInventory is the
-- frame's number as the inventory is updated (read in the game's program: it compares the
-- field with the counter GameGetFrameNum reads, and toggles InventoryGuiComponent.mActive,
-- closing it its own way). Here the update is after the mod's frame; with
-- inventory_update_first = true it is before it, as seen in play (the next frame's update,
-- before the mod: done here, with the next frame's number). inventory_stuck = true stands for
-- a game that doesn't close it.
function end_of_frame()
  local counter = GameGetFrameNum()
  if inventory_update_first and not frozen_frame then counter = counter + 1 end
  if comps[CONTROLS].f.mButtonFrameInventory == counter and not inventory_stuck then inventory_open = not inventory_open end
  -- (the game's darkening of its world: each frame a part of the way to half strength with
  -- the inventory open and to none with it closed, as read in the game's program)
  do
    local f = comps[INVENTORY_GUI].f
    f.mBackgroundOverlayAlpha = f.mBackgroundOverlayAlpha + ((inventory_open and 0.5 or 0) - f.mBackgroundOverlayAlpha) * (7 / 60)
  end
  -- (the item in the player's hand, as read in the game's program and seen in play. The game
  -- names the one it is told to hold as the one it holds; it switches the parts of the one
  -- put away and of the one taken only for an entity in a table of its own, `hand_known`
  -- here, which its own taking in hand fills and which is empty as the game starts. Its
  -- start-up routine, run while mInitialized is false, takes the item at
  -- mSavedActiveItemIndex among inventory_quick's children in hand itself, and then gives
  -- every carried item its parts by where it is; each frame it writes the held item's index
  -- there. hand_stuck = true stands for a game that doesn't get to any of it)
  do
    local f = comps[INV2].f
    -- (an item's parts by their tags: for the hand on the one the game is told to hold, for
    -- the inventory on the others, for the world off)
    local function parts(e)
      if not ents[e] or ents[e].dead then return end
      local in_hand = f.mActiveItem == e
      for _, c in ipairs(ents[e].comps or {}) do
        local hand, inv, tagged = false, false, false
        for _, t in ipairs(comps[c].tags or {}) do
          if t == "enabled_in_hand" then hand, tagged = true, true
          elseif t == "enabled_in_inventory" then inv, tagged = true, true
          elseif t == "enabled_in_world" then tagged = true end
        end
        if tagged then comps[c].enabled = (hand and in_hand) or (inv and not in_hand) end
      end
    end
    if not hand_stuck then
      local starting = f.mInitialized == false
      if starting then
        local item = ents[INV_QUICK].children[(f.mSavedActiveItemIndex or 0) + 1]
        if item then hand_known[item] = true; f.mActiveItem = item end
      end
      if f.mActualActiveItem ~= f.mActiveItem then
        local old = f.mActualActiveItem
        f.mActualActiveItem = f.mActiveItem
        if hand_known[old] then parts(old) end
        if hand_known[f.mActiveItem] then parts(f.mActiveItem) end
      end
      if starting then
        for _, e in ipairs(ents[INV_QUICK].children) do parts(e) end
        f.mInitialized = true
      end
      for i, e in ipairs(ents[INV_QUICK].children) do
        if e == f.mActiveItem then f.mSavedActiveItemIndex = i - 1 end
      end
    end
  end
  for k in pairs(tapped) do keys_down[k] = nil end; tapped = {}
  for _, e in ipairs(killed_this_frame) do ents[e].listed = nil end; killed_this_frame = {}
end
-- (a flask or a pouch goes into one of the inventory's four slots for items; with none free
-- it stays where it is, and that is counted. The game chooses no slot for it (read in the
-- game's program: its pick-up only chooses one for a spell card, and the game's own code
-- writes the slot into an item before it calls it): it keeps the slot it comes with, a new
-- entity's being the first. Seen in play, with items in the first, second and fourth slots:
-- one that came with the first slot was put in the second, onto the item there. So here an
-- item that comes with a taken slot is moved one along, whatever is there, and the items are
-- kept in the order of their slots, as the game was seen to keep them.)
pickups_refused = 0
function item_slot(e) return comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f.inventory_slot end
function GamePickUpInventoryItem(who, item, fx)
  -- (an item goes where its file says, preferred_inventory: the flasks and pouches of every
  -- make to the slots for items; here they are the things that hold materials)
  local to_quick = comps[EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")].f.preferred_inventory == "QUICK"
  if to_quick or EntityHasTag(item, "potion") or EntityHasTag(item, "powder_stash") or EntityGetFirstComponentIncludingDisabled(item, "MaterialInventoryComponent") then
    local items, taken = 0, {}
    for _, other in ipairs(ents[INV_QUICK].children) do
      if not EntityHasTag(other, "wand") then items = items + 1; taken[item_slot(other)[1]] = true end
    end
    if items >= 4 then pickups_refused = pickups_refused + 1 return end
    ents[item].parent = INV_QUICK; table.insert(ents[INV_QUICK].children, item)
    -- (seen in play: an item the game has just picked up is switched when it is told to hold it)
    hand_known[item] = true
    local came_with = item_slot(item)[1]
    local order = {}
    for i, other in ipairs(ents[INV_QUICK].children) do
      order[i] = { e = other, wand = EntityHasTag(other, "wand"), x = EntityHasTag(other, "wand") and 0 or item_slot(other)[1], i = i }
    end
    table.sort(order, function(a, b)
      if a.wand ~= b.wand then return a.wand end
      if a.x ~= b.x then return a.x < b.x end
      return a.i < b.i
    end)
    for i, o in ipairs(order) do ents[INV_QUICK].children[i] = o.e end
    if taken[came_with] then item_slot(item)[1] = came_with + 1 end
    return
  end
  ents[item].parent = INV_FULL; table.insert(ents[INV_FULL].children, item)
end
PLAYER = new_entity("player")
INV2 = add_comp(PLAYER, "Inventory2Component", { full_inventory_slots_x = 16, full_inventory_slots_y = 1 })
CONTROLS = add_comp(PLAYER, "ControlsComponent", { enabled = true })
INVENTORY_GUI = add_comp(PLAYER, "InventoryGuiComponent", { mActive = false, mBackgroundOverlayAlpha = 0 })
-- (the player's camera: tests/camera.lua has the game's side of it)
CAMERA = add_comp(PLAYER, "PlatformShooterPlayerComponent", { move_camera_with_aim = true, mSmoothedCameraPosition = { 0, 0 },
  mSmoothedAimingVector = { 0, 0 }, mCameraDistanceLerped = 0, mHasGamepadControlsPrev = false })
INV_QUICK = new_entity("inventory_quick", PLAYER)
WAND = new_entity("wand", INV_QUICK)
INV_FULL = new_entity("inventory_full", PLAYER)
-- (the game's world state entity: nothing here reads it)
new_entity("world_state")

-- GUI: records widgets; scripted clicks target widgets by sprite or label.
gui_log = {}
click = nil -- { match = "bomb.png" or label, right = bool }
-- A GUI gives the screen's size in interface pixels (640 x 360) once its first frame has
-- started, and before that the game's internal size, which the mouse's position on the screen
-- is in units of (seen in play: 1280 x 720). A test may change screen_units.
screen_units = { 1280, 720 }
local guis, gui_started = 0, {}
function GuiCreate() guis = guis + 1; return guis end
function GuiDestroy(g) gui_started[g] = nil end
-- The game's animations for widgets: what is drawn between Begin and End takes part. anim_log
-- has each call of the frame, a Begin and an End with how many widgets were drawn before it
-- (.at). Each Begin needs its End before the frame is over.
anim_log = {}
local anim_open = 0
function GuiAnimateBegin(g) anim_open = anim_open + 1; table.insert(anim_log, { "begin", at = #gui_log }) end
function GuiAnimateEnd(g)
  if anim_open == 0 then error("GuiAnimateEnd without a GuiAnimateBegin", 2) end
  anim_open = anim_open - 1; table.insert(anim_log, { "end", at = #gui_log })
end
function GuiAnimateAlphaFadeIn(g, id, speed, step, reset) table.insert(anim_log, { "fade", id, speed, step, reset }) end
function GuiAnimateScaleIn(g, id, acceleration, reset) table.insert(anim_log, { "scale", id, acceleration, reset }) end
function GuiStartFrame(g)
  if anim_open ~= 0 then error("a GuiAnimateBegin of the frame before was never ended", 2) end
  if g then gui_started[g] = true end; gui_log = {}; anim_log = {}
end
-- (the interface's size, as the game has it; a test that wants more of a list in view than
-- the game's screen has room for makes it taller)
screen_ui = { 640, 360 }
function GuiGetScreenDimensions(g)
  if g and not gui_started[g] then return screen_units[1], screen_units[2] end
  return screen_ui[1], screen_ui[2]
end
function GuiGetTextDimensions(g, s) return #s * 5, 9 end
-- a colour set for the next widget is recorded on it as .color = { r, g, b }
local next_color = nil
local next_options = {}
local function take_color() local c = next_color; next_color = nil; return c end
-- and a z set for the next widget as .z
local next_z = nil
local function take_z() local z = next_z; next_z = nil; return z end
-- (a text is the widget GuiGetPreviousWidgetInfo then reports on, as in the game)
function GuiText(g, x, y, s, scale, font) next_options = {}; last_widget = { "text", s, x, y, color = take_color(), font = font, z = take_z() }; table.insert(gui_log, last_widget) end
-- click = { match = label }: the game reports a click on the button with that label (or picture).
-- click = { at_mouse = true }: a click where the mouse is (mouse_at_ui). As seen in play, the
-- game reports it on the first text button drawn whose text's area holds the mouse. It reports
-- a line of text as 11 tall, but had the mouse on a button just under those rows too (Hide
-- unowned, from the top of the list 11 under it): here a button's area is taken as 12 tall,
-- which is a guess at how far that reaches.
local function clicked(key, x, y)
  if click and click.match == key then local c = click; click = nil; return not c.right, c.right == true end
  if click and click.at_mouse and x then
    local mx, my = mouse_screen[1] * 640 / screen_units[1], mouse_screen[2] * 360 / screen_units[2]
    if mx >= x and mx < x + GuiGetTextDimensions(nil, key) and my >= y and my < y + 12 then click = nil; return true, false end
  end
  return false, false
end
function GuiButton(g, id, x, y, label) last_widget = { "button", label, x, y, id, color = take_color(), z = take_z(), options = next_options }; next_options = {}; table.insert(gui_log, last_widget); return clicked(label, x, y) end
-- (scale_y 0 means the same as scale, as in the game)
function GuiImage(g, id, x, y, s, a, sx, sy) next_options = {}; local c = take_color(); last_widget = { "image", s, x, y, a, id, color = c, z = take_z(), sx = sx or 1, sy = (sy == nil or sy == 0) and (sx or 1) or sy }; table.insert(gui_log, last_widget) end
function GuiImageButton(g, id, x, y, t, s) next_options = {}; last_widget = { "imagebutton", s, x, y, id, z = take_z() }; table.insert(gui_log, last_widget); return clicked(s) end
function GuiTooltip(g, t, d) table.insert(gui_log, { "tooltip", t, d }) end
function GuiTextInput(g, id, x, y, text, w) last_widget = { "input", id, text, x = x, y = y, w = w, options = next_options, z = take_z() }; next_options = {}; table.insert(gui_log, last_widget); return text end
hover_input = false   -- the mouse over the text input
mouse_point = nil
HB_SPRITE = "mods/potion_cellar/files/gfx/hit_area.png"
input_reported_h = 11   -- the height the game reports for a text input
input_reported_dy = 0   -- and how far under where it was asked for the game reports its top
hover_label = nil
hover_pattern = nil
hover_ids = nil
last_widget = nil
function GuiGetPreviousWidgetInfo()
  -- (the game reports a text input about 3.5 wider than it draws it)
  if last_widget and last_widget[1] == "input" then return false, false, hover_input, last_widget.x, last_widget.y + input_reported_dy, last_widget.w + 3.5, input_reported_h end
  -- hover_ids = { [id] = true }: the images with these IDs (the game counts both of two images
  -- that touch as under the mouse at their shared edge)
  if hover_ids and last_widget and last_widget[1] == "image" and hover_ids[last_widget[6]] then return false, false, true end
  -- mouse_point = { x, y }: the mouse at a point. As in the game, an image counts as under the
  -- mouse within a square as wide as it is drawn: its height scale is ignored (seen in play: a
  -- transparent image drawn 98 x 11 counted as under the mouse 98 down)
  if mouse_point and last_widget and (last_widget[1] == "image" or last_widget[1] == "imagebutton") then
    local size = 18 * (last_widget.sx or 1)
    local px, py = mouse_point[1], mouse_point[2]
    return false, false, (last_widget[2] == HB_SPRITE and px >= last_widget[3] and px < last_widget[3] + size
      and py >= last_widget[4] and py < last_widget[4] + size)
  end
  -- hover_label with hover_xy: the one widget with that label (or sprite) drawn at that place
  if hover_xy and last_widget and (last_widget[1] == "image" or last_widget[1] == "imagebutton" or last_widget[1] == "button") then
    return false, false, (last_widget[2] == hover_label and last_widget[3] == hover_xy[1] and last_widget[4] == hover_xy[2])
  end
  -- hover_pattern: the text button whose label holds it (a Lua pattern)
  if hover_pattern and last_widget and last_widget[1] == "button" and last_widget[2]:find(hover_pattern) then return false, false, true end
  return false, false, (hover_label ~= nil and last_widget ~= nil and last_widget[2] == hover_label)
end
function GuiGetImageDimensions(g, s, scale) return 20 * (scale or 1), 20 * (scale or 1) end
function GuiZSetForNextWidget(g, z) next_z = z end
-- options set for the next widget (GUI_OPTION.NonInteractive is 2 here) are recorded on a text
-- input as .options
function GuiOptionsAddForNextWidget(g, o) next_options[#next_options + 1] = o end
function GuiColorSetForNextWidget(g, r, gr, b) next_color = { r, gr, b } end
function GuiImageNinePiece(g, id, x, y, w, h, alpha, sprite, sprite_highlight)
	table.insert(gui_log, { "panel", x, y, w, h, z = take_z(), alpha = alpha, sprite = sprite, sprite_highlight = sprite_highlight })
end
function ModSettingSet(k, v) settings[k] = v end
-- the mod settings menu's values (applied when it closes)
next_settings = {}
function ModSettingSetNextValue(k, v) next_settings[k] = v end
function ModSettingGetNextValue(k) local v = next_settings[k]; if v == nil then return settings[k] end; return v end
tags = {}
function EntityHasTag(e, t) return tags[e] and tags[e][t] or false end
function add_tag(e, t) tags[e] = tags[e] or {}; tags[e][t] = true end
effects = {}
function GameGetGameEffectCount(e, name) return effects[name] or 0 end
function EntityGetWithTag(t)
  local o = {}
  if t == "player_unit" then return { PLAYER } end
  if t == "card_action" then
    for e, en in pairs(ents) do if en.name == "card" and (not en.dead or en.listed) then o[#o+1] = e end end
    return o
  end
  for e, ts in pairs(tags) do if ts[t] and not ents[e].dead then o[#o+1] = e end end
  return o
end


-- The mouse: on the screen, in units of the game's internal size (screen_units, 1280 x 720),
-- as the game reports it, and in world coordinates (camera at 0,0; a view 320 x 180 here, so
-- that the scale to the interface's 640 is 2 and nothing is rounded); mouse_at_ui(x, y) places
-- it at UI pixels.
mouse_screen = { -20000, -20000 }
function InputGetMousePosOnScreen() return mouse_screen[1], mouse_screen[2] end
mouse_world = { -10000, -10000 }
function DEBUG_GetMouseWorld() return mouse_world[1], mouse_world[2] end
function GameGetCameraPos() return 0, 0 end
-- The sounds played, "bank event" each, from the start (sounds_since(n): those after the first n).
sounds = {}
function GamePlaySound(bank, event, x, y) sounds[#sounds + 1] = bank .. " " .. event end
function sounds_since(n)
  local out = {}
  for i = n + 1, #sounds do out[#out + 1] = sounds[i] end
  return table.concat(out, ", ")
end
local magic = { VIRTUAL_RESOLUTION_X = 320, VIRTUAL_RESOLUTION_Y = 180, VIRTUAL_RESOLUTION_OFFSET_X = -1, VIRTUAL_RESOLUTION_OFFSET_Y = -1 }
function MagicNumbersGetValue(k) return magic[k] end
function mouse_at_ui(x, y)
  mouse_screen = { x * screen_units[1] / 640, y * screen_units[2] / 360 }
  mouse_world = { x / 2 - 160 - 1, y / 2 - 90 + 1 }
end

-- The game's substances: its liquids and its powders by material id, each with a number (its
-- type) and a name to translate. As in the game, several share a name (Water is three).
local MATERIALS = {
  liquids = { "water", "water_temp", "water_ice", "oil", "alcohol", "magic_liquid_teleportation", "cursed_liquid", "magic_liquid_unstable_teleportation" },
  sands = { "sand", "bone", "gunpowder", "gunpowder_explosive" },
  gases = { "magic_gas_hp_regeneration" },
}
local UI_NAMES = { water = "Water", water_temp = "Water", water_ice = "chilly water", oil = "oil", alcohol = "whiskey",
  magic_liquid_teleportation = "teleportatium", cursed_liquid = "greed-cursed liquid", magic_liquid_unstable_teleportation = "exceedingly unstable teleportatium", magic_gas_hp_regeneration = "Healium", sand = "sand", bone = "bone dust", gunpowder = "gunpowder", gunpowder_explosive = "gunpowder" }
-- (type 0 is air, as in the game: none of the lists gives it)
local material_types = { "air" }
for _, kind in ipairs({ "liquids", "sands", "gases" }) do
  for _, id in ipairs(MATERIALS[kind]) do material_types[#material_types + 1] = id end
end
-- (a material the game has and none of its three lists gives)
material_types[#material_types + 1] = "fire"
-- A material's id by its type, as the game counts them: from 0.
function CellFactory_GetName(t) return material_types[t + 1] end
-- One more material of the game's, for a test (before load_mod): its id, the name the game
-- shows for it, and the list that gives it ("liquids", "sands" or "gases"; none: the game has
-- it and none of the three lists gives it, as rock).
function game_material(id, name, list)
  material_types[#material_types + 1] = id
  UI_NAMES[id] = name
  if list then table.insert(MATERIALS[list], id) end
end

-- A flask or a pouch the player carries, as the game's are: kind "flask" or "pouch";
-- contents: by material id, how much. opts.sprite: another picture in the inventory;
-- opts.name: another name; opts.ui_name: another name while held; opts.holds: another
-- barrel_size; opts.no_tag: without the flask's (or the pouch's) tag;
-- opts.loose: lying in the world, not carried. A carried one is in the first slot for items
-- that none is in (opts.slot: in that one, counted from 0).
add_tag(WAND, "wand")
function make_container(kind, contents, opts)
  local e = new_entity(kind, not (opts and opts.loose) and INV_QUICK or nil)
  if not (opts and opts.no_tag) then add_tag(e, kind == "flask" and "potion" or "powder_stash") end
  local slot = opts and opts.slot or 0
  if not (opts and (opts.loose or opts.slot)) then
    local taken = {}
    for _, other in ipairs(ents[INV_QUICK].children) do
      if other ~= e and not EntityHasTag(other, "wand") then taken[item_slot(other)[1]] = true end
    end
    while taken[slot] do slot = slot + 1 end
  end
  add_comp(e, "ItemComponent", { inventory_slot = { slot, 0 }, item_name = opts and opts.name or (kind == "flask" and "$item_potion" or "$item_powder_stash_3"), ui_sprite = opts and opts.sprite or (kind == "flask" and "data/ui_gfx/items/potion.png" or "data/ui_gfx/items/material_pouch.png") })
  local counts = {}
  for i, id in ipairs(material_types) do counts[i] = contents[id] or 0 end
  for id in pairs(contents) do local known = false; for _, other in ipairs(material_types) do known = known or other == id end; assert(known, "no such material: " .. id) end
  add_comp(e, "MaterialInventoryComponent", { count_per_material_type = counts, on_death_spill = true })
  add_comp(e, "MaterialSuckerComponent", { barrel_size = opts and opts.holds or (kind == "flask" and 1000 or 1500) })
  -- (the name the game gives it while held, its game file's: opts.ui_name for another)
  add_comp(e, "AbilityComponent", { ui_name = opts and opts.ui_name or (kind == "flask" and "$item_potion_with_material" or "$item_powder_stash_with_material_3") })
  add_comp(e, "LuaComponent", { script_item_picked_up = "data/scripts/items/potion_effect.lua" })
  add_comp(e, "LuaComponent", { script_death = "data/scripts/items/potion_glass_break.lua" })
  add_comp(e, "ExplodeOnDamageComponent", {})
  return e
end
-- Any other item the player carries (a stone, a book): name: what the game shows for it;
-- opts.sprite: its picture in the inventory; opts.slot: its slot for items, counted from 0
-- (otherwise the first none is in); opts.fields: more of its ItemComponent's fields.
function make_item(name, opts)
  local e = new_entity("item", INV_QUICK)
  local slot = opts and opts.slot
  if not slot then
    local taken = {}
    for _, other in ipairs(ents[INV_QUICK].children) do
      local ic = other ~= e and not EntityHasTag(other, "wand") and EntityGetFirstComponentIncludingDisabled(other, "ItemComponent")
      if ic then taken[comps[ic].f.inventory_slot[1]] = true end
    end
    slot = 0
    while taken[slot] do slot = slot + 1 end
  end
  local fields = { inventory_slot = { slot, 0 }, item_name = name, ui_sprite = opts and opts.sprite or ("data/ui_gfx/items/" .. name:lower():gsub("%W", "_") .. ".png") }
  for k, v in pairs(opts and opts.fields or {}) do fields[k] = v end
  add_comp(e, "ItemComponent", fields)
  if opts and opts.file then ents[e].file = opts.file end
  return e
end
-- A new entity with nothing in it, and an entity made another's child: as in the game, only
-- one that has no parent (the game's own scripts take it from its parent first).
-- (an entity's components switched on or off by their tag: each call is in `tag_switches`,
-- "entity tag on" or "entity tag off")
tag_switches = {}
-- (the entities the game's own taking in hand has seen since the game started: the frame's
-- end has what it is for. A test empties it to stand for a game started since)
hand_known = {}
function EntitySetComponentsWithTagEnabled(e, tag, on)
  tag_switches[#tag_switches + 1] = e .. " " .. tag .. " " .. (on and "on" or "off")
  for _, c in ipairs(ents[e] and ents[e].comps or {}) do
    for _, t in ipairs(comps[c].tags or {}) do if t == tag then comps[c].enabled = on end end
  end
end
function EntityCreateNew(name) return new_entity(name) end
function EntityAddChild(parent, child)
  assert(ents[parent] and ents[child], "EntityAddChild: no such entity")
  assert(ents[child].parent == nil, "EntityAddChild: entity " .. tostring(child) .. " still has a parent")
  ents[child].parent = parent; table.insert(ents[parent].children, child)
end
function AddMaterialInventoryMaterial(e, id, n)
  local c = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
  for i, other in ipairs(material_types) do
    if other == id then comps[c].f.count_per_material_type[i] = comps[c].f.count_per_material_type[i] + n return end
  end
  error("AddMaterialInventoryMaterial: no such material: " .. tostring(id))
end
function ComponentGetIsEnabled(c) return comps[c].enabled ~= false end
-- (an entity's components, and a component's tags: a test gives a component its tags in
-- comps[c].tags, a list)
function EntityGetAllComponents(e) local o = {}; for i, c in ipairs(ents[e] and ents[e].comps or {}) do o[i] = c end; return o end
function ComponentHasTag(c, tag) for _, t in ipairs(comps[c].tags or {}) do if t == tag then return true end end return false end
function EntitySetComponentIsEnabled(e, c, on) comps[c].enabled = on end
-- An entity made from a file, as the game makes a flask or a pouch: the game's flask and
-- pouch each have a script that fills them as they are made (the flask's first LuaComponent,
-- the pouch's second). A file made from one of them (<Base file=...>) changes the base's
-- components in their order: the game's own empty flask switches the flask's first
-- LuaComponent off. A file of the mod's is read from the mod's folder, so this is what its
-- own entity file comes to. Each file loaded is in `entities_loaded`.
entities_loaded = {}
local GAME_ENTITIES = {
  ["data/entities/items/pickup/potion.xml"] = { kind = "flask", fill_at = 1, fill = "water", amount = 1000, script = "data/scripts/items/potion.lua" },
  ["data/entities/items/pickup/powder_stash.xml"] = { kind = "pouch", fill_at = 2, fill = "sand", amount = 300, script = "data/scripts/items/powder_stash.lua" },
  -- (the game's jar: its flask with another glass and picture)
  ["data/entities/items/pickup/jar.xml"] = { kind = "flask", sprite = "data/ui_gfx/items/jar.png", fill_at = 1, fill = "water", amount = 1000, script = "data/scripts/items/potion.lua" },
  -- (its other flasks: the beer bottle, with no tag of the flask's; the one an alchemist
  -- throws, filled by a script of its own; the cocktail, which no script fills: it is made
  -- holding oil, and has the flask's picture, a name of its own and no tag of the flask's)
  ["data/entities/items/easter/beer_bottle.xml"] = { kind = "flask", no_tag = true, sprite = "data/items_gfx/beer_bottle.png", fill_at = 1, fill = "water", amount = 1000, script = "data/scripts/items/potion.lua" },
  ["data/entities/items/pickup/potion_aggressive.xml"] = { kind = "flask", sprite = "data/ui_gfx/items/potion_alchemist.png", fill_at = 1, fill = "water", amount = 1000, script = "data/scripts/items/potion_aggressive.lua" },
  ["data/entities/projectiles/cocktail.xml"] = { kind = "flask", no_tag = true, name = "$item_cocktail", fill = "oil", amount = 401 },
}
local GAME_FILES_XML = {
  ["data/entities/items/pickup/potion_empty.xml"] = '<Entity><Base file="data/entities/items/pickup/potion.xml"><LuaComponent _enabled="0"></LuaComponent></Base></Entity>',
}
-- An item's file a test has given the game (GAME_FILES): the item it makes lies in the world,
-- with the tags of its entity and the fields of its ItemComponent and the name of its
-- UIInfoComponent, those of the files it is made from first.
local function item_file(file, into)
  local text = (GAME_FILES[file] or ""):gsub("<!%-%-.-%-%->", "")
  for base in text:gmatch('<Base%s+file%s*=%s*"([^"]+)"') do item_file(base, into) end
  for open in text:gmatch("<ItemComponent%f[^%w_]([^>]*)>") do
    for key, value in open:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do into.item[key] = value end
  end
  for open in text:gmatch("<UIInfoComponent%f[^%w_]([^>]*)>") do into.info = open:match('name%s*=%s*"([^"]*)"') or into.info end
  local root = text:match("<Entity%f[^%w_]([^>]*)>")
  for tag in ((root and root:match('tags%s*=%s*"([^"]*)"')) or ""):gmatch("[^,%s]+") do into.tags[tag] = true end
  return into
end
function EntityLoad(file, x, y)
  entities_loaded[#entities_loaded + 1] = file
  local base, switched_off = GAME_ENTITIES[file], {}
  if not base and not GAME_FILES_XML[file] and GAME_FILES[file] then
    local f = item_file(file, { item = {}, tags = {} })
    local e = new_entity("item")
    ents[e].x, ents[e].y = x, y
    for tag in pairs(f.tags) do add_tag(e, tag) end
    f.item.inventory_slot = { 0, 0 }
    add_comp(e, "ItemComponent", f.item)
    if f.info then add_comp(e, "UIInfoComponent", { name = f.info }) end
    return e
  end
  if not base then
    local text = GAME_FILES_XML[file]
    if not text and file:sub(1, #"mods/potion_cellar/") == "mods/potion_cellar/" then
      local f = io.open(MOD_ROOT .. file:sub(#"mods/potion_cellar/" + 1), "r")
      if f then text = f:read("*a"); f:close() end
    end
    assert(text, "EntityLoad: no such file: " .. tostring(file))
    text = text:gsub("<!%-%-.-%-%->", "")
    base = assert(GAME_ENTITIES[text:match('<Base%s+file="([^"]+)"')], "EntityLoad: " .. file .. " is made from no entity known here")
    local n = 0
    for attributes in text:gmatch("<LuaComponent(.-)>") do
      n = n + 1
      if attributes:find('_enabled="0"', 1, true) then switched_off[n] = true end
    end
  end
  local e = make_container(base.kind, {}, { loose = true, sprite = base.sprite, no_tag = base.no_tag, name = base.name })
  ents[e].x, ents[e].y = x, y
  local script = add_comp(e, "LuaComponent", { script_source_file = base.script, execute_on_added = true })
  if switched_off[base.fill_at] then comps[script].enabled = false else AddMaterialInventoryMaterial(e, base.fill, base.amount) end
  return e
end
-- (the file an entity was loaded from, as the game gives it: EntityGetFilename; "" for one
-- made otherwise, or make_item's opts.file)
local load_entity = EntityLoad
function EntityLoad(file, x, y)
  local e = load_entity(file, x, y)
  if e and ents[e] and not ents[e].file then ents[e].file = file end
  return e
end
function EntityGetFilename(e) return ents[e] and ents[e].file or "" end
function RemoveMaterialInventoryMaterial(e)
  local c = EntityGetFirstComponentIncludingDisabled(e, "MaterialInventoryComponent")
  for i in ipairs(comps[c].f.count_per_material_type) do comps[c].f.count_per_material_type[i] = 0 end
end
function CellFactory_GetAllLiquids(statics, fx) local o = {}; for i, id in ipairs(MATERIALS.liquids) do o[i] = id end; return o end
function CellFactory_GetAllSands(statics, fx) local o = {}; for i, id in ipairs(MATERIALS.sands) do o[i] = id end; return o end
function CellFactory_GetAllGases(statics, fx) local o = {}; for i, id in ipairs(MATERIALS.gases) do o[i] = id end; return o end
-- (types counted from 0, as the game counts them and CellFactory_GetName takes them)
function CellFactory_GetType(id) for n, other in ipairs(material_types) do if other == id then return n - 1 end end return -1 end
function CellFactory_GetUIName(t) return "$mat_" .. tostring(material_types[t + 1]) end
-- (the game's names for its flask and pouch, and the parts of the name it gives a held one, as
-- its common.csv has them in English)
local GAME_TEXT = {
  ["$item_potion"] = "Potion", ["$item_powder_stash_3"] = "Powder pouch",
  ["$item_potion_with_material"] = "$0 potion", ["$item_powder_stash_with_material_3"] = "$0 pouch",
  ["$item_jar_with_material"] = "$0 jar", ["$item_kaljapullo"] = "Kaljapullo", ["$item_cocktail"] = "Cocktail",
  ["$item_potion_empty"] = "Empty", ["$item_potion_fullness"] = " ($0% full)",
}
local translate = GameTextGetTranslatedOrNot
function GameTextGetTranslatedOrNot(s)
  local id = s:match("^%$mat_(.+)$")
  if id then return UI_NAMES[id] or "" end
  return GAME_TEXT[s] or translate(s)
end

-- The game's material files: MATERIAL_FILES = { [path] = the file's text }; the files are
-- listed in the order of their paths.
MATERIAL_FILES = {}
-- (the stand-in's own gas is one a flask's reactions make, as every gas the mod lists is: of
-- two of its liquids. A test that gives "data/materials.xml" itself has its own reactions.)
MATERIAL_FILES["data/materials.xml"] = [[
<Materials>
  <CellData name="magic_liquid_teleportation" density="1" />
  <CellData name="cursed_liquid" density="2" />
  <CellData name="magic_gas_hp_regeneration" cell_type="gas" density="3" />
  <Reaction probability="50" input_cell1="magic_liquid_teleportation" input_cell2="cursed_liquid"
    output_cell1="magic_gas_hp_regeneration" output_cell2="magic_gas_hp_regeneration" />
</Materials>
]]
function ModMaterialFilesGet()
  local paths = {}
  for path in pairs(MATERIAL_FILES) do paths[#paths + 1] = path end
  table.sort(paths)
  return paths
end
-- The game's other files a mod reads the text of: GAME_FILES = { [path] = the file's text }.
GAME_FILES = {}
function ModTextFileGetContent(path) return MATERIAL_FILES[path] or GAME_FILES[path] end

-- Loads the mod. The panel's box then has its size from the first frame it is drawn in (the
-- tests read where the panel is right after it opens); tests/open_key.lua puts the game's
-- pace back to check the panel's appearing.
-- The tests' panel: narrow, with two columns of the list, at 103,30, and every box of the
-- Browse Collection page ticked, so that the tests read every kind of line in a panel small enough
-- to count in. The panel is fixed, so its place and size are given in the mod's table for
-- them (the kit's usual: x, y, w, h); a test changes them there. The mod's own place, size
-- and boxes are other ones (over the screen, the liquids alone): load_mod(true) leaves them,
-- and tests/usual.lua checks them.
-- (page: the tests open the cellar on Browse Collection unless they say otherwise; the mod's
-- own first page, Mix Potions, is tests/usual.lua's)
TEST_PANEL = { show_gases = true, show_solids = true, show_misc = true, show_static = false, show_fire = false, screen_pad = 0, page = "view" }
TEST_PLACE = { x = 103, y = 30, w = 270, h = 267 }
-- The mod's own tooltip for the list's lines (files/ui/tooltip.lua), as drawn this frame:
-- { title, lines (the lines under it), texts (the text widgets, the title first), box (its
-- nine-piece: { "panel", x, y, w, h, ... }) }, or nil for none. Its text is at the layer
-- PC.tooltip.Z_TEXT.
function own_tip()
  local texts, box = {}, nil
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w.z == PC.tooltip.Z_TEXT then texts[#texts + 1] = w end
    if w[1] == "panel" and w.sprite == "data/ui_gfx/decorations/9piece0_gray.png" and w.z == PC.tooltip.Z_TEXT + 1 then box = w end
  end
  if #texts == 0 then return nil end
  local lines = {}
  for i = 2, #texts do lines[#lines + 1] = texts[i][2] end
  return { title = texts[1][2], lines = lines, texts = texts, box = box }
end
-- The Store buttons (files/ui/store.lua: on the pages that put items in the inventory, Mix
-- Materials, Manage Items): the one whose title is that text
-- ("Item Slot", "Empty Slot"; its lines read as one, a space between two;
-- n: the nth of that title), as drawn this frame: { x, y, w, h, title (its first line's text
-- widget), text (the whole title), lines (its lines' widgets), edge (the colour of its top
-- edge), picture (the first picture drawn in it, or nil), pictures (all of them), tip (the
-- tooltip given on its area, or nil) }, or nil.
-- The containers above them (files/ui/store.lua), as drawn this frame, in their order:
-- { kind (its picture's file name, "potion"), picture, outline, name (its text widget), count
-- (its number's text, the green or red part in <>: "x 2<+1>", "x 2<-1>"), count_widget (its
-- first part), tip },
-- and the same as one text: "potion 2x, pouch 1x#999999 faded, ..." (the number's colour
-- after # when it isn't white, "faded" when its picture is).
function store_containers()
  local found = {}
  for i, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] and w[6] >= 2400 and w[6] < 2460 and (w[6] - 2400) % 10 == 1 then
      local c = { kind = w[2]:match("([%w_]+)%.png$"), picture = w, outline = gui_log[i - 1], count = "" }
      local j = i + 1
      while gui_log[j] and not (gui_log[j][1] == "image" and gui_log[j][2] ~= "data/hit_area.png" and not gui_log[j][2]:find("hit_area", 1, true)) do
        local v = gui_log[j]
        if v[1] == "text" then
          c.count_widget = c.count_widget or v
          local green = v.color and v.color[1] < 0.5 and v.color[2] == 1
          local red = v.color and v.color[1] == 1 and v.color[2] < 0.5
          c.count = c.count .. ((green or red) and ("<" .. v[2] .. ">") or v[2])
        elseif v[1] == "tooltip" and not c.tip then c.tip = v[2] .. ((v[3] or "") ~= "" and (" / " .. v[3]) or "")
        elseif v[1] == "image" and not c.cell then c.cell = v
        end
        j = j + 1
      end
      -- (picture: the image as drawn, but at its cell's top left, from the cell's area: the
      -- bottle and the pouch are drawn larger and smaller than their cells, around their middle;
      -- drawn: the image itself)
      c.drawn = w
      if c.cell then c.picture = setmetatable({ [3] = c.cell[3], [4] = c.cell[4] }, { __index = w }) end
      found[#found + 1] = c
    end
  end
  local parts = {}
  for k, c in ipairs(found) do
    local col = c.count_widget and c.count_widget.color
    local hex = col and string.format("%02x%02x%02x", math.floor(col[1] * 255 + 0.5), math.floor(col[2] * 255 + 0.5), math.floor(col[3] * 255 + 0.5)) or "ffffff"
    parts[k] = c.kind .. " " .. c.count .. (hex ~= "ffffff" and ("#" .. hex) or "") .. (c.picture[5] < 1 and " faded" or "")
  end
  return found, table.concat(parts, ", ")
end
-- Every button there is, in the order drawn.
-- The number at the end of a list line whose name is name (drawn in the last frame), its parts
-- joined, a part in green or red in <>: "66<-50>%", "2<+1>x"; nil for no such line.
function line_number(name)
  local at
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] == name and w.z and w.z > -1100 then at = w end end
  if not at then return nil end
  local after = {}
  for _, w in ipairs(gui_log) do
    if w[1] == "text" and w[4] == at[4] and w[3] > at[3] and w.z == at.z then after[#after + 1] = w end
  end
  table.sort(after, function(a, b) return a[3] < b[3] end)
  local text, last = "", nil
  for _, w in ipairs(after) do
    if last and w[3] ~= last[3] + 5 * #last[2] then break end
    local c = w.color
    local marked = c and ((c[1] < 0.5 and c[2] == 1) or (c[1] == 1 and c[2] < 0.5))
    text, last = text .. (marked and ("<" .. w[2] .. ">") or w[2]), w
  end
  return text
end

-- The Store buttons drawn in the last frame, each { x, y, w, h (its box: the game's item slot
-- picture), lit (its outer edge marked: under the mouse, or the slot a new item goes in), ring
-- (that edge's colour, "ffffb3" or "ffd966"), box (that image), lines (its title's
-- texts, under the box, and "Selected" or "Select" inside it first), title (the first),
-- color (the title's), text (the title's lines joined), pictures (the images in the box: an
-- item's), picture (the first), tip (the tooltip of its area, if any) }.
local SLOT_PICTURES = { ["data/ui_gfx/inventory/full_inventory_box.png"] = "box" }
function store_buttons()
  local found = {}
  for i, w in ipairs(gui_log) do
    if w[1] == "image" and SLOT_PICTURES[w[2]] and w[6] >= 2300 and w[6] < 2400 and (w[6] - 2300) % 20 == 0 then
      local b = { x = w[3], y = w[4], w = 20 * (w.sx or 1), h = 20 * (w.sy or 1), lit = false, box = w, lines = {}, pictures = {} }
      local j = i + 1
      while gui_log[j] do
        local v = gui_log[j]
        if v[1] == "image" and v[6] == w[6] + 10 then
          if gui_log[j + 1] and gui_log[j + 1][1] == "tooltip" then b.tip = gui_log[j + 1][2] end
          break
        end
        if v[1] == "image" and v[6] and v[6] >= w[6] + 5 and v[6] < w[6] + 10 then b.pictures[#b.pictures + 1] = v end
        if v[1] == "image" and v[6] and v[6] >= w[6] + 200 and v[6] < w[6] + 220 then
          b.lit = true
          b.ring = b.ring or string.format("%02x%02x%02x", math.floor(v.color[1] * 255 + 0.5), math.floor(v.color[2] * 255 + 0.5), math.floor(v.color[3] * 255 + 0.5))
        end
        if v[1] == "text" then b.lines[#b.lines + 1] = v end
        j = j + 1
      end
      b.picture, b.title = b.pictures[1], b.lines[1]
      b.color = b.title and b.title.color
      local parts = {}
      for k, v in ipairs(b.lines) do parts[k] = v[2] end
      b.text = table.concat(parts, " ")
      -- (a slot's button with an item: also "Store" and the name the game gives the item while
      -- it is held, which the button's title had before it was "Item Slot": the tests name
      -- the buttons so)
      local slot = (w[6] - 2300) / 20 + 1
      local c = slot and slot <= 4 and PC.item_slots(PLAYER)[slot]
      b.named = c and c.held_name and ("Store " .. c.held_name) or nil
      found[#found + 1] = b
    end
  end
  return found
end
function store_button(title, n)
  local k = 0
  for _, b in ipairs(store_buttons()) do
    if b.text == title or b.named == title then
      k = k + 1
      if k == (n or 1) then return b end
    end
  end
  return nil
end
-- A press on that button (on the page shown if it has them, else on Manage Items, then
-- back to the one shown before unless stay, by the setting: no message of a page selected), the frames
-- run as the tests run them: the mouse put on
-- it, pressed, let go, and moved off.
local function hex_of(c) return c and string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) or "ffffff" end
local function run(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
local function mouse_to(x, y) mouse_at_ui(x, y * 360 / screen_ui[2]) end
local HAS_STORE = { mix = true, retrieve = true }   -- (the containers: the Mix page only)
function press_store(title, stay, n)
  local was = PC.page()
  if not HAS_STORE[was] then settings["potion_cellar.page"] = "retrieve"; run(2) end
  local b = store_button(title, n)
  if not b then error("no Store button " .. title, 2) end
  mouse_to(b.x + b.w / 2, b.y + b.h / 2); run()
  mouse_down = true; run(); mouse_down = false; run()
  mouse_to(1, screen_ui[2] - 1); run()
  if not HAS_STORE[was] and not stay then settings["potion_cellar.page"] = was; run(2) end
end
-- The mouse on that button, and left there (Manage Items shown, if the page shown
-- has no Store buttons).
-- The mod's own tooltip drawn this frame (files/ui/tooltip.lua: its lines at the game's
-- tooltips' layer), its lines joined with " / ", each without the spaces it begins with.
function mod_tip()
  local t = {}
  for _, w in ipairs(gui_log) do if w[1] == "text" and w.z == -10100 then t[#t + 1] = (w[2]:gsub("^%s+", "")) end end
  return table.concat(t, " / ")
end
-- The new flask's tooltip on a Mix page: the mouse put on its picture, then off again.
function new_flask_tip()
  local pic
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.MIX_OUTLINE then pic = w end end
  if not pic then return nil end
  mouse_to(pic[3] + 20, pic[4] + 20); run(2)
  local tip = mod_tip()
  mouse_to(1, screen_ui[2] - 1); run(2)
  return tip
end
-- Every item carried stored, as the Store buttons store them: a press on each slot's
-- "Item Slot" in turn (that can be used), as press_store (stay as there).
function store_all(stay)
  local was = PC.page()
  if not HAS_STORE[was] then settings["potion_cellar.page"] = "retrieve"; run(2) end
  for slot = 1, 4 do
    local b = store_buttons()[slot]
    if b and b.text == "Item Slot" and b.tip == nil and hex_of(b.color) ~= "999999" then
      mouse_to(b.x + b.w / 2, b.y + b.h / 2); run()
      mouse_down = true; run(); mouse_down = false; run()
      mouse_to(1, screen_ui[2] - 1); run()
    end
  end
  if not HAS_STORE[was] and not stay then settings["potion_cellar.page"] = was; run(2) end
end
-- The mouse on the Store button of the slot that holds the item e, and left there (as
-- hover_store).
function hover_item(e)
  if not HAS_STORE[PC.page()] then settings["potion_cellar.page"] = "retrieve"; run(2) end
  for slot, c in ipairs(PC.item_slots(PLAYER)) do
    if c and c.entity == e then
      local b = store_buttons()[slot]
      mouse_to(b.x + b.w / 2, b.y + b.h / 2); run(2)
      return
    end
  end
  error("no item slot holds " .. tostring(e), 2)
end
-- The mod's tooltip of that button: the mouse put on it, the tooltip read, the mouse moved off.
function store_tip(title, n)
  hover_store(title, n)
  local tip = mod_tip()
  mouse_to(1, screen_ui[2] - 1); run(2)
  return tip
end
function hover_store(title, n)
  if not HAS_STORE[PC.page()] then settings["potion_cellar.page"] = "retrieve"; run(2) end
  local b = store_button(title, n)
  if not b then error("no Store button " .. title, 2) end
  mouse_to(b.x + b.w / 2, b.y + b.h / 2); run(2)
end
function load_mod(usual)
  for id, value in pairs(usual and {} or TEST_PANEL) do
    if settings["potion_cellar." .. id] == nil then settings["potion_cellar." .. id] = value end
  end
  dofile(MOD_ROOT .. "init.lua")
  for key, value in pairs(usual and {} or TEST_PLACE) do PC.panel_parts.usual[key] = value end
  -- The tests' materials are their own, with names of their own, though many have ids the
  -- game has: none is told apart by the wiki's label for that id, all by their ids, as a
  -- material of another mod is. WIKI_LABELS = true before load_mod leaves the mod's table
  -- (tests/game_names.lua, on the game's own names).
  if not WIKI_LABELS then PC.wiki_labels = {} end
  APPEAR_STEP_GAME = PC.widgets.APPEAR_STEP
  PC.widgets.APPEAR_STEP = 1
end
-- The game started again on the run: the mod's files are run anew, so nothing a file keeps to
-- itself is left (the run's values, the settings and the entities stay).
function restart_mod(usual) loaded = {}; load_mod(usual) end
