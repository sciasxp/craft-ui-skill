# Gates, read for the web

The gates are in [../../references/gates.md](../../references/gates.md); this file reads them in HTML, CSS and component-framework terms, against WCAG 2.2 AA. A gate not listed here reads unchanged. All viewports first; § Desktop browser re-reads the gates that change with a pointer, a keyboard and a wide window.

Project tokens: the project's design system when it has one (CSS custom properties, the Tailwind theme, a component library's theme), else the platform's own values: the `system-ui` font stack, `1rem` and relative units, CSS system colors (`Canvas`, `CanvasText`, `LinkText`, `AccentColor`) and `color-scheme`. Tailwind's default scale (`p-4`, `text-sm`, `slate-700`) is the framework's token set; arbitrary values (`p-[13px]`, `bg-[#1e1e2e]`) are literals.

S below means `profiles/web/scripts/web-scan.sh` has a rule for the gate.

## Every viewport

| Gate | Reading |
|---|---|
| F1 | No hex, `rgb()`, `hsl()`, `oklch()` in a declaration or an inline style outside the token definitions (S); a custom property (`--brand: #6200ee`) or a Sass variable is a token definition, not a literal. |
| F2 | Font sizes in `rem` or `em` from the type scale; a `px` font size ignores the browser's text size setting (S), as does `text-size-adjust: none` (S). No fixed `height` on a text box: `min-height`. The page reads at 200% text (WCAG 1.4.4: the `text` shot) and reflows at 320 CSS px without horizontal scrolling (1.4.10: the `min` shot), with text spacing overridden (1.4.12). |
| F3 | Every target is at least 24 × 24 CSS px, or has 24 px of clear space around it (WCAG 2.5.8); inline links in a sentence are exempt. On touch viewports primary controls take 44 × 44 (2.5.5). `targets.txt` marks controls under 24 px. |
| F4 | Native elements first: `<button>` for actions, `<a href>` for navigation; a click handler on a `div`, `span` or `li` (S) or an `<a>` without `href` (S) fails unless it also has the role, `tabindex="0"` and key handling (and then it is R10). Every `<img>` has `alt`, empty for decoration (S); icon-only buttons carry `aria-label` that names the target; selection and state use `aria-selected`, `aria-pressed`, `aria-expanded`, `aria-current`; headings are real `h1`–`h6` in order. `aria.yml` shows what a screen reader gets. |
| F5 | 4.5:1 body text, 3:1 large text and UI components and focus indicators (WCAG 1.4.3, 1.4.11), in both schemes. Text over imagery has a scrim. `prefers-contrast: more` (the `contrast` shot) and forced colors (the `forced` shot: system colors replace the palette; borders, not backgrounds, mark controls) keep every control visible. |
| F6 | Both schemes through `prefers-color-scheme` and `color-scheme: light dark`; images with a dark variant (`<picture>` with a `prefers-color-scheme` source) where they carry color. |
| F7 | `@media (prefers-reduced-motion: reduce)` gives every non-trivial animation a reduced path: in the file, through a global reset that sets `*` animation and transition durations near zero, through `motion-safe:` / `motion-reduce:` utilities, or a project helper (`REDUCE_MOTION_HELPERS`). Script motion (Framer Motion, GSAP, the Web Animations API) reads `matchMedia('(prefers-reduced-motion: reduce)')` or `useReducedMotion` (S). `motion.txt` lists what still runs with the preference on. |
| F8 | The browser's own bars are the insets on mobile: `100vh` hides content under the address bar, `100dvh` or `100svh` does not (S, with `h-screen`). With `viewport-fit=cover` the page pads with `env(safe-area-inset-*)` (S). Fixed bottom bars sit above the home indicator. |
| F9 | Pinch zoom stays: no `user-scalable=no` or `maximum-scale=1` (S). Back and forward work: every view the user can reach has a URL, and history is not hijacked. A dialog closes with Esc (`<dialog>` does) and returns focus. `beforeunload` only to guard unsaved input (S). |
| F10 | Copy in JSON message catalogs (i18n files) is read by hand too. |
| F11 | Icons from the project's icon set as SVG (inline or a sprite) or an icon font the project ships; no emoji or Unicode glyph as an icon (S). |
| F12 | Also links: they are told from body text by more than color (an underline, WCAG 1.4.1). |
| F14 | On the web the keyboard half holds on every viewport (WCAG 2.1.1, 2.4.3, 2.4.7, 2.4.11), not only on desktop: `outline: none` or `outline-none` without a `:focus-visible` replacement (S), a positive `tabindex` (S), a reveal on `:hover` or `group-hover:` with no `:focus-within` twin (S). |
| F16 | An empty `catch`, `.catch(() => {})` or `.catch(() => null)` on a user action (S). The error shows inline (`aria-describedby` on the field, `aria-invalid`), in a `role="alert"` region, or a dialog; the form keeps what was typed. |
| F17 | Undo (a toast with an Undo action) first; otherwise a confirmation whose button names the verb; the destructive button is styled as such and is not the default focus. |
| R2 | `backdrop-filter`, `backdrop-blur` or `filter: blur()` on content (S); exempt on the sticky header or a floating layer, with a solid fallback in `@supports not (backdrop-filter: blur(1px))` and in forced colors. |
| R3 | A card around a table or list that is already a surface; cards inside cards. |
| R4 | `box-shadow` and `shadow-*` as decoration (S); a zero-offset or colored shadow is a glow (S). |
| R8 | `text-transform: uppercase`, `uppercase`, a positive `letter-spacing` or `tracking-wide*` (S). |
| R9 | A hamburger menu as the only navigation on a desktop viewport; a custom sticky header that re-implements the browser's back; tabs (`role="tablist"`) that navigate pages, or links styled as tabs that do not. |
| R10 | Custom selects, checkboxes, switches, date pickers, dialogs, disclosures or tooltips where `<select>`, `<input type="checkbox">`, `<input type="date">`, `<dialog>`, `<details>` or `popover` fit. When a custom widget is needed, it follows the ARIA Authoring Practices pattern for its role. |
| R12 | A full-page spinner where a skeleton fits; `aria-busy` on the region that loads. |
| R13 | `animation: … infinite`, `animate-ping`, `animate-pulse`, `animate-bounce`, `repeat: Infinity` (S); a spinner that conveys loading is exempt. |
| R15 | `border-left` or `border-inline-start` of 2 to 6 px, or `border-l-2`, `border-l-4` (S). |
| R16 | Weights 100 to 300 on UI text (S). The `system-ui` stack is the platform's own face; Inter or Roboto loaded as the brand face is the reflex (S). |
| R17 | `px` and `rem` literals in `padding`, `margin`, `gap` and `border-radius`, numbers in inline style objects, arbitrary Tailwind values; reported once per file (S). Tokens: custom properties or the framework's scale. |
| R18 | Also the `<title>`, the meta description and the hero heading. |
| R19 | Wide viewports change the structure: `@media` or container queries add columns, a side navigation, a detail pane; a single mobile column stretched across 1440 px fails. |
| R20 | `color-scheme: dark` alone, a hard-coded `class="dark"` or `data-theme` on `<html>`, a single-scheme `<meta name="color-scheme">` (S), without a user toggle behind it. |
| R23 | `max-width: 65ch` to `75ch` (or a token) on running text; paragraphs `text-align: start`. |
| R24 | Right-click, double-click, long-press, swipe or drag actions with no menu or visible control for the same action in the file (S). |
| R26 | Reload keeps place: the URL carries the view, filters and selection; drafts survive a reload (`localStorage`, the server); the scroll position returns on back. |
| C1 | `font-variant-numeric: tabular-nums` on changing numbers. |
| C6 | `autocomplete` tokens on every personal-data field (WCAG 1.3.5), `inputmode` and `type` for the right keyboard, `enterkeyhint`, a visible `<label>` per field, and the focused field scrolled into view (`scroll-margin`). |
| C7 | `:hover` and `:active` states on custom controls, inside `@media (hover: hover)` so touch does not stick. |
| C8 | Placeholders and images reserve their size (`width` / `height` or `aspect-ratio`): no layout shift (CLS). |
| C14 | A `transition` on the properties that change; `@starting-style` for an element that enters; `document.startViewTransition()` for a same-document view change, with the plain update as the fallback where it is missing. Move with `transform` and `opacity`, which the browser runs off the main thread; an animation to or from `height: auto` needs a fallback, since `interpolate-size` is not Baseline. |
| C15 | The `motion` rows of `tokens.tsv`: durations and easings as custom properties, at most three durations and two easings; a literal `transition` or `animation` time is a deviation. |
| C16 | No `pointer-events: none` held for the length of a transition; script-driven motion that follows the pointer updates on the pointer's events and can be interrupted. |

## Desktop browser

Applies when the site ships to desktop browsers: almost always. There is no app menu bar and no window chrome to draw: those halves of F13 and R22 are n/a, and window size is the viewport.

| Gate | On a desktop browser |
|---|---|
| F3 | 24 × 24 CSS px stays the floor (WCAG 2.5.8). |
| F13 | The command surface is keyboard shortcuts, listed in a help dialog (`?`) or a command menu (Cmd/Ctrl-K), with `aria-keyshortcuts` on the controls. No shortcut takes a browser one (Ctrl/Cmd + T, W, N, Q, L, R, Tab) and `accesskey` is not used (S). Single-key shortcuts can be turned off or remapped (WCAG 2.1.4). |
| F14 | A skip link to the main content; focus moves in reading order; modals trap focus and return it on close; the focus indicator has 3:1 contrast and is not hidden under a sticky header (2.4.11). `focus.txt` is the evidence. |
| F15 | The layout holds from 320 px (the `min` shot) to 1920 px (`wide`) and at 200% and 400% zoom; a reload keeps the view (R26). Saved window size and position are n/a. |
| R21 | A bottom tab bar, full-screen modals, touch-sized rows or a single narrow column centered in a wide viewport. |
| R22 | n/a for a page in a browser tab. For an installed PWA with `display_override: ["window-controls-overlay"]`, the title bar area holds only what the platform allows and stays draggable (`app-region: drag`). |
| C10 | Right-click opens the same actions as the row's menu button where the app replaces the browser's menu; drag and drop of the content with a keyboard alternative. |
| C11 | Icon buttons in the toolbar carry a tooltip and an `aria-label`; search sits where users look (top of the page or the sidebar), reachable with `/` or Cmd/Ctrl-K. |
