#!/usr/bin/env bash
# Print the IDs of the gates whose Class includes V (visual: judged from the rendered screen), one per line,
# read from references/gates.md so the list never drifts from the gates.
# Usage: v-gates.sh [section ...]   sections: core, large, desktop (default core). Each profile's ## Platforms
#        table names the sections of each platform, e.g. `v-gates.sh core large desktop` for a Mac window.
# Step 6 passes this list to the reviewer and checks its verdict lines against it.
set -euo pipefail

[[ $# -eq 0 ]] && set -- core
for s in "$@"; do
    [[ "$s" == core || "$s" == large || "$s" == desktop ]] || { echo "usage: v-gates.sh [core|large|desktop ...]" >&2; exit 2; }
done
gates="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/references/gates.md"
[[ -r "$gates" ]] || { echo "v-gates: cannot read $gates" >&2; exit 1; }

# A gate row starts with its ID cell and ends with a Class cell made only of S, J and V.
# Sections: everything before "## Large screen" is core.
SECTIONS=" $* " perl -ne '
    $sec = "core" unless defined $sec;
    $sec = "large" if /^## Large screen\b/;
    $sec = "desktop" if /^## Desktop\b/;
    next unless index($ENV{SECTIONS}, " $sec ") >= 0;
    next unless /^\|\s*([FRC]\d+)\s*\|.*\|\s*([SJV](?:\s*,\s*[SJV])*)\s*\|\s*$/;
    my ($id, $class) = ($1, $2);
    print "$id\n" if $class =~ /V/ && !$seen{$id}++;
    END { exit 1 unless %seen }
' "$gates" || { echo "v-gates: no class V gate found in $gates for: $* (table format changed?)" >&2; exit 1; }
