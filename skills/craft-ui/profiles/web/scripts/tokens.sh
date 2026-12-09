#!/usr/bin/env bash
# Read-only inventory of the visual values a web app uses (the identity verb, step 1): colors, fonts, text sizes,
# weights, radii, spacing, icons, motion and screens, with how often and where. Token folders are read here (they
# hold the definitions), unlike web-scan.sh.
#
# Usage:   tokens.sh <path ...>            (default: current directory)
# Env:     SCAN_EXCLUDE="a:b"              extra path substrings to skip
# Output:  TSV, header first: kind origin name value uses files where (references/identity.md § The inventory).
#          origin: token (a CSS custom property, a Sass variable, a Tailwind theme key), system (Tailwind's default
#          scale, CSS system colors, generic families), literal (a raw value outside a token definition: a deviation).
#          Then one `#` summary line per kind.
# Skipped: node_modules, dist, build, out, coverage, framework output, *.stories.*, *.test.*, *.spec.*, __tests__,
#          test(s)/ and e2e/ folders, Python virtualenvs (venv, .venv*, site-packages), *.d.ts, *.min.*. Not read: values built at runtime, CSS-in-JS theme objects.
# Colors:  a hex or color function, a bare HSL triple (shadcn: `--primary: 222 47% 11%`, shown as hsl(222,47%,11%)), or a
#          var(--x) alias of a known color token; a custom property with a neutral name and any other value is not read.
set -euo pipefail

paths=("$@")
[[ ${#paths[@]} -eq 0 ]] && paths=(".")

find "${paths[@]}" \( -name node_modules -o -name dist -o -name build -o -name out -o -name coverage \
    -o -name .next -o -name .nuxt -o -name .svelte-kit -o -name .output -o -name storybook-static -o -name .git \
    -o -name __tests__ -o -name test -o -name tests -o -name e2e -o -name 'venv' -o -name '.venv*' -o -name site-packages \) -prune -o \
    -type f \( -name '*.css' -o -name '*.scss' -o -name '*.sass' -o -name '*.less' -o -name '*.html' -o -name '*.htm' \
    -o -name '*.jsx' -o -name '*.tsx' -o -name '*.js' -o -name '*.ts' -o -name '*.mjs' -o -name '*.cjs' \
    -o -name '*.vue' -o -name '*.svelte' -o -name '*.astro' -o -name '*.mdx' \) \
    -not -name '*.stories.*' -not -name '*.test.*' -not -name '*.spec.*' -not -name '*.d.ts' -not -name '*.min.*' -print0 |
    sort -z |
    SCAN_EXCLUDE="${SCAN_EXCLUDE:-}" perl -CSD -Mutf8 -e '
use strict; use warnings;
binmode(STDIN, ":raw");
my @files = do { local $/ = "\0"; map { s/\0\z//r } <STDIN> };
my @exclude = grep { length } split /:/, ($ENV{SCAN_EXCLUDE} // "");
@files = grep { my $f = $_; !grep { index($f, $_) >= 0 } @exclude } @files;

my (%row, %src, %lines);   # %row{"kind\torigin\tname\tvalue"} = { uses, files => {}, where }
sub add {
    my ($kind, $origin, $name, $value, $file, $line, $n) = @_;
    my $r = $row{join "\t", $kind, $origin, $name, $value} //= { uses => 0, files => {}, where => "$file:$line" };
    $r->{uses} += $n // 1; $r->{files}{$file} = 1 if ($n // 1) > 0;
}
sub lineat { my ($s, $pos) = @_; 1 + (() = substr($s, 0, $pos) =~ /\n/g) }
sub hex6 { my $h = lc shift; $h =~ s/^#([0-9a-f])([0-9a-f])([0-9a-f])$/#$1$1$2$2$3$3/; $h }
sub color {   # rgb(0 0 0 / .5) and rgb(0, 0, 0) both read with commas: rgb(0,0,0/.5), rgb(0,0,0)
    my $v = shift; return hex6($v) if $v =~ /^#/;
    $v = lc($v) =~ s/^\s+|\s+$//gr =~ s/\s*([,\/()])\s*/$1/gr; $v =~ s/\s+/,/g; $v
}
my %weight = (100 => "thin", 200 => "extralight", 300 => "light", 400 => "regular", normal => "regular",
    500 => "medium", 600 => "semibold", 700 => "bold", bold => "bold", 800 => "extrabold", 900 => "black");

for my $file (@files) {
    open(my $fh, "<:encoding(UTF-8)", $file) or next;
    local $/; my $s = <$fh>; close $fh;
    $s =~ s{/\*.*?\*/}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{<!--.*?-->}{ $& =~ s/[^\n]//gr }gse;
    $s =~ s{(?:^|(?<=[\s;{}(,]))//[^\n]*}{}gm;
    $src{$file} = $s; $lines{$file} = [ split /\n/, $s, -1 ];
}

my $colorLit = qr/#[0-9a-fA-F]{3,8}\b|\b(?:rgba?|hsla?|oklch|oklab|lab|lch)\((?![^)]*var\()[^)]*\)/;   # hsl(var(--x)) is a token use
my $hslTriple = qr/^\s*(\d*\.?\d+)(?:deg)?\s+(\d*\.?\d+%)\s+(\d*\.?\d+%)\s*(?:\/\s*(\d*\.?\d+%?)\s*)?$/;   # shadcn: --primary: 222 47% 11%
my $varRef = qr/^\s*var\(\s*(--[\w-]+)\s*\)\s*$/;   # --brand: var(--blue-600)
sub kindOf {   # the kind of a token, from its name and value
    my ($name, $value) = @_;
    return "color" if $value =~ /^\s*(?:$colorLit)\s*$/ || $value =~ $hslTriple || $name =~ /colou?r|-bg\b|-fg\b|ink|surface|accent|border-c/i;
    return "radius" if $name =~ /radius|rounded/i;
    return "space" if $name =~ /spac|gap|gutter|pad|margin|inset/i;
    return "weight" if $name =~ /weight/i;
    return "size" if $name =~ /font-size|text-size|\bfs\b|type-scale|^-?-?text-|^\$?text-/i;
    return "font" if $name =~ /font|family|typeface/i;
    return "motion" if $name =~ /duration|ease|easing|transition|motion/i;
    return "";
}

# Token definitions: CSS custom properties, Sass variables, the Tailwind theme.
my %def;   # name => { kind, values => [], where }
my @raw;   # custom properties and Sass variables in source order: { name, value, where, k }
for my $file (@files) {
    my @l = @{ $lines{$file} };
    for my $i (0 .. $#l) {
        while ($l[$i] =~ /(?<![\w-])(--[\w-]+|\$[\w-]+)\s*:\s*([^;{}]+?)\s*(?:;|$)/g) {
            push @raw, { name => $1, value => $2, where => "$file:" . ($i + 1) };
        }
    }
    next unless $file =~ m{(?:^|/)tailwind\.config\.[cm]?[jt]s$};
    my %section = (colors => "color", borderRadius => "radius", spacing => "space", fontFamily => "font",
        fontSize => "size", fontWeight => "weight", transitionDuration => "motion", transitionTimingFunction => "motion");
    my $s = $src{$file}; my @path;
    while ($s =~ /\G.*?(?:(["\x27]?)([\w.-]+)\1\s*:\s*(?:(\{)|["\x27]([^"\x27]*)["\x27]|\[\s*["\x27]([^"\x27]*)["\x27][^\]]*\])|(\}))/gs) {
        my ($key, $open, $str, $arr, $close) = ($2, $3, $4, $5, $6); my $at = $-[2];
        if ($close) { pop @path; next }
        if ($open) { push @path, $key; next }
        my @p = grep { $_ ne "theme" && $_ ne "extend" } @path, $key;
        my $k = $section{ shift @p // "" } or next;
        my $name = join "-", grep { $_ ne "DEFAULT" } @p;
        my $value = $str // $arr;
        $value = color($value) if $k eq "color" && $value =~ /^$colorLit$/;
        $def{"tw:$name:$k"} = { kind => $k, values => [$value], where => "$file:" . lineat($s, $at), tw => $name };
    }
}
# A definition has the kind of its name or value; a var(--x) alias takes the kind of x, once x has one.
my %kindOfName;
for (my $changed = 1; $changed;) {
    $changed = 0;
    for my $d (grep { !$_->{k} } @raw) {
        my $k = kindOf($d->{name}, $d->{value});
        if (!$k) { my ($ref) = $d->{value} =~ $varRef; $k = $kindOfName{$ref} if defined $ref && $kindOfName{$ref} }
        next unless $k;
        $d->{k} = $k; $kindOfName{ $d->{name} } //= $k; $changed = 1;
    }
}
for my $r (grep { $_->{k} } @raw) {
    my ($name, $value, $k) = @{$r}{qw(name value k)};
    my $d = $def{$name} //= { kind => $k, values => [], where => $r->{where} };
    if ($k eq "color" && $value =~ /^$colorLit$/) { $value = color($value) }
    elsif ($k eq "color" && (my @h = $value =~ $hslTriple)) { $value = defined $h[3] ? "hsla($h[0],$h[1],$h[2],$h[3])" : "hsl($h[0],$h[1],$h[2])" }
    push @{ $d->{values} }, $value unless grep { $_ eq $value } @{ $d->{values} };
}

# Tailwind utility prefixes per kind, for the uses of a theme key and of the default scale.
my %twPrefix = (color => qr/(?:bg|text|border(?:-[trblxyse])?|ring|fill|stroke|from|via|to|outline|divide|accent|caret|decoration|placeholder|shadow)/,
    radius => qr/rounded(?:-[trblse]{1,2})?/, space => qr/-?(?:p[xytblrse]?|m[xytblrse]?|gap(?:-[xy])?|space-[xy]|inset(?:-[xy])?|top|left|right|bottom)/,
    font => qr/font/, size => qr/text/, weight => qr/font/, motion => qr/(?:duration|ease)/);
my $tw4 = qr/^--(color|radius|spacing|font|text|font-weight|ease|duration)-(.+)$/;
my %tw4kind = (color => "color", radius => "radius", spacing => "space", font => "font", text => "size",
    "font-weight" => "weight", ease => "motion", duration => "motion");
for my $name (sort keys %def) {
    my $d = $def{$name};
    my $value = join " / ", @{ $d->{values} };
    my ($file0, $line0) = $d->{where} =~ /^(.*):(\d+)$/;
    my $shown = $d->{tw} // $name;
    my $key = join "\t", $d->{kind}, "token", $shown, $value;
    $row{$key} = { uses => 0, files => {}, where => $d->{where} };
    my @res;
    if ($d->{tw}) { push @res, qr/(?<![\w-])$twPrefix{$d->{kind}}-\Q$d->{tw}\E(?![\w-])/ }
    elsif ($name =~ /^\$/) { push @res, qr/\Q$name\E(?![\w-])(?!\s*:)/ }
    else {
        push @res, qr/var\(\s*\Q$name\E(?![\w-])/;
        if ($name =~ $tw4) { my $k = $tw4kind{$1}; push @res, qr/(?<![\w-])$twPrefix{$k}-\Q$2\E(?![\w-])/ }
    }
    for my $file (@files) {
        my $n = 0; for my $re (@res) { $n += () = $src{$file} =~ /$re/g }
        if ($n) { $row{$key}{uses} += $n; $row{$key}{files}{$file} = 1 }
    }
}

my $palette = qr/slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose/;
my $sysColor = qr/\b(Canvas|CanvasText|LinkText|VisitedText|ActiveText|AccentColor|AccentColorText|ButtonFace|ButtonText|ButtonBorder|Field|FieldText|GrayText|Highlight|HighlightText|Mark|MarkText|SelectedItem|SelectedItemText)\b/;

for my $file (@files) {
    my $css = $file =~ /\.(css|scss|sass|less)$/;
    my $tw = $file =~ m{(?:^|/)tailwind\.config\.};
    my @l = @{ $lines{$file} };
    for my $i (0 .. $#l) {
        my $l = $l[$i]; my $n = $i + 1;
        next if $tw;
        # Icons: a library is a system set; an inline <svg> is a literal.
        add("icon", "system", $1, "-", $file, $n)
            if $l =~ /\bfrom\s+["\x27]((?:lucide-react|lucide-vue-next|lucide-svelte|\@heroicons\/[\w\/]+|react-icons\/\w+|\@mui\/icons-material|\@phosphor-icons\/\w+|\@tabler\/icons(?:-\w+)?|\@fortawesome\/[\w-]+-svg-icons|\@radix-ui\/react-icons|\@iconify\/[\w-]+))(?:\/[\w-]+)?["\x27]/;
        add("icon", "system", $1, "-", $file, $n) while $l =~ /\b(material-(?:symbols|icons)(?:-(?:outlined|rounded|sharp))?|fa-(?:solid|regular|light|thin|brands|duotone))\b/g;
        add("icon", "literal", "-", "inline svg", $file, $n) while $l =~ /<svg\b/g;
        next if $l =~ /^\s*import\b/;
        $l =~ s/(?<![\w-])(?:--[\w-]+|\$[\w-]+)\s*:\s*[^;{}]*//g;   # token definitions are not literals
        {
            # Colors: in a declaration, in a JS string, in a Tailwind arbitrary value.
            if ($l =~ /(?<![\w-])[a-zA-Z-]+\s*:\s*[^;{}]*?(?:$colorLit)/ && $l !~ /\{\s*$/ && $l !~ /\bhref\s*[:=]/) {
                while ($l =~ /(?<![\w-])[a-zA-Z-]+\s*:\s*([^;{}]+)/g) {
                    my $val = $1; add("color", "literal", "-", color($_), $file, $n) for $val =~ /($colorLit)/g;
                }
            } elsif (!$css) {
                add("color", "literal", "-", hex6($_), $file, $n) for $l =~ /["\x27`](#[0-9a-fA-F]{3,8})["\x27`]/g;
            }
            add("color", "literal", "-", hex6($_), $file, $n) for $l =~ /-\[(#[0-9a-fA-F]{3,8})\]/g;
            add("color", "system", $1, "-", $file, $n) while $css && $l =~ /(?<=[:\s,(])$sysColor/g;
            if ($l =~ /font-family\s*:\s*([^;{}]+)/ && $1 !~ /var\(/) {
                my ($first) = split /,/, $1; $first =~ s/^\s+|\s+$//g; $first =~ s/["\x27]//g;
                if ($first =~ /^(?:system-ui|sans-serif|serif|monospace|ui-\w+|-apple-system|inherit)$/) { add("font", "system", $first, "-", $file, $n) }
                else { add("font", "literal", "-", $first, $file, $n) }
            }
            add("size", "literal", "-", $1, $file, $n) if $l =~ /font-size\s*:\s*([\d.]+(?:px|rem|em|pt))\b/;
            add("weight", "literal", "-", $weight{$1} // $1, $file, $n) if $l =~ /font-weight\s*:\s*(\d00|normal|bold)\b/;
            while ($l =~ /(?<![\w-])border(?:-[a-z]+)*-radius\s*:\s*([^;{}"\x27]+)/g) {
                add("radius", "literal", "-", $_, $file, $n) for $1 =~ /(?<![\w.])((?:[1-9][\d.]*|0?\.\d+)(?:px|rem|em|%))/g;
            }
            while ($l =~ /(?<![\w-])(?:padding|margin|gap|row-gap|column-gap)(?:-[a-z-]+)?\s*:\s*([^;{}"\x27]+)/g) {
                next if $1 =~ /var\(/;
                add("space", "literal", "-", $_, $file, $n) for $1 =~ /(?<![\w.])((?:[1-9][\d.]*|0?\.\d+)(?:px|rem|em))\b/g;
            }
            if ($l =~ /(?<![\w-])(?:transition|animation)(?:-duration|-timing-function)?\s*:\s*([^;{}]+)/ && $1 !~ /var\(/) {
                my $v = $1;
                add("motion", "literal", "-", $_, $file, $n) for $v =~ /(?<![\w.-])(\d*\.?\d+m?s)\b/g;
                add("motion", "literal", "-", $_ =~ s/\s+//gr, $file, $n) for $v =~ /\b(ease(?:-in-out|-in|-out)?|linear|cubic-bezier\([^)]*\)|steps\([^)]*\))/g;
            }
        }
        # Tailwind classes: the default scale is system; an arbitrary value is a literal.
        unless ($css) {
            add("color", "system", "$1-$2", "-", $file, $n) while $l =~ /(?<![\w-])$twPrefix{color}-($palette)-(50|[1-9]00|950)(?:\/\d+)?(?![\w-])/g;
            add("color", "system", $1, "-", $file, $n) while $l =~ /(?<![\w-])(?:bg|text|border)-(white|black)(?![\w-])/g;
            add("font", "system", "font-$1", "-", $file, $n) while $l =~ /(?<![\w-])font-(sans|serif|mono)(?![\w-])/g;
            add("size", "system", "text-$1", "-", $file, $n) while $l =~ /(?<![\w-])text-(xs|sm|base|lg|[2-9]?xl)(?![\w-])/g;
            add("size", "literal", "-", $1, $file, $n) while $l =~ /(?<![\w-])text-\[([\d.]+(?:px|rem|em))\]/g;
            add("weight", "system", "font-$1", "-", $file, $n) while $l =~ /(?<![\w-])font-(thin|extralight|light|normal|medium|semibold|bold|extrabold|black)(?![\w-])/g;
            add("radius", "system", $1, "-", $file, $n) while $l =~ /(?<![\w-])(rounded(?:-[trblse]{1,2})?(?:-(?:none|sm|md|lg|xl|2xl|3xl|full))?)(?![\w\[-])/g;
            add("radius", "literal", "-", $1, $file, $n) while $l =~ /(?<![\w-])rounded(?:-[a-z]+)?-\[([^\]\s]+)\]/g;
            add("space", "system", $1, "-", $file, $n) while $l =~ /(?<![\w-])-?(?:p[xytblrse]?|m[xytblrse]?|gap(?:-[xy])?|space-[xy])-(\d+(?:\.5)?|px)(?![\w.-])/g;
            add("space", "literal", "-", $1, $file, $n) while $l =~ /(?<![\w-])-?(?:p[xytblrse]?|m[xytblrse]?|gap(?:-[xy])?|space-[xy])-\[([^\]\s]+)\]/g;
            add("motion", "system", "duration-$1", "-", $file, $n) while $l =~ /(?<![\w-])duration-(\d+)(?![\w-])/g;
            add("motion", "system", "ease-$1", "-", $file, $n) while $l =~ /(?<![\w-])ease-(in-out|in|out|linear)(?![\w-])/g;
        }
    }
    # Screens: file-based routes, router configs, plain pages.
    my $s = $src{$file};
    if ($file =~ m{(?:^|/)(?:app/(?:.*/)?page|src/routes/(?:.*/)?\+page)\.(?:[jt]sx?|svelte|mdx)$|(?:^|/)pages/(?!_|api/).+\.(?:[jt]sx?|vue|astro|mdx)$}) {
        add("screen", "system", $file =~ s{^.*?(?:app|routes|pages)/}{/}r =~ s{/?(?:\+?page|index)?\.\w+$}{}r || "/", "-", $file, 1);
    } elsif ($file =~ /\.html?$/ && $s =~ /<body\b/i) {
        add("screen", "system", $file =~ s{^\./}{}r, "-", $file, lineat($s, $-[0]));
    }
    while ($s =~ /<Route\b[^>]*\bpath\s*=\s*\{?["\x27]([^"\x27]+)["\x27]|\bpath\s*:\s*["\x27]([^"\x27]*)["\x27]\s*,\s*(?:element|component|Component|lazy|loadComponent)\b/g) {
        add("screen", "system", $1 // $2 || "/", "-", $file, lineat($s, $-[0]));
    }
}

my @kinds = qw(color font size weight radius space icon motion screen);
my %korder; @korder{@kinds} = 0 .. $#kinds;
my %oorder = (token => 0, system => 1, literal => 2);
print join("\t", qw(kind origin name value uses files where)), "\n";
my %sum;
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
