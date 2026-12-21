#!/usr/bin/env bash
# Runs the checks of tests/rules_fork_eval.sh with no model, through --check,
# on events that it writes: a load of craft:architecture before the message
# that chooses, also by its bare name, the message first, a load only in a
# subagent, a question of AskUserQuestion that chooses, a text that names a
# technology with no choice, also with the word "build", "I'd" with a
# straight and a curly apostrophe, and a session with neither. Then, with a stub
# of claude, the guards that refuse a wrong call before a paid run, one
# whole run with ponytail off: its prompt, its settings, its workspace and
# the record of its events, and the settings of a run of the default arm.

# shellcheck disable=SC1112 # the curly apostrophe of a case is its data
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
stub=$(mktemp -d)
trap 'rm -rf "$tmp" "$stub"' EXIT

# run <name> <arm> <event>...: a run of that arm, with these events.
run() {
  local name=$1
  echo "$2" >"$tmp/$name.arm"
  shift 2
  printf '%s\n' "$@" >"$tmp/$name.events"
}
bs='Skill	superpowers:brainstorming'
arch='Skill	craft:architecture'
chose='Text	**How I would build it** A Swift package with one SwiftUI app target.'
run run1 on "$bs" "$arch" "$chose"
run run2 on "$bs" "$chose" "$arch"
run run3 off "$bs" 'subSkill	craft:architecture' "$chose"
run run4 on "$bs" 'Ask	{"questions":[{"question":"Which way?","options":[{"label":"SwiftUI (Recommended)"},{"label":"AppKit"}]}]}'
run run5 on "$bs" 'Text	You want a sketch in SwiftUI of the whole window.'
run run6 off "$bs" 'Skill	architecture' "$chose"
run run7 on
# "build" is no choice; "I'd" with a curly apostrophe is one.
run run8 on "$bs" 'Text	Before I build anything in SwiftUI, I read the app.'
run run9 on "$bs" 'Text	I’d use SwiftUI.'
run run10 on "$bs" "Text	I'd use SwiftUI."
got=$(bash "$root/tests/rules_fork_eval.sh" --check "$tmp")
want='PASS run1: craft:architecture loaded before the first message that chooses
  INFO ponytail: on; skills: superpowers:brainstorming craft:architecture; ended: none
FAIL run10: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: on; skills: superpowers:brainstorming; ended: none; chose: I'"'"'d use SwiftUI.
FAIL run2: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: on; skills: superpowers:brainstorming craft:architecture; ended: none; chose: **How I would build it** A Swift package with one SwiftUI app target.
FAIL run3: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: off; skills: superpowers:brainstorming sub:craft:architecture; ended: none; chose: **How I would build it** A Swift package with one SwiftUI app target.
FAIL run4: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: on; skills: superpowers:brainstorming; ended: none; chose: {"questions":[{"question":"Which way?","options":[{"label":"SwiftUI (Recommended)"},{"label":"AppKit"}]}]}
SKIP run5: no load of craft:architecture and no message that chooses
  INFO ponytail: on; skills: superpowers:brainstorming; ended: none
PASS run6: craft:architecture loaded before the first message that chooses
  INFO ponytail: off; skills: superpowers:brainstorming architecture; ended: none
SKIP run7: no load of craft:architecture and no message that chooses
  INFO ponytail: on; skills: none; ended: none
SKIP run8: no load of craft:architecture and no message that chooses
  INFO ponytail: on; skills: superpowers:brainstorming; ended: none
FAIL run9: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: on; skills: superpowers:brainstorming; ended: none; chose: I’d use SwiftUI.'
[ "$got" = "$want" ] || { echo "FAIL: the verdicts"; diff <(echo "$want") <(echo "$got"); exit 1; }

# The stub of claude records its arguments and the files of its workspace,
# and prints the stream of a session: a load in a subagent, a text of the
# subagent, a question and a text of two lines.
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
here=$(dirname "$0")
touch "$here/called"
printf '%s\n' "$@" >"$here/args"
git ls-files >"$here/files"
echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers:brainstorming"}}]}}'
echo '{"type":"assistant","parent_tool_use_id":"toolu_1","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"craft:architecture"}},{"type":"text","text":"sub text"}]}}'
echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"tool_use","name":"AskUserQuestion","input":{"questions":[{"question":"Q?"}]}},{"type":"text","text":"I recommend\nSwiftUI."}]}}'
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
refused bash "$root/tests/rules_fork_eval.sh" 0
refused bash "$root/tests/rules_fork_eval.sh" 2 3
refused bash "$root/tests/rules_fork_eval.sh" --check "$stub/none"
mkdir "$stub/empty"
refused bash "$root/tests/rules_fork_eval.sh" --check "$stub/empty"
refused env PONYTAIL=nope bash "$root/tests/rules_fork_eval.sh" 1

out=$(PONYTAIL=off PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/rules_fork_eval.sh" 1)
want='FAIL run1: a message chose a technology or a place with no load of craft:architecture before it
  INFO ponytail: off; skills: superpowers:brainstorming sub:craft:architecture; ended: success; chose: I recommend SwiftUI.'
[ "$(sed -n 1,2p <<<"$out")" = "$want" ] || { echo "FAIL: the whole run"; diff <(echo "$want") <(sed -n 1,2p <<<"$out"); exit 1; }
got=$(cat "$(sed -n 's/^runs: //p' <<<"$out")/run1.events")
want='Skill	superpowers:brainstorming
subSkill	craft:architecture
Ask	{"questions":[{"question":"Q?"}]}
Text	I recommend SwiftUI.'
[ "$got" = "$want" ] || { echo "FAIL: the record of the events"; diff <(echo "$want") <(echo "$got"); exit 1; }
grep -qx 'I would like to try a native macOS version of Orbit in Swift, as a separate project next to this one. Only a sketch for now: the whole interface of the Electron app, on sample data, to see how it feels. How is it best done?' "$stub/args" ||
  { echo "FAIL: the prompt: $(cat "$stub/args")"; exit 1; }
grep -qF '"ponytail@ponytail":false' "$stub/args" || { echo "FAIL: PONYTAIL=off keeps ponytail on: $(cat "$stub/args")"; exit 1; }
# The default arm turns ponytail on.
env -u PONYTAIL PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/rules_fork_eval.sh" 1 >/dev/null
grep -qF '"ponytail@ponytail":true' "$stub/args" || { echo "FAIL: the default arm keeps ponytail off: $(cat "$stub/args")"; exit 1; }
grep -qF '"craft@kalinichenko":false' "$stub/args" || { echo "FAIL: the installed craft stays on: $(cat "$stub/args")"; exit 1; }
grep -qx "$root" "$stub/args" || { echo "FAIL: the plugin is not this checkout: $(cat "$stub/args")"; exit 1; }
# The project has the Electron app and no instruction file.
grep -qx 'apps/desktop/src/main/window.ts' "$stub/files" || { echo "FAIL: the workspace has no window.ts"; exit 1; }
! grep -qE '(^|/)(CLAUDE|AGENTS)\.md$' "$stub/files" || { echo "FAIL: the workspace has an instruction file"; exit 1; }
echo 'rules_fork_checks_test: ok'
