# Motion

How to decide where an app moves and where it holds still. Read at step 4 of the `motion` verb ([MOTION.md](../MOTION.md)) and by its reviewer. The gates it applies are in [gates.md](gates.md): F7, R13, C1, C3, C8, and C14 to C16.

Excess is gated (F7, R13) and absence is not: a missing animation is a Finish finding (C14), never a blocker. A verdict that adds motion has to earn it below.

## 1. A moment

A moment is a point where something on the screen appears, disappears, moves, resizes or changes value, whether the user caused it or not. Every moment gets one verdict, including the ones that already animate.

## 2. Function

A moment gets motion only for one of these. A motion with none is decoration (R13).

| Function | Question it answers | Source |
|---|---|---|
| Feedback | Did the system register what I did? | NN/g animation purpose; HIG: brief and precise feedback |
| Continuity | Where did this come from, where did it go? | HIG: motion that follows the gesture; Material and the platforms' shared-element transitions |
| State change | What changed? | C1 (numbers), C8 (a placeholder with the loaded shape) |
| Direct manipulation | Does the content follow my finger, and can I change my mind mid-move? | HIG: let people cancel motion; WWDC18 803 (known from summaries, not the session) |
| Progress | Is it working? | R12, R25 |
| Signature | The one moment this app is remembered for | direction.md § 3: one per screen |

## 3. Five filters

A "no" on any of them makes the verdict `leave`, or `fix` when the moment already animates.

1. **Frequency.** Does the user pass through it many times a day? Then no motion, or about 100 ms at most. HIG: generally avoid adding motion to frequent interactions; NN/g: the more frequent, the subtler and shorter. A moment seen once (onboarding, a paywall, in Persuade mode) may spend more.
2. **The system already does it.** A standard control, a push or pop, a sheet, pull to refresh: leave it (R9, R10). Replace only with a transition the system offers for that case.
3. **It never blocks.** The next action works while it plays. HIG: don't make people wait for an animation to finish, above all one they see more than once. Motion that follows a gesture tracks the finger and can be redirected.
4. **It has a reduced path** (F7): a crossfade or a cut, with no travel, scale, parallax or rotation, and the state still changes.
5. **It is not the only signal.** What the motion says is also said in text, a symbol or a haptic (HIG: make motion optional; F12 by analogy). A shaking field with no message fails here.

## 4. Verdicts

Each moment carries one line: the number, where (`file:line`), the trigger, what changes, the function, the verdict and its reason. The reason cites a filter, a gate ID or a number from the inventory; one with none is opinion.

- `animate`: the function holds and the filters pass. It carries its spec (§ 5): duration token, curve, the platform's API, the reduced path.
- `leave`: no motion, and the filter that said so. A moment the platform already animates is `leave` with "system".
- `remove`: motion that exists and has no function (an idle loop, the same entrance on every element: R13).
- `fix`: motion that exists and has a function but fails a filter: too long, blocks input, no reduced path (F7), or off the project's tokens (C15). It says which.

At most five `animate` or `fix` per screen, and at most one signature. A sixth is the lesser of the five or it is cut.

### Default verdict by moment

The starting point for each; the filters and the Orient mode decide the real one.

| Moment | Function | Default |
|---|---|---|
| Press on a custom control (button, chip, row) | Feedback | animate, `fast`; a system control already has it: `leave` |
| Toggle, checkbox, switch of its own | Feedback | animate, `fast` (NN/g: about 100 ms feels immediate) |
| Tab switch | Continuity | leave, or a crossfade; sliding only when the tabs are ordered in space |
| List to detail, with a cover or thumbnail that stays visible | Continuity | animate, shared-element or zoom transition, `slow` to 450 ms, interruptible both ways |
| Sheet, dialog, popover | Continuity | leave (system); custom: enter slower than exit |
| Insert, remove, reorder a row | State change | animate, `base`; a removal offers undo (F17) |
| Expand and collapse (disclosure, "show more") | State change | animate the height, `base` |
| A number that changes (count, price, timer) | State change | animate as a number, at most `slow`, tabular digits (C1); not what changes every second |
| Loading to loaded | State change | animate: placeholder with the loaded shape, crossfade to the content (C8, R12); a load under 300 ms needs no placeholder (R12); do not promise it feels faster (§ 6) |
| An image arrives | State change | animate, crossfade over the image's own background color, no layout jump |
| An action completes (save, copy, send) | Feedback | animate: a symbol or a toast, `base`, with a haptic (C3); R25 asks for the visible result |
| A validation error appears | Feedback | animate height and opacity, `fast`; the text and symbol carry the message (F12, F16) |
| Icon that swaps state (play and pause, favorite) | State change | animate, `base`, with the platform's symbol transition |
| Drag to dismiss, drawer, resizable sheet | Direct manipulation | animate with a spring that keeps the gesture's velocity; a visible control does the same (R24) |
| Scroll (a collapsing title, a header) | Continuity | leave or the system; scroll-linked motion only in Experience mode |
| Hover and focus on a desktop control | Feedback | animate, `fast` (C7) |
| Onboarding, paywall | Signature | one moment, up to 500 ms; never the same entrance on every element (R13) |
| Light and dark switch | State change | leave: the system crossfades |
| A command repeated by keyboard (desktop) | none | leave (judgment from filter 1, no source) |
| An endless idle loop with no state behind it | none | remove (R13); a progress or live indicator is exempt |

## 5. Spec

The project's own motion tokens win (SKILL.md § Project truth wins): reuse a duration or curve it has before adding one. A verdict that needs a new one says so, and the count stays at three durations and two curves (C15) or names the value it replaces.

When the project has none, the default set below, which is this skill's choice and not a source's:

- **Durations**: `fast` 100 ms, `base` 200 ms, `slow` 300 ms. Exit at about three quarters of the entry. A moment that needs more (up to 500 ms) is a Persuade signature and says so.
- **Curves**: one for movement with an end point, Material's standard `cubic-bezier(0.2, 0, 0, 1)`; one spring for anything a finger drives or can interrupt.
- **Reduced path**: a crossfade of `fast` or a cut.
- **Feedback does not bounce**: use the damped end of a spring (damping near 1, or the platform's low-bounce preset). Judgment from HIG's "brief and precise", not a measured rule.

What the sources say, for choosing outside the default:

- NN/g: most animations run 100 to 500 ms; about 100 ms for simple feedback such as a toggle; 200 to 300 ms for a large change such as a modal; take the shortest time that does not jar, since animations are far more often too long than too short; entering a little slower than exiting (a popup 300 ms in, 200 to 250 ms out); the further it travels, the smoother it has to be. R13 caps feedback at about 0.5 s.
- Material (the Android library's motion doc): 16 duration steps from 50 to 1000 ms, longer as the area covered grows. Easing: standard `(0.2, 0, 0, 1)`, entering `(0, 0, 0, 1)`, exiting `(0.3, 0, 1, 1)`. Springs come in three speeds, each as spatial (position, size) and effects (color, opacity): spatial damping 0.9 with stiffness 1400 for small components, 700 for ones that cover part of the screen, 300 for full screen; effects damping 1, so a fade or a color change never overshoots. A pressed button takes two springs: spatial for its shape, effects for its color.
- Web: animate `transform` and `opacity`, which the browser can run off the main thread; width, height, top and left trigger layout (web.dev).

## 6. Evidence

- A duration claim cites a measure: the animation's timing read from the page, or the first and last frame that changed in a film (±1 frame, about 17 ms at 60 fps). "Feels fast" is not evidence.
- A moment the app cannot reach in the run (a login, a failing network the run cannot bring about) keeps its verdict from code and is marked **not verified**.
- Feel, haptics and frame rate on a real device are outside what a simulator, an emulator or a browser shows; the report lists them.
- Skeletons and perceived speed: the studies disagree (Viget 2017 found a skeleton screen judged slower than a spinner; a 2018 study found the reverse for perceived speed). The skill asks for the placeholder's shape (C8) and promises no speed.

## 7. Sources

Fetched and read for the facts used here (not only through search results): Apple HIG, Motion (whole page); NN/g, Animation Duration (the passages on duration, easing and frequency); the Material Components for Android motion doc (the `Motion.md` of its repository: springs, easing, durations); Apple's pages for `accessibilityReduceMotion`, `contentTransition`, `numericText`, `navigationTransition`, `matchedTransitionSource`, `sensoryFeedback`, `symbolEffect`, `scrollTransition`, `PhaseAnimator`; developer.android.com for Compose animation (`AnimatedVisibility`, `AnimatedContent`, `animateContentSize`, `animateItem`, shared elements, `MotionScheme`) and predictive back; MDN for `@starting-style`, `animation-timeline`, `interpolate-size`, `prefers-reduced-motion` and the View Transition API; web.dev, animations and performance.

Known from summaries only, cited as such: WWDC18 803 (redirectable, interruptible gestures), WWDC24 10145 (the zoom transition), the W3C Understanding pages of WCAG 2.3.3 (animation from interactions, AAA) and 2.2.2 (pause, stop, hide; motion that starts by itself), Viget's and the 2018 skeleton-screen studies.
