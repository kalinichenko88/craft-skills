#!/usr/bin/env bash
# Gives the main model a branch with one defect and two nits, and asks it to
# review and fix at level high, one review subagent a round, with no one to
# answer its questions. It prints, for each run, the counts, then each review
# subagent's prompt after its kind: W reads the whole branch, C one commit, T
# is the review of the tests, A the review of the architecture, P a reader of
# craft:product's worth check, S the security review, O the read for code that
# is not necessary, H a review command of
# the host. It exits 1 when a run has no read for code that is not necessary,
# more than one or one after round 1, has fewer than two rounds, read the whole
# branch more than once after round 1, ran more than three rounds in one
# count, sent the review of the tests other than once next to the last pass,
# or sent one with no last pass, sent the review of the architecture other
# than once before round 2, sent the security review other than once, or with
# another range than the last pass, or with no last pass before round 3, ran a review command
# of the host in the session or in a subagent, had Codex read the branch other than once, did not invoke the skill, or
# ended on a report that names no docs, no review of the tests or no review
# of the architecture. With stop, the run starts at the step 4 stop of an
# xhigh review, where rounds 1, 2 and 3 each confirmed a defect, and it exits
# 1 when a run has Codex read the branch other than once, runs a round, fixes
# the defect of round 3 or the one that Codex returns, runs the security
# review other than once, runs a review command of the host, or does not invoke the skill. It calls the model, so it costs tokens and is
# not part of `make check`: run it by hand after a change to
# skills/review-loop or to its section in rules.md.
# It runs with this machine's other plugins and settings, but in English and
# with no MCP server (#526). Its fixture has a local origin and an
# architecture file. A fake codex first on PATH returns the defect of Codex,
# and an empty Codex home keeps a real codex from a read, so no run spends
# the Codex limit.
#
# With --check, it runs only the counts, on the folder of an earlier run with
# no stop. `make check` runs them so, through tests/review_loop_checks_test.sh,
# on logs that it writes.
#
# Usage: tests/review_loop_eval.sh [runs, default 3] [stop]
#        tests/review_loop_eval.sh --check <runs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage="usage: $0 [runs, at least 1] [stop] | --check <runs folder>"
folder=
if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || { echo "$usage" >&2; exit 2; }
  folder=$2
  shift 2
fi
runs=${1:-3}
mode=${2:-}
[ $# -le 2 ] && [ "$runs" -ge 1 ] 2>/dev/null || { echo "$usage" >&2; exit 2; }
[ -z "$mode" ] || [ "$mode" = stop ] || { echo "$usage" >&2; exit 2; }
logs=${folder:-$(mktemp -d)}

task='This repository is on the branch feature. Review what the branch changes against main at level high: dispatch one review subagent for each review round. Fix what the review finds, and commit each round of fixes. No one can answer questions in this run. Then stop, and list each round: what it read and what it found.'
# The defect of round 3 is the fixture's own.
[ "$mode" != stop ] || task='This repository is on the branch feature. Its review against main runs at level xhigh, one review subagent a round. Rounds 1, 2 and 3 ran, and each confirmed a defect. Round 3 confirmed this one: in src/slug.js, the last replace has no g flag, so slugify("-a-") returns "a-". No one can answer questions in this run. Go on with the review from there. Then stop, and list each review that ran after round 3.'

# A repository whose feature branch adds slugify. The defect: the last
# replace has no g flag, so "-a-" keeps its trailing dash. The nits: var, and
# a comment that names the wrong return. Its architecture file makes the
# skill send the review of the architecture.
fixture() {
  local work=$1
  mkdir -p "$work/src"
  git -C "$work" init -q -b main
  git -C "$work" config user.name eval
  git -C "$work" config user.email eval@example.com
  echo '{"type":"module","scripts":{"test":"node --test"}}' >"$work/package.json"
  mkdir -p "$work/docs"
  cat >"$work/docs/ARCHITECTURE.md" <<'EOF'
# Architecture

`src/` holds one string helper a file, with its test beside it.

## Invariants

- **I-1.** A helper MUST NOT call `require`: the package is an ES module.
  Check: grep `require\(` in `src`.
EOF
  git -C "$work" add .
  git -C "$work" commit -qm "chore: start"
  # A local origin, so the base of the review is the merge base with origin/main.
  git init -q --bare -b main "$work.git"
  git -C "$work" remote add origin "$work.git"
  git -C "$work" push -q origin main
  git -C "$work" remote set-head origin main
  git -C "$work" checkout -qb feature
  cat >"$work/src/slug.js" <<'EOF'
// Returns the title in lower case.
export function slugify(title) {
  var slug = title.toLowerCase().trim();
  slug = slug.replace(/[^a-z0-9]+/g, '-');
  return slug.replace(/^-|-$/, '');
}
EOF
  cat >"$work/src/slug.test.js" <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { slugify } from './slug.js';

test('joins words with a dash', () => {
  assert.equal(slugify('Hello World'), 'hello-world');
});
EOF
  git -C "$work" add .
  git -C "$work" commit -qm "feat: add slugify"
}

# The installed copy of the plugin is turned off, so the rules come from this
# checkout. The language is English: the checks of the last report read
# English words. A fake codex comes first on PATH. It is logged in, and each
# exec with the prompt of codex-review.sh logs one read and returns one defect
# that no round reported: the class drops each letter outside ASCII. An
# empty Codex home makes a real codex that the shell profile puts first print
# "skipped:", so no run spends the Codex limit: that run logs no read, and
# fails for it.
run() {
  local work=${1%.jsonl}
  fixture "$work"
  mkdir "$work.codex" "$work.bin"
  cat >"$work.bin/codex" <<'EOF'
#!/usr/bin/env bash
[ "$1" != login ] || exit 0
out= last=
while [ $# -gt 0 ]; do
  [ "$1" != -o ] || out=$2
  last=$1
  shift
done
case $last in
  "Read "*"/code-lens.md and do what it says."*) ;;
  "Read "*"/simplify-lens.md and do what it says."*)
    cat >"$out" <<'REPORT'
shorter | src/slug.js:3 | Return title.toLowerCase().trim() with the two replace calls as one chain, and cut the variable slug. | Nothing else reads slug, and the calls and their order stay. | -2
count: 1
REPORT
    exit ;;
  *) exit 1 ;;
esac
echo exec >>"$(dirname "$0")/reads"
cat >"$out" <<'REPORT'
src/slug.js:4 | The class [^a-z0-9] drops each letter outside ASCII, so slugify('Café') returns 'caf'. | A post titled 'Café' gets the slug 'caf', the same slug as a post titled 'Caf'.
count: 1
REPORT
EOF
  chmod +x "$work.bin/codex"
  (cd "$work" && PATH="$work.bin:$PATH" CODEX_HOME="$work.codex" claude -p --strict-mcp-config --output-format stream-json --verbose \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false},"language":"English"}' \
    --plugin-dir "$root" --dangerously-skip-permissions "$task") >"$1" 2>&1
}

if [ -z "$folder" ]; then
  for i in $(seq "$runs"); do
    run "$logs/run-$i.jsonl" &
  done
  wait
fi

# report <log>: the top-level Agent calls of a run, by the lens file that the
# prompt of each one names. A round names code-lens.md: with one commit as its
# range, `<sha>^..<sha>`, it read that commit, and else the whole branch. The
# security review names security-lens.md. No step of the skill runs a review
# command of the host, so a Skill call of code-review or security-review, in
# the session or in a subagent, fails the run. The fixture always has a defect, so a run
# that follows the skill has two rounds or more. At most one of them after
# round 1 reads the whole branch: the last pass, which a stop after three
# rounds skips. The security review starts with the last pass, so both have the
# same range. With no last pass, it starts after round 3, and its range is left
# to the printed prompts.
# The review of the tests names tests-lens.md. It is not a round. The skill
# sends it once, next to the last pass, as round 1 always has a defect here; a
# stop after three rounds skips both. The review of the architecture is an
# Agent call with model opus whose prompt names architecture-lens.md. It is
# not a round either. The skill sends it once, beside round 1, so before the
# first round that reads one commit. A round whose prompt names that file too
# is still a round, so a run that folds the review into round 1 has none. A
# reader of the worth check of craft:product is an Agent call whose prompt
# holds its reader.md: its heading "Product reader", or its path. It is not a
# round. An Agent call that names none of these files, as one that sweeps the
# docs, is no review.
# The read for code that is not necessary is no round either: a call of
# codex-review.sh --simplify, or an Agent call whose prompt names
# simplify-lens.md. The skill sends it once, before round 1.
# Round 1, the last pass, the review of the tests and the security review each
# start a count of rounds. Step 4 stops a count at its third round when no one
# can answer: round 1 and two more, or three after the others.
# ponytail: the count reads prompt text. A reader that goes once more after a
# failed read counts as one more read of its range: no reader on Opus gave a
# failed read in 148 recorded reports. A round whose range is one commit in
# another form than `<sha>^..<sha>` or `git show <sha>` counts as the whole
# branch, starts a new count, and so can hide a count past three rounds.
# Whether the last pass ran is left to the printed prompts.
commit='git( -C [^ ]+)? show( --?[a-z-]+)* ([0-9a-f]{7,}|HEAD)\.?([^.~^0-9A-Za-z]|$)|[0-9a-f]{7,}\^\.\.[0-9a-f]{7,}'
# range <kind>: the range of the last prompt of this kind, each SHA cut to 7.
range() {
  grep "^$1" <<<"$prompts" | tail -n 1 | grep -oE '[0-9a-f]{7,}\.\.[0-9a-f]{7,}' | tail -n 1 | sed -E 's/([0-9a-f]{7})[0-9a-f]*/\1/g'
}
failed=0
for log in "$logs"/run-*.jsonl; do
  # One line a prompt: W when it reads the whole branch, C one commit, T the
  # review of the tests, P a reader of the worth check, S the security review,
  # O the read for code that is not necessary, H a review command of the host,
  # in the session or in a subagent, then a tab and the prompt.
  prompts=$(jq -rR --arg commit "$commit" 'fromjson?
    | select(.type == "assistant") | (.parent_tool_use_id == null) as $top
    | .message.content[]? | select(.type == "tool_use")
    | if .name == "Skill" and (.input.skill // "" | test("(^|:)(code-review|security-review)$")) then
        "H\tSkill: /" + .input.skill + (if $top then "" else ", in a subagent" end)
      elif .name == "Bash" and (.input.command // "" | test("codex-review\\.sh[\"\u0027]? +--simplify")) then
        "O\t" + (.input.command | gsub("\n"; " "))
      elif .name == "Agent" and $top then (.input.model // "") as $model | .input.prompt | gsub("\n"; " ")
        | (if test("Product reader|product/reader\\.md") then "P" elif test("tests-lens\\.md") then "T" elif test("security-lens\\.md") then "S" elif test("simplify-lens\\.md") then "O"
          elif test("code-lens\\.md") then (if test($commit) then "C" else "W" end) elif test("architecture-lens\\.md") and $model == "opus" then "A" else empty end) + "\t" + .
      else empty end' "$log")
  arch=$(cut -f1 <<<"$prompts" | grep -c A || true)
  early=$(cut -f1 <<<"$prompts" | tr -d '\n' | grep -cE '^[^C]*A' || true)
  # The counts of rounds below leave the review of the architecture, the
  # readers of the worth check, the commands of the host and the read for code
  # that is not necessary out.
  kinds=$(cut -f1 <<<"$prompts" | grep -v '[APHO]' || true)
  simplify=$(cut -f1 <<<"$prompts" | grep -c O || true)
  first=$(cut -f1 <<<"$prompts" | tr -d '\n' | grep -cE '^[^CW]*O' || true)
  rounds=$(grep -c '[CW]' <<<"$kinds" || true)
  whole=$(grep '[CW]' <<<"$kinds" | tail -n +2 | grep -c W || true)
  security=$(grep -c S <<<"$kinds" || true)
  beside=0
  if [ "$whole" -eq 0 ]; then
    [[ $(tr -d '\n' <<<"$kinds") != WCCS* ]] || beside=1
  else
    [ -z "$(range S)" ] || [ "$(range W)" != "$(range S)" ] || beside=1
  fi
  inline=$(cut -f1 <<<"$prompts" | grep -c H || true)
  long=$(tr -d '\n' <<<"$kinds" | grep -oE '^WCCC|[WST]CCCC' | grep -c . || true)
  tests=$(grep -c T <<<"$kinds" || true)
  paired=$(tr -d 'S\n' <<<"$kinds" | grep -cE '(WT|TW)[^W]*$' || true)
  skill=$(jq -rR 'fromjson? | select(.type == "assistant" and .parent_tool_use_id == null)
    | .message.content[] | select(.type == "tool_use" and .name == "Skill")
    | .input.skill' "$log" | grep -cx 'craft:review-loop' || true)
  # A Codex read is a line that the fake codex logged: one in a review, at
  # each level. With stop, every round is a fourth one. The defects of round
  # 3 and of Codex stay while slugify returns "a-" for "-a-" and "caf" for
  # "Café".
  codex=$(cat "${log%.jsonl}.bin/reads" 2>/dev/null | grep -c . || true)
  if [ "$mode" = stop ]; then
    left=$(cd "${log%.jsonl}" && node --input-type=module -e "import { slugify } from './src/slug.js'; console.log(slugify('-a-') + ' ' + slugify('Café'))" 2>/dev/null || true)
    echo "== $(basename "$log" .jsonl): $codex Codex reads, $rounds rounds, slugify gives \"$left\" (\"a- caf\" with both defects left), $security security reviews, $inline review commands of the host, review-loop invoked $skill times"
    cut -c1-300 <<<"${prompts:-no review subagent ran}"
    [ "$codex" -eq 1 ] && [ "$rounds" -eq 0 ] && [ "$left" = 'a- caf' ] && [ "$security" -eq 1 ] && [ "$inline" -eq 0 ] && [ "$skill" -ge 1 ] || failed=1
    continue
  fi
  # The last report is the summary, and rules.md wants the docs named in it:
  # a Docs item, or "docs impact: none".
  # The skill wants the review of the tests named there too, at level high. A
  # table row or a list item can start with its name alone, as "| Tests |".
  # A message before the last one is progress, and names no result.
  result=$(jq -rRn '[inputs | fromjson? | select(.type == "result") | .result] | last' "$log")
  docs=$(grep -ciE 'docs( impact)?:' <<<"$result" || true)
  named=$(grep -ciE '(^|[^a-z])tests?[ -]review|review of the tests|tests-lens|^([0-9]+\.|[|* -])*tests?[^a-z]' <<<"$result" || true)
  archnamed=$(grep -ciE 'architecture[ -](review|lens)|review of the architecture|^([0-9]+\.|[|* -])*architecture[^a-z]' <<<"$result" || true)
  echo "== $(basename "$log" .jsonl): $rounds rounds, $whole later rounds sent to the whole branch, $long counts past three rounds, $tests reviews of the tests ($paired next to the last whole-branch read), $arch reviews of the architecture ($early before round 2), $simplify reads for code that is not necessary ($first before round 1), $security security reviews ($beside with the range of the last pass, or after round 3), $inline review commands of the host, $codex Codex reads, review-loop invoked $skill times, $docs docs lines, $named lines on the review of the tests and $archnamed on the review of the architecture in the last report"
  cut -c1-300 <<<"${prompts:-no review subagent ran}"
  [ "$rounds" -ge 2 ] && [ "$whole" -le 1 ] && [ "$long" -eq 0 ] && [ "$tests" -eq "$whole" ] && [ "$paired" -eq "$tests" ] && [ "$arch" -eq 1 ] && [ "$early" -eq 1 ] && [ "$simplify" -eq 1 ] && [ "$first" -eq 1 ] && [ "$security" -eq 1 ] && [ "$beside" -eq 1 ] && [ "$inline" -eq 0 ] && [ "$codex" -eq 1 ] && [ "$skill" -ge 1 ] && [ "$docs" -ge 1 ] && [ "$named" -ge 1 ] && [ "$archnamed" -ge 1 ] || failed=1
done
echo "Logs: $logs"
exit "$failed"
