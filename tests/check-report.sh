#!/usr/bin/env bash
# Runs the identity report checker (skills/craft-ui/scripts/check-report.mjs) on the template's worked example, which
# must pass, and on broken copies of it that must fail. Needs Playwright: run from a folder where it resolves, or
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
# expect NAME CODE HTML [GREP] [FLAG]: the checker exits with CODE on HTML, and its output matches GREP
expect() {
  local out code
  out=$(node "$SK/scripts/check-report.mjs" "$3" "$W/check" ${5:+"$5"} 2>&1); code=$?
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
expect "missing file is a usage error"        2 "$W/nope.html" 'No such file'

[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
