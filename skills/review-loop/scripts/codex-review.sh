#!/usr/bin/env bash
# Runs one Codex review of the range <base>..HEAD in the current repository,
# in Codex's read-only sandbox and with the person's Codex config.
#
#   codex-review.sh [--docs | --simplify] <base>
#
# With no option, Codex reads the range as a reader of the review loop does,
# with code-lens.md of this skill at the level xhigh, and the script prints
# its report: one line for each finding, then a line "count: N", which
# report-check.sh checks here. With --simplify, it reads the range for code
# that is not necessary, with simplify-lens.md, which has no levels, and the
# report has the same form. With --docs, Codex reviews a change to
# documents: their text against the code and the other documents, and the
# script prints its findings as JSON:
# {"findings": [{"file", "line", "summary", "failure_scenario"}]}.
#
# When the Codex CLI is not installed or not logged in, or the session runs
# in ZCode, it prints "skipped: <why>" and exits 0: the review goes on
# without Codex. When codex
# fails, writes no report or findings, or runs past CODEX_REVIEW_LIMIT seconds
# (600 by default) and is stopped, it prints the end of Codex's log on stderr
# and exits 1. It exits 1 too for a report that the check refuses, with the
# report and the reason on stderr. When the script itself is stopped, as by
# SIGTERM, it stops codex too. It exits 2 and runs no Codex for a wrong call,
# as a base that is not a commit or a working directory outside a repository,
# and for a range that git cannot diff or that changes nothing.
#
# Needs bash, git, pgrep and the Codex CLI.

set -euo pipefail

docs=
lens='code-lens.md'
level=$'\nLevel: xhigh'
case ${1:-} in
  --docs) docs=1; shift ;;
  --simplify) lens='simplify-lens.md' level=; shift ;;
esac
[ $# -eq 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
git rev-parse --git-dir >/dev/null || {
  echo "codex-review.sh: no git repository at $PWD" >&2
  exit 2
}
# Both ends of the range as SHAs, so a later commit or fetch does not move it.
# Codex still reads the files around the diff from the working tree.
base=$(git rev-parse -q --verify "$1^{commit}") || {
  echo "codex-review.sh: $1 is not a commit" >&2
  exit 2
}
head=$(git rev-parse HEAD)
# A range that is empty, as from another working tree, or that git cannot
# diff would read as a clean review.
status=0
git diff --quiet "$base...$head" || status=$?
case $status in
  1) ;;
  0)
    echo "codex-review.sh: $base...$head changes nothing: is this the working tree of the branch under review?" >&2
    exit 2
    ;;
  *)
    echo "codex-review.sh: git cannot diff $base...$head" >&2
    exit 2
    ;;
esac
# The lens reads its range with two dots, so the range starts at the merge
# base: a base that the default branch moved past the branch point would show
# its commits as reverted.
from=$(git merge-base "$base" "$head")

# The Bash tool of ZCode sets ZCODE_SESSION_ID on each call. A ZCode session
# runs no Codex: its project may allow no other model provider (#547).
[ -z "${ZCODE_SESSION_ID:-}" ] || {
  echo 'skipped: ZCode runs no Codex, so the code goes to no other model provider'
  exit 0
}
command -v codex >/dev/null || {
  echo 'skipped: the codex CLI is not installed'
  exit 0
}
codex login status >/dev/null 2>&1 || {
  echo 'skipped: codex is not logged in'
  exit 0
}

tmp=$(mktemp -d)
# bash 3.2 runs this trap with $? at 0 when set -u stops the script, so a run
# passes only when it set finished at its end. When the script itself is
# stopped, it stops time-limit.sh, which stops codex and its children. The
# redirection keeps bash's line on the stopped job off stderr.
clean() {
  local code=$?
  [ "$code" != 0 ] || [ -n "${finished:-}" ] || code=1
  [ -z "${pid:-}" ] || { kill "$pid"; wait "$pid"; } 2>/dev/null || true
  rm -rf "$tmp"
  exit "$code"
}
finished=
pid=
trap clean EXIT
# The sentence "You are one reviewer" of each prompt keeps a person's Codex
# rules, as this plugin's rules.md, from starting a review loop inside this
# one review, or filing an issue.
if [ -z "$docs" ]; then
  # The prompt of a reader of the review loop, and the last line that the
  # measure of #466 sent with it: Codex named #90 and #91 of pull request 9 in
  # 2 of 2 runs, as with the prompt before it. Codex reads at the widest
  # level, whatever the level of the change.
  out=$tmp/report.txt
  prompt="Read $(cd "$(dirname "$0")/.." && pwd)/$lens and do what it says.
Range: $from..$head
Tree: $(git rev-parse --show-toplevel)$level
You are one reviewer that another agent runs: start no skill, change no file, and file nothing."
  schema=()
else
  out=$tmp/findings.json
  cat >"$tmp/schema.json" <<'EOF'
{
  "type": "object",
  "additionalProperties": false,
  "required": ["findings"],
  "properties": {
    "findings": {
      "type": "array",
      "items": {
        "type": "object",
        "additionalProperties": false,
        "required": ["file", "line", "summary", "failure_scenario"],
        "properties": {
          "file": { "type": "string" },
          "line": { "type": "integer" },
          "summary": { "type": "string" },
          "failure_scenario": { "type": "string" }
        }
      }
    }
  }
}
EOF

  # What the review subagent for documents read before docs-lens.md, and
  # what a defect in a document is (#152). It found a real defect on two of
  # three branches.
  prompt="You review a change in this git repository: \`git diff $base...$head\`. You are one reviewer inside a review that another agent runs: start no review loop and no review skill, and file nothing. The change is to documents. Read the text that the diff changes against the code that it describes, the rest of its document, and the other documents that describe the same thing. Find defects: a statement that the code or another document contradicts; a name, a path, a flag or a number that is wrong; a step that a reader cannot follow, or can skip; two rules that say different things for one case. Do not report style, or wording that has only one meaning. Report a finding only when you can name the line that contradicts it, or the wrong action that a reader takes. Do not change files. For each finding give the file, the line, a one-sentence summary and the failure scenario. Return no findings when the change has none."
  schema=(--output-schema "$tmp/schema.json")
fi

# A codex exec that hangs writes nothing and never exits: one ran for 7.5
# hours (#313). The runs measured took 45 to 204 seconds, and with the code
# lens, on the 12 files of pull request 9, 143 and 164. With the lens for code
# that is not necessary, 12 branches took 138 to 224. time-limit.sh writes
# its line on the stop into the log, so the end of the log names it.
limit=${CODEX_REVIEW_LIMIT:-600}
# ${schema[@]+...}: bash 3.2 takes an empty array for an unset variable.
bash "$(dirname "$0")/time-limit.sh" "$limit" codex exec -s read-only --ephemeral \
  ${schema[@]+"${schema[@]}"} -o "$out" "$prompt" </dev/null >"$tmp/log" 2>&1 &
pid=$!
status=0
wait "$pid" || status=$?
pid=
if [ "$status" != 0 ] || [ ! -s "$out" ]; then
  tail -n 20 "$tmp/log" >&2
  exit 1
fi
# A report of the lens that report-check.sh refuses is a read that failed.
if [ -z "$docs" ] && ! bash "$(dirname "$0")/report-check.sh" "$out" >"$tmp/check"; then
  # Codex ends its last message with no new line.
  {
    cat "$out"
    [ -z "$(tail -c 1 "$out")" ] || echo
    cat "$tmp/check"
  } >&2
  exit 1
fi
cat "$out"
finished=1
