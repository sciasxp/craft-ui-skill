# Profile: web

Pages and web apps in HTML and CSS, plain or through React, Vue, Svelte, Angular, Solid or Astro, judged against WCAG 2.2 AA and the gates. The scanner reads CSS, SCSS, Less, HTML, JSX, TSX, JS, TS, Vue, Svelte and Astro files; the captures come from headless Chromium through Playwright.

## Detect

`package.json` with a UI framework among its dependencies (`react`, `vue`, `svelte`, `@angular/core`, `solid-js`, `astro`, `next`, `nuxt`), or plain `*.html` with CSS. A React Native, Flutter web, Electron or Tauri app runs as `generic` for its native shell, and this profile for the web content it renders only when that content is a page. E-mail templates and canvas or WebGL scenes are out of scope.

## Platforms

Read `package.json` once: the framework, the CSS approach (Tailwind and its version, CSS modules, a CSS-in-JS library, a component library), the `dev`, `build` and `preview` scripts, and `browserslist`. Then look for responsive layouts:

```bash
grep -rnoE '@media[^{]*(min|max)-width[^{]*|@container[^{]*' --include='*.css' --include='*.scss' --include='*.vue' --include='*.svelte' . | grep -v node_modules | head -20
grep -rlE '\b(sm|md|lg|xl|2xl):' --include='*.tsx' --include='*.jsx' --include='*.vue' --include='*.svelte' --include='*.html' . | grep -v node_modules | head -5
```

| Platform | Ships when | Gate sections | Sweep | Capture |
|---|---|---|---|---|
| Mobile browser | a viewport meta with `width=device-width` (any public page) | `core` | `web-scan.sh` | verify.md, `VIEWPORT=mobile` |
| Tablet and wide viewport | layouts at 768 px and up (media or container queries, `md:` and wider utilities) | `core large` | same run | verify.md, `VIEWPORT=tablet` (the `large` shot) |
| Desktop browser | always, unless the project states it is mobile-only (a PWA for phones) | `core large desktop` | same run | verify.md, `VIEWPORT=desktop` with `min`, `wide`, `focus` |

On the web the keyboard half of F14 holds on every viewport (gates.md). A page without any media query that ships to desktop is an R19 and R21 finding, not a reason to skip the desktop captures.

## Project rules

- **Commands**: from `CLAUDE.md` / `AGENTS.md`; otherwise the `package.json` scripts with the lockfile's package manager (`pnpm`, `yarn`, `bun` or `npm`): `dev` for the server the captures load, `build` and `preview` for a production check, `lint` and `test`.
- **Design rules**: `DESIGN.md`, the design sections of `AGENTS.md` / `CLAUDE.md`, a project design-review skill, Storybook stories as the components' reference, lint rules (`stylelint` on literals, `eslint-plugin-jsx-a11y`, `eslint-plugin-vuejs-accessibility`).

## Tokens

The project's design system when it has one: CSS custom properties on `:root` (a `tokens.css`, `variables.css`, a `tokens` folder), the Tailwind theme (`tailwind.config.*`, or `@theme` in the CSS with Tailwind 4), a component library's theme (MUI, Chakra, Mantine, shadcn's CSS variables), Sass variables. Else the platform: the `system-ui` font stack at `1rem`, relative units, CSS system colors (`Canvas`, `CanvasText`, `LinkText`, `AccentColor`) with `color-scheme: light dark`. Tailwind's default scale counts as tokens; arbitrary values do not. Never replace a project token with a framework default to pass a gate.

## Identity

For the `identity` verb ([IDENTITY.md](../../IDENTITY.md)):

```bash
<profile-dir>/scripts/tokens.sh <path ...> > <run>/tokens.tsv
```

It reads the definitions where they live (CSS custom properties on `:root` and their dark redefinitions, Sass variables, `tailwind.config.*` theme keys, Tailwind 4 `@theme`), counts their uses (`var(--x)`, the utility classes of a theme key), and lists Tailwind's default scale and CSS system colors as `system`, every raw value elsewhere as `literal`. Screens come from file-based routes (`pages/`, `app/**/page.*`, `src/routes/**/+page.svelte`), `<Route path>` and router configs with `path:`, and plain `.html` pages. Not read: CSS-in-JS theme objects (MUI, Chakra, styled-components themes), values built at runtime, copy in i18n catalogs (read the voice from the captures' ARIA snapshots). Captures: `web-shots.mjs` with `SHOTS="light dark a11y"` per screen, on each viewport that ships.

## Motion

For the `motion` verb ([MOTION.md](../../MOTION.md)).

- **Tokens**: the `motion` rows of `tokens.sh` (`--duration-*` and `--ease-*` custom properties, Tailwind `duration-*` and `ease-*` as `system`, a literal `transition` or `animation` time as `literal`).
- **APIs** (MDN, web.dev, Chrome): `transition`; `@starting-style` for an element that enters (Baseline 2024); `document.startViewTransition()` for a same-document view change (Chrome 111; keep the plain update as the fallback); `animation-timeline` for scroll-linked motion (Baseline 2026, newly available); `interpolate-size` has limited availability, so an animation to or from `auto` needs a fallback. Move with `transform` and `opacity` (web.dev: the compositor runs them off the main thread).
- **Reduced path**: `@media (prefers-reduced-motion: reduce)` (gates.md F7); a crossfade or a cut. Playwright's `reducedMotion: "reduce"` is what the `motion` shot sets.
- **Evidence**: the `motion` shot lists the animations still running under reduced motion; `document.getAnimations()` gives each running animation's duration and easing. The `film` and `film-reduced` shots record one interaction and log the animations it ran (verify.md). Not reachable from the shell: frame rate on a real device.

## Direction

- **Reference sites**: GOV.UK for forms and transactional content, Stripe's and MDN's documentation for docs, Linear for an app's list and detail, GitHub for tables of items and their detail, Are.na or Unsplash for a grid of media, the Guardian for long reading.
- **The page a prompt gets without trying**: a purple-to-blue gradient hero with a centered "Supercharge your workflow" headline and two buttons; Inter everywhere; a sticky glass navbar (`backdrop-blur`); three feature cards with an icon, a heading and two lines each; `rounded-2xl` cards with `shadow-lg`; gradient text; testimonials with avatars and five stars; a three-tier pricing row with a "Most popular" badge; dark mode as near-black with purple glows. In an app: a sidebar, a row of four KPI cards, one chart and a table, the same on every product.
- **Type and color**: the `system-ui` stack, or one face the project chose with intent; body at `1rem` or larger with a 1.5 line height and a 60–75ch measure; one accent with a job (links, the primary action, selection), neutral surfaces, a dark scheme designed on its own.
- **Structure per viewport**: mobile one column with navigation at the top (or a bottom bar for an app with 3 to 5 sections); tablet two columns where the content has a list and a detail; desktop a persistent side or top navigation, more columns, content capped at a readable width.

## Build

Hand API detail to the framework's specialist skill when one is installed; driving a browser by hand to a browser skill (Claude in Chrome, the built-in browser) or Playwright. Native elements first: `<button>`, `<a href>`, `<dialog>`, `<details>`, `popover`, `<select>`, form inputs with their types; a custom widget only where none fits, built to the ARIA Authoring Practices pattern for its role and styled from tokens.

## Sweep

```bash
<profile-dir>/scripts/web-scan.sh <path ...>    # one run covers every viewport: the same sources ship on all
```

The scanner skips `node_modules`, build output (`dist`, `build`, `out`, `.next`, `.nuxt`, `.svelte-kit`, `.output`), stories, tests, `*.d.ts`, `*.min.*`, `*.config.*`, and folders named `tokens`, `theme`, `themes`, `design-system` or `designsystem`. A CSS custom property or Sass variable definition is a token and never a literal. A `prefers-reduced-motion` block that resets `*` anywhere in the scan covers CSS animation for F7 (the scanner says so); script motion is still listed. R17 is reported once per file. Other environment: `REDUCE_MOTION_HELPERS="a:b"` (project hooks or classes that handle reduced motion), `SCAN_EXCLUDE="a:b"` (extra path substrings). Not scanned: copy in i18n JSON catalogs (F10, R18) and markup built from strings at runtime.

## Verify

[verify.md](verify.md). Shot names there: `text` is the browser font size at 200%, `min` the 320 px reflow width, `large` the tablet viewport, `forced` forced colors (an extra beside `contrast`), `motion` the animations that still run with reduced motion on. The page is loaded from the project's dev or preview server; a screen behind clicks or a login is reached with `SETUP` and `STORAGE_STATE`.

## Accessibility evidence

- `<screen>-aria.yml` (the `a11y` shot, Playwright's ARIA snapshot): the accessibility tree as roles, names, heading levels and states (`[checked]`, `[expanded]`, `[selected]`, `[disabled]`), in DOM order. A control with no name shows as a bare role (`- button`): F4. A heading level that skips is a finding.
- `<screen>-targets.txt`: one row per control, `role|name|W x H css px`. `<24px` is a WCAG 2.5.8 candidate (the 24 px spacing exception is judged on the capture); `inline` marks links in running text, which are exempt.
- `<screen>-focus.txt` (the `focus` shot): one row per Tab stop, `role|name|indicator`. `no outline or shadow` may still be a visible indicator (a background or border change): check it on a capture before calling it a failure. A row marked `same as before` is a trap; `(body: …)` means focus left the page.
- `<screen>-motion.txt` (the `motion` shot): the animations still running under `prefers-reduced-motion: reduce`. An infinite one that conveys no state fails F7 and R13.
- Verified from code and named in the hand-off: screen reader speech (NVDA, VoiceOver), text spacing overrides (1.4.12), Windows forced colors on a real system, and touch gestures on hardware. Headless Chromium only: Safari and Firefox rendering is unverified unless checked.
