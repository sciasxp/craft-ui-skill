# Identity

Read the visual and UX identity the app already has and, when it has none, propose one; with `identity new`, replace it (step 4c). The output is one offline HTML page: per screen, the current capture beside a mock of the proposal and the gains of each change, with the reading of every axis and its evidence. Beside it, a canvas: the identity the report recommends, in real code (its values, rules and components), which later runs build from once the user approves it. This verb edits nothing in the app and writes no `DESIGN.md` until the user approves a direction.

Loaded by the `identity` verb of [SKILL.md](SKILL.md). The axes, statuses and evidence rules are in [references/identity.md](references/identity.md).

```mermaid
flowchart LR
  P["0 Pre-flight"] --> I["1 Inventory"] --> C["2 Capture"] --> B["3 Batch reading"]
  B -->|next batch| C
  B -->|last batch| L["3 Axes"]
  B -->|identity new| S["4c Sketch 3, the user picks"]
  L -->|identity exists| K["4a Consolidate"]
  L -->|absent or drifting| N["4b Propose 2"]
  K --> M["5 Mocks"]
  N --> M
  S --> M
  M --> R["6 Report and canvas"]
```

A run is long: on the consolidate and propose paths, more than 300k tokens for five screens on one platform (captures, two subagents, the report; the reviewer alone used about 180k, measured on a real run), so about 60k per screen and platform; the new path is cheaper and in two sessions (§ Budget). Start it in a fresh session, or `/clear` first, so the reading does not compete with earlier work for context.

Work in one run folder with `shots/` for the captures; never write into the repo. A run that fits one session uses `<scratchpad>/identity-<app>/`. A run in batches over several sessions (§ Budget), and every run of the new path (step 4c), which stops for the user's pick, needs a folder that outlives the session and the days a pick may take, which neither a session scratchpad nor `$TMPDIR` (macOS cleans it) does: `${XDG_STATE_HOME:-$HOME/.local/state}/craft-ui/identity-<app>/`, or a folder the user names.

## Budget

At the end of step 1, once the screen list is known, state the estimate: screens × shipped platforms × 60k tokens (measured, reading the skill included). On the new path (step 4c), which runs no reviewer, in two sessions: to the sketches, about 35k (the skill and the profile) plus 13k per screen and platform; after the pick, about 35k (the skill again, the templates) plus 20k to 28k per screen and platform, the blind reader about 11k of it (three runs of 5 screens: about 100k, then 140k to 175k). When the user or the project sets a token budget (the request, `CLAUDE.md`, `AGENTS.md`) and the estimate passes it, run in **batches**; otherwise one batch holds every screen.

- **Size**: as many screens as fit what the per-task budget leaves after the fixed part (on the new path 35k per session) at the path's per-screen figure (60k; on the new path 40k), at least one; the entry screen goes in the first batch. When the batches together also pass the per-session budget, each batch after the first starts in a fresh session.
- **Per batch**: step 2 and the screen part of step 3 (Orient, blind first click, review) run on the batch's screens only, with one blind reader and one reviewer per batch. Before the batch ends, write `<run>/batch-<n>.md`: the inferred Orient lines, the blind answer verbatim and the reviewer's answer verbatim.
- **Once**: steps 0 and 1 before the first batch; the axes of step 3 and steps 4 to 6 after the last, reading every `batch-<n>.md`.
- **State**: `<run>/state.md` holds what a fresh session needs to go on: the repo's absolute path (AUTO.md finds the run by it), the profile line, the path when it is `new`, the screen list with each route and its batch, the batches done, the UDID or name of a simulator or emulator made for the run (verify.md), and the next step. Update it at the end of every batch, and end each batch that is not the last with its path and the line that resumes the run: `/craft-ui identity <run>`. An `identity` request whose argument is a folder holding `state.md` resumes from it: read it first and go on from the next step, skipping what it marks done. A run waiting for the user's pick (step 4c) resumes with the letter after the folder, `/craft-ui identity <run> B` (with or without `new`: `state.md` holds the path), or with the pick in the user's words; without one, present the sketches again and stop.

## 0. Pre-flight

SKILL.md step 0 as written, except what it asks of a target: there is none, so no sibling screens and nothing to preserve (step 1 lists the screens). Done when you can state the profile line, the token access pattern and every shipped platform. Also read the profile's `## Identity` (where the tokens live, what `tokens.sh` reads and misses) and whether `DESIGN.md` already states an identity: if it does, that is the definition the reading checks the code against.

## 1. Inventory

```bash
<profile-dir>/scripts/tokens.sh <app source dirs> > <run>/tokens.tsv
<profile-dir>/scripts/<scanner> <app source dirs> > <run>/scan.txt    # the profile's ## Sweep command
```

The `screen` rows and the navigation read from code give the screen list. Pick **5 screens**, one per role: the **entry** (what opens first), the **primary task**, a **detail**, an **empty or error** state, **settings**. When the user named screens, take theirs instead (any count). State the list with how to reach each before capturing; a role the app lacks is named and skipped, not replaced by a second screen of another role.

Done when `tokens.tsv` and `scan.txt` (not on the new path) exist, each screen has a route to it, and the estimate and the batches of § Budget are stated.

## 2. Capture

Build the app from the current source and install it before the first capture (the project's build, as SKILL.md step 5 runs it), so the captures show the code `tokens.sh` read; `state.md` records the commit. Then per screen of the batch and shipped platform, with the profile's `verify.md`: `light`, `dark` and `a11y`, then `glance` from each `light` (`scripts/glance.sh`), and the screen's strings uncut where the profile's `verify.md` says how (apple: `<screen>-strings.json`): the mocks take their text from them. Confirm each capture from its accessibility evidence, as SKILL.md step 5 says; do not open the images. A screen the app cannot reach (a login, data the user does not have) stays in the report without a capture, with the reason. Never draw the current screen yourself: it is evidence.

## 3. Reading

On the new path (step 4c), take only the Orient lines, then go to 4c: references/identity.md is read after the pick, at step 5. Otherwise read [references/identity.md](references/identity.md), then, per batch (§ Budget), on its screens:

- **Orient**: the six lines of SKILL.md step 1 per screen, each marked **(inferred)**.
- **Blind first click**: one subagent with no transcript, as SKILL.md step 6 starts it (*Read `<skill-dir>/references/blind.md` and follow it*), given the `glance` and `light` captures of all the batch's screens at once, each with its own task. Keep its answer verbatim.
- **Review**: one subagent with no transcript, as SKILL.md step 6 starts the reviewer in `audit`, for all the batch's screens at once: the captures, the target files, the gates, the inferred Orient lines, the blind answer. Its findings carry gate IDs; hierarchy (C12, C4) is read on the `glance`. Step 6 also asks for inputs this verb does not produce; pass these instead:
  - **J verdicts**: none were taken (the verb runs no fixes); pass `<run>/scan.txt` as the candidates, for the reviewer to judge.
  - **Fingerprint**: optional; pass it only when the report will be compared with a later run.
  - **Success trace and `risk` capture**: not captured; say so, so the reviewer does not ask for them.

After the last batch, once, from `tokens.tsv`, `scan.txt` and every `batch-<n>.md`:

- **Axes**: a status for each of the eight, with its numbers from `tokens.tsv` and `scan.txt`. Compare with the profile's `## Direction`, the app a prompt gets without trying: each trait the app shares with it is evidence for **absent** on that axis.

Done when every axis has a status and evidence or **not verified**, and the path follows from the rule of references/identity.md § Path.

## 4a. Consolidate (the identity exists)

Keep it. For each drifting axis, map every value to the one it becomes (14 grays onto 5 neutral roles, 9 radii onto 3), choosing the values the app already uses most; add a token only for a role that has none. When a role's own value fails a Floor gate and the app has no passing value for that role, keep the token and give it a value that passes, the nearest in hue, never a second token beside it; the migration plan names the change. A Floor gate beats frequency: a value that fails one (F5 contrast) is never the survivor, however often it is used. `.secondary` on 16 uses at ≈3.4:1 loses to `Palette.secondaryText` on 5 uses at 7.0:1. Check the contrast of every text and background pair of the result (4.5:1 text, 3:1 large text and components) in both appearances.

## 4b. Propose (absent or drifting)

Two directions, as far apart as the app allows, each in the shape of [references/direction.md](references/direction.md) § 4: the idea in one sentence (true of this app and no other), the reference app from the profile's `## Direction`, the palette per appearance with its contrast ratios computed, the type, the shape (radii, spacing scale, density), the motion, the signature, and what it refuses. Keep what already works (the structure, a voice that is consistent). Recommend one, with the reason in one line; the user decides.

## 4c. New (the user asked for one)

Only when the user asks to replace the identity (`identity new`, or a new identity or a redesign in their words), never on your own reading: an app that has an identity keeps it unless its user asks otherwise (references/identity.md § Path). The app is read for what the new identity keeps (its structure, its screens, its real content), not judged. The steps above change so:

- **Steps 0 and 1** as written, without the scanner (`scan.txt` is not read on this path): `tokens.tsv` still gives the current identity card and the migration plan.
- **Step 2**: `light` and `dark` only (apple: `SHOTS="light dark"`), the strings, and of `a11y` only what confirms the screen (apple: `elements`; no `audit`, which no step of this path reads); a `glance` the capture script writes anyway is not read.
- **Step 3**: the Orient lines only, each **(inferred)**. No blind reader or reviewer on the current screens and no axis status: the new identity does not wait on a verdict about the old one. Write the lines in `<run>/batch-<n>.md` (`batch-1.md` when one batch holds every screen): step 5 reads them after the stop. In batches, steps 2 and 3 run per batch and the rest once, after the last.
- **Sketch**: three directions, in [references/direction.md](references/direction.md) § 4 steps 1 and 2: rule out the app a prompt gets without trying and its obvious twist, then two lines each, the idea (true of this app and no other) and how it looks (ground, ink, accent, type), with the contrast of ink and accent on the ground in both appearances, measured with `node <skill-dir>/scripts/contrast.mjs --pair <fg> <bg> ...`: 4.5:1 for text, and for an accent the platform draws labels in (apple: the global tint colors bar buttons and links), 3:1 for an accent that only marks components. An accent that reads as a status color the app uses (an error red, a warning orange) takes that role or moves away from it. Recommend one, in one line, as 4b does; the user decides. They keep what the user did not ask to change: the structure, and the voice unless they name it. Write them in `<run>/sketches.md`, headed by the project rules the new identity sets aside (SKILL.md § Project truth wins: a `DESIGN.md` "do not replace it", its `## Identity`), so the user picks knowing them; set the next step in `state.md` to "the user picks a sketch", present them with the line that resumes the run (§ Budget, State), and stop. The run's simulator stays (verify.md) until the run ends. A run with no user to ask (a subagent) stops there too and returns the three. The user's pick resumes the run.
- **The chosen direction**, in full, written to `<run>/direction.md` before any mock, as 4b writes one: the reference app, the palette per appearance with its contrast computed, the type, the shape, the motion, the signature and what it refuses. Its signature is drawn: the consolidate fallback of step 6 does not apply. It rests on something the captures show (a name, a count, a state the app already has), and it is the one new element a mock may add (references/identity.md § Evidence rules).
- **Step 5**: read references/identity.md (its evidence rules, § A gain, § Migration plan), then mock every screen in the chosen direction; the other two keep their sketch card and no mock. With no reviewer, a gain's why is the rule of the direction it applies, or the Orient line it serves.
- **Blind first click on the mocks**, in this order: fill the report with `{{blind}}` in each UX cell the answers go in; run check-report (step 6), which fails only on those placeholders and writes `mock-<n>-light.png` and `mock-<n>-dark.png` for the n-th screen's mock in its folder; copy the light ones to `<run>/blind/mock-<n>-light.png` and `glance.sh` each to `<run>/blind/mock-<n>-glance.png` (a later check rewrites the mocks; these stay what the reader saw), then one blind reader as step 3 starts it, on those, each with its screen's task; put its answers in place of the placeholders and run check-report until it passes. A cell left as "pending" or blank is not a placeholder the check can see: use `{{blind}}`. A `guess` or `lost` is a finding against the direction: change the mock within the direction's rules and ask once more, or report it.
- **After the pick**, `state.md` gets a line at the end of each step (direction, mocks, blind reader, report, canvas, draft): a run cut short resumes from the last one, and work found after it (a half-filled report) is checked again before it is kept, every count it cites against `tokens.tsv` first.
- **Step 6**: `<html data-mode="new">`, no Verdict section, and the Directions section holds the three with `.chosen` on the user's pick. The canvas is filled for the chosen direction.

## 5. Mocks

Each screen becomes a mock in [assets/identity.html](assets/identity.html): HTML and CSS inside the device frame, styled only by the proposed tokens, with the screen's real content (the strings of its accessibility evidence) and its structure. It follows the page's light and dark. Mock the consolidated tokens (4a), the recommended direction (4b) or the chosen one (4c); the other 4b direction gets its card and a mock of the entry screen only. Each mock carries the label "Mock, not a render". Then one row per gain beside it (references/identity.md § A gain).

## 6. Report and canvas

Fill [assets/identity.html](assets/identity.html) into `<run>/report.html`, following the comments in it: the verdict, the current identity card, screen by screen, the UX analysis, the directions (4b and 4c), the migration plan, and what was not verified. Captures are referenced as `shots/<file>.png`, never embedded from outside the folder. Every count the report cites is read off `tokens.tsv` or `scan.txt` (references/identity.md § Evidence rules); check them against it before the script, which reads structure, never numbers. Then verify:

```bash
PLAYWRIGHT_DIR=<dir with playwright> node <skill-dir>/scripts/check-report.mjs <run>/report.html <run>/check
```

It fails on an external request, an image that does not load, a console error, horizontal scroll at 390 px, text below 12 px (11 inside a mock, drawn at 1 px per point: set `--device-w`), a text or component pair below its contrast ratio in either appearance, a capture framed in other proportions than its `--device`, an axis without status or evidence (on the new path, in their place: three directions, one `.chosen`), and a placeholder left in. Text marked `data-platform` (what the platform draws in its own style) is listed as noted, not failed. Fix and rerun until it passes; then, when a user is there to see it (not in a subagent's run), open the report and the canvas in the browser (`open`, `xdg-open`).

Then fill [assets/canvas.html](assets/canvas.html) into `<run>/canvas.html`, following the comments in it, for the identity the report recommends: the consolidated tokens (4a), the recommended direction (4b) or the chosen one (4c). It is what later runs build from, so it holds only the identity, never findings or the current screens: the values on `:root`, named by role, light and dark; the `Feels:` line, rules and `Refuses:` line of [references/direction.md](references/direction.md) § 4 step 5, the same lines `DESIGN.md` will get; then the pieces. **Palette**: a band per role as wide as its share, saying how the shares were read (uses undercount a role the platform paints with no reference in code: then the area on the captures, marked ≈; on the new path the captures show the old identity, so the area on the chosen direction's light mocks, marked ≈; measure it, never by eye: `node <skill-dir>/scripts/contrast.mjs --share <mocks> <#hex:role> ...`), then each role with its light and dark value, the project token it maps to and where it appears; `data-text` on each role the code sets as a text color (search the color uses on text, status and error text included). **Type**: each family set in itself, then every text style, largest first, labelled role · weight · size/line · tracking. **Shape**: the radii and the spacing scale. **Components**: the elements the screens use, real (`:hover`, `:active`, `:focus-visible` work) and with their states still beside them (text the platform draws in its own style, as iOS dims a pressed system button or draws a grouped list's section header, drawn its way and marked `data-platform="<what>"`, which check-report lists as the platform's), and text in every `data-text` role, so its contrast is measured even when no captured screen shows it. **Voice**, optional (when the voice axis is not absent, or the direction proposes a voice; on the new path, which takes no axis status, when the voice it keeps is written down, in `DESIGN.md` or a style guide, or the direction proposes one): 3 or more lines, each a string to say, the one it replaces and the pattern, from the strings of the accessibility evidence; Components and Application say each one and never the string it replaces. **Signature**, drawn; on the consolidate path, when the signature axis is absent or not verified, nothing is invented: the piece says so in a `.cap` and draws nothing. **Application**: one surface the app does not have (a dialog, an empty state), built only from the values and the rules, to show the identity reaches past the screens it came from. Real strings: from the accessibility evidence; for a surface or a text role no captured screen shows (Application, a danger or success sample), from the app's code or string catalog, read and never edited, or a line of the Voice piece; never copy made up for the canvas. No capture, logo or photo of the app. The canvas is HTML on every profile: a SwiftUI or Compose build reads its values and rules, not its CSS. Check it with the same script, which reads `data-canvas` and checks the canvas's own structure in place of the report's:

```bash
PLAYWRIGHT_DIR=<dir with playwright> node <skill-dir>/scripts/check-report.mjs <run>/canvas.html <run>/check-canvas
```

## Hand-off

In this order: the profile line; the path taken (consolidate, propose or new) and the rule or request that chose it; the verdict per axis in one line each (none on the new path); the recommended direction (on the new path, the chosen one and the two sketches it beat); the blind first click per screen (per mock on the new path); the check-report result of the report, of the canvas and of `--design` against the draft below; the report and canvas paths; what was not verified (screens without capture, axes marked so, the shots not taken).

Then offer, once, to write `## Identity` in the project's `DESIGN.md` (the tokens, the idea, its `Feels:` line, rules and `Refuses:` line in the shape of [references/direction.md](references/direction.md) § 4 step 5, the migration plan, and a link to the canvas) and the canvas as `design/canvas.html` beside `DESIGN.md`, after the user approves a direction. Until they do, nothing is written. When they approve the direction the report did not recommend, fill the canvas for it and pass the check again before writing. When `DESIGN.md` already has a `## Identity` (an older run's, or one written by hand), the draft replaces it whole, never merged line by line: the draft carries what the new identity keeps (on the new path, a voice step 4c kept; open findings that are still true, under its migration plan), the hand-off lists what the old section holds that the draft drops (history, findings no longer true, the old values and refusals), and the user approves the replacement with the direction. Draft the `## Identity` section as `<run>/DESIGN-identity.md` before the hand-off, so it can show what changes, and check the canvas against it: its Feels line, rules and Refuses line, and every color value on its `:root`, light and dark, must be in the draft as written:

```bash
PLAYWRIGHT_DIR=<dir with playwright> node <skill-dir>/scripts/check-report.mjs <run>/canvas.html <run>/check-canvas --design <run>/DESIGN-identity.md
```
