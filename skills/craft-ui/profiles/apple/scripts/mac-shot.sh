#!/usr/bin/env bash
# Capture one on-screen window of a running macOS app to a PNG (no shadow, no cursor).
# Usage: mac-shot.sh <app name as in the menu bar | pid:<n>> <out.png>
# Picks the largest normal window of that app, or of that one process with pid:<n> (use it when two copies of the
# app may run, e.g. a Debug build beside the installed release). Needs Screen Recording permission for the host terminal.
# Fails loud when the app has no on-screen window (not running, minimized, or on another Space).
set -euo pipefail

usage="usage: mac-shot.sh <app name | pid:<n>> <out.png>"
app="${1:?$usage}"
out="${2:?$usage}"

err="$(mktemp)"
trap 'rm -f "$err"' EXIT
id="$(APP="$app" swift -e '
import CoreGraphics
import Foundation

let app = ProcessInfo.processInfo.environment["APP"] ?? ""
let pid = app.hasPrefix("pid:") ? Int(app.dropFirst(4)) : nil
func owns(_ w: [String: Any]) -> Bool {
    if let pid { return (w[kCGWindowOwnerPID as String] as? Int) == pid }
    return (w[kCGWindowOwnerName as String] as? String) == app
}
let info = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
var best: (id: Int, area: Double)?
for w in info where owns(w) && (w[kCGWindowLayer as String] as? Int) == 0 {
    guard let b = w[kCGWindowBounds as String] as? [String: Double],
          let width = b["Width"], let height = b["Height"], width > 100, height > 100,
          let num = w[kCGWindowNumber as String] as? Int else { continue }
    if best == nil || width * height > best!.area { best = (num, width * height) }
}
if let best { print(best.id) }
' 2>"$err")" || {
    echo "mac-shot: the window lookup failed to run:" >&2
    cat "$err" >&2
    exit 1
}

if [[ -z "$id" ]]; then
    echo "mac-shot: no on-screen window for \"$app\" (not running, minimized, or on another Space)" >&2
    exit 1
fi
screencapture -x -o -l "$id" "$out"
echo "$out"
