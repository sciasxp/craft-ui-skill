# Gates, read for Android

The gates are in [../../references/gates.md](../../references/gates.md); this file reads them in Jetpack Compose and Material 3 terms. A gate not listed here reads unchanged. Phones, tablets and foldables first; § Desktop window re-reads the gates that change in a resizable window (desktop windowing on a tablet, ChromeOS).

Project tokens: the project's theme (a `ui/theme` or `designsystem` module: its `ColorScheme`, `Typography`, `Shapes` and spacing object) when it has one, else `MaterialTheme.colorScheme.*`, `MaterialTheme.typography.*` and `MaterialTheme.shapes.*`.

S below means `profiles/android/scripts/compose-scan.sh` has a rule for the gate.

## Phone, tablet and foldable

| Gate | Reading |
|---|---|
| F1 | No `Color(0x…)`, `Color(r, g, b)`, `Color.Red` and the other named colors, or `parseColor` outside the theme (S). No `fontSize = N.sp` or `FontFamily(Font(…))` in a screen: text takes a `MaterialTheme.typography` style (S). `Color.Transparent` and `Color.Unspecified` are not literals. |
| F2 | Text sizes are `sp` from the type scale; a size in `dp` (`18.dp.toSp()`, a `Density` with `fontScale = 1f`) ignores the font scale and fails (S). No `height(N.dp)` caging text: `heightIn(min = …)`. The screen reads at the largest font scale the release offers (200% from Android 14, non-linear; 130% before): the `text` shot. |
| F3 | Every touch target is at least 48 × 48 dp, with about 8 dp between targets. Material components reserve it through `minimumInteractiveComponentSize`; a custom `clickable` needs `Modifier.minimumInteractiveComponentSize()` or a 48 dp size. `tree.txt` marks clickable nodes under 48 dp. |
| F4 | TalkBack: an icon-only control carries `contentDescription` that names the target ("Delete Chapter 3"); `contentDescription = null` on the icon of an `IconButton` or FAB fails (S); `null` is right for a decorative image or an icon beside its own text. A tap on a plain composable uses `clickable(role = Role.Button, onClickLabel = …)` or a real `Button`; `Modifier.clickable` without a role and `detectTapGestures` are candidates (S). Selection uses `selectable`, `toggleable` or `semantics { selected = … }`; a row reads as one item with `semantics(mergeDescendants = true)`; headings carry `semantics { heading() }`. |
| F5 | Text over imagery gets a scrim or a surface container, legible with High contrast text on (the `contrast` shot; "Outline text" from Android 16). The ripple and state layer a Material component draws on press are the platform's; a custom `indication` is held to F5. |
| F6 | A `darkColorScheme` the project designed, or `dynamicDarkColorScheme` with a designed fallback below API 31; every drawable and color resource has its `-night` variant. |
| F7 | Compose animation APIs (`animate*AsState`, `AnimatedVisibility`, `AnimatedContent`, transitions, `Animatable`, `infiniteRepeatable`) follow the system animator duration scale since Compose 1.2: Remove animations sets it to 0 and they jump to their end through `MotionDurationScale`. Class J here, no scanner rule: check the Compose version, then look for motion the scale does not reach (a hand-rolled `withFrameNanos` or `while (true) { delay(…) }` loop driving state, `basicMarquee`, video, an old Lottie) and give it its own reduced path read from `Settings.Global.ANIMATOR_DURATION_SCALE`. A jump is a reduced path; where the motion explains a change (a shared element), a crossfade is a better one. |
| F8 | `enableEdgeToEdge()` in the activity (enforced from target SDK 35 on Android 15); the `Scaffold`'s inner padding is applied; content uses `WindowInsets.safeDrawing` (status and navigation bars, display cutout) and `imePadding()` for the keyboard. Zeroing insets (`contentWindowInsets = WindowInsets(0, 0, 0, 0)`) without adding them back lower down fails; only backgrounds and media draw behind the bars. |
| F9 | System back (the gesture, and predictive back: `android:enableOnBackInvokedCallback="true"`, on by default from target SDK 36) pops one level. `BackHandler` or `PredictiveBackHandler` only to guard an unsaved draft, enabled only while it is dirty (`BackHandler(enabled = isDirty)`), never to swallow back (S). `override fun onBackPressed` is not called with predictive back (S). A dialog or `ModalBottomSheet` dismisses with back and a tap outside; `dismissOnBackPress = false` or `dismissOnClickOutside = false` only when data would be lost (S). |
| F10 | Strings in `strings.xml` are not scanned: read them for placeholders too. |
| F11 | Material Symbols, as vector drawables (`painterResource(R.drawable.…)`) or `Icons.*`, or project assets; no emoji or Unicode glyph as an icon (S). Bundled vectors exist on every API level: the "oldest supported system" half is n/a. |
| F16 | An empty `catch` (a comment inside does not count), or `runCatching { … }.getOrNull()` on a user action, fails (S). The failure shows as a `Snackbar` with an action, an inline error (`supportingText`, `isError`), or an `AlertDialog`; the input survives (`rememberSaveable`, `SavedStateHandle`). |
| F17 | Undo first: a `Snackbar` with an "Undo" action. Otherwise an `AlertDialog` whose confirm button names the verb ("Delete chapter"); the destructive button takes `MaterialTheme.colorScheme.error`. |
| R2 | `Modifier.blur` or a `BlurEffect` on content (S). Material 3 separates layers with tonal surfaces, not blur; `Modifier.blur` is a no-op below API 31, so it is never the only legibility layer. |
| R3 | A `Card` around a `LazyColumn` of `ListItem`s, or a `Card` per row of a list that is already a surface. |
| R4 | `Modifier.shadow` as decoration (S), above all with `ambientColor` or `spotColor` (a colored glow, S). Elevation in Material 3 is tonal (`surfaceContainerLow` … `High`, `tonalElevation`); a shadow belongs to a floating layer (a FAB, a menu, a dragged item). |
| R8 | `.uppercase()` on a label, or a positive `letterSpacing` outside the type scale (S). Material 3 sets buttons and labels in sentence case. |
| R9 | Navigation is `NavigationBar` (3 to 5 destinations) on compact widths, `NavigationRail` on medium, a permanent drawer or rail on expanded, or `NavigationSuiteScaffold` choosing for you; a hamburger `ModalNavigationDrawer` as the primary navigation where a bar fits is the reflex (S). A custom `Row` where `TopAppBar` fits; hiding the system bars on a hierarchy. |
| R10 | Custom toggles, pickers, segmented controls, steppers, dialogs or menus where `Switch`, `Checkbox`, `RadioButton`, `SegmentedButton`, `Slider`, `DatePicker`, `ExposedDropdownMenuBox`, `AlertDialog`, `DropdownMenu` or `ModalBottomSheet` fit. |
| R13 | `infiniteRepeatable` that conveys no state (S); a progress or live indicator is exempt. |
| R15 | A painted `width(2–6.dp)` shape or a 2–6 dp `VerticalDivider` beside a row or card (S); a `Spacer` of that width is a gap, not a bar. |
| R16 | `FontWeight.Thin`, `ExtraLight` or `Light` on UI text (S). Roboto (and Roboto Flex) is the platform's own face, not the reflex; Inter as the brand face is (S). |
| R17 | `dp` literals in `padding`, `Arrangement.spacedBy`, `PaddingValues`, `Spacer` sizes and `RoundedCornerShape`; reported once per file (count and distinct values) (S). Radii come from `MaterialTheme.shapes`. |
| R19 | Tablet or foldable when it ships: the window size class (`currentWindowAdaptiveInfo().windowSizeClass`, or `calculateWindowSizeClass`) changes the structure: `ListDetailPaneScaffold`, `SupportingPaneScaffold`, `NavigationSuiteScaffold`, more grid columns; a foldable's posture (`WindowInfoTracker`, `FoldingFeature`) keeps content off the hinge. An orientation lock is ignored on large screens from target SDK 36 and is no answer. |
| R20 | `darkTheme = true` or `false` passed to the theme, or `setDefaultNightMode(MODE_NIGHT_YES or NO)` without a user setting behind it (S). |
| R23 | Cap running text with `widthIn(max = <token>)`; keep paragraphs `TextAlign.Start`. |
| R24 | `combinedClickable(onLongClick = …)`, `SwipeToDismissBox` or a drag action with no visible twin: an overflow `DropdownMenu` item or a button with the same action (S, when the file has no `DropdownMenu`). TalkBack custom actions (`semantics { customActions = … }`) make it reachable but not visible: still a candidate. |
| R26 | A configuration change (rotation, fold, resize, dark mode, font scale) recreates the activity: state lives in `rememberSaveable` or a `ViewModel` and survives it; process death keeps what `SavedStateHandle` holds. The shots change dark mode and font scale: a screen that comes back reset in `dark` or `text` fails R26. |
| C1 | Changing numbers: `AnimatedContent` with a vertical slide per digit, and tabular figures (`fontFeatureSettings = "tnum"`). |
| C2 | Icons sit at 24 dp beside body text (18 dp beside a small label) and match its weight (Material Symbols' weight axis). |
| C3 | `LocalHapticFeedback.current.performHapticFeedback(…)` on significant outcomes (`Confirm`, `Reject` from Compose 1.8); none doubled on components that already give it. |
| C6 | `KeyboardOptions(imeAction = ImeAction.Next or Done, keyboardType = …)`, `KeyboardActions` moving focus with `FocusManager`, autofill through `semantics { contentType = … }` (Compose 1.8+), `imePadding()` so the field stays visible. |
| C7 | Material components show hover, focus and pressed state layers; a custom `clickable` keeps an `indication`, and `pointerHoverIcon` where the pointer changes meaning. |
| C14 | `AnimatedVisibility` for appear and disappear, `AnimatedContent` for a value or state swap, `Modifier.animateContentSize()` for a resize, `Modifier.animateItem()` in lazy lists (each item with a `key`), `SharedTransitionLayout` with `sharedElement` or `sharedBounds` for a list to a detail with a visible cover. |
| C15 | The `motion` rows of `tokens.tsv`: `MaterialTheme.motionScheme` or the project's specs; at most three durations and two curves, a `tween(durationMillis = …)` literal counting as a deviation and `spring()` as one more curve. |
| C16 | No input swallowed while an animation runs (no `pointerInput` that consumes events until it ends); back is predictive where the app has migrated (on by default from Android 15), so the back gesture's own motion follows the finger. |

## Desktop window

Applies when the app runs in a resizable window with a keyboard and a pointer: desktop windowing on a tablet (Android 15+), ChromeOS, or an external display. Android has no menu bar and no separate settings window: those halves of F13 and R22 are n/a.

| Gate | In a desktop window |
|---|---|
| F3 | 48 dp stays: the same build serves touch. |
| F9 | Esc and Back both go back; a dialog closes with Esc. |
| F13 | The command surface is keyboard shortcuts (`Modifier.onKeyEvent` or `onPreviewKeyEvent`: Ctrl+N, Ctrl+F, Ctrl+Z, Ctrl+Enter) listed in the Keyboard Shortcuts Helper (`onProvideKeyboardShortcuts`, Meta+/), and the top app bar's actions and overflow menu. No shortcut collides with a system one. The menu-bar half is n/a. |
| F14 | Tab and the arrow keys reach every control in reading order (`focusable`, `focusProperties`, `FocusRequester` for the first field); the focus indicator stays visible; nothing exists only on hover (`hoverable` reveals no action that has no other way in). `focus.txt` from verify.md is the evidence. |
| F15 | The activity is resizable (the default from target SDK 24; restrictions are ignored on large screens from target SDK 36), declares a minimum size when it needs one (`<layout android:minWidth android:minHeight>`), and keeps its state across the resize (R26). |
| R21 | A bottom `NavigationBar`, full-screen dialogs (`usePlatformDefaultWidth = false`), a single stretched column or a `requestedOrientation` lock in an expanded window. |
| R22 | Drawing into the caption bar (`WindowInsets.captionBar`, a transparent caption background) with hand-made window buttons; a toolbar built as a `Row` instead of `TopAppBar`. The settings-window half is n/a: Android settings are a screen of the app. |
| C3 | n/a where the device has no vibrator (ChromeOS, most desktop setups). |
| C10 | Right-click opens the same actions as the long-press and the overflow menu (a `DropdownMenu` on the secondary button); drag and drop of the content with `dragAndDropSource` and `dragAndDropTarget`. |
| C11 | Icon buttons in the top app bar carry a tooltip (`TooltipBox` with `PlainTooltip`); search is `SearchBar` or `DockedSearchBar`. |

R2, R4, R13 and the rest read as on the phone.
