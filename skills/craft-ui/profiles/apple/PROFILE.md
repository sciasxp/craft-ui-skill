# Profile: apple

Native SwiftUI on iOS, iPadOS and macOS, including Mac Catalyst. UIKit and AppKit screens are judged by the same gates, read through their own APIs; the scanner reads Swift only.

## Detect

`*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml` (XcodeGen) or `Project.swift` (Tuist), with `import SwiftUI` sources. In a Kotlin Multiplatform repo this profile takes `iosApp/` only. watchOS, tvOS and visionOS are out of scope: run them as `generic` and say so.

## Platforms

Read the build settings once: `IPHONEOS_DEPLOYMENT_TARGET`, `MACOSX_DEPLOYMENT_TARGET`, `SUPPORTED_PLATFORMS`, `SDKROOT`, `SUPPORTS_MACCATALYST` and `TARGETED_DEVICE_FAMILY` (`1` iPhone, `2` iPad). Grep the target for `#if os(` to see where the platforms already diverge.

| Platform | Ships when | Gate sections | Sweep | Capture |
|---|---|---|---|---|
| iPhone | `iphoneos` in `SUPPORTED_PLATFORMS`, family `1` | `core` | `PLATFORM=ios` | verify.md (Simulator) |
| iPad | family `2` | `core large` | `PLATFORM=ios` (same run as iPhone) | verify.md, the `ipad` shot |
| macOS | `macosx` in `SUPPORTED_PLATFORMS` | `core large desktop` | `PLATFORM=macos` | verify.md § macOS |
| Mac Catalyst | `SUPPORTS_MACCATALYST = YES` | `core large desktop` | `PLATFORM=catalyst` | verify.md § macOS |

## Project rules

- **Commands**: from `CLAUDE.md` / `AGENTS.md`; otherwise `xcodebuild -list` for schemes and `xcodebuild build -scheme <S> -destination '<D>'` per shipped platform.
- **Generator**: with XcodeGen or Tuist, the `.xcodeproj` is output: add files through the spec and regenerate.
- **Design rules**: `DESIGN.md`, the design sections of `AGENTS.md` / `CLAUDE.md`, a project design-review skill, lint targets (`make check-*`, an SF Symbols allowlist).

## Tokens

The project's theme (`theme.*`, `Theme.Color`, asset-catalog colors, a `DesignSystem` module) when it has one; else SwiftUI's semantic values: `.primary`, `.secondary`, `Color(.systemBackground)`, text styles (`.font(.body)`), `.tint`. Never replace a project token with a system value to pass a gate.

## Identity

For the `identity` verb ([IDENTITY.md](../../IDENTITY.md)):

```bash
<profile-dir>/scripts/tokens.sh <path ...> > <run>/tokens.tsv
```

It reads the definitions where they live (asset-catalog colorsets with the dark appearance second, `static let`/`static var` Colors, Fonts and CGFloats of a type or extension, named `Type.name`; a number counts as radius or spacing when the type or name says so), counts their uses (`Color("Name")`, the generated `.name` symbol, `Type.name`), and lists text styles, semantic colors and system hues, weights, SF Symbols (`.fill` apart), animation presets and `.padding()` as `system`, every raw value elsewhere as `literal`. The `AccentColor` colorset is the app's global tint (the default of the `Global Accent Color Name` build setting): it colors every control, link, toggle and selection without one reference in code, so its `uses` count only an explicit `Color.accentColor` and can read 0 on an app it colors throughout; its row ends `where` with `(global tint)`. Read its reach from the captures, never from `uses`, and never list it as unused. Screens are views named `…Screen` or that set `.navigationTitle`. String catalogs (`*.xcstrings`) give `string` rows: a key with no value in the source language shows the key itself (`system`, `key as pt-BR`: check that the key is written in that language), a key with no value in another language shows the source text there (`literal`, `no en`). With a catalog, a literal in a localizable SwiftUI call (`Text`, `Button`, `Label`, `Picker`, `.alert`, `.navigationTitle`, `.accessibilityLabel` and the like) that is no key of any catalog gives a `string literal … not in a catalog` row: it shows as written in every language, a voice break when it is in another language than the screen. Not read: an interpolated literal (its key is a format), `Text(verbatim:)`, and a `String` the code builds or returns for a view to show, which is never localized: find those on the captures, as text in another language than the screen. Not read: UIKit views and storyboards, `.strings` files, colors built at runtime. Captures: verify.md's `light`, `dark` and accessibility evidence per screen, on each platform that ships.

## Motion

For the `motion` verb ([MOTION.md](../../MOTION.md)).

- **Tokens**: the `motion` rows of `tokens.sh` (an animation preset such as `.snappy` as `system`, a literal `duration:` as `literal`, a `withAnimation` with no animation as `.default`). A project type or modifier that names its animations is the token source; one listed in `REDUCE_MOTION_HELPERS` counts as the reduced path.
- **APIs** (Apple's documentation): `withAnimation(_:_:)`, `.animation(_:value:)`, `.transition(_:)` (iOS 17), `.contentTransition(_:)` with `.numericText()` (iOS 16), `.matchedTransitionSource(id:in:)` with `.navigationTransition(.zoom(sourceID:in:))` (iOS 18), `.symbolEffect(_:options:isActive:)` and `.sensoryFeedback(_:trigger:)` (iOS 17), `.scrollTransition` and `PhaseAnimator` (iOS 17), `Animation.snappy` (check the minimum system in Xcode: its page lists iOS 13). Check each against the app's oldest supported system before a verdict names it.
- **Reduced path**: `@Environment(\.accessibilityReduceMotion)`; Apple's page says to avoid large animations, above all those that simulate the third dimension. A crossfade or a cut.
- **Evidence**: Reduce Motion can be set but a still cannot show motion, so F7 is read from code (verify.md). The `film` and `film-reduced` shots (`ios-film.sh`, verify.md) record one interaction through `rocketsim video` and cut a strip; there is no animation log, so a duration is read from the strip's frames and from the code. Not reachable from the shell: gesture feel and haptics.

## Direction

- **Reference apps**: Photos for a grid of media, Books for a reader, Files or Finder for browsing, Settings for preferences, Notes for an editor, Music for a library, Mail for a list and detail.
- **The app a prompt gets without trying**: on iOS a purple-to-blue gradient header, SF Pro everywhere at default weights, a `List` of icon + title + chevron rows, cards with soft shadows on gray, one blue tint, a glass card floating over a blurred photo, an onboarding of three swipe pages with a centered symbol and "Get Started". On the Mac a phone layout in a resizable window, a bare `NavigationSplitView` of icon + title rows, one default blue accent, a hidden title bar with floating cards.
- **Type and color**: SF Pro carries the UI; a brand face (New York is free on the platform) may own display moments only. One accent with a job (interactive and selected states), a neutral ground with a second, slightly shifted neutral for grouped layers.
- **Structure per platform**: a phone's tab bar is a Mac's sidebar; sidebar, toolbar, inspector and menus on the Mac; tab bar and push navigation on the phone; split view and more columns on iPad.

## Build

Hand API detail to the specialist skills when installed: Liquid Glass and SwiftUI patterns (macOS scenes, `.commands`, `Settings`, `NavigationSplitView`) to `swiftui-expert-skill` (or a project `liquid-glass` skill), gestures to `gestures`, symbols to the SF Symbols CLI, simulator driving to `rocketsim`, driving a Mac app by keyboard to a computer-use skill, WWDC changes to `wwdc`. Where an AppKit or UIKit bridge is the only way (window chrome, a control SwiftUI lacks), keep it small and behind a SwiftUI wrapper that takes theme tokens.

## Sweep

```bash
MIN_IOS=<IPHONEOS_DEPLOYMENT_TARGET> <profile-dir>/scripts/ios-scan.sh <path ...>                 # iOS and iPadOS
PLATFORM=macos MIN_MACOS=<MACOSX_DEPLOYMENT_TARGET> <profile-dir>/scripts/ios-scan.sh <path ...>   # Mac: macOS branches, adds F13, F14, R21, R22
PLATFORM=catalyst MIN_IOS=<IPHONEOS_DEPLOYMENT_TARGET> <profile-dir>/scripts/ios-scan.sh <path ...>  # Mac Catalyst: UIKit branches, Mac gates
```

`MIN_*` is the deployment target, never a newer OS: a higher value accepts symbols that come out empty on the oldest supported system. Run once per shipped platform; the scanner masks `#Preview`, `PreviewProvider` and the branches that never ship on the scanned platform. R17 is reported once per file (count and distinct values), not once per line. When the project has its own SF Symbols lint (a `make check-sfsymbols` target), run that instead of `MIN_IOS` / `MIN_MACOS`: its allowlist is project truth. Other environment: `REDUCE_MOTION_HELPERS="a:b"` (project identifiers that already handle Reduce Motion), `IOS_SCAN_EXCLUDE="a:b"` (extra path substrings to skip).

## Verify

[verify.md](verify.md). Shot names there: `ax5` is the `text` shot, `ipad` is `large`; the Mac takes `min` and `wide` from `mac-shots.sh`. The Simulator is driven with `rocketsim`; a Mac app with System Events or a computer-use skill.

## Accessibility evidence

- **iOS**: `<screen>-audit.json` (`rocketsim accessibility-audit`: labels, hit areas, contrast) and `<screen>-elements.txt` (`rocketsim elements --agent`: one row per element, `id|role|label`, in accessibility order; it may hold no static text, verify.md says what to read then).
  - `overlapping_targets` between scroll content and the floating tab bar or toolbar is the system design (content scrolls under bar glass): n/a, not a finding.
  - `label_style_*` warnings on labels built from user content (publication titles, names) are not findings; on labels the app writes, they are.
  - A check listed under `not_covered` (such as `contrast_unverifiable`) gets no help from the audit: judge it from the captures.
  - `rocketsim elements` without `--agent` also lists children hidden with `accessibilityHidden`; a listed child is not proof VoiceOver reaches it.
- **macOS**: `<screen>-focus.txt` (the Tab focus loop, F14), `<screen>-menus.txt` (every menu item with its shortcut, F13) and `<screen>-tree.txt` (the key window's elements with role and label, F4; `label=?` is unverified, never a pass or a fail), from `mac-a11y.sh`.
- Reduce Transparency on iOS: the `transparency` capture of verify.md (an Accessibility default, then a relaunch); when it shows no change, from code. Not reachable from the shell, so verified from code and named in the hand-off: Reduce Motion on iOS; Increase Contrast, Reduce Transparency and Reduce Motion on the Mac (`colorSchemeContrast`, `accessibilityReduceTransparency`, `accessibilityReduceMotion`).
- Unverified until checked on hardware: haptics, gesture feel, performance, real-device glass.
