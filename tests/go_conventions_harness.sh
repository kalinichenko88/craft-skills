#!/usr/bin/env bash
# The setup and the helpers that the tests of the go-conventions module
# source; the module's row in docs/ARCHITECTURE.md names them. Its name does
# not end in _test.sh, so make test does not run it alone.
#
# It sets root, fixtures and tmp, removes tmp at exit, and sources the checks
# of tests/go_conventions_checks.sh, the reads of the log of
# tests/go_conventions_log.sh and the judge of tests/go_conventions_judge.sh.
# It defines fail, and stubs, which writes the stub claude, go and
# golangci-lint of the live arm of the eval into a folder, so that no model
# and no Go runs.

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck disable=SC2034 # the tests read fixtures
fixtures=$root/tests/fixtures/go_conventions
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }

# shellcheck source=tests/go_conventions_checks.sh
. "$root/tests/go_conventions_checks.sh"
# shellcheck source=tests/go_conventions_log.sh
. "$root/tests/go_conventions_log.sh"
# shellcheck source=tests/go_conventions_judge.sh
. "$root/tests/go_conventions_judge.sh"

# batches <task>: the count of the calls of the judge on a sample of <task>.
batches() { echo $((($(lines "$1" | wc -l) + judge_batch - 1) / judge_batch)); }

# stubs <folder>: writes into <folder> the stub claude, the stub go, and
# golangci-lint, a copy of go, each of which says what it does, and bin/gofmt,
# the gofmt in the GOROOT that the stub go prints, which exits 0.
stubs() {
  mkdir -p "$1/bin"
  cat >"$1/claude" <<'EOF'
#!/usr/bin/env bash
# The stub claude. It adds a line to called at each call. On a session, in the
# folder <task>-<n>, it logs its run, its TMPDIR and its arguments to
# tools.log, lists the files of its folder in start-<task>-<n>, keeps its
# stdin in ask-<task>-<n>, writes a module at the root of
# each run but run 2, and an empty config of golangci-lint at the root of run
# 1, and ends run 3 in an error. On a judge call, it adds its prompt to
# prompt, its arguments, one a line, to all-args, and the checksum of its
# system prompt file to systems; it keeps its arguments in args, each as bash
# quotes it, and its system prompt in system. It answers STUB_JUDGE, or
# {"claims": []} at the call STUB_JUDGE_BAD, or keeps each line of the
# prompt, but breaks each one when a file of the system prompt is NEGATIVE,
# in a result with a cost.
# shellcheck disable=SC2016 # the $ of jq programs
d=$(dirname "$0") n=${PWD##*-}
echo >>"$d/called"
if [[ $* == *stream-json* ]]; then
  echo "claude ${PWD##*/} $TMPDIR $*" >>"$d/tools.log"
  ls -A >"$d/start-${PWD##*/}"
  cat >"$d/ask-${PWD##*/}"
  [ "$n" = 2 ] || echo 'module example.com/stub' >go.mod
  [ "$n" != 1 ] || touch .golangci.yml
  exec jq -cn --argjson e "$([ "$n" = 3 ] && echo true || echo false)" '{type: "result", is_error: $e, result: "a stub reply", total_cost_usd: 1}'
fi
cat >"$d/last"
cat "$d/last" >>"$d/prompt"
printf '%q ' "$@" >"$d/args"
printf '%s\n' "$@" >>"$d/all-args"
while [ "$#" -gt 1 ]; do [ "$1" != --system-prompt-file ] || cp "$2" "$d/system"; shift; done
cksum <"$d/system" >>"$d/systems"
k=$(grep -qx '== NEGATIVE' "$d/system" && echo false || echo true)
reply=${STUB_JUDGE:-}
[ "$(($(wc -l <"$d/called")))" != "${STUB_JUDGE_BAD:-}" ] || reply='{"claims": []}'
[ -n "$reply" ] || reply=$(awk '/^<\/RULES>$/ { r = 0 } r { sub(/:.*/, ""); print } /^<RULES>$/ { r = 1 }' "$d/last" |
  jq -Rsc --argjson k "$k" '{verdicts: [split("\n")[] | select(. != "") | {id: ., kept: $k}]}')
jq -cn --arg r "$reply" '{type: "result", result: $r, total_cost_usd: 0.01}'
EOF
  cat >"$1/go" <<'EOF'
#!/usr/bin/env bash
# The stub go, and golangci-lint. It logs its name, its folder, its TMPDIR and
# its arguments to tools.log. go list -m prints a module path, go env GOROOT
# the stub folder, and go list -json exits 1; each other call exits 0.
echo "${0##*/} ${PWD##*/} $TMPDIR $*" >>"$(dirname "$0")/tools.log"
case $* in
  'list -m') echo example.com/stub ;;
  'env GOROOT') dirname "$0" ;;
  'list -json ./...') exit 1 ;;
esac
EOF
  cp "$1/go" "$1/golangci-lint"
  printf '#!/usr/bin/env bash\n' >"$1/bin/gofmt"
  chmod +x "$1/claude" "$1/go" "$1/golangci-lint" "$1/bin/gofmt"
}
