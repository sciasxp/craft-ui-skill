#!/usr/bin/env bash
# Regression tests: each profile's scanner on tests/<profile>/fixtures, diffed against tests/<profile>/expected/<case>.txt;
# the v-gates lists; then an install.sh smoke test in a throwaway HOME. Exit 1 on any failure.
# Usage: tests/run.sh            run everything
#        tests/run.sh --update   rewrite the expected scanner output (then read `git diff tests`: the fixtures say in
#                                comments what each line must produce, and the new output must still match them)
set -uo pipefail
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 LC_ALL=C   # C: the scanners sort file names the same on Linux and macOS

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SK="$ROOT/skills/craft-ui"
update=0
[[ "${1:-}" == "--update" ]] && update=1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fail=1; }

# scanner cases: profile | case name | scanner script | environment | fixture folder (default fixtures)
cases=(
    "apple|ios|ios-scan.sh|PLATFORM=ios"
    "apple|macos|ios-scan.sh|PLATFORM=macos"
    "apple|catalyst|ios-scan.sh|PLATFORM=catalyst"
    "apple|all|ios-scan.sh|PLATFORM=all"
    "apple|helper|ios-scan.sh|PLATFORM=ios REDUCE_MOTION_HELPERS=motionAware"
)
[[ -x "$SK/profiles/android/scripts/compose-scan.sh" ]] && cases+=("android|compose|compose-scan.sh|")
[[ -x "$SK/profiles/web/scripts/web-scan.sh" ]] && cases+=("web|web|web-scan.sh|")
# identity inventory: tokens.sh on its own fixtures
for prof in web android apple; do
    [[ -x "$SK/profiles/$prof/scripts/tokens.sh" ]] && cases+=("$prof|tokens|tokens.sh||tokens")
done

for c in "${cases[@]}"; do
    IFS='|' read -r prof name scan envs dir <<<"$c"
    read -ra env <<<"$envs"
    exp="$ROOT/tests/$prof/expected/$name.txt"
    actual="$(cd "$ROOT/tests/$prof/${dir:-fixtures}" && env -u MIN_IOS -u MIN_MACOS -u IOS_SCAN_EXCLUDE -u REDUCE_MOTION_HELPERS \
        -u SCAN_EXCLUDE ${env[@]+"${env[@]}"} "$SK/profiles/$prof/scripts/$scan" . 2>&1)"
    if [[ $update -eq 1 ]]; then
        mkdir -p "$(dirname "$exp")"; printf '%s\n' "$actual" >"$exp"; echo "updated $prof/$name"
    elif [[ ! -f "$exp" ]]; then
        bad "$prof/$name: no expected file (run with --update, then review it)"
    elif diff -u "$exp" <(printf '%s\n' "$actual") >/dev/null; then
        ok "scan $prof/$name"
    else
        bad "scan $prof/$name"; diff -u "$exp" <(printf '%s\n' "$actual") | sed 's/^/     /'
    fi
done
[[ $update -eq 1 ]] && exit 0

# v-gates: core holds the phone gates; desktop adds the window gates; a bad section is refused
core=$("$SK/scripts/v-gates.sh" | tr '\n' ' ')
all=$("$SK/scripts/v-gates.sh" core large desktop | tr '\n' ' ')
if [[ "$core" == "F2 F3 F5 F6 F8 R25 C2 C4 C5 C8 C12 C13 " ]]; then ok "v-gates core"; else bad "v-gates core: $core"; fi
if [[ "$all" == "$core"'R19 R23 F14 F15 R21 ' ]]; then ok "v-gates core large desktop"; else bad "v-gates all: $all"; fi
if "$SK/scripts/v-gates.sh" phone 2>/dev/null; then bad "v-gates accepts an unknown section"; else ok "v-gates refuses an unknown section"; fi

# SKILL.md step 6 passes the reviewer the same inputs review.md expects (the bold keys of both lists)
ks=$(awk '/^- \*\*Then the reviewer/,/^- \*\*It returns/' "$SK/SKILL.md" | sed -nE 's/^  - \*\*([^*]+)\*\*.*/\1/p' | sort)
kr=$(awk '/^\*\*Inputs, and nothing else/,/^\*\*Frozen target/' "$SK/references/review.md" | sed -nE 's/^- \*\*([^*]+)\*\*.*/\1/p' | sort)
if [[ -n "$ks" && "$ks" == "$kr" ]]; then ok "reviewer inputs of SKILL.md match review.md"
else bad "reviewer inputs differ (< SKILL.md, > review.md): $(diff <(printf '%s\n' "$ks") <(printf '%s\n' "$kr") | grep '^[<>]' | tr '\n' ' ')"; fi

# tokens.sh on a folder with nothing in it still prints one # line per kind, every count 0
E=$(mktemp -d)
for prof in web android apple; do
    n=$(bash "$SK/profiles/$prof/scripts/tokens.sh" "$E" | grep -c '^# [a-z]*: 0 token (0 uses), 0 system (0 uses), 0 literal (0 uses)')
    if [[ $n == 8 ]]; then ok "tokens.sh $prof: a kind with no row keeps its # line"; else bad "tokens.sh $prof: $n of 8 kinds print a # line at zero"; fi
done
rmdir "$E"

# build and refine read the identity canvas: § Verbs sends both through step 0 and build through step 2, step 0 reads the
# canvas DESIGN.md § Identity links, step 2 holds it as the incumbent world, and the identity hand-off writes that link
# and the canvas as design/canvas.html (the example DESIGN.md of tests/identity carries the link)
steps() {   # the Steps column of a verb's row in SKILL.md § Verbs, one step per line
    local p a b ps
    IFS=',' read -ra ps <<<"$(awk -F'|' -v v="\`$1 " 'index($2, v) == 2 { sub(/\(.*/, "", $3); print $3 }' "$SK/SKILL.md")"
    for p in "${ps[@]}"; do read -r a _ b _ <<<"$p"; [[ $a =~ ^[0-9]+$ ]] && seq "$a" "${b:-$a}"; done
}
section() { awk -v h="$2" 'index($0, h) == 1 { on = 1; next } on && /^##/ { exit } on' "$1"; }
bs=$(steps build); rs=$(steps refine)
if grep -qx 0 <<<"$bs" && grep -qx 2 <<<"$bs" && grep -qx 0 <<<"$rs"; then ok "canvas: build runs steps 0 and 2, refine step 0"
else bad "canvas: § Verbs gives build steps $(tr '\n' ' ' <<<"$bs")and refine steps $(tr '\n' ' ' <<<"$rs")"; fi
s0=$(section "$SK/SKILL.md" '### 0. Pre-flight'); s2=$(section "$SK/SKILL.md" '### 2. Direction')
if grep -q 'identity canvas' <<<"$s0" && grep -qF "\`DESIGN.md\` § Identity" <<<"$s0"; then ok "canvas: step 0 reads the canvas DESIGN.md § Identity links"
else bad "canvas: step 0 does not read the canvas from DESIGN.md § Identity"; fi
if grep -q 'identity canvas, it is the incumbent world' <<<"$s2"; then ok "canvas: step 2 holds it as the incumbent world"
else bad "canvas: step 2 does not hold the canvas as the incumbent world"; fi
ho=$(section "$SK/IDENTITY.md" '## Hand-off')
if grep -q 'a link to the canvas' <<<"$ho" && grep -qF "\`design/canvas.html\` beside \`DESIGN.md\`" <<<"$ho" \
    && grep -qF '](design/canvas.html)' "$ROOT/tests/identity/DESIGN.md"; then ok "canvas: the identity hand-off writes design/canvas.html and its link"
else bad "canvas: IDENTITY.md § Hand-off or tests/identity/DESIGN.md lacks design/canvas.html or the link to it"; fi

# routing: a request in plain words reaches every verb of § Verbs, the hint names each, and its example modifiers exist
rt=$(section "$SK/SKILL.md" '## Routing'); vb=$(section "$SK/SKILL.md" '## Verbs'); miss=
runs=$(awk -F'|' '{ print $3 }' <<<"$rt")
while read -r v; do
    grep -qE "\`${v}[ \`]" <<<"$runs" || miss+=" $v"
    grep -q "^argument-hint:.*$v" "$SK/SKILL.md" || miss+=" hint:$v"
done < <(sed -nE 's/^\| `([a-z]+) .*/\1/p' <<<"$vb")
for m in quieter clarify; do grep -qF "\`$m\`" <<<"$rt" && grep -qF "**$m**" <<<"$vb" || miss+=" $m"; done
if [[ -n "$rt" && -n "$vb" && -z "$miss" ]]; then ok "routing: plain words reach every verb of § Verbs"
else bad "routing: SKILL.md § Routing or the argument-hint lacks:$miss"; fi

# auto: an empty request reaches AUTO.md, every stage it runs is a verb of § Verbs, a run's state names its repo, and the
# per-file count of its step 2 (run here as written) reads the scanner's output
at="$SK/AUTO.md"; miss=
grep -qF '[AUTO.md](AUTO.md)' "$SK/SKILL.md" || miss+=" the link in SKILL.md"
grep -qF "the repo's absolute path" "$SK/IDENTITY.md" || miss+=" the repo path in IDENTITY.md § State"
stages=$(section "$at" '## 2. Diagnose' | awk -F'|' 'NF > 4 { print $4 }' | grep -oE "\`(build|refine|audit|identity|motion)[ \`]" | tr -d "\` " | sort -u)
for v in build identity motion refine; do grep -qx "$v" <<<"$stages" || miss+=" stage:$v"; done
while read -r v; do grep -q "^| \`$v " <<<"$vb" || miss+=" no verb:$v"; done <<<"$stages"
AT=$(mktemp -d); cp "$ROOT/tests/web/expected/web.txt" "$AT/scan.txt"
awk '/^sed -nE/ { on = 1 } on && /^```/ { exit } on' "$at" | sed "s|<run>|$AT|g" > "$AT/count.sh"
top=$(bash "$AT/count.sh" | awk -F'\t' '{ f += $1; r += $2 } NR == 1 { t = $3 } END { print t, f, r }')
want="./src/components/Card.tsx $(grep -cE '^[^ ]+:[0-9]+  \[F' "$AT/scan.txt") $(grep -cE '^[^ ]+:[0-9]+  \[R' "$AT/scan.txt")"
[[ "$top" == "$want" ]] || miss+=" count: got '$top', want '$want'"
rm -rf "$AT"
if [[ -z "$miss" ]]; then ok "auto: AUTO.md is linked, its stages are verbs and its count reads the scanner"
else bad "auto: missing or wrong:$miss"; fi

# identity new: SKILL.md offers it, § Path sends only the user's request to step 4c, IDENTITY.md has that step and
# direction.md § 4 knows the verb sketches three there
if grep -qF "| \`identity [new] " "$SK/SKILL.md" \
    && grep -q '^## 4c\. New' "$SK/IDENTITY.md" && grep -q "(\`identity new\`): \*\*new\*\* (IDENTITY.md step 4c)" <<<"$(section "$SK/references/identity.md" '## Path')" \
    && grep -q 'step 4c), it sketches three' "$SK/references/direction.md" \
    && grep -q "One exception: \`identity new\`" <<<"$(section "$SK/SKILL.md" '## Project truth wins')" \
    && grep -qF "\`/craft-ui identity <run> B\`" "$SK/IDENTITY.md"; then ok "identity new: SKILL.md (§ Verbs, Project truth wins), § Path, IDENTITY.md (step 4c, resume) and direction.md agree"
else bad "identity new: SKILL.md § Verbs or Project truth wins, references/identity.md § Path, IDENTITY.md § 4c or its resume, or direction.md § 4 lacks it"; fi

# motion verb: SKILL.md offers it, MOTION.md has its last step, its reference exists and every file it links resolves
if grep -qF "| \`motion <target>\` " "$SK/SKILL.md" \
    && grep -q '^## 8\. Report' "$SK/MOTION.md" && grep -q '^## Applying' "$SK/MOTION.md" && [[ -r "$SK/references/motion.md" ]] \
    && grep -qF '**motion** (apply the verdicts' "$SK/SKILL.md" && grep -qF "| \`refine motion\` |" "$SK/references/verify.md"; then ok "motion: SKILL.md (§ Verbs, the refine modifier), MOTION.md § Applying, verify.md and references/motion.md agree"
else bad "motion: SKILL.md § Verbs, MOTION.md § 8 or references/motion.md is missing"; fi
if grep -q '"film", "film-reduced"' "$SK/profiles/web/scripts/web-shots.mjs" && grep -q "^| \`film\`" "$SK/references/verify.md" \
    && grep -q "^| \`film\`, \`film-reduced\`" "$SK/profiles/web/verify.md" && [[ -x "$SK/scripts/filmstrip.sh" ]]; then ok "film: web-shots.mjs, verify.md (core and web) and filmstrip.sh agree"
else bad "film: web-shots.mjs, references/verify.md, the web verify.md or scripts/filmstrip.sh lacks it"; fi
if [[ -x "$SK/profiles/apple/scripts/ios-film.sh" ]] && grep -q "^| \`film\`, \`film-reduced\`" "$SK/profiles/apple/verify.md" \
    && ! ( ACT="" bash "$SK/profiles/apple/scripts/ios-film.sh" x y z 2>/dev/null ) && [[ "$(ACT="" bash "$SK/profiles/apple/scripts/ios-film.sh" x y z 2>&1)" == *"ACT is not set"* ]]; then ok "film: ios-film.sh is wired in apple verify.md and stops without ACT"
else bad "film: ios-film.sh, or its row in the apple verify.md, is missing or does not stop without ACT"; fi
if [[ -x "$SK/profiles/android/scripts/android-film.sh" && -x "$SK/profiles/android/scripts/android-tap.sh" ]] && grep -q "^| \`film\`, \`film-reduced\`" "$SK/profiles/android/verify.md" \
    && [[ "$(ACT="" bash "$SK/profiles/android/scripts/android-film.sh" x y z 2>&1)" == *"ACT is not set"* ]]; then ok "film: android-film.sh and android-tap.sh are wired in android verify.md and stop without ACT"
else bad "film: android-film.sh, android-tap.sh or the android verify.md row is missing, or the script does not stop without ACT"; fi
badlink=""
for f in "$SK/MOTION.md" "$SK/references/motion.md"; do
    while read -r l; do [[ -e "$(dirname "$f")/$l" ]] || badlink="$badlink ${f#"$SK"/}:$l"; done < <(grep -oE '\]\(([^)#]+\.md)' "$f" | sed 's/^](//')
done
if [[ -z "$badlink" ]]; then ok "motion: links of MOTION.md and references/motion.md resolve"; else bad "motion: broken links:$badlink"; fi

# every gate ID a profile reads exists in the core gates
ids=$(grep -oE '^\| [FRC][0-9]+ ' "$SK/references/gates.md" | tr -d '| ' | sort -u)
for g in "$SK"/profiles/*/gates.md; do
    unknown=$(grep -oE '^\| [FRC][0-9]+ ' "$g" | tr -d '| ' | sort -u | comm -23 - <(printf '%s\n' "$ids"))
    if [[ -z "$unknown" ]]; then ok "gate IDs of ${g#"$SK"/}"; else bad "${g#"$SK"/} reads unknown gates: $unknown"; fi
done

# every profile in the registry has the contract's sections
for p in "$SK"/profiles/*/PROFILE.md; do
    missing=""
    for s in Detect Platforms 'Project rules' Tokens Identity Motion Direction Build Sweep Verify 'Accessibility evidence'; do
        grep -q "^## $s\$" "$p" || missing="$missing [$s]"
    done
    if [[ -z "$missing" ]]; then ok "contract of ${p#"$SK"/}"; else bad "${p#"$SK"/} lacks$missing"; fi
done

# contrast.mjs on PNGs whose every pixel is known (tests/contrast/make-png.mjs says what each region must measure):
# the five row filters, 16-bit gray, a 4-bit palette, translucency, a region of one color; on macOS also a Display P3
# copy, converted back by sips and, with sips off the PATH, read unconverted
has() { if grep -qxF -- "$2" <<<"$3"; then ok "contrast: $1"; else bad "contrast: $1"; printf '%s\n' "$3" | sed 's/^/     | /'; fi; }
if command -v node >/dev/null 2>&1; then
    C=$(mktemp -d)
    M="$SK/scripts/contrast.mjs"
    node "$ROOT/tests/contrast/make-png.mjs" "$C"
    out=$(node "$M" "$C/rgba.png" 0,0,40,40:text 40,0,80,40:red 80,0,120,40:faded 0,35,5,40:flat 0,40,40,50:noise 2>&1)
    has "header names the size, sRGB and the translucent pixels" '# rgba.png 120x50 sRGB, 400 translucent pixels composited over white' "$out"
    has "text over its antialiasing, strays under 3 ignored" 'rgba.png|text|0,0,40,40|bg #FFFFFF 70%|fg #767676 25%|4.54:1|4.5 pass, 3 pass' "$out"
    has "saturated red" 'rgba.png|red|40,0,80,40|bg #FFFFFF 75%|fg #FF0000 25%|3.99:1|4.5 fail, 3 pass' "$out"
    has "translucent black composited over white" 'rgba.png|faded|80,0,120,40|bg #FFFFFF 75%|fg #999999 25%|2.84:1|4.5 fail, 3 fail' "$out"
    has "one color" 'rgba.png|flat|0,35,5,40|bg #FFFFFF 100%|fg none|-|no second color seen 3 times' "$out"
    has "a background under 30% gets a note" 'rgba.png|noise|0,40,40,50|bg #FFFFFF 25%|fg #222222 25%|15.90:1|4.5 pass, 3 pass|note: the background covers 25% of the region' "$out"
    out=$(node "$M" "$C/gray16.png" "$C/palette.png" 0,0,40,40:text 2>&1)
    has "16-bit gray" 'gray16.png|text|0,0,40,40|bg #FFFFFF 75%|fg #767676 25%|4.54:1|4.5 pass, 3 pass' "$out"
    has "4-bit palette" 'palette.png|text|0,0,40,40|bg #FFFFFF 75%|fg #767676 25%|4.54:1|4.5 pass, 3 pass' "$out"
    if node "$M" "$C/rgba.png" 0,0,121,10 >/dev/null 2>&1; [[ $? -eq 2 ]]; then ok "contrast: region outside the capture exits 2"; else bad "contrast: region outside the capture"; fi
    if node "$M" "$C/rgba.png" >/dev/null 2>&1; [[ $? -eq 2 ]]; then ok "contrast: no region exits 2"; else bad "contrast: no region"; fi
    out=$(node "$M" --pair '#767676' '#fff' 777777 FFFFFF 2>&1)
    has "a pair of hex values, 3 or 6 digits" 'pair|#767676|#FFFFFF|4.54:1|4.5 pass, 3 pass' "$out"
    has "a pair cut, never rounded up" 'pair|#777777|#FFFFFF|4.47:1|4.5 fail, 3 pass' "$out"
    out=$(node "$M" --share "$C/rgba.png" '#ffffff:ground' '#767676:ink' '#ff0000:accent' 2>&1)
    has "area share per role, largest first" 'share|ground|#FFFFFF|75.0%' "$out"
    has "every pixel to its nearest role" 'share|accent|#FF0000|6.7%' "$out"
    if node "$M" --pair '#fff' >/dev/null 2>&1; [[ $? -eq 2 ]]; then ok "contrast: a pair without its background exits 2"; else bad "contrast: a pair without its background"; fi
    if [[ -f "/System/Library/ColorSync/Profiles/Display P3.icc" ]] && command -v sips >/dev/null 2>&1; then
        sips --matchTo "/System/Library/ColorSync/Profiles/Display P3.icc" "$C/rgba.png" --out "$C/p3.png" >/dev/null
        out=$(node "$M" "$C/p3.png" 40,0,80,40:red 2>&1)
        has "Display P3 converted by sips" 'p3.png|red|40,0,80,40|bg #FFFFFF 75%|fg #FF0000 25%|3.99:1|4.5 fail, 3 pass' "$out"
        out=$(env PATH=/nonexistent "$(command -v node)" "$M" "$C/p3.png" 40,0,80,40:red 2>&1)
        if grep -q 'not sRGB and read unconverted' <<<"$out"; then ok "contrast: without sips the header says unconverted"; else bad "contrast: without sips"; printf '%s\n' "$out" | sed 's/^/     | /'; fi
    else
        echo "SKIP contrast: Display P3 conversion (needs sips and ColorSync, macOS)"
    fi
    rm -rf "$C"
else
    echo "SKIP contrast: node not found"
fi

# install.sh from this checkout, in a throwaway HOME
H=$(mktemp -d); trap 'rm -rf "$H"' EXIT
mkdir -p "$H/.claude"
if HOME="$H" sh "$ROOT/install.sh" --agent claude >/dev/null && [[ -f "$H/.claude/skills/craft-ui/SKILL.md" ]] \
    && [[ -x "$H/.claude/skills/craft-ui/profiles/apple/scripts/ios-scan.sh" ]] \
    && [[ -x "$H/.claude/skills/craft-ui/profiles/web/scripts/tokens.sh" ]] && [[ -f "$H/.claude/skills/craft-ui/assets/identity.html" ]] \
    && HOME="$H" sh "$ROOT/install.sh" --agent claude --uninstall >/dev/null && [[ ! -e "$H/.claude/skills/craft-ui" ]]; then
    ok "install.sh install and uninstall"
else
    bad "install.sh install and uninstall"
fi

exit "$fail"
