#!/usr/bin/env bash
# Capture the screen showing on a booted simulator as light, dark, largest-text and Increase Contrast PNGs.
# Usage: [SHOTS="light dark ax5"] [SETTLE=1] ios-shots.sh <udid> <out-dir> <screen>
# Writes <out-dir>/<screen>-<shot>.png per shot, and <out-dir>/<screen>-glance.png (sips -Z 160) after light.
#   light     appearance light, the text size the simulator had, Increase Contrast off
#   dark      appearance dark, the text size the simulator had, Increase Contrast off
#   ax5       appearance light, accessibility-extra-extra-extra-large, Increase Contrast off
#   contrast  appearance light, the text size the simulator had, Increase Contrast on
# SETTLE is the seconds to wait after the settings change. Never navigates: it captures what is on screen.
# Restores the appearance, text size and contrast it found when it exits, on failure too.
# Fails loud when the UDID is not a booted device ("booted" is refused), out-dir is not a writable directory,
# or SHOTS names an unknown shot.
set -euo pipefail

usage="usage: ios-shots.sh <udid> <out-dir> <screen>"
udid="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
shots="${SHOTS:-light dark ax5}"
settle="${SETTLE:-1}"

die() {
    echo "ios-shots: $*" >&2
    exit 1
}

count=0
for shot in $shots; do
    case "$shot" in
        light | dark | ax5 | contrast) count=$((count + 1)) ;;
        *) die "unknown shot \"$shot\" (use light, dark, ax5 or contrast)" ;;
    esac
done
[[ $count -gt 0 ]] || die "SHOTS is empty"
[[ "$settle" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "SETTLE must be a number of seconds, got \"$settle\""
[[ -d "$out" && -w "$out" ]] || die "out-dir \"$out\" is not a writable directory"

booted="$(xcrun simctl list devices booted)" || die "xcrun simctl list devices booted failed"
grep -Fqi -- "($udid) (Booted)" <<<"$booted" ||
    die "\"$udid\" is not a booted simulator; pass a UDID from xcrun simctl list devices booted, not \"booted\""

orig_appearance="$(xcrun simctl ui "$udid" appearance)"
orig_size="$(xcrun simctl ui "$udid" content_size)"
orig_contrast="$(xcrun simctl ui "$udid" increase_contrast)"
[[ "$orig_appearance" == light || "$orig_appearance" == dark ]] ||
    die "cannot read the appearance of $udid (got \"$orig_appearance\")"
[[ "$orig_contrast" == enabled || "$orig_contrast" == disabled ]] ||
    die "cannot read Increase Contrast of $udid (got \"$orig_contrast\")"
[[ "$orig_size" != unknown && "$orig_size" != unsupported ]] ||
    die "cannot read the text size of $udid (got \"$orig_size\")"

restore() {
    local rc=$? failed=0
    xcrun simctl ui "$udid" appearance "$orig_appearance" || failed=1
    xcrun simctl ui "$udid" content_size "$orig_size" || failed=1
    xcrun simctl ui "$udid" increase_contrast "$orig_contrast" || failed=1
    if [[ $failed -eq 1 ]]; then
        echo "ios-shots: could not restore $orig_appearance, $orig_size, contrast $orig_contrast on $udid" >&2
        [[ $rc -ne 0 ]] || rc=1
    fi
    exit "$rc"
}
trap restore EXIT

for shot in $shots; do
    appearance=light
    size="$orig_size"
    contrast=disabled
    case "$shot" in
        dark) appearance=dark ;;
        ax5) size=accessibility-extra-extra-extra-large ;;
        contrast) contrast=enabled ;;
    esac
    xcrun simctl ui "$udid" appearance "$appearance"
    xcrun simctl ui "$udid" content_size "$size"
    xcrun simctl ui "$udid" increase_contrast "$contrast"
    sleep "$settle"

    file="$out/$screen-$shot.png"
    err="$(xcrun simctl io "$udid" screenshot "$file" 2>&1)" || die "screenshot failed for $file: $err"
    echo "$file"
    if [[ "$shot" == light ]]; then
        glance="$out/$screen-glance.png"
        sips -Z 160 "$file" --out "$glance" >/dev/null
        echo "$glance"
    fi
done
