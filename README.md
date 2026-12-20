# Potion Cellar Inventory

**Every Item in one place.**

![The Potion Cellar](workshop_preview_image.png)

Potion Cellar Inventory is a mod for Noita. It stores all your flasks and pouches, their contents, and multiple copies of other miscellaneous items. It lists every acquirable material and item in the game so you can check your collection at a glance. You can mix new potions and powders from what you have stored, and retrieve any stored item in a few clicks.

This is the sister mod of [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook). What Potion Cellar does for ITEMS, Spellbook does for SPELLS.

## How it works

<!-- shared: features -->

### Storing items

![Storing two potions](docs/media/storing.gif)

* Press the **Tilde key `~`** (left of 1) to open the POTION CELLAR panel.
* Your item slots are at the bottom.
* Click a filled item slot to store its item in the Cellar.
* The contents of stored Potions/Pouches are added to the table of available materials.
* The leftover flasks are stored in the bottom left.

### Mixing a new Potion

![Mixing a potion](docs/media/mixing.gif)

* Drag the sliders on the materials to adjust the mixture.
* Mouse over the large Potion icon to check the result.
* Click the "Mix New Potion" button.
* The result lands in the selected empty item slot.
* Mixing a new Potion consumes one of the stored flasks in the bottom left.

### Retrieving a leftover flask

![Taking out an empty flask](docs/media/empty_flask.gif)

* Click "Reset Mixture" to clear the current mixture, if there is one.
* Select which flask or pouch to retrieve in the bottom left.
* Click the "Retrieve Empty Potion" button.
* The selected flask or pouch lands in the selected empty item slot.

### Using different flasks

![Filling a Powder pouch](docs/media/containers.gif)

* Select which flask or pouch to use in the bottom left.
* Drag the sliders on the materials to adjust the mixture.
* Click the "Mix New Potion" button.
* The result uses the selected flask or pouch.

### Manage Items

![Taking an item back](docs/media/manage_items.gif)

* Click the "Manage Items" button to switch to the Manage Items page.
* Click a filled item slot to store its item in the Cellar.
* Mouse over an item in the table to see its current state.
* Click an item in the table to retrieve it.
* Retrieved items land in the selected empty item slot.

### Browse Collection

![Browsing the collection](docs/media/browse.gif)

* Click the "Browse Collection" button to switch to the Browse Collection page.
* Every acquirable material and item in the game is listed. Any materials or items you don't own are faded.
* Mouse over an item to view its in-game ID.
* Click the options at the top to change and filter the view.
* Use the text input to filter all items by name.

### Settings

* "Panel Padding", "Screen Edge Padding" and "Column Width" change the panel's layout.
* Under "Keyboard Shortcuts" you can change the Cellar's key and give a key to the pages, the filter box, "Mix New Potion", "Reset Mixture" and each of Browse Collection's options.

<!-- /shared -->

## Install

- **Steam Workshop:** [subscribe here](https://steamcommunity.com/sharedfiles/filedetails/?id=3859044233).
- **By hand:** download [potion_cellar.zip](https://github.com/nascentwisp/noita-potion-cellar/releases/latest/download/potion_cellar.zip) (the latest version) and unzip it. Put the folder named **`potion_cellar`** that it holds (the one with `init.lua` in it) in Noita's `mods` folder. To find that folder, click "Open mod folder" in the game's Mods menu; on Windows it is usually `C:\Program Files (x86)\Steam\steamapps\common\Noita\mods`. Then enable "Potion Cellar Inventory" in the Mods menu.

## Other mods

Substances added by other mods are listed, though this hasn't been tested much. Other inventory mods aren't guaranteed to work alongside this one, except of course Spellbook Inventory.

## Reporting a problem

Open an [issue on GitHub](https://github.com/nascentwisp/noita-potion-cellar/issues) or leave a comment on the [Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3859044233).

Say what you did, what happened, and which version of the mod you have (it's at the bottom of the mod settings).

## More

- [docs/DETAILS.md](docs/DETAILS.md): what the mod does in each situation, the settings, and
  troubleshooting.
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): how the code works, and how to test it.
- [docs/CHANGELOG.md](docs/CHANGELOG.md): what changed in each version.

## Credits

The variants' names are from the [Noita wiki](https://noita.wiki.gg) (CC BY-NC-SA 3.0).

## AI disclosure

All design and testing done by me. All code written by Claude Opus 5.5 and Claude Fable 5.2.

## License

[MIT](LICENSE), except `files/wiki_labels.lua`, which holds the wiki's names and is under the wiki's license, [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/): see [LICENSE](LICENSE).
