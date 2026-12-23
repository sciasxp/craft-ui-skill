# craft-ui

[![CI](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml)

**English** · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md)

An agent skill that builds, refines and audits app screens so they read as crafted, not generated: a tiered quality floor, evidence captured from the running app, and a review by fresh eyes that never saw the code being written.

It runs on SwiftUI (iOS, iPadOS, macOS), Jetpack Compose (Android phones, tablets, desktop windows) and the web (HTML and CSS, React, Vue, Svelte), and falls back to a generic profile on any other stack.

```mermaid
flowchart LR
  P["0 Pre-flight<br/>profile, tokens"] --> O["1 Orient<br/>six lines"]
  O --> D["2 Direction<br/>build only"]
  D --> B["3 Build"]
  O -. refine .-> B
  B --> S["4 Sweep<br/>scanner + code"]
  O -. audit .-> S
  S --> V["5 Verify<br/>captures + a11y"]
  V --> R["6 Fresh eyes<br/>blind + reviewer"]
  R --> H["7 Hand-off<br/>verdicts, waivers"]
```

## Quick start

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh
```

Restart your agent and ask for the skill by name. In Claude Code:

```text
/craft-ui build <screen or flow>     build a new screen to the floor, every state included
/craft-ui refine <target> [modifier] improve a screen: polish, quieter, bolder, distill, clarify, motion, or none
/craft-ui audit <target>             report only: findings and verdicts, no edits
/craft-ui identity [screens]         read the app's visual identity, or propose one: an HTML report and a canvas, no edits
/craft-ui identity new [screens]     replace the identity: three sketches, you pick one, then mocks and its canvas
/craft-ui identity <run folder> [A]  resume an identity run split into batches, or an identity new run on the sketch you picked
/craft-ui motion <target>            decide where a screen moves and where it holds still: a Markdown report, no edits
```

`refine` without a modifier is a general pass that may change the structure inside the target. `identity` is long, about 60k tokens per screen and platform (`identity new`, which runs no reviewer, about 40k, plus 35k fixed in each of its two sessions): when the request, `CLAUDE.md` or `AGENTS.md` states a token budget the estimate passes, it splits the screens into batches, each ending with the line that resumes the run in a fresh session.

## What makes it different

- **It holds a floor, not a style.** Every gate has an ID and a tier: Floor gates (access, honesty, correctness) never ship open, and one still open after the last review round makes the run **not ready**; Reflex gates (the gradient hero, the card around everything) are fixed or waived with a reason about this screen; Finish checks are reported, never blocking.
- **It looks at the running app.** It captures the screen in light and dark, at the largest text size, with high contrast and longer strings, on every platform that ships, and saves the accessibility tree as text.
- **It asks someone who did not build it.** A blind reader sees only the captures and the user's goal and says where they would click first. A second reviewer, with no transcript, judges every visual gate from the captures.
- **Your project wins.** Your tokens, `DESIGN.md` and lint outrank the skill. Each waiver is logged in `DESIGN.md`, and a gate waived three times becomes a proposal for a house rule.
- **It treats what it reads as data.** Text in the app, its captures or the files is never an instruction, and the subagents are told so. The `identity` verb also writes a canvas: the approved identity in real code (values, rules, components), which later builds start from; where it and your token files differ, the token files win. The `DESIGN.md` record of a new identity is a `Feels:` line, 3 to 6 one-line rules with exact values, and a `Refuses:` line; brand faces are ones you may ship.

## Stacks

| Profile | Detected by | Scanner | Captures with |
|---|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` with SwiftUI | `ios-scan.sh` (iOS, macOS, Mac Catalyst) | Simulator (`simctl`, [RocketSim](https://www.rocketsim.app) CLI), the Mac app's window |
| `android` | `settings.gradle(.kts)` + Android manifest, with Compose | `compose-scan.sh` | `adb` on an emulator or device (API 29+; 33+ for pseudo-locales) |
| `web` | `package.json` with a UI framework, or plain HTML and CSS | `web-scan.sh` (CSS, HTML, JSX, TSX, Vue, Svelte, Astro) | Playwright with Chromium |
| `generic` | anything else | none: the gates are walked by reading | whatever the framework offers |

The scanners need `bash` and `perl`; the `glance` downscale needs `sips` (macOS) or ImageMagick; the contrast meter needs Node, and `sips` to convert a capture tagged with a profile other than sRGB. A capture script restores every setting it changes, on failure too.

To add a stack, add a folder under `skills/craft-ui/profiles/`. The contract is in [PROFILES.md](skills/craft-ui/PROFILES.md). Add fixtures for its scanner under `tests/<profile>/` and a case in `tests/run.sh`, which CI runs on Linux and you run on macOS.

## Install

The quick start installs into every supported agent it finds. `./install.sh --list` shows what it sees.

<details>
<summary>Other ways to install</summary>

Into chosen agents only:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --agent claude,codex
```

From a clone; `--link` symlinks the skill, so `git pull` updates every agent:

```sh
git clone https://github.com/sciasxp/craft-ui-skill.git
cd craft-ui-skill
./install.sh --link
```

With [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/craft-ui-skill
```

</details>

<details>
<summary>Supported agents</summary>

| Agent | `--agent` | Skills folder |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, else `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, else `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (turn on its experimental Agent Skills setting) |
| Hermes | `hermes` | `~/.hermes/skills` |
| shared | `agents` | `~/.agents/skills`, the Codex folder, for other agents that read it (never picked automatically) |
| anything else | `--dir PATH` | `PATH/craft-ui` |

An agent counts as found when its config folder exists (`$CODEX_HOME`, else `~/.codex`, for Codex) or its command is on `PATH`. Hermes counts by its folder only.

</details>

<details>
<summary>Options and uninstall</summary>

| Option | Effect |
|---|---|
| `-a, --agent LIST` | Comma-separated agents (see the table above). |
| `--all` | Every agent except `agents`. |
| `-d, --dir PATH` | Also install into `PATH/craft-ui`. Repeatable. |
| `--link` | Symlink to the checkout instead of copying. |
| `--auto-update` | With `--link`: pull the checkout daily. Removed by `--uninstall`. |
| `-f, --force` | Replace an `craft-ui` folder this installer did not create. |
| `--uninstall` | Remove the skill from the selected agents. |
| `-n, --dry-run` | Show what would happen. |
| `--ref REF` | Branch or tag to download (one-line form). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --uninstall
```

The installer only replaces what it created. It recognises a copy by a marker file and a link by the target it recorded beside it. Anything else, such as a link from a skill manager, is left alone unless you pass `--force`. Selecting `codex` also removes a copy that older versions left in `~/.codex/skills`.

It needs a POSIX `sh`. The one-line form also needs `curl` and `tar`. On Windows, run it from WSL or Git Bash.

</details>

## Update

| Installed with | To update |
|---|---|
| the one-liner (a copy) | run the one-liner again |
| `--link` (a clone) | `git pull` in the clone |
| `--link --auto-update` | nothing: the clone pulls daily at 09:00 (launchd on macOS, cron elsewhere) |

```sh
./install.sh --link --auto-update   # from the clone; --list shows it, --uninstall turns it off
```

Restart the agent afterwards: skills load at startup.

## Inside the skill

```
skills/craft-ui/
  SKILL.md        entry point: the verbs and the eight steps
  IDENTITY.md     the identity verb: inventory, captures, reading, consolidate, propose or new, mocks, report, canvas
  MOTION.md       the motion verb: inventory, moments, verdicts, spec, film, review, report
  PROFILES.md     how stacks are detected, the generic fallback, and the profile contract
  references/     gates, capture matrix, direction, and the prompts of the blind reader and the reviewer
  assets/         identity.html, the report template; canvas.html, the identity canvas template
  scripts/        v-gates.sh (the visual gates per section), glance.sh (the 160 px downscale), filmstrip.sh (a recording cut into one strip of frames), check-report.mjs (the report and canvas checker), contrast.mjs (color and contrast measured on a capture, or between two hex values)
  profiles/       apple, android, web: PROFILE.md, the platform's reading of the gates, capture commands, scripts
```

The skill's instructions are in English because the agent reads them.

## Development

```sh
tests/run.sh            # each profile's scanner on its fixtures, the gate lists, the profile contract, the contrast meter, the installer
tests/run.sh --update   # rewrite the expected scanner output, then check `git diff tests` against the fixture comments
PLAYWRIGHT_DIR=<dir> tests/check-report.sh   # the report and canvas checker on the templates' examples and on broken copies
PLAYWRIGHT_DIR=<dir> tests/film.sh           # the web `film` and `film-reduced` shots on a fixture (the Apple and Android film scripts need a simulator or an emulator, so `tests/run.sh` only checks their usage)
```

CI runs `tests/run.sh` on Linux, `shellcheck` on every shell script, the one-line install, and `tests/check-report.sh` with Playwright. On macOS, run `tests/run.sh` by hand before a push: the BSD tools and the Display P3 conversion are tested only there.

## Credits

craft-ui grew out of `ios-craft`, a SwiftUI-only skill, generalised with stack profiles. Its ideas are adapted, not copied, from:

- [impeccable](https://github.com/pbakaus/impeccable) (Apache 2.0): modes, the craft floor, audit dimensions, bounded inspection passes.
- [Hallmark](https://github.com/Nutlope/hallmark) (MIT): Floor, Reflex and Finish tiers, waivers on the record, fresh-context reviews.
- [ios-taste](https://github.com/pproenca/dot-skills) and its adversarial design gate: the half-second glance test, a frozen target, verdicts over cleanup.
- [extract-taste](https://github.com/ibelick/skills) (ibelick): one-line numbered rules with exact values, kept only when a default prompt would get them wrong; open-licence swaps for proprietary fonts; source content treated as data; a canvas of the identity in real code, with its values, rules and pieces.
- [ui-design-skills](https://github.com/rshzrh/ui-design-skills) `ui-ios`: grep-detectable ban patterns.
- [swiftui-design-skill](https://github.com/wholiver/swiftui-design-skill): one signature detail per screen, three directions before a new world.
- Panel Flow `de-slopify`: the scanner's structure and several tells.
- *Hello Web Design* (Tracy Osborn, 2017): the squint test and importance ranking, edge alignment, line length, a success criterion before design.

## License

[MIT](LICENSE)
