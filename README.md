# Potion Cellar Inventory

**Every potion and powder in one place.**

![The Potion Cellar](workshop_preview_image.png)

Potion Cellar Inventory is a mod for Noita. It stores what your flasks and pouches hold, by amount, and lists every liquid, powder and gas in the game, so you can see at a glance what you have and what you haven't found yet. You can mix new potions and powders from what you have stored, and store any other item you don't want to carry.

**Press the tilde key `~` (left of 1) to open the cellar.**

It is the sister mod of [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook), which does the same for spells.

## How it works

<!-- shared: features -->

### Opening the cellar

Press the **tilde key `~`**, left of 1, to open or close the POTION CELLAR. That is the default key: you can change it under "Keyboard Shortcuts" in the mod settings. The cellar's title bar holds its four pages. You can still walk while it is open, but clicking doesn't fire your wand.

### Storing items

The cellar's pages for mixing and retrieving show your four item slots. Click a slot to store what is in it. A flask or pouch is poured into the cellar, and the empty container is kept for later. Any other item is stored whole.

### Browse Cellar

Every substance in the game is listed with how much of it you have, as a percentage of a full flask. Substances you have none of are faded. Untick "Show Unowned" to see only the ones you have. Filter the list by type (Gas, Fire, Liquid, Powder, Solid, Misc) or by name. Rest the cursor on a substance to see its name in the game's files.

Names follow the Noita wiki's: "Name - Variant". Tick "Merge Visual Variants" to show substances that only look different as a single line.

### Mix Potions and Mix Powders

Each substance you have is a slider: drag across it to choose how much goes into the new flask or pouch. The large picture fills up in layers as you go. Choose which of your empty containers to fill, then click "Mix New Potion" or "Mix New Powder". It goes into the item slot you selected and into your hand.

A potion can hold any liquid or gas, and solids and fire too. The new flask behaves as any flask does in the game: what you put in it reacts as it would there, apart from the cocktail flask, where nothing reacts.

### Retrieve Misc Items

Lists the items you've stored. Click one to take it back.

### Settings

"Panel Padding", "Screen Edge Padding" and "Column Width" change the panel's layout. The mod settings also let you choose which types Browse Cellar lists to begin with.

What you store belongs to the run: a new game starts with an empty cellar.

### Keyboard shortcuts

Under "Keyboard Shortcuts" in the mod settings you can give a key to:

* Open or close the cellar (`~` unless you change it).
* Go to the previous or next page.
* Put the cursor in the filter box.
* Mix a new potion or powder, or reset the mixture, on the Mix page shown.
* Tick or untick any of Browse Cellar's options.

<!-- /shared -->

## Install

- **By hand:** download [potion_cellar.zip](https://github.com/nascentwisp/noita-potion-cellar/releases/latest/download/potion_cellar.zip) (the latest version) and unzip it. Put the folder named **`potion_cellar`** that it holds (the one with `init.lua` in it) in Noita's `mods` folder. To find that folder, click "Open mod folder" in the game's Mods menu; on Windows it is usually `C:\Program Files (x86)\Steam\steamapps\common\Noita\mods`. Then enable "Potion Cellar Inventory" in the Mods menu.

## Other mods

Substances added by other mods are listed, though this hasn't been tested much. Other inventory mods aren't guaranteed to work alongside this one.

## Reporting a problem

Open an [issue on GitHub](https://github.com/nascentwisp/noita-potion-cellar/issues).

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
