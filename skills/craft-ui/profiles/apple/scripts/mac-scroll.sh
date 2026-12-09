#!/usr/bin/env bash
# Scroll the content of a running macOS app's largest window with mouse-wheel events, then put the cursor back.
# Usage: mac-scroll.sh <app name as in the menu bar> <lines> [repeats]   (negative lines scroll down)
# Events land at 65% of the window width (past a sidebar) and mid-height. Keyboard (Page Down) and the
# accessibility scroll bar do not move SwiftUI scroll views unless the content already has focus.
# Needs Accessibility permission for the host terminal. Fails loud when the app has no on-screen window.
set -euo pipefail

app="${1:?usage: mac-scroll.sh <app name> <lines> [repeats]}"
lines="${2:?usage: mac-scroll.sh <app name> <lines> [repeats]}"
repeats="${3:-1}"

APP="$app" LINES_="$lines" REPEATS="$repeats" swift -e '
import CoreGraphics
import Foundation

let env = ProcessInfo.processInfo.environment
let app = env["APP"] ?? ""
guard let lines = Int32(env["LINES_"] ?? ""), let repeats = Int(env["REPEATS"] ?? "") else { exit(2) }
let info = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
var best: CGRect?
for w in info where (w[kCGWindowOwnerName as String] as? String) == app && (w[kCGWindowLayer as String] as? Int) == 0 {
    guard let b = w[kCGWindowBounds as String] as? [String: Double],
          let x = b["X"], let y = b["Y"], let width = b["Width"], let height = b["Height"],
          width > 100, height > 100 else { continue }
    let rect = CGRect(x: x, y: y, width: width, height: height)
    if best == nil || rect.width * rect.height > best!.width * best!.height { best = rect }
}
guard let rect = best else {
    FileHandle.standardError.write("mac-scroll: no on-screen window for \"\(app)\"\n".data(using: .utf8)!)
    exit(1)
}
let point = CGPoint(x: rect.minX + rect.width * 0.65, y: rect.midY)
let original = CGEvent(source: nil)?.location
for _ in 0..<repeats {
    guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1,
                          wheel1: lines, wheel2: 0, wheel3: 0) else { exit(1) }
    e.location = point
    e.post(tap: .cghidEventTap)
    usleep(60_000)
}
if let original { CGWarpMouseCursorPosition(original) }
'
