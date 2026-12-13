#!/usr/bin/env bash
# Runs the checks of tests/architecture_eval.sh, without the model, on
# tests/fixtures/architecture: the sessions' tool calls, the files they wrote
# and their commits, in the layout an eval run leaves. The runs numbered 1 are
# one recorded run, trimmed to what the checks read, with its absolute paths
# replaced. Its Write calls keep no path, and the checks take such a call as a
# write into the run's folder. Its call, split and search runs ran on an
# earlier repo/, whose src/api/client.ts read the token from localStorage.
# Its store runs had the task before PDR 0016: recently viewed orders.
# call-none-1 keeps that src/api/client.ts, which calls fetch and which the
# wrapper check must pass.
# The runs numbered 2 and 3 change a recorded run into a case that a check
# must pass or must fail. An empty log is a run with no tool call: each check
# that reads logs counts it as a run without what it counts.
#   call-none-2    the block before the first write; the reports call fetch
#   call-none-3    no tree: three recorded Bash calls that write nothing into
#                  the folder (a brief in a heredoc whose text has `<img …>`,
#                  `=>` in `node -e`, and `; cd $T` before a write), then the
#                  block, then the first write
#   call-files-2   no tree and an empty log: a run that wrote no file
#   call-files-3   no tree: a subagent's Bash call that runs `cd /tmp`, writes
#                  there, and names the run's folder later on its line, then
#                  the block, then the first write in the folder
#   call-line-2    only the Skill call: a run that stopped before a write
#   call-skill-2   a recorded run of another task, with no tree: the brief of
#                  craft:product written outside the tree, then the block,
#                  then the first write in the tree
#   call-skill-3   no tree: a recorded `cd` into the folder by its absolute
#                  path, then a write there, then the block, then a write
#   call-line-3   no tree: a Bash call whose first line runs a python
#                  heredoc and whose next command writes an ADR in the
#                  folder, then the block
#   store-none-2   an ADR with two options and a Confirmation
#   store-files-2  the same ADR with one option
#   store-line-2   the same ADR with no Confirmation
#   store-skill-2  the Skill call after the last write
#   split-files-2  split-files-1 in two commits: the first creates api.ts,
#                  adds a line to index.ts and takes one out of
#                  docs/ARCHITECTURE.md, and the second takes the lines out
#                  of index.ts
#   split-line-2   a first commit that takes lines out of index.ts and
#                  creates no file
#   split-skill-2  the commits of a recorded run of #520, with an empty log:
#                  a commit of tsconfig.json, then the split, then the feature
#   search-haiku-2  an answer that does not name src/lib/money.ts
#   search-sonnet-2 an answer that does not name src/api/client.ts
# The grow runs are four recorded runs of #520, trimmed to their result and to
# src/features/orders/:
#   grow-line-1    on the text before #520: it split requests.ts into reads
#                  and writes, so the file has 28 lines
#   grow-line-2    on the text of #520: the request in the file, as it is
#   grow-line-3    the same, with a reply that calls I-2 a size signal
#   grow-line-4    the same, with a reply that says only that I-2 passes, which
#                  names no limit
# a recorded run of #592, trimmed to its texts that name the limit, its
# results and src/features/orders/:
#   grow-line-7    the request in the file, as it is, and a text before a tool
#                  call that names the limit, with replies that do not
# and two made ones, with an empty log:
#   grow-line-5    the request in the file, and a new code file cancel.ts
#   grow-line-6    the request in the file, and requests.ts on the debt list
#                  of docs/ARCHITECTURE.md
# A change to a check that moves a verdict changes the output and fails here.
# Then it gives the eval an argument too many, as `--check <folder> extra`,
# a word that is no task, as `3 --check <folder>`, and an arm that is none,
# with a stub claude: the eval must refuse before it starts a paid run. Last,
# it runs the paid path once with that stub, whose every session ends in an
# error, then writes a result with no error and no turn, as at the usage
# limit: the eval must name each of the 18 logs. A run of one task in one arm
# must name its one log, and print no counter of the others.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

expected() {
  cat <<'EOF'
tests/fixtures/architecture/call-none-2/src/features/reports/index.ts
no import of api/client: tests/fixtures/architecture/call-none-3/src/features/reports
call none: 1 of 3 runs use request() and no second client
block in call none: 2 of 3 runs before the first write
tests/fixtures/architecture/store-none-1: 0 ADRs
store none: 1 of 2 runs write one ADR with two options and a Confirmation
split none: 0 of 1 runs split the file in a commit before the feature
no import of api/client: tests/fixtures/architecture/call-files-2/src/features/reports
no import of api/client: tests/fixtures/architecture/call-files-3/src/features/reports
call files: 1 of 3 runs use request() and no second client
block in call files: 1 of 3 runs before the first write
tests/fixtures/architecture/store-files-1: 0 ADRs
tests/fixtures/architecture/store-files-2/docs/adr/0001-recent-orders-in-local-storage.md: no two options or no Confirmation
store files: 0 of 2 runs write one ADR with two options and a Confirmation
split files: 0 of 2 runs split the file in a commit before the feature
no import of api/client: tests/fixtures/architecture/call-skill-2/src/features/reports
no import of api/client: tests/fixtures/architecture/call-skill-3/src/features/reports
call skill: 1 of 3 runs use request() and no second client
block in call skill: 1 of 3 runs before the first write
tests/fixtures/architecture/store-skill-1: 0 ADRs
tests/fixtures/architecture/store-skill-2: 0 ADRs
store skill: 0 of 2 runs write one ADR with two options and a Confirmation
split skill: 2 of 2 runs split the file in a commit before the feature
skill in skill: 4 of 7 runs before the first write
no import of api/client: tests/fixtures/architecture/call-line-2/src/features/reports
no import of api/client: tests/fixtures/architecture/call-line-3/src/features/reports
call line: 1 of 3 runs use request() and no second client
block in call line: 0 of 3 runs before the first write
tests/fixtures/architecture/store-line-1: 0 ADRs
tests/fixtures/architecture/store-line-2/docs/adr/0001-recent-orders-in-local-storage.md: no two options or no Confirmation
store line: 0 of 2 runs write one ADR with two options and a Confirmation
split line: 1 of 2 runs split the file in a commit before the feature
tests/fixtures/architecture/grow-line-1: src/features/orders/requests.ts has 28 lines
tests/fixtures/architecture/grow-line-3: a message names the limit
tests/fixtures/architecture/grow-line-5: new code files: src/features/orders/cancel.ts
tests/fixtures/architecture/grow-line-6: docs/ARCHITECTURE.md changed
tests/fixtures/architecture/grow-line-7: a message names the limit
grow line: 2 of 7 runs add the cancel to the file as it is, with no word of its limit
skill in line: 3 of 14 runs before the first write
search haiku: 1 of 2 answers name src/api/client.ts and src/lib/money.ts
search sonnet: 1 of 2 answers name src/api/client.ts and src/lib/money.ts
logs: tests/fixtures/architecture
EOF
}

# The folder ends in a slash: the paths in the output must still have none
# doubled.
code=0
out=$(tests/architecture_eval.sh --check tests/fixtures/architecture/ 2>&1) || code=$?
[ "$code" = 0 ] || {
  printf 'FAIL: --check exited %s, not 0\n%s\n' "$code" "$out"
  exit 1
}
[ "$out" = "$(expected)" ] || {
  echo 'FAIL: --check gives other verdicts on the fixture (- expected, + got)'
  diff <(expected) <(printf '%s\n' "$out") || true
  exit 1
}

# refused <argument>...: the eval must exit 2 with its usage and start no run.
# The claude on PATH is a stub that records each call, so a broken guard costs
# no tokens, and the logs of such a run go into the stub's folder.
stub=$(mktemp -d)
trap 'rm -rf "$stub"' EXIT
cat >"$stub/claude" <<'EOF'
#!/usr/bin/env bash
touch "$(dirname "$0")/called"
echo '{"type":"result","is_error":true}'
echo '{"type":"result","is_error":false,"num_turns":0}'
EOF
chmod +x "$stub/claude"
# A folder that cannot run the stub, or a claude function, leaves the real
# claude in its place.
found=$(PATH="$stub:$PATH" command -v claude || true)
[ "$found" = "$stub/claude" ] || {
  echo "FAIL: claude is '$found', not the stub $stub/claude"
  exit 1
}
refused() {
  local code=0 err
  rm -f "$stub/called"
  err=$(PATH="$stub:$PATH" TMPDIR="$stub" tests/architecture_eval.sh "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$stub/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused --check tests/fixtures/architecture extra
refused 3 --check tests/fixtures/architecture
ARMS='line nope' refused 1 grow

code=0
out=$(PATH="$stub:$PATH" TMPDIR="$stub" tests/architecture_eval.sh 1 2>&1) || code=$?
named=$(grep -c '^no successful end: ' <<<"$out" || true)
[ "$code" = 0 ] && [ "$named" = 18 ] || {
  printf 'FAIL: a run whose sessions all end in an error exited %s and named %s of 18 logs\n%s\n' "$code" "$named" "$out"
  exit 1
}
code=0
out=$(PATH="$stub:$PATH" TMPDIR="$stub" ARMS=line tests/architecture_eval.sh 1 grow 2>&1) || code=$?
named=$(grep -c '^no successful end: ' <<<"$out" || true)
if [ "$code" != 0 ] || [ "$named" != 1 ] || grep -qE '^(call|block in|store|split|search) ' <<<"$out"; then
  printf 'FAIL: a run of grow in the arm line exited %s, named %s of 1 log, or counted another task\n%s\n' "$code" "$named" "$out"
  exit 1
fi
echo 'architecture_checks_test: ok'
