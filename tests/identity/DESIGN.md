# Design

## Identity

The `canvas.html` example of the skill, as `DESIGN.md` records it (IDENTITY.md § Hand-off): tests/check-report.sh checks the canvas against this file with `--design`.

| Token | Light | Dark |
|---|---|---|
| ground | #fffdf8 | #1a1714 |
| surface | #f4efe6 | #26221d |
| ink | #1f1b16 | #f2ece3 |
| ink-2 | #5c544a | #b9afa2 |
| line | #e2d9cb | #3a342d |
| accent | #b4441c | #f08a5d |
| on-accent | #ffffff | #1a1714 |
| danger | #b3261e | #ff8a80 |

**Feels:** warm paper written on by hand each day; quiet until a habit is done

1. Ground #fffdf8, ink #1f1b16 and #5c544a; dark ground #1a1714; never pure black or pure white text
2. Titles in the serif at 700, 30/34; body in the system face, 15/22 at 400; counts in tabular figures
3. One accent, rust #b4441c (dark #f08a5d), only for done and the primary action
4. One radius, 10 px, on lists, fields and buttons; pills only for toggles; no shadows
5. Motion 200 ms ease-out on color and position, nothing moves more than 20 px; none with reduced motion

**Refuses:** purple, glow, cards with shadows, gradients, title case

Canvas: [design/canvas.html](design/canvas.html)
