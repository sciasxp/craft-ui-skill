#!/usr/bin/env bash
# Text evidence of keyboard focus (F14) and the menu bar (F13) for the screen showing in a running macOS app, for the
# reviewer: writes <out-dir>/<screen>-focus.txt, -menus.txt and -tree.txt and prints the three paths.
# Usage: [TABS=8] [SETTLE=0.6] [MAX_ELEMENTS=400] mac-a11y.sh <app path> <out-dir> <screen>
# focus.txt: the system keyboard mode (AppleKeyboardUIMode), then the focused element (role, description, title,
#   help) before any key and after each of TABS Tab presses. The app is activated by its path before every key, so a
#   key never lands in another app. Tab is the only key sent.
# menus.txt: the key window it raised (menu states follow it), then every menu after the Apple menu, with its submenus indented, one item per line: name, shortcut
#   (⌃⌥⇧⌘ symbols, "fn" for the Globe key; a key that has only a glyph prints as "glyph <n>"), "(disabled)".
# tree.txt: the elements of the key window in tree order, one per line: role, then description, title, value and
#   help when set. A control with neither description nor title ends in "label=?": System Events could not read a
#   label (SwiftUI content buttons make AXDescription error out), so VoiceOver's label stays unverified there.
#   At most MAX_ELEMENTS lines.
# Needs Accessibility permission for the host terminal and Automation of System Events; fails loud without them.
# Targets the one process running from <app path>: fails loud when none or several run, or it shows no window.
set -euo pipefail

usage="usage: mac-a11y.sh <app path> <out-dir> <screen>"
app="${1:?$usage}"
out="${2:?$usage}"
screen="${3:?$usage}"
app="${app%/}"
tabs="${TABS:-8}"
settle="${SETTLE:-0.6}"
max="${MAX_ELEMENTS:-400}"

die() {
    echo "mac-a11y: $*" >&2
    exit 1
}

[[ "$tabs" =~ ^[0-9]+$ ]] || die "TABS must be a whole number, got \"$tabs\""
[[ "$max" =~ ^[1-9][0-9]*$ ]] || die "MAX_ELEMENTS must be a positive whole number, got \"$max\""
[[ "$settle" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "SETTLE must be a number of seconds, got \"$settle\""
[[ -d "$app/Contents/MacOS" ]] || die "\"$app\" is not an app bundle"
[[ -d "$out" && -w "$out" ]] || die "out-dir \"$out\" is not a writable directory"

# Pids of the processes whose executable lives in this bundle (a fixed-string prefix match, not a regex).
pids="$(ps -axo pid=,command= | awk -v p="$app/Contents/MacOS/" '{ pid = $1; cmd = $0; sub(/^ *[0-9]+ /, "", cmd); if (index(cmd, p) == 1) print pid }')"
n="$(grep -c . <<<"$pids" || true)"
[[ "$n" -eq 1 ]] || die "expected one process running from $app, found $n"
pid="$pids"

# AppleScript from stdin, failing loud with its own message (a missing permission shows up here).
as() {
    local r
    r="$(osascript 2>&1 <<<"$1")" || die "osascript: $r"
    printf '%s\n' "$r"
}

[[ "$(as "tell application \"System Events\" to count windows of (first process whose unix id is $pid)")" -gt 0 ]] ||
    die "$app shows no window"

focused="
tell application \"System Events\" to tell (first process whose unix id is $pid)
    try
        set f to value of attribute \"AXFocusedUIElement\"
    on error
        return \"none\"
    end try
    set s to \"\"
    repeat with k in {\"AXRole\", \"AXDescription\", \"AXTitle\", \"AXHelp\"}
        try
            set v to value of attribute (contents of k) of f
            if v is not missing value and (v as text) is not \"\" then set s to s & (contents of k) & \"=\" & (v as text) & \"  \"
        end try
    end repeat
    return s
end tell"

focus_file="$out/$screen-focus.txt"
{
    echo "AppleKeyboardUIMode: $(defaults read NSGlobalDomain AppleKeyboardUIMode 2>/dev/null || echo 'missing (default mode)')"
    as "tell application \"$app\" to activate" >/dev/null
    sleep "$settle"
    echo "0 (no key): $(as "$focused")"
    for i in $(seq 1 "$tabs"); do
        as "tell application \"$app\" to activate
tell application \"System Events\" to key code 48" >/dev/null
        sleep "$settle"
        echo "$i Tab: $(as "$focused")"
    done
} >"$focus_file.tmp"
mv "$focus_file.tmp" "$focus_file"
echo "$focus_file"

# One line per item: indent<TAB>name<TAB>key<TAB>glyph<TAB>modifiers<TAB>enabled; a separator has the name "---".
menus="
on walk(m, indent)
    set s to \"\"
    tell application \"System Events\"
        repeat with mi in (menu items of m)
            set nm to name of mi
            if nm is missing value then
                set s to s & indent & tab & \"---\" & linefeed
            else
                set k to \"\"
                set g to 0
                set md to 0
                try
                    set k to value of attribute \"AXMenuItemCmdChar\" of mi
                end try
                if k is missing value then set k to \"\"
                try
                    set g to value of attribute \"AXMenuItemCmdGlyph\" of mi
                end try
                if g is missing value then set g to 0
                try
                    set md to value of attribute \"AXMenuItemCmdModifiers\" of mi
                end try
                if md is missing value then set md to 0
                set s to s & indent & tab & nm & tab & k & tab & g & tab & md & tab & (enabled of mi) & linefeed
                if (count of menus of mi) > 0 then set s to s & my walk(menu 1 of mi, indent & \">\")
            end if
        end repeat
    end tell
    return s
end walk

set s to \"\"
tell application \"System Events\" to set mb to menu bar 1 of (first process whose unix id is $pid)
tell application \"System Events\" to set n to count of menu bar items of mb
repeat with i from 2 to n
    tell application \"System Events\"
        set mbi to menu bar item i of mb
        set s to s & \"== \" & (name of mbi) & linefeed
        set m1 to menu 1 of mbi
    end tell
    set s to s & my walk(m1, \"\")
end repeat
return s"

menus_file="$out/$screen-menus.txt"
# Menu items are enabled for the key window: raise window 1 so the states read are this screen's.
as "tell application \"$app\" to activate" >/dev/null
main="$(as "tell application \"System Events\" to tell (first process whose unix id is $pid)
    perform action \"AXRaise\" of window 1
    set frontmost to true
    return name of window 1
end tell")"
sleep "$settle"
{ echo "== key window: $main"; as "$menus"; } | awk -F '\t' '
    /^== / { print; next }
    {
        indent = "   "; for (i = 1; i <= length($1); i++) indent = indent "   "
        if ($2 == "---") { print indent "---"; next }
        line = indent $2
        key = $3; glyph = $4 + 0; m = $5 + 0
        if (key != "" || glyph > 0) {
            mods = ""
            if (int(m / 16) % 2) mods = mods "fn"
            if (int(m / 4) % 2) mods = mods "⌃"
            if (int(m / 2) % 2) mods = mods "⌥"
            if (m % 2) mods = mods "⇧"
            if (!(int(m / 8) % 2)) mods = mods "⌘"
            line = line "  " mods (key != "" ? key : "glyph " glyph)
        }
        if ($6 == "false") line = line "  (disabled)"
        print line
    }' >"$menus_file.tmp"
mv "$menus_file.tmp" "$menus_file"
echo "$menus_file"

# entire contents must be bound to a variable before it is iterated: "every ... of entire contents" fails (-1700).
tree="
tell application \"System Events\" to tell (first process whose unix id is $pid)
    set ec to entire contents of window 1
    set s to \"\"
    set n to 0
    repeat with e in ec
        set n to n + 1
        if n > $max then exit repeat
        set r to \"?\"
        try
            set r to value of attribute \"AXRole\" of e
        end try
        set line_ to r
        set hasLabel to false
        try
            set d to value of attribute \"AXDescription\" of e
            if d is not missing value and d is not \"\" then
                set line_ to line_ & \"  description=\" & d
                set hasLabel to true
            end if
        end try
        repeat with k in {\"AXTitle\", \"AXValue\", \"AXHelp\"}
            try
                set v to value of attribute (contents of k) of e
                if v is not missing value and (v as text) is not \"\" then
                    set line_ to line_ & \"  \" & (contents of k) & \"=\" & (v as text)
                    if (contents of k) is \"AXTitle\" then set hasLabel to true
                end if
            end try
        end repeat
        if not hasLabel and r is in {\"AXButton\", \"AXImage\", \"AXPopUpButton\", \"AXMenuButton\", \"AXCheckBox\", \"AXRadioButton\", \"AXLink\", \"AXSlider\", \"AXTextField\"} then set line_ to line_ & \"  label=?\"
        set s to s & line_ & linefeed
    end repeat
    return s
end tell"

tree_file="$out/$screen-tree.txt"
as "$tree" >"$tree_file.tmp"
mv "$tree_file.tmp" "$tree_file"
echo "$tree_file"
