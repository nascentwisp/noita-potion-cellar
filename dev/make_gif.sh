#!/bin/sh
# Makes one of the README's GIFs from a screen recording of the game at 3840x2160.
#
#   sh dev/make_gif.sh <recording> <name> [from] [to] [half_from] [half_to]
#   sh dev/make_gif.sh "C:/Users/me/Videos/take.mp4" mixing
#   sh dev/make_gif.sh take.mp4 mixing 1.5 29.8          # only from 1.5 to 29.8 seconds
#   sh dev/make_gif.sh take.mp4 mixing 1.5 29.8 7 9.5    # and half the frames from 7 to 9.5
#
# It writes docs/media/<name>.gif. Needs ffmpeg, and python with numpy (dev/gif_hold.py).
#
# The GIF is the whole screen (the Cellar's panel fills it) at a third of its size, 1280 x 720:
# each of the interface's pixels is 6 wide in the recording and 2 in the GIF, so they stay
# sharp. 15 frames a second, its 256 colours picked from the recording, and no dithering (the
# interface has few colours; dots in the dark background would only make the file larger).
#
# A frame costs what changed since the one before, so the file is small while only the
# interface changes and large while the whole picture moves. Between <half_from> and <half_to>
# (seconds of the recording) every second frame is left out and the others are shown twice as
# long: that part plays at the same speed, less smoothly, for half the size. dev/gif_hold.py
# does that, and keeps still the pixels of the background that only flicker.
#
# Record with the camera kept from moving with the mouse (the sister mod's
# dev/camera_still.lua): the panel is see-through, and a camera that drifts makes every frame
# a whole new picture.
set -e
if [ $# -lt 2 ]; then
	sed -n '2,7p' "$0"
	exit 1
fi
recording=$1
name=$2
from=${3:-}
to=${4:-}
half_from=${5:-}
half_to=${6:-}
size=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$recording")
if [ "$size" != "3840x2160" ]; then
	echo "the recording is $size, not 3840x2160"
	exit 1
fi
cd "$(dirname "$0")/.."
mkdir -p docs/media
out="docs/media/$name.gif"
cut=""
[ -n "$from" ] && cut="$cut -ss $from"
[ -n "$to" ] && cut="$cut -to $to"
width=1280
height=720
half=""
if [ -n "$half_to" ]; then
	# (gif_hold.py's times count from <from>)
	half="$(awk "BEGIN { print $half_from - ${from:-0} }") $(awk "BEGIN { print $half_to - ${from:-0} }")"
fi
# the recording at the GIF's size, as raw frames through gif_hold.py: once for the palette,
# once for the GIF
frames() {
	# shellcheck disable=SC2086
	ffmpeg -v error $cut -i "$recording" -vf "scale=$width:$height:flags=area,fps=15" \
		-f rawvideo -pix_fmt rgb24 - | python dev/gif_hold.py $width $height $half
}
raw="-f rawvideo -pix_fmt rgb24 -s ${width}x$height -r 15 -i -"
palette=$(mktemp --suffix=.png)
# shellcheck disable=SC2086
frames | ffmpeg -v error -y $raw -vf "palettegen=max_colors=256:stats_mode=diff" "$palette"
# shellcheck disable=SC2086
frames | ffmpeg -v error -y $raw -i "$palette" -lavfi "paletteuse=dither=none:diff_mode=rectangle" "$out"
rm -f "$palette"
echo "wrote $out: $(ffprobe -v error -show_entries stream=width,height,nb_frames -of csv=p=0:s=x "$out") (width x height x frames), $(($(wc -c < "$out") / 1024)) KB"
