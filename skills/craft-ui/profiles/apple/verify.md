# Verify, Apple platforms

The capture matrix of [../../references/verify.md](../../references/verify.md), on Apple platforms. Evidence comes from the Simulator (iOS, iPadOS) or the running Mac app (macOS), never from a browser or a SwiftUI preview alone. Simulators give breadth; haptics, gesture feel, performance and glass on real displays need hardware: say which one produced each claim. A project that ships on both runs the matrix once per platform: the iOS sections below, then § macOS.

## Target the right simulator

With more than one simulator booted, `booted` hits an arbitrary one. Take the UDID once and use it everywhere:

```bash
xcrun simctl list devices booted
UDID=<udid>
```

A simulator another session is driving is not yours to capture on: it shuts down or brings another app to the front mid-run, and `ios-shots.sh` fails with "not a booted simulator" or a setting it could not restore. Clone it while it is shut down (`xcrun simctl clone <udid> "<device> craft-ui"` needs that; the clone keeps the installed app and its data, which may be older than the source: install a fresh build when the run reads the code, as `identity` does), or, when it never is, create a device of the same model and install the build; capture on that one, and delete it at the end; a run that stops for the user (`identity new`) keeps it, with its UDID in `state.md`, until it ends (`xcrun simctl delete <clone udid>`). Never change the appearance or settings of the shared one.

When the project's run target fails after the build (a common case: `open -a Simulator` cannot find the app on some Xcode installs), install and launch directly instead of retrying it, and never let a run script erase the simulator:

```bash
S="$(xcodebuild -project <proj> -scheme <scheme> -destination 'generic/platform=iOS Simulator' -showBuildSettings)"
APP="$(grep -m1 ' BUILT_PRODUCTS_DIR =' <<<"$S" | cut -d= -f2 | xargs)/$(grep -m1 ' WRAPPER_NAME =' <<<"$S" | cut -d= -f2 | xargs)"
xcrun simctl install $UDID "$APP" && xcrun simctl launch $UDID <bundle-id>
```

The product name is often not the scheme name (a scheme `My App` can build `myapp.app`): always read `WRAPPER_NAME`.

Drive navigation with the `rocketsim` CLI (its skill covers `elements`, `interact` and `wait`) and find what to tap from the accessibility snapshot, not from a screenshot.

## How much to capture

The verb sets the matrix; the reviewer runs for every verb, since the V verdicts come only from it. A V gate whose capture the verb skips is reported in the hand-off as not checked in this run, never as a pass.

| Verb | iOS / iPadOS | macOS | Review rounds |
|---|---|---|---|
| `build`, `audit` | the whole matrix below | the whole § macOS matrix | up to two (`audit`: one, no fixes) |
| `refine bolder`, `distill`, `quieter` | `light`, `dark`, `ax5`, `glance`, `ipad` when it ships, success | `light`, `dark`, `min`, `wide`, `glance`, keyboard success path | up to two |
| `refine polish` | `light`, `dark`, `ax5`, `glance`, the states it touched | `light`, `dark`, `min`, `glance`, the states it touched | one, unless a Floor gate failed |
| `refine clarify` | `light`, `long`, the states whose copy changed | `light`, the states whose copy changed | one, unless a Floor gate failed |

Every `refine` row also takes `before`, in step 1.

## The capture matrix

One batched round, all of the verb's shots, before judging any of it. On the Simulator, launch the app without any argument that forces a theme or color scheme (a project theme override that sets `preferredColorScheme`): `ios-shots.sh` switches the simulator's appearance, and with one the `dark` shot comes out light. A Mac app takes its own theme switch on purpose (§ macOS).

| Shot | Setup |
|---|---|
| `light` | `xcrun simctl ui $UDID appearance light` |
| `dark` | `xcrun simctl ui $UDID appearance dark` |
| `ax5` | `xcrun simctl ui $UDID content_size accessibility-extra-extra-extra-large` |
| `contrast` (Persuade, or text over imagery) | `xcrun simctl ui $UDID increase_contrast enabled`. The script takes it in light only; when text sits over imagery in dark too, set dark and contrast by hand and take one `rocketsim screenshot` as `<screen>-contrast-dark.png` |
| `long` (C5: a 30% longer translation still fits) | relaunch with every localized string doubled: `xcrun simctl launch --terminate-running-process $UDID <bundle-id> -NSDoubleLocalizedStrings YES`; navigate back to the screen with `rocketsim`; then `SHOTS=light <profile-dir>/scripts/ios-shots.sh $UDID "$OUT" <screen>-long`. The file is `<screen>-long-light.png`: pass it to the reviewer under that name, labelled `long` (the `<screen>-long-glance.png` it also writes is not needed). Doubling is 100% longer, stricter than the 30% C5 asks for; the reviewer weighs it so |
| `ipad` (when iPad ships) | the same screen on an iPad simulator; in Read mode, count the characters of one full line of running text (R23) |
| `glance` | derived, not captured: `sips -Z 160 "$OUT/<screen>-light.png" --out "$OUT/<screen>-glance.png"` (also from `ipad`). At 160 px the shapes and a large heading survive and body text does not: the half-second view for the Glance question and C12 |
| states | empty, loading, error, when the app can reach them |
| success | walk the Orient Success path once with `rocketsim` from its stated start, as a trace: after each interaction write one line, `<N>. <tap, type or swipe> <the element's label as rocketsim names it>`, and take one capture, `<screen>-step<N>.png`. Record planned and measured counts |
| `risk` | bring about the Orient Risk (the wrong tap, the invalid input; a failed load with `rocketsim network set airplane --bundle-id <bundle-id>`, then `rocketsim network off`; the first use answers `network_extension_not_ready` or `needs_user_approval` until the user approves RocketSim's network extension once in its app: ask for it, or reach a failed load another way) and capture where it lands as `<screen>-risk.png`. When the app cannot reach it, record why |
| `film`, `film-reduced` | `motion` verb: `ACT=<script.sh> [SETUP=<script.sh>] <profile-dir>/scripts/ios-film.sh $UDID "$OUT" <screen>-<moment>`. ACT is the interaction under study, a shell script that runs with `UDID` set and drives the app through `rocketsim interact`; SETUP is the way back to the screen ACT starts from, run before each recording and not filmed. The script sets Reduce Motion (off, then on; `defaults write com.apple.Accessibility ReduceMotionEnabled`, read back by the Settings app and by apps live), records with `rocketsim video record` (60 fps), writes `<screen>-<moment>-film.mp4`, `-film.txt` and `-film-strip.png` (16 frames in two rows, `FRAMES`, `ROWS` and `WIDTH` change it), and restores the Reduce Motion it found. There is no animation log on this platform: durations come from the strip (cut a finer window from the mp4 with `scripts/filmstrip.sh` around a change) and from the code. The recording starts a little after the command, so the text file gives the interaction's start as a window of about 0.6 s; the gap between frames is exact. A system push does not change under Reduce Motion, so the pair cannot tell the setting from no setting there; the Settings app (Accessibility, Motion) reads it back |
| `before` (refine only) | in step 1, before the first edit: `SHOTS=light <profile-dir>/scripts/ios-shots.sh $UDID "$OUT" <screen>-before` (writes `<screen>-before-light.png` and `<screen>-before-glance.png`), and, when the verb's row includes success, the Success trace with step captures named `<screen>-before-step<N>.png` |
| `a11y` | with every `light` capture, on the same screen in light appearance (when the simulator runs dark, `xcrun simctl ui $UDID appearance light` first and `dark` after): the `audit` and `elements` lines below |

```bash
SHOTS="light dark ax5" <profile-dir>/scripts/ios-shots.sh $UDID "$OUT" <screen>   # SHOTS default; add contrast when it applies
rocketsim screenshot --udid $UDID > "$OUT/<screen>-<shot>.png"                  # states, ipad, step<N>, risk: one capture, no setting change
rocketsim accessibility-audit --udid $UDID > "$OUT/<screen>-audit.json"                     # audit: labels, hit areas, contrast
rocketsim elements --udid $UDID --agent --exclude-chrome > "$OUT/<screen>-elements.txt"     # elements: accessibility order and roles
```

`ios-shots.sh` captures the screen already showing on that simulator and never navigates. It writes `<screen>-<shot>.png` and, after `light`, `<screen>-glance.png`, and prints each path. Each shot sets appearance, text size and contrast together, so nothing carries over from the previous shot: a shot is light appearance, the text size the simulator started with and Increase Contrast off, except `dark` (dark appearance), `ax5` (the largest text size) and `contrast` (Increase Contrast on); `SETTLE` (default 1) is the seconds to wait after a change. It fails loud when the UDID is not booted. Write captures under the scratchpad or a temp directory, never into the repo. The script restores the appearance, text size and contrast it found when it exits, on failure too, so the simulator needs no reset by hand.

The reviewer reads the `audit` and `elements` files (review.md § Accessibility evidence); the building thread only saves them. `rocketsim elements` without `--agent` also lists the children of a combined element, including icons hidden with `accessibilityHidden`; a listed child is not proof that VoiceOver reaches it. Record it as unverified unless a VoiceOver pass confirms it.

The `--agent` snapshot cuts long text: a reader's body or a long description does not appear whole, and with `--exclude-chrome` it may list no static text at all (seen on iOS 27.2, on every screen of a run): then confirm the capture from the strings below. When the strings themselves are the evidence (the voice axis and the mocks of the `identity` verb, a C5 check of a long label), save the JSON that `rocketsim elements` prints without `--agent` and read the text rows from it (`--role` does not filter this output, so filter with `jq`):

```bash
rocketsim elements --udid $UDID > "$OUT/<screen>-strings.json"                                 # every label, uncut
jq -r '.elements[] | select(.role == "staticText") | .label' "$OUT/<screen>-strings.json"      # the text on screen, in order
```

Buttons and headings carry voice too: drop the `select` or match `"button"` and `"heading"` for their labels.

Reduce Transparency has no `simctl ui` switch, but an Accessibility default turns it on (an undocumented key, seen to work on the iOS 27.2 Simulator: a toolbar band went from 7% to 56% opaque). Set it, relaunch the app, go back to the screen, take the capture (`SHOTS=light <profile-dir>/scripts/ios-shots.sh $UDID "$OUT" <screen>-transparency`), then reset it:

```bash
xcrun simctl spawn $UDID defaults write com.apple.Accessibility EnhancedBackgroundContrastEnabled -bool true    # relaunch the app after
xcrun simctl spawn $UDID defaults delete com.apple.Accessibility EnhancedBackgroundContrastEnabled              # reset
```

When the capture does not change, verify the glass half of F5 from code (`accessibilityReduceTransparency`) and say so in the hand-off. Reduce Motion (`ReduceMotionEnabled`, the same domain) can be set the same way, but a still cannot show motion: verify F7 from code (`@Environment(\.accessibilityReduceMotion)`) and say so.

## Looking at the shots

Screenshots are expensive context. The thread that builds the screen does not open them: it confirms each capture from the accessibility snapshot (text), then gives the paths to the blind reader and the fresh-eyes reviewer (SKILL.md step 6), which read them and return text (the blind answer; findings and one verdict per class V gate), so the images stay out of the main thread. Whoever opens a capture downscales first (`sips -Z 600 <file>`) and reads full size only for a fine layout question. A script that samples pixel values (a contrast measure) is not opening it and is allowed; Mac captures are 1×, where anti-aliasing reads small text low, so judge F5 on token values when the project has them.

## macOS

There is no `simctl` and no `rocketsim` for a Mac app: it is a normal process on this machine. Build and launch it, capture its window, drive it through the keyboard.

```bash
S="$(xcodebuild -project <proj> -scheme <scheme> -destination 'platform=macOS' -showBuildSettings)"
APP="$(grep -m1 ' BUILT_PRODUCTS_DIR =' <<<"$S" | cut -d= -f2 | xargs)/$(grep -m1 ' WRAPPER_NAME =' <<<"$S" | cut -d= -f2 | xargs)"
xcodebuild -project <proj> -scheme <scheme> -destination 'platform=macOS' build   # or the project's own build target
osascript -e "if application \"$APP\" is running then tell application \"$APP\" to quit"; open "$APP"   # clean quit, never launches
<profile-dir>/scripts/mac-shots.sh "$APP" "$OUT" <screen>                              # light, dark, min, wide + glance (table below)
<profile-dir>/scripts/mac-shot.sh "<App Name>" "$OUT/<screen>-<shot>.png"           # largest window, no shadow
<profile-dir>/scripts/mac-scroll.sh "<App Name>" -6 8                                # wheel-scroll the content, cursor restored
```

Address the app by its path (`$APP`), never by `tell application "<App Name>"`: a name can resolve to an installed release copy, and a `quit` sent to an app that is not running launches it first. Quit any other copy (an App Store or `/Applications` build) before capturing: `mac-shot.sh` by name and `mac-scroll.sh` cannot tell two copies apart (`mac-shot.sh pid:<n>` and `mac-shots.sh` can). Quit with AppleScript, not `kill`: a killed app saves no window state, which breaks the F15 relaunch check.

`mac-shot.sh` needs Screen Recording permission for the host terminal and fails loud when the app has no on-screen window. Take every capture at a window size you chose, never the size the app happened to open at. Scroll only with `mac-scroll.sh`: Page Down and the accessibility scroll bar do not move a SwiftUI scroll view whose content has no focus, and a Tab sent to get focus lands in the search field instead.

Captures taken by hand (states, sheets, the keyboard pass): relaunch the app (the AppleScript quit above, then `open -n "$APP" --args ...`) before each appearance so no focus ring from an earlier step is in frame, and pass `pid:<n>` to `mac-shot.sh` when another copy may run. To tell whether a scroll or a state change happened, compare a crop of the content region (`sips -c <h> <w>`), or look at a small downscale: a whole-file hash also changes for a focus ring alone.

| Shot | Setup |
|---|---|
| `light`, `dark`, `min`, `wide`, `glance` | `mac-shots.sh` takes all five in one run and restores the window (and the system appearance, when it changed it). Give it the app's own appearance switch when there is one: `LIGHT_ARGS="--theme-id <light>" DARK_ARGS="--theme-id <dark>"` relaunches the app per appearance and leaves the user's desktop alone, so the screen must come up from launch arguments alone: add `-ApplePersistenceIgnoreState YES` so restored windows do not replace it. Without them it flips the system appearance and keeps the screen you navigated to. `min` asks for `MIN_SIZE` (default `400 300`) and the window clamps to its minimum; each line it prints carries the size read back: label the shot with it |
| `wide`, by hand | also full screen, and the sidebar open and collapsed when it collapses; capture each with `mac-shot.sh "pid:$(pgrep -f "$APP/Contents/MacOS/")" "$OUT/<screen>-fullscreen.png"` (or `-wide-sidebar-collapsed.png`), since `mac-shots.sh` relaunches or resizes the window and loses the change; in Read mode, count the characters of one full line of running text (R23) |
| `relaunch` (F15) | set a window size and position you chose and select an item; read back `size of window 1` and `position of window 1`; quit with AppleScript and `open "$APP"`; read both again and confirm the same item is selected (System Events `selected` of the row, or one capture). Record before and after in the hand-off. Then enter and leave full screen (System Events: `set value of attribute "AXFullScreen" of window 1 to true`, then `false`; the Ctrl-Cmd-F key code does nothing on macOS 26) and confirm the layout returns. Last, put back the size and position the window had before you set yours (read them first): the app keeps the frame you chose as the user's own |
| states | empty, loading, error, a sheet, a popover, the Settings window, the context menu |
| keyboard | Tab through the window, then Esc, Cmd-W, Cmd-, and every menu-bar command the screen adds; walk the Orient Success path by keyboard as a trace (one line per key or click, one `mac-shot.sh` capture per step as `<screen>-step<N>.png`) and count the keys; drive with System Events `keystroke` / `key code`, or a computer-use tool when installed |
| `risk` | bring about the Orient Risk (the wrong click, the invalid input; a failed load only through the app's own switch, since `rocketsim network` conditions Simulator apps) and capture where it lands with `mac-shot.sh` as `<screen>-risk.png` (an alert or sheet shows in it). When the app cannot reach it, record why. A Debug build with the release bundle id shares the user's recents, preferences and window frames: when bringing the Risk about would write them, use the app's own fixture or launch argument; without one, ask the user first and put back what changed |
| `before` (refine only) | in step 1, before the first edit: `SHOTS=light LIGHT_ARGS="<the matrix's light switch>" <profile-dir>/scripts/mac-shots.sh "$APP" "$OUT" <screen>-before` (without a switch, leave `LIGHT_ARGS` out), and the keyboard Success trace when the verb's row includes it, step captures named `<screen>-before-step<N>.png` |

`mac-a11y.sh` gives the reviewer text evidence for F13 and F14 without screenshots, on the screen you navigated to. It activates the app by its path before every key and sends only Tab:

```bash
<profile-dir>/scripts/mac-a11y.sh "$APP" "$OUT" <screen>   # writes <screen>-focus.txt, -menus.txt and -tree.txt (about 40 s)
```

- **`focus.txt` (F14)**: the system keyboard mode, then the focused element before any key and after each of `TABS` (default 8) Tab presses. `AppleKeyboardUIMode` 0 or missing is the default, where only lists, text fields and focusable views take focus; 2 is full keyboard access. In the default mode the content (a grid of items, a featured card) must still be reachable the way Finder's or Photos' content is; buttons alone are reachable only with full keyboard access.
- **`menus.txt` (F13)**: the key window it raised, then every app menu and submenu, one item per line with its shortcut (`⇧⌘S`) and `(disabled)`. Compare with the commands the screen offers.
- **`tree.txt` (F4)**: the key window's elements in tree order, with role, description, title, value and help. A control whose label System Events cannot read ends in `label=?`: that label stays unverified.

System Events reads structure, roles and `AXHelp` of a SwiftUI window, but `AXDescription` of SwiftUI content buttons errors out, so it cannot confirm their labels. `AXShowMenu` opens a context menu, but its items cannot be read and it does not appear in a `mac-shot.sh` capture: verify a context menu from code.

Not reachable from the shell, so verify from code and say so in the hand-off: Increase Contrast, Reduce Transparency and Reduce Motion (`colorSchemeContrast`, `accessibilityReduceTransparency`, `accessibilityReduceMotion`), and the labels `tree.txt` marks `label=?` (Accessibility Inspector, from Xcode's developer tools, reads them; without it those labels are unverified).

A Mac window can hold several windows and Spaces: confirm the capture is the window you meant, and that nothing from another app is in frame.
