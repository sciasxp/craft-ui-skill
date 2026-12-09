#!/usr/bin/env bash
# Read-only scan of web UI sources (CSS, SCSS, Less, HTML, JSX, TSX, JS, TS, Vue, Svelte, Astro) for the mechanical
# Craft UI gates (web profile). Nominates candidates only; judging them (exemptions, project tokens) is the Sweep
# step in SKILL.md.
#
# Usage:   web-scan.sh <path ...>            (default: current directory)
# Env:     REDUCE_MOTION_HELPERS="a:b"       project identifiers (hooks, wrappers, classes) that already handle
#                                            reduced motion; a file that uses one is not an F7 candidate
#          SCAN_EXCLUDE="a:b"                extra path substrings to skip (generated code, a token package)
# Output:  file:line  [GATE label]  snippet, then a count per gate. R17 is one line per file (count, distinct values).
# Tokens:  a CSS custom property (--x: …) or a Sass variable ($x: …) is a token definition, never a literal.
#          A `@media (prefers-reduced-motion: reduce)` block that resets `*` anywhere in the scan covers CSS
#          animation; script-driven motion is still listed per file.
# Skipped: node_modules, dist, build, out, coverage and framework output (.next, .nuxt, .svelte-kit, .output,
#          storybook-static), *.stories.*, *.test.*, *.spec.*, __tests__, test(s)/ and e2e/ folders, Python
#          virtualenvs (venv, .venv*, site-packages), *.d.ts,
#          *.min.*, *.config.*, and folders named tokens, theme, themes, design-system or designsystem.
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

find "${paths[@]}" \( -name node_modules -o -name dist -o -name build -o -name out -o -name coverage \
    -o -name .next -o -name .nuxt -o -name .svelte-kit -o -name .output -o -name storybook-static -o -name .git \
    -o -name __tests__ -o -name test -o -name tests -o -name e2e -o -name venv -o -name '.venv*' -o -name site-packages \
    -o -name tokens -o -name theme -o -name themes -o -name design-system -o -name designsystem \) -prune -o \
    -type f \( -name '*.css' -o -name '*.scss' -o -name '*.sass' -o -name '*.less' -o -name '*.html' -o -name '*.htm' \
    -o -name '*.jsx' -o -name '*.tsx' -o -name '*.js' -o -name '*.ts' -o -name '*.mjs' \
    -o -name '*.vue' -o -name '*.svelte' -o -name '*.astro' \) \
    -not -name '*.stories.*' -not -name '*.test.*' -not -name '*.spec.*' -not -name '*.d.ts' \
    -not -name '*.min.*' -not -name '*.config.*' -print0 |
    sort -z |
    SCAN_EXCLUDE="${SCAN_EXCLUDE:-}" perl -CSD -Mutf8 -e '
use strict; use warnings;
my %count;
binmode(STDIN, ":raw");   # paths stay bytes, as @ARGV would be
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{SCAN_EXCLUDE} // "");
my @motionHelpers = grep { length } split /:/, ($ENV{REDUCE_MOTION_HELPERS} // "");
@files = grep { my $f = $_; !grep { index($f, $_) >= 0 } @exclude } @files;

sub hit {
    my ($file, $line, $gate, $text) = @_;
    $text =~ s/^\s+//; $text =~ s/\s+$//;
    printf "%s:%d  [%s]  %s\n", $file, $line, $gate, substr($text, 0, 100);
    my ($id) = split / /, $gate; $count{$id}++;
}
sub lineat { my ($src, $pos) = @_; 1 + (() = substr($src, 0, $pos) =~ /\n/g) }

# Read every file once; blank out comments (/* */, <!-- -->, // to end of line) so line numbers hold.
my (%lines, %src);
for my $file (@files) {
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    local $/; my $s = <$fh>; close $fh;
    $s =~ s{/\*.*?\*/}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{<!--.*?-->}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{(?:^|(?<=[\s;{}(,]))//[^\n]*}{}gm;
    $src{$file} = $s;
    $lines{$file} = [ split /\n/, $s, -1 ];
}
# A global reduced-motion reset: @media (prefers-reduced-motion: reduce) followed within a few lines by a * rule.
my ($globalReset) = grep { $src{$_} =~ /prefers-reduced-motion:\s*reduce\s*\)\s*\{(?:[^\n]*\n){0,3}?[^\n]*\*/ } @files;

my $motion = qr/\@keyframes\b|(?<![\w-])animation(?:-name)?\s*:|transition[^;\n]*\btransform\b|\banimate-(?:spin|ping|pulse|bounce)\b/;
my $jsMotion = qr/\bmotion\.\w+|<motion\.|\bgsap\.|\.animate\(\s*[\[{]|\brequestAnimationFrame\b|\bnew\s+Animation\(/;
my $handled = qr/prefers-reduced-motion|useReducedMotion|reducedMotion|motion-safe:|motion-reduce:/;
my $decl = qr/^\s*(?:--[\w-]+|\$[\w-]+)\s*:/;   # a token definition

for my $file (@files) {
    my @l = @{ $lines{$file} };
    my $src = $src{$file};
    my $css = $file =~ /\.(css|scss|sass|less)$/;
    my ($r17first, $r17count, %r17values) = (undef, 0);

    for my $i (0 .. $#l) {
        my $l = $l[$i];
        next if $l =~ /^\s*$/ || $l =~ /^\s*import\b/;
        my $n = $i + 1;
        my $token = $l =~ $decl;

        hit($file, $n, "F1 color-literal", $l)
            if !$token && ($l =~ /(?<![\w-])[a-zA-Z-]+\s*:\s*[^;{}]*?(?:#[0-9a-fA-F]{3,8}\b|\b(?:rgba?|hsla?|oklch|oklab|lab|lch)\(\s*[\d.])/
                && $l !~ /\{\s*$/ && $l !~ /\bhref\s*[:=]/
            || !$css && $l =~ /["\x27`]#[0-9a-fA-F]{3,8}["\x27`]|-\[#[0-9a-fA-F]{3,8}\]/);
        hit($file, $n, "F2 fixed-font", $l)
            if !$token && ($l =~ /font-size\s*:\s*[\d.]+px\b|\bfontSize\s*:\s*["\x27]?[\d.]+(?:px)?["\x27]?\s*[,}]|\btext-\[[\d.]+px\]/
                || $l =~ /text-size-adjust\s*:\s*none/);
        hit($file, $n, "F4 click-on-static", $l)
            if $l =~ /<(?:div|span|li|img|p|td|tr|section|article)\b[^>]*\s(?:onClick|\@click|on:click|onclick|v-on:click)\s*=/;
        hit($file, $n, "F4 link-as-button", $l)
            if $l =~ /<a\b(?![^>]*\bhref\s*=)[^>]*\s(?:onClick|\@click|on:click|onclick)\s*=/;
        hit($file, $n, "F8 viewport-height", $l)
            if $l =~ /(?<![\w.])100vh\b|\bh-screen\b|\bmin-h-screen\b/;
        hit($file, $n, "F9 zoom-block", $l)
            if $l =~ /user-scalable\s*=\s*(?:no|0)\b|maximum-scale\s*=\s*1(?:\.0)?\b/;
        hit($file, $n, "F9 leave-guard", $l)
            if $l =~ /\bbeforeunload\b|\bonbeforeunload\b/;
        hit($file, $n, "F10 placeholder", $l)
            if $l =~ /\b(?:lorem ipsum|dolor sit amet)\b/i
            || $l =~ /["\x27`>](?:Item \d+|Title|Subtitle|Description|Placeholder)["\x27`<]/;
        hit($file, $n, "F11 emoji", $l)
            if $l !~ /\bconsole\.\w+\(/
            && $l =~ /[\x{1F000}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B50}\x{2B55}]/;
        hit($file, $n, "F13 shortcut-collision", $l)
            if $l =~ /\baccesskey\s*=/i
            || $l =~ /["\x27](?:mod|ctrl|cmd|meta|control)\s*\+\s*(?:t|w|n|q|l|r|tab)["\x27]/i
            || $l =~ /\b(?:ctrlKey|metaKey)\b[^;\n]*\bkey\s*===?\s*["\x27](?:t|w|n|q|l|r)["\x27]/;
        hit($file, $n, "F14 focus-removed", $l)
            if ($l =~ /\boutline\s*:\s*(?:none|0)\b/ || $l =~ /(?<![\w-])(?:focus:)?outline-none\b/)
            && $l !~ /focus-visible/;
        hit($file, $n, "F14 tab-order", $l)
            if $l =~ /\btab[iI]ndex\s*=\s*["\x27{]?\s*[1-9]/;
        hit($file, $n, "F14 hover-only", $l)
            if $l =~ /\bgroup-hover:(?:opacity-100|visible|block|flex|inline-flex)\b/ && $l !~ /focus-within:|focus-visible:/;
        hit($file, $n, "R1 gradient", $l)
            if !$token && $l =~ /\b(?:repeating-)?(?:linear|radial|conic)-gradient\(|\bbg-(?:gradient|linear|radial|conic)-/;
        hit($file, $n, "R2 blur", $l)
            if !$token && $l =~ /backdrop-filter\s*:|\bbackdropFilter\b|\bbackdrop-blur\b|(?<![\w-])filter\s*:\s*blur\(/;
        if (!$token && $l =~ /box-shadow\s*:(?!\s*(?:none\b|var\())|\bboxShadow\s*:|(?<![\w-])shadow-(?:sm|md|lg|xl|2xl|inner|\[|\w+-\d{3})/) {
            my $glow = $l =~ /box-shadow\s*:\s*0(?:px)?\s+0(?:px)?\s+[1-9]/ || $l =~ /(?<![\w-])shadow-\w+-\d{3}\b/;
            hit($file, $n, $glow ? "R4 glow" : "R4 shadow", $l);
        }
        hit($file, $n, "R8 caps-tracking", $l)
            if !$token && ($l =~ /text-transform\s*:\s*uppercase|\btextTransform\s*:\s*["\x27]uppercase|(?<![\w:-])uppercase\b(?![\w-]*\s*[:(])/
                || $l =~ /letter-spacing\s*:\s*(?:0?\.\d*[1-9]|[1-9][\d.]*)(?:em|rem|px)|\btracking-(?:wide|wider|widest)\b/);
        hit($file, $n, "R13 loop", $l)
            if $l =~ /animation(?:-iteration-count)?\s*:[^;\n]*\binfinite\b|\brepeat\s*:\s*Infinity\b|\banimate-(?:ping|pulse|bounce)\b/;
        hit($file, $n, "R15 accent-bar", $l)
            if $l =~ /border-(?:left|inline-start)\s*:\s*[2-6]px\s+solid|border-(?:left|inline-start)-width\s*:\s*[2-6]px|\bborder-[ls]-(?:2|4|\[[2-6]px\])\b/;
        hit($file, $n, "R16 weight", $l)
            if !$token && ($l =~ /font-weight\s*:\s*(?:100|200|300|lighter)\b|\bfontWeight\s*:\s*["\x27]?(?:100|200|300)\b|\bfont-(?:thin|extralight|light)\b/
                || $l =~ /font-family\s*:[^;]*\b(?:Inter|Roboto)\b|\b(?:Inter|Roboto)\s*\(\s*\{|\@fontsource\/(?:inter|roboto)|family=(?:Inter|Roboto)\b/);
        # R17 is collected here and reported once per file below.
        if (!$token && $l !~ /var\(--|theme\(|\$[\w-]+/) {
            my @v;
            while ($l =~ /(?<![\w-])(?:padding|margin|gap|row-gap|column-gap|border-radius)(?:-[a-z-]+)?\s*:\s*([^;{},"\x27]+)/g) {
                my $val = $1; push @v, $val =~ /(?<![\w.])((?:[1-9][\d.]*|0?\.\d+)(?:px|rem|em))\b/g;
            }
            while ($l =~ /\b(?:padding|margin|gap|rowGap|columnGap|borderRadius)\w*\s*:\s*(?:["\x27]([1-9][\d.]*(?:px|rem|em)?)["\x27]|([1-9][\d.]*)\s*[,}])/g) {
                push @v, $1 // $2;
            }
            push @v, $1 while $l =~ /(?<![\w-])-?(?:p[xytblrse]?|m[xytblrse]?|gap(?:-[xy])?|space-[xy]|rounded(?:-[a-z]+)?)-\[([^\]\s]+)\]/g;
            for (@v) { $r17first //= $n; $r17count++; $r17values{$_} = 1 }
        }
        hit($file, $n, "R18 filler", $l)
            if $l =~ /\bWelcome!|\b(?:Get Started|Seamless(?:ly)?|Powerful|Lightning[- ]fast|Supercharge|Unleash)\b/i;
        hit($file, $n, "R20 appearance-lock", $l)
            if $l =~ /color-scheme\s*:\s*(?:only\s+)?(?:light|dark)\s*[;"\x27}]|name=["\x27]color-scheme["\x27]\s+content=["\x27](?:only\s+)?(?:light|dark)["\x27]/
            || $l =~ /<html\b[^>]*(?:class=["\x27][^"\x27]*\bdark\b|data-theme=["\x27](?:dark|light)["\x27])/;
    }

    if ($r17count) {
        my @v = sort { ($a =~ s/[a-z]+$//r) <=> ($b =~ s/[a-z]+$//r) || $a cmp $b } keys %r17values;
        hit($file, $r17first, "R17 literal", sprintf "%d spacing/radius literal%s, values %s",
            $r17count, $r17count == 1 ? "" : "s", join(", ", @v));
    }
    # <img> without alt, across lines (JSX often breaks the tag).
    while ($src =~ /<img\b(?![^>]*\balt\s*=)[^>]*>/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "F4 img-alt", $l[$n - 1]);
    }
    # A :hover rule that reveals something, on a selector with no :focus twin.
    while ($src =~ /([^{}\n]*:hover[^{}\n]*)\{([^}]*)\}/g) {
        my ($sel, $body, $at) = ($1, $2, $-[0]);
        next if $sel =~ /:focus/ || $body !~ /opacity\s*:\s*1\b|visibility\s*:\s*visible|display\s*:\s*(?:block|flex|grid|inline)/;
        my $n = lineat($src, $at);
        hit($file, $n, "F14 hover-only", $l[$n - 1]);
    }
    # An empty catch, or a promise rejection swallowed.
    while ($src =~ /\bcatch\s*(?:\([^)]*\))?\s*\{\s*\}|\.catch\(\s*(?:\(\s*\w*\s*\)|\w+)\s*=>\s*(?:\{\s*\}|null|undefined)\s*\)|\.catch\(\s*(?:noop|\(\)\s*=>\s*\{\s*\})\s*\)/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "F16 silent-failure", $l[$n - 1]);
    }
    # Motion with no reduced path in the file (CSS motion is covered by a global reset when one exists).
    my $moves = (!$globalReset && $src =~ $motion) || $src =~ $jsMotion;
    if ($moves && $src !~ $handled && !grep { $src =~ /\b\Q$_\E\b/ } @motionHelpers) {
        my $re = $globalReset ? $jsMotion : qr/$motion|$jsMotion/;
        $src =~ $re;
        hit($file, lineat($src, $-[0]), "F7 reduce-motion", "animates but never reads prefers-reduced-motion");
    }
    # viewport-fit=cover draws under the notch: the page must pad with env(safe-area-inset-*).
    if ($src =~ /viewport-fit\s*=\s*cover/ && !grep { $src{$_} =~ /safe-area-inset/ } @files) {
        $src =~ /viewport-fit\s*=\s*cover/;
        hit($file, lineat($src, $-[0]), "F8 safe-area", "viewport-fit=cover and no env(safe-area-inset-*) in the scan");
    }
    # A long-press, swipe, drag or right-click action with no menu in the file: likely reachable by that gesture only.
    my $gesture = qr/\bonContextMenu\b|\@contextmenu\b|on:contextmenu\b|\buseLongPress\b|\bonLongPress\b|\buseSwipeable\b|\bonSwiped\w*\b|\bdrag=["\x27{]|\bonDoubleClick\b|\@dblclick\b/;
    if ($src =~ $gesture && $src !~ /role=["\x27]menu["\x27]|<menu\b|\b\w*(?:Dropdown|Context)Menu\b|<Menu\b|<details\b/) {
        $src =~ $gesture;
        hit($file, lineat($src, $-[0]), "R24 gesture-only", "gesture, double-click or right-click action, and no menu in the file");
    }
}
print "F7 note: CSS animation is covered by the reduced-motion reset in $globalReset; script-driven motion is still listed.\n"
    if $globalReset;

print "\n--- candidates by gate ---\n";
if (%count) { printf "%-5s %d\n", $_, $count{$_} for sort { $count{$b} <=> $count{$a} || $a cmp $b } keys %count }
else { print "none\n" }
print "Candidates only: judge each against gates.md and the project design rules.\n";
'
