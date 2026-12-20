# Potion Cellar Inventory

**Every item in one place.**

![The Potion Cellar](workshop_preview_image.png)

Potion Cellar Inventory is a mod for Noita. It stores all your flasks and pouches, their contents, and multiple copies of other miscellaneous items. It lists every liquid, powder, gas, fire, solid and other item in the game, so you can see at a glance what you have and what you haven't found yet. You can mix new potions and powders from what you have stored, and retrieve any stored item in a few clicks.

**Press the tilde key `~` (left of 1) to open the Cellar.**

This is the sister mod of [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook). What Potion Cellar does for ITEMS, Spellbook does for SPELLS.

## How it works

<!-- shared: features -->

### Storing items

![Storing two potions](docs/media/storing.gif)

Press the **tilde key `~`** (left of 1) to open or close the POTION CELLAR. Your four item slots are at the bottom: click one to store the item in it. A flask or pouch is poured into the Cellar, which keeps each substance by amount, and the empty container is kept for later. Any other item is stored whole. What you store belongs to the run.

### Mixing a potion

![Mixing a potion](docs/media/mixing.gif)

On "Mix Potions" every substance you have is a slider. Drag across it to choose how much goes into the new potion: the large flask fills up in layers as you go. Click "Mix New Potion" and the potion goes into the selected item slot and into your hand. The game runs its reactions in it as it does in any flask, and the mod gives no warning of a mixture that reacts badly.

### Empty flasks

![Taking out an empty flask](docs/media/empty_flask.gif)

"Reset Mixture" clears what you chose. With nothing chosen the button gives you an empty container back.

### Other containers

![Filling a Powder pouch](docs/media/containers.gif)

The Cellar keeps six kinds of empty container: the Potion, the Powder pouch, the Alchemist Potion, the Jar, the Kaljapullo and the Cocktail. Click one under FLASKS to choose which to fill. Any substance can go into any of them.

### Manage Items

![Taking an item back](docs/media/manage_items.gif)

"Manage Items" lists the stored items that aren't flasks or pouches. Click one to take it back. Mouse over it first to see its current state (e.g. how many times you've kicked a shiny orb).

### Browse Collection

![Browsing the collection](docs/media/browse.gif)

"Browse Collection" lists every substance and item in the game with how much of it you have. What you have none of is faded: untick "Show Unowned" to see only what you have. Filter the list by type or by name.

Names follow the Noita wiki's: "Name - Variant". Tick "Merge Visual Variants" to show things that differ only in appearance (or in their text) as one line. Rest the cursor on a line to see what the game's files call it, so you can look it up on the wiki.

### Settings

"Panel Padding", "Screen Edge Padding" and "Column Width" change the panel's layout. Under "Keyboard Shortcuts" you can change the Cellar's key (`~`) and give a key to the pages, the filter box, "Mix New Potion", "Reset Mixture" and each of Browse Collection's options.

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
