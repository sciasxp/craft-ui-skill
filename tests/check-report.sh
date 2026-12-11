#!/usr/bin/env bash
# Runs the identity report checker (skills/craft-ui/scripts/check-report.mjs) on the worked examples of the report and
# canvas templates, which must pass, and on broken copies of them that must fail. Needs Playwright: run from a folder where it resolves, or
# pass PLAYWRIGHT_DIR=<dir>.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SK="$ROOT/skills/craft-ui"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
fail=0

node "$ROOT/tests/identity/make-shots.mjs" "$W/shots" || { echo "FAIL could not capture the example screens"; exit 1; }

# variant NAME PERL: a copy of the template, edited by the perl substitution, beside the same shots
variant() { perl -0pe "$2" "$SK/assets/identity.html" >"$W/$1.html"; }
# canvas NAME PERL: the same, on a copy of the canvas template
canvas() { perl -0pe "$2" "$SK/assets/canvas.html" >"$W/$1.html"; }
# expect NAME CODE HTML [GREP] [FLAG ...]: the checker exits with CODE on HTML, and its output matches GREP
expect() {
  local out code
  out=$(node "$SK/scripts/check-report.mjs" "$3" "$W/check" "${@:5}" 2>&1); code=$?
  if [ "$code" != "$2" ]; then
    printf 'FAIL %s: exit %s, want %s\n' "$1" "$code" "$2"; printf '%s\n' "$out" | sed 's/^/     | /'; fail=1
  elif [ -n "${4:-}" ] && ! grep -qE "$4" <<<"$out"; then
    printf 'FAIL %s: output lacks /%s/\n' "$1" "$4"; printf '%s\n' "$out" | sed 's/^/     | /'; fail=1
  else
    printf 'ok   %s\n' "$1"
  fi
}

cp "$SK/assets/identity.html" "$W/report.html"
variant external   's{</main>}{<img src="https://example.com/x.png" alt="x"></main>}'
variant noimage    's{shots/empty-light\.png}{shots/missing.png}'
variant contrast   's{--m-ink-2: #5c544a}{--m-ink-2: #c9c2b8}'
variant pair       's{data-fg="#ffffff" data-bg="#b4441c" data-min="4.5"}{data-fg="#ffffff" data-bg="#f0a080" data-min="4.5"}'
variant noevidence 's{data-axis="motion".*?class="evidence">\K[^<]*}{}s'
variant noaxis     's{<tr data-axis="voice".*?</tr>}{}s'
variant nolabel    's{<span class="mock-label">Mock, not a render</span>}{}'
variant overflow   's{</main>}{<div style="width:900px">wide</div></main>}'
variant tiny       's{</main>}{<p style="font-size:10px">fine print</p></main>}'
variant noanchor   's{<section id="ux">}{<section id="ux-gone">}'
variant device     's{--device: 390 / 844;}{--device: 820 / 1180;}'
cp "$SK/assets/canvas.html" "$W/canvas.html"
canvas c-norefuses 's{<p class="refuses">.*?</p>}{}s'
canvas c-fewrules  's{<ol class="rules">\s*<li>[^\n]*\n\K(?:\s*<li>[^\n]*\n){4}}{}'
canvas c-longrule  's{<ol class="rules">\s*<li>\K}{Ground and ink and surface and line and accent and danger, every one of them chosen with care for this habit tracker app }'
canvas c-nonumber  's{<li>One accent, rust #b4441c \(dark #f08a5d\), only for done and the primary action</li>}{<li>One accent, rust, only for done and the primary action</li>}'
canvas c-voice     's{<li>One accent, rust #b4441c \(dark #f08a5d\), only for done and the primary action</li>}{<li>Sentence case, one verb per action: "Add habit", never "Create New Habit"</li>}'
canvas c-faded     's{<p class="feels">}{<p class="feels" style="opacity:.3">}'
canvas c-nocap     's{<p class="cap">Bands by share[^<]*</p>}{}'
canvas c-notext    's{<span class="err">[^<]*</span>}{}'
canvas c-nomark    's{ data-text}{}g'
perl -pe 's{One radius, 10 px}{One radius, 8 px}' "$ROOT/tests/identity/DESIGN.md" >"$W/DESIGN-drift.md"
canvas c-nopiece   's{<section id="application".*?</section>}{}s'
canvas c-nofocus   's{:focus-visible}{:focus}g'
canvas c-contrast  's{--ink-2: #5c544a}{--ink-2: #c9c2b8}'
canvas c-novoice   's{<section id="voice".*?</section>}{}s'
canvas c-voicefew  's{<ul class="voice">\s*<li>[^\n]*\n\s*<li>[^\n]*\n\K(?:\s*<li>[^\n]*\n)+}{}'
canvas c-voiceunsaid 's{<q class="say">Keep it</q>}{<q class="say">Keep habit</q>}'
canvas c-voicebroken 's{>Keep it</button>}{>Cancel</button>}'
canvas c-voicenever 's{<q class="never">Completed!</q>}{}'
canvas c-pressdim   's{<button class="btn btn-primary is-press" type="button"}{<button class="btn btn-primary is-press" style="opacity:.4" type="button"}'
canvas c-pressplat  's{<button class="btn btn-primary is-press" type="button"}{<button class="btn btn-primary is-press" data-platform="iOS dims a pressed system button" style="opacity:.4" type="button"}'
canvas c-platmisuse 's{<p class="feels">}{<p class="feels" data-platform="">}'
canvas c-nosig      's{<section id="signature"[^>]*>\s*<h2>Signature</h2>\K.*?(?=</section>)}{<p class="cap">No signature: the axis was not verified, and consolidate invents none.</p>}s'

variant new        's{<html lang="en" data-example>}{<html lang="en" data-example data-mode="new">}; s{<!-- 1\. Verdict.*?</section>\n\n}{}s; s{<a href="#verdict">Verdict</a>}{}; s{direction recommended}{direction chosen}; s{</article>\n  </div>\n</section>}{</article>\n    <article class="direction"><h3>C, Field notes</h3><p>A habit is a note taken outdoors: green ground, pencil ink, one ochre for done.</p></article>\n  </div>\n</section>}'
perl -0pe 's{\n    <article class="direction"><h3>C, [^\n]*}{}' "$W/new.html" >"$W/new-two.html"
perl -0pe 's{direction chosen}{direction}' "$W/new.html" >"$W/new-nochosen.html"
perl -0pe 's{<html lang="en" data-example data-mode="new">}{<html lang="en" data-example data-mode="rebrand">}' "$W/new.html" >"$W/new-badmode.html"
variant mock11     's{<p class="m-sub">3 of 5 done}{<p class="m-sub" style="font-size:11px">3 of 5 done}'
variant mock10     's{<p class="m-sub">3 of 5 done}{<p class="m-sub" style="font-size:10px">3 of 5 done}'
canvas c-fadein    's{</head>}{<style>.feels { animation: fade-in 3s ease-out both; } \@keyframes fade-in { from { opacity: 0; } }</style></head>}'
perl -pe 's{\| surface \| #f4efe6}{| surface | #f4efe7}' "$ROOT/tests/identity/DESIGN.md" >"$W/DESIGN-hex.md"

expect "template example passes every check"  0 "$W/report.html" '' --example
expect "example left in a report"             1 "$W/report.html" 'example content left in'
expect "external request"                     1 "$W/external.html" 'external: https://example.com' --example
expect "image that does not load"             1 "$W/noimage.html" 'image did not load: shots/missing.png' --example
expect "low text contrast in a mock"          1 "$W/contrast.html" 'text contrast' --example
expect "declared pair under its ratio"        1 "$W/pair.html" 'pair contrast: #ffffff on #f0a080' --example
expect "axis without evidence"                1 "$W/noevidence.html" 'axis motion: no evidence' --example
expect "axis missing"                         1 "$W/noaxis.html" 'axis missing: voice' --example
expect "mock without its label"               1 "$W/nolabel.html" 'without its .*Mock, not a render.* label' --example
expect "horizontal scroll at 390 px"          1 "$W/overflow.html" 'horizontal scroll' --example
expect "text under 12 px"                     1 "$W/tiny.html" 'text under 12px' --example
expect "dead anchor and missing section"      1 "$W/noanchor.html" 'anchor without id: ux' --example
expect "capture framed in other proportions" 1 "$W/device.html" 'shots/home-light.png is 390x844, its .device frame 0\.69' --example
expect "canvas example passes every check"    0 "$W/canvas.html" '' --example
expect "canvas example left in"               1 "$W/canvas.html" 'example content left in'
expect "canvas without Refuses"               1 "$W/c-norefuses.html" 'canvas: no Refuses line' --example
expect "canvas with too few rules"            1 "$W/c-fewrules.html" 'canvas: 1 rules, want 3 to 6' --example
expect "canvas rule over a line"              1 "$W/c-longrule.html" 'rule over 130 characters' --example
expect "canvas rule without an exact value"   1 "$W/c-nonumber.html" 'rule without an exact value' --example
expect "canvas voice rule with a quoted value" 0 "$W/c-voice.html" '' --example
expect "contrast counts opacity"              1 "$W/c-faded.html" 'p.feels .*warm paper' --example
expect "canvas piece missing"                 1 "$W/c-nopiece.html" 'piece missing: application' --example
expect "canvas without focus styles"          1 "$W/c-nofocus.html" 'no :focus-visible' --example
expect "canvas palette without its caption"  1 "$W/c-nocap.html" 'palette bands without the .cap' --example
expect "canvas text role without a sample"    1 "$W/c-notext.html" 'text role danger has no text in Components' --example
expect "canvas without data-text roles"       1 "$W/c-nomark.html" 'no palette role marked data-text' --example
expect "canvas matches its DESIGN.md"         0 "$W/canvas.html" '' --example --design "$ROOT/tests/identity/DESIGN.md"
expect "canvas drifts from DESIGN.md"         1 "$W/canvas.html" 'design: rule 4 not in' --example --design "$W/DESIGN-drift.md"
expect "canvas text contrast"                 1 "$W/c-contrast.html" 'text contrast' --example
expect "canvas without Voice (optional)"      0 "$W/c-novoice.html" '' --example
expect "canvas voice with too few lines"      1 "$W/c-voicefew.html" 'voice has 2 lines, want at least 3' --example
expect "canvas voice the pieces never say"    1 "$W/c-voiceunsaid.html" 'voice says .{1,2}Keep habit.{1,2}, but Components and Application never do' --example
expect "canvas pieces say what voice replaces" 1 "$W/c-voicebroken.html" 'say .{1,2}Cancel.{1,2}, which the voice replaces' --example
expect "canvas voice line without a .never"   1 "$W/c-voicenever.html" 'voice line without a .say and a .never' --example
expect "a press the app dims is measured"      1 "$W/c-pressdim.html" 'text contrast: button\.btn .{1,2}Add habit' --example
expect "a press the platform dims is noted"   0 "$W/c-pressplat.html" 'Noted as the platform.s \(F5\), not failed: button.btn .{1,2}Add habit.* iOS dims a pressed system button' --example
expect "data-platform that names nothing"     1 "$W/c-platmisuse.html" 'data-platform without what the platform draws: p.feels' --example
expect "signature piece that draws nothing"  0 "$W/c-nosig.html" '' --example
rm -rf "$W/check"
expect "new path: three directions, no axes"  0 "$W/new.html" '' --example
if [ -s "$W/check/mock-1-light.png" ] && [ -s "$W/check/mock-2-dark.png" ]; then printf 'ok   %s\n' "each screen's mock captured for the blind reader"
else printf 'FAIL %s\n' "no mock-<n>-<appearance>.png in the check folder"; fail=1; fi
expect "new path with two directions"         1 "$W/new-two.html" '#directions: 2 .direction, the new path sketches 3' --example
expect "new path without the user's pick"     1 "$W/new-nochosen.html" 'exactly one .direction.chosen' --example
expect "data-mode other than new"             1 "$W/new-badmode.html" 'data-mode .{1,2}rebrand' --example
expect "11 px text inside a mock"             0 "$W/mock11.html" '' --example
expect "10 px text inside a mock"             1 "$W/mock10.html" 'text under 12px \(11 in a mock\): p.m-sub 10px' --example
expect "contrast measured after an entrance"  0 "$W/c-fadein.html" '' --example
expect "canvas color not in DESIGN.md"        1 "$W/canvas.html" 'design: --surface #f4efe6 not in' --example --design "$W/DESIGN-hex.md"
expect "missing file is a usage error"       2 "$W/nope.html" 'No such file'

[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
