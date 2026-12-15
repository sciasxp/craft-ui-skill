# Verify, Android

The capture matrix of [../../references/verify.md](../../references/verify.md), on Android. Evidence comes from an emulator or a device running a debug build, never from a Compose `@Preview` alone. Emulators give breadth; haptics, gesture feel, performance and a real hinge need hardware: say which one produced each claim. The verb's rows of "How much to capture" apply as written: a phone and a tablet take the touch column, a desktop window the window column.

## Target the right device

With more than one device or emulator attached, `adb` without `-s` refuses or hits the wrong one. Take the serial once and use it everywhere:

```bash
adb devices                       # emulator-5554, or a device serial
SERIAL=<serial>
PKG=<applicationId>
./gradlew :app:installDebug       # or the project's own install task
adb -s "$SERIAL" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1   # launch without knowing the activity
```

Drive navigation with `maestri-portal-devices` when installed, otherwise `adb`: `input tap <x> <y>` on the center of a node's `bounds` from the accessibility dump (the `a11y` shot, or `uiautomator dump`), `input text`, `input keyevent KEYCODE_BACK`. Find what to tap from the dump, not from a screenshot.

For the `long` shot, the debug build type needs pseudo-locales (`isPseudoLocalesEnabled = true` in `buildTypes.debug`, `pseudoLocalesEnabled true` in Groovy); without it en-XA falls back to the default strings and the shot proves nothing. Add it if missing and say so in the hand-off.

## The capture matrix

One batched round, all of the verb's shots, before judging any of it. Launch the app without anything that forces its theme (a debug setting or a `darkTheme = true` override): `android-shots.sh` switches the system's night mode, and with one the `dark` shot comes out light.

| Shot | Setup |
|---|---|
| `light` | `cmd uimode night no` |
| `dark` | `cmd uimode night yes` |
| `text` | `settings put system font_scale` at the largest the release offers: 2.0 from API 34, 1.3 before (`FONT_SCALE` overrides, for an OEM scale) |
| `contrast` (Persuade, or text over imagery) | `settings put secure high_text_contrast_enabled 1`, in light. Text already drawn may need a redraw (scroll a little) before the capture shows it |
| `long` (C5) | `cmd locale set-app-locales $PKG --locales en-XA` (API 33+, needs `PACKAGE`): every string bracketed, accented and lengthened. The activity is recreated: if the screen comes back elsewhere, navigate to it again and run `SHOTS=long` alone. The file is `<screen>-long.png` |
| `large` (when a tablet or foldable ships) | the same screen on a tablet emulator (Pixel Tablet) or an unfolded foldable (Pixel Fold); `SHOTS="light dark"` with `<screen>-large` as the screen name. In Read mode, count the characters of one full line of running text (R23) |
| `glance` | derived, not captured: `android-shots.sh` writes `<screen>-glance.png` after `light` with `scripts/glance.sh` (also run it on `large`) |
| states | empty, loading, error, a dialog or bottom sheet, when the app can reach them: `adb -s "$SERIAL" exec-out screencap -p > "$OUT/<screen>-<state>.png"` |
| success | walk the Orient Success path once from its stated start, as a trace: after each interaction write one line, `<N>. <tap, type or swipe> <the node's text or description as the dump names it>`, and take one capture, `<screen>-step<N>.png`. Record planned and measured counts |
| `risk` | bring about the Orient Risk (the wrong tap, the invalid input; a failed load with `adb -s "$SERIAL" shell cmd connectivity airplane-mode enable`, then `disable`) and capture where it lands as `<screen>-risk.png`. When the app cannot reach it, record why |
| `film`, `film-reduced` | `motion` verb: `ACT=<script.sh> [SETUP=<script.sh>] <profile-dir>/scripts/android-film.sh $SERIAL "$OUT" <screen>-<moment>`. ACT is the interaction under study, a shell script run with `SERIAL` set that drives the app with `adb shell input` and `<profile-dir>/scripts/android-tap.sh $SERIAL <label>` (a tap by text or content description, found with uiautomator); SETUP is the way back to the screen ACT starts from, run before each recording and not filmed. `film` keeps the animation scales as found; `film-reduced` sets the animator, transition and window scales to 0 (Remove animations) and restores what it found. It records with `screenrecord`, writes `<screen>-<moment>-film.mp4`, `-film.txt` and `-film-strip.png` (16 frames in two rows; `FRAMES`, `ROWS`, `WIDTH` change it; `FILM_TAIL` lengthens the wait after ACT, 3 s for an animation near 1 s). `screenrecord` writes a frame only when the screen changes, so a still end shortens the recording and the start window the text file gives widens with it. There is no animation log: durations come from the strip, from the frame-to-frame change of a region of the mp4, and from the code. The scripts need bash 3.2 (macOS) and `adb` on the PATH |
| `before` (refine only) | in step 1, before the first edit: `SHOTS=light <profile-dir>/scripts/android-shots.sh "$SERIAL" "$OUT" <screen>-before` (writes `<screen>-before-light.png` and `<screen>-before-glance.png`), and, when the verb's row includes success, the Success trace with step captures named `<screen>-before-step<N>.png` |
| `a11y` | with every `light` capture, on the same screen: the `a11y` shot writes `<screen>-a11y.xml` and `<screen>-tree.txt` (PROFILE.md § Accessibility evidence) |

```bash
SHOTS="light dark text a11y" <profile-dir>/scripts/android-shots.sh "$SERIAL" "$OUT" <screen>             # the default; add contrast when it applies
PACKAGE="$PKG" SHOTS=long <profile-dir>/scripts/android-shots.sh "$SERIAL" "$OUT" <screen>                # C5
adb -s "$SERIAL" exec-out screencap -p > "$OUT/<screen>-<shot>.png"                                         # states, step<N>, risk: no setting change
```

`android-shots.sh` captures the screen already showing and never navigates. Each shot sets night mode, font scale, high-contrast text and (with `PACKAGE`) the app's locales together, so nothing carries over: a shot is night mode off, the font scale and locales the device started with and high-contrast text off, except the one setting the shot is about. `SETTLE` (default 2) is the seconds to wait after a change; a configuration change recreates the activity, so raise it on a slow emulator. It fails loud when the serial is not attached, and restores everything it found when it exits, on failure too. Write captures under the scratchpad or a temp directory, never into the repo.

A screen that comes back reset after `dark` or `text` (scrolled to the top, a field emptied, another tab) lost its state across a configuration change: R26, and the capture is not of the screen you meant. Navigate back and take that shot alone.

`uiautomator dump` needs the screen idle: an endless animation (a shimmer, an `infiniteRepeatable`) makes it fail with "could not get idle state". That failure is itself an R13 lead; take the dump on a state without it, and say so.

## Looking at the shots

As in [../../references/verify.md](../../references/verify.md): the thread that builds the screen confirms each capture from `tree.txt` and hands the paths to the blind reader and the reviewer. Emulator captures are at the device's density (a Pixel at 420 dpi is 1080 px wide for 411 dp): label each with its width in dp, not px.

## Desktop window

A desktop window is a tablet emulator (API 35+) with desktop windowing turned on in Developer options, or a ChromeOS device; set it up by hand. The window size is changed by dragging its edge, so `min` and `wide` are captures you take by hand, labelled with the size you read from the dump's root `bounds`:

| Shot | Setup |
|---|---|
| `light`, `dark`, `glance`, `a11y` | `android-shots.sh` as above, with the app in a window |
| `min` | the window at its smallest; capture with `screencap` as `<screen>-min.png` |
| `wide` | maximized; `<screen>-wide.png`. In Read mode, count the characters of one full line of running text (R23) |
| `relaunch` (F15) | resize, select an item, then rotate or resize again and confirm the selection and scroll survive; then `am force-stop` and relaunch, and record what came back |
| keyboard | Tab through the window with a hardware keyboard (`input keyevent KEYCODE_TAB`), then Esc, Ctrl+Z, and every shortcut the screen offers; walk the Success path by keyboard as a trace |

The focus loop gives F14 text evidence; it reads the focused node after each Tab:

```bash
for i in 1 2 3 4 5 6 7 8; do
  adb -s "$SERIAL" shell input keyevent KEYCODE_TAB
  adb -s "$SERIAL" shell uiautomator dump /sdcard/craft-ui-focus.xml >/dev/null
  printf '%d. ' "$i"
  adb -s "$SERIAL" exec-out cat /sdcard/craft-ui-focus.xml | grep -oE '<node [^>]*focused="true"[^>]*>' | grep -oE '(text|content-desc|class)="[^"]*"' | tr '\n' ' '
  echo
done > "$OUT/<screen>-focus.txt"
adb -s "$SERIAL" shell rm -f /sdcard/craft-ui-focus.xml
```

A line with no node means focus went nowhere visible to accessibility; the same node twice in a row is a trap.
