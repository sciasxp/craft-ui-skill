#!/usr/bin/env bash
# Write the `glance` downscale of a capture: the longest side at SIZE px (default 160), where shapes and a large
# heading survive and body text does not. Uses sips (macOS) or ImageMagick (magick or convert).
# Usage: glance.sh <in.png> <out.png>
set -euo pipefail

[[ $# -eq 2 ]] || { echo "usage: glance.sh <in.png> <out.png>" >&2; exit 2; }
in="$1" out="$2" size="${SIZE:-160}"
[[ -r "$in" ]] || { echo "glance: cannot read $in" >&2; exit 1; }

if command -v sips >/dev/null 2>&1; then
    sips -Z "$size" "$in" --out "$out" >/dev/null
elif command -v magick >/dev/null 2>&1; then
    magick "$in" -resize "${size}x${size}>" "$out"
elif command -v convert >/dev/null 2>&1; then
    convert "$in" -resize "${size}x${size}>" "$out"
else
    echo "glance: needs sips (macOS) or ImageMagick (magick/convert)" >&2; exit 1
fi
printf '%s\n' "$out"
