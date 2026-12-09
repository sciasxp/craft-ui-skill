#!/usr/bin/env bash
# Read-only scan of Jetpack Compose sources for the mechanical Craft UI gates (android profile).
# Nominates candidates only; judging them (exemptions, project tokens) is the Sweep step in SKILL.md.
#
# Usage:   compose-scan.sh <path ...>       (default: current directory)
# Env:     SCAN_EXCLUDE="a:b"                extra path substrings to skip (generated code, a token module elsewhere)
# Output:  file:line  [GATE label]  snippet, then a count per gate. R17 is one line per file (count, distinct values).
# Masked:  @Preview functions (any @Preview* annotation, multipreview annotation classes included) and
#          PreviewParameterProvider classes: they never ship.
# Skipped: src/test*, src/androidTest*, build/, .gradle/, and folders named theme, designsystem or tokens
#          (literals belong there).
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

# The file list goes to one perl process on stdin (NUL-separated), so the summary is printed once however many files.
find "${paths[@]}" -name '*.kt' \
    -not -path '*/src/test*/*' -not -path '*/src/androidTest*/*' \
    -not -path '*/build/*' -not -path '*/.gradle/*' \
    -not -path '*/theme/*' -not -path '*/designsystem/*' -not -path '*/tokens/*' \
    -print0 |
    sort -z |
    SCAN_EXCLUDE="${SCAN_EXCLUDE:-}" perl -CSD -Mutf8 -e '
use strict; use warnings;
my %count;
binmode(STDIN, ":raw");   # paths stay bytes, as @ARGV would be
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{SCAN_EXCLUDE} // "");

sub hit {
    my ($file, $line, $gate, $text) = @_;
    $text =~ s/^\s+//; $text =~ s/\s+$//;
    printf "%s:%d  [%s]  %s\n", $file, $line, $gate, substr($text, 0, 100);
    my ($id) = split / /, $gate; $count{$id}++;
}
# Line number of a match start in the masked source.
sub lineat { my ($src, $pos) = @_; 1 + (() = substr($src, 0, $pos) =~ /\n/g) }

FILE: for my $file (@files) {
    for my $x (@exclude) { next FILE if index($file, $x) >= 0 }
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    my @lines = <$fh>; close $fh;

    # Mask out preview code: from an @Preview* annotation (or a PreviewParameterProvider class) to the end of the
    # declaration it annotates. A multipreview annotation class has no body and ends at its own line.
    my @active = (1) x @lines;
    my ($inPreview, $depth, $opened) = (0, 0, 0);
    for my $i (0 .. $#lines) {
        my $l = $lines[$i];
        $inPreview = 1, $depth = 0, $opened = 0
            if !$inPreview && ($l =~ /^\s*\@Preview\w*\b/ || $l =~ /:\s*PreviewParameterProvider\s*</);
        next unless $inPreview;
        $active[$i] = 0;
        my $o = () = $l =~ /\{/g; my $c = () = $l =~ /\}/g;
        $depth += $o - $c; $opened ||= $o > 0;
        $inPreview = 0 if ($opened && $depth <= 0) || (!$opened && $l =~ /\bannotation\s+class\b/);
    }
    # Whole-file checks read the shipped code without // comments; lines keep their place so line numbers hold.
    my $src = join("", map { $active[$_] ? ($lines[$_] =~ s{(?:^|(?<=\s))//[^\n]*}{}r) : "\n" } 0 .. $#lines);
    my ($r17first, $r17count, %r17values) = (undef, 0);

    for my $i (0 .. $#lines) {
        next unless $active[$i];
        my $l = $lines[$i];
        next if $l =~ m{^\s*(//|\*|/\*)};
        my $n = $i + 1;

        hit($file, $n, "F1 color-literal", $l)
            if $l =~ /\bColor\(\s*(0x|red\s*=|[0-9])/
            || $l =~ /\bColor\.(Red|Green|Blue|Black|White|Gray|LightGray|DarkGray|Yellow|Cyan|Magenta)\b/
            || $l =~ /\bparseColor\(/;
        hit($file, $n, "F1 font-literal", $l)
            if $l =~ /\bfontSize\s*=\s*[0-9][0-9.]*\.sp\b/ || $l =~ /\bFontFamily\(\s*Font\(/;
        # A size in dp, or a Density with fontScale pinned, ignores the user font scale.
        hit($file, $n, "F2 fixed-font", $l)
            if $l =~ /\bfontSize\s*=[^,)]*\.dp\b/ || $l =~ /\.dp\.toSp\(\)/ || $l =~ /\bfontScale\s*=\s*1(\.0)?f\b/;
        hit($file, $n, "F4 clickable", $l)
            if $l =~ /\.(clickable|combinedClickable)\b/ && $l !~ /\brole\s*=/;
        hit($file, $n, "F4 tap-gesture", $l)
            if $l =~ /\bdetectTapGestures\b/;
        hit($file, $n, "F9 back-handler", $l)
            if $l =~ /\b(Predictive)?BackHandler\s*[({]/ || $l =~ /\boverride\s+fun\s+onBackPressed\b/;
        hit($file, $n, "F9 dismiss-block", $l)
            if $l =~ /\bdismissOn(BackPress|ClickOutside)\s*=\s*false\b/;
        hit($file, $n, "F10 placeholder", $l)
            if $l =~ /"[^"]*\b(lorem|ipsum|dolor sit)\b/i || $l =~ /"(Item \d+|Title|Subtitle|Description|Placeholder)"/;
        hit($file, $n, "F11 emoji", $l)
            if $l !~ /\b(println|print)\(|\bLog\.[a-z]\(|\bTimber\.|[Ll]ogger/
            && $l =~ /"[^"\n]*[\x{1F000}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B50}\x{2B55}][^"\n]*"/;
        hit($file, $n, "R1 gradient", $l)
            if $l =~ /\bBrush\.(linear|horizontal|vertical|radial|sweep)Gradient\b/;
        hit($file, $n, "R2 blur", $l)
            if $l =~ /\.blur\(|\bBlurEffect\(/;
        hit($file, $n, ($l =~ /\b(ambientColor|spotColor)\s*=/ ? "R4 colored-shadow" : "R4 shadow"), $l)
            if $l =~ /\.shadow\(/;
        hit($file, $n, "R8 caps-tracking", $l)
            if $l =~ /\.uppercase\(\)|\.toUpperCase\(/ || $l =~ /\bletterSpacing\s*=\s*(0?\.[0-9]*[1-9]|[1-9][0-9.]*)\.(sp|em)\b/;
        hit($file, $n, "R9 drawer", $l)
            if $l =~ /\b(Modal|Dismissible)NavigationDrawer\b/;
        hit($file, $n, "R13 loop", $l)
            if $l =~ /\binfiniteRepeatable\b/;
        hit($file, $n, "R16 weight", $l)
            if $l =~ /\bFontWeight\.(Thin|ExtraLight|Light)\b/ || $l =~ /GoogleFont\(\s*"Inter"|\bR\.font\.inter\w*|"Inter"/;
        # R17 is collected here and reported once per file below: a file without a spacing scale has dozens.
        if ($l !~ /\b(MaterialTheme|Spacing|Dimens|Radius|LocalSpacing|AppTheme)\b/) {
            my @v;
            while ($l =~ /\b(?:padding|spacedBy|RoundedCornerShape|PaddingValues)\(([^()]*)\)/g) {
                my $args = $1; push @v, $args =~ /\b([1-9][0-9.]*)\.dp\b/g;
            }
            push @v, $1 while $l =~ /\bSpacer\(\s*(?:modifier\s*=\s*)?Modifier\.(?:height|width|size)\(\s*([1-9][0-9.]*)\.dp/g;
            for (@v) { $r17first //= $n; $r17count++; $r17values{$_} = 1 }
        }
        hit($file, $n, "R18 filler", $l)
            if $l =~ /"[^"]*\b(Welcome!|Get Started|Seamless|Powerful|Lightning[- ]fast|Supercharge|Unleash)\b/i;
        hit($file, $n, "R20 appearance-lock", $l)
            if $l =~ /\bdarkTheme\s*=\s*(true|false)\b/ || $l =~ /setDefaultNightMode\(\s*(AppCompatDelegate\.)?MODE_NIGHT_(YES|NO)\b/;
    }

    if ($r17count) {
        my @v = sort { $a <=> $b } keys %r17values;
        hit($file, $r17first, "R17 literal", sprintf "%d spacing/radius literal%s, values %s",
            $r17count, $r17count == 1 ? "" : "s", join(", ", @v));
    }
    # An icon-only button whose icon carries no label: TalkBack reads "Button, unlabelled".
    while ($src =~ /\b(?:(?:Filled|FilledTonal|Outlined)?Icon(?:Toggle)?Button|(?:Small|Large)?FloatingActionButton)\s*\((?:[^\n]*\n){0,2}?[^\n]*?\K(?:\bcontentDescription\s*=\s*null\b|\bIcon\(\s*[\w.]+\s*,\s*null\b)/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "F4 unlabeled-icon-button", $lines[$n - 1]);
    }
    # An empty catch (comments stripped), or runCatching whose failure is thrown away by getOrNull.
    while ($src =~ /\bcatch\s*\([^)]*\)\s*\{\s*\}/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "F16 silent-failure", $lines[$n - 1]);
    }
    while ($src =~ /\brunCatching\b(?:[^\n]*\n){0,4}?[^\n]*\.getOrNull\(\)/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "F16 silent-failure", $lines[$n - 1]);
    }
    # A 2-6 dp wide shape that is painted: a bar, not a gap (a Spacer of the same width has no background).
    while ($src =~ /\.width\(\s*[2-6](?:\.0)?\.dp\s*\)(?=[^\n]*(?:\n[^\n]*){0,2}?\.background\()|\bVerticalDivider\([^)\n]*\bthickness\s*=\s*[2-6](?:\.0)?\.dp/g) {
        my $n = lineat($src, $-[0]);
        hit($file, $n, "R15 accent-bar", $lines[$n - 1]);
    }
    # A long-press or swipe action with no DropdownMenu in the file: likely reachable by that gesture only.
    if ($src =~ /\bonLongClick\s*=|\bonLongPress\s*=|\bSwipeToDismiss(Box)?\s*\(/ && $src !~ /\bDropdownMenu\b/) {
        $src =~ /\bonLongClick\s*=|\bonLongPress\s*=|\bSwipeToDismiss(Box)?\s*\(/;   # no /g: pos() must not shift it
        hit($file, lineat($src, $-[0]), "R24 gesture-only", "long-press or swipe action, and no DropdownMenu in the file");
    }
}

print "\n--- candidates by gate ---\n";
if (%count) { printf "%-5s %d\n", $_, $count{$_} for sort { $count{$b} <=> $count{$a} || $a cmp $b } keys %count }
else { print "none\n" }
print "Candidates only: judge each against gates.md and the project design rules.\n";
'
