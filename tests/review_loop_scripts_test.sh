#!/usr/bin/env bash
# Runs the review-loop skill's codex-review.sh against a fake codex. The fake
# answers with what codex exec wrote on the final head of PR #9, a report in
# the lines of the code lens, or findings as JSON when the call has a schema,
# and logs the arguments of each call, so no test reaches Codex. The
# recorded answers are in tests/fixtures/review_loop/. time-limit.sh runs
# against a fake codex that hangs.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/skills/review-loop/scripts/codex-review.sh
fixtures=$root/tests/fixtures/review_loop
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/bin"
cat >"$tmp/bin/codex" <<'EOF'
#!/usr/bin/env bash
case $1 in
  login)
    [ "${FAKE_LOGGED_IN:-1}" = 1 ] || { echo 'Not logged in'; exit 1; }
    echo 'Logged in using ChatGPT' ;;
  exec)
    printf '%s\n' "$@" >"$FAKE/args"
    while [ $# -gt 0 ]; do
      case $1 in
        --output-schema) cp "$2" "$FAKE/schema.json"; answer=codex-findings.json; shift ;;
        -o) out=$2; shift ;;
        -) cat >"$FAKE/stdin" ;;
      esac
      shift
    done
    echo 'codex prints its session here'
    # A run that hangs, as in #313. Under codex runs a server that ends when
    # codex ends, as a stdio MCP server on EOF, and under it a process.
    [ -z "${FAKE_HANG:-}" ] || { exec 3> >(sleep 30 & echo $! >"$FAKE/hung"; read -r _); sleep 30 3>&-; }
    [ -z "${FAKE_FAIL:-}" ] || { echo 'ERROR: stream disconnected before completion'; exit 1; }
    [ -z "${FAKE_NO_MESSAGE:-}" ] || exit 0
    # codex exec -o writes its last message with no new line at its end.
    [ "${FAKE_CUT:-}" != 1 ] || { printf '%s' 'a.txt:1 | a claim | an input' >"$out"; exit 0; }
    [ "${FAKE_CUT:-}" != line ] || { echo 'a.txt:1 | a claim | an input' >"$out"; exit 0; }
    cp "$FIXTURES/${answer:-codex-report.txt}" "$out" ;;
  *) echo "fake codex: no answer for: $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/codex"
export FAKE="$tmp" FIXTURES="$fixtures"
# The Bash tool of ZCode sets ZCODE_SESSION_ID, and then no Codex runs: the
# cases of ZCode below set it, and the others run as in Claude Code, also
# when this test runs in ZCode.
unset ZCODE_SESSION_ID

fail() {
  printf 'FAIL: %s\n' "$1"
  [ -z "${2:-}" ] || printf '%s\n' "$2"
  exit 1
}
check() { [ "$2" = "$3" ] || fail "$1" "$(printf 'want: %s\ngot:  %s' "$2" "$3")"; }
# running <pid>: the process runs. kill -0 also passes on a killed child that
# its new parent has not reaped yet.
running() { case $(ps -o stat= -p "$1") in '' | Z*) return 1 ;; esac; }

# A branch with one commit past its base, which adds a file.
repo=$tmp/repo
git init -q -b main "$repo"
git -C "$repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m base
base=$(git -C "$repo" rev-parse HEAD)
echo change >"$repo/a.txt"
git -C "$repo" add a.txt
git -C "$repo" -c user.name=t -c user.email=t@example.com commit -q -m change
head=$(git -C "$repo" rev-parse HEAD)
review() { (cd "$repo" && PATH="$tmp/bin:$PATH" bash "$script" "$@"); }
# A PATH with git and no codex.
mkdir "$tmp/nocodex"
ln -s "$(command -v git)" "$tmp/nocodex/git"
nocodex() { (cd "$repo" && PATH="$tmp/nocodex" "$BASH" "$script" "$@"); }

# A change to code: Codex gets the prompt of a reader of the review loop, at
# the widest level, and its report comes out as it is, with no schema.
out=$(review "$base")
check 'prints the report that codex wrote, and nothing of its session' "$(cat "$fixtures/codex-report.txt")" "$out"
check 'the recorded report passes the check of a report' 'ok: 17 findings' \
  "$(bash "$root/skills/review-loop/scripts/report-check.sh" "$fixtures/codex-report.txt")"
grep -qxF "Read $root/skills/review-loop/code-lens.md and do what it says." "$tmp/args" ||
  fail 'the prompt sends codex to the code lens beside the script' "$(cat "$tmp/args")"
[ -f "$root/skills/review-loop/code-lens.md" ] || fail 'the code lens is beside the scripts folder'
grep -qxF "Range: $base..$head" "$tmp/args" ||
  fail 'the prompt names the range of the whole branch, from the merge base to the SHA of HEAD' "$(cat "$tmp/args")"
grep -qxF "Tree: $(git -C "$repo" rev-parse --show-toplevel)" "$tmp/args" || fail 'the prompt names the working tree' "$(cat "$tmp/args")"
grep -qxF 'Level: xhigh' "$tmp/args" || fail 'codex reads at the widest level' "$(cat "$tmp/args")"
if grep -qxF -- '--output-schema' "$tmp/args"; then fail 'without --docs, codex gets no schema' "$(cat "$tmp/args")"; fi
check 'codex runs in the read-only sandbox' read-only "$(grep -A1 -xF -- -s "$tmp/args" | sed -n 2p)"
grep -qxF -- '--ephemeral' "$tmp/args" || fail 'codex keeps no session files' "$(cat "$tmp/args")"
grep -qF 'file nothing' "$tmp/args" || fail 'the prompt tells codex, which loads rules.md too, to file nothing' "$(cat "$tmp/args")"
if grep -qF 'the code that it describes' "$tmp/args"; then fail 'without --docs, the prompt has no brief for documents' "$(cat "$tmp/args")"; fi

# The review for code that is not necessary: the same run with its own lens,
# which has no levels (#531).
rm -f "$tmp/args"
check 'with --simplify: prints the report that codex wrote' "$(cat "$fixtures/codex-report.txt")" "$(review --simplify "$base")"
check 'with --simplify: the prompt is the lens, the range and the tree' "$(printf '%s\n' \
  "Read $root/skills/review-loop/simplify-lens.md and do what it says." "Range: $base..$head" \
  "Tree: $(git -C "$repo" rev-parse --show-toplevel)" \
  'You are one reviewer that another agent runs: start no skill, change no file, and file nothing.')" "$(tail -n 4 "$tmp/args")"
[ -f "$root/skills/review-loop/simplify-lens.md" ] || fail 'the simplify lens is beside the scripts folder'
code=0
FAKE_CUT=1 review --simplify "$base" >/dev/null 2>&1 || code=$?
check 'with --simplify: a cut report exits 1' 1 "$code"

# A change to documents only gets one Codex read with the brief that its
# review subagent had before docs-lens.md (#152).
rm -f "$tmp/args"
check 'with --docs: prints the findings that codex wrote' "$(cat "$fixtures/codex-findings.json")" "$(review --docs "$base")"
grep -qF 'the code that it describes' "$tmp/args" ||
  fail 'with --docs: the prompt reads the text against the code that it describes' "$(cat "$tmp/args")"
grep -qF 'file nothing' "$tmp/args" || fail 'with --docs: the prompt tells codex to file nothing' "$(cat "$tmp/args")"
grep -qF "git diff $base...$head" "$tmp/args" || fail 'with --docs: the prompt names the range of the whole branch' "$(cat "$tmp/args")"
code=0
review --docs >/dev/null 2>"$tmp/err" || code=$?
check '--docs with no base is a usage error' 2 "$code"
grep -qxF 'usage: codex-review.sh [--docs | --simplify] <base>' "$tmp/err" || fail 'the usage line names each option' "$(cat "$tmp/err")"
rm -f "$tmp/args"
review HEAD~1 >/dev/null
grep -qxF "Range: $base..$head" "$tmp/args" || fail 'a base given as a name goes into the prompt as its SHA' "$(cat "$tmp/args")"
# The lens reads the range with two dots, so a base that the default branch
# moved past the branch point must not show its commits as reverted.
ahead=$(git -C "$repo" -c user.name=t -c user.email=t@example.com commit-tree "$base^{tree}" -p "$base" -m ahead)
rm -f "$tmp/args"
review "$ahead" >/dev/null
grep -qxF "Range: $base..$head" "$tmp/args" ||
  fail 'a base that is not an ancestor of HEAD goes into the prompt as the merge base' "$(cat "$tmp/args")"
check 'the schema asks for the fields of a finding' 'file line summary failure_scenario' \
  "$(jq -r '.properties.findings.items.required | join(" ")' "$tmp/schema.json")"
check 'the recorded findings fit the schema' 'true' \
  "$(jq --slurpfile s "$tmp/schema.json" '[.findings[] | keys_unsorted] | all(. == $s[0].properties.findings.items.required)' "$fixtures/codex-findings.json")"

code=0
out=$(FAKE_FAIL=1 review "$base" 2>"$tmp/err") || code=$?
check 'a failed codex run exits 1' 1 "$code"
check 'a failed codex run prints no findings' '' "$out"
grep -qF 'stream disconnected' "$tmp/err" || fail 'a failed codex run shows its log on stderr' "$(cat "$tmp/err")"

code=0
out=$(FAKE_NO_MESSAGE=1 review "$base" 2>"$tmp/err") || code=$?
check 'codex that ends with no report exits 1, not with no output' 1 "$code"
grep -qF 'codex prints its session here' "$tmp/err" || fail 'codex with no report shows its log on stderr' "$(cat "$tmp/err")"

# A report that Codex cut has no count line: the read failed.
code=0
out=$(FAKE_CUT=1 review "$base" 2>"$tmp/err") || code=$?
check 'a report with no count line exits 1' 1 "$code"
check 'a report with no count line prints no findings' '' "$out"
check 'a report with no count line shows the report and the reason on stderr' \
  "$(printf '%s\n' 'a.txt:1 | a claim | an input' 'failed read: no count line')" "$(cat "$tmp/err")"

FAKE_CUT=line review "$base" >/dev/null 2>"$tmp/err" || true
check 'a report that ends with a new line gets no empty line before the reason' \
  "$(printf '%s\n' 'a.txt:1 | a claim | an input' 'failed read: no count line')" "$(cat "$tmp/err")"

# Without the limit, the fake's sleep ends after 30 seconds and its report
# comes out with exit 0.
code=0
out=$(FAKE_HANG=1 CODEX_REVIEW_LIMIT=1 review "$base" 2>"$tmp/err") || code=$?
check 'a codex run past the time limit exits 1' 1 "$code"
check 'a codex run past the time limit prints no findings' '' "$out"
# Nothing else: time-limit.sh keeps bash's line on the job that it kills off
# the log.
check 'a codex run past the time limit shows its log and says so on stderr, and nothing else' \
  "$(printf '%s\n' 'codex prints its session here' 'time-limit.sh: codex ran past 1 seconds and was stopped')" "$(cat "$tmp/err")"

# A review that is stopped, as when the agent stops its background task, stops
# its codex too, at once and not at its time limit. The limit keeps a failed
# case from leaving it running.
rm -f "$tmp/hung"
(cd "$repo" && FAKE_HANG=1 CODEX_REVIEW_LIMIT=10 PATH="$tmp/bin:$PATH" exec bash "$script" "$base") >/dev/null 2>&1 &
reviewer=$!
for _ in $(seq 50); do [ -s "$tmp/hung" ] && break; sleep 0.1; done
[ -s "$tmp/hung" ] || fail 'the hung fake codex wrote the pid of its child'
start=$SECONDS
{ kill "$reviewer"; wait "$reviewer"; } 2>/dev/null || true
[ $((SECONDS - start)) -lt 3 ] || fail 'a review that is stopped ends at once, not at its time limit'
if running "$(cat "$tmp/hung")"; then fail 'a review that is stopped leaves no child of codex running'; fi

rm -f "$tmp/args"
check 'not logged in: skipped, with the reason' 'skipped: codex is not logged in' "$(FAKE_LOGGED_IN=0 review "$base")"
[ ! -f "$tmp/args" ] || fail 'not logged in: codex exec does not run'

check 'no codex on PATH: skipped, with the reason' 'skipped: the codex CLI is not installed' "$(nocodex "$base")"

# ZCode: the variables that its Bash tool sets on each call
# (apps/zcode-cli/packages/core/src/tool/handlers/bash.ts of zai-org/ZCode,
# since ZCode 3.17.2). Codex is installed and logged in, and does not run (#547).
zcode=(env ZCODE_SESSION_ID=s1 ZCODE_PROJECT_DIR="$repo" CLAUDE_CODE_SESSION_ID=s1 CLAUDE_SESSION_ID=s1 CLAUDE_PROJECT_DIR="$repo")
for docs in '' --docs; do
  rm -f "$tmp/args"
  check "ZCode ${docs:-code}: skipped, with the reason" 'skipped: ZCode runs no Codex, so the code goes to no other model provider' \
    "$(cd "$repo" && PATH="$tmp/bin:$PATH" "${zcode[@]}" bash "$script" $docs "$base")"
  [ ! -f "$tmp/args" ] || fail "ZCode ${docs:-code}: codex exec does not run"
done

code=0
review no-such-commit >/dev/null 2>"$tmp/err" || code=$?
check 'a base that is not a commit is a usage error' 2 "$code"
grep -qF 'no-such-commit is not a commit' "$tmp/err" || fail 'the usage error names the base' "$(cat "$tmp/err")"

code=0
out=$(nocodex no-such-commit 2>&1) || code=$?
check 'a bad base is a usage error with no codex too, not a skip' \
  '2 codex-review.sh: no-such-commit is not a commit' "$code $out"
code=0
out=$(cd "$repo" && PATH="$tmp/bin:$PATH" "${zcode[@]}" bash "$script" no-such-commit 2>&1) || code=$?
check 'a bad base is a usage error in ZCode too, not a skip' \
  '2 codex-review.sh: no-such-commit is not a commit' "$code $out"

# GIT_CEILING_DIRECTORIES keeps git from finding a repository above $tmp.
mkdir "$tmp/outside"
code=0
(cd "$tmp/outside" && GIT_CEILING_DIRECTORIES="$tmp" PATH="$tmp/bin:$PATH" bash "$script" "$base") \
  >/dev/null 2>"$tmp/err" || code=$?
check 'a working directory outside a repository is a usage error' 2 "$code"
grep -qF 'fatal: not a git repository' "$tmp/err" || fail "the usage error keeps git's own reason" "$(cat "$tmp/err")"
grep -qxF "codex-review.sh: no git repository at $tmp/outside" "$tmp/err" ||
  fail 'the usage error names the working directory' "$(cat "$tmp/err")"

rm -f "$tmp/args"
code=0
review HEAD >/dev/null 2>"$tmp/err" || code=$?
check 'a range that changes nothing is a usage error, not a clean review' 2 "$code"
grep -qF 'changes nothing' "$tmp/err" || fail 'the usage error says the range changes nothing' "$(cat "$tmp/err")"
[ ! -f "$tmp/args" ] || fail 'a range that changes nothing: codex exec does not run'

# A commit with no history in common with HEAD.
rm -f "$tmp/args"
orphan=$(git -C "$repo" -c user.name=t -c user.email=t@example.com \
  commit-tree -m orphan "$(git -C "$repo" hash-object -t tree /dev/null)")
code=0
review "$orphan" >/dev/null 2>"$tmp/err" || code=$?
check 'a range that git cannot diff is a usage error, not a clean review' 2 "$code"
grep -qF 'git cannot diff' "$tmp/err" || fail 'the usage error says git cannot diff the range' "$(cat "$tmp/err")"
grep -qF 'no merge base' "$tmp/err" || fail "the usage error keeps git's own reason for the range" "$(cat "$tmp/err")"
[ ! -f "$tmp/args" ] || fail 'a range that git cannot diff: codex exec does not run'

# time-limit.sh runs the codex exec of a skill text, with its prompt file on
# stdin, as the second reader of a spec does (#387).
limit=$root/skills/review-loop/scripts/time-limit.sh
limited() { PATH="$tmp/bin:$PATH" bash "$limit" "$@" <"$tmp/prompt"; }
echo 'the prompt' >"$tmp/prompt"
code=0
out=$(FAKE_NO_MESSAGE=1 limited 5 codex exec -s read-only --ephemeral - 2>"$tmp/err") || code=$?
check 'time-limit.sh: a run within the limit exits as the command does' 0 "$code"
check 'time-limit.sh: a run within the limit prints what the command prints' 'codex prints its session here' "$out"
check 'time-limit.sh: the command reads the prompt file on stdin' 'the prompt' "$(cat "$tmp/stdin")"
code=0
limited 5 sh -c 'echo err >&2; exit 3' >/dev/null 2>"$tmp/err" || code=$?
check 'time-limit.sh: a failed run keeps the exit code of the command' 3 "$code"
check 'time-limit.sh: the command writes to its stderr' err "$(cat "$tmp/err")"

rm -f "$tmp/hung"
code=0
FAKE_HANG=1 limited 1 codex exec - >/dev/null 2>"$tmp/err" || code=$?
check 'time-limit.sh: a run past the limit exits 124, as timeout does' 124 "$code"
check 'time-limit.sh: a run past the limit says so on stderr, and nothing else' \
  'time-limit.sh: codex ran past 1 seconds and was stopped' "$(cat "$tmp/err")"
[ -s "$tmp/hung" ] || fail 'time-limit.sh: the hung fake codex wrote the pid of its child'
if running "$(cat "$tmp/hung")"; then fail 'time-limit.sh: a run past the limit leaves no child of the command running'; fi

# The agent stops its background task.
rm -f "$tmp/hung"
(FAKE_HANG=1 PATH="$tmp/bin:$PATH" exec bash "$limit" 5 codex exec - <"$tmp/prompt") >/dev/null 2>&1 &
runner=$!
for _ in $(seq 50); do [ -s "$tmp/hung" ] && break; sleep 0.1; done
[ -s "$tmp/hung" ] || fail 'time-limit.sh: the hung fake codex wrote the pid of its child'
{ kill "$runner"; wait "$runner"; } 2>/dev/null || true
if running "$(cat "$tmp/hung")"; then fail 'time-limit.sh: a run that is stopped leaves no child of the command running'; fi

# In ZCode, the codex exec of a skill text does not run: as of craft:debt and
# the spec check, as of craft:product with --search, and by its path. Another
# command runs as before (#547). In $tmp, as bad() below: a codex that runs
# all the same writes its files there.
for call in 'codex exec' 'codex --search exec' "$tmp/bin/codex exec"; do
  rm -f "$tmp/args"
  code=0
  # shellcheck disable=SC2086 # the words of the call
  (cd "$tmp" && PATH="$tmp/bin:$PATH" "${zcode[@]}" bash "$limit" 5 $call -s read-only --ephemeral - <"$tmp/prompt") >/dev/null 2>"$tmp/err" || code=$?
  check "time-limit.sh: in ZCode, $call exits 2" 2 "$code"
  check "time-limit.sh: in ZCode, $call says why" 'time-limit.sh: ZCode runs no Codex, so the code goes to no other model provider' "$(cat "$tmp/err")"
  [ ! -f "$tmp/args" ] || fail "time-limit.sh: in ZCode, $call does not run"
done
check 'time-limit.sh: in ZCode, another command runs' ok "$("${zcode[@]}" bash "$limit" 5 echo ok)"

# bad <arg>...: the exit code of a call. The fake codex keeps a call that the
# check lets through off the real Codex, and $tmp keeps its files out of the
# checkout.
bad() {
  local code=0
  (cd "$tmp" && limited "$@") >/dev/null 2>"$tmp/err" || code=$?
  echo "$code"
}
check 'time-limit.sh: an empty limit is a usage error' 2 "$(bad '' codex exec -)"
check 'time-limit.sh: a limit with no command is a usage error' 2 "$(bad 5)"
check 'time-limit.sh: a limit that is not a number of seconds is a usage error' 2 "$(bad 20m codex exec -)"
grep -qxF 'usage: time-limit.sh <seconds> <command> [<arg>...]' "$tmp/err" ||
  fail 'time-limit.sh: the usage error prints the usage line' "$(cat "$tmp/err")"

echo 'review_loop_scripts_test: ok'
