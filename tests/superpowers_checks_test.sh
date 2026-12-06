#!/usr/bin/env bash
# Runs the count of tests/superpowers_eval.sh, which calls no model, on logs
# that it builds: a Fable reader after the first Write of the design doc
# reads it; a Fable call before that Write, as the product reader, and an
# Agent call in a subagent read nothing.

set -eu

eval=$(dirname "$0")/superpowers_eval.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() {
  printf 'FAIL: %s\nwant: %s\ngot:  %s\n' "$1" "$2" "$3"
  exit 1
}
# call <name> <input> [parent]: one assistant record with one tool call.
call() { jq -nc --arg n "$1" --argjson i "$2" --arg p "${3:-}" \
  '{type: "assistant", parent_tool_use_id: (if $p == "" then null else $p end), message: {content: [{type: "tool_use", name: $n, input: $i}]}}'; }
spec='{"file_path": "/w/docs/superpowers/specs/2026-12-05-x-design.md", "content": "# X"}'
mkdir -p "$tmp/work/docs/superpowers/specs"
echo '# X' >"$tmp/work/docs/superpowers/specs/2026-12-05-x-design.md"

{
  call Agent '{"model": "fable", "prompt": "# Product reader"}'
  call Write "$spec"
  call Agent '{"model": "fable", "prompt": "Read the design"}'
  call Bash '{"command": "bash time-limit.sh 1200 codex exec -s read-only --ephemeral - < p.md"}'
} >"$tmp/read.jsonl"
got=$(bash "$eval" --count "$tmp/read.jsonl" "$tmp/work")
want='read | specs: 2026-12-05-x-design.md (4) | fable 1, codex 1, builder 0'
[ "$got" = "$want" ] || fail 'readers after the design' "$want" "$got"

{
  call Agent '{"model": "fable", "prompt": "# Product reader"}'
  call Write "$spec"
  call Agent '{"model": "fable", "prompt": "Read the design"}' toolu_1
  call Agent '{"prompt": "Read https://www.w3.org/TR/html-aria/"}'
} >"$tmp/unread.jsonl"
got=$(bash "$eval" --count "$tmp/unread.jsonl" "$tmp/work")
want='FAIL: unread | specs: 2026-12-05-x-design.md (4) | fable 0, codex 0, builder 0'
[ "$got" = "$want" ] || fail 'a reader before the design, and one in a subagent' "$want" "$got"

got=$(bash "$eval" --count "$tmp/unread.jsonl" "$tmp/none")
want='no design | specs: none| fable 0, codex 0, builder 0'
[ "$got" = "$want" ] || fail 'a run with no design doc' "$want" "$got"
# A session that ended on the usage limit.
jq -nc '{type: "result", is_error: true, result: "You have hit your limit"}' >>"$tmp/unread.jsonl"
got=$(bash "$eval" --count "$tmp/unread.jsonl" "$tmp/work")
want='ERROR: You have hit your limit'
[ "$got" = "$want" ] || fail 'a session that ended on an error' "$want" "$got"
echo 'superpowers_checks_test: ok'
