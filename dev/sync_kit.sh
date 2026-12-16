#!/bin/sh
# Brings the panel kit over from the sister mod, Spellbook Inventory (../spellbook), which is
# where the kit is kept and changed: its Lua files (files/kit/) and the six pictures it draws.
# The copies here are never edited: tests/kit_same.lua fails when one differs from the sister's.
# Usage (from the mod folder): sh dev/sync_kit.sh
cd "$(dirname "$0")/.." || exit 1
src=../spellbook
if [ ! -d "$src/files/kit" ]; then echo "no $src/files/kit: the sister mod isn't beside this one"; exit 1; fi
mkdir -p files/kit files/gfx
rm -f files/kit/*.lua
cp "$src"/files/kit/*.lua files/kit/ || exit 1
for picture in hit_area panel resize_across resize_down resize_both move; do
	cp "$src/files/gfx/$picture.png" files/gfx/ || exit 1
done
echo "the panel kit copied from $src: $(ls files/kit/*.lua | wc -l) files, 6 pictures"
