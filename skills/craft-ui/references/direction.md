# Direction

How much to invent, and how to decide it. Read at `build` step 2, and for § 4 at `identity` steps 4b and 4c.

## 1. Decide what is already true

The incumbent world is evidence: the project's tokens and themes, its sibling screens, its icon set, its motion. The platform is also true: navigation model, system controls, gestures. Missing `DESIGN.md` does not make a project greenfield.

## 2. Choose the amount of invention

- **Extend** (the default): a new screen inside an existing app. Reuse its components and tokens; the only new decision is this screen's glance and signature.
- **New surface in an established world**: onboarding, a paywall, a widget, a landing page, a first-run empty state. Same tokens, more expression: Persuade mode may spend the signature on type scale, color or a hero image.
- **New world**: a greenfield app, or the user asked for a redesign. Only here do you pick palette, type and texture. Go to § 4.

## 3. The screen decides its shape

Let the content build the structure: what the user must see, understand and do, in that order. Then:

- **Show the content, not a description of it.** A library shows covers; a timer shows time; a balance shows the number. The glance is the content.
- **Operate earns familiarity.** Lists, forms and system navigation are virtues on task surfaces. The failure mode there is strangeness without purpose, not plainness.
- **A desktop window is a different surface, not a bigger phone.** When both ship, share the model and the tokens and decide the structure per platform (the profile's `## Direction` says how its platforms differ): sidebar, toolbar, inspector and menus on the desktop; tab or navigation bar and push navigation on the phone; list and detail side by side on a tablet. Desktop content earns density and a capped reading width; stretching the phone column across the window is the failure. The glance and signature may differ per platform.
- **Experience lets the content lead.** Chrome recedes and returns on demand; the screen edge belongs to the media.
- **One signature per screen**, at full effort: a transition that carries meaning, a typographic moment, a piece of data shown better than anyone else shows it. Decoration spread evenly is not a signature.
- **Real content in the build.** Real titles, real lengths, the longest name, the empty case. Placeholder content hides layout bugs and produces generic shapes.

## 4. New world only

1. Picture the app this prompt gets without trying, then its obvious twist. Neither ships. The profile's `## Direction` describes that app on each of its platforms. A reference app the profile names lends its structure; its look may be the obvious twist, and then the direction cites it for structure and refuses its look.
2. Sketch three directions as far apart as you can make them, two lines each: the idea (true of this app and no other) and how it looks (ground, ink, accent, type). Present them and let the user choose. Build the one a design lead would fight for, never the safest. The `identity` verb proposes two, one recommended, for an app whose identity is absent or drifting (IDENTITY.md step 4b); asked for a new one (step 4c), it sketches three and the user chooses.
3. Pick light, dark or both from the use scene (who, where, what ambient light), not from the category.
4. Type and color: the profile's `## Direction` names the platform's UI face and defaults. The platform face carries the UI; a brand face may own display moments only, and it is one the project may ship: an open-licence face, or one it already licenses. A reference app's proprietary face stays in the reference line; the direction names the closest open face instead and says it is a swap. Never link or copy the reference's font files. One accent with a job (interactive and selected states), a neutral ground with a second, slightly shifted neutral for grouped layers.
5. Record the world in `DESIGN.md` so the next screen extends it instead of reinventing it: the tokens, then a `Feels:` line, 3 to 6 numbered rules and a `Refuses:` line. A rule is one line (130 characters at most) with an exact value: a number for type, color, borders or timing ("Headings 600 at 28/32, tracking -0.02em"), a quoted string for voice ("Add habit", never "Create new habit"); layout goes as shares and relations ("one text column ≈ 45% of the width"), never coordinates, so it fits a screen the app does not have yet. A rule earns its place only if the app the profile's `## Direction` says a prompt gets without trying would get it wrong; cut the rules that app already follows.
