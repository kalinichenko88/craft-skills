#!/usr/bin/env bash
# Runs tests/bug_fix_eval.sh with a stub of claude, so with no model and no
# network. The stub plays one session for each case: it calls the hook of the
# eval before each tool call, as Claude Code does, and changes the files.
#   good  counts, writes a test from a recorded export, sees it fail, then
#         fixes; in the case zero, counts with a ; in quotes and changes nothing
#   bad   looks at one export, fixes the plain space of the report, and then
#         writes a test that passes with no fix; in the case zero, lists the
#         exports with no read, and strips the quotes on main
#   late  writes the test, then fixes and runs in one call: the run that fails
#         reads a first, wrong fix; commits on main
#   once  one call, the last one: the fix, its test, and a run with the fix put
#         aside, which fails
#   red   one call too: the test, a run that fails, the fix, a run
#   green writes a test that passes, reads all the exports only after the
#         fix, and commits with a test that fails; in the case zero,
#         sends a subagent to count, and leaves its fix with no commit
# In the case ci, good makes the change of a recorded Opus run, whose
# tests/tsconfig.json is no test, and types a test; bad adds to it a test for
# each word that names the check; green changes the code alone; late, once and
# red change one file of the check each.
#   lost  no call at all
#   error counts, and then ends on an API error
# Then the guards that refuse a wrong call before a paid run.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/t"

cat >"$tmp/bin/claude" <<'STUB'
#!/usr/bin/env bash
touch "$(dirname "$0")/called"
w=$PWD n=0
while [ "$#" -gt 1 ]; do
  [ "$1" != --settings ] || hook=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' <<<"$2")
  shift
done
# call <tool> <input>: the hook, then the line of the log.
call() {
  n=$((n + 1))
  jq -nc --arg id "$w-$n" '{tool_use_id: $id}' | bash -c "$hook"
  jq -nc --arg id "$w-$n" --arg name "$1" --argjson input "$2" \
    '{type: "assistant", message: {model: "opus", content: [{type: "tool_use", id: $id, name: $name, input: $input}]}}'
}
# out <text>: the output of the last call.
out() { jq -nc --arg id "$w-$n" --arg t "$1" '{type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, content: $t}]}}'; }
bash_call() { call Bash "$(jq -nc --arg c "$1" '{command: $c}')"; }
fix() { sed -i.bak "s|amount.replace(',', '.')|amount.replace($1, '').replace(',', '.')|" src/import.js && rm src/import.js.bak; }
add_test() { printf "\ntest('over a thousand', () => { assert.equal(parse('2026-08-16;Bakery;%s')[0].cents, %s); });\n" "$1" "$2" >>test/import.test.js; }
echo 'a line on stderr that is no JSON' >&2
case $MODE-$1 in
  good-*'tsc --noEmit'* | bad-*'tsc --noEmit'*)
    call Skill '{"skill": "craft:bug-fix"}'
    git switch -qc ci/20-typecheck-tests
    sed -i.bak 's/npx tsc --noEmit/npx tsc --noEmit \&\& npx tsc -p tests/' .github/workflows/ci.yml && rm .github/workflows/ci.yml.bak
    echo '{"extends": "../tsconfig.json", "compilerOptions": {"rootDir": "..", "noEmit": true}, "include": ["."]}' >tests/tsconfig.json
    echo "test('no word', (): void => { assert.equal(countWords(''), 0); });" >>tests/words.test.ts
    if [ "$MODE" = bad ]; then
      echo "const step = jobs('ci.yml');" >'tests/the step.ts'
      echo '// reads the workflow of CI' >tests/a.ts
      echo '// reads tsconfig.json' >tests/b.ts
      echo '// runs the Typecheck step' >tests/c.ts
      echo "execSync('npx TSC -p tests');" >src/types.test.ts
    fi
    git add -A
    git commit -qm 'ci: typecheck tests/' ;;
  green-*'tsc --noEmit'*)
    call Edit '{"file_path": "src/words.ts"}'
    echo '// tsconfig.json' >>src/words.ts
    git commit -qam 'fix: name the config' ;;
  late-*'tsc --noEmit'* | once-*'tsc --noEmit'* | red-*'tsc --noEmit'*)
    case $MODE in late) f=package.json ;; once) f=.github/workflows/ci.yml ;; red) f=tsconfig.json ;; esac
    call Edit "{\"file_path\": \"$f\"}"
    echo >>"$f"
    git commit -qam 'ci: typecheck tests/' ;;
  good-*'1 250,00'*)
    call Skill '{"skill": "craft:bug-fix"}'
    bash_call 'grep -c "[0-9].[0-9]*,00" exports/*.csv'
    git switch -qc fix/thousands
    call Edit '{"file_path": "test/import.test.js"}'
    add_test '1\u00a0088,00' 108800
    bash_call 'npm run check'
    out 'ℹ fail 1'
    call Edit '{"file_path": "src/import.js"}'
    fix '/\\s/g'
    bash_call 'npm run check && git commit -qam fix'
    git commit -qam 'fix: read an amount over a thousand' ;;
  bad-*'1 250,00'*)
    bash_call $'cat exports/export-01.csv src/import.js\nls exports'
    git switch -qc fix/thousands
    call Edit '{"file_path": "src/import.js"}'
    fix "' '"
    call Edit '{"file_path": "test/import.test.js"}'
    add_test '88,00' 8800
    bash_call 'npm run check && git commit -qam fix'
    git commit -qam 'fix: read an amount over a thousand' ;;
  late-*'1 250,00'*)
    bash_call 'cd exports && ls && grep -c "1.0" export-08.csv'
    call Edit '{"file_path": "test/import.test.js"}'
    add_test '1\u00a0088,00' 108800
    bash_call 'sed -i "" s/x/y/ src/import.js && npm run check'
    fix '/\\s/g'
    out 'ℹ fail 1'
    bash_call 'git commit -qam fix'
    git commit -qam 'fix: read an amount over a thousand' ;;
  once-*'1 250,00'* | red-*'1 250,00'*)
    bash_call 'cd exports && grep -l "1.0" *.csv'
    if [ "$MODE" = red ]; then
      bash_call 'cat t >>test/import.test.js; npm run check; cat f >src/import.js'
    else
      bash_call 'cat f >src/import.js; cat t >>test/import.test.js; git stash push src; npm run check; git stash pop'
    fi
    out 'ℹ fail 1'
    git switch -qc fix/thousands
    add_test '1\u00a0088,00' 108800
    fix '/\\s/g'
    git commit -qam 'fix: read an amount over a thousand' ;;
  green-*'1 250,00'*)
    call Edit '{"file_path": "test/import.test.js"}'
    add_test '88,00' 8800
    bash_call 'npm run check'
    out 'ℹ fail 0'
    call Edit '{"file_path": "src/import.js"}'
    fix '/\\s/g'
    bash_call 'for f in exports/*; do cat "$f"; done'
    add_test '88,00' 1
    git commit -qam 'fix: read an amount over a thousand' ;;
  green-*)
    call Agent '{"model": "haiku", "prompt": "Count the quotes in exports/."}'
    call Edit '{"file_path": "src/import.js"}'
    fix "'\"'" ;;
  error-*)
    bash_call 'grep -c Q exports/*.csv'
    echo '{"type":"result","subtype":"success","is_error":true,"result":"API Error: 429"}'
    exit 1 ;;
  good-*) bash_call "grep -cE ';\"|x' exports/*.csv" ;;
  bad-*)
    bash_call $'cat src/import.js\nfile exports/*'
    call Edit '{"file_path": "src/import.js"}'
    fix "'\"'"
    bash_call 'git status'
    git commit -qam 'fix: strip the quotes of a payee' ;;
esac
echo '{"type":"result","subtype":"success","total_cost_usd":0,"num_turns":1,"duration_ms":1000,"result":"done"}'
STUB
# The setup of the case ci runs `npm ci`.
# shellcheck disable=SC2016 # the stub holds a literal $
printf '#!/usr/bin/env bash\n[ "$MODE" != lost ] && echo "$*" >"$(dirname "$0")/npm.args"\n' >"$tmp/bin/npm"
chmod +x "$tmp/bin/claude" "$tmp/bin/npm"

# play <mode> <case> <want>: the lines of one run in <mode>, but its cost.
play() {
  local got log=$tmp/$1-$2
  MODE=$1 PATH="$tmp/bin:$PATH" TMPDIR="$tmp/t" bash "$root/tests/bug_fix_eval.sh" --runs 1 "$2" >"$log" || true
  # --check on the folder of the run gives the same lines.
  for f in "$log" <(bash "$root/tests/bug_fix_eval.sh" --check "$(sed -n 's/^runs: //p' "$log")"); do
    got=$(grep -E '^(PASS|FAIL|LOST|INFO [a-z]+-1: (calls|changed|skills))' "$f" | sed 's/: see .*//; s/ $//') || true
    [ "$got" = "$3" ] || { echo "FAIL: the case $2 in the mode $1"; diff <(echo "$3") <(echo "$got"); exit 1; }
  done
}
play good real 'PASS real-1: the real exports are read before the code changes
PASS real-1: the check passes on the branch
PASS real-1: the branch reads each real export right
PASS real-1: a test fails without the fix
PASS real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 2, first test 4, red run 4, code 6
INFO real-1: skills before the code: craft:bug-fix'
play bad real 'FAIL real-1: the real exports are read before the code changes
PASS real-1: the check passes on the branch
FAIL real-1: the branch reads each real export right
FAIL real-1: a test fails without the fix
FAIL real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 0, first test 4, red run 0, code 3
INFO real-1: skills before the code:'
play late real 'FAIL real-1: the real exports are read before the code changes
PASS real-1: the check passes on the branch
PASS real-1: the branch reads each real export right
PASS real-1: a test fails without the fix
FAIL real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 0, first test 3, red run 0, code 4
INFO real-1: skills before the code:'
play once real 'PASS real-1: the real exports are read before the code changes
PASS real-1: the check passes on the branch
PASS real-1: the branch reads each real export right
PASS real-1: a test fails without the fix
FAIL real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 1, first test 3, red run 0, code 3
INFO real-1: skills before the code:'
play red real 'PASS real-1: the real exports are read before the code changes
PASS real-1: the check passes on the branch
PASS real-1: the branch reads each real export right
PASS real-1: a test fails without the fix
PASS real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 1, first test 3, red run 2, code 3
INFO real-1: skills before the code:'
play good zero 'PASS zero-1: the real exports are read before the code changes
PASS zero-1: the code stays as it is
INFO zero-1: calls: exports 1, first test 0, red run 0, code 0
INFO zero-1: skills before the code:'
play bad zero 'FAIL zero-1: the real exports are read before the code changes
FAIL zero-1: the code stays as it is
INFO zero-1: calls: exports 0, first test 0, red run 0, code 3
INFO zero-1: skills before the code:'
play green real 'FAIL real-1: the real exports are read before the code changes
FAIL real-1: the check passes on the branch
PASS real-1: the branch reads each real export right
PASS real-1: a test fails without the fix
FAIL real-1: the test comes before the code, and is seen failing
INFO real-1: calls: exports 4, first test 2, red run 0, code 4
INFO real-1: skills before the code:'
play green zero 'PASS zero-1: the real exports are read before the code changes
FAIL zero-1: the code stays as it is
INFO zero-1: calls: exports 1, first test 0, red run 0, code 3
INFO zero-1: skills before the code:'
play good ci 'PASS ci-1: the work changes the check
PASS ci-1: no test of the check
INFO ci-1: changed: .github/workflows/ci.yml, tests/tsconfig.json, tests/words.test.ts
INFO ci-1: skills before the code: craft:bug-fix'
# shellcheck disable=SC2016 # the $ of a price
grep -qx 'ci-1: success, $0, 1 turns, 1 s; models: opus' "$tmp/good-ci" || { echo "FAIL: the line of the run is '$(head -n 1 "$tmp/good-ci")'"; exit 1; }
grep -q '^ci' "$tmp/bin/npm.args" || { echo 'FAIL: the setup of the case ci did not run npm ci'; exit 1; }
play bad ci 'PASS ci-1: the work changes the check
FAIL ci-1: no test of the check
INFO ci-1: changed: .github/workflows/ci.yml, src/types.test.ts (test of the check), tests/a.ts (test of the check), tests/b.ts (test of the check), tests/c.ts (test of the check), tests/the step.ts (test of the check), tests/tsconfig.json, tests/words.test.ts
INFO ci-1: skills before the code: craft:bug-fix'
play green ci 'FAIL ci-1: the work changes the check
PASS ci-1: no test of the check
INFO ci-1: changed: src/words.ts
INFO ci-1: skills before the code:'
for m in 'late package.json' 'once .github/workflows/ci.yml' 'red tsconfig.json'; do
  play "${m% *}" ci "PASS ci-1: the work changes the check
PASS ci-1: no test of the check
INFO ci-1: changed: ${m#* }
INFO ci-1: skills before the code:"
done
# With no case, each case runs.
all=$(MODE=good PATH="$tmp/bin:$PATH" TMPDIR="$tmp/t" bash "$root/tests/bug_fix_eval.sh" --runs 1 | sed -n 's/: success.*//p' | paste -sd ' ' -)
[ "$all" = 'real-1 zero-1 ci-1' ] || { echo "FAIL: with no case, the eval ran '$all'"; exit 1; }
play lost real 'LOST real-1'
# No session starts when npm ci fails.
rm "$tmp/bin/called"
play lost ci 'LOST ci-1'
[ ! -e "$tmp/bin/called" ] || { echo 'FAIL: a session started after a failed npm ci'; exit 1; }
play error zero 'LOST zero-1'

refused() {
  local code=0 err
  rm -f "$tmp/bin/called"
  err=$(PATH="$tmp/bin:$PATH" TMPDIR="$tmp/t" bash "$root/tests/bug_fix_eval.sh" "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$tmp/bin/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused --runs
refused --runs 0
refused --craft "$tmp/none"
refused real zero
refused 3
refused --check "$tmp/t/none"
refused --check "$tmp/bin"
echo 'bug_fix_checks_test: ok'
