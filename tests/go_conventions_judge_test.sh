#!/usr/bin/env bash
# Checks the judge of tests/go_conventions_judge.sh with the stub claude of
# tests/go_conventions_harness.sh, so no model runs (#529). On reference/,
# the judge lines of service go to the judge judge_batch at a time: each line
# in one call, and each call with the same system prompt file, which holds
# the files of the tree and, as the context of each batch, all the judge
# lines of the task. judge.json holds the verdicts of all calls, and
# judge-call.json the output of each call. A reply with no verdicts list
# stops the calls, at the first call or at a later one, and judge.json holds
# that reply, so verdicts fails on it.

set -eu

# shellcheck source=tests/go_conventions_harness.sh
. "$(dirname "$0")/go_conventions_harness.sh"
stub=$tmp/stub
stubs "$stub"
export PATH="$stub:$PATH"
# shellcheck disable=SC2034 # the judge reads rules, task, logs and start
rules=$root/tests/go_conventions_rules.txt task=service logs=$tmp start=
n=$(lines service | wc -l)
want=$(batches service)
[ "$want" -gt 1 ] || fail "service has $n judge lines, too few for two batches of $judge_batch" ''

out=$tmp/ok.out
judge "$fixtures/reference" "$out"
[ "$(wc -l <"$stub/called")" -eq "$want" ] || fail "the judge made $(wc -l <"$stub/called") calls for $n lines, not $want" ''
sizes=$(awk '/^<\/RULES>$/ { r = 0; print k; k = 0 } r { k++ } /^<RULES>$/ { r = 1 }' "$stub/prompt" | sort -n | tail -n 1)
[ "$sizes" -le "$judge_batch" ] || fail "a call of the judge got $sizes judge lines, past $judge_batch" ''
ids=$(awk '/^<\/RULES>$/ { r = 0 } r { sub(/:.*/, ""); print } /^<RULES>$/ { r = 1 }' "$stub/prompt" | sort)
[ "$ids" = "$(lines service | cut -d : -f 1 | sort)" ] ||
  fail 'the calls of the judge do not get each judge line of service once' "$(diff <(lines service | cut -d : -f 1 | sort) - <<<"$ids" || true)"
[ "$(grep -o -- '--system-prompt-file [^ ]*' "$stub/args")" = "--system-prompt-file $out/judge-files.txt" ] ||
  fail 'the call of the judge does not get judge-files.txt as its system prompt' "$(cat "$stub/args")"
[ "$(grep -c -x -- '--system-prompt-file' "$stub/all-args")" -eq "$want" ] && [ "$(sort -u "$stub/systems" | wc -l)" -eq 1 ] ||
  fail 'the calls of the judge do not each get the same system prompt' "$(cat "$stub/systems")"
[ "$(awk '/^<\/ALL_RULES>$/ { r = 0 } r { print } /^<ALL_RULES>$/ { r = 1 }' "$stub/system")" = "$(lines service)" ] ||
  fail 'the system prompt of the judge does not hold each judge line of service, as the context of a batch' "$(head -c 400 "$stub/system")"
got=$(verdicts "$out" | cut -d ' ' -f 1 | sort)
[ "$got" = "$(lines service | cut -d : -f 1 | sort)" ] ||
  fail 'judge.json does not hold one verdict for each judge line of service' "$(head -c 400 "$out/judge.json")"
[ "$(jq -s length "$out/judge-call.json")" -eq "$want" ] && [ "$(jq -rs 'map(.total_cost_usd) | add' "$out/judge-call.json")" = "$(awk -v k="$want" 'BEGIN { print k * 0.01 }')" ] ||
  fail 'judge-call.json does not hold the output of each call, with its cost' "$(cat "$out/judge-call.json")"

# stopped <calls>: the judge stopped after <calls> calls, and judge.json holds
# the reply with no list, so verdicts fails.
stopped() {
  if [ "$(wc -l <"$stub/called")" -ne "$1" ] || [ "$(cat "$tmp/bad.out/judge.json")" != '{"claims": []}' ] ||
    verdicts "$tmp/bad.out" >/dev/null; then
    fail "a reply with no verdicts list at call $1 did not stop the judge there, or judge.json does not hold it" "$(cat "$tmp/bad.out/judge.json")"
  fi
}
rm -f "$stub/called" "$stub/prompt"
STUB_JUDGE='{"claims": []}' judge "$fixtures/reference" "$tmp/bad.out"
stopped 1
rm -f "$stub/called" "$stub/prompt"
STUB_JUDGE_BAD=2 judge "$fixtures/reference" "$tmp/bad.out"
stopped 2

echo 'go_conventions_judge_test: ok'
