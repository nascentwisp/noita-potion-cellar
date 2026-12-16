# Makes, from the game's own files, the two things the list's pictures need that the mod
# can't read while the game runs:
#   files/texture_colors.lua   the average colour of each picture the game's materials are
#                              drawn with (the pictures named by texture_file in
#                              data/materials.xml), for a powder's pouch
#   files/gfx/pouch.png        the game's pouch (data/ui_gfx/items/material_pouch.png) in
#                              greys, so that it can be tinted as the game tints its flask
# Usage (from the mod's folder; it needs Pillow):  python dev/game_looks.py [the game's folder]
# The game's folder is two above this mod's unless given. Both files are kept in the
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
print('files/texture_colors.lua: %d pictures; files/gfx/pouch.png: %d x %d' % (len(lines), pouch.width, pouch.height))
