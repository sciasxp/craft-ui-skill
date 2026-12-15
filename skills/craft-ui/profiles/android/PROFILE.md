# Profile: android

Native Jetpack Compose with Material 3 on Android phones, tablets, foldables and desktop windows (desktop windowing, ChromeOS). View-based screens (XML layouts) are judged by the same gates, read through their own APIs; the scanner reads Kotlin only.

## Detect

`settings.gradle(.kts)` plus `AndroidManifest.xml` or a module applying `com.android.application`, with `androidx.compose` in the sources, the build files or `libs.versions.toml`. In a Kotlin Multiplatform repo this profile takes `androidApp/` and the Android source sets; Compose Multiplatform UI in `commonMain` is scanned here, but its iOS and desktop JVM targets run as `generic`. Wear OS, Android TV and Android Auto are out of scope: run them as `generic` and say so.

## Platforms

Read the build once: `minSdk`, `targetSdk` and `compileSdk` (in the app module's `build.gradle(.kts)` or `libs.versions.toml`), the Compose BOM or version, and the manifest's `android:screenOrientation`, `android:resizeableActivity` and `<layout>`. Then look for window-size-class layouts:

```bash
grep -rnE 'minSdk|targetSdk|compileSdk|compose-bom|composeBom' --include='*.gradle*' --include='*.toml' . | grep -v '/build/'
grep -rnE 'screenOrientation|resizeableActivity|<layout ' --include=AndroidManifest.xml . | grep -v '/build/'
grep -rlE 'WindowSizeClass|currentWindowAdaptiveInfo|NavigationSuiteScaffold|ListDetailPaneScaffold|SupportingPaneScaffold|FoldingFeature' --include='*.kt' . | grep -v '/build/'
```

| Platform | Ships when | Gate sections | Sweep | Capture |
|---|---|---|---|---|
| Phone | always | `core` | `compose-scan.sh` | verify.md (phone emulator) |
| Tablet, foldable | no orientation lock or `resizeableActivity="false"` (and from target SDK 36 those are ignored on large screens anyway); window-size-class layouts show it was designed for | `core large` | same run as phone | verify.md, the `large` shot |
| Desktop window | the app is resizable and the project names ChromeOS or desktop windowing, or declares `android.hardware.touchscreen` not required | `core large desktop` | same run as phone | verify.md § Desktop window |

A tablet that ships without window-size-class layouts is an R19 finding, not a reason to skip `large`. `targetSdk` sets what the system enforces: 35 forces edge-to-edge (F8), 36 turns on predictive back animations and ignores orientation and resizability on large screens (F9, R19).

## Project rules

- **Commands**: from `CLAUDE.md` / `AGENTS.md`; otherwise `./gradlew tasks`, `./gradlew :app:assembleDebug` and `./gradlew :app:installDebug`; the application id is `applicationId` in the app module.
- **Design rules**: `DESIGN.md`, the design sections of `AGENTS.md` / `CLAUDE.md`, a project design-review skill, lint (`./gradlew lint`, Compose lint checks, detekt or ktlint rules on literals).

## Tokens

The project's theme when it has one: the `ColorScheme`, `Typography` and `Shapes` its `MaterialTheme` wrapper passes, and its spacing object (a `Spacing` or `Dimens` class, a `LocalSpacing` composition local), usually in `ui/theme` or a `designsystem` module. Else Material 3's own roles: `MaterialTheme.colorScheme.*` (`primary`, `onSurface`, `surfaceContainer…`), `MaterialTheme.typography.*` (`bodyLarge`, `titleMedium`), `MaterialTheme.shapes.*`. Dynamic color (`dynamicLightColorScheme`) is a token source, with the project's scheme as the fallback. Never replace a project token with a Material default to pass a gate.

## Identity

For the `identity` verb ([IDENTITY.md](../../IDENTITY.md)):

```bash
<profile-dir>/scripts/tokens.sh <path ...> > <run>/tokens.tsv
```

It reads the definitions where they live (`val Name = Color(0x…)`, a role over a Compose constant such as `val Error: Color = Color.Red`, `.dp`, `.sp` and `FontFamily(…)` values, `res/values*/colors.xml` with the night value second, the keys of `Typography(…)`, `Shapes(…)` and `light`/`darkColorScheme(…)`), counts their uses (a scheme role or type style used through `MaterialTheme` counts on its token row), and lists Material roles the project does not redefine, `CircleShape`, the Material icon styles and the Compose easings as `system`, every raw value elsewhere as `literal`. A `val` inside a composable counts as a token: judge it in the reading. Screens come from `composable(…)` destinations and `@Composable fun …Screen`. Not read: dynamic color (Material You, which replaces the palette at runtime: say so on the palette axis), XML layouts and themes beyond `colors.xml`, `strings.xml` (read the voice from the captures' accessibility evidence). Captures: `android-shots.sh` light, dark and the accessibility dump per screen.

## Motion

For the `motion` verb ([MOTION.md](../../MOTION.md)).

- **Tokens**: the `motion` rows of `tokens.sh` (the Compose easings and `MaterialTheme.motionScheme` as `system`, a `tween(durationMillis = …)` as a `literal` in milliseconds, `spring(` as one more curve). The project's own specs or `MotionScheme` are the token source.
- **APIs** (developer.android.com): `AnimatedVisibility`, `AnimatedContent`, `Crossfade`, `Modifier.animateContentSize()`, `Modifier.animateItem()` in lazy lists (a `key` per item), `SharedTransitionLayout` with `Modifier.sharedElement()` and `sharedBounds()`, `MotionScheme.standard()` and `expressive()` (`expressive` needs `ExperimentalMaterial3ExpressiveApi`). Whether `SharedTransitionLayout` is still experimental is not confirmed: read the Compose version the project pins. Predictive back is on by default from Android 15 for apps that migrated.
- **Reduced path**: Compose animation follows the system animator duration scale (Remove animations: gates.md F7); give a moment that travels a crossfade or a cut of its own when the scale is 0.
- **Evidence**: a still cannot show motion, so F7 is read from code and named in the hand-off. The `film` and `film-reduced` shots (`android-film.sh`, verify.md) record one interaction with `screenrecord` and cut a strip, plain and with animations removed (animator scale 0, which Compose follows: an animation snaps to its end); there is no animation log, so a duration is read from the strip's frames and from the code. Not reachable from the shell: gesture feel, haptics, frame rate on a device.

## Direction

- **Reference apps**: Google Photos for a grid of media, Play Books for a reader, Files by Google for browsing, Settings for preferences, Keep for an editor, YouTube Music for a library, Gmail for a list and detail (and its tablet two-pane).
- **The app a prompt gets without trying**: the new-project template's purple (`Purple40`, `Purple80`) left as the brand; Roboto at default weights everywhere; a `LazyColumn` of `Card`s, each icon + title + subtitle + chevron; a "+" FAB on every screen; a hamburger drawer as the main navigation; a `TopAppBar` titled with the app's name; a gradient hero header; an onboarding `HorizontalPager` of three pages with a centered icon and "Get Started". On a tablet the same phone column stretched edge to edge.
- **Type and color**: Roboto (or Roboto Flex) carries the UI; a brand face may own display moments only. One color role with a job (`primary` for interactive and selected states), layers told apart by tonal surface containers rather than shadows, and a dark scheme designed on its own.
- **Structure per window size**: compact takes a navigation bar and one pane; medium a navigation rail and a list beside detail where the content has one; expanded a rail or permanent drawer, two panes and more columns. Foldables keep content off the hinge.

## Build

Hand API detail to a Compose or Android specialist skill when one is installed; driving an emulator or device to `maestri-portal-devices` when installed, otherwise `adb` (verify.md). Material 3 Adaptive (`material3-adaptive`, `material3-adaptive-navigation-suite`) gives the large-screen scaffolds; prefer them to hand-built breakpoints. Where a View is the only way (a map, a web view, a legacy custom view), wrap it in `AndroidView` behind a composable that takes theme tokens.

## Sweep

```bash
<profile-dir>/scripts/compose-scan.sh <path ...>    # one run covers phone, tablet and desktop: the same sources ship on all
```

The scanner masks `@Preview` functions (any `@Preview*` annotation, multipreview annotation classes) and `PreviewParameterProvider` classes, and skips `src/test*`, `src/androidTest*`, `build/`, `.gradle/` and folders named `theme`, `designsystem` or `tokens`. R17 is reported once per file (count and distinct values), not once per line. `SCAN_EXCLUDE="a:b"` adds path substrings to skip (generated code, a token module with another name). It reads Kotlin only: strings in `strings.xml` (F10, R18) and the manifest (R19, F9's `enableOnBackInvokedCallback`) are read by hand. F7, F3 and the desktop gates have no rule: they are J.

## Verify

[verify.md](verify.md). Shot names there: `text` is the largest font scale, `long` the en-XA pseudo-locale, `large` a tablet or unfolded foldable emulator; a desktop window takes `min` and `wide` by hand. The emulator or device is driven with `adb` (or `maestri-portal-devices`), with targets found in the accessibility tree, never in a screenshot.

## Accessibility evidence

- `<screen>-tree.txt`, from `android-shots.sh` (the `a11y` shot, a `uiautomator dump`): one row per node with text, a description or a flag, `class|text|description|flags|W x H dp`.
  - `<48dp` marks a clickable node under 48 dp on either side: an F3 candidate. Material components report their reserved 48 dp; a custom control that reports less fails unless its touch area is extended another way (judge from code).
  - A `clickable` row with empty text and description is an unlabelled control (F4), unless Compose merged its label into a parent row that carries it.
  - `checked` and `selected` show the state TalkBack announces (F4); a selected tab or chip without one fails.
  - The tree is what accessibility services see; the order TalkBack speaks can still differ (traversal groups, `traversalIndex`): record the order as unverified unless a TalkBack pass confirms it.
- `<screen>-a11y.xml` keeps the raw dump for anything the summary drops (resource ids, `enabled`, `focusable`).
- Desktop window: `<screen>-focus.txt`, the focused node after each Tab (F14), from the loop in verify.md.
- Verified from code and named in the hand-off: Remove animations (F7; the shell can set it, a still capture cannot show motion, see gates.md), color correction and inversion, TalkBack's spoken output and gestures.
- Unverified until checked on hardware: haptics, gesture feel, performance, a real foldable's hinge.
