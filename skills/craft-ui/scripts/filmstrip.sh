#!/usr/bin/env bash
# Cut a screen recording into one strip of evenly spaced frames, so a reviewer reads a movement in one image:
# what moved, in which order, and whether it landed. Uses ffmpeg.
# Usage: filmstrip.sh <in.webm|mp4|mov> <out.png> [start-seconds] [duration-seconds]
#        FRAMES=<n>  frames in the strip (default 8)      WIDTH=<px>  width of each frame (default 200)
#        ROWS=<n>    rows the frames are laid out in, in reading order (default 1; FRAMES must divide by it)
# Prints the out path, then the time in seconds of each frame, so a verdict can cite "frame 3, 0.42 s".
# A recording is sampled, so a motion shorter than one frame interval (40 ms at 25 fps) can fall between frames.
set -euo pipefail

[[ $# -ge 2 && $# -le 4 ]] || { echo "usage: filmstrip.sh <in> <out.png> [start-seconds] [duration-seconds]" >&2; exit 2; }
in="$1" out="$2" start="${3:-0}" dur="${4:-}" frames="${FRAMES:-8}" width="${WIDTH:-200}" rows="${ROWS:-1}"
[[ -r "$in" ]] || { echo "filmstrip: cannot read $in" >&2; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "filmstrip: needs ffmpeg" >&2; exit 1; }
[[ "$frames" =~ ^[1-9][0-9]*$ ]] || { echo "filmstrip: FRAMES must be a positive integer, got $frames" >&2; exit 2; }
if ! [[ "$rows" =~ ^[1-9][0-9]*$ ]] || (( frames % rows != 0 )); then echo "filmstrip: ROWS must be a positive integer that divides FRAMES ($frames), got $rows" >&2; exit 2; fi
[[ "$width" =~ ^[1-9][0-9]*$ ]] || { echo "filmstrip: WIDTH must be a positive integer, got $width" >&2; exit 2; }

if [[ -z "$dur" ]]; then
    dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$in" 2>/dev/null || true)
    [[ -n "$dur" && "$dur" != "N/A" ]] || { echo "filmstrip: cannot read the duration of $in; pass it as the 4th argument" >&2; exit 1; }
    dur=$(awk -v d="$dur" -v s="$start" 'BEGIN { printf "%.3f", d - s }')
fi
awk -v d="$dur" 'BEGIN { exit !(d > 0.05) }' || { echo "filmstrip: the window is $dur s, too short to cut" >&2; exit 1; }

ffmpeg -v error -y -ss "$start" -t "$dur" -i "$in" \
    -vf "fps=${frames}/${dur},scale=${width}:-2,tile=$((frames / rows))x${rows}" -frames:v 1 "$out"
[[ -s "$out" ]] || { echo "filmstrip: no frame came out of $in between $start s and +$dur s" >&2; exit 1; }
printf '%s\n' "$out"
awk -v s="$start" -v d="$dur" -v n="$frames" 'BEGIN { for (i = 0; i < n; i++) printf "frame %d: %.2f s\n", i + 1, s + i * d / n }'
