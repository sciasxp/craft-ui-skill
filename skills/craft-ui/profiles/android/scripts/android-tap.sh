#!/usr/bin/env bash
# Tap the first node whose text or content description contains a label, found with uiautomator.
# Usage: android-tap.sh <serial> <label>
# For an ACT or SETUP script of android-film.sh: the interaction is `adb shell input`, so a screen position is
# looked up by label, not guessed. Fails loud (exit 1) when no node has the label or has no bounds.
set -euo pipefail

usage="usage: android-tap.sh <serial> <label>"
serial="${1:?$usage}"
label="${2:?$usage}"
xml="$(adb -s "$serial" exec-out sh -c 'uiautomator dump /sdcard/craft-ui-tap.xml >/dev/null 2>&1; cat /sdcard/craft-ui-tap.xml' | tr -d '\r')"
[[ -n "$xml" ]] || { echo "android-tap: uiautomator dump came back empty" >&2; exit 1; }
point="$(XML="$xml" LABEL="$label" python3 -I - <<'PY'
import os, re
import xml.etree.ElementTree as ET
label = os.environ["LABEL"]
x = os.environ["XML"]
root = ET.fromstring(x[x.index("<"):x.rindex("</hierarchy>") + len("</hierarchy>")])
for n in root.iter("node"):
    if label in (n.get("text") or "") or label in (n.get("content-desc") or ""):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
        if m:
            x0, y0, x1, y1 = map(int, m.groups())
            print((x0 + x1) // 2, (y0 + y1) // 2)
            break
PY
)"
[[ -n "$point" ]] || { echo "android-tap: no node with \"$label\" on screen" >&2; exit 1; }
# shellcheck disable=SC2086
adb -s "$serial" shell input tap $point
echo "tapped \"$label\" at $point"
