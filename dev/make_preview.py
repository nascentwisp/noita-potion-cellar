"""Makes workshop_preview_image.png: the screenshot of the cellar with the title "Potion Cellar
Inventory" in a strip under it. (The panel fills the screen, so no part of the screenshot is
free for a title, as the sister mod's has.)

    python dev/make_preview.py                              # remakes it from dev/preview/screenshot.png
    python dev/make_preview.py --new-screenshot shot.jpg    # a new picture over the title
    python dev/make_preview.py --above                      # the strip over the picture instead

Needs Python 3 with Pillow and numpy, and the sister mod's folder beside this one: the title
is drawn by ..\\spellbook\\dev\\title\\make_title.py, in the style of the Noita logo (that
script says where the letters come from), at 3 screen pixels a pixel, as the interface's are
in the picture.

The picture, dev/preview/screenshot.png, is a screenshot of the whole game at 1920x1080.
--new-screenshot takes one made at 3840x2160 (a Steam screenshot) and keeps it at half size.
The strip has the colour most of the picture's bottom row has (its top row's with --above), so
it goes on from the picture's edge.
"""
import argparse
import os
import subprocess
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
TITLE_SCRIPT = os.path.join(os.path.dirname(REPO), "spellbook", "dev", "title", "make_title.py")
SCREENSHOT = os.path.join(HERE, "preview", "screenshot.png")
STEAM_MOST = 1024 * 1024   # Steam takes a preview picture of less than 1 MB


def title_picture(text, scale):
    """The title alone, drawn by the sister mod's script, scaled up with sharp pixels."""
    if not os.path.exists(TITLE_SCRIPT):
        sys.exit("the sister mod's title script isn't there: " + TITLE_SCRIPT)
    with tempfile.TemporaryDirectory() as tmp:
        alone = os.path.join(tmp, "title.png")
        subprocess.run([sys.executable, TITLE_SCRIPT, "--text", text, "--title-out", alone,
                        "--out", os.path.join(tmp, "unused.png")], check=True, stdout=subprocess.DEVNULL)
        title = Image.open(alone).convert("RGBA")
    return title.resize((title.width * scale, title.height * scale), Image.NEAREST)


def edge_colour(picture, row):
    """The colour most of a row of the picture has."""
    colours = picture.crop((0, row, picture.width, row + 1)).getcolors(picture.width)
    return max(colours)[1]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--text", default="Potion Cellar Inventory", help="the title")
    ap.add_argument("--scale", type=int, default=3, help="screen pixels per title pixel")
    ap.add_argument("--pad", type=int, default=42, help="clear rows over and under the title")
    ap.add_argument("--above", action="store_true", help="the strip over the picture, not under it")
    ap.add_argument("--new-screenshot", help="a 3840x2160 screenshot to keep, at half size, as the picture")
    ap.add_argument("--out", default=os.path.join(REPO, "workshop_preview_image.png"))
    args = ap.parse_args()

    if args.new_screenshot:
        shot = Image.open(args.new_screenshot).convert("RGB")
        if shot.size != (3840, 2160):
            sys.exit("the new screenshot should be 3840x2160, this one is %dx%d" % shot.size)
        shot.resize((1920, 1080), Image.BOX).save(SCREENSHOT)
        print("kept " + SCREENSHOT)
    picture = Image.open(SCREENSHOT).convert("RGB")
    title = title_picture(args.text, args.scale)
    if title.width > picture.width:
        sys.exit("the title is wider than the picture: %d against %d" % (title.width, picture.width))
    strip = title.height + 2 * args.pad
    out = Image.new("RGB", (picture.width, picture.height + strip),
                    edge_colour(picture, 0 if args.above else picture.height - 1))
    out.paste(picture, (0, strip if args.above else 0))
    out.paste(title, ((picture.width - title.width) // 2, args.pad if args.above else picture.height + args.pad), title)
    out.save(args.out, optimize=True)
    size = os.path.getsize(args.out)
    print("wrote %s (%dx%d, %d KB)" % (args.out, out.width, out.height, size // 1024))
    if size >= STEAM_MOST:
        print("warning: Steam takes a preview picture of less than 1 MB")


if __name__ == "__main__":
    main()
