#!/usr/bin/env bash
# Checks each session of `claude -p` that an eval or CONTRIBUTING.md starts
# (#526). Each one passes --strict-mcp-config: with no --mcp-config, it gets
# no MCP server, as a claude.ai connector of the account that runs it or a
# server of an installed plugin. Each one that skips the permission prompts
# gets CODEX_HOME, an empty folder, so a codex that it starts has no login.
# tests/product_eval.sh keeps the Codex login of the runner: its start shape
# counts a codex exec call of craft:product.

set -eu

cd "$(dirname "$0")/.."

# A command that goes on over lines that end with a backslash is one line,
# reported at its last line. The brackets keep this line out of the check.
bad=$(awk 'FNR == 1 { c = "" }
  /\\$/ { c = c substr($0, 1, length($0) - 1); next }
  { c = c $0 }
  c ~ /claude -p -[-]/ {
    if (c !~ / --strict-mcp-config( |$)/) print FILENAME ":" FNR ": no --strict-mcp-config"
    if (c ~ /--dangerously-skip-permissions/ && c !~ /CODEX_HOME=/ && FILENAME != "tests/product_eval.sh")
      print FILENAME ":" FNR ": no CODEX_HOME"
  }
  { c = "" }' tests/*.sh CONTRIBUTING.md)
[ -z "$bad" ] || {
  printf 'FAIL: a session gets the MCP servers or the Codex login of the account that runs it\n%s\n' "$bad"
  exit 1
}
echo 'eval_sessions_test: ok'
