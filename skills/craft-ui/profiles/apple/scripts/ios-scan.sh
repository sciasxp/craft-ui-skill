#!/usr/bin/env bash
# Read-only scan of SwiftUI sources for the mechanical Craft UI gates (apple profile).
# Nominates candidates only; judging them (exemptions, project tokens) is the Sweep step in SKILL.md.
#
# Usage:   ios-scan.sh <path ...>          (default: current directory)
# Env:     PLATFORM=ios|macos|catalyst|all which build to read (default ios). Code that never ships on that build
#                                          (#if os(...), canImport, targetEnvironment(macCatalyst), #Preview,
#                                          PreviewProvider) is masked out; `all` masks nothing. catalyst reads the
#                                          os(iOS) and UIKit branches, as Mac Catalyst compiles them.
#                                          Conditions with ||, && and ! are evaluated; a branch that depends on
#                                          a build setting (DEBUG, targetEnvironment(simulator)) is kept.
#                                          macos and catalyst also enable the Mac-only gates (F13, F14, R21, R22).
#          REDUCE_MOTION_HELPERS="a:b"     project identifiers (modifiers, helpers) that already handle Reduce
#                                          Motion; a file that uses one is not an F7 candidate
#          MIN_IOS=<n> / MIN_MACOS=<n>     also verify literal SF Symbol names exist on that OS (needs SF Symbols.app).
#                                          Use the deployment target: a newer OS accepts symbols the oldest lacks.
#          IOS_SCAN_EXCLUDE="a:b"          extra path substrings to skip (token/theme folders, generated code)
# Output:  file:line  [GATE label]  snippet, then a count per gate. R17 is one line per file (count, distinct values).
# Skipped: tests, build output, dependencies, and folders named Tokens, Theme, Themes or DesignSystem
#          (literals belong there).
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

# The file list goes to one perl process on stdin (NUL-separated), so the summary is printed once however many files.
find "${paths[@]}" -name '*.swift' \
    -not -path '*/Tests/*' -not -path '*Tests/*' \
    -not -path '*/.build/*' -not -path '*/build/*' -not -path '*/DerivedData/*' \
    -not -path '*/Pods/*' -not -path '*/Carthage/*' -not -path '*/SourcePackages/*' \
    -not -path '*/Tokens/*' -not -path '*/Theme/*' -not -path '*/Themes/*' -not -path '*/DesignSystem/*' \
    -print0 |
    sort -z |
    IOS_SCAN_EXCLUDE="${IOS_SCAN_EXCLUDE:-}" PLATFORM="${PLATFORM:-ios}" perl -CSD -Mutf8 -e '
use strict; use warnings;
my %count; my %symbols;
my $platform = lc($ENV{PLATFORM} // "ios");
die "PLATFORM must be ios, macos, catalyst or all\n" unless $platform =~ /^(ios|macos|catalyst|all)$/;
my $catalyst = $platform eq "catalyst";
my $mac = $platform eq "macos" || $catalyst;
binmode(STDIN, ":raw");   # paths stay bytes, as @ARGV would be
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{IOS_SCAN_EXCLUDE} // "");
my @motionHelpers = grep { length } split /:/, ($ENV{REDUCE_MOTION_HELPERS} // "");

# Value of one #if atom on the scanned platform: 1, 0, or undef when the build settings decide (DEBUG, Catalyst).
sub atom {
    my ($a) = @_;
    return undef if $platform eq "all";
    # Mac Catalyst compiles as os(iOS) with UIKit; whether AppKit can be imported there is left to the build (undef).
    my $os = $catalyst ? "ios" : $mac ? "macos" : "ios";
    if ($a =~ /^os\((\w+)\)$/) { return lc($1) eq $os ? 1 : 0 }
    return ($catalyst ? 1 : 0) if $a eq "targetEnvironment(macCatalyst)";
    return ($catalyst ? undef : $mac ? 1 : 0) if $a eq "canImport(AppKit)";
    return ($mac && !$catalyst ? 0 : 1) if $a eq "canImport(UIKit)";
    return undef;
}
# Value of an #if condition (||, &&, !, parentheses) on the scanned platform: 1, 0, or undef when it depends on an
# atom the scanner cannot know. Unknown atoms are tried both ways; the result counts only if every try agrees.
sub cond {
    my ($c) = @_;
    $c =~ s{\s*//.*$}{};
    my (@unknown, %slot);
    $c =~ s{(\w+\([^()]*\)|[A-Za-z_]\w*)}{
        my $v = atom($1);
        defined $v ? $v : do { $slot{$1} //= do { push @unknown, $1; $#unknown }; "U$slot{$1}" }
    }ge;
    return undef if @unknown > 6 || $c =~ /[^01U\d!&|()\s]/;
    my %seen;
    for my $mask (0 .. 2**@unknown - 1) {
        (my $e = $c) =~ s/U(\d+)/($mask >> $1) & 1/ge;
        my $r = eval $e; return undef if $@;
        $seen{$r ? 1 : 0} = 1;
    }
    return keys %seen == 1 ? (keys %seen)[0] : undef;
}

sub hit {
    my ($file, $line, $gate, $text) = @_;
    $text =~ s/^\s+//; $text =~ s/\s+$//;
    printf "%s:%d  [%s]  %s\n", $file, $line, $gate, substr($text, 0, 100);
    my ($id) = split / /, $gate; $count{$id}++;
}

FILE: for my $file (@files) {
    for my $x (@exclude) { next FILE if index($file, $x) >= 0 }
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    my @lines = <$fh>; close $fh;

    # Mask out code that never ships on the scanned platform: #Preview blocks, PreviewProvider types and
    # platform-conditional branches.
    # @cond holds one [skip, taken] pair per open #if: skip = the current branch never ships here;
    # taken = 1 when an earlier branch certainly ships, 0 when none did, undef when unknown.
    my @active = (1) x @lines;
    my @cond; my ($inPreview, $depth, $opened) = (0, 0, 0);
    for my $i (0 .. $#lines) {
        my $l = $lines[$i];
        if ($l =~ /^\s*#if\s+(.+?)\s*$/) {
            my $v = cond($1);
            push @cond, [defined $v && !$v ? 1 : 0, $v];
            $active[$i] = 0; next;
        }
        if ($l =~ /^\s*#elseif\s+(.+?)\s*$/ && @cond) {
            my $f = $cond[-1];
            if (defined $f->[1] && $f->[1]) { $f->[0] = 1 }
            else {
                my $v = cond($1);
                $f->[0] = defined $v && !$v ? 1 : 0;
                $f->[1] = defined $f->[1] && defined $v ? $v : undef;
            }
            $active[$i] = 0; next;
        }
        if ($l =~ /^\s*#else\b/ && @cond) {
            my $f = $cond[-1];
            $f->[0] = defined $f->[1] && $f->[1] ? 1 : 0;
            $f->[1] = 1 if defined $f->[1];
            $active[$i] = 0; next;
        }
        if ($l =~ /^\s*#endif\b/)              { pop @cond; $active[$i] = 0; next }
        if (grep { $_->[0] } @cond)            { $active[$i] = 0; next }
        $inPreview = 1, $depth = 0, $opened = 0
            if !$inPreview && ($l =~ /^\s*#Preview\b/ || $l =~ /\bstruct\s+\w+\s*:[^{]*\bPreviewProvider\b/);
        if ($inPreview) {
            $active[$i] = 0;
            my $o = () = $l =~ /\{/g; my $c = () = $l =~ /\}/g;
            $depth += $o - $c; $opened ||= $o > 0;
            $inPreview = 0 if $opened && $depth <= 0;
        }
    }
    # Whole-file checks read the shipped code without // comments (a comment naming @main or
    # accessibilityReduceMotion must not count); lines keep their place so line numbers hold.
    my $src = join("", map { $active[$_] ? ($lines[$_] =~ s{(?:^|(?<=\s))//[^\n]*}{}r) : "\n" } 0 .. $#lines);
    my ($r17first, $r17count, %r17values) = (undef, 0);

    for my $i (0 .. $#lines) {
        next unless $active[$i];
        my $l = $lines[$i];
        next if $l =~ m{^\s*(//|\*|/\*)};
        my $n = $i + 1;

        hit($file, $n, "F1 color-literal", $l)
            if $l =~ /\b(Color|UIColor)\(\s*(hex|red|white|hue|\.sRGB|displayP3)\b|#colorLiteral/
            || $l =~ /\bNSColor\(\s*(red|white|hue|calibrated|device(Red|White|Hue)|srgbRed|displayP3Red)/;
        hit($file, $n, "F2 fixed-font", $l)
            if $l =~ /\.system\(size:/ || ($l =~ /(?:\bFont|\.font\(\s*)\.custom\(/ && $l !~ /relativeTo/)
            || $l =~ /\bNSFont(\.(systemFont|boldSystemFont|monospacedSystemFont)\(ofSize:|\(name:)/;
        hit($file, $n, "F4 tap-gesture", $l)
            if $l =~ /\.onTapGesture\b/;
        hit($file, $n, "F8 safe-area", $l)
            if $l =~ /\.(ignoresSafeArea|edgesIgnoringSafeArea)\b/;
        hit($file, $n, "F9 gesture-block", $l)
            if $l =~ /\.interactiveDismissDisabled\(\s*(true)?\s*\)|navigationBarBackButtonHidden\(\s*true/;
        hit($file, $n, "F10 placeholder", $l)
            if $l =~ /"[^"]*\b(lorem|ipsum|dolor sit)\b/i || $l =~ /"(Item \d+|Title|Subtitle|Description|Placeholder)"/;
        hit($file, $n, "F11 emoji", $l)
            if $l !~ /\b(print|debugPrint|NSLog)\(|[Ll]ogger|\blog\./
            && $l =~ /"[^"\n]*[\x{1F000}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B50}\x{2B55}][^"\n]*"/;
        hit($file, $n, "R1 gradient", $l)
            if $l =~ /\b(Linear|Radial|Angular|Elliptical|Mesh)Gradient\b/;
        hit($file, $n, "R2 glass-material", $l)
            if $l =~ /\.(ultraThin|thin|regular|thick|ultraThick|bar)Material\b|\.glassEffect\(|\.buttonStyle\(\s*\.glass/;
        hit($file, $n, "R4 shadow", $l)
            if $l =~ /\.shadow\(/;
        hit($file, $n, "R9 hidden-chrome", $l)
            if $l =~ /\.toolbar\(\s*\.hidden|navigationBarHidden\(\s*true/;
        hit($file, $n, "R13 loop", $l)
            if $l =~ /repeatForever/;
        hit($file, $n, "R16 weight", $l)
            if $l =~ /(fontWeight\(|weight:\s*)\.(ultraLight|thin|light)\b/ || $l =~ /"(Inter|Roboto)[-" ]/;
        # R17 is collected here and reported once per file below: a file without a spacing scale has dozens.
        if ($l !~ /\b(?:theme|Theme|Spacing|Radius|Metrics)\./) {
            while ($l =~ /\.padding\((?:\.[a-zA-Z]+,\s*)?([1-9][0-9.]*)\)|\bspacing:\s*([1-9][0-9.]*)|cornerRadius(?::\s*|\()\s*([1-9][0-9.]*)/g) {
                $r17first //= $n;
                $r17count++;
                $r17values{$1 // $2 // $3} = 1;
            }
        }
        hit($file, $n, "R18 filler", $l)
            if $l =~ /"[^"]*\b(Welcome!|Get Started|Seamless|Powerful|Lightning[- ]fast|Supercharge|Unleash)(?!\w)/i;   # (?!\w), not \b: "Welcome!" ends in a non-word character
        hit($file, $n, "R20 appearance-lock", $l)
            if $l =~ /\.preferredColorScheme\(\s*\./;
        # An empty catch, or try? used as a statement: the error is dropped before the user can see it.
        hit($file, $n, "F16 silent-failure", $l)
            if ($l =~ /\bcatch\s*\{\s*\}/ || $l =~ /^\s*(?:_\s*=\s*)?try\?\s/) && $l !~ /Task\.sleep/;
        hit($file, $n, "F17 destructive-role", $l)
            if $l =~ /\bButton\(\s*"(?:Delete|Remove|Erase|Discard|Reset|Clear)\b[^"]*"/ && $l !~ /role:\s*\.destructive/;

        if ($mac) {
            hit($file, $n, "F14 hover", $l)
                if $l =~ /\.onHover\b/;
            hit($file, $n, "R21 phone-idiom", $l)
                if $l =~ /\.fullScreenCover\(|\bUIScreen\b|\bUIDevice\b|\.tabViewStyle\(\s*\.page|\.navigationBarTitleDisplayMode|\.navigationViewStyle\(/;
            hit($file, $n, "R22 window-chrome", $l)
                if $l =~ /\.windowStyle\(\s*\.hiddenTitleBar|titlebarAppearsTransparent|standardWindowButton|isMovableByWindowBackground|\.windowToolbarStyle\(\s*\.unified\(showsTitle:\s*false/;
        }

        while ($l =~ /(?:systemName|systemImage):\s*"([^"\\]+)"/g) { push @{ $symbols{$1} }, "$file:$n" }
    }

    if ($r17count) {
        my @v = sort { $a <=> $b } keys %r17values;
        hit($file, $r17first, "R17 literal", sprintf "%d spacing/radius literal%s, values %s",
            $r17count, $r17count == 1 ? "" : "s", join(", ", @v));
    }
    # A 2-6 pt wide shape within two lines of its constructor; hairlines (1 / displayScale) are not bars.
    while ($src =~ /(Rectangle|Capsule|RoundedRectangle)\([^)]*\)(?:[^\n]*\n){0,2}[^\n]*\.frame\(width:\s*[2-6](\.0)?\s*[,)]/g) {
        my $n = 1 + (() = substr($src, 0, $-[0]) =~ /\n/g);
        hit($file, $n, "R15 accent-bar", $lines[$n - 1]);
    }
    if ($src =~ /withAnimation|\.animation\(|\.transition\(|repeatForever|matchedGeometryEffect/
        && $src !~ /accessibilityReduceMotion/
        && !grep { $src =~ /\b\Q$_\E\b/ } @motionHelpers) {
        $src =~ /withAnimation|\.animation\(|\.transition\(|repeatForever|matchedGeometryEffect/;   # no /g: pos() from an earlier /g must not shift it
        my $n = 1 + (() = substr($src, 0, $-[0]) =~ /\n/g);
        hit($file, $n, "F7 reduce-motion", "animates but never reads accessibilityReduceMotion");
    }
    # A swipe or long-press action with no context menu in the file: likely reachable by that gesture only.
    if ($src =~ /\.swipeActions\b|\.onLongPressGesture\b/ && $src !~ /\.contextMenu\b/) {
        $src =~ /\.swipeActions\b|\.onLongPressGesture\b/;   # no /g, as above
        my $n = 1 + (() = substr($src, 0, $-[0]) =~ /\n/g);
        hit($file, $n, "R24 gesture-only", "swipe or long-press action, and no .contextMenu in the file");
    }
    # A Mac app entry point owns the menu bar and the Settings window.
    if ($mac && $src =~ /\@main\b/ && $src =~ /\b(WindowGroup|DocumentGroup|Window)\s*[({]/) {
        $src =~ /\@main\b/;   # no /g, as above
        my $n = 1 + (() = substr($src, 0, $-[0]) =~ /\n/g);
        hit($file, $n, "F13 menu-commands", "app scene declares no .commands (menu bar is only the system default)")
            if $src !~ /\.commands\s*\{/;
        hit($file, $n, "F13 settings-scene", "app scene declares no Settings scene (Cmd-, does nothing)")
            if $src !~ /\bSettings\s*\{/;
    }
}

my $sfs = "/Applications/SF Symbols.app/Contents/Executables/sfsymbols";
for my $os (["iOS", $ENV{MIN_IOS}], ["macOS", $ENV{MIN_MACOS}]) {
    my ($osName, $ver) = @$os;
    next unless $ver;
    if (-x $sfs) {
        # One catalog dump per OS (one name per line), then a hash lookup per symbol.
        my %catalog = map {; s/\s+$//r => 1 } qx{"$sfs" search "" --limit 0 --min-platform $osName$ver 2>/dev/null};
        unless (%catalog) {
            print "F11 symbol check skipped: sfsymbols listed no catalog for $osName $ver; verify names by hand.\n";
            next;
        }
        for my $name (sort keys %symbols) {
            next if $catalog{$name};
            hit($_ =~ s/:\d+$//r, ($_ =~ /:(\d+)$/)[0], "F11 symbol", "\"$name\" missing, unavailable on $osName $ver, or an old alias the catalog dropped")
                for @{ $symbols{$name} };
        }
    } else {
        print "F11 symbol check skipped: SF Symbols.app not installed; verify names by hand.\n";
        last;
    }
}

print "\n--- candidates by gate ---\n";
if (%count) { printf "%-5s %d\n", $_, $count{$_} for sort { $count{$b} <=> $count{$a} || $a cmp $b } keys %count }
else { print "none\n" }
print "Candidates only: judge each against gates.md and the project design rules.\n";
'
