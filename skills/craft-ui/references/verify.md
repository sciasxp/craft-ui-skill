# Verify

Evidence comes from the running app on the platform it ships on (a simulator or emulator, the app's own window, a real browser), never from a design-time preview alone. Each profile's `verify.md` turns the shots below into commands for its platform; this file says what each shot is for and how much the verb asks. Simulators and emulators give breadth; haptics, gesture feel, performance and rendering on real displays need hardware: say which one produced each claim. A project that ships on several platforms runs the matrix once per platform.

## How much to capture

The verb sets the matrix; the reviewer runs for every verb, since the V verdicts come only from it. A V gate whose capture the verb skips is reported in the hand-off as not checked in this run, never as a pass.

| Verb | Touch platforms (phone, tablet) | Window platforms (desktop app, desktop browser) | Review rounds |
|---|---|---|---|
| `build`, `audit` | the whole matrix below | the whole matrix below | up to two (`audit`: one, no fixes) |
| `refine` with no modifier, `bolder`, `distill`, `quieter` | `light`, `dark`, `text`, `glance`, `large` when it ships, success | `light`, `dark`, `min`, `wide`, `glance`, keyboard success path | up to two |
| `motion` | the `film` of each moment to animate or fix (up to five per screen), plain and under reduced motion | the same | one |
| `refine polish` | `light`, `dark`, `text`, `glance`, the states it touched | `light`, `dark`, `min`, `glance`, the states it touched | one, unless a Floor gate failed |
| `refine motion` | `light`, `glance`, the states it touched, and the `film` and `film-reduced` of each moment it changed (the report's strips are its `before`) | `light`, `glance`, the states it touched, the same films | one, unless a Floor gate failed |
| `refine clarify` | `light`, `long`, the states whose copy changed | `light`, the states whose copy changed | one, unless a Floor gate failed |

Every `refine` row also takes `before`, in step 1.

## The shots

One batched round, all of the verb's shots, before judging any of it. Launch the app without any argument that forces a theme or color scheme unless the profile says the app's own switch is the way to change it: the profile's script switches the system appearance, and with a forced scheme the `dark` shot comes out light.

| Shot | What it proves |
|---|---|
| `light`, `dark` | the screen in each appearance (F5, F6) |
| `text` | the largest text size the platform offers (F2): wrap, scroll or reflow, never clip. A window platform without a text size setting replaces it with `min` |
| `contrast` | the platform's high-contrast setting, for Persuade screens and text over imagery (F5) |
| `long` | every string made longer (doubled or pseudo-localized) for C5 |
| `large` | the same screen on a tablet, foldable or wide viewport when one ships (R19, R23) |
| `min`, `wide` | a window at its minimum and at a large size (F15, R21, R23) |
| `glance` | derived, not captured: a 160 px downscale of each `light` capture (`scripts/glance.sh`). At 160 px the shapes and a large heading survive and body text does not: the half-second view for the Glance question and C12 |
| states | empty, loading, error, a sheet or dialog, when the app can reach them |
| success | walk the Orient Success path once from its stated start, as a trace: after each interaction write one line, `<N>. <tap, click, key or type> <the element's label as the accessibility tree names it>`, and take one capture, `<screen>-step<N>.png`. Record planned and measured counts |
| `risk` | bring about the Orient Risk (the wrong tap, the invalid input, a failed load) and capture where it lands as `<screen>-risk.png`. When the app cannot reach it, record why. Never bring it about in a way that writes the user's own data |
| `before` (refine only) | in step 1, before the first edit: `light` and its `glance`, named `<screen>-before-*`, and the Success trace when the verb's row includes it |
| `film` | `motion` verb only: a recording of one interaction, plain and under the platform's reduced-motion setting, with its strip (`scripts/filmstrip.sh`, frames in order with their times) and, where the profile can read it, the animations that ran with their durations. What moved, in which order, how long. A profile without the shot says so, and MOTION.md step 6 applies |
| `a11y` | with every `light` capture, the text accessibility evidence the profile names (a tree or element list, an audit, the keyboard focus order) |

Name captures `<screen>-<shot>.png`. Write them under the scratchpad or a temp directory, never into the repo. A profile script that changes a system setting restores it when it exits, on failure too.

## Looking at the shots

Screenshots are expensive context. The thread that builds the screen does not open them: it confirms each capture from the accessibility evidence (text), then gives the paths to the blind reader and the fresh-eyes reviewer (SKILL.md step 6), which read them and return text (the blind answer; findings and one verdict per class V gate), so the images stay out of the main thread. Whoever opens a capture downscales first (`SIZE=600 scripts/glance.sh <in> <out>`) and reads full size only for a fine layout question. A script that samples pixel values (a contrast measure) is not opening it and is allowed.
