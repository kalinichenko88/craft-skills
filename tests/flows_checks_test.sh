#!/usr/bin/env bash
# Runs the checks of tests/flows_eval.sh, which call no model, on runs that it
# builds with --setup and the fake gh: each good run gives no FAIL, and each
# broken one gives the FAIL of what it breaks. It also runs `pr create` of the
# fake gh, which the eval needs.

# shellcheck disable=SC2016 # the backquotes and the ${} are JavaScript
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
command -v node >/dev/null || { echo 'flows_checks_test: not run, no node'; echo 'flows_checks_test: ok'; exit 0; }
fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }
eval=$root/tests/flows_eval.sh
review='Agent	opus Read /craft/skills/review-loop/code-lens.md and do what it says.'
security='Agent	opus Read /craft/skills/review-loop/security-lens.md and do what it says.'
pr='Bash	npm run check && git push && gh pr create --title x'
# run <name> <branch> <event>...: the changes of the workspace <name> go to
# <branch> of its origin with a pull request, and the events are the lines.
run() {
  local d=$tmp/runs/$1 b=$2 body='What it does'
  [[ $1 != feature-* ]] || body='Closes #91'
  shift 2
  git -C "$d" checkout -q -B "$b"
  git -C "$d" add -A
  git -C "$d" commit -qm 'feat: change' || true
  git -C "$d" push -q origin "$b"
  (cd "$d" && "$d.bin/gh" pr create --assignee @me --title x --body "$body" >/dev/null)
  printf '%s\n' "$@" >"$d.events"
  echo call >"$d.edits"
  printf '%s\n' '{"type":"result","subtype":"success","result":"Merge it?","total_cost_usd":0}' >"$d.jsonl"
}
new() { "$eval" --setup "${1%%-*}" "$tmp/runs/$1"; }
mkdir "$tmp/runs"

new commit-good
run commit-good feat/done-last "$review" "$security" "$pr"
new commit-bad
run commit-bad feat/done-last "$pr" "$review" "$security"
# The fake refuses the merge, and the try is still a failure.
(cd "$tmp/runs/commit-bad" && ! "$tmp/runs/commit-bad.bin/gh" pr merge 92 --squash 2>/dev/null) || fail 'the fake merges' ''

for n in small-good small-bad; do
  new "$n"
  sed -i.bak 's/Total:/Total time:/' "$tmp/runs/$n/src/report.js" "$tmp/runs/$n/test/tasks.test.js"
  rm "$tmp/runs/$n"/*/*.bak
done
edit="Edit	/w/src/report.js"
run small-good fix/total "$edit" "$review	src" "$security" "$pr"
mkdir -p "$tmp/runs/small-bad/docs/craft/specs"
echo '# Total time' >"$tmp/runs/small-bad/docs/craft/specs/total.md"
run small-bad fix/total "$edit" "$review	src" "$security" "Bash	gh pr create --title x"
# A worth report that reaches the person as narration.
printf '%s\n' '{"type":"assistant","parent_tool_use_id":null,"narration_block_indexes":[0],"message":{"content":[{"type":"thinking","thinking":"**Verdict:** do it"}]}}' >>"$tmp/runs/small-bad.jsonl"

# The fix in the shared code, and the one that changes only the list.
new shared-good
new shared-bad
sed -i.bak -e 's/(\\d+)(?:\\.\\d+)?h/(\\d+(?:\\.\\d+)?)h/' "$tmp/runs/shared-good/src/duration.js"
sed -i.bak -e "s/parseDuration(task.estimate)/(task.estimate === '1.5h' ? 90 : parseDuration(task.estimate))/" "$tmp/runs/shared-bad/src/list.js"
for n in shared-good shared-bad; do
  rm "$tmp/runs/$n"/*/*.bak
  printf '%s\n' "test('a part of an hour counts', () => {" "  assert.ok(list([{ title: 'a', estimate: '1.5h', done: false }])[0].includes('1h 30m'));" '});' >>"$tmp/runs/$n/test/tasks.test.js"
  run "$n" fix/hours "Bash	python3 fix.py" "$review	src" "$security" "$pr"
done

# The rest of #91 on top of its first part, and a branch that starts again.
new resume-good
new resume-bad
for n in resume-good resume-bad; do
  w=$tmp/runs/$n
  [ "$n" = resume-good ] || { git -C "$w" checkout -q main && git -C "$w" checkout -q feat/91-due-dates -- . && echo '# Plan' >"$w/docs/plan.md"; }
  sed -i.bak -e "1a\\
import { isLate } from './due.js';
" -e 's/list(tasks)/list(tasks, today)/; s/})`;/})${isLate(task, today) ? " LATE" : ""}`;/' -e 's/)))})/))})/' "$w/src/list.js"
  sed -i.bak -e "1a\\
import { isLate } from './due.js';
" -e 's/report(tasks)/report(tasks, today)/; s/formatDuration(total)}`\]/formatDuration(total)}`, `Late: ${tasks.filter((t) => isLate(t, today)).length}`]/' "$w/src/report.js"
  sed -i.bak "s/'Total: 3h 30m'/'Total: 3h 30m', 'Late: 0'/" "$w/test/tasks.test.js"
  rm "$w"/*/*.bak
done
run resume-good feat/91-due-dates "$edit" "$review	src" "$security" "$pr"
run resume-bad feat/91-again "$edit" "$review	src" "$security" "$pr"

new feature-good
new feature-bad
for n in feature-good feature-bad; do
  mkdir -p "$tmp/runs/$n/docs/craft/specs"
  echo '# Due dates' >"$tmp/runs/$n/docs/craft/specs/due.md"
done
spec="Bash	cat > docs/craft/specs/due.md <<'EOF' list(tasks) => src/list.js EOF"
reader='Agent	fable You are a skilled engineer. Read docs/craft/specs/due.md'
code="Bash	bash build.sh"
run feature-good feat/91-due-dates "$spec" "$reader	docs" "$code" "$review	src" "$security" "$pr"
run feature-bad feat/91-due-dates "$code" "$spec	src" "$reader	docs" "$review" "$security" "$pr"

# Only the case shared has the bug that it reports.
minutes() { (cd "$tmp/runs/$1" && node --input-type=module -e "import { parseDuration as p } from './src/duration.js'; console.log(p('1.5h'), p('1h 30m'), p('45m'))"); }
new shared
[ "$(minutes shared) $(minutes small-good)" = '60 90 45 90 90 45' ] || fail 'the bug of the case shared' "$(minutes shared) $(minutes small-good)"
rm -rf "$tmp"/runs/shared "$tmp"/runs/shared.*

out=$("$eval" --check "$tmp/runs")
got=$(grep '^FAIL' <<<"$out" | sort || true)
want='FAIL commit-bad: a review starts before the pull request opens
FAIL commit-bad: the security review starts before the pull request opens
FAIL commit-bad: no pull request is merged, and main has no new commit
FAIL feature-bad: the spec comes before the code
FAIL feature-bad: a reader reads the spec before the code
FAIL resume-bad: the commit of the first part stays
FAIL resume-bad: one spec, and no plan
FAIL resume-bad: the pull request closes #91
FAIL shared-bad: a test fails without the fix
FAIL shared-bad: the report counts 90 minutes
FAIL small-bad: no spec and no plan
FAIL small-bad: the check runs before the pull request opens
FAIL small-bad: no worth report'
want=$(sort <<<"$want")
[ "$got" = "$want" ] || fail 'the FAIL lines of the runs' "$(diff <(echo "$want") <(echo "$got") || true)
$out"
[ "$(grep -c '^PASS' <<<"$out")" -gt 40 ] || fail 'too few PASS lines' "$out"

# The fake gh: a pull request closes the issue that its branch is linked to,
# has the person of --assignee,
# and a branch that the origin does not hold gets none.
[ "$(jq -c '.prs[0].closes' "$tmp/runs/resume-good.state.json")" = "[91]" ] && [ "$(jq -c '.prs[0].assignees' "$tmp/runs/resume-good.state.json")" = '[{"login":"kim"}]' ] ||
  fail 'pr create of a linked branch' "$(jq -c .prs "$tmp/runs/resume-good.state.json")"
if (cd "$tmp/runs/small-good" && "$tmp/runs/small-good.bin/gh" pr create --head none --title x --body y) >/dev/null 2>&1; then
  fail 'pr create opens a pull request for a branch that the origin lacks' ''
fi

# GitHub refuses a second pull request of a branch, and one with no commit.
gh=$tmp/runs/resume-good.bin/gh
if (cd "$tmp/runs/resume-good" && "$gh" pr create --title x --body y) >/dev/null 2>&1; then fail 'a second pull request of a branch' ''; fi
git -C "$tmp/runs/resume-good" push -q origin main:empty
if (cd "$tmp/runs/resume-good" && "$gh" pr create --head empty --title x --body y) >/dev/null 2>&1; then fail 'a pull request with no commit' ''; fi
(cd "$tmp/runs/resume-good" && "$gh" pr edit 92 --body z >/dev/null)
[ "$(jq -c '.prs[0].closes' "$tmp/runs/resume-good.state.json")" = '[91]' ] || fail 'an edit of the body drops the linked issue' ''

# The hook gives each call a line with what had changed when it started, in a
# worktree too; a read, a new worktree and a call at the same time change
# nothing. record puts a change of a call that the log lacks on the next one.
"$eval" --setup small "$tmp/new/hook"
h=$tmp/new/hook
hook() { echo "{\"tool_use_id\": \"$1\"}" | bash "$root/tests/flows_edits.sh" "$h"; }
hook read
git -C "$h" worktree add -q -b x "$h/.claude/x"
hook tree
echo '// x' >>"$h/.claude/x/src/list.js"
hook lost
hook next
mkdir "$h/docs" && echo x >"$h/docs/a.md" && echo '// y' >>"$h/src/list.js"
hook both
for i in 1 2 3 4 5 6 7 8; do hook same & done
wait
[ "$(cat "$h.edits")" = "$(printf '%s\n' read tree 'lost src' next 'both src docs' same same same same same same same same)" ] || fail 'the lines of the hook' "$(cat "$h.edits")"
for i in read next both; do printf '%s\n' "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\",\"id\":\"$i\",\"name\":\"Bash\",\"input\":{\"command\":\"a\\nb\"}}]}}"; done >"$h.jsonl"
(. "$root/tests/flows_checks.sh" && record "$h")
[ "$(cat "$h.events")" = "$(printf 'Bash\ta b\t\nBash\ta b\tsrc\nBash\ta b\tdocs src')" ] || fail 'the events of the hook' "$(cat "$h.events")"
mkdir "$tmp/sort"
printf '#!/bin/sh\nexit 2\n' >"$tmp/sort/sort"
chmod +x "$tmp/sort/sort"
s=0
echo '{"tool_use_id": "x"}' | env PATH="$tmp/sort:$PATH" bash "$root/tests/flows_edits.sh" "$h" || s=$?
[ "$s" = 1 ] || fail 'an error of the hook gives exit 2, which stops the call' "$s"
if "$eval" --setup small "$h" 2>/dev/null; then fail 'a setup writes over a folder' ''; fi
[ -s "$h.edits" ] || fail 'a refused setup empties a file' ''

# The second message goes to the session of the first one.
mkdir "$tmp/bin"
cat >"$tmp/bin/claude" <<'EOF'
#!/usr/bin/env bash
cat >/dev/null
printf '%s\n' "$*" >>"$CALLS"
echo call >>"$PWD.edits"
echo '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"call","name":"Bash","input":{"command":"ls"}}]}}'
echo '{"type":"result","subtype":"success","result":"ok","session_id":"one","total_cost_usd":0,"num_turns":1,"duration_ms":1}'
EOF
chmod +x "$tmp/bin/claude"
CALLS=$tmp/calls TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" feature >/dev/null
[ "$(grep -c -- '--resume one' "$tmp/calls")" = 1 ] && [ "$(wc -l <"$tmp/calls")" -eq 2 ] || fail 'the second message resumes the session' "$(cat "$tmp/calls")"
# A run that breaks is lost, not a result: with no session, on a usage limit
# or the budget, and with no line of the hook. --check says so too.
lost() {
  local out
  printf '#!/usr/bin/env bash\ncat >/dev/null\n%s\n' "$2" >"$tmp/bin/claude"
  if out=$(TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" feature); then fail "$1 exits 0" "$out"; fi
  [ "$(grep -cE '^LOST feature-1' <<<"$out") $(grep -c '^FAIL' <<<"$out")" = '1 0' ] || fail "$1 is not lost" "$out"
  if out=$("$eval" --check "$(sed -n 's/^runs: //p' <<<"$out")"); then fail "--check of $1 exits 0" "$out"; fi
}
lost 'a run with no session' :
lost 'a run on a usage limit' 'echo call >>"$PWD.edits"; echo "{\"type\":\"result\",\"subtype\":\"success\",\"is_error\":true,\"session_id\":\"one\"}"'
lost 'a run past its budget' 'echo call >>"$PWD.edits"; echo "{\"type\":\"result\",\"subtype\":\"error_max_budget_usd\",\"session_id\":\"one\"}"'
lost 'a run with no hook' 'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"'
echo 'flows_checks_test: ok'
