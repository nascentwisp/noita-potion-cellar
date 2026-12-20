# Potion Cellar: development

How the code works, what it relies on about the game, and how to test and release it. What the
mod does for a player is in [DETAILS.md](DETAILS.md).

Contents: [Files](#files) · [The panel kit](#the-panel-kit) · [Text](#text) ·
[What the cellar holds](#what-the-cellar-holds) · [A frame](#a-frame) · [The list](#the-list) ·
[What the code relies on](#what-the-code-relies-on) · [Made by scripts](#made-by-scripts) ·
[Tests](#tests) · [Dev tools](#dev-tools) · [Versions and releases](#versions-and-releases) ·
[Not yet tried in play](#not-yet-tried-in-play)

## Files

Every Lua file starts with a comment saying what it holds. They share one global table, `PC`.
`init.lua` loads them in the order written in it; while loading, a file only uses what the
files before it define.

| File | What it holds |
|---|---|
| `init.lua` | Entry point: makes `PC`, says which mod the panel kit is in (`PC.kit`), loads the files and hands the game's three callbacks to `files/game.lua`. |
| `settings.lua` | The mod settings and the menu's own drawing (the folding "Keyboard Shortcuts" heading, a shortcut's line taking a key). It runs in the menu's own Lua, can't see `PC`, and stands on its own: it loads none of the mod's files, so the menu's text and the version are written in it too. |
| `files/version.lua` | The version (`POTION_CELLAR_VERSION`). `settings.lua` has it too. |
| `files/text.lua` | Every piece of text a player reads in the game, with where each is shown. No code. See Text, below. |
| `files/core.lua` | What the mod's parts share: the pages (`PC.PAGES`), the boxes and what is ticked to begin with, what the page shown lists (`PC.view`), the sounds. |
| `files/cellar.lua` | What the cellar holds: amounts, empty containers, what is picked for a mix; the containers' kinds and what each takes; saving and loading. No entity code. |
| `files/items.lua` | All entity code: reading the carried items, storing, keeping, making, retrieving, the item slots, taking an item in hand. |
| `files/game.lua` | A frame from the game's callbacks; the cellar's key; the darkening; the cover that takes the clicks; the held fire button; the camera; closing the inventory. |
| `files/keys.lua` | Keyboard shortcuts. |
| `files/substances.lua` | The list's substances: the game's liquids, powders and gases and what a flask's reactions make of them, each one's name, picture and colour; merging. |
| `files/materials.lua` | The game's material files read in the game: which materials behave exactly alike, and what the reactions a flask can run make. |
| `files/material_defaults.lua` | The game's own value for each property a material file doesn't write. |
| `files/game_items.lua` | The game's items as the list shows them: name, picture, family, parts; an item's state for its tooltip. |
| `files/flask_fills.lua` | Which powders the game's scripts fill a flask with. Switched off (`PC.POTION_LINES = false`): a line of its own for such a powder was tried and taken out. |
| `files/ui/` | Drawing: `panel.lua` (what the panel holds, told to the kit), `pages.lua` (the title bar's pages and count), `list.lua` (the list), `store.lua` (the item slots and the containers), `mix.lua` (the Mix page's row), `tooltip.lua` (the mod's own tooltip). |
| `files/kit/` | The panel kit: a copy, never edited here. See below. |
| `files/entities/` | The four empty containers the game has no file for: the pouch, the jar, the beer bottle and the alchemist's flask, each the game's file with its filling script off. |
| `files/gfx/` | Pictures: the six the kit draws, and the list's (the grey pouch and bottle, the outlines, `fill/`, `rows/`). |
| `files/texture_colors.lua`, `files/item_files.lua`, `files/wiki_labels.lua` | Made by scripts: see "Made by scripts". |
| `workshop.xml`, `workshop_preview_image.png` | For the Workshop upload: name, tags, the folders left out (`tests`, `dev`, `docs`), the preview picture. Its description is empty in the repository: the release fills it in for the upload. |
| `workshop_id.txt` | The Workshop item's number, written once by the first upload and kept in git: without it an upload makes a new item. `mod_id.txt` and `compatibility.xml`, also written by an upload, are ignored. |
| `dev/` | Scripts: releasing, the zip, the Workshop description's text, switching to Steam's copy, bringing the kit over, and the two that make the generated files. |
| `tests/` | The tests, one to a file, and `run_tests.sh`. What they share is in `tests/support/`. |

## The panel kit

The panel (its place and size, title bar, background, the filter box, the boxes, the list's
view and scroll bar), the mod settings' getters, the run's values, the log, the messages and
the mouse are the panel kit's: `files/kit/` and six pictures in `files/gfx/`. The kit's home
is the sister mod, [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook), whose
DEVELOPMENT.md describes it. The files here are a copy:

```
sh dev/sync_kit.sh
```

copies them from `../spellbook`. Change the kit there, with that mod's tests, then run the
script and this mod's tests. `tests/kit_same.lua` fails when a copy differs from the sister's
(it passes with a note when the sister mod isn't beside this one).

The kit adds its functions to the table `init.lua` puts in `KIT_HOST`, so the code calls them
as `PC.setting`, `PC.set_run_value`, `PC.log`, `PC.widgets`, `PC.draw_panel`. What the cellar
uses of it that Spellbook doesn't: a fixed panel (`fixed`: not moved, resized or collapsed), a
part of the mod's own in the title bar (`bar`) and under the list (`bottom`), a usual place
given by the screen's edges (`usual`), boxes sharing a line with a label before them
(`group`, `label`), the filter box under the boxes (`filter.last`), and the interface sounds
(`PC.ui_sounds = true`).

## Text

Every piece of text a player reads in the game is in `files/text.lua`, each with a comment
saying where it is shown; the code asks for a piece by name (`PC.text.panel.title`) and
writes none itself. `{words}` in braces are filled in by the code. The settings menu's text
is in `settings.lua`, which can't load the mod's files.

The substances' names aren't there: a name is the game's own, with the Noita wiki's label for
a material that shares its name (`files/wiki_labels.lua`), by the forms in `T.substance`.

## What the cellar holds

- `PC.amounts`: how much of each material, by material id, in the game's own measure (a flask
  holds 1000, a pouch 1500). One value for a material, whatever lines stand for it.
- `PC.empties`: how many empty containers of each kind (`PC.CONTAINERS`: flask, pouch, jar,
  bottle, alchemist, cocktail). `PC.CAPACITY` is what a new one of each takes.
- `PC.picked` and `PC.pick_order`: what is chosen for the new mixture, by material id, in
  the order added. It is one mixture, of any materials, for whatever container is chosen on
  the Mix page (`PC.container()`; `PC.room()` is what that one holds); a pouch takes anything
  here, as a flask does. Up to 1.0.0 there were two, a flask's and a pouch's, each with a
  page: a run value saved then is read as one, and a page setting that names either page
  shows the one there is.
- Every number shown is of `PC.MEASURE`, a flask's 1000, a powder's too.
- These are saved as three of the run's values (`potion_cellar_amounts`, `_empties`,
  `_picked`), written only through `PC.set_run_value`.
- The stored items that aren't flasks or pouches are the entities themselves, kept as
  children of a child of the player named `potion_cellar_items`. Nothing of one is changed,
  so its components (and so its state) go with it, through a save and quit too.
- The options, the page shown, the padding and the keys are mod settings (the options and
  the page shown hidden from the menu).

## A frame

`OnWorldPostUpdate` runs `PC.run_frame` (files/game.lua): the mouse buttons, the player, the
cellar's key, and while the cellar is open the panel's drawing. While the game is paused
`OnPausePreUpdate` runs `PC.paused_frame`, which keeps the cover's GUI alive.

- **The key.** Read with `InputIsKeyDown` by scancode (53 unless set). With the inventory
  open the mod has the game close it first: it writes the next frame's number into
  `ControlsComponent.mButtonFrameInventory`, as the game does when its own key goes down,
  opens the cellar once `GameIsInventoryOpen()` is false, and puts the field back.
- **The darkening.** The game moves `InventoryGuiComponent.mBackgroundOverlayAlpha` towards
  0.5 with the inventory open and 0 otherwise, and darkens its world by it. While the cellar
  is open the mod writes the value each frame so that it rises at the game's pace; closed,
  it writes nothing and the game fades it out. No picture of the mod's is drawn over the
  screen.
- **The cover.** An unseen square as large as the screen is drawn under the mouse, in a GUI
  of its own, so a click fires no wand while the controls stay on. That GUI's frame is
  started every frame, the cellar closed and the game paused too: a square left without a
  frame stays under the mouse and blocks firing.
- **The held fire button.** A fire button already held as the cellar opens isn't stopped by
  the cover. While it stays held the mod writes `input_latency_frames` 1 and the two fire
  delay lines 0, so the game reads a bit that is never set. The run value
  `potion_cellar_fire_held` is "1" meanwhile, so a run loaded with it gets its 0 back.
- **The camera.** The player's camera is `PlatformShooterPlayerComponent`'s
  `mSmoothedCameraPosition`, which follows the player, plus, while `move_camera_with_aim` is
  set, what the aim adds: `mSmoothedAimingVector` times `mCameraDistanceLerped` with a mouse,
  the vector alone with a gamepad. With the inventory open the game stops the vector from
  following the mouse, by the inventory's own flag. While the cellar is open the mod has
  `move_camera_with_aim` off, so the camera is where the player is whatever the mouse does.
  What the aim added is added to the smoothed place as the switch goes off, and the vector
  is made nothing as it goes on again, so the camera glides and doesn't jump, and stays on
  the player when it is the inventory opening that closes the cellar. A switch already off
  is left alone. The run value `potion_cellar_camera_held` is "1" meanwhile, so a run
  loaded with it, or a player entity that comes back with the switch off, gets it on again.
  `GameSetCameraFree` isn't used: it is the game's debug camera, which keys move and which
  makes a light of its own. `tests/camera.lua`.

## The list

`files/substances.lua` makes the lines once a run: the game's liquids and powders
(`CellFactory_GetAllLiquids`, `GetAllSands`, each with `false, false`), then what the
material files' reactions make of them inside a flask (`PC.reaction_products`: solids such
as rock, the materials tagged `[fire]`, and gases), then any material a carried flask or the
saved amounts are found to hold (`PC.substance_know`). Of the game's gases
(`CellFactory_GetAllGases`) only the ones among those products are listed: no item of the
game's takes a gas up and no script of its fills a flask with one, so a reaction inside a
flask is the one way a gas comes to be in one. On the game's own files that leaves out
`rainbow_gas`, `smoke_explosion` and `smoke_magic`, which only effects give off
(tests/gases_made.lua). Every liquid and powder is listed: the chest's flask of a random
material (`potion_random_material.lua`) draws from the same two lists. `PC.NEVER_IN_RUN`
names what is left out besides because nothing in a run makes it.

`files/materials.lua` reads the material files (`ModMaterialFilesGet`,
`ModTextFileGetContent`) and holds two materials alike when every property is written the
same once a child has its parent's and an unwritten one has the game's default, and the same
reactions name them. It errs to "not alike". "Merge Visual Variants" lists a set of alike
materials as one line.

The game's items are `files/item_files.lua`'s entity files (a mod can't list a folder), each
read for its name and inventory picture; files of one name and picture are one line, and
those whose descriptions differ are numbered parts.

`files/ui/list.lua` draws one table on every page: as many columns as fit the panel, read
across and then down, in the kit's scrolling view. A cell of the Mix page is a slider, its track what the chosen container holds. A picture's
fill level is drawn from `files/gfx/fill/` (a picture cut in two at each level), the large
mixture from `files/gfx/rows/` (each row of a picture as a picture of its own), because a mod
can't draw part of a picture. On the Mix page the beer bottle and the pouch are drawn as tall
as the flask, around their square's middle (`List.matched`).

## What the code relies on

Rules:

- Entities are read and changed only in `files/items.lua` (and the player's components for
  the key, the cover and the darkening in `files/game.lua`).
- A flask or pouch is removed only by `take`, which empties it and takes off what would
  spill, throw shards or burst before killing it: nothing of a stored item may reach the
  world (tests/store.lua counts it). Any other item is moved only by `keep` and back only by
  `PC.retrieve`.
- Never stored: a wand (the flute and the kantele have the tag `wand`), an item another mod
  still manages (Entangled Worlds' tag `ew_des`), the Sampo (`this_is_sampo`), a carried
  potion mimic (`mimic_potion`).
- A flask or pouch is poured in only when it is one of the known containers (by its
  inventory picture; the cocktail also by its name) and holds only materials the game
  knows. Otherwise it is kept whole.
- A new flask or pouch is made only by `PC.make`, from the game's `potion_empty.xml`, the
  mod's four empty files, or the game's `cocktail.xml` (which comes holding 401 that
  `PC.make` takes out): never from `potion.xml` or `powder_stash.xml`, which fill
  themselves. `PC.make` writes the slot into the item's `inventory_slot` before
  `GamePickUpInventoryItem`.
- The held item is changed only by `take_in_hand` (files/items.lua), never by writing
  `Inventory2Component.mActiveItem` alone, and never `mActualActiveItem`. Read in the
  game's program: told an item's number in `mActiveItem`, the game looks the entity up in
  a table of its own that only its own taking in hand fills (empty as the game starts);
  an item not in it is named as held and its parts are switched neither on then nor off
  when another is held. Seen in play: an item kept since before the game was started,
  given back, was named as held with the hand empty. So `take_in_hand` writes the item's
  place among `inventory_quick`'s children to `mSavedActiveItemIndex` and sets
  `mInitialized` false: the game's next update then runs its start-up routine, which takes
  the item at that place in hand itself and gives every carried item its parts by where it
  is. `PC.equip_pending` tells it again, with the place read anew, until the game has run
  the routine and names the item. tests/hand_shown.lua.
- Each number shown is rounded up on its own, as the game's: the picked numbers aren't made
  to add up (tests/picked_numbers.lua).
- The list's numbers are of a flask whatever container is chosen; only the Mix button's
  percent, the picture's layers, the new container's tooltip and a slider's track are of
  the chosen one.
- A run's value is written only with `PC.set_run_value`, which keeps out the double quote,
  `<`, `>` and `&`: the game writes run values into the save as they are and reads the file
  back only up to a value with a double quote in it. No double quote in a log line.
- Lua table order (`pairs`) varies between runs: nothing that chooses may depend on it.

Read in the game's files or its program (the build of 2025-02-27):

- How full a flask reads: the ceiling of total / `barrel_size` x 100.
- A carried flask's picture (`data/shaders/imgui_potion_icon.frag`) has its substance's
  colour only from the fill level down. The list's pictures follow it at whole rows.
- A flask's colour is the material's Graphics colour, or its `wang_color` when that is 0.
- A flask's `MaterialSuckerComponent` takes up liquids only and a pouch's powders only, but a
  flask can hold a gas, a solid or a fire. Reactions run only where the
  `MaterialInventoryComponent` has `do_reactions`: `potion.xml` and the files based on it.
  The cocktail and the pouch have none.
- A reaction that gives a bare tag (`alcohol + [lava] -> [fire] + alcohol_gas`) is made by
  the game into one reaction for each material with the tag.
- The game has `potion_empty.xml` and no empty pouch; `powder_stash.xml`'s second
  LuaComponent is the script that fills it.
- `GamePickUpInventoryItem` chooses a free slot only for the full inventory; the game's own
  caller writes the item slot first. An item that came with a taken slot was seen put onto
  the item there.
- The inventory draws each carried item as a widget that keeps the position it first read
  and writes it back into `inventory_slot` every frame, so a slot written by a mod for a
  carried item is put back.
- With the inventory open the game takes both mouse buttons as let go; a mod can't have that
  without opening the inventory, hence the cover.
- The name the game gives a held item (`PC.game_item_name`): `item_name` when the
  ItemComponent has `always_use_item_name_in_ui`; else the AbilityComponent's `ui_name` with
  the names of what it holds (most first, up to three) and how full.
- `GuiTooltip` puts a tooltip left of a widget past the middle of the screen, every line
  aligned right. The mod's own tooltip (`files/ui/tooltip.lua`) has the same parts, aligned
  left.
- Each GUI takes the mouse from the platform itself, so a press on a mod's panel over the
  inventory is a press on the inventory too. That is why the cellar has a key of its own
  and is never drawn with the inventory.
- The other containers: the jar (`jar.xml`, 1000), the beer bottle
  (`items/easter/beer_bottle.xml`, 1000), the alchemist's flask (`potion_aggressive.xml`:
  barrel 500, filled with 1000 by its script), the cocktail (`projectiles/cocktail.xml`,
  barrel 401).
- Entangled Worlds gives a dead player an entity tagged `ew_notplayer` that also has
  `player_unit`: the cellar isn't opened in that body, since the kept items are children of
  the player's own entity.

## Made by scripts

Never edited by hand:

- `python dev/game_looks.py` reads the game's `data.wak` (it needs Pillow) and makes
  `files/texture_colors.lua` (the average colour of each picture a material is drawn with,
  for a powder's pouch), `files/item_files.lua`, and the pictures in `files/gfx/` that
  aren't the kit's.
- `python dev/wiki_labels.py` makes `files/wiki_labels.lua` from the Noita wiki's API: for
  each material that shares its name with another, the wiki's label among them. The few set
  by hand are in the script. The wiki's text is CC BY-NC-SA 3.0, so that file is under the
  wiki's license (see LICENSE).
- `files/material_defaults.lua` was read from the game's program once.

## Tests

The tests run the mod's own files against a stand-in for the Noita API
(`tests/support/stubs.lua`) with LuaJIT, the Lua that Noita uses:

```
sh tests/run_tests.sh
```

Every `.lua` file directly in `tests/` is a test, run on its own. Passing doesn't prove the
game does the same. Run the suite several times when a result could depend on table order.

- `load_mod()` loads the mod in a small panel of the tests' own with a few boxes ticked;
  `load_mod(true)` leaves the mod's defaults (tests/usual.lua).
- The stand-in fails any run value, or value written into an entity, that holds a double
  quote, `<`, `>` or `&`.
- `tests/support/game_materials.txt` is the game's own list of the materials with a shared
  name; tests/game_names.lua runs the mod's naming on it.
- `tests/version.lua`, `tests/install_zip.lua` and `tests/workshop_text.lua` check what a
  release depends on: the version written the same in three places, the README's download
  link and the zip the release makes, and the Workshop page's text.

## Dev tools

The game is restarted, and Lua run in it, with the sister mod's scripts
(`../spellbook/dev/restart_game.ps1`, `in_game.ps1` and its dev tools mod): this mod has none
of its own. Anything written under `mods/` while the game runs makes its next New Game
restart the game.

- `dev/use_copy.ps1` switches the game between this folder and the copy Steam delivers to a
  Workshop subscriber (`-Workshop`, `-Local`; `-Sync` puts this folder's files into Steam's
  copy first, `-Restore` puts Steam's back). With no switch it says which copy is enabled.
- `dev/sync_kit.sh` brings the panel kit over.
- `dev/make_zip.ps1` makes `dev/potion_cellar.zip`, the mod for installing by hand.
- `python dev/make_preview.py` remakes `workshop_preview_image.png`: the screenshot
  (`dev/preview/screenshot.png`, the whole game at 1920x1080) with the title in a strip under
  it, the panel leaving no room for one in the picture. The title is drawn by the sister
  mod's `dev/title/make_title.py`, so its folder has to be beside this one.
  `--new-screenshot` takes a 3840x2160 screenshot and keeps it at half size.
- `luajit dev/workshop_description.lua` makes the Workshop page's text from `WORKSHOP.md`
  and the part of `README.md` between `<!-- shared: features -->` and `<!-- /shared -->`.

## Versions and releases

The version is in `files/version.lua` and, the same, in `settings.lua`; raise both.
`docs/CHANGELOG.md` has a heading for each version; `tests/version.lua` fails if its newest
heading isn't the version, or if `settings.lua` has another.

To release: raise the version, add its heading to the changelog, commit, close the game, then

```
powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
```

It checks the changelog, that no tag exists for the version, that everything is committed on
`main` with nothing on GitHub's `main` that isn't here, that the tests pass, that the
repository is public and the zip can be made. Then it uploads to the Workshop with the page's
text, tags the commit, pushes `main` and the tag, and makes a release on GitHub with
`potion_cellar.zip` attached, which the README's Install link gives.

The first upload makes the Workshop item and writes `workshop_id.txt`; the script stops
there. Commit that file, put the Workshop link in the README, and run it again with
`-NoUpload` for the tag, the push and the GitHub release.

## Not yet tried in play

Behaviour stays on this list until it has been seen working in the game.

- [ ] Browse Collection without Unicorn Farts and the two smokes no reaction makes, and
  with them again in a run whose cellar holds some.
- [ ] A flask holding a solid or a fire: stored, mixed, and what the game does with a mixed
  one thrown, poured or drunk.
- [ ] A held item stored: the game told to hold another first.
- [ ] Kept items through a polymorph or a death.
- [ ] An item whose parts are switched on while carried, going on working after being kept.
- [ ] An alchemist's flask made.
- [ ] A retrieved item going to the chosen slot when the game knew it in another before.
- [ ] Another mod's materials and items.
- [ ] Entangled Worlds: the cellar not opening while dead, the kept items after a revive.
- [ ] Screen Edge Padding well above its usual value; a screen of another size than 640 by
  360 units.
- [ ] `dev/use_copy.ps1 -Sync` and `-Restore`.
- [ ] A run saved by 1.0.0 with a mixture on each of its two Mix pages: read as one.
- [ ] The camera staying on the player when the inventory is opened from the cellar; the
  camera with a gamepad.
