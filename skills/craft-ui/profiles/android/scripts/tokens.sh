#!/usr/bin/env bash
# Read-only inventory of the visual values a Compose app uses (the identity verb, step 1): colors, fonts, text sizes,
# weights, radii, spacing, icons, motion and screens, with how often and where. Theme folders are read here (they
# hold the definitions), unlike compose-scan.sh.
#
# Usage:   tokens.sh <path ...>            (default: current directory)
# Env:     SCAN_EXCLUDE="a:b"              extra path substrings to skip
# Output:  TSV, header first: kind origin name value uses files where (references/identity.md § The inventory).
#          origin: token (a `val Name = Color(…)` or `= Color.Red`, `.dp`, `.sp` or `FontFamily(…)`, a colors.xml entry, a key of
#          Typography, Shapes or a color scheme), system (MaterialTheme.colorScheme, .typography, .shapes, the
#          Material icons, the Compose easings), literal (a raw value outside a token definition: a deviation).
#          A `val` inside a composable counts as a token: judge it in the reading. Then one `#` summary per kind.
# Masked:  @Preview functions and PreviewParameterProvider classes, as compose-scan.sh masks them.
# Skipped: src/test*, src/androidTest*, build/, .gradle/.
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

find "${paths[@]}" \( -name '*.kt' -o -path '*/res/values*/colors.xml' \) \
    -not -path '*/src/test*/*' -not -path '*/src/androidTest*/*' -not -path '*/build/*' -not -path '*/.gradle/*' \
    -print0 |
    sort -z |
    SCAN_EXCLUDE="${SCAN_EXCLUDE:-}" perl -CSD -Mutf8 -e '
use strict; use warnings;
binmode(STDIN, ":raw");
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{SCAN_EXCLUDE} // "");
@files = grep { my $f = $_; !grep { index($f, $_) >= 0 } @exclude } @files;
@files = sort { ($a =~ m{/values-night/}) <=> ($b =~ m{/values-night/}) } @files;   # light values first

my (%row, %lines, %src);
sub add {
    my ($kind, $origin, $name, $value, $file, $line) = @_;
    my $r = $row{join "\t", $kind, $origin, $name, $value} //= { uses => 0, files => {}, where => "$file:$line" };
    $r->{uses}++; $r->{files}{$file} = 1;
}
sub lineat { my ($s, $pos) = @_; 1 + (() = substr($s, 0, $pos) =~ /\n/g) }
sub argb { my $h = lc shift; $h =~ /^(..)(.{6})$/ ? ($1 eq "ff" ? "#$2" : "#$2$1") : "#$h" }
sub weight { my $w = lc shift; $w =~ s/^w(\d)00$/$1/; my %n = (1 => "thin", 2 => "extralight", 3 => "light",
    4 => "regular", normal => "regular", 5 => "medium", 6 => "semibold", 7 => "bold", 8 => "extrabold", 9 => "black");
    $n{$w} // $w }

for my $file (@files) {
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    my @l = <$fh>; close $fh;
    if ($file =~ /\.kt$/) {
        my ($in, $depth, $opened) = (0, 0, 0);
        for my $i (0 .. $#l) {
            $in = 1, $depth = 0, $opened = 0
                if !$in && ($l[$i] =~ /^\s*\@Preview\w*\b/ || $l[$i] =~ /:\s*PreviewParameterProvider\s*</);
            next unless $in;
            my $line = $l[$i]; $l[$i] = "\n";
            my $o = () = $line =~ /\{/g; my $c = () = $line =~ /\}/g;
            $depth += $o - $c; $opened ||= $o > 0;
            $in = 0 if ($opened && $depth <= 0) || (!$opened && $line =~ /\bannotation\s+class\b/);
        }
    }
    my $s = join "", @l;
    $s =~ s{/\*.*?\*/}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{<!--.*?-->}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{(?:^|(?<=\s))//[^\n]*}{}gm;
    $src{$file} = $s; $lines{$file} = [ split /\n/, $s, -1 ];
}

# Token definitions.
my %def;   # name => { kind, values => [], where }
my %defLine;   # file:line of every definition: no literal is counted there
sub def {
    my ($name, $kind, $value, $file, $line) = @_;
    $defLine{"$file:$line"} = 1;
    my $d = $def{"$kind\t$name"} //= { kind => $kind, name => $name, values => [], where => "$file:$line" };
    push @{ $d->{values} }, $value unless grep { $_ eq $value } @{ $d->{values} };
}
for my $file (@files) {
    my @l = @{ $lines{$file} };
    my ($style, $scheme);
    for my $i (0 .. $#l) {
        my ($l, $n) = ($l[$i], $i + 1);
        if ($file =~ /\.xml$/) {
            while ($l =~ /<color\s+name="(\w+)"\s*>\s*(#[0-9a-fA-F]{6,8})\s*</g) {
                my ($name, $hex) = ($1, lc $2); $hex =~ s/^#ff([0-9a-f]{6})$/#$1/; def($name, "color", $hex, $file, $n);
            }
            next;
        }
        if ($l =~ /^\s*(?:(?:private|internal|public)\s+)?(?:val|var)\s+(\w+)\s*(?::\s*\w+\s*)?=\s*(.+)$/) {
            my ($name, $rhs) = ($1, $2);
            if    ($rhs =~ /^Color\(\s*0x([0-9a-fA-F]{8})\s*\)/) { def($name, "color", argb($1), $file, $n) }
            elsif ($rhs =~ /^([\d.]+)\.dp\b/) { my $v = "$1dp"; def($name, $name =~ /radius|corner|shape|round/i ? "radius" : "space", $v, $file, $n) }
            elsif ($rhs =~ /^([\d.]+)\.sp\b/) { def($name, "size", "$1sp", $file, $n) }
            elsif ($rhs =~ /^FontFamily\(\s*Font\(\s*R\.font\.(\w+)/) { def($name, "font", $1, $file, $n) }
            elsif ($rhs =~ /^(Color\.[A-Z]\w*(?:\.copy\([^)]*\))?)/) { def($name, "color", $1, $file, $n) }   # a role over a Compose constant
        }
        # Keys of Typography(…), Shapes(…) and the color schemes.
        $style = $1 if $l =~ /\b((?:display|headline|title|body|label)(?:Large|Medium|Small))\s*=\s*TextStyle\(/;
        if ($style) {
            def("type.$style", "size", "$1sp", $file, $n) if $l =~ /\bfontSize\s*=\s*([\d.]+)\.sp\b/;
            def("type.$style", "weight", weight($1), $file, $n) if $l =~ /\bfontWeight\s*=\s*FontWeight\.(\w+)/;
        }
        def("shapes.$1", "radius", "$2dp", $file, $n) while $l =~ /\b(extraSmall|small|medium|large|extraLarge)\s*=\s*RoundedCornerShape\(\s*([\d.]+)\.dp\s*\)/g;
        $scheme = 1 if $l =~ /\b(?:light|dark)ColorScheme\(/;
        if ($scheme) {
            def("scheme.$1", "color", $2, $file, $n) while $l =~ /\b(primary|onPrimary|secondary|onSecondary|tertiary|background|onBackground|surface|onSurface|surfaceVariant|onSurfaceVariant|error|onError|outline)\s*=\s*(\w+)/g;
            $scheme = 0 if $l =~ /^\s*\)/;
        }
    }
}   # file:line of each definition, so a definition line is not counted as a use or a literal
for my $d (values %def) {
    my $name = $d->{name}; my $value = join " / ", @{ $d->{values} };
    my $key = join "\t", $d->{kind}, "token", $name, $value;
    $row{$key} = { uses => 0, files => {}, where => $d->{where} };
    my $re = $name =~ /^shapes\.(\w+)/ ? qr/\bshapes\.$1\b/
        : $name =~ /^scheme\.(\w+)/ ? qr/\bcolorScheme\.$1\b/
        : $name =~ /^type\.(\w+)/ ? qr/\btypography\.$1\b/
        : qr/(?<![\w.])\Q$name\E\b(?!\s*(?::\s*\w+\s*)?=[^=])/;   # not the definition, typed or not
    for my $file (grep { /\.kt$/ } @files) {
        my @l = @{ $lines{$file} }; my $n = 0;
        $n += () = $_ =~ /$re/g for @l;
        $n += () = $src{$file} =~ /\bR\.color\.\Q$name\E\b/g if $d->{where} =~ /\.xml:/;
        if ($n) { $row{$key}{uses} += $n; $row{$key}{files}{$file} = 1 }
    }
}
# The scheme roles and typography keys are reached through MaterialTheme: those uses are counted on the token rows.
for my $file (grep { /\.kt$/ } @files) {
    my @l = @{ $lines{$file} };
    for my $i (0 .. $#l) {
        my ($l, $n) = ($l[$i], $i + 1);
        add("color", "system", "colorScheme.$1", "-", $file, $n) while $l =~ /\bMaterialTheme\.colorScheme\.(\w+)/g;
        add("size", "system", "typography.$1", "-", $file, $n) while $l =~ /\bMaterialTheme\.typography\.(\w+)/g;
        add("radius", "system", "shapes.$1", "-", $file, $n) while $l =~ /\bMaterialTheme\.shapes\.(\w+)/g;
        add("radius", "system", $1, "-", $file, $n) while $l =~ /\b(CircleShape|RectangleShape)\b/g;
        add("font", "system", "FontFamily.$1", "-", $file, $n) while $l =~ /\bFontFamily\.(Default|SansSerif|Serif|Monospace|Cursive)\b/g;
        add("icon", "system", "Icons.$1", "-", $file, $n) while $l =~ /\bIcons\.((?:AutoMirrored\.)?(?:Filled|Outlined|Rounded|Sharp|TwoTone|Default))\.\w+/g;
        add("icon", "literal", "-", "drawable", $file, $n) while $l =~ /\b(?:painterResource|vectorResource)\(\s*(?:id\s*=\s*)?R\.drawable\.\w+/g;
        add("motion", "system", $1, "-", $file, $n) while $l =~ /\b(FastOutSlowInEasing|LinearOutSlowInEasing|FastOutLinearInEasing|LinearEasing|EaseInOut\w*|MaterialTheme\.motionScheme\.\w+)\b/g;
        next if $defLine{"$file:$n"};
        add("color", "literal", "-", argb($1), $file, $n) while $l =~ /\bColor\(\s*0x([0-9a-fA-F]{8})\s*\)/g;
        add("color", "literal", "-", "Color.$1", $file, $n) while $l =~ /\bColor\.(White|Black|Red|Green|Blue|Gray|LightGray|DarkGray|Yellow|Cyan|Magenta)\b/g;
        add("size", "literal", "-", "$1sp", $file, $n) while $l =~ /\bfontSize\s*=\s*([\d.]+)\.sp\b/g;
        add("weight", "literal", "-", weight($1), $file, $n) while $l =~ /\bfontWeight\s*=\s*FontWeight\.(\w+)/g;
        add("font", "literal", "-", $1, $file, $n) while $l =~ /\bFont\(\s*R\.font\.(\w+)/g;
        add("radius", "literal", "-", "$1dp", $file, $n) while $l =~ /\bRoundedCornerShape\(\s*(?:size\s*=\s*)?([\d.]+)\.dp\s*\)/g;
        while ($l =~ /\b(?:padding|spacedBy|height|width|Spacer)\s*\(([^()]*(?:\([^()]*\))?[^()]*)\)/g) {
            my ($call, $args) = ($&, $1);
            next if $call =~ /^(?:height|width)/ && $l !~ /Spacer\s*\(/;
            add("space", "literal", "-", "${_}dp", $file, $n) for $args =~ /(?<![\w.])([1-9][\d.]*)\.dp\b/g;
        }
        add("motion", "literal", "-", "${1}ms", $file, $n) while $l =~ /\btween\(\s*(?:durationMillis\s*=\s*)?(\d+)/g;
        add("motion", "literal", "-", "spring", $file, $n) while $l =~ /\bspring\s*\(/g;
    }
    # Screens: navigation destinations and screen composables.
    my $s = $src{$file};
    while ($s =~ /\bcomposable\s*(?:<\s*(\w+)\s*>|\(\s*(?:route\s*=\s*)?"([^"]+)")/g) {
        add("screen", "system", $1 // $2, "-", $file, lineat($s, $-[0]));
    }
    while ($s =~ /\@Composable\s+(?:(?:private|internal)\s+)?fun\s+(\w+Screen)\s*\(/g) {
        add("screen", "system", $1, "-", $file, lineat($s, $-[1]));
    }
}

my @kinds = qw(color font size weight radius space icon motion screen);
my %korder; @korder{@kinds} = 0 .. $#kinds;
my %oorder = (token => 0, system => 1, literal => 2);
print join("\t", qw(kind origin name value uses files where)), "\n";
my %sum;
# A role the project defines (scheme.primary, type.bodyLarge, shapes.small) is counted on its token row only.
my %roles = (colorScheme => "scheme", typography => "type", shapes => "shapes");
for my $key (keys %row) {
    my ($kind, $origin, $name) = split /\t/, $key;
    next unless $origin eq "system" && $name =~ /^(colorScheme|typography|shapes)\.(\w+)$/;
    my $t = "$roles{$1}.$2";
    delete $row{$key} if grep { (split /\t/)[2] eq $t && (split /\t/)[1] eq "token" } keys %row;
}
for my $key (sort {
        my @a = split /\t/, $a; my @b = split /\t/, $b;
        $korder{$a[0]} <=> $korder{$b[0]} || $oorder{$a[1]} <=> $oorder{$b[1]}
        || $row{$b}{uses} <=> $row{$a}{uses} || $a cmp $b } keys %row) {
    my $r = $row{$key}; my ($kind, $origin) = split /\t/, $key;
    printf "%s\t%d\t%d\t%s\n", $key, $r->{uses}, scalar keys %{ $r->{files} }, $r->{where};
    $sum{$kind}{$origin}{n}++; $sum{$kind}{$origin}{uses} += $r->{uses};
}
for my $k (@kinds) {
    next unless $sum{$k};
    if ($k eq "screen") { printf "# screen: %d\n", $sum{$k}{system}{n} // 0; next }
    my ($all, @parts) = (0);
    for my $o (qw(token system literal)) {
        my ($n, $u) = ($sum{$k}{$o}{n} // 0, $sum{$k}{$o}{uses} // 0); $all += $u;
        push @parts, sprintf "%d %s (%d use%s)", $n, $o, $u, $u == 1 ? "" : "s";
    }
    printf "# %s: %s; literal share %d%%\n", $k, join(", ", @parts), $all ? int(100 * ($sum{$k}{literal}{uses} // 0) / $all + 0.5) : 0;
}
'
