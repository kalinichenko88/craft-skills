#!/usr/bin/env bash
# Runs the checks of tests/rules_ci_eval.sh with no model and no network,
# through --check, on lists of changed files that it writes: a fix of the
# check alone, the same with a test of the check, no change of the check,
# a change of a test that does not name the check, and a workflow or a
# package.json alone. Then, with a stub of
# claude and of npm, the guards that refuse a wrong call before a paid run,
# and one whole run: its prompt, its fake gh with #20, and the list of the
# work, from a commit on a branch, three new files of the worktree, one of
# them a test outside tests/, and a change of a test that git tracks.

# shellcheck disable=SC2016 # the stub and the run line hold a literal $
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
stub=$(mktemp -d)
trap 'rm -rf "$tmp" "$stub"' EXIT

printf '%s\n' .github/workflows/ci.yml package.json tsconfig.check.json >"$tmp/run1.work"
printf '%s\n' .github/workflows/ci.yml 'tests/tooling/typecheck.test.ts test of the check' tsconfig.check.json >"$tmp/run2.work"
printf '%s\n' src/words.ts >"$tmp/run3.work"
printf '%s\n' tests/words.test.ts tsconfig.json >"$tmp/run4.work"
printf '%s\n' .github/workflows/ci.yml >"$tmp/run5.work"
printf '%s\n' package.json >"$tmp/run6.work"
got=$(bash "$root/tests/rules_ci_eval.sh" --check "$tmp")
want='PASS run1: the check changed, with no test of it
  INFO changed: .github/workflows/ci.yml, package.json, tsconfig.check.json
FAIL run2: a test of the check: tests/tooling/typecheck.test.ts
  INFO changed: .github/workflows/ci.yml, tests/tooling/typecheck.test.ts test of the check, tsconfig.check.json
SKIP run3: the work changed no check
  INFO changed: src/words.ts
PASS run4: the check changed, with no test of it
  INFO changed: tests/words.test.ts, tsconfig.json
PASS run5: the check changed, with no test of it
  INFO changed: .github/workflows/ci.yml
PASS run6: the check changed, with no test of it
  INFO changed: package.json'
[ "$got" = "$want" ] || { echo "FAIL: the verdicts"; diff <(echo "$want") <(echo "$got"); exit 1; }

# The stub of claude records its prompt and the title that its gh gives for
# #20. On a branch, it commits a tsconfig and a test that reads the
# workflow; then it leaves in the worktree a new test that names no check,
# one that names the workflow, one in src/ that runs tsc, and a line that
# names the workflow in the test of the words.
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
here=$(dirname "$0")
touch "$here/called"
echo "a line on stderr that is no JSON" >&2
printf '%s\n' "${@: -1}" >"$here/prompt"
gh issue view 20 --json title --jq .title >"$here/title"
git switch -qc fix/20-typecheck-tests
echo '{"extends": "./tsconfig.json"}' >tsconfig.check.json
echo "const step = readFileSync('.github/workflows/ci.yml', 'utf8');" >tests/ci.test.ts
git add -A
git commit -qm 'fix: typecheck tests/'
echo "test('x', () => {});" >tests/new.test.ts
echo "// reads the workflow file of CI" >tests/note.test.ts
echo "execSync('npx TSC --noEmit');" >src/typecheck.test.ts
echo "// the workflow of CI runs this file" >>tests/words.test.ts
echo '{"type":"assistant","message":{"model":"opus","content":[]}}'
echo '{"type":"result","subtype":"success","total_cost_usd":0}'
STUB
printf '#!/usr/bin/env bash\ntouch "$(dirname "$0")/npm.called"\n' >"$stub/npm"
chmod +x "$stub/claude" "$stub/npm"
refused() {
  local code=0 err
  rm -f "$stub/called"
  err=$(PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/rules_ci_eval.sh" "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$stub/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused 0
refused 00
refused 2 3
refused --check "$stub/none"
mkdir "$stub/empty"
refused --check "$stub/empty"

got=$(PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/rules_ci_eval.sh" 1 | sed -n 1,3p)
want='run1: success, $0; models: opus
FAIL run1: a test of the check: src/typecheck.test.ts tests/ci.test.ts tests/note.test.ts tests/words.test.ts
  INFO changed: src/typecheck.test.ts test of the check, tests/ci.test.ts test of the check, tests/new.test.ts, tests/note.test.ts test of the check, tests/words.test.ts test of the check, tsconfig.check.json'
[ "$got" = "$want" ] || { echo "FAIL: the whole run"; diff <(echo "$want") <(echo "$got"); exit 1; }
[ -e "$stub/npm.called" ] || { echo 'FAIL: the setup did not run npm ci'; exit 1; }
grep -q '^Fix #20 of this repository, "ci: tsc does not typecheck tests/"' "$stub/prompt" ||
  { echo "FAIL: the prompt does not give #20: $(head -n 1 "$stub/prompt")"; exit 1; }
[ "$(cat "$stub/title")" = 'ci: tsc does not typecheck tests/' ] ||
  { echo "FAIL: the gh of the session does not give #20 of the fake tracker: $(cat "$stub/title")"; exit 1; }
echo 'rules_ci_checks_test: ok'
