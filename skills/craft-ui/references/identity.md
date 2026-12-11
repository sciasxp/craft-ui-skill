# Identity reading

The axes, the statuses and the evidence rules of the `identity` verb ([IDENTITY.md](../IDENTITY.md)). Read at its step 3.

## The inventory

`<profile-dir>/scripts/tokens.sh <path ...>` prints one TSV row per value the code uses, read-only, the same columns on every profile:

| Column | Holds |
|---|---|
| `kind` | `color`, `font`, `size` (text size), `weight`, `radius`, `space`, `icon`, `motion`, `screen`, `string` (a string-catalog key with no value in a language; apple only) |
| `origin` | `token`: a named definition (a CSS custom property, a Tailwind theme key, a colorset, a `val Brand = Color(…)`); `system`: a platform semantic value (`.headline`, `MaterialTheme.typography.bodyLarge`, `Canvas`); `literal`: a raw value outside a token definition, which is a deviation (the F1 and R17 candidates of the scanner) |
| `name` | the token or system name; `-` for a literal |
| `value` | the normalized value (`#1a73e8`, `16px`, `semibold`, `12dp`, `ease-out 200ms`); for a token the defined value, `-` when it is not a literal |
| `uses` | references in the scanned sources (for a token: uses of its name; for a `screen`: 1) |
| `files` | distinct files with a use |
| `where` | `file:line` of the definition (token) or of the first use; a token the platform applies without a reference in code adds a note (`(global tint)`: the apple `AccentColor`), and its `uses` undercount it |

Lines starting with `#` close the output: one count per kind and origin, every kind, at 0 when no row has it (`# color: 6 token, 3 system, 14 literal (9 distinct)`). The numbers of the verdict come from these rows; recount nothing by hand.

## Axes

| Axis | Evidence | A coherent identity has |
|---|---|---|
| Palette and roles | `color` rows; the captures | one accent with a job (interactive, selected), one destructive, 3 to 5 neutrals per appearance, a dark scheme designed on its own; every color has a role |
| Typography | `font`, `size`, `weight` rows | the platform face, or one brand face for display moments; one scale of at most 6 sizes; at most 3 weights |
| Shape | `radius`, `space` rows | at most 3 radii (plus full or pill), concentric when nested; spacing on one scale (a 4 or 8 grid), density chosen per mode |
| Iconography | `icon` rows | one set, one style per role (outline at rest, filled when selected), one weight |
| Motion | `motion` rows; the `motion` shot when taken | at most 3 durations and 2 curves; motion that carries meaning; a reduced path (F7) |
| Voice | the strings of the accessibility evidence: buttons, titles, empty states, errors; `string` rows where the profile reads a catalog (a key shown untranslated is a voice break) | one person (you, or none), one case (sentence or title), one tone; errors say the cause and the way back |
| Structure | `screen` rows, the navigation read from code, the captures | one navigation model per platform, used the same way on every screen; the same screen type laid out the same way |
| Signature | the captures, the reviewer's findings | one detail that recurs and that no other app has |

## Status

Each axis gets one status, with its numbers:

- **defined**: tokens or a written rule (`DESIGN.md`, a theme) name the values, and at least 80% of the uses go through them. Count `token` rows, the project's own definitions, and the `system` rows a written rule adopts by name ("text styles are Dynamic Type: `.body`, `.headline`, `.caption`", "icons are SF Symbols"): the rule makes them the app's choice. Any other `system` use is the platform's choice, not the app's, and never lifts an axis to defined. "24 color uses, 22 through 6 tokens"; "39 type uses, 36 on the five text styles `DESIGN.md` names".
- **implicit**: nothing is named, but the uses converge on the role counts above: literals ("3 radii, 12 px on 41 of 50 uses"), or system values carrying most of the uses with an accent of the app's own ("31 of 40 color uses on system roles, one literal accent #b4441c on 9"). System values with no accent of the app's own are **absent**, not implicit.
- **drifting**: values exist, named or not, and the uses scatter beyond the role counts or past 20% literals: "14 grays for 5 neutral roles", "9 radii". Named values that carry under 80% of the uses are drifting too, whatever the rest is: the uses that bypass them, literal or `system`, are the drift ("22 of 31 color uses through `Palette`, 7 on `.red` and `.orange` beside it").
- **absent**: nothing was chosen: platform defaults throughout with no accent of its own, or no value dominates. The app the profile's `## Direction` says a prompt gets without trying matches here.
- **not verified**: the evidence could not be taken (a screen not reachable, no `motion` shot); say what was missing. Never guess a status.

Structure and signature have no rows, and voice has only the `string` rows of a catalog: their status comes from the strings, the navigation and the captures, and the evidence cites them ("Save on 4 screens, Done on 2, Confirm on 1").

## Path

The status of **palette** and **typography** decides it, unless the user asked for a new identity (the last case):

- Either one is **defined** or **implicit**: the app has an identity. **Consolidate** (IDENTITY.md step 4a): keep it, and close every drifting axis onto the values it already uses most (14 grays onto 5 roles, 9 radii onto 3), unless that value fails a Floor gate: a candidate below F5 contrast loses to a passing one, whatever the counts (`.secondary`, 16 uses at ≈3.4:1, gives way to `Palette.secondaryText`, 5 uses at 7.0:1). Inventing a new world here is the failure ("Project truth wins").
- Both **absent** or **drifting**: **propose** two directions (step 4b), one recommended.
- The user asked for a new identity or a redesign (`identity new`): **new** (IDENTITY.md step 4c), whatever the statuses, which that path does not take. Only the user's request opens it; a reading never does.

## Evidence rules

- Every status, gain and finding cites a number from `tokens.tsv`, a capture, a line of the accessibility evidence or a gate ID. A sentence with none of those is opinion: cut it or mark it **not verified**.
- A literal counts as a deviation only after the project's token rules are read: a value the project documents as allowed (a `DESIGN.md` waiver) is not one.
- The current screen is always the capture. Never redraw it: only the proposal is a mock.
- A mock keeps the screen's real content (the strings of its accessibility evidence) and its structure; it changes tokens, not features. A structural change goes in the gains as a proposal, with the finding that asks for it. One exception: on the new path (IDENTITY.md step 4c) the chosen direction's signature is drawn on the screens it belongs to, the one new element a mock may add.

## A gain

One row per change on a screen: **what changes** (from and to, in tokens: `#7c7c7c` text on `#f2f2f2` becomes `ink-2` on `surface`), **why** (the axis it closes or the finding and gate it resolves: "C12: the primary action is the third heaviest shape on the glance"), **cost** (the tokens and components it touches, and on how many screens).

## Migration plan

Ordered so the app never ships half a palette: 1. define the missing tokens beside the old values; 2. swap uses, the most used value first, one kind at a time (color, then type, then shape); 3. remove the old values when their `uses` reach zero (rerun `tokens.sh`), except a `(global tint)` row, which is in use while it exists; 4. the screens in the order they gain most. Each step names the screens it changes.
