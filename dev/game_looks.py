# Makes, from the game's own files, what the list's pictures need that the mod can't read
# while the game runs:
#   files/texture_colors.lua   the average colour of each picture the game's materials are
#                              drawn with (the pictures named by texture_file in
#                              data/materials.xml), for a powder's pouch
#   files/gfx/pouch.png        the game's pouch (data/ui_gfx/items/material_pouch.png) in
#                              greys, so that it can be tinted as the game tints its flask
#   files/gfx/flask_outline.png, files/gfx/pouch_outline.png, files/gfx/jar_outline.png,
#   files/gfx/alchemist_outline.png, files/gfx/bottle_outline.png
#                              a line one pixel wide around the game's flask
#                              (data/ui_gfx/items/potion.png) and around the pouch, in white,
#                              for a dark picture to be seen by on the panel's black
#   files/gfx/fill/            the flask and the pouch cut in two at each height a fill level
#                              can have: flask_07_top.png has the rows above row 7 and
#                              flask_07_fill.png the rows from 7 down (the game draws a carried
#                              flask's picture in its substance's colour from the fill level
#                              down, and a mod can't draw part of a picture)
#   files/gfx/bottle.png       the game's beer bottle (data/items_gfx/beer_bottle.png, 12 x 12)
#                              in greys, in the middle of a 16 x 16
#   files/gfx/rows/           each row of the flask, of the pouch, of the game's jar
#                              (data/ui_gfx/items/jar.png), of its alchemist's flask
#                              (data/ui_gfx/items/potion_alchemist.png) and of the beer
#                              bottle as a picture of its own,
#                              16 wide and 1 tall (flask_07.png): a Mix page draws the new
#                              flask large, row by row, each in the colour of the layer it
#                              is in
#   files/item_files.lua      the game's entity files of the items a player carries that are
#                              neither flasks, pouches nor wands (a mod can read a file of
#                              the game's by its path, but can't list a folder): the list has
#                              a faded line for each one there is none of
# Usage (from the mod's folder; it needs Pillow):  python dev/game_looks.py [the game's folder]
# The game's folder is two above this mod's unless given. The files are kept in the
# repository: run this again only for a new version of the game.
import io, os, re, struct, sys
from PIL import Image

mod = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
game = sys.argv[1] if len(sys.argv) > 1 else os.path.join(mod, '..', '..')

# data.wak: a count, then each file's place, size and name, then the files.
wak = open(os.path.join(game, 'data', 'data.wak'), 'rb').read()
count = struct.unpack_from('<I', wak, 4)[0]
files, pos = {}, 16
for _ in range(count):
    place, size, name_length = struct.unpack_from('<III', wak, pos)
    pos += 12
    files[wak[pos:pos + name_length].decode('latin-1')] = wak[place:place + size]
    pos += name_length

def picture(path):
    return Image.open(io.BytesIO(files[path])).convert('RGBA')

# The textures' average colours: over the pixels that aren't see-through.
materials = re.sub(r'<!--.*?-->', '', files['data/materials.xml'].decode('latin-1'), flags=re.S)
lines = []
for path in sorted(set(re.findall(r'texture_file\s*=\s*"([^"]+)"', materials))):
    if path not in files:
        continue
    im = picture(path)
    seen = [p for p in (im.getpixel((x, y)) for y in range(im.height) for x in range(im.width)) if p[3] > 0]
    if seen:
        r, g, b = (int(round(sum(p[i] for p in seen) / len(seen))) for i in range(3))
        lines.append('\t["%s"] = "%02x%02x%02x",' % (path, r, g, b))
with open(os.path.join(mod, 'files', 'texture_colors.lua'), 'w', newline='\n') as f:
    f.write('''-- Potion Cellar: the average colour of each picture the game draws a material with (the
-- texture_file of its Graphics in the game's material files), as "rrggbb": what a powder
-- looks like in the world, for its pouch in the list (files/substances.lua). A mod can read a
-- picture's pixels only by making the picture one it may edit as the game starts
-- (ModImageMakeEditable), which this mod doesn't do to the game's pictures; so they were
-- worked out from the game's files (the build of 2025-02-27) by dev/game_looks.py, which
-- wrote this file: don't edit it by hand. A picture that isn't here (another mod's) has no
-- colour here.
PC.texture_colors = {
''' + '\n'.join(lines) + '\n}\n')

# The pouch in greys: each pixel's lightness, half as light again, which brings its cloth to
# about the lightness of the flask's glass (the game's flask picture is grey already).
pouch = picture('data/ui_gfx/items/material_pouch.png')
for y in range(pouch.height):
    for x in range(pouch.width):
        r, g, b, a = pouch.getpixel((x, y))
        light = min(255, int(round((0.299 * r + 0.587 * g + 0.114 * b) * 1.5)))
        pouch.putpixel((x, y), (light, light, light, a) if a else (0, 0, 0, 0))
pouch.save(os.path.join(mod, 'files', 'gfx', 'pouch.png'))

# The outlines: the clear pixels beside (not cornerwise to) a pixel of the picture.
def outline(im, name):
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    def solid(x, y):
        return 0 <= x < im.width and 0 <= y < im.height and im.getpixel((x, y))[3] > 0
    for y in range(im.height):
        for x in range(im.width):
            if not solid(x, y) and (solid(x - 1, y) or solid(x + 1, y) or solid(x, y - 1) or solid(x, y + 1)):
                out.putpixel((x, y), (255, 255, 255, 255))
    # (a picture that reached its own edge would have no room for the line there)
    box = im.getbbox()
    assert box[0] > 0 and box[1] > 0 and box[2] < im.width and box[3] < im.height, name
    out.save(os.path.join(mod, 'files', 'gfx', name))
outline(picture('data/ui_gfx/items/potion.png'), 'flask_outline.png')
outline(pouch, 'pouch_outline.png')
outline(picture('data/ui_gfx/items/jar.png'), 'jar_outline.png')
outline(picture('data/ui_gfx/items/potion_alchemist.png'), 'alchemist_outline.png')
# The beer bottle: the game's picture is 12 x 12 and in colours; here it is in the middle of a
# 16 x 16, as the other containers' pictures are, and in greys as the pouch is.
small = picture('data/items_gfx/beer_bottle.png')
bottle = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
for y in range(small.height):
    for x in range(small.width):
        r, g, b, a = small.getpixel((x, y))
        if a:
            light = min(255, int(round((0.299 * r + 0.587 * g + 0.114 * b) * 1.5)))
            bottle.putpixel((x + (16 - small.width) // 2, y + (16 - small.height) // 2), (light, light, light, a))
bottle.save(os.path.join(mod, 'files', 'gfx', 'bottle.png'))
outline(bottle, 'bottle_outline.png')
# The two cut in two at each row the fill level can start at (files/ui/list.lua has the game's
# rule: rows 3 to 13 of the 16).
os.makedirs(os.path.join(mod, 'files', 'gfx', 'fill'), exist_ok=True)
def cut(im, name):
    for row in range(3, 14):
        top, fill = im.copy(), im.copy()
        for y in range(im.height):
            for x in range(im.width):
                (fill if y < row else top).putpixel((x, y), (0, 0, 0, 0))
        top.save(os.path.join(mod, 'files', 'gfx', 'fill', '%s_%02d_top.png' % (name, row)))
        fill.save(os.path.join(mod, 'files', 'gfx', 'fill', '%s_%02d_fill.png' % (name, row)))
cut(picture('data/ui_gfx/items/potion.png'), 'flask')
cut(pouch, 'pouch')
# Each row by itself, for the large picture of a Mix page (files/ui/mix.lua): only the rows
# that have a pixel.
os.makedirs(os.path.join(mod, 'files', 'gfx', 'rows'), exist_ok=True)
def rows(im, name):
    made = []
    for y in range(im.height):
        row = im.crop((0, y, im.width, y + 1))
        if row.getbbox():
            row.save(os.path.join(mod, 'files', 'gfx', 'rows', '%s_%02d.png' % (name, y)))
            made.append(y)
    return made
flask_rows = rows(picture('data/ui_gfx/items/potion.png'), 'flask')
pouch_rows = rows(pouch, 'pouch')
jar_rows = rows(picture('data/ui_gfx/items/jar.png'), 'jar')
assert (jar_rows[0], jar_rows[-1]) == (2, 13), 'files/ui/mix.lua has the jar\'s rows as 2 to 13'
alchemist_rows = rows(picture('data/ui_gfx/items/potion_alchemist.png'), 'alchemist')
assert (alchemist_rows[0], alchemist_rows[-1]) == (2, 13), 'files/ui/mix.lua has the alchemist\'s flask\'s rows as 2 to 13'
bottle_rows = rows(bottle, 'bottle')
assert (bottle_rows[0], bottle_rows[-1]) == (4, 11), 'files/ui/mix.lua has the beer bottle\'s rows as 4 to 11'
print('files/gfx/rows: the flask\'s rows %d to %d, the pouch\'s %d to %d' % (flask_rows[0], flask_rows[-1], pouch_rows[0], pouch_rows[-1]))

# The items a player carries in the inventory's slots for items, other than flasks and
# pouches: every entity file under data/entities/items/ (not a base or a test file) that,
# with the files it is made from (<Base file=...>), has an ItemComponent with a picture for
# the inventory (ui_sprite), isn't picked up at a touch (auto_pickup), and has none of the
# tags of a wand, a spell card, a flask, a pouch, a chest or an essence. And one more: the
# crystal key, whose file is with the creature that drops it. (The jar is the flask's file
# with another picture and name, so the flask's tag leaves it out, as it does the other
# flasks of another look: they are containers, not items of this list.) Left out: the
# three such files that nothing else in the game's files names, by path or by file name, so
# that the game never makes one (a tablet, and two eggs that no other egg is made from
# either). The list was then checked against the wiki's (noita.wiki.gg/wiki/Items with its
# pages for the tablets and the books, 2026-12-17): it has every item named there that isn't
# a flask, a pouch, a wand or the Sampo, and nothing beside them.
def attributes(text, tag, into):
    for opened in re.findall(r'<' + tag + r'\b([^>]*)>', text):
        for key, value in re.findall(r'([\w.]+)\s*=\s*"([^"]*)"', opened):
            into[key] = value
def item_facts(path, depth=0):
    text = re.sub(r'<!--.*?-->', '', files[path].decode('latin-1'), flags=re.S)
    facts = {'item': {}, 'tags': set()}
    if depth < 4:
        for base in re.findall(r'<Base\s+file\s*=\s*"([^"]+)"', text):
            if base in files:
                made_from = item_facts(base, depth + 1)
                facts['item'].update(made_from['item'])
                facts['tags'] |= made_from['tags']
    root = re.search(r'<Entity\b([^>]*)>', text)
    own = {}
    if root:
        attributes('<Entity' + root.group(1) + '>', 'Entity', own)
    facts['tags'] |= set(t for t in own.get('tags', '').split(',') if t)
    attributes(text, 'ItemComponent', facts['item'])
    return facts
NOT_ITEMS = {'wand', 'card_action', 'potion', 'powder_stash', 'chest', 'essence', 'utility_box'}
ALSO = ['data/entities/animals/boss_alchemist/key.xml']
NEVER_MADE = {'data/entities/items/books/book_all_spells.xml', 'data/entities/items/pickup/egg_red.xml',
              'data/entities/items/pickup/egg_spiders.xml'}
item_files = []
for path in sorted(files):
    if not (path.startswith('data/entities/items/') and path.endswith('.xml')):
        continue
    name = os.path.basename(path)
    if 'base' in name or '/test/' in path or '/wands/' in path or '/easter/' in path:
        continue
    facts = item_facts(path)
    item = facts['item']
    if path in NEVER_MADE:
        continue
    if path in ALSO or (item.get('ui_sprite') and item.get('auto_pickup') != '1' and not (facts['tags'] & NOT_ITEMS)):
        item_files.append(path)
item_files = sorted(set(item_files) | set(path for path in ALSO if path in files))
with open(os.path.join(mod, 'files', 'item_files.lua'), 'w', newline='\n') as f:
    f.write('''-- Potion Cellar: the game's entity files of the items a player carries in the inventory's
-- slots for items, other than flasks and pouches (and not wands): the stones, the eggs, the
-- books and tablets, the runestones and the like. A mod can read a file of the game's by its
-- path but can't list a folder, so the paths were listed from the game's files (the build of
-- 2025-02-27) by dev/game_looks.py, which wrote this file and has the rule: don't edit it by
-- hand. What each is called and its picture are read from the file in the game
-- (files/game_items.lua). An item of another mod isn't here. The list was checked against the
-- wiki's (noita.wiki.gg/wiki/Items).
PC.item_files = {
''' + '\n'.join('\t"%s",' % path for path in item_files) + '\n}\n')
print('files/item_files.lua: %d files' % len(item_files))
print('files/texture_colors.lua: %d pictures; files/gfx/pouch.png: %d x %d, the two outlines, and files/gfx/fill: 44 pictures' % (len(lines), pouch.width, pouch.height))
