# Identity

Read the visual and UX identity the app already has and, when it has none, propose one. The output is one offline HTML page: per screen, the current capture beside a mock of the proposal and the gains of each change, with the reading of every axis and its evidence. This verb edits nothing in the app and writes no `DESIGN.md` until the user approves a direction.

Loaded by the `identity` verb of [SKILL.md](SKILL.md). The axes, statuses and evidence rules are in [references/identity.md](references/identity.md).

```mermaid
flowchart LR
  P["0 Pre-flight"] --> I["1 Inventory"] --> C["2 Capture"] --> L["3 Reading"]
  L -->|identity exists| K["4a Consolidate"]
  L -->|absent or drifting| N["4b Propose 2"]
  K --> M["5 Mocks"]
  N --> M
  M --> R["6 Report"]
```

A run is long: more than 300k tokens for five screens on one platform (captures, two subagents, the report; the reviewer alone used about 180k, measured on a real run). Start it in a fresh session, or `/clear` first, so the reading does not compete with earlier work for context.

Work in one run folder, `<scratchpad>/identity-<app>/`, with `shots/` for the captures; never write into the repo.

## 0. Pre-flight

SKILL.md step 0 as written: the profile line, the token access pattern, every shipped platform. Also read the profile's `## Identity` (where the tokens live, what `tokens.sh` reads and misses) and whether `DESIGN.md` already states an identity: if it does, that is the definition the reading checks the code against.

## 1. Inventory

```bash
<profile-dir>/scripts/tokens.sh <app source dirs> > <run>/tokens.tsv
<profile-dir>/scripts/<scanner> <app source dirs> > <run>/scan.txt    # the profile's ## Sweep command
```

The `screen` rows and the navigation read from code give the screen list. Pick **5 screens**, one per role: the **entry** (what opens first), the **primary task**, a **detail**, an **empty or error** state, **settings**. When the user named screens, take theirs instead (any count). State the list with how to reach each before capturing; a role the app lacks is named and skipped, not replaced by a second screen of another role.

Done when `tokens.tsv` and `scan.txt` exist and each screen has a route to it.

## 2. Capture

Per screen and shipped platform, with the profile's `verify.md`: `light`, `dark` and `a11y`, then `glance` from each `light` (`scripts/glance.sh`). Confirm each capture from its accessibility evidence, as SKILL.md step 5 says; do not open the images. A screen the app cannot reach (a login, data the user does not have) stays in the report without a capture, with the reason. Never draw the current screen yourself: it is evidence.

## 3. Reading

Read [references/identity.md](references/identity.md). Then:

- **Axes**: a status for each of the eight, with its numbers from `tokens.tsv` and `scan.txt`. Compare with the profile's `## Direction`, the app a prompt gets without trying: each trait the app shares with it is evidence for **absent** on that axis.
- **Orient**: the six lines of SKILL.md step 1 per screen, each marked **(inferred)**.
- **Blind first click**: one subagent with no transcript, as SKILL.md step 6 starts it (*Read `<skill-dir>/references/blind.md` and follow it*), given the `glance` and `light` captures of all the screens in one batch, each with its own task. Keep its answer verbatim.
- **Review**: one subagent with no transcript, as SKILL.md step 6 starts the reviewer in `audit`, for all the screens at once: the captures, the target files, the gates, the inferred Orient lines, the blind answer. Its findings carry gate IDs; hierarchy (C12, C4) is read on the `glance`. Step 6 also asks for inputs this verb does not produce; pass these instead:
  - **J verdicts**: none were taken (the verb runs no fixes); pass `<run>/scan.txt` as the candidates, for the reviewer to judge.
  - **Fingerprint**: optional; pass it only when the report will be compared with a later run.
  - **Success trace and `risk` capture**: not captured; say so, so the reviewer does not ask for them.

Done when every axis has a status and evidence or **not verified**, and the path follows from the rule of references/identity.md § Path.

## 4a. Consolidate (the identity exists)

Keep it. For each drifting axis, map every value to the one it becomes (14 grays onto 5 neutral roles, 9 radii onto 3), choosing the values the app already uses most; add a token only for a role that has none. A Floor gate beats frequency: a value that fails one (F5 contrast) is never the survivor, however often it is used. `.secondary` on 16 uses at ≈3.4:1 loses to `Palette.secondaryText` on 5 uses at 7.0:1. Check the contrast of every text and background pair of the result (4.5:1 text, 3:1 large text and components) in both appearances.

## 4b. Propose (absent or drifting)

Two directions, as far apart as the app allows, each in the shape of [references/direction.md](references/direction.md) § 4: the idea in one sentence (true of this app and no other), the reference app from the profile's `## Direction`, the palette per appearance with its contrast ratios computed, the type, the shape (radii, spacing scale, density), the motion, the signature, and what it refuses. Keep what already works (the structure, a voice that is consistent). Recommend one, with the reason in one line; the user decides.

## 5. Mocks

Each screen becomes a mock in [assets/identity.html](assets/identity.html): HTML and CSS inside the device frame, styled only by the proposed tokens, with the screen's real content (the strings of its accessibility evidence) and its structure. It follows the page's light and dark. Mock the consolidated tokens (4a) or the recommended direction (4b); the other direction gets its card and a mock of the entry screen only. Each mock carries the label "Mock, not a render". Then one row per gain beside it (references/identity.md § A gain).

## 6. Report

Fill [assets/identity.html](assets/identity.html) into `<run>/report.html`, following the comments in it: the verdict, the current identity card, screen by screen, the UX analysis, the directions (4b only), the migration plan, and what was not verified. Captures are referenced as `shots/<file>.png`, never embedded from outside the folder. Then verify:

```bash
PLAYWRIGHT_DIR=<dir with playwright> node <skill-dir>/scripts/check-report.mjs <run>/report.html <run>/check
```

It fails on an external request, an image that does not load, a console error, horizontal scroll at 390 px, text below 12 px, a text or component pair below its contrast ratio in either appearance, an axis without status or evidence, and a placeholder left in. Fix and rerun until it passes; then open the page in the browser (`open`, `xdg-open`).

## Hand-off

In this order: the profile line; the path taken (consolidate or propose) and the rule that chose it; the verdict per axis in one line each; the recommended direction; the blind first click per screen; the check-report result; the report path; what was not verified (screens without capture, axes marked so, the shots not taken).

Then offer, once, to write `## Identity` in the project's `DESIGN.md` (the tokens, the idea, what it refuses, the migration plan) after the user approves a direction. Until they do, nothing is written.
