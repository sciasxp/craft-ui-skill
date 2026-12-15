#!/usr/bin/env bash
# Runs the film shots of the web profile (profiles/web/scripts/web-shots.mjs) on tests/web/film, a page whose one
# interaction fades a toast in over 200 ms, and checks what they write: the animation the interaction ran, none under
# reduced motion, the recording and its strip. Needs Playwright (run from a folder where it resolves, or pass
# PLAYWRIGHT_DIR=<dir>) and ffmpeg.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SHOTS_JS="$ROOT/skills/craft-ui/profiles/web/scripts/web-shots.mjs"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
fail=0
ok() { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fail=1; }

command -v ffmpeg >/dev/null 2>&1 || { echo "FAIL ffmpeg is not installed: the film tests cannot run"; exit 1; }

out=$(ACT="$ROOT/tests/web/film/act.mjs" SHOTS="film film-reduced" node "$SHOTS_JS" "$ROOT/tests/web/film/index.html" "$W" save 2>&1); code=$?
if [ "$code" = 0 ]; then ok "film: both shots exit 0"; else bad "film: exit $code"; printf '%s\n' "$out" | sed 's/^/     | /'; fi

grep -qE '^CSSTransition\|opacity\|div#toast[^|]*\|200 ms\|ease-out\|0 ms\|1\|[0-9]+$' "$W/save-film.txt" 2>/dev/null \
    && ok "film: the 200 ms opacity transition is logged with its easing" || { bad "film: save-film.txt lacks the opacity transition"; cat "$W/save-film.txt" 2>/dev/null | sed 's/^/     | /'; }
[ "$(grep -v '^#' "$W/save-film-reduced.txt" 2>/dev/null)" = "none" ] \
    && ok "film-reduced: no animation runs under reduced motion" || bad "film-reduced: an animation still runs, or the file is missing"
grep -q '^# strip save-film-strip.png.* 1 at ' "$W/save-film.txt" 2>/dev/null \
    && ok "film: the frame times are in the text file" || bad "film: the frame times are missing from save-film.txt"
[ -s "$W/save-film.webm" ] && ok "film: the recording is written" || bad "film: save-film.webm is missing or empty"
dim=$(file "$W/save-film-strip.png" 2>/dev/null | grep -oE '[0-9]+ x [0-9]+' | head -1)
[[ "$dim" == "1600 x "* ]] && ok "film: the strip is 8 frames of 200 px ($dim)" || bad "film: the strip is not 1600 px wide (${dim:-missing})"

out=$(SHOTS="film" node "$SHOTS_JS" "$ROOT/tests/web/film/index.html" "$W" none 2>&1); code=$?
[ "$code" = 1 ] && grep -q 'needs ACT' <<<"$out" && ok "film: without ACT it stops and says so" || { bad "film: no ACT gave exit $code"; printf '%s\n' "$out" | sed 's/^/     | /'; }

exit $fail
