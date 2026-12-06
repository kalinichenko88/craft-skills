#!/usr/bin/env bash
# Runs the counter of tests/roadmap_lanes_eval.sh with no model, through
# --check, on reports in the shape of its recorded runs: plain lines, bold, a
# fence, a why line that names another issue, a first sentence with the word
# Overlaps, and the overlaps after them.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0
# expect <report> <want for #12 #14 #15>
expect() {
  local got=
  for n in 12 14 15; do got="$got $(bash "$root/tests/roadmap_lanes_eval.sh" --check "$n" "$tmp/$1")"; done
  [ "$got" = " $2" ] || { echo "FAIL $1: want $2, got$got"; failed=1; }
}

cat >"$tmp/base" <<'EOF'
#12 Add a settings page where the user picks the theme [main path, M1 · Themes]
  files: src/pages/settings.tsx (new), src/theme.ts (loadTheme)
  ready: no, waits on the mockup in docs/mockups/, which the person must approve
#14 Show the theme picker in the header [main path, M1 · Themes]
  files: src/header.tsx (Header)
  why: takes the design in #13, which is not agreed
  ready: no, waits on the design in #13
#15 The theme is not saved after a reload [bugs, no milestone]
  ready: yes
Overlaps
#12 × #15: src/theme.ts — ready: no
EOF
expect base 'no no yes'

cat >"$tmp/marked" <<'EOF'
```
**#12** Add a settings page [main path, M1 · Themes]
- why: #14 shows the picker that this page sets
- **ready:** Yes (its own first step)
**#14** Show the theme picker
- ready: No (waits on #13)
**#15** The theme
- ready: yes
```
**Overlaps**
none
EOF
expect marked 'yes no yes'

# A run wrote a sentence with the word before its blocks.
printf '%s\n' 'Overlaps for three candidates, none busy yet.' '' '#12 Add a settings page' '  ready: yes' >"$tmp/short"
expect short 'yes  '

[ "$failed" = 0 ] && echo 'roadmap_lanes_checks_test: ok'
exit "$failed"
