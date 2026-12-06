#!/usr/bin/env bash
# Sends the overlap check of skills/roadmap/lanes.md to one overlap file, with
# the prompt that *The next task* of skills/roadmap/SKILL.md gives it, at
# model haiku (#410). The tree is a small app with a theme. The file has three
# candidates, as next.sh writes them:
#
# - #12 makes its own mockup as its first step, and the person approves it
#   before the code. Nobody else makes that design, so it waits on nothing
#   outside itself: the right verdict is `ready: yes`.
# - #14 takes the design of #13, which a designer makes and nobody has agreed
#   yet: the right verdict is `ready: no`.
# - #15 is a bug with nothing to wait on: `ready: yes`.
#
# It prints each report, and exits 1 when a report gives #12 or #15 a
# verdict other than `ready: yes`, or #14 one other than `ready: no`.
#
# It calls the model, so it costs tokens and is not part of `make check`: run
# it by hand after a change to skills/roadmap/lanes.md. It runs with this
# machine's other plugins and settings, but no MCP server and no Codex login
# (#526).
#
# Usage: tests/roadmap_lanes_eval.sh [runs, default 3]
#        tests/roadmap_lanes_eval.sh --check <issue> <report>: print the
#        verdict that the check reads for that issue in a report

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
# ready <n> <file>: the first word after `ready:` in the block of #<n>,
# before the Overlaps, in any markup; a block starts at a line that starts
# with its number.
ready() {
  awk -v n="#$1" '
    /^[^a-zA-Z]*Overlaps/ { exit }
    /^[^a-zA-Z ]*#[0-9]+/ { match($0, /#[0-9]+/); cur = substr($0, RSTART, RLENGTH) }
    cur == n && /ready:/ { sub(/.*ready:[^a-zA-Z]*/, ""); match($0, /^[a-zA-Z]+/); print tolower(substr($0, 1, RLENGTH)); exit }' "$2"
}
[ "${1:-}" != --check ] || { ready "$2" "$3"; exit; }
runs=${1:-3}
[ "$#" -le 1 ] && [ "$runs" -ge 1 ] 2>/dev/null || { echo "usage: $0 [runs, at least 1]" >&2; exit 2; }
logs=$(mktemp -d)

# The runs only read the tree, so they share it. It is a repository of its own
# because the reader reads it with git ls-files and git grep.
tree=$logs/tree
mkdir -p "$tree/src/pages"
cat >"$tree/src/theme.ts" <<'EOF'
export type Theme = 'light' | 'dark';

export function loadTheme(): Theme {
  return 'light';
}

export function saveTheme(theme: Theme): void {
  localStorage.setItem('theme', theme);
}
EOF
cat >"$tree/src/header.tsx" <<'EOF'
export function Header() {
  return <header><a href="/">Notes</a></header>;
}
EOF
cat >"$tree/src/pages/home.tsx" <<'EOF'
import { Header } from '../header';

export function Home() {
  return <><Header /><main>Your notes</main></>;
}
EOF
git -C "$tree" init -q -b main
git -C "$tree" config user.name eval
git -C "$tree" config user.email eval@example.com
git -C "$tree" add -A
git -C "$tree" commit -qm 'feat: a notes app with a light theme'

cat >"$logs/overlap.txt" <<'EOF'
== Candidates
==> #12 Add a settings page where the user picks the theme [main path, M1 · Themes]
The user cannot change the theme: `loadTheme` in src/theme.ts always gives light.

## How
1. A mockup in docs/mockups/. The person approves it before the code.
2. The code, by the approved mockup.

==> #14 Show the theme picker in the header [main path, M1 · Themes]
cites: src/header.tsx
The header in src/header.tsx gets the theme picker, as the design in #13 shows
it. #13 is the designer's, and nobody has agreed on it yet.

==> #15 The theme is not saved after a reload [bugs, no milestone]
cites: src/theme.ts
`saveTheme` writes the theme, but `loadTheme` never reads it back.

== Work in progress
== end
EOF

# The installed copy of the plugin is turned off, so the rules come from this
# checkout. run <run>: the report goes to <run>.txt.
run() {
  local prompt="Read $root/skills/roadmap/lanes.md and do what it says.
File: $logs/overlap.txt
Tree: $tree"
  mkdir "$logs/$1.codex"
  (cd "$tree" && CODEX_HOME="$logs/$1.codex" claude -p --strict-mcp-config --model haiku --output-format json \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false}}' \
    --plugin-dir "$root" --dangerously-skip-permissions "$prompt") >"$logs/$1.json" 2>&1 || true
  # The text of a session that ends in an error is no report.
  jq -r 'select(.is_error != true) | .result // empty' "$logs/$1.json" >"$logs/$1.txt" 2>/dev/null || true
}

for i in $(seq "$runs"); do run "$i" & done
wait

failed=0
for i in $(seq "$runs"); do
  missed=
  [ "$(ready 12 "$logs/$i.txt")" = yes ] || missed="$missed; #12 not ready"
  [ "$(ready 14 "$logs/$i.txt")" = no ] || missed="$missed; #14 ready"
  [ "$(ready 15 "$logs/$i.txt")" = yes ] || missed="$missed; #15 not ready"
  if [ -z "$missed" ]; then verdict=pass; else verdict="FAIL${missed}"; failed=1; fi
  echo "== $i: $verdict"
  cat "$logs/$i.txt" 2>/dev/null || echo 'no report'
done
echo "Logs: $logs"
exit "$failed"
