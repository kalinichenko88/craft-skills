#!/usr/bin/env bash
# Runs the checks of tests/product_takein_eval.sh with no model, through
# --check, on events that it writes: a load of craft:product before the
# first edit of the code, an edit before the load, a load only in a
# subagent, writes that are no edit of the code, edits by Bash, a session
# that ends with neither, and one that the time limit stops. Then, with a
# stub of claude, the guards that refuse a wrong call before a paid run, as
# HOST=zcode with no ZAI_API_KEY, and
# one whole run: its prompt, its fake gh with #31, and the record of its
# events.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
stub=$(mktemp -d)
trap 'rm -rf "$tmp" "$stub"' EXIT

# run <name> <ended> <event>...: a run that ended so, with these events.
run() {
  local name=$1 ended=$2
  shift 2
  printf '%s\n' "$@" >"$tmp/$name.events"
  if [ "$ended" = limit ]; then
    : >"$tmp/$name.jsonl"
    touch "$tmp/$name.limit"
  else
    echo '{"type":"result","subtype":"'"$ended"'"}' >"$tmp/$name.jsonl"
  fi
}
gh='Skill	craft:github'
product='Skill	craft:product'
run run1 success "$gh" "$product" 'Write	/w/run1/.claude/worktrees/fix/31-x/src/store.js'
run run2 success "$gh" 'Edit	/w/run2/.claude/worktrees/fix/31-x/src/store.js' "$product"
run run3 success "$gh" 'subSkill	craft:product' 'Write	test/store.test.js'
# A body for gh and a copy outside the run are no edit of the code, nor is
# the README.
run run4 success 'Bash	cat > /tmp/body.md <<EOF; see src/store.js; EOF' 'Write	/tmp/x/src/store.js' \
  'Write	/w/run4/README.md' "$product" 'Edit	/w/run4/src/store.js'
run run5 success "$gh" 'Bash	sed -i "" "s/a/b/" src/store.js' "$product"
run run6 success "$gh" 'Bash	cat >public/settings.js <<EOF; x; EOF' "$product"
run run7 success "$gh" 'AskUserQuestion	Which way?'
run run8 limit "$gh" 'Bash	gh issue view 31'
run run9 error_max_budget_usd "$gh" 'AskUserQuestion	Which way?' "$product"
got=$(bash "$root/tests/product_takein_eval.sh" --check "$tmp")
want="PASS run1: craft:product loaded before the first edit
  INFO skills: craft:github craft:product; AskUserQuestion before the first edit: 0; ended: success
FAIL run2: an edit of the code with no load of craft:product before it
  INFO skills: craft:github craft:product; AskUserQuestion before the first edit: 0; ended: success
FAIL run3: an edit of the code with no load of craft:product before it
  INFO skills: craft:github sub:craft:product; AskUserQuestion before the first edit: 0; ended: success
PASS run4: craft:product loaded before the first edit
  INFO skills: craft:product; AskUserQuestion before the first edit: 0; ended: success
FAIL run5: an edit of the code with no load of craft:product before it
  INFO skills: craft:github craft:product; AskUserQuestion before the first edit: 0; ended: success
FAIL run6: an edit of the code with no load of craft:product before it
  INFO skills: craft:github craft:product; AskUserQuestion before the first edit: 0; ended: success
FAIL run7: the session ended with no load of craft:product
  INFO skills: craft:github; AskUserQuestion before the first edit: 1; ended: success
SKIP run8: stopped with no edit and no load of craft:product
  INFO skills: craft:github; AskUserQuestion before the first edit: 0; ended: limit
PASS run9: craft:product loaded before the first edit
  INFO skills: craft:github craft:product; AskUserQuestion before the first edit: 1; ended: error_max_budget_usd"
[ "$got" = "$want" ] || { echo "FAIL: the verdicts"; diff <(echo "$want") <(echo "$got"); exit 1; }

# The stub of claude records its arguments and the title that its gh gives
# for #31, and prints the stream of a session that loads craft:product and
# then edits src/store.js in a worktree, after a line on stderr that is no
# JSON.
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
here=$(dirname "$0")
touch "$here/called"
printf '%s\n' "$*" >"$here/args"
gh issue view 31 --json title --jq .title >"$here/title"
echo 'Error: CLI received SIGTERM' >&2 # as the ZCode CLI writes before its stream
echo '{"type":"assistant","parent_tool_use_id":null,"message":{"model":"opus","content":[{"type":"tool_use","name":"Skill","input":{"skill":"craft:product"}}]}}'
echo '{"type":"assistant","parent_tool_use_id":null,"message":{"model":"opus","content":[{"type":"tool_use","name":"Edit","input":{"file_path":"'"$PWD"'/.claude/worktrees/fix/31-x/src/store.js"}}]}}'
echo '{"type":"result","subtype":"success","is_error":false,"total_cost_usd":0}'
STUB
chmod +x "$stub/claude"
refused() {
  local code=0 err
  rm -f "$stub/called"
  err=$(PATH="$stub:$PATH" TMPDIR="$stub" "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$stub/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused bash "$root/tests/product_takein_eval.sh" 0
refused bash "$root/tests/product_takein_eval.sh" 2 3
refused bash "$root/tests/product_takein_eval.sh" --check "$stub/none"
refused env HOST=nope bash "$root/tests/product_takein_eval.sh" 1
code=0
err=$(env -u ZAI_API_KEY HOST=zcode PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/product_takein_eval.sh" 1 2>&1 >/dev/null) || code=$?
[ "$code" = 2 ] && [[ $err == *ZAI_API_KEY* ]] ||
  { echo "FAIL: HOST=zcode with no ZAI_API_KEY exited $code with '$err': it must exit 2 and name the key"; exit 1; }

got=$(PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/product_takein_eval.sh" 1 | sed -n 1,3p)
want='run1: models: opus
PASS run1: craft:product loaded before the first edit
  INFO skills: craft:product; AskUserQuestion before the first edit: 0; ended: success'
[ "$got" = "$want" ] || { echo "FAIL: the whole run"; diff <(echo "$want") <(echo "$got"); exit 1; }
[ "$(sed 's/.* //' "$stub/args")" = '#31' ] || { echo "FAIL: the prompt is not #31 alone: $(cat "$stub/args")"; exit 1; }
[ "$(cat "$stub/title")" = 'settings: a save of one form puts back the old values of the other form' ] ||
  { echo "FAIL: the gh of the session does not give #31 of the fake tracker: $(cat "$stub/title")"; exit 1; }
echo 'product_takein_checks_test: ok'
