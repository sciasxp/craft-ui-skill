# Gates, read for Apple platforms

The gates are in [../../references/gates.md](../../references/gates.md); this file reads them in SwiftUI terms. A gate not listed here reads unchanged. iOS and iPadOS first; § macOS re-reads the gates that change in a Mac window (native SwiftUI, or Mac Catalyst read the same way).

Project tokens: the project's theme (`theme.*`, `Theme.Color`, asset-catalog colors) when it has one, else SwiftUI's semantic values (`.primary`, `.secondary`, `Color(.systemBackground)`, `.font(.body)`, `.tint`).

S below means `profiles/apple/scripts/ios-scan.sh` has a rule for the gate.

## iOS and iPadOS

| Gate | Reading |
|---|---|
| F1 | No hex, RGB or `#colorLiteral` outside the token definitions; no `.font(.system(size:))` outside them. |
| F2 | Dynamic Type: no fixed point size without `relativeTo:` or `@ScaledMetric`; no fixed-height frame caging text; the screen reads at `accessibility-extra-extra-extra-large`. |
| F3 | Every tappable control is at least 44 × 44 pt. |
| F4 | VoiceOver: decorative images `accessibilityHidden`; selection exposes `.isSelected`; tap handlers live on `Button`, not `onTapGesture`, unless the tap location matters. |
| F5 | Text over imagery or glass stays legible at any glass intensity and with Reduce Transparency and Increase Contrast. A system button's pressed dimming is the platform's; a `ButtonStyle` that draws its own pressed state is held to F5. |
| F7 | `@Environment(\.accessibilityReduceMotion)` or a project helper (`REDUCE_MOTION_HELPERS`) gives the reduced path. |
| F8 | Dynamic Island, home indicator, rounded corners, keyboard; `ignoresSafeArea` only on backgrounds and media. |
| F9 | Edge-swipe back, swipe-to-dismiss on sheets (`interactiveDismissDisabled` only when unsaved data would be lost), the home gesture; no hidden back button on a hierarchy. |
| F11 | SF Symbols that exist on the deployment target (verified with the SF Symbols CLI: `MIN_IOS` / `MIN_MACOS` in the scanner) or project assets. |
| F16 | An empty `catch`, or a `try?` that drops the error of a user action, fails. |
| F17 | Undo where the platform offers it, otherwise a confirmation whose button names the verb; the control carries `role: .destructive`. |
| R2 | Glass or material (`.ultraThinMaterial`, `.glassEffect`, `.buttonStyle(.glass)`) on content. A control inside a toolbar or bar already sits on the bar's glass: a `.glass` button style or `.glassEffect` there is glass on glass. |
| R3 | A card around a `List` or `Form` that is already a surface. |
| R9 | Custom nav bars, tab bars or back buttons, hamburger drawers, `.toolbar(.hidden)` on a hierarchy. |
| R10 | Custom toggles, pickers, segmented controls, steppers, alerts or menus where `Toggle`, `Picker`, `Stepper`, `.alert`, `Menu` fit. |
| R13 | `repeatForever` that conveys no state. |
| R16 | SF Pro carries the UI; Inter or Roboto as the brand face is the reflex. |
| R17 | Spacing and radius literals in `padding`, `spacing:`, `cornerRadius`; reported once per file (count and distinct values). |
| R19 | iPad when it ships: size classes should change the structure (split view, more columns, popovers). |
| R20 | `preferredColorScheme` without a stated reason. |
| R23 | Cap the width with a token or `@ScaledMetric` `.frame(maxWidth:)`; keep paragraphs `.leading`. |
| R24 | Swipe actions, `onLongPressGesture`, a custom gesture or `onHover` with no visible control or context-menu twin. |
| C1 | `.contentTransition(.numericText())` and `.monospacedDigit()`. |
| C2 | SF Symbols are sized by font, not frame, and match the weight and scale of the text beside them. |
| C3 | `.sensoryFeedback` on significant outcomes. |
| C6 | `.submitLabel`, `@FocusState` moving to the next field, `textContentType` and `keyboardType`. |
| C7 | iPad pointer: `.hoverEffect` on custom controls when iPad ships. |
| C14 | The state change sits inside `withAnimation` or `.animation(_:value:)`; inserted and removed views carry `.transition`; text and numbers `.contentTransition`; a list to a detail with a visible cover uses `.matchedTransitionSource` with `.navigationTransition(.zoom(sourceID:in:))` (iOS 18 and later). |
| C15 | The `motion` rows of `tokens.tsv`: at most three durations and two curves, a bare `withAnimation` counting as the system default (`.default`); a literal `duration:` is a deviation. |
| C16 | No `allowsHitTesting(false)` or `disabled` held while an animation runs; a gesture-driven move updates with the finger (`DragGesture`) and ends on a spring that keeps its velocity. |

## macOS

Applies when a macOS destination ships: native SwiftUI, or Mac Catalyst read the same way. Scan native Mac with `PLATFORM=macos` and Catalyst with `PLATFORM=catalyst`: Catalyst compiles the `os(iOS)` and UIKit branches, not the `os(macOS)` ones. Shared SwiftUI code is judged on each platform it ships on; the model and the tokens are shared, the structure is not.

| Gate | On Mac |
|---|---|
| F2 | There is no Dynamic Type setting and no `ax5` capture. Text still comes from theme text styles (a fixed point size still fails); prove the layout at the window's minimum size and at a large one instead. Controls honor `controlSize`. |
| F3 | The 44 pt touch target does not apply. Standard controls keep their system size; a custom control's hit area covers its whole visible shape and is at least about 24 pt tall. |
| F4 | Same, and icon-only buttons also carry `.help("...")`, the tooltip a pointer user reads. |
| F5 | Sidebars, toolbars and vibrancy sit over the wallpaper: text on them uses theme or system foreground styles and stays legible with Reduce Transparency and Increase Contrast. |
| F8 | The insets are the window's own: title bar, toolbar, sidebar. Scroll content may run under a toolbar; controls and text never sit under the title bar or the traffic lights. |
| F9 | The system gestures are keyboard and window commands: Esc dismisses a sheet or popover, Cmd-W closes, Cmd-Z undoes, Cmd-, opens Settings. Nothing steals them (see F13). |
| F11 | Verify with `--min-platform macOS<N>` (`MIN_MACOS=<N>` in the scanner): a symbol present on iOS can be missing on macOS. |
| F13 | The app owns its menu bar and Settings: every command the screen offers is also a menu item (`.commands`) with the standard shortcut when one exists (Cmd-N, Cmd-F, Cmd-W, Cmd-,); preferences live in a `Settings` scene. |
| F14 | In the default keyboard mode the content itself (a grid or list of items, a featured card) takes focus and opens with Return, as Finder's and Photos' content does; with full keyboard access every control is also reachable with Tab. The focus ring is visible and never removed. |
| F15 | `.frame(minWidth:minHeight:)`, `windowResizability`; size, position and selection survive a relaunch; full screen works. |
| R9 | Mac navigation is a sidebar (`NavigationSplitView`), a toolbar, menus, and tabs for documents. A bottom tab bar or a push-only stack carried over from the phone fails. |
| R19 | Read as R21. |
| R21 | Also `fullScreenCover`, `UIScreen` or `UIDevice` reads. |
| R22 | A hidden title bar with hand-drawn title or traffic lights, custom close or zoom buttons, a toolbar built as a view instead of `.toolbar`, Settings drawn inside the main window. |
| C6 | Tab order follows reading order; Return triggers the default button, Esc cancels. |
| C7 | Not optional: custom controls show hover and focus states. |
| C11 | Search is `.searchable`. |

R2, R4, R13, R14 and the rest read as on iOS; the floating layer on Mac is the toolbar, the sidebar and popovers.
