#!/usr/bin/env bash
# Read-only inventory of the visual values a SwiftUI app uses (the identity verb, step 1): colors, fonts, text sizes,
# weights, radii, spacing, icons, motion and screens, with how often and where. Theme files and asset catalogs are
# read here (they hold the definitions), unlike ios-scan.sh.
#
# Usage:   tokens.sh <path ...>            (default: current directory)
# Env:     SCAN_EXCLUDE="a:b"              extra path substrings to skip
# Output:  TSV, header first: kind origin name value uses files where (references/identity.md § The inventory).
#          origin: token (a colorset of an asset catalog, a `static let` Color, Font or CGFloat whose name says
#          radius or spacing, named `Type.name`, also when it names a system value; a View extension that sets
#          a font, named `name()`), system (text styles, semantic colors and hues, weights, SF Symbols,
#          animation presets, .default for a withAnimation with none, .padding() with no value), literal (a raw value outside a token definition: a
#          deviation). Then one `#` summary line per kind.
#          String catalogs (.xcstrings): one string row per key and language with no value, system ("key as en",
#          the source language shows the key) or literal ("no pt-BR", the source text shows instead), and a
#          `# string` line; stale keys and keys not to translate are left out. With a catalog, a literal in a
#          localizable SwiftUI call (Text, Button, Label, Picker, .alert, .navigationTitle, .accessibilityLabel, ...)
#          that is no key of any catalog: string literal "not in a catalog" (it shows as written in every language).
#          Not read: interpolated literals, Text(verbatim:), a String the code builds or returns.
#          The AccentColor colorset tints every control, link and selection with no reference in code: its row
#          says so in `where` ("... (global tint)"), and its `uses` count only the explicit Color.accentColor.
# Masked:  #Preview blocks and PreviewProvider types.
# Skipped: .build, DerivedData, Pods, Carthage, *Tests/ and *UITests/ folders.
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

find "${paths[@]}" \( -name .build -o -name DerivedData -o -name Pods -o -name Carthage -o -name .git \
    -o -name '*Tests' -o -name '*UITests' \) -prune -o \
    -type f \( -name '*.swift' -o -name '*.xcstrings' -o -path '*.colorset/Contents.json' \) -print0 |
    sort -z |
    SCAN_EXCLUDE="${SCAN_EXCLUDE:-}" perl -CSD -Mutf8 -e '
use strict; use warnings;
binmode(STDIN, ":raw");
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{SCAN_EXCLUDE} // "");
@files = grep { my $f = $_; !grep { index($f, $_) >= 0 } @exclude } @files;

my (%row, %lines, %src, %def, %defLine);
sub add {
    my ($kind, $origin, $name, $value, $file, $line) = @_;
    my $r = $row{join "\t", $kind, $origin, $name, $value} //= { uses => 0, files => {}, where => "$file:$line" };
    $r->{uses}++; $r->{files}{$file} = 1;
}
sub def {
    my ($name, $kind, $value, $file, $line, $re) = @_;
    $defLine{"$file:$line"} = 1;
    my $d = $def{"$kind\t$name"} //= { kind => $kind, name => $name, values => [], where => "$file:$line", re => $re };
    push @{ $d->{values} }, $value unless grep { $_ eq $value } @{ $d->{values} };
}
sub lineat { my ($s, $pos) = @_; 1 + (() = substr($s, 0, $pos) =~ /\n/g) }
sub byte { my $v = shift; $v =~ /^0x([0-9a-f]{2})$/i ? hex $1 : $v <= 1 ? int($v * 255 + 0.5) : int $v }
sub rgb { sprintf "#%02x%02x%02x", map { byte($_) } @_ }
sub num { my $v = shift; $v =~ s/\.0+$//; $v }
# A string catalog: one row per key and language with no value there. In the source language the key itself shows
# (system, "key as en"); in another language the source text shows in its place (literal, "no pt-BR"). Stale keys and keys marked not to translate are left out.
my (%cat, %catKeys, %catSource, %allKeys);
sub strings {
    my ($file, $json) = @_;
    require JSON::PP;
    my $c = eval { JSON::PP->new->decode($json) } or return;
    my $src = $c->{sourceLanguage} // "en";
    $catSource{$src} = 1; $catKeys{$file} = 0;
    my %langs = ($src => 1);
    $langs{$_} = 1 for map { keys %{ $_->{localizations} // {} } } values %{ $c->{strings} // {} };
    for my $key (keys %{ $c->{strings} // {} }) {
        my $e = $c->{strings}{$key};
        $allKeys{$key} = 1;
        next if ($e->{extractionState} // "") eq "stale" || (exists $e->{shouldTranslate} && !$e->{shouldTranslate});
        $catKeys{$file}++;
        for my $lang (keys %langs) {
            my $l = $e->{localizations}{$lang} // {};
            my $has = length($l->{stringUnit}{value} // "") || $l->{variations} || $l->{substitutions};
            $cat{$lang}{n}++;
            next if $has;
            $cat{$lang}{missing}++;
            my $k = $key =~ s/\t/\\t/gr =~ s/\n/\\n/gr;
            $lang eq $src ? add("string", "system", $k, "key as $lang", $file, 1) : add("string", "literal", $k, "no $lang", $file, 1);
        }
    }
}

for my $file (@files) {
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    my @l = <$fh>; close $fh;
    if ($file =~ /\.xcstrings$/) { strings($file, join "", @l); next }
    if ($file =~ /\.colorset\/Contents\.json$/) {
        my ($name) = $file =~ m{([^/]+)\.colorset/Contents\.json$};
        my $s = join "", @l;
        for my $entry (split /"idiom"/, $s) {
            my %c; $c{$1} = $2 while $entry =~ /"(red|green|blue)"\s*:\s*"([^"]+)"/g;
            next unless keys %c == 3;
            def($name, "color", rgb(@c{qw(red green blue)}), $file, 1, qr/\bColor\(\s*"\Q$name\E"|(?:\bColor|(?<![\w"]))\.\Q${\ lcfirst $name}\E\b/);
        }
        $def{"color\tAccentColor"}{tint} = 1 if $name eq "AccentColor" && $def{"color\tAccentColor"};   # tints every control unreferenced
        next;
    }
    my ($in, $depth, $opened) = (0, 0, 0);
    for my $i (0 .. $#l) {
        $in = 1, $depth = 0, $opened = 0
            if !$in && ($l[$i] =~ /^\s*#Preview\b/ || $l[$i] =~ /\bstruct\s+\w+\s*:[^{]*\bPreviewProvider\b/);
        next unless $in;
        my $line = $l[$i]; $l[$i] = "\n";
        my $o = () = $line =~ /\{/g; my $c = () = $line =~ /\}/g;
        $depth += $o - $c; $opened ||= $o > 0;
        $in = 0 if $opened && $depth <= 0;
    }
    my $s = join "", @l;
    $s =~ s{/\*.*?\*/}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{(?:^|(?<=\s))//[^\n]*}{}gm;
    $src{$file} = $s; $lines{$file} = [ split /\n/, $s, -1 ];
}
my @swift = grep { /\.swift$/ } @files;

# Token definitions in Swift: static members of a type or an extension, named Type.name.
for my $file (@swift) {
    my @l = @{ $lines{$file} }; my $type = "";
    for my $i (0 .. $#l) {
        my ($l, $n) = ($l[$i], $i + 1);
        $type = $1 if $l =~ /^\s*(?:(?:public|internal|private|fileprivate)\s+)?(?:enum|struct|extension|class)\s+(\w+)/;
        # A text style as a View modifier: func readerBody() -> some View { font(.body) }
        if ($l =~ /\bfunc\s+(\w+)\(\)\s*->\s*some\s+View\s*\{\s*(?:self\.)?font\(\s*(?:Font)?(\.[^{}]*?)\)\s*\}/) {
            def("$1()", "size", $2, $file, $n, qr/\.\Q$1\E\(\)/); next;
        }
        next unless $l =~ /\bstatic\s+(?:let|var)\s+(\w+)\s*(?::\s*(\w+)\s*)?(?:=|\{)\s*(.*)$/;
        my ($name, $t, $rhs) = ($1, $2 // "", $3);
        my $full = "$type.$name";
        my $re = $type =~ /^(?:Color|Font|ShapeStyle|CGFloat|Double)$/ ? qr/(?:\b\Q$type\E|(?<![\w"]))\.\Q$name\E\b/ : qr/\b\Q$type\E\.\Q$name\E\b/;
        if ($rhs =~ /Color\(\s*red:\s*([\d.]+)\s*,\s*green:\s*([\d.]+)\s*,\s*blue:\s*([\d.]+)/) { def($full, "color", rgb($1, $2, $3), $file, $n, $re) }
        elsif ($rhs =~ /Color\(\s*hex:\s*(?:"#?|0x)([0-9a-fA-F]{6})/) { def($full, "color", "#" . lc $1, $file, $n, $re) }
        elsif ($rhs =~ /Color\(\s*"(\w+)"/) { def($full, "color", "asset $1", $file, $n, $re) }
        elsif ($rhs =~ /Font\.custom\(\s*"([^"]+)"(?:[^)]*\bsize:\s*([\d.]+))?/ || $rhs =~ /^\.custom\(\s*"([^"]+)"(?:[^)]*\bsize:\s*([\d.]+))?/) {
            my ($family, $size) = ($1, $2);
            def($full, "font", $family, $file, $n, $re); def($full, "size", num($size) . "pt", $file, $n, $re) if defined $size;
        }
        elsif ($rhs =~ /(?:Font)?\.system\(\s*size:\s*([\d.]+)/) { def($full, "size", num($1) . "pt", $file, $n, $re) }
        elsif ($t =~ /^(?:Color|Font)$/ && $rhs =~ /^(?:Color|Font)?(\.\w+(?:\.\w+(?:\([^)]*\))?)*)/) {   # a role over a system value
            def($full, $t eq "Color" ? "color" : "size", $1, $file, $n, $re);
        }
        elsif ($rhs =~ /^([\d.]+)\s*$/) {
            my $v = num($1) . "pt";
            if    ("$type.$name" =~ /radius|corner|round/i) { def($full, "radius", $v, $file, $n, $re) }
            elsif ("$type.$name" =~ /spac|pad|gap|inset|margin|gutter/i) { def($full, "space", $v, $file, $n, $re) }
        }
    }
}
for my $d (values %def) {
    my $key = join "\t", $d->{kind}, "token", $d->{name}, join(" / ", @{ $d->{values} });
    $row{$key} = { uses => 0, files => {}, where => $d->{where} . ($d->{tint} ? " (global tint)" : "") };
    for my $file (@swift) {
        my $n = 0;
        for my $i (0 .. $#{ $lines{$file} }) {
            next if $defLine{"$file:" . ($i + 1)};
            $n += () = $lines{$file}[$i] =~ /$d->{re}/g;
        }
        if ($n) { $row{$key}{uses} += $n; $row{$key}{files}{$file} = 1 }
    }
}

my $styles = qr/largeTitle|title|title2|title3|headline|subheadline|body|callout|footnote|caption|caption2/;
my $hues = qr/red|orange|yellow|green|mint|teal|cyan|blue|indigo|purple|pink|brown|gray|black|white/;
my $roles = qr/primary|secondary|tertiary|quaternary|accentColor|tint/;
# The calls whose first string literal is a LocalizedStringKey (or a String(localized:) key).
my $localized = qr/(?:\b(?:Text|Button|Label|Toggle|Picker|Section|TextField|SecureField|Link|Menu|NavigationLink|LabeledContent|Stepper|LocalizedStringKey)\(|\.(?:navigationTitle|alert|confirmationDialog|accessibilityLabel|accessibilityHint|help)\(|\bString\(localized:)\s*/;
for my $file (@swift) {
    my @l = @{ $lines{$file} };
    for my $i (0 .. $#l) {
        my ($l, $n) = ($l[$i], $i + 1);
        next if $defLine{"$file:$n"};
        # Color
        my $accentSet = $def{"color\tAccentColor"};   # the AccentColor colorset is counted on its token row
        while ($l =~ /\bColor\.($roles|$hues)\b/g) { add("color", "system", ".$1", "-", $file, $n) unless $1 eq "accentColor" && $accentSet }
        add("color", "system", ".$1", "-", $file, $n) while $l =~ /\.(?:foregroundStyle|foregroundColor|tint|background|fill|stroke|strokeBorder)\(\s*\.($roles|$hues|background)\b/g;
        add("color", "system", ".$1", "-", $file, $n) while $l =~ /\bColor\(\s*(?:uiColor:\s*|nsColor:\s*)?\.(\w+)\s*\)/g;
        add("color", "literal", "-", rgb($1, $2, $3), $file, $n) while $l =~ /\bColor\(\s*(?:\.sRGB,\s*)?red:\s*([\d.]+)\s*,\s*green:\s*([\d.]+)\s*,\s*blue:\s*([\d.]+)/g;
        add("color", "literal", "-", "#" . lc $1, $file, $n) while $l =~ /\bColor\(\s*hex:\s*(?:"#?|0x)([0-9a-fA-F]{6})/g;
        add("color", "literal", "-", "white " . num($1), $file, $n) while $l =~ /\bColor\(\s*white:\s*([\d.]+)/g;
        add("color", "literal", "-", "#colorLiteral", $file, $n) while $l =~ /#colorLiteral\(/g;
        # Type
        add("size", "system", ".$1", "-", $file, $n) while $l =~ /(?:\.font\(\s*|\bFont)\.($styles)\b/g;
        add("size", "system", ".$1", "-", $file, $n) while $l =~ /\.system\(\s*\.($styles)\b/g;
        add("font", "system", "design .$1", "-", $file, $n) while $l =~ /\bdesign:\s*\.(default|rounded|serif|monospaced)\b/g;
        add("size", "literal", "-", num($1) . "pt", $file, $n) while $l =~ /\.system\(\s*size:\s*([\d.]+)/g;
        while ($l =~ /\bFont\.custom\(\s*"([^"]+)"(?:[^)]*\bsize:\s*([\d.]+))?|\.font\(\s*\.custom\(\s*"([^"]+)"(?:[^)]*\bsize:\s*([\d.]+))?/g) {
            my ($family, $size) = ($1 // $3, $2 // $4);
            add("font", "literal", "-", $family, $file, $n); add("size", "literal", "-", num($size) . "pt", $file, $n) if defined $size;
        }
        add("weight", "system", ".$1", "-", $file, $n) while $l =~ /(?:\.fontWeight\(|\bweight:)\s*\.(\w+)/g;
        add("weight", "system", ".bold", "-", $file, $n) while $l =~ /\.bold\(\s*\)/g;
        # Shape
        add("radius", "literal", "-", num($1) . "pt", $file, $n) while $l =~ /\bcornerRadius(?::|\()\s*([\d.]+)\b/g;
        add("radius", "system", $1, "-", $file, $n) while $l =~ /\b(Capsule|Circle|ContainerRelativeShape)\(\s*\)/g;
        add("space", "system", "padding()", "-", $file, $n) while $l =~ /\.padding\(\s*\)/g;
        add("space", "literal", "-", num($1) . "pt", $file, $n) while $l =~ /\.padding\(\s*(?:\.\w+|\[[^\]]*\])?\s*,?\s*([\d.]+)\s*\)/g;
        add("space", "literal", "-", num($1) . "pt", $file, $n) while $l =~ /\bspacing:\s*([\d.]+)\b/g;
        # Icons
        while ($l =~ /\b(?:systemName|systemImage):\s*"([^"]+)"/g) { add("icon", "system", $1 =~ /\.fill\b/ ? "sf-symbols.fill" : "sf-symbols", "-", $file, $n) }
        add("icon", "literal", "-", "asset image", $file, $n) while $l =~ /\bImage\(\s*"[^"]+"/g;
        # Strings: a localizable literal that no catalog holds (interpolated ones are formats: left out)
        if (%catKeys) {
            while ($l =~ /$localized"((?:[^"\\]|\\.)*)"/g) {
                my $k = $1; next if $k eq "" || $k =~ /\\\(/;
                $k =~ s/\\(["\\])/$1/g;
                add("string", "literal", $k, "not in a catalog", $file, $n) unless $allKeys{$k};
            }
        }
        # Motion
        add("motion", "system", ".$1", "-", $file, $n) while $l =~ /(?:\.animation\(|withAnimation\(|\banimation:)\s*\.(\w+)/g;
        # withAnimation with no animation runs the default animation of SwiftUI
        add("motion", "system", ".default", "-", $file, $n) while $l =~ /\bwithAnimation\s*(?:\(\s*\))?\s*\{/g;
        if ($l =~ /\.animation\(|withAnimation\(|\.transition\(|\banimation:/) {
            add("motion", "literal", "-", num($1) . "s", $file, $n) while $l =~ /\bduration:\s*([\d.]+)/g;
        }
    }
    # Screens: views whose name ends in Screen, or that set a navigation title.
    my $s = $src{$file};
    my @views; push @views, [$1, $-[1]] while $s =~ /\bstruct\s+(\w+)\s*:\s*(?:[\w, ]*\b)?View\b/g;
    for my $v (0 .. $#views) {
        my ($name, $at) = @{ $views[$v] };
        my $body = substr($s, $at, ($v < $#views ? $views[$v + 1][1] : length $s) - $at);
        add("screen", "system", $name, "-", $file, lineat($s, $at)) if $name =~ /Screen$/ || $body =~ /\.navigationTitle\(/;
    }
}

my @kinds = qw(color font size weight radius space icon motion screen string);
my %korder; @korder{@kinds} = 0 .. $#kinds;
my %oorder = (token => 0, system => 1, literal => 2);
print join("\t", qw(kind origin name value uses files where)), "\n";
my %sum;
for my $key (sort {
        my @a = split /\t/, $a; my @b = split /\t/, $b;
        $korder{$a[0]} <=> $korder{$b[0]} || $oorder{$a[1]} <=> $oorder{$b[1]}
        || ($a[0] eq "string" ? $a[3] cmp $b[3] : 0) || $row{$b}{uses} <=> $row{$a}{uses} || $a cmp $b } keys %row) {
    my $r = $row{$key}; my ($kind, $origin) = split /\t/, $key;
    printf "%s\t%d\t%d\t%s\n", $key, $r->{uses}, scalar keys %{ $r->{files} }, $r->{where};
    $sum{$kind}{$origin}{n}++; $sum{$kind}{$origin}{uses} += $r->{uses};
}
for my $k (@kinds) {
    next if $k eq "string";
    if ($k eq "screen") { printf "# screen: %d\n", $sum{$k}{system}{n} // 0; next }
    my ($all, @parts) = (0);
    for my $o (qw(token system literal)) {
        my ($n, $u) = ($sum{$k}{$o}{n} // 0, $sum{$k}{$o}{uses} // 0); $all += $u;
        push @parts, sprintf "%d %s (%d use%s)", $n, $o, $u, $u == 1 ? "" : "s";
    }
    printf "# %s: %s; literal share %d%%\n", $k, join(", ", @parts), $all ? int(100 * ($sum{$k}{literal}{uses} // 0) / $all + 0.5) : 0;
}
if (%catKeys) {
    my $keys = 0; $keys += $_ for values %catKeys;
    my @src = sort keys %catSource;
    printf "# string: %d key%s in %d catalog%s, source %s; %s\n", $keys, $keys == 1 ? "" : "s",
        scalar keys %catKeys, keys %catKeys == 1 ? "" : "s", join("+", @src),
        join "; ", map { $catSource{$_} ? sprintf("%s (source) %d shown as the key", $_, $cat{$_}{missing} // 0) : sprintf("%s %d without a value", $_, $cat{$_}{missing} // 0) }
            ((grep { $cat{$_} } @src), sort grep { !$catSource{$_} } keys %cat);
    my $loose = grep { /^string\tliteral\t.*\tnot in a catalog$/ } keys %row;
    printf "# string: %d literal%s in code not in a catalog\n", $loose, $loose == 1 ? "" : "s" if $loose;
}
'
