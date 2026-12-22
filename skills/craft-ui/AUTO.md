# Auto

`/craft-ui` with no request: find what the project needs, propose it once, run the stage the user picks. Loaded by [SKILL.md](SKILL.md) § Routing only when the request is empty. This file chooses the verb; the verb's own flow does the work, unchanged.

Until the user answers step 3, nothing is edited, built, captured or delegated to a subagent. The probes write to a temporary `<run>` folder (the session scratchpad, else `mktemp -d`), never into the repo.

## 1. A run left open

Look in `${XDG_STATE_HOME:-$HOME/.local/state}/craft-ui/*/state.md`. A run belongs to this project when its state names this repo's path; one that names no path belongs when the commit it records is in this repo (`git cat-file -e <commit>`). Read the file to its **last** entry: later lines supersede an earlier "next step". A run is open when that entry waits for the user (a sketch to pick, an identity to approve) or names a step not done; one that says it is done is not. Nor is one the repo has overtaken: `DESIGN.md` or a later commit already holds the outcome it waits for. Name it in one line under step 3's table, leave its folder alone, and diagnose.

An open run comes first. Say what it is, its date, what it waits for and how many commits the repo has moved since, then ask: resume it (recommended), or leave it and diagnose. Resuming is `identity <run folder>`, or, when only the approval is left, IDENTITY.md § Hand-off from the offer on.

A `motion` run lives in the session that made it: one that waits for approval in this conversation is open too.

## 2. Diagnose

Detect the profile ([PROFILES.md](PROFILES.md)) and read its `PROFILE.md` (`## Platforms`, `## Identity`, `## Sweep`). Read `DESIGN.md` and the design sections of `AGENTS.md` / `CLAUDE.md`. Then, on every source folder that draws a shipped screen (a companion app or a container app in its own folder included; name any left out):

```bash
<profile-dir>/scripts/tokens.sh <app source dirs> > <run>/tokens.tsv
<profile-dir>/scripts/<scanner> <app source dirs> > <run>/scan.txt    # the profile's ## Sweep command; append one run per platform with its own command
# candidates per file: floor, reflex, file, gates
sed -nE 's/^(.+:[0-9]+)  \[([FR][0-9]+) .*/\2 \1/p' <run>/scan.txt | sort -u | awk '
  { g = $1; f = $0; sub(/^[^ ]+ /, "", f); sub(/:[0-9]+$/, "", f); all[f]; if (g ~ /^F/) F[f]++; else R[f]++; if (!seen[f, g]++) G[f] = G[f] " " g }
  END { for (f in all) printf "%d\t%d\t%s\t%s\n", F[f], R[f], f, G[f] }' | sort -t "$(printf '\t')" -k1,1nr -k2,2nr
```

Read the counts so:

- **By screen, not by file.** A screen is its view plus the components and the view model only it uses. A hit in a file no screen draws or drives (a network service, a cache, a logger) is no screen's candidate. Copies of one page (its translations, the page a build generates) are one screen, and its file is the source the build reads.
- **Open the hits before citing them.** For each screen about to be proposed, read the lines its Floor hits name, and drop the ones the code already answers or `DESIGN.md` § Waivers covers. What is left are still **candidates**: write "3 F16 candidates", never "3 errors".
- **Once each.** When an identity or migration stage is proposed, the F1 and R17 literals count there, not on the screens.

Then the stages, in this order. A stage with no signal is left out.

| Stage | Signal | Runs |
|---|---|---|
| First screen | no screen in the code | ask what the first screen is, and on which stack when the repo does not say, then `build` |
| Identity | no `## Identity` in `DESIGN.md` and no written rules elsewhere that name the palette and the type | `identity`; the reason cites the literal shares of the `#` lines |
| Migration | `## Identity` has a migration plan, and `tokens.tsv` shows steps not done (a token it defines is missing, a value it removes still has uses) | no verb applies it yet: list the open steps as **not automated**, and never offer it as the stage to run |
| Screens | Floor candidates left, then Reflex | `refine <screen>`, one stage per screen, at most three, most Floor first |
| Motion | F7 or R13 candidates, or more than three durations or two curves in the `motion` rows (C15) | `motion <screen>` on the screen with most of them |

Never propose `identity new`: only the user asks for one. With no signal at all, say that reading the code found nothing, which is not a pass, and offer `audit` of the entry screen, the look at the running app this step did not take. The `generic` profile has no scanner and no `tokens.sh`: say so, take only the Identity signal from `DESIGN.md`, and offer the same `audit`.

## 3. Propose, once

One table: number, stage, target with its file, why (with its numbers), cost, whether it edits code. Under it, what the diagnosis could not see (it read code, it did not open the app) and any target file with uncommitted changes.

**Cost**: `identity` as IDENTITY.md § Budget estimates it (screens × platforms × 60k tokens, five screens by default). No other verb has been measured: write "not measured", never a guess. When a token budget is stated and the estimate passes it, say that the run goes in batches.

Then one question, through the harness's question tool when it has one: run stage 1 (recommended), run another by number, or stop. A run with no user to ask prints the table and ends there.

The answer starts that verb on that target and nothing else. It does not approve what the verb itself stops for (an identity's direction, writing `DESIGN.md`, motion verdicts).

## 4. After the stage

The verb's hand-off stands as written. Add one line: the next stage of the table and that `/craft-ui` picks it up. Do not start it: the next call diagnoses again, on the code as the stage left it. A stage that ended **not ready** is still the next stage.
