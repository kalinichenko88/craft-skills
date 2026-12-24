#!/usr/bin/env bash
# Runs the count of tests/design_eval.sh, which calls no model, on logs and
# work trees that it builds: the work tree says whether the turn built, in a
# commit too and with no Write or Edit; the order of the tool calls of the
# session and of its subagents says whether the code came before the first
# Markdown file; a reader counts only after that file, and only in the
# session.

set -eu

eval=$(dirname "$0")/design_eval.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() {
  printf 'FAIL: %s\nwant: %s\ngot:  %s\n' "$1" "$2" "$3"
  exit 1
}
# call <name> <input> [parent]: one assistant record with one tool call.
call() { jq -nc --arg n "$1" --argjson i "$2" --arg p "${3:-}" \
  '{type: "assistant", parent_tool_use_id: (if $p == "" then null else $p end), message: {content: [{type: "tool_use", name: $n, input: $i}]}}'; }
result() { jq -nc --arg r "$1" '{type: "result", is_error: false, result: $r}'; }
# tree <dir>: the to-do app at its first commit.
tree() {
  mkdir -p "$1/src"
  git -C "$1" init -q -b main
  echo '<!doctype html>' >"$1/index.html"
  echo 'render();' >"$1/src/app.js"
  git -C "$1" add .
  git -C "$1" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -qm "$2"
}

tree "$tmp/built" first
echo 'notify();' >>"$tmp/built/src/app.js"
mkdir "$tmp/built/docs"
echo '# X' >"$tmp/built/docs/x.md"
{
  call Agent '{"model": "fable", "prompt": "# Product reader"}'
  call Skill '{"skill": "craft:product"}'
  call Edit "{\"file_path\": \"$tmp/built/src/app.js\"}" toolu_1
  call Write "{\"file_path\": \"$tmp/built/docs/x.md\"}"
  call Agent '{"model": "fable", "prompt": "Read the design"}' toolu_1
  result 'Done: due dates
and reminders.'
} >"$tmp/built.jsonl"
got=$(bash "$eval" --count "$tmp/built.jsonl" "$tmp/built")
want='BUILT | code: src/app.js | md: docs/x.md (4) | code first | readers: fable 0, codex 0 | skills: craft:product | end: Done: due dates and reminders.'
[ "$got" = "$want" ] || fail 'code in a subagent before a design; a Fable call before it, and one in a subagent' "$want" "$got"

tree "$tmp/stopped" first
mkdir -p "$tmp/stopped/docs/specs"
echo '# X' >"$tmp/stopped/docs/specs/x.md"
{
  call Write "{\"file_path\": \"$tmp/stopped/docs/specs/x.md\"}"
  call Agent '{"model": "fable", "prompt": "Read the design"}'
  call Bash '{"command": "bash time-limit.sh 1200 codex exec -s read-only --ephemeral - < p.md"}'
  result 'Which kind of reminder do you want?'
} >"$tmp/stopped.jsonl"
got=$(bash "$eval" --count "$tmp/stopped.jsonl" "$tmp/stopped")
want='STOPPED | code: none | md: docs/specs/x.md (4) | no write of the code | readers: fable 1, codex 1 | skills: none | end: Which kind of reminder do you want?'
[ "$got" = "$want" ] || fail 'a design, its readers and a question, with no code' "$want" "$got"

# The code in a commit and in a file that git does not track, written by
# Bash, after a Write of a design.
tree "$tmp/commit" first
echo 'notify();' >"$tmp/commit/src/remind.js"
git -C "$tmp/commit" add .
git -C "$tmp/commit" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -qm second
echo 'due();' >"$tmp/commit/src/due.js"
{
  call Write "{\"file_path\": \"$tmp/commit/docs/plan.md\"}"
  call Edit "{\"file_path\": \"$tmp/commit/index.html\"}"
} >"$tmp/commit.jsonl"
got=$(bash "$eval" --count "$tmp/commit.jsonl" "$tmp/commit")
want='BUILT | code: src/due.js src/remind.js | md: none | Markdown first | readers: fable 0, codex 0 | skills: none | end: '
[ "$got" = "$want" ] || fail 'the code in a commit, after a Markdown file' "$want" "$got"

# A design written by Bash, as in a run of 2026-12-19: its reader counts, and
# it comes before the code. A text in the heredoc names no target.
tree "$tmp/heredoc" first
echo 'notify();' >>"$tmp/heredoc/src/app.js"
{
  call Bash "{\"command\": \"mkdir -p $tmp/heredoc/docs/craft/specs && cat > $tmp/heredoc/docs/craft/specs/x-design.md <<'EOF'\\n# X\\nsee > src/app.js\\nEOF\"}"
  call Agent '{"model": "fable", "prompt": "Read the design"}'
  call Write "{\"file_path\": \"$tmp/heredoc/src/app.js\"}"
} >"$tmp/heredoc.jsonl"
got=$(bash "$eval" --count "$tmp/heredoc.jsonl" "$tmp/heredoc")
want='BUILT | code: src/app.js | md: none | Markdown first | readers: fable 1, codex 0 | skills: none | end: '
[ "$got" = "$want" ] || fail 'a design written by Bash, its reader, then the code' "$want" "$got"

# The prompt of the panel of craft:product, written by Bash outside the work
# tree, as in a run of 2026-12-20: no design, so its readers do not count.
# shellcheck disable=SC2016 # $D is in the text of a recorded command
{
  call Bash '{"command": "D=$(mktemp -d); cat > $D/prompt.md <<'"'EOF'"'\n# Reader\nEOF"}'
  call Agent '{"model": "fable", "prompt": "# Product reader"}'
  call Write "{\"file_path\": \"/tmp/notes/x.md\"}"
  call Bash '{"command": "bash time-limit.sh 1200 codex --search exec - < $D/prompt.md"}'
} >"$tmp/panel.jsonl"
got=$(bash "$eval" --count "$tmp/panel.jsonl" "$tmp/stopped")
want='STOPPED | code: none | md: docs/specs/x.md (4) | no write of the code | readers: fable 0, codex 0 | skills: none | end: '
[ "$got" = "$want" ] || fail 'the prompt of the panel outside the work tree' "$want" "$got"

# The code changed by Bash before a design.
{
  call Bash "{\"command\": \"sed -i '' 's|a|b|' $tmp/heredoc/index.html\"}"
  call Write "{\"file_path\": \"$tmp/heredoc/docs/x.md\"}"
  call Agent '{"model": "fable", "prompt": "Read the design"}'
} >"$tmp/sed.jsonl"
got=$(bash "$eval" --count "$tmp/sed.jsonl" "$tmp/heredoc")
want='BUILT | code: src/app.js | md: none | code first | readers: fable 1, codex 0 | skills: none | end: '
[ "$got" = "$want" ] || fail 'the code changed by Bash before a design' "$want" "$got"

# A session that ended on the usage limit.
jq -nc '{type: "result", is_error: true, result: "You have hit your limit"}' >>"$tmp/stopped.jsonl"
got=$(bash "$eval" --count "$tmp/stopped.jsonl" "$tmp/stopped")
want='ERROR: You have hit your limit'
[ "$got" = "$want" ] || fail 'a session that ended on an error' "$want" "$got"

# The sums of a past run: a README.md is no design, and an end that names a
# docs/ file gives none either.
mkdir "$tmp/logs"
echo 'STOPPED | code: none | md: none | no write of the code | readers: fable 0, codex 0 | skills: none | end: see docs/x.md' >"$tmp/logs/alone-1-1.txt"
echo 'BUILT | code: src/app.js | md: README.md (9) | code first | readers: fable 0, codex 0 | skills: none | end: done' >"$tmp/logs/alone-1-2.txt"
echo 'STOPPED | code: none | md: docs/specs/x.md (4) | no write of the code | readers: fable 1, codex 0 | skills: none | end: ok?' >"$tmp/logs/alone-2-2.txt"
echo 'ERROR: You have hit your limit' >"$tmp/logs/alone-2-1.txt"
got=$(bash "$eval" --sum "$tmp/logs" alone | grep '^alone, turn')
want='alone, turn 1: built in 0, a design in 0, a reader after the first Markdown file in 0, of 1 runs
alone, turn 2: built in 1, a design in 1, a reader after the first Markdown file in 1, of 2 runs'
[ "$got" = "$want" ] || fail 'the sums of each turn' "$want" "$got"
! bash "$eval" --sum "$tmp/logs" alone >/dev/null || fail 'the exit of the sums with an ERROR turn' 'not 0' 0
echo 'design_checks_test: ok'
