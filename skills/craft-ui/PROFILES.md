# Profiles

The process (SKILL.md), the gates, the review and the blind pass hold on any UI stack. Everything that depends on the platform (how to tell what ships, the tokens, the scanner, the capture commands, the accessibility evidence, the platform's reading of each gate) lives in a **profile**: one folder under `profiles/` per stack. A run detects its profile(s) in step 0 and reads only those.

## Registry

| Profile | Folder | Matches when the repo holds |
|---|---|---|
| `apple` | [profiles/apple/](profiles/apple/PROFILE.md) | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml` (XcodeGen) or `Project.swift` (Tuist), with SwiftUI sources |
| `android` | [profiles/android/](profiles/android/PROFILE.md) | `settings.gradle(.kts)` plus `AndroidManifest.xml` or a module applying `com.android.application`, with Jetpack Compose sources |
| `web` | [profiles/web/](profiles/web/PROFILE.md) | `package.json` with a UI framework (React, Vue, Svelte, Angular, Solid, Astro) or plain `*.html` with CSS |

## Detect

Run from the repo root:

```bash
find . -maxdepth 4 \( -name .git -o -name node_modules -o -name build -o -name .build -o -name DerivedData -o -name Pods -o -name .gradle -o -name dist \) -prune -o \
  \( -name '*.xcodeproj' -o -name '*.xcworkspace' -o -name Package.swift -o -name project.yml -o -name Project.swift \
     -o -name 'settings.gradle*' -o -name AndroidManifest.xml -o -name package.json -o -name pubspec.yaml -o -name index.html \) -print
grep -rlE 'import SwiftUI' --include='*.swift' . 2>/dev/null | grep -vE '/(\.build|DerivedData|Pods)/' | head -3
grep -rlE 'androidx\.compose' --include='*.kt' --include='*.kts' --include='*.toml' . 2>/dev/null | grep -vE '/(build|\.gradle)/' | head -3
find . -name package.json -not -path '*/node_modules/*' -exec grep -lE '"(react|vue|svelte|@angular/core|solid-js|astro|next|nuxt)"' {} + 2>/dev/null | head -3
```

Then:

1. Every profile whose **Matches when** holds is active. Read its `PROFILE.md` in full, and its `gates.md` before the sweep.
2. Assign the target's files to one active profile by path (`iosApp/` → `apple`, `androidApp/` → `android`, `web/` → `web`). A request that names one screen on several stacks (the same screen on iPhone and Android) runs each profile on its own files; the review runs once per platform.
3. State the result in one line before going on: `Profile: apple (iOS 17, iPadOS 17, macOS 14)` or `Profiles: android (phone, tablet), web (desktop, mobile)`. Each platform comes from the profile's `## Platforms` table.

Done when: every target file names its profile, or `generic`.

## Generic fallback

No profile matches (a Flutter, React Native, Qt, GTK or game UI), or the target is a cross-platform app's shared UI: run anyway, as `generic`, and say so in the first line of the reply. A cross-platform app's `ios/` and `android/` folders hold native shells: they match `apple` and `android`, but those profiles apply only to native screens there.

- **Tokens**: find the project's theme (a `theme`, `tokens` or `design-system` folder); without one, the framework's own theme values.
- **Gates**: read [references/gates.md](references/gates.md) as written, in the framework's terms; take the sections of the nearest platform (a phone app `core`, a desktop app `core large desktop`).
- **Sweep**: no scanner. Walk every gate of class S and J by reading the code, and say in the hand-off that no scanner ran.
- **Verify**: capture the shots of [references/verify.md](references/verify.md) the way the framework allows (its device runner, an emulator, a browser for a web build), and name what could not be captured.

At the end, offer to write the missing profile from what the run learned.

## The profile contract

A `PROFILE.md` carries these sections, under these headings, so every step knows where to look:

| Section | Holds | Read by |
|---|---|---|
| `## Detect` | marker files, what the profile covers, what is out of scope | this file |
| `## Platforms` | one row per platform: how to tell it ships, its gate sections (`core`, `large`, `desktop`), its scanner run and its capture section | SKILL.md steps 0, 4, 5, 6 |
| `## Project rules` | where the build commands, the deployment targets and the design rules live | SKILL.md step 0 |
| `## Tokens` | what "project tokens" means on this stack, and the semantic system values when the project has none | gates.md, SKILL.md step 3 |
| `## Identity` | the `tokens.sh` command, where the token definitions live, what it reads as system and what it cannot read, the captures per screen | IDENTITY.md |
| `## Motion` | the token source for motion, the animation APIs and their minimum system, the reduced path, what the evidence can and cannot show | MOTION.md |
| `## Direction` | the reference apps or sites per problem, the app a prompt gets without trying (the reflex to refuse), the platform's type and color defaults | references/direction.md |
| `## Build` | specialist skills to hand API detail to, and the platform's escape hatches | SKILL.md step 3 |
| `## Sweep` | the scanner command per platform, its environment, how to classify a hit | SKILL.md step 4 |
| `## Verify` | how the shots of references/verify.md map to the profile's `verify.md` | SKILL.md step 5 |
| `## Accessibility evidence` | the text files step 5 saves and how the reviewer reads them | references/review.md |

Beside it, the profile folder holds `gates.md` (the platform's reading of every gate that changes, and which gates are n/a), `verify.md` (the capture commands) and `scripts/` (the scanner, `tokens.sh` and the capture scripts).

## Adding a profile

1. Create `profiles/<name>/PROFILE.md` with every section of the contract, `gates.md` and `verify.md`.
2. Add `scripts/` with a read-only scanner that prints `file:line  [GATE label]  snippet` and a count per gate, masks previews and code that never ships, and skips tests, build output, dependencies and the token folders. Add `tokens.sh`, read-only, with the TSV of references/identity.md § The inventory. Add its fixtures and expected output under `tests/<name>/` and a case in `tests/run.sh`.
3. Add a row to the [registry](#registry) and its marker files to the detect probe.
4. Run `audit` on a real screen of that stack. Done when the profile line names the new profile, the scanner runs clean on the fixtures, and every shot the verb asks was captured or named as not capturable.
