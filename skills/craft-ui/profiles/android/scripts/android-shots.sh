#!/usr/bin/env bash
# Capture the screen showing on an Android device or emulator as light, dark, largest-font, high-contrast-text and
# pseudo-localized PNGs, plus the accessibility tree.
# Usage: [SHOTS="light dark text a11y"] [SETTLE=2] [PACKAGE=<app id>] [FONT_SCALE=<n>] \
#        android-shots.sh <serial> <out-dir> <screen>
# Writes <out-dir>/<screen>-<shot>.png per shot, and <out-dir>/<screen>-glance.png (scripts/glance.sh) after light.
#   light     night mode off, font scale as found, high-contrast text off, app locales as found
#   dark      night mode on, the rest as light
#   text      font_scale at the largest the release offers (2.0 on API 34+, 1.3 before; FONT_SCALE overrides)
#   contrast  high_text_contrast_enabled on ("High contrast text", "Outline text" on Android 16)
#   long      the app's locales set to the en-XA pseudo-locale (needs PACKAGE, API 33+, and pseudoLocalesEnabled
#             in the build type, or the strings stay as they were); file <screen>-long.png
#   a11y      light, then `uiautomator dump`: <screen>-a11y.xml (raw) and <screen>-tree.txt (one row per node
#             with text, a description or a flag: class|text|description|flags (clickable, long-clickable,
#             scrollable, checked, selected, focused)|W×H dp, "<48dp" on a
#             clickable node below 48 dp on either side)
# SETTLE is the seconds to wait after a change (the activity is recreated on a configuration change).
# Never navigates: it captures what is on screen. Restores night mode, font scale, high-contrast text and the
# app's locales when it exits, on failure too.
# Fails loud when the serial is not a connected device, out-dir is not a writable directory, or SHOTS names an
# unknown shot.
set -euo pipefail

usage="usage: android-shots.sh <serial> <out-dir> <screen>"
serial="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
shots="${SHOTS:-light dark text a11y}"
settle="${SETTLE:-2}"
package="${PACKAGE:-}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
glance="$here/../../../scripts/glance.sh"

die() {
    echo "android-shots: $*" >&2
    exit 1
}
a() { adb -s "$serial" "$@"; }
sh_() { a shell "$@" | tr -d '\r'; }

count=0
for shot in $shots; do
    case "$shot" in
        light | dark | text | contrast | a11y) count=$((count + 1)) ;;
        long)
            count=$((count + 1))
            [[ -n "$package" ]] || die "the long shot needs PACKAGE=<application id>"
            ;;
        *) die "unknown shot \"$shot\" (use light, dark, text, contrast, long or a11y)" ;;
    esac
done
[[ $count -gt 0 ]] || die "SHOTS is empty"
[[ "$settle" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "SETTLE must be a number of seconds, got \"$settle\""
[[ -d "$out" && -w "$out" ]] || die "out-dir \"$out\" is not a writable directory"
command -v adb >/dev/null 2>&1 || die "adb not found on PATH (Android SDK platform-tools)"
[[ "$(a get-state 2>/dev/null)" == device ]] ||
    die "\"$serial\" is not a connected device; pass a serial from adb devices"

sdk="$(sh_ getprop ro.build.version.sdk)"
[[ "$sdk" =~ ^[0-9]+$ ]] || die "cannot read the API level of $serial (got \"$sdk\")"
max_scale="${FONT_SCALE:-$([[ $sdk -ge 34 ]] && echo 2.0 || echo 1.3)}"
[[ "$max_scale" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "FONT_SCALE must be a number, got \"$max_scale\""
[[ " $shots " != *" long "* || $sdk -ge 33 ]] || die "the long shot needs per-app locales (API 33+), $serial is API $sdk"

# "Night mode: no" -> no. `cmd uimode night` needs API 29+.
orig_night="$(sh_ cmd uimode night | sed -n 's/^Night mode: //p')"
[[ -n "$orig_night" ]] || die "cannot read night mode of $serial (cmd uimode night needs API 29+)"
orig_scale="$(sh_ settings get system font_scale)"
orig_contrast="$(sh_ settings get secure high_text_contrast_enabled)"
orig_locales=""
if [[ -n "$package" ]]; then
    # "Locales for <pkg> for user <n> are [en-US,hi]"
    orig_locales="$(sh_ cmd locale get-app-locales "$package" | sed -n 's/.* are \[\(.*\)\]$/\1/p')"
fi
locales_now="$orig_locales"

# Put a setting back as found: "null" means it was never set, so delete it instead of writing "null".
put() {
    local ns="$1" key="$2" value="$3"
    if [[ "$value" == null || -z "$value" ]]; then sh_ settings delete "$ns" "$key" >/dev/null
    else sh_ settings put "$ns" "$key" "$value"; fi
}
set_locales() {
    [[ "$1" == "$locales_now" ]] && return 0
    if [[ -n "$1" ]]; then sh_ cmd locale set-app-locales "$package" --locales "$1"
    else sh_ cmd locale set-app-locales "$package"; fi   # no --locales: the empty list, the app follows the system
    locales_now="$1"
}

restore() {
    local rc=$? failed=0
    sh_ cmd uimode night "$orig_night" >/dev/null || failed=1
    put system font_scale "$orig_scale" || failed=1
    put secure high_text_contrast_enabled "$orig_contrast" || failed=1
    [[ -z "$package" ]] || set_locales "$orig_locales" || failed=1
    if [[ $failed -eq 1 ]]; then
        echo "android-shots: could not restore night $orig_night, font_scale $orig_scale," \
            "high_text_contrast_enabled $orig_contrast, locales [$orig_locales] on $serial" >&2
        [[ $rc -ne 0 ]] || rc=1
    fi
    exit "$rc"
}
trap restore EXIT

capture() {
    local file="$1" err
    err="$(a exec-out screencap -p 2>&1 >"$file")" || die "screencap failed for $file: $err"
    [[ "$(head -c 4 "$file" | od -An -c | tr -d ' ')" == '211PNG' ]] || die "screencap wrote no PNG to $file"
    echo "$file"
}

dump_a11y() {
    local xml="$out/$screen-a11y.xml" tree="$out/$screen-tree.txt" remote=/sdcard/craft-ui-a11y.xml density err
    err="$(sh_ uiautomator dump "$remote" 2>&1)" || die "uiautomator dump failed: $err"
    [[ "$err" == *"dumped to"* ]] || die "uiautomator dump failed (an animation that never idles blocks it): $err"
    a exec-out cat "$remote" >"$xml"
    sh_ rm -f "$remote"
    # "Override density" wins over "Physical density" when both are printed.
    density="$(sh_ wm density | sed -n 's/.*density: \([0-9]*\).*/\1/p' | tail -1)"
    [[ "$density" =~ ^[0-9]+$ ]] || die "cannot read the density of $serial"
    DENSITY="$density" perl -CSD -ne '
        BEGIN { print "# class|text|description|flags|W x H dp (density $ENV{DENSITY} dpi)\n" }
        while (/<node ([^>]*?)\/?>/g) {
            my %h; my $attrs = $1;
            $h{$1} = $2 while $attrs =~ /([\w-]+)="([^"]*)"/g;
            my @act = grep { ($h{$_} // "") eq "true" } qw(clickable long-clickable scrollable checked selected focused);
            my ($text, $desc) = ($h{text} // "", $h{"content-desc"} // "");
            next unless length $text || length $desc || @act;
            my ($x1, $y1, $x2, $y2) = ($h{bounds} // "") =~ /\[(\d+),(\d+)\]\[(\d+),(\d+)\]/ or next;
            my ($w, $hh) = map { int($_ * 160 / $ENV{DENSITY} + 0.5) } ($x2 - $x1, $y2 - $y1);
            my $small = (grep { $_ eq "clickable" } @act) && ($w < 48 || $hh < 48) ? "  <48dp" : "";
            (my $class = $h{class} // "?") =~ s/^.*\.//;
            printf "%s|%s|%s|%s|%dx%d%s\n", $class, $text, $desc, join(",", @act) || "-", $w, $hh, $small;
        }' "$xml" >"$tree"
    echo "$xml"
    echo "$tree"
}

for shot in $shots; do
    night=no scale="$orig_scale" contrast=0 locales="$orig_locales"
    case "$shot" in
        dark) night=yes ;;
        text) scale="$max_scale" ;;
        contrast) contrast=1 ;;
        long) locales=en-XA ;;
    esac
    sh_ cmd uimode night "$night" >/dev/null
    put system font_scale "$scale"
    sh_ settings put secure high_text_contrast_enabled "$contrast"
    [[ -z "$package" ]] || set_locales "$locales"
    sleep "$settle"

    if [[ "$shot" == a11y ]]; then
        dump_a11y
        continue
    fi
    capture "$out/$screen-$shot.png"
    [[ "$shot" != light ]] || "$glance" "$out/$screen-$shot.png" "$out/$screen-glance.png"
done
