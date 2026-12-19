# Potion Cellar Inventory

**Every item in one place.**

![The Potion Cellar](workshop_preview_image.png)

Potion Cellar Inventory is a mod for Noita. It stores all your flasks and pouches, their contents, and multiple copies of other miscellaneous items. It lists every liquid, powder, gas, fire, solid and other item in the game, so you can see at a glance what you have and what you haven't found yet. You can mix new potions and powders from what you have stored, and retrieve any stored item in a few clicks.

**Press the tilde key `~` (left of 1) to open the Cellar.**

This is the sister mod of [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook). What Potion Cellar does for ITEMS, Spellbook does for SPELLS.

## How it works

<!-- shared: features -->

### Opening the Cellar

Press the **tilde key `~`**, left of 1, to open or close the POTION CELLAR. That is the default key: you can change it under "Keyboard Shortcuts" in the mod settings. The Cellar's title bar displays its four pages.

### Storing items

Every page except "Browse Cellar" shows your four item slots at the bottom. Click a slot to store the item in it. A flask or pouch is emptied into the Cellar, which keeps each substance by amount, and the empty container is kept for later. Any other item is stored whole. What you store belongs to the run: a new game starts with an empty Cellar.

### The "Browse Cellar" page

Every substance in the game is listed with how much of it you have, as a percentage of a full potion flask or powder pouch. Substances you have none of are faded. Untick "Show Unowned" to see only the ones you have. Filter the list by type (Gas, Fire, Liquid, Powder, Solid, Misc) or by name. Rest the cursor on a substance to see its ID in the game's files so you can look it up on the wiki.

Names follow the Noita wiki's: "Name - Variant". Tick "Merge Visual Variants" to show substances that differ only in appearance (or in their text) as a single item.

### The "Mix Potions" and "Mix Powders" pages

Each substance you have has a slider: drag across it to choose how much goes into the mixture for the new flask or pouch. The large flask/pouch image fills up in layers as you go. Choose which of your empty containers to fill, then click "Mix New Potion" or "Mix New Powder". The new potion or powder goes into the item slot you selected and is automatically equipped.

### The "Retrieve Misc Items" page

This page lists the miscellaneous items you've stored. Click one to take it back. Mouse over the item to view information about its current state (e.g. how many times you've kicked a shiny orb) before you retrieve it.

### Settings

"Panel Padding", "Screen Edge Padding" and "Column Width" change the panel's layout.

Under "Keyboard Shortcuts" in the mod settings you can give a key to:

* Open or close the Cellar (`~` unless you change it).
* Go to the previous or next page.
* Put the cursor in the filter box.
* Mix a new potion or powder, or reset the mixture, on the Mix page shown.
* Tick or untick any of Browse Cellar's options.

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
