# Gates

The one list of what Craft UI holds a screen to, in terms that hold on any platform. Each gate has an ID, a tier and a class. The active profile's `gates.md` reads every gate in its platform's terms (sizes, APIs, settings, the system controls) and may mark a gate n/a there: read both, the profile's reading decides.

**Tiers**

- **Floor** (`F`): never waived. Correctness, access, honesty. A screen with an open Floor gate does not ship.
- **Reflex** (`R`): a default a model falls into. Fix it, or waive it in the hand-off with a reason about this screen (one that names something on it; "design choice" is not a reason). Every waiver is logged in the project's `DESIGN.md` § Waivers (SKILL.md step 7). When one gate reaches three rows there, it is a house style: propose to the user to state it in the design rules as an exemption of that gate, and stop waiving it screen by screen.
- **Finish** (`C`): craft detail. Reported and answered, never blocking.

**Classes**: **S** the profile's scanner nominates candidates (still judged), **V** visual: needs the rendered screen, **J** judged from code and reading. A class is not a tier: R7 is a Reflex gate of class J. A gate is S only where the profile's scanner has a rule for it; the profile's reading says so. `scripts/v-gates.sh` reads the Class column of these tables: keep every gate row's last cell a class (`S`, `J`, `V`, comma-separated) and run it after editing a table.

**Sections**: § Floor, § Reflex and § Finish (`core`) hold on every platform. § Large screen (`large`) adds gates for tablets, foldables, wide windows and desktop viewports; § Desktop (`desktop`) adds gates for a pointer-and-keyboard window. Each profile's `## Platforms` table names the sections each of its platforms takes: a phone takes `core`, an iPad or Android tablet `core large`, a Mac `core large desktop`. IDs are numbered across sections: the numbers missing from the `core` tables (F13 to F15, R19, R21 to R23, C7, C10, C11) are in § Large screen and § Desktop.

"Project tokens" means the project's design system when it has one, else the platform's semantic values, as the profile's `## Tokens` names them.

## Floor

| ID | Gate | Class |
|---|---|---|
| F1 | Every color and font in a view comes from project tokens. No literal color or font outside the token definitions. | S |
| F2 | Text scales with the user's text size setting: no size that ignores it, no fixed-height box caging text; the screen reads at the largest setting (wrap, scroll or reflow, never clip). | S, V |
| F3 | Every control is large enough to hit, at the platform's minimum target, with clearance from its neighbors. | J, V |
| F4 | Screen readers: icon-only controls carry a label that names the target ("Delete Chapter 3"); decorative images are hidden; selection is exposed as state; actions live on real buttons, not on tap handlers attached to plain views, unless the tap location matters. | S, J |
| F5 | Contrast: body text 4.5:1, large text and meaningful icons 3:1, in light and dark. Text over imagery, blur or translucency stays legible with the platform's reduce-transparency and high-contrast settings: give it a legibility layer, not hope. A disabled control's text is exempt (WCAG 1.4.3 exempts inactive components; R25 still asks for its reason). Text the platform draws in its own style, which the app has not recolored (a system search field's placeholder, the pressed state of a system control: the opacity iOS dims it by under the finger, the ripple or state layer of Material), is noted as the platform's, not failed; once the app sets its color, opacity or background, or a pressed style of its own, F5 applies. | V |
| F6 | Both appearances are designed: every custom color and image has a dark variant, and the dark screen was looked at. | V |
| F7 | Reduce Motion: every non-trivial animation (slides, parallax, scale, loops) has a reduced path, usually a crossfade. Motion is never the only carrier of information: what it says is also in text, a symbol or a haptic. | S, J |
| F8 | Safe areas: controls and text sit inside the system insets (cutouts, status and navigation bars, rounded corners, the keyboard, window chrome); only backgrounds and media bleed. | S, V |
| F9 | System navigation stays alive: back (gesture, button or key), dismissing a sheet or dialog, going home, zoom where the platform offers it. Guard only when unsaved data would be lost. | S, J |
| F10 | Honest content: no invented metrics, ratings, testimonials or user counts; no lorem ipsum, "Item 1", "Title" or "Description" placeholder copy in shipped UI. | S, J |
| F11 | Icons come from the platform's symbol set or project assets and exist on the oldest supported system; no emoji or Unicode glyph as an icon. | S |
| F12 | State is never carried by color alone: pair it with a symbol, text, or shape change. | J |
| F16 | No silent failure: an operation that can fail tells the user what failed and how to recover (inline, in its row, or a dialog) and keeps what they typed. An empty catch, or a dropped error on a user action, fails. | S, J |
| F17 | Destructive actions are reversible or guarded: undo where the platform offers it, otherwise a confirmation whose button names the verb; the control is marked destructive the platform's way. | S, J |

## Reflex

| ID | Gate | Exempt when | Class |
|---|---|---|---|
| R1 | Decorative gradients, above all purple to blue or indigo to pink. | The gradient comes from the content (artwork colors) or is a defined brand token. | S |
| R2 | Glass, blur or translucent material on content: list rows, cards, text blocks, material on material. | It is the floating layer itself: a bar, a toolbar, a floating control, a sheet. | S |
| R3 | Card wrapping: a card per element, a card inside a card, a card around a list or form that is already a surface. | One card holds one real group the user acts on as a unit. | S, J |
| R4 | Shadows as decoration, colored glow halos, zero-offset blurs. | The shadow separates a floating layer from content. | S |
| R5 | Tutorial layout: a plain list of text rows where the content has a visual shape (covers, photos, progress, time). | The surface really is settings-shaped. | J |
| R6 | A grid of same-size icon + heading + text tiles as the screen structure; symmetric three-up feature rows. | The items are true peers the user picks among. | J |
| R7 | Hero-metric template: one big number, small label, row of stats, accent, where the number is not what the user came for. | The number is the task (balance, timer, score). | J |
| R8 | A small label above a heading (eyebrow), tracked capitals or all-caps section labels beyond the platform's own list headers. | Never on new work; legacy screens only with a waiver. | S, J |
| R9 | Reinvented navigation: custom top bars, tab bars or back buttons, hamburger drawers where the platform has a better pattern, tabs that perform actions, more than five tabs, hidden bars on a hierarchy. | Experience mode (reader, camera, player) where chrome recedes and returns on tap. | S, J |
| R10 | Reinvented controls: custom toggles, pickers, segmented controls, steppers, dialogs or menus where a system control fits. | The control does something no system control can. | J |
| R11 | Modal reflex: a sheet or dialog where inline works; dialogs without verb buttons; confirmation for a non-destructive action; more than one sheet deep. | The task needs protected focus or guards data. | J |
| R12 | Lazy states: a full-screen spinner where a placeholder or skeleton of the layout fits; an empty state that says only "nothing here" instead of the next action. | Loading under 300 ms. | J |
| R13 | Decorative motion: an endless loop that conveys no state, floating elements, the same entrance on every element, feedback animations longer than about 0.5 s. | The loop is a progress or live indicator. | S, J |
| R14 | Accent sprawl: the accent on non-interactive decoration, more than one prominent accented action per bar or screen. | The project's theme defines a second accent role. | J |
| R15 | Side-border accent bars (2 to 6 px or pt) on rows, cards or callouts. | A timeline or a diff where the bar is data. | S |
| R16 | Type reflexes: Ultralight, Thin or Light weight for UI text; a display face on labels, buttons or data; more than one brand face; Inter or Roboto as a brand face where they are not the platform's own. | The project's type tokens define it. | S, J |
| R17 | Spacing and radius literals in views; nested rounded shapes whose radii are not concentric (inner radius = outer radius - inset). | The project has no spacing scale and the value is consistent screen-wide. | S, J |
| R18 | Filler copy: "Welcome!", "Get Started", "Seamless", "Powerful", buzzwords; a heading a competitor could ship unchanged. | Copy the user supplied verbatim. | S, J |
| R20 | Appearance lock: the screen or app forces light or dark without a stated reason. | Experience mode media screens. | S |
| R24 | Gesture-only actions: an action reachable only by swipe, long-press, a custom gesture or hover. | The same action is also a visible control or a menu item. | S, J |
| R25 | Silent actions: a result the user cannot see at once, an operation over about a second without progress, a disabled control whose reason is not on screen. | The result is the screen the action opens. | J, V |
| R26 | Lost place: leaving and coming back (background, another tab, a sheet, relaunch, reload) loses a draft, the scroll position or the selection. | The content is ephemeral by design (a search cleared on purpose). | J |

## Finish

| ID | Check | Class |
|---|---|---|
| C1 | Changing numbers animate as numbers and use tabular (monospaced) digits. | J |
| C2 | Icons are sized with the text beside them and match its weight. | J, V |
| C3 | Haptics mark significant outcomes (success, error, a completed drag) where the device has them; none doubled on system controls that already give them. | J |
| C4 | Spacing rhythm: tight inside a group, generous between groups, more space above a heading than below it. | J, V |
| C5 | Truncation is decided: line limits where they serve, and a 30% longer translation still fits. | V |
| C6 | Keyboard input: the focused field is never hidden, the return key names the action, focus moves to the next field, and each field declares its content type so autofill and the right keyboard appear. | J |
| C8 | The loading placeholder has the shape of the loaded screen, so nothing jumps. | V |
| C9 | Copy: controls name their action; errors name the cause and the recovery. The fact the user needs comes in the first words of a paragraph, not at the end. In Persuade, the heading says what the user gets, not what the feature is. | J |
| C12 | Hierarchy matches importance: rank the screen's elements by importance (the primary action first), then by visual weight on the `glance` downscale; the top three agree. When two elements compete, change one lever on the lesser one: size, weight, color, contrast, position or space around it. | V |
| C13 | Edges align: text, icons, separators and controls that sit on the same column share one leading edge (and one trailing edge where they end together); a 1 to 4 px miss reads as sloppy. Judge on the rendered `light` capture, not the code. | V |
| C14 | Continuity: what appears, disappears, moves or resizes on a state change (a row inserted or removed, a disclosure, an error that pushes the layout, a list to a detail with a cover still on screen) does not jump: a transition of about 300 ms at most, the exit shorter than the entry. Not asked where the system already animates it, or for a moment the user meets many times a day (references/motion.md § 3). | J |
| C15 | Motion as a system: durations and curves come from tokens, at most three durations and two curves; a frequent interaction has no motion or about 150 ms at most. | J |
| C16 | Motion never blocks: the next action works while it plays; motion that follows a gesture tracks the finger and can be redirected. | J |

## Large screen

Applies when the screen ships on a tablet, a foldable, a wide window or a desktop viewport.

| ID | Gate | Exempt when | Class |
|---|---|---|---|
| R19 | A stretched phone layout on a large screen: the window size class should change the structure (a list and detail side by side, more columns, popovers or menus instead of full-screen sheets). | Phone-only target. | V |
| R23 | Unbounded line length: running text (paragraphs of three lines or more) goes past about 75 characters per line on the widest capture. Cap its width with a token, and keep paragraphs start-aligned, not centered. | The user sets the width (a reader with its own margin setting). | V |
| C7 | Pointer: custom controls show hover and pressed states when a pointer is present. | J |

## Desktop

Applies when the screen ships in a pointer-and-keyboard window (a Mac app, a desktop browser, an Android or ChromeOS desktop window). The profile reads each gate for its own window model and marks the ones its platform has no equivalent for.

**Floor**

| ID | Gate | Class |
|---|---|---|
| F13 | Commands are discoverable: every command the screen offers is also reachable from the platform's command surface (the menu bar, a keyboard shortcut list, a command menu) with the standard shortcut when one exists; no custom shortcut collides with a system or browser one. | S, J |
| F14 | Keyboard and pointer are both complete: every action works without a pointer; focus follows reading order, is visible and is never removed; nothing is revealed or reachable only on hover. | S, J, V |
| F15 | The window resizes between a stated minimum and a large size without clipping, dead space or overlap; size, position and selection survive a relaunch or reload where the platform keeps them. | V, J |

**Reflex**

| ID | Gate | Exempt when | Class |
|---|---|---|---|
| R21 | A phone layout in a desktop window: bottom tab bar, full-screen modals, a single column stretched across a wide window, touch-sized rows and spacing, push navigation where a sidebar, inspector or second column fits. | Experience mode, where the content fills the window and the chrome returns on hover. | S, J, V |
| R22 | Reinvented window chrome: hand-drawn title bars or window buttons, a toolbar built as a plain view instead of the platform's toolbar, settings drawn inside the main window where the platform has its own place for them. | Experience mode (reader, player, canvas) where the chrome recedes and returns on demand. | S, J |

**Finish**

| ID | Check | Class |
|---|---|---|
| C10 | Rows and items have a context menu with the same actions as the toolbar; double-click (or Enter) opens; files, images and text drag in and out where they are the content. | J |
| C11 | The toolbar holds the primary actions with labels and tooltips; search sits where the platform puts it; rare or destructive actions live in menus. | J |
