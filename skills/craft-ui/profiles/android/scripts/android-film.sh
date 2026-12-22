#!/usr/bin/env bash
# Record one interaction on a connected Android device or emulator, plain and with animations removed, and cut each
# recording into a strip of frames.
# Usage: ACT=<script> [SETUP=<script>] [SHOTS="film film-reduced"] [FILM_TAIL=1] [FRAMES=16 ROWS=2 WIDTH=240] \
#        android-film.sh <serial> <out-dir> <screen>
# Writes <out-dir>/<screen>-<shot>.mp4, <screen>-<shot>.txt and <screen>-<shot>-strip.png per shot
# (scripts/filmstrip.sh, needs ffmpeg).
#   film          the animation scales as found
#   film-reduced  Remove animations: animator, transition and window duration scale 0 (what F7 reads)
# ACT is a shell script run once per shot, with SERIAL in its environment: the interaction under study, through
# `adb shell input` and scripts/android-tap.sh, and nothing else. SETUP is the same kind of script, run before each
# recording starts and not filmed: the way back to the screen ACT starts from.
# FILM_TAIL (default 1 s) is the wait after ACT, so the end of an animation is in the film.
# Recording is `screenrecord`, which writes a frame only when the screen changes: a still screen at the end shortens
# the recording, and the window the text file gives for when ACT began widens with it. Nothing logs the animations
# that ran: durations and curves come from the strip and from the code. Restores the three scales it found, on
# failure too. Fails loud when the serial is not a connected device, ACT is missing, or out-dir is not a writable
# directory.
set -euo pipefail

usage="usage: ACT=<script> android-film.sh <serial> <out-dir> <screen>"
serial="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
shots="${SHOTS:-film film-reduced}"
tail_s="${FILM_TAIL:-1}"
act="${ACT:-}"
setup="${SETUP:-}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
filmstrip="$here/../../../scripts/filmstrip.sh"

die() {
    echo "android-film: $*" >&2
    exit 1
}
a() { adb -s "$serial" "$@"; }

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
command -v adb >/dev/null 2>&1 || die "needs adb"
command -v ffmpeg >/dev/null 2>&1 || die "needs ffmpeg"
grep -Fxq -- "$serial" < <(adb devices | awk 'NR > 1 && $2 == "device" { print $1 }') ||
    die "\"$serial\" is not a connected device; pass a serial from adb devices"

now() { python3 -c 'import time; print(f"{time.time():.3f}")'; }

scales="animator_duration_scale transition_animation_scale window_animation_scale"
for k in $scales; do
    v="$(a shell settings get global "$k" | tr -d '\r')"
    [[ "$v" =~ ^[0-9.]+$ ]] || v=1.0
    printf -v "orig_$k" '%s' "$v"
done
set_scales() { for k in $scales; do a shell settings put global "$k" "$1" || return 1; done; sleep 1; }
restore() {
    local rc=$? k ov failed=0
    a shell pkill -2 screenrecord >/dev/null 2>&1 || true
    for k in $scales; do ov="orig_$k"; a shell settings put global "$k" "${!ov}" || failed=1; done
    if [[ $failed -eq 1 ]]; then
        echo "android-film: could not restore the animation scales on $serial" >&2
        [[ $rc -ne 0 ]] || rc=1
    fi
    exit "$rc"
}
trap restore EXIT

for shot in $shots; do
    base="$out/$screen-$shot"
    if [[ "$shot" == film ]]; then
        set_scales 1.0
        label="animation scales 1.0"
    else
        set_scales 0
        label="animations removed (scales 0)"
    fi
    [[ -z "$setup" ]] || SERIAL="$serial" bash "$setup"
    sleep 1

    t0="$(now)"
    a shell screenrecord /sdcard/craft-film.mp4 >"$base.err" 2>&1 &
    rec_pid=$!
    sleep 1.5
    ta="$(now)"
    SERIAL="$serial" bash "$act" >"$base.act.log" 2>&1 || die "ACT failed on $shot; see $base.act.log"
    tb="$(now)"
    sleep "$tail_s"
    tk="$(now)"
    a shell pkill -2 screenrecord >/dev/null 2>&1 || true
    wait "$rec_pid" 2>/dev/null || true
    sleep 1
    a pull /sdcard/craft-film.mp4 "$base.mp4" >/dev/null || die "could not pull the recording for $shot"
    [[ -s "$base.mp4" ]] || die "no recording for $shot; see $base.err"

    vdur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$base.mp4")"
    read -r early late from len < <(awk -v t0="$t0" -v ta="$ta" -v tb="$tb" -v tk="$tk" -v vd="$vdur" -v tail="$tail_s" 'BEGIN {
        lag = tk - t0 - vd; if (lag < 0) lag = 0
        early = ta - t0 - lag - 0.3; if (early < 0) early = 0
        late = ta - t0 - lag + 0.3
        from = early; len = (tb - ta) + tail + 0.6
        if (from + len > vd) len = vd - from
        printf "%.2f %.2f %.2f %.2f\n", early, late, from, len }')
    frames="$(FRAMES="${FRAMES:-16}" ROWS="${ROWS:-2}" WIDTH="${WIDTH:-240}" "$filmstrip" "$base.mp4" "$base-strip.png" "$from" "$len")" ||
        die "filmstrip failed for $shot; the recording $base.mp4 is written"
    {
        echo "# $shot: ACT $(basename "$act"), $label; recording $vdur s"
        echo "# ACT ran $(awk -v a="$ta" -v b="$tb" 'BEGIN { printf "%.2f", b - a }') s and began between $early and $late s of the recording (screenrecord writes a frame only when the screen changes, so a still end shortens the recording and widens this window)"
        echo "# no animation log on this platform: read durations and curves from the strip and the code"
        sed -n '2,$p' <<<"$frames" | sed "s/^/# strip $(basename "$base")-strip.png, /"
    } >"$base.txt"
    echo "$base.txt"
done
