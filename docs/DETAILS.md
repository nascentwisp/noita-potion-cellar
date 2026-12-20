# Potion Cellar: how it works

A reference for players: what the mod does in each situation, the settings, and what to do when
something goes wrong. The short version is the [README](../README.md); how the code works is in
[DEVELOPMENT.md](DEVELOPMENT.md); what changed in each version is in [CHANGELOG.md](CHANGELOG.md).

Contents: [The idea](#the-idea) · [Opening the cellar](#opening-the-cellar) ·
[Storing items](#storing-items) · [Browse Collection](#browse-collection) · [Names](#names) ·
[Containers](#containers) · [Mix Potions](#mix-potions) ·
[Manage Items](#manage-items) · [Keyboard shortcuts](#keyboard-shortcuts) ·
[Messages](#messages) · [Settings](#settings) · [Saving](#saving) · [Other mods](#other-mods) ·
[Troubleshooting](#troubleshooting) · [Reporting a problem](#reporting-a-problem)

## The idea

A flask or pouch you store is poured into the cellar: what it held is added to the cellar's
amount of each substance, and the container is kept as an empty one. The cellar lists every
substance in the game with how much of it you have, so one list shows what you have and what
you haven't found yet. From the amounts and an empty container you mix a new flask or pouch
of whatever you choose. Any other item you carry can be stored whole and taken back later.

## Opening the cellar

- The tilde key `~` (the key left of 1) opens and closes the POTION CELLAR. The key can be
  changed in the mod settings.
- The cellar fills the screen. While it is open the game goes on: the world is darkened as it
  is with the inventory open, you can still walk, fly and kick, and a click fires no wand.
  The camera doesn't move with the mouse meanwhile, as it doesn't with the inventory open:
  it settles on you, and goes back to following your aim when the cellar closes (when the
  inventory closes, if you opened that from the cellar).
- The cellar and the game's inventory are never open together. The cellar's key with the
  inventory open closes the inventory and opens the cellar; opening the inventory closes the
  cellar.
- The key also closes the cellar while the filter box has the keyboard, unless the key is one
  the box types (a letter you set as the key).
- The title bar holds the three pages, Mix Potions, Manage Items and Browse Collection,
  and how many items the list is showing. Click a page's name to go to it. The cellar opens
  on Mix Potions the first time, and after that on the page you last had.

## Storing items

Mix Potions and Manage Items show your four item slots under the list.

- A slot with an item reads "Item Slot". Rest the cursor on it to see what the item is and
  what it holds; click to store it.
- A flask or pouch is poured into the cellar and counted as one more empty container of its
  kind. While the cursor is on its slot, the list shows in green what storing it would add.
- Any other item is stored whole, as the thing it is, with whatever state it has (a
  runestone switched on, for instance).
- A flask of a kind the cellar doesn't know, or one holding a material the game no longer
  knows, is stored whole too, as an item.
- Never stored: wands (the flute and the kantele among them), the Sampo, a carried potion
  mimic, and an item another mod is still handling.
- An empty slot can be clicked to select it: the next item you mix or retrieve goes there.
  Until you choose one the first free slot is selected. While the selected slot holds an
  item, the first free one is selected instead. Storing an item never moves the selection
  to the slot it leaves.

## Browse Collection

The list has every liquid and powder in the game, the gases, solids and fires that reactions
inside a flask can make of them, the six kinds of empty container, and the game's items.

- A substance's number is how much the cellar has, as a percentage of a full Potion, a
  powder's too (a full pouch of sand is 150%). Its picture is as full as that container
  would be: a pouch looks full only at 150%. An item's or an empty container's is how
  many: "x 2". What you have none of is faded.
- "Show Unowned" unticked lists only what the cellar has.
- "Filter By Type" chooses which kinds are listed: Item, Solid, Powder, Liquid, Fire, Gas
  (the stored items, and the empty containers, the Powder pouch among them).
- The filter box lists only what has its text in its name.
- "Merge Visual Variants" lists the things that behave exactly alike, and only look or read
  different, as one line. The line's tooltip lists what it includes.
- Rest the cursor on a line for its whole name and, in brackets, what the game's files call
  it: a material's id, or an item's or a container's file.
- The list has as many columns as fit, and reads across, then down.
- With nothing to list it says why: "All Items Hidden" when the options or the filter box hide
  everything, "No items in the Cellar" when there is nothing to show.

A few gases are left out because nothing in a run can put them in a flask. The game takes
no gas up into one, so a gas is only ever in a flask by a reaction inside it, and no reaction
makes Unicorn Farts or two of the game's smokes (the ones explosions and magic give off). The
steam of the game's trailer is left out too: nothing in a run makes it. Each is listed if a
flask is ever found holding some.

## Names

A substance has the game's own name, with a capital on every word. Where several materials
share a name, each has the Noita wiki's word for it after a dash: "Gunpowder - Unstable",
"Water - Temp". Three solids read "- Solid" where the wiki has "Static".

Tablets and books are named the same way: "Emerald Tablet - Vol. II", "Book - The Key".

A material another mod adds has its name in the game, then after a dash the words of its id
that the name doesn't have.

## Containers

The cellar keeps count of six kinds of empty container, by the game's own names: the Potion,
the Powder pouch, and the game's rarer flasks, the Alchemist Potion, the Jar, the Kaljapullo
(the beer bottle) and the Cocktail. Storing a filled one of any kind adds an empty one.
Browse Collection lists them as "Empty Potion" and so on.

- The Alchemist Potion holds half of what a Potion does, the Cocktail 41% (it holds 401), and
  the Powder pouch half as much again, 150%.
  The game makes an Alchemist Potion holding twice what it shows as full; all of it is
  added to the cellar when it is stored, and a new one takes only what a full one holds.
- Nothing reacts inside a Cocktail, a Kaljapullo or a Powder pouch, and their tooltips say so. In the other flasks the game runs
  its reactions as it does in any flask.

## Mix Potions

Lists every material the cellar has: liquids, gases, powders, solids and fires. It has the
filter box, and a "Filter By State" line: Browse Collection's "Filter By Type" without Item. Each page
keeps its own boxes.

- Each line is a slider: click or drag across it to choose how much of the substance goes
  into the new container. The whole line stands for what the chosen container holds, and the
  sliders share its room.
- The large picture shows the mixture exactly, in layers in the order you added them. Its
  tooltip lists what it contains. "Reset Mixture" empties it.
- FLASKS shows the empty containers the cellar has, the Powder pouch among them; click one
  to choose which kind is filled. Any material can go into any of them: a powder into a flask, a liquid into a
  Powder pouch. Choosing a smaller one cuts the mixture to what it holds, the last added
  first.
- When the chosen kind runs out, the next kind there is one of is chosen, the Powder pouch
  only when there is no flask of any kind.
- The list's percentages are always of a Potion, whichever container is chosen; the
  button's percentage and the picture are of the chosen one. So half a flask of water fills
  an Alchemist Potion, and a Powder pouch takes 150%.
- The Mix button makes the new container and uses up one empty one and what you chose. It
  goes into the selected item slot, or the first free one, and into your hand.
- With nothing chosen the button gives you an empty container back.
- The button is grey when the cellar has no empty container of any kind, and reads "No Free
  Item Slots" when you carry four items.
- The mixture stays as it is after mixing, so the same again is one click.
- Numbers are rounded up as the game's are, so a mixture's percentages can add up to more
  than 100.

The mod gives no warning of a mixture that reacts badly. Some explode in the flask.

In the game a flask takes up only liquids and a pouch only powders, and neither a solid or a
fire, but a container mixed here can hold any of them. A pouch pours a gas or a solid as it
would a liquid, and nothing reacts inside one.

## Manage Items

Lists the stored items that aren't flasks or pouches. Click one to take it back: it goes into
the selected item slot, or the first free one, and into your hand. Items of one name and
picture are one line; a click gives the one stored last. Every line has a tooltip ending
"Click to retrieve", which also says the state of the one a click gives when it has a state
of its own. While your inventory has no empty item slot the lines are grey, and their
tooltips say so in place of "Click to retrieve".

## Keyboard shortcuts

Set under "Keyboard Shortcuts" in the mod settings: click a line, then press a key;
right-click to unbind. Only the cellar's own key is set to begin with (a right-click sets it
back to tilde).

- Open or close the Cellar
- Previous Page, Next Page
- Filter By Name: puts the cursor in the filter box
- Mix New Potion, Reset Mixture: on Mix Potions
- One for each of Browse Collection's options. A type box's shortcut acts on Mix Potions'
  box while that page is shown.

The shortcuts act only while the cellar is open, and not while the filter box has the
keyboard: a key is typed there. Previous Page and Next Page go round from the last page to
the first.

## Messages

A message at the bottom left of the screen says what was done: a page selected, an option
checked or unchecked, an item stored, a container made, an item retrieved.

## Settings

- **Panel Padding**: the space around and between the things in the panel.
- **Screen Edge Padding**: the space between the panel and the screen's edges. At 0 the panel
  fills the screen.
- **Column Width**: the least width of a column in the list.
- **Keyboard Shortcuts**: see above.
- **Keep A Log**: keeps a record of what the mod does, for finding the cause of a problem.
- The installed version is on the last line.

## Saving

What the cellar holds is saved with the run: the amounts, the empty containers, the stored
items and the mixture. It survives save and quit, and a new game starts
with an empty cellar. The options, the padding and the keys are mod settings, the same in
every run. Browse Collection's options are kept so too, though the settings menu doesn't
list them; all are ticked to begin with.

## Other mods

- Substances another mod adds are listed, and a flask holding one can be stored. This hasn't
  been tried much.
- Items another mod adds can be stored and retrieved; they aren't in the list until you
  store one.
- Other inventory mods aren't guaranteed to work alongside this one.
- Entangled Worlds (multiplayer): each player has a cellar of their own. The cellar can't be
  opened while you are dead. Not tried in play.
- [Spellbook Inventory](https://github.com/nascentwisp/noita-spellbook), the sister mod, works
  alongside: it has its own panel in the game's inventory.

## Troubleshooting

- **The key does nothing.** Check "Open or close the Cellar" under "Keyboard Shortcuts" in
  the mod settings. On some keyboards the key left of 1 is another character; set a key you
  like there.
- **A flask was stored as an item.** It is a kind of flask the cellar doesn't know, or it
  held a material the game no longer knows (one from a mod since turned off). Retrieve it to
  get it back as it was.
- **The Mix button is grey.** The cellar has no empty container: store a flask or pouch
  first.
- **A potion I mixed changed, or blew up.** The game runs its reactions inside a flask; the
  mod leaves them as they are.

## Reporting a problem

Leave a comment on the Workshop page or open an
[issue on GitHub](https://github.com/nascentwisp/noita-potion-cellar/issues). Say what you did,
what happened, and which version of the mod you have (it's at the bottom of the mod settings).
