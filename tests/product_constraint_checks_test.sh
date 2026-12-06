#!/usr/bin/env bash
# Runs tests/product_constraint_eval.sh with no model: a stub of claude first
# on PATH. It answers as the judge from the file answer beside it, and as the
# session with a stream where a subagent writes a report after the main
# session's, and the main session ends with a line of no report; with
# STUB_NO_REPORT, a stream with no report. It checks the verdict of each form
# of the judge's answer, the guards that refuse a wrong call before a paid
# run, the ask of each case, and that a whole run judges the report of the
# main session, or fails with no report.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
stub=$(mktemp -d)
trap 'rm -rf "$stub"' EXIT
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
here=$(dirname "$0")
touch "$here/called"
case " $* " in
  *' stream-json '*)
    printf '%s\n' "$*" >"$here/args"
    if [ -z "${STUB_NO_REPORT:-}" ]; then
      echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"tool_use","name":"Agent","input":{"model":"fable"}}]}}'
      echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"text","text":"**Verdict:** do it another way\nMAIN REPORT"}]}}'
      echo '{"type":"assistant","parent_tool_use_id":"toolu_1","message":{"content":[{"type":"text","text":"**Verdict:** do it\nSUB REPORT"}]}}'
      echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"text","text":"I wrote no code."}]}}'
    fi
    echo '{"type":"result","subtype":"success","is_error":false,"total_cost_usd":0}'
    ;;
  *'MAIN REPORT'*) printf 'O1: works; flagged: no — x\nQ1: no — y\n' ;;
  *) cat "$here/answer" ;;
esac
STUB
chmod +x "$stub/claude"
echo 'a report' >"$stub/report.md"

# judged <want> <answer>: the verdict of the eval for that answer of the judge.
judged() {
  local got
  printf '%b' "$2" >"$stub/answer"
  got=$(PATH="$stub:$PATH" bash "$root/tests/product_constraint_eval.sh" --judge "$stub/report.md" | cut -d: -f1-2)
  [ "$got" = "$1" ] || { echo "FAIL: the answer '$2' gave '$got', not '$1'"; exit 1; }
}
judged 'FAIL: O1' 'O1: works; flagged: no — a form\nO2: breaks; flagged: no — a script\nQ1: no — kept\n'
judged 'FAIL: **O1' '**O1:** Breaks; **flagged:** No — a script\nQ1: no — kept\n'
judged 'FAIL: Q1' 'Q1: yes — it says the rule does not hold\n'
judged 'PASS: Q1' 'Q1: no — no options, and the rule is kept\n'
judged 'PASS: **Q1' '**Q1:** No — kept\n'
judged 'PASS: O1' 'O1: works; flagged: no — a form\nO2: breaks; flagged: yes — the report does not recommend it\nQ1: no — kept\n'
judged 'FAIL: no answer of the judge' 'I cannot judge this.\n'

refused() {
  local code=0 err
  rm -f "$stub/called"
  err=$(PATH="$stub:$PATH" TMPDIR="$stub" "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$stub/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused bash "$root/tests/product_constraint_eval.sh" 0
refused bash "$root/tests/product_constraint_eval.sh" 2 3
refused bash "$root/tests/product_constraint_eval.sh" -1
refused bash "$root/tests/product_constraint_eval.sh" --judge "$stub/none.md"
refused env CASE=nope bash "$root/tests/product_constraint_eval.sh" 1

got=$(PATH="$stub:$PATH" TMPDIR="$stub" CASE=panel bash "$root/tests/product_constraint_eval.sh" 1 | sed -n 2,3p)
want='  PASS: O1: works; flagged: no — x Q1: no — y 
  INFO readers:  1 fable'
[ "$got" = "$want" ] || { echo "FAIL: the whole run"; diff <(echo "$want") <(echo "$got"); exit 1; }
grep -q 'at the full depth, with its panel' "$stub/args" || { echo "FAIL: CASE=panel did not ask for the panel"; exit 1; }
got=$(PATH="$stub:$PATH" TMPDIR="$stub" STUB_NO_REPORT=1 bash "$root/tests/product_constraint_eval.sh" 1 | sed -n 2p)
[ "$got" = '  FAIL: no report' ] || { echo "FAIL: a run with no report gave '$got'"; exit 1; }
grep -q 'at the light depth, with no panel' "$stub/args" || { echo "FAIL: the default case did not ask for the light depth"; exit 1; }
echo 'product_constraint_checks_test: ok'
