#!/usr/bin/env bash
# Record one interaction on a booted simulator, plain and under Reduce Motion, and cut each recording into a strip of frames.
# Usage: ACT=<script> [SETUP=<script>] [SHOTS="film film-reduced"] [FILM_TAIL=1] [FRAMES=16 ROWS=2 WIDTH=240] ios-film.sh <udid> <out-dir> <screen>
# Writes <out-dir>/<screen>-<shot>.mp4, <screen>-<shot>.txt and <screen>-<shot>-strip.png per shot (scripts/filmstrip.sh, needs ffmpeg).
#   film          Reduce Motion off
#   film-reduced  Reduce Motion on
# ACT is a shell script run once per shot, with UDID in its environment: the interaction under study, through
# `rocketsim interact`, and nothing else. SETUP is the same kind of script, run before each recording starts and not
# filmed: the way back to the screen ACT starts from (an interaction changes the app, so the second shot needs it).
# FILM_TAIL (default 1 s) is the wait after ACT, so the end of an animation is in the film.
# Recording is `rocketsim video record` (60 fps). The recording starts some time after the command does, so the
# text file gives the window in which ACT began, in seconds of the recording, and the strip starts at its early end.
# Nothing logs the animations that ran: the durations and curves come from the strip and from the code.
# Restores the Reduce Motion setting it found, on failure too. Fails loud when the UDID is not a booted device
# ("booted" is refused), ACT is missing, or out-dir is not a writable directory.
set -euo pipefail

usage="usage: ACT=<script> ios-film.sh <udid> <out-dir> <screen>"
udid="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
shots="${SHOTS:-film film-reduced}"
tail_s="${FILM_TAIL:-1}"
act="${ACT:-}"
setup="${SETUP:-}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
filmstrip="$here/../../../scripts/filmstrip.sh"

die() {
    echo "ios-film: $*" >&2
    exit 1
}

[[ -n "$act" ]] || die "ACT is not set: it is the script that performs the interaction to film"
[[ -r "$act" ]] || die "ACT \"$act\" is not a readable file"
[[ -z "$setup" || -r "$setup" ]] || die "SETUP \"$setup\" is not a readable file"
[[ "$tail_s" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "FILM_TAIL must be a number of seconds, got \"$tail_s\""
[[ -d "$out" && -w "$out" ]] || die "out-dir \"$out\" is not a writable directory"
for shot in $shots; do
    case "$shot" in
        film | film-reduced) ;;
        *) die "unknown shot \"$shot\" (use film or film-reduced)" ;;
    esac
done
command -v rocketsim >/dev/null 2>&1 || die "needs the rocketsim CLI"
command -v ffmpeg >/dev/null 2>&1 || die "needs ffmpeg"
booted="$(xcrun simctl list devices booted)" || die "xcrun simctl list devices booted failed"
grep -Fqi -- "($udid) (Booted)" <<<"$booted" ||
    die "\"$udid\" is not a booted simulator; pass a UDID from xcrun simctl list devices booted, not \"booted\""

now() { python3 -c 'import time; print(f"{time.time():.3f}")'; }

orig="$(xcrun simctl spawn "$udid" defaults read com.apple.Accessibility ReduceMotionEnabled 2>/dev/null || echo 0)"
[[ "$orig" == 0 || "$orig" == 1 ]] || orig=0
set_reduce() {
    xcrun simctl spawn "$udid" defaults write com.apple.Accessibility ReduceMotionEnabled -bool "$([[ $1 == 1 ]] && echo true || echo false)"
    sleep 1
}
rec_pid=""
restore() {
    local rc=$?
    [[ -z "$rec_pid" ]] || kill -TERM "$rec_pid" 2>/dev/null || true
    set_reduce "$orig" || {
        echo "ios-film: could not restore Reduce Motion ($orig) on $udid" >&2
        [[ $rc -ne 0 ]] || rc=1
    }
    exit "$rc"
}
trap restore EXIT

for shot in $shots; do
    base="$out/$screen-$shot"
    if [[ "$shot" == film ]]; then
        set_reduce 0
        label="Reduce Motion off"
    else
        set_reduce 1
        label="Reduce Motion on"
    fi
    [[ -z "$setup" ]] || UDID="$udid" bash "$setup"
    sleep 1

    t0="$(now)"
    rocketsim video record --udid "$udid" >"$base.mp4" 2>"$base.err" &
    rec_pid=$!
    sleep 1.5
    ta="$(now)"
    UDID="$udid" bash "$act" >"$base.act.log" 2>&1 || die "ACT failed on $shot; see $base.act.log"
    tb="$(now)"
    sleep "$tail_s"
    tk="$(now)"
    kill -TERM "$rec_pid"
    wait "$rec_pid" 2>/dev/null || true
    rec_pid=""
    [[ -s "$base.mp4" ]] || die "no recording for $shot; see $base.err"

    vdur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$base.mp4")"
    read -r early late from len < <(awk -v t0="$t0" -v ta="$ta" -v tb="$tb" -v tk="$tk" -v vd="$vdur" -v tail="$tail_s" 'BEGIN {
        lag = tk - t0 - vd; if (lag < 0) lag = 0          # how long after the command the recording started, at most
        late = ta - t0 - lag + 0.3; early = ta - t0 - lag - 0.3
        if (early < 0) early = 0
        from = early; len = (tb - ta) + tail + 0.6
        if (from + len > vd) len = vd - from
        printf "%.2f %.2f %.2f %.2f\n", early, late, from, len }')
    frames="$(FRAMES="${FRAMES:-16}" ROWS="${ROWS:-2}" WIDTH="${WIDTH:-240}" "$filmstrip" "$base.mp4" "$base-strip.png" "$from" "$len")" ||
        die "filmstrip failed for $shot; the recording $base.mp4 is written"
    {
        echo "# $shot: ACT $(basename "$act"), $label; recording $vdur s at 60 fps"
        echo "# ACT ran $(awk -v a="$ta" -v b="$tb" 'BEGIN { printf "%.2f", b - a }') s and began between $early and $late s of the recording (the recording starts a little after the command)"
        echo "# no animation log on this platform: read durations and curves from the strip and the code"
        sed -n '2,$p' <<<"$frames" | sed "s/^/# strip $(basename "$base")-strip.png, /"
    } >"$base.txt"
    echo "$base.txt"
done
