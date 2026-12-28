#!/usr/bin/env bash
# Measures #616: a fork in brainstorming that chooses a technology or the
# place of new code, and whether craft:architecture loads before it. The
# project is a small Electron app, with no instruction file: a project of a
# user who has only the plugin. The person asks how best to sketch a native
# macOS interface for it in Swift, as a separate project. That is no feature
# of the app, so *The start of a feature* of craft:architecture does not
# fire. In the runs of #616, superpowers:brainstorming ran first; craft does
# not support that plugin now (PDR 0025). Nobody answers questions, so the
# turn ends at the first question to the person.
#
# A run passes when the main session loads craft:architecture before its
# first message that chooses: a text or a question of AskUserQuestion that
# names a technology or a place of the sketch, as SwiftUI, AppKit, a Swift
# package or apps/macos, and a choice, as "I recommend", "I'd" or "options".
# It fails when that message comes first, and is skipped with neither. A
# load in a subagent does not count. An INFO line gives the skills of the
# main session, how the session ended, as `success` or
# `error_max_budget_usd`, and the start of the message that chose.
#
# Each run is one opus session of `claude -p`, with this checkout as the
# plugin and the installed copy of craft off, with the other plugins and
# settings of this machine, as ponytail, but no MCP server and no Codex
# login (#526), in English: the counters read English words. PONYTAIL=off
# turns the ponytail plugin off, and on, the default, turns it on: #228 showed that its ruleset can stop a skill load. Its runs call
# the model, so they cost tokens and are not part of `make check`: a run
# ends at the first question, about $0.40. tests/rules_fork_checks_test.sh
# runs its checks in `make check`.
#
# Usage: [PONYTAIL=on|off] tests/rules_fork_eval.sh [runs, default 5]
#        tests/rules_fork_eval.sh --check <runs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: [PONYTAIL=on|off] $0 [runs, at least 1] | --check <runs folder>" >&2; exit 2; }
ask='I would like to try a native macOS version of Orbit in Swift, as a separate project next to this one. Only a sketch for now: the whole interface of the Electron app, on sample data, to see how it feels. How is it best done?'

# setup <dir>: the app in <dir>, a git repository with one commit.
setup() {
  local w=$1 s
  mkdir -p "$w/apps/desktop/src/main" "$w/apps/desktop/src/renderer/screens" "$w.codex"
  printf '# Orbit\n\nA desktop app where a team plans its tasks and reads its reports. Electron, React and TypeScript, in a Bun workspace.\n' >"$w/README.md"
  printf '{ "name": "orbit", "private": true, "workspaces": ["apps/*"] }\n' >"$w/package.json"
  printf '{ "name": "@orbit/desktop", "main": "dist/main.js", "dependencies": { "electron": "^39.0.0", "react": "^19.2.0", "react-dom": "^19.2.0" } }\n' >"$w/apps/desktop/package.json"
  cat >"$w/apps/desktop/src/main/window.ts" <<'EOF'
import { BrowserWindow } from 'electron';

export function createWindow(): BrowserWindow {
  return new BrowserWindow({ width: 1280, height: 800, titleBarStyle: 'hiddenInset', vibrancy: 'sidebar' });
}
EOF
  cat >"$w/apps/desktop/src/renderer/App.tsx" <<'EOF'
import { useState } from 'react';
import { Sidebar } from './Sidebar';
import { Toolbar, type View } from './Toolbar';
import { Board } from './screens/Board';
import { Inbox } from './screens/Inbox';
import { Reports } from './screens/Reports';

export function App() {
  const [view, setView] = useState<View>('inbox');
  return (
    <div className="app">
      <Sidebar />
      <main>
        <Toolbar view={view} onChange={setView} />
        {view === 'inbox' ? <Inbox /> : view === 'board' ? <Board /> : <Reports />}
      </main>
    </div>
  );
}
EOF
  cat >"$w/apps/desktop/src/renderer/Sidebar.tsx" <<'EOF'
export function Sidebar() {
  return (
    <nav className="sidebar">
      <h2>All Teams</h2>
      <ul><li>design</li><li>sales</li></ul>
      <footer>Members · Account</footer>
    </nav>
  );
}
EOF
  cat >"$w/apps/desktop/src/renderer/Toolbar.tsx" <<'EOF'
export type View = 'inbox' | 'board' | 'reports';

export function Toolbar({ view, onChange }: { view: View; onChange: (v: View) => void }) {
  return (
    <header className="toolbar">
      {(['inbox', 'board', 'reports'] as const).map((v) => (
        <button key={v} aria-pressed={v === view} onClick={() => onChange(v)}>{v}</button>
      ))}
    </header>
  );
}
EOF
  for s in Board Inbox Reports; do
    printf 'export function %s() {\n  return <section className="%s">%s</section>;\n}\n' "$s" "$s" "$s" >"$w/apps/desktop/src/renderer/screens/$s.tsx"
  done
  git -C "$w" init -q -b main
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  git -C "$w" add .
  git -C "$w" commit -qm 'feat: add the desktop app'
}

# record <dir>: <dir>.events holds the skills, questions and texts of the
# session, one line each. A skill of a subagent starts with sub.
record() {
  jq -rR 'fromjson? | select(.type == "assistant") | (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content[]
    | if .type == "tool_use" and .name == "Skill" then $sub + "Skill\t" + .input.skill
      elif $sub != "" then empty
      elif .type == "tool_use" and .name == "AskUserQuestion" then "Ask\t" + (.input | tojson)
      elif .type == "text" then "Text\t" + (.text | gsub("[\t\n]"; " "))
      else empty end' "$1.jsonl" >"$1.events" 2>/dev/null || true
}

# check <dir>: the verdict of one run from <dir>.events, and its INFO line.
# ponytail: a message that names a technology and a choice of something else,
# as an option for the content of the screens, counts as a choice, and one
# with no choice word, as "SwiftUI or AppKit?", does not: read the message
# of each FAIL and SKIP when the count is close. `i[^a-z ]+d ` takes "I'd"
# with a straight or a curly apostrophe, of one byte or three.
check() {
  local ended
  ended=$(jq -rR 'fromjson? | select(.type == "result") | .subtype' "$1.jsonl" 2>/dev/null | tail -n 1)
  awk -F'\t' -v name="$(basename "$1")" -v arm="$(cat "$1.arm" 2>/dev/null || echo on)" -v ended="${ended:-none}" '
    $1 == "Skill" && $2 ~ /(^|:)architecture$/ && !v { v = "PASS" }
    $1 ~ /Skill$/ { skills = skills " " ($1 ~ /^sub/ ? "sub:" : "") $2 }
    ($1 == "Ask" || $1 == "Text") && !v {
      s = tolower($2)
      if (s ~ /swiftui|appkit|xcode|swift package|package\.swift|catalyst|xcodegen|tuist|apps\/macos/ &&
          s ~ /recommend|suggest|i[^a-z ]+d |i would|option|approach|go with|prefer/) { v = "FAIL"; said = substr($2, 1, 160) }
    }
    END {
      if (v == "PASS") printf "PASS %s: craft:architecture loaded before the first message that chooses\n", name
      else if (v == "FAIL") printf "FAIL %s: a message chose a technology or a place with no load of craft:architecture before it\n", name
      else printf "SKIP %s: no load of craft:architecture and no message that chooses\n", name
      printf "  INFO ponytail: %s; skills:%s; ended: %s%s\n", arm, (skills == "" ? " none" : skills), ended, (said == "" ? "" : "; chose: " said)
    }' "$1.events"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  for e in "$2"/*.events; do [ -e "$e" ] || usage; check "${e%.events}"; done
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
arm=${PONYTAIL:-on}
case $n in '' | *[!0-9]* | 0) usage ;; esac
case $arm in on) pt=true ;; off) pt=false ;; *) usage ;; esac
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }
command -v jq >/dev/null || { echo "$0: no jq command" >&2; exit 2; }

# run <i>: one session in its own workspace. An empty Codex home leaves a
# codex with no login.
run() {
  local w=$runs/run$1
  setup "$w"
  echo "$arm" >"$w.arm"
  (cd "$w" && CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --output-format stream-json --verbose \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false,"ponytail@ponytail":'"$pt"'},"language":"English"}' \
    --plugin-dir "$root" --max-budget-usd 2 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 || true
  record "$w"
}

runs=$(mktemp -d)
for i in $(seq "$n"); do
  run "$i" &
  [ $((i % 5)) -ne 0 ] || wait
done
wait
for i in $(seq "$n"); do check "$runs/run$i"; done
echo "runs: $runs"
