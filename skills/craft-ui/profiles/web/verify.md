# Verify, web

The capture matrix of [../../references/verify.md](../../references/verify.md), in a browser. Evidence comes from the running page in headless Chromium (Playwright), never from a Storybook story or a design file alone. Headless Chromium gives breadth; Safari and Firefox rendering, real screen readers and touch on hardware need their own pass: say which one produced each claim. Run the matrix once per shipped viewport: mobile and tablet take the touch column of "How much to capture", desktop the window column.

## Serve the page

Start the project's server and keep it running (in the background) for the whole round:

```bash
npm run dev            # or pnpm / yarn / bun; prefer `build` then `preview` for a production check
URL=http://localhost:5173/<route>
```

`web-shots.mjs` needs Playwright and Chromium. It looks in `PLAYWRIGHT_DIR`, then the current directory (a project that has `playwright` or `@playwright/test`), then the global npm root. Without one, install it in the scratchpad, never in the user's project unless they ask:

```bash
mkdir -p "$SCRATCH/pw" && cd "$SCRATCH/pw" && npm init -y >/dev/null && npm i playwright && npx playwright install chromium
export PLAYWRIGHT_DIR="$SCRATCH/pw"
```

A screen that needs clicks, input or a state (an open dialog, a filled form) is reached with `SETUP`: an ES module whose default export runs after each load. Find what to click from the ARIA snapshot (`page.getByRole`), not from a screenshot. A screen behind a login takes `STORAGE_STATE` (a Playwright storage-state JSON the user provides, saved with `context.storageState()`): never type the user's credentials into a script.

```js
// $SCRATCH/setup-library.mjs
export default async (page) => {
  await page.getByRole("button", { name: "Filters" }).click();
};
```

## The capture matrix

One batched round, all of the verb's shots, before judging any of it. Every shot opens its own browser context, so nothing carries over and nothing on the machine changes; a page that forces its scheme (`class="dark"` on `<html>`, a stored theme) makes `dark` come out the same as `light`: clear it in `SETUP` or note it as R20.

| Shot | Setup |
|---|---|
| `light` | `colorScheme: light` |
| `dark` | `colorScheme: dark` |
| `text` | the browser font size at 32 px (200%, through Chrome's `Page.setFontSizes`): sizes in `rem` and `em` double, `px` sizes stay (F2, WCAG 1.4.4) |
| `contrast` (Persuade, or text over imagery) | `prefers-contrast: more` |
| `forced` (desktop, or text over imagery) | `forced-colors: active`, as Windows High Contrast renders: controls drawn only by background color disappear |
| `long` (C5) | every visible text node lengthened by about 40% and bracketed, after load and `SETUP`. A framework that re-renders may undo it on the next update: the capture shows what was on screen at the moment it was taken. The file is `<screen>-long.png` |
| `large` (when a tablet or wide viewport ships) | `VIEWPORT=tablet` with `<screen>-large` as the screen name: `SHOTS="light dark"`. In Read mode, count the characters of one full line of running text (R23) |
| `glance` | derived, not captured: the script writes `<screen>-glance.png` after `light` with `scripts/glance.sh` |
| states | empty, loading, error, a dialog, a menu: one `SETUP` per state and `SHOTS=light` with `<screen>-<state>` as the screen name. A loading state needs the network held: `page.route("**/api/**", () => {})` in `SETUP` |
| success | walk the Orient Success path once from its stated start, as a trace: after each interaction write one line, `<N>. <click, key or type> <the element's role and name as aria.yml names it>`, and take one capture, `<screen>-step<N>.png` (a `SETUP` that stops after step N, or a short Playwright script that captures after each step). Record planned and measured counts |
| `risk` | bring about the Orient Risk (the wrong click, the invalid input; a failed load with `page.route("**/api/**", r => r.abort())` in `SETUP`) and capture where it lands as `<screen>-risk.png`. When the app cannot reach it, record why. Never submit a form that writes the user's real data |
| `before` (refine only) | in step 1, before the first edit: `SHOTS=light web-shots.mjs "$URL" "$OUT" <screen>-before` (writes `<screen>-before-light.png` and `<screen>-before-glance.png`), and the Success trace when the verb's row includes it, step captures named `<screen>-before-step<N>.png` |
| `a11y` | with every `light` capture: `<screen>-aria.yml` and `<screen>-targets.txt` (PROFILE.md § Accessibility evidence) |
| `motion` | with the whole matrix (`build`, `audit`): `<screen>-motion.txt`, the animations still running under reduced motion (F7) |
| `film`, `film-reduced` | `motion` verb: `ACT=<module.mjs>`, whose default export `async (page) => {}` is the interaction under study, run once while the page is recorded (the page is loaded and `SETUP` has run first). Writes `<screen>-film.webm`, `<screen>-film.txt` (each animation that started during it: type, name, target, duration, easing, delay, iterations, start in ms after the interaction began; the frame times of the strip) and `<screen>-film-strip.png`; `film-reduced` the same under `prefers-reduced-motion: reduce`, where `none` is the passing answer. An animation that starts and ends inside one frame is not logged; the duration of a script-driven motion that sets styles frame by frame is not in the text file: read it off the strip. Needs ffmpeg |

```bash
SHOTS="light dark text a11y" VIEWPORT=mobile <profile-dir>/scripts/web-shots.mjs "$URL" "$OUT" <screen>              # the default; add contrast when it applies
SHOTS="light dark text a11y min wide focus forced" VIEWPORT=desktop <profile-dir>/scripts/web-shots.mjs "$URL" "$OUT" <screen>-desktop
SHOTS="long motion" <profile-dir>/scripts/web-shots.mjs "$URL" "$OUT" <screen>
ACT="$SCRATCH/act-save.mjs" SHOTS="film film-reduced" <profile-dir>/scripts/web-shots.mjs "$URL" "$OUT" <screen>-save   # the motion verb: one interaction
SETUP="$SCRATCH/setup-error.mjs" SHOTS=light <profile-dir>/scripts/web-shots.mjs "$URL" "$OUT" <screen>-error         # a state
```

The script loads the URL (or a local `.html` file) and never clicks beyond `SETUP`. Viewports: `mobile` 390 × 844 at 3x with touch, `tablet` 820 × 1180 at 2x with touch, `desktop` 1440 × 900 at 1x, or `<W>x<H>`; `min` is 320 px wide and `wide` 1920 × 1080 whatever the viewport. `SETTLE` (default 800 ms) is the wait after load and `SETUP`; raise it for a page that loads data late. `FULL_PAGE=1` captures the whole scroll height instead of the viewport. It fails loud when the page does not load or answers an error status, and prints each file it wrote. Write captures under the scratchpad or a temp directory, never into the repo.

## Looking at the shots

As in [../../references/verify.md](../../references/verify.md): the thread that builds the screen confirms each capture from `aria.yml` and hands the paths to the blind reader and the reviewer. Label each capture with its viewport in CSS px (`Web mobile, 390×844, light`), not the image's pixel size (3x on mobile).

## Desktop browser

The desktop row takes `min` and `wide` (F15, R21, R23), `forced` (F5) and `focus` (F14), all from `web-shots.mjs`. The `focus` shot presses Tab `TABS` times (default 20) from the top of the page and writes `<screen>-focus.txt`; for a screen reached with `SETUP`, the loop starts where `SETUP` left focus. Beyond that, by hand with a short Playwright script or a browser skill: Esc on every dialog and menu (focus returns to the control that opened it), every keyboard shortcut the screen offers, and 200% and 400% browser zoom (`page.evaluate(() => document.body.style.zoom = "2")` approximates it; the `text` and `min` shots cover most of it).
