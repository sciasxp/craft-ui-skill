#!/usr/bin/env bash
# Capture the screen showing in a running macOS app as light, dark, minimum-window and wide-window PNGs, plus a
# 160 px glance after light: the Mac counterpart of ios-shots.sh.
# Usage: [SHOTS="light dark min wide"] [LIGHT_ARGS="..." DARK_ARGS="..."] [MIN_SIZE="400 300"]
#        [WIDE_SIZE="1600 1000"] [SETTLE=2] mac-shots.sh <app path> <out-dir> <screen>
# Appearance, one of two ways:
#   LIGHT_ARGS and DARK_ARGS set: the app's own appearance switch as launch arguments (e.g. "--theme-id paper").
#     The app is quit cleanly and relaunched for each appearance (dark first, light last), so the screen must come
#     up from those arguments alone (a file path, a sample-content flag). The desktop appearance is left alone.
#     Only the ones SHOTS needs: SHOTS=light (or min, wide) needs LIGHT_ARGS alone, SHOTS=dark DARK_ARGS alone.
#   Neither set: the system appearance through System Events, restored on exit. The app is not relaunched, so the
#     screen you navigated to stays; it must be running.
# light and dark are taken at the window's original size; min asks for MIN_SIZE (the window clamps to its
# minimum) and wide for WIDE_SIZE, both in light. Each shot prints "<file>  <w>x<h>" with the size read back.
# The window's size and position (and the system appearance, when changed) are restored on exit, failure too.
# Needs Screen Recording and Accessibility permission for the host terminal, and Automation of System Events.
# Targets the one process running from <app path>: fails loud when none or several run, or no window shows.
set -euo pipefail

usage="usage: mac-shots.sh <app path> <out-dir> <screen>"
app="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
app="${app%/}"
shots="${SHOTS:-light dark min wide}"
settle="${SETTLE:-2}"
min_size="${MIN_SIZE:-400 300}"
wide_size="${WIDE_SIZE:-1600 1000}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() {
    echo "mac-shots: $*" >&2
    exit 1
}

for shot in $shots; do
    case "$shot" in
        light | dark | min | wide) ;;
        *) die "unknown shot \"$shot\" (use light, dark, min or wide)" ;;
    esac
done
[[ -n "${shots// /}" ]] || die "SHOTS is empty"
[[ "$settle" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "SETTLE must be a number of seconds, got \"$settle\""
for s in "$min_size" "$wide_size"; do
    [[ "$s" =~ ^[0-9]+\ [0-9]+$ ]] || die "a size is \"<width> <height>\" in points, got \"$s\""
done
[[ -d "$app/Contents/MacOS" ]] || die "\"$app\" is not an app bundle"
[[ -d "$out" && -w "$out" ]] || die "out-dir \"$out\" is not a writable directory"

relaunch=0
if [[ -n "${LIGHT_ARGS:-}" || -n "${DARK_ARGS:-}" ]]; then
    for shot in $shots; do
        if [[ "$shot" == dark ]]; then
            [[ -n "${DARK_ARGS:-}" ]] || die "SHOTS has dark: set DARK_ARGS too, or neither"
        else
            [[ -n "${LIGHT_ARGS:-}" ]] || die "SHOTS has $shot, taken in light: set LIGHT_ARGS too, or neither"
        fi
    done
    relaunch=1
fi

# Pids of the processes whose executable lives in this bundle (a fixed-string prefix match, not a regex).
pids_of_app() {
    ps -axo pid=,command= | awk -v p="$app/Contents/MacOS/" '{ pid = $1; cmd = $0; sub(/^ *[0-9]+ /, "", cmd); if (index(cmd, p) == 1) print pid }'
}

one_pid() {
    local pids n
    pids="$(pids_of_app)"
    n="$(grep -c . <<<"$pids" || true)"
    [[ "$n" -eq 1 ]] || die "expected one process running from $app, found $n"
    echo "$pids"
}

# System Events, failing loud with its own message (a missing permission shows up here).
se() {
    local r
    r="$(osascript -e "tell application \"System Events\" to $1" 2>&1)" || die "System Events: $r"
    echo "$r"
}

win() { se "tell (first process whose unix id is $pid) to $1"; }

size_now() { win "get size of window 1" | tr -d ' ' | tr ',' 'x'; }

wait_for() {  # wait_for <description> <command ...>: poll up to 20 s
    local what="$1"
    shift
    for _ in $(seq 1 40); do
        "$@" && return 0
        sleep 0.5
    done
    die "timed out waiting for $what"
}

has_window() { [[ "$(osascript -e "tell application \"System Events\" to count windows of (first process whose unix id is $pid)" 2>/dev/null || echo 0)" -gt 0 ]]; }
gone() { [[ -z "$(pids_of_app)" ]]; }
one_running() { [[ "$(pids_of_app | grep -c . || true)" -eq 1 ]]; }

launch() {  # launch <args string>: quit this build cleanly, then open it with those arguments
    local args
    read -ra args <<<"$1"
    osascript -e "if application \"$app\" is running then tell application \"$app\" to quit" >/dev/null
    wait_for "$app to quit" gone
    open -n "$app" --args "${args[@]}"
    wait_for "$app to launch" one_running
    pid="$(one_pid)"
    wait_for "a window of $app" has_window
    sleep "$settle"
}

orig_dark=""
orig_size=""
orig_pos=""
pid=""
restore() {
    local rc=$? failed=0
    if [[ -n "$pid" && -n "$orig_size" ]] && kill -0 "$pid" 2>/dev/null; then
        osascript -e "tell application \"System Events\" to tell (first process whose unix id is $pid) to set size of window 1 to {${orig_size/x/, }}" >/dev/null 2>&1 || failed=1
        osascript -e "tell application \"System Events\" to tell (first process whose unix id is $pid) to set position of window 1 to {$orig_pos}" >/dev/null 2>&1 || failed=1
    fi
    if [[ -n "$orig_dark" ]]; then
        osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $orig_dark" >/dev/null 2>&1 || failed=1
    fi
    if [[ $failed -eq 1 ]]; then
        echo "mac-shots: could not restore the window size $orig_size, position {$orig_pos} or dark mode \"$orig_dark\"" >&2
        [[ $rc -ne 0 ]] || rc=1
    fi
    exit "$rc"
}
trap restore EXIT

appearance=""   # what the app shows now: light, dark, or empty when unknown
set_appearance() {
    [[ "$appearance" == "$1" ]] && return 0
    if [[ $relaunch -eq 1 ]]; then
        if [[ "$1" == dark ]]; then launch "$DARK_ARGS"; else launch "$LIGHT_ARGS"; fi
        [[ -n "$orig_size" ]] || { orig_size="$(size_now)"; orig_pos="$(win "get position of window 1" | tr -d ' ')"; }
    else
        se "tell appearance preferences to set dark mode to $([[ "$1" == dark ]] && echo true || echo false)" >/dev/null
        sleep "$settle"
    fi
    appearance="$1"
}

set_size() {  # set_size "<w> <h>"
    local w="${1% *}" h="${1#* }"
    [[ "$(size_now)" == "${w}x${h}" ]] && return 0
    win "set size of window 1 to {$w, $h}" >/dev/null
    sleep "$settle"
}

if [[ $relaunch -eq 1 ]]; then
    # A quit reaches one instance only: with several running, the relaunch would wait for the others in vain.
    n="$(pids_of_app | grep -c . || true)"
    [[ "$n" -le 1 ]] || die "expected at most one process running from $app, found $n"
else
    pid="$(one_pid)"
    has_window || die "$app shows no window"
    orig_dark="$(se "tell appearance preferences to get dark mode")"
    orig_size="$(size_now)"
    orig_pos="$(win "get position of window 1" | tr -d ' ')"
fi

# Dark first: with launch arguments that saves a relaunch, since every other shot is light.
ordered="$(for s in $shots; do [[ "$s" == dark ]] && echo dark; done; for s in $shots; do [[ "$s" == dark ]] || echo "$s"; done)"
for shot in $ordered; do
    case "$shot" in
        light | dark) set_appearance "$shot"; set_size "${orig_size/x/ }" ;;
        min) set_appearance light; set_size "$min_size" ;;
        wide) set_appearance light; win "set position of window 1 to {20, 60}" >/dev/null; set_size "$wide_size" ;;
    esac
    file="$out/$screen-$shot.png"
    "$here/mac-shot.sh" "pid:$pid" "$file" >/dev/null
    echo "$file  $(size_now)"
    if [[ "$shot" == light ]]; then
        sips -Z 160 "$file" --out "$out/$screen-glance.png" >/dev/null
        echo "$out/$screen-glance.png"
    fi
done
