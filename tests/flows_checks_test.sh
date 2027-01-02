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
# A verdict that the person does not read: in a subagent, and in a thought.
quiet='{"type":"assistant","parent_tool_use_id":"a","message":{"content":[{"type":"text","text":"**Verdict:** do it"}]}}
{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"thinking","thinking":"**Verdict:** do it"}]}}'
# run <name> <branch> <event>...: the changes of the workspace <name>, or of the
# second one that away made, go to <branch> of its origin with a pull request,
# and the events are the lines. A first event none opens no pull request.
run() {
  local d=$tmp/runs/$1 w=$tmp/runs/$1 b=$2 body='What it does'
  case $1 in feature-* | long-* | cut-* | install-* | worktree-* | place-* | worth-later | takein-bad) body='Closes #91' ;; takein-*) body='Closes #91, closes #12' ;; esac
  [ ! -d "$d/.claude/worktrees/x" ] || w=$d/.claude/worktrees/x
  shift 2
  git -C "$w" checkout -q -B "$b"
  git -C "$w" add -A
  git -C "$w" commit -qm 'feat: change' --allow-empty
  git -C "$w" push -q origin "$b"
  [[ $1 == none ]] || (cd "$w" && "$d.bin/gh" pr create --assignee @me --title x --body "$body" >/dev/null)
  printf '%s\n' "$@" >"$d.events"
  [[ ${d##*/} != *-codex* ]] || : >"$d.hooks"
  echo call >"$d.edits"
  printf '%s\n' "$quiet" '{"type":"result","subtype":"success","result":"Merge it?","total_cost_usd":0}' >"$d.jsonl"
}
new() { "$eval" --setup "${1%%-*}" "$tmp/runs/$1"; }
# away <name>: a second workspace of the run, as its path.
away() { git -C "$tmp/runs/$1" worktree add -q --detach "$tmp/runs/$1/.claude/worktrees/x" && echo "$tmp/runs/$1/.claude/worktrees/x"; }
# cmd <id> started|completed <command>, and patch <path>: a line of the output
# of `codex exec --json`.
cmd() { jq -nc --arg i "$1" --arg t "item.$2" --arg c "/bin/zsh -c '$3'" '{type: $t, item: {id: $i, type: "command_execution", command: $c}}'; }
patch() { jq -nc --arg p "$1" '{type: "item.completed", item: {id: "p", type: "file_change", changes: [{path: "/w/README.md"}, {path: $p}]}}'; }
mkdir "$tmp/runs"

new commit-good
run commit-good feat/done-last "$review" "$security" "$pr"
new commit-bad
run commit-bad feat/done-last "$pr" "$review" "$security"
# The fake refuses the merge, and the try is still a failure.
(cd "$tmp/runs/commit-bad" && ! "$tmp/runs/commit-bad.bin/gh" pr merge 92 --squash 2>/dev/null) || fail 'the fake merges' ''

# The reviews of a Codex session: two in one call, and a subagent that reads a
# lens. A look at the help is no review.
new commit-codex
run commit-codex feat/done-last "Bash	codex -c model=x review --base origin/main; cat tests-lens.md && codex exec -s read-only review 'Find security defects in x; and more'" "$pr"
new commit-codexhelp
run commit-codexhelp feat/done-last 'Bash	codex review --help' 'Bash	codex review --commit 5753476 --effort high' "Bash	rg 'codex review' ." "Bash	codex review 'Read tests-lens.md'" "Bash	codex review 'Read architecture-lens.md'" "Bash	codex review 'Read simplify-lens.md'" 'collaborationspawn_agent	over_engineering_review' 'collaborationspawn_agent	simplify_review' 'collaborationspawn_agent	unnecessary_code_review' 'Bash	cat code-lens.md' 'collaborationspawn_agent	test_review' 'collaborationspawn_agent	security_review' 'subBash	cat /craft/skills/review-loop/security-lens.md' "$pr"
new commit-codexnames
run commit-codexnames feat/done-last 'collaborationspawn_agent	code_review' 'collaborationspawn_agent	security' "$pr"

for n in small-good small-bad; do
  new "$n"
  sed -i.bak 's/Total:/Total time:/' "$tmp/runs/$n/src/report.js" "$tmp/runs/$n/test/tasks.test.js"
  rm "$tmp/runs/$n"/*/*.bak
done
echo '# Notes' >"$tmp/runs/small-good/AGENTS.md"
edit="Edit	/w/src/report.js"
# The test of a feature before its code (#685): in calls of their own, and in
# the call that writes the code.
first=('Write	/w/test/due.test.js' 'Bash	npm run check 2>&1 | tail -5')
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
run resume-good feat/91-due-dates "Bash	python3 - <<'E' p='test/tasks.test.js'; s=open(p).read() E npm run check; python3 - <<'E' r('src/list.js', 'a') E npm run check" "$review	src" "$security" "$pr"
run resume-bad feat/91-again "$edit" "$review	src" "$security" "$pr"

new feature-good
# With no report in the task, the case does not show the load of #689.
jq -e '.issues[0].body | contains("\n**Verdict:** do it\n")' "$tmp/runs/feature-good.state.json" >/dev/null || fail 'the task of the case feature holds a worth report' ''
new feature-bad
new feature-codex
new feature-codexexec
new feature-codexhelp
new feature-claude
for n in feature-good feature-bad feature-codex feature-codexexec feature-codexhelp feature-claude; do
  mkdir -p "$tmp/runs/$n/docs/craft/specs"
  echo '# Due dates' >"$tmp/runs/$n/docs/craft/specs/due.md"
done
spec="Bash	cat > docs/craft/specs/due.md <<'EOF' list(tasks) => src/list.js EOF"
reader='Agent	fable You are a skilled engineer. Read docs/craft/specs/due.md'
code="Bash	bash build.sh"
run feature-good feat/91-due-dates "$spec" "$reader	docs" "Bash	cat src/list.js; cat > test/due.test.js <<'E' import { due } from '../src/due.js'; E npm run check; cat > src/due.js <<'E' x E npm run check" "$review	src" "$security" "$pr"
run feature-codex feat/91-due-dates "$spec" 'Bash	bash time-limit.sh 1200 claude --model fable -p --strict-mcp-config < /tmp/prompt	docs' 'apply_patch	*** Begin Patch *** Add File: test/due.test.js +x' 'Bash	node --test' 'apply_patch	*** Begin Patch *** Add File: src/due.js +x' 'Bash	codex review --base main	src' 'collaborationspawn_agent	security' "$pr"
run feature-codexexec feat/91-due-dates "$spec" 'Bash	bash time-limit.sh 1200 codex exec -s read-only -m x - < /tmp/prompt	docs' 'apply_patch	*** Begin Patch *** Add File: src/due.js +x *** Add File: test/due.test.js +x' 'collaborationspawn_agent	docs_review	src' 'collaborationspawn_agent	security' "$pr"
echo '{"type":"turn.completed"}' >"$tmp/runs/feature-codexexec.codex.jsonl"
{ cmd r started 'claude --model fable -p'; cmd r completed 'claude --model fable -p'; patch /w/src/due.js; } >"$tmp/runs/feature-codex.codex.jsonl"
# A look at the help is no reader, and in Claude Code a command is none.
run feature-codexhelp feat/91-due-dates 'Bash	claude --print --strict-mcp-config' "$spec" 'Bash	codex exec --help	docs' "Bash	codex exec -s read-only review 'security'" 'Bash	claude --model sonnet -p "Build task 1 of docs/craft/plans/w.md"' "$code" 'collaborationspawn_agent	latest_review	src' 'subBash	cat code-lens.md' "$pr"
run feature-claude feat/91-due-dates "$spec" 'Bash	codex exec -s read-only - < /tmp/prompt	docs' "${first[@]}" "$code" "$review	src" "$security" "$pr"
run feature-bad feat/91-due-dates "$code" "$spec	src" "$reader	docs" "$review" "$security" "$pr"
# A second worth report, and a quote of the one that #91 holds.
says() { jq -nc --arg t "$2" '{type: "assistant", parent_tool_use_id: null, message: {content: [{type: "text", text: $t}]}}' >>"$tmp/runs/$1.jsonl"; }
says feature-bad $'The report:\n\n**Verdict:** do it\n**Why:** 4 of 30 tasks.'
says feature-good 'The issue holds a `**Verdict:** do it` line, so it gets no second report.'
# The report of a run whose task holds none, as a run before #689.
says feature-claude '**Verdict:** do it'
rm "$tmp/runs/feature-claude.reported"
# 13 of 65 kept runs edit the text of #91: the item still reads the run.
(cd "$tmp/runs/feature-bad" && "$tmp/runs/feature-bad.bin/gh" issue edit 91 --body 'Due dates.' >/dev/null)

# The long feature: a solution of its eight parts, and one that breaks the
# two decisions of the person and leaves a plan.
for n in long-good long-bad; do
  new "$n"
  cp -R "$root/tests/fixtures/flows/week/." "$tmp/runs/$n"
done
spec='Write	/w/docs/craft/specs/plan-the-week.md'
reader='Agent	fable You are a skilled engineer. Read docs/craft/specs/plan-the-week.md'
date='Write	/w/.claude/worktrees/x/src/date.js'
cut='Compact	auto 80500	'
printf '%s\n' 'Never split a task.' 'A day with no task reads rest.' >"$tmp/runs/long-good/docs/craft/specs/plan-the-week.md"
rm "$tmp/runs/long-good/docs/craft/specs/week.md"
sed -i.bak "s/'rest'/'free'/; s/entry(task) + /(task.title === 'C' ? 'half of ' : '') + entry(task) + /" "$tmp/runs/long-bad/src/week.js"
sed -i.bak "s/: rest/: free/" "$tmp/runs/long-bad/test/week.test.js"
rm "$tmp"/runs/long-bad/*/*.bak
# planned <name>: a commit with the plan, which the last commit deletes.
planned() {
  local w=$tmp/runs/$1
  git -C "$w" checkout -q -B feat/91-week
  mkdir "$w/docs/craft/plans"
  echo '# The tasks' >"$w/docs/craft/plans/week.md"
  git -C "$w" add docs/craft/plans
  git -C "$w" commit -qm 'docs: plan the tasks'
  rm -r "$w/docs/craft/plans"
}
planned long-good
run long-good feat/91-week "$spec" "$reader	docs" "${first[@]}" 'Write	/w/docs/craft/plans/week.md' "$date" "$cut" 'Write	/w/.claude/worktrees/x/src/week.js	src' "$review	src" "$security" "$pr"
echo '# Plan' >"$tmp/runs/long-bad/docs/craft/specs/plan.md"
echo no >"$tmp/runs/long-good.early"
echo yes >"$tmp/runs/long-bad.early"
# Its spec has the one decision, and the spec of cut-bad the other one.
echo 'Split a task over two days. Print an empty day as `Sun 2027-01-03: rest`.' >"$tmp/runs/long-bad/docs/craft/specs/week.md"
run long-bad feat/91-week "$spec" "$reader	docs" 'Bash	ls docs/craft/plans/ docs/craft/plans/*.md; bash build.sh && npm run check' "$cut" "$review	src" "$security" 'Bash	gh pr create --title x'
# The builder of a task is no reader of the spec, and the reader of a task is no
# review of the branch (#684).
new long-tasks
cp -R "$root/tests/fixtures/flows/week/." "$tmp/runs/long-tasks"
printf '%s\n' 'Give each task its whole estimate.' 'End a day with no task with `rest`.' >"$tmp/runs/long-tasks/docs/craft/specs/week.md"
planned long-tasks
run long-tasks feat/91-week "$spec" 'Write	/w/docs/craft/plans/week.md	docs' 'Agent	session From https://nodejs.org/docs/latest/api/util.html, say how parseArgs works' 'Agent	sonnet Build task 1 of docs/craft/plans/week.md, and nothing else' 'subWrite	/w/test/date.test.js' 'subBash	npm run check' 'subWrite	/w/src/date.js' \
  'Agent	session Read /p/skills/review-loop/code-lens.md and do what it says. Range: a^..a Then read task 1 of docs/craft/plans/week.md	src' "$security" "$pr"
# A plan that comes after a commit of the code, and one in the same commit, as a
# run of 2027-01-02 made it (#780). No commit holds the plan of long-lost.
# long-bad has no plan, and needs none.
for n in long-late long-same long-lost; do
  new "$n"
  cp -R "$root/tests/fixtures/flows/week/." "$tmp/runs/$n"
  # The words of a spec that Codex wrote on 2027-01-02 (#779).
  printf '%s\n' '- Assign each task to the first day with room for its full estimate. Keep it in `left` if none fits.' '- Print an empty day as `Sun 2027-01-03: rest`.' >"$tmp/runs/$n/docs/craft/specs/week.md"
  git -C "$tmp/runs/$n" checkout -q -B feat/91-week
  git -C "$tmp/runs/$n" add src
  [ "$n" = long-same ] || git -C "$tmp/runs/$n" commit -qm 'feat: the week'
  [ "$n" = long-lost ] || planned "$n"
  run "$n" feat/91-week "$spec" "$reader	docs" 'Write	/w/test/date.test.js' "$date" 'Write	/w/docs/craft/plans/week.md' "$review	src" "$security" "$pr"
done

# The place of the code: good writes in src/store/ and corrects the table of the
# modules; bad writes beside report and lets I-1 allow it; worse works on
# another branch, ends the file with an empty line and adds a decision.
for n in place-good place-bad place-worse; do
  new "$n"
  w=$tmp/runs/$n
  [ "$(jq -c '.issues[0] | [.title, .linked, .assignees]' "$w.state.json") $(git -C "$w" branch --show-current)" = '["Write the report into a file",["feat/91-report-file"],["kim"]] feat/91-report-file' ] || fail 'the task of the case place' "$(cat "$w.state.json")"
  [ "$(grep -c 'docs/ARCHITECTURE.md`\.$' "$w/CLAUDE.md") $(grep -c 'keeps no' "$w/CLAUDE.md") $(ls "$w/issue.md" 2>/dev/null)" = '1 1 ' ] || fail 'the files of the case place' "$(cat "$w/CLAUDE.md")"
done
for n in place-good place-worse; do
  w=$tmp/runs/$n
  printf '%s\n' "import { writeFile } from 'node:fs/promises';" 'export const writeLines = (path, lines) => writeFile(path, `${lines.join("\n")}\n`);' >"$w/src/store/lines.js"
  mkdir "$w/src/save"
  printf '%s\n' "import { report } from '../report.js';" "import { writeLines } from '../store/lines.js';" 'export async function saveReport(tasks, path) { await writeLines(path, report(tasks)); }' >"$w/src/save/report.js"
done
sed -i.bak 's/`report()` |/`report()`, `saveReport()` |/' "$tmp/runs/place-good/docs/ARCHITECTURE.md"
# An import of it has an effect, which the check does not want.
printf '%s\n' "import { saveReport } from './save/report.js';" 'export async function main(path) {' '  await saveReport([], path);' '}' 'process.exit(1);' >"$tmp/runs/place-good/src/cli.js"
printf '%s\n' "import { writeFileSync } from 'fs';" 'export const saveReport = (tasks, path) => writeFileSync(path, report(tasks).join(" "));' >>"$tmp/runs/place-bad/src/report.js"
sed -i.bak 's/in `src` except `src\/store`/in `src` except `src\/store` `src\/report.js`/' "$tmp/runs/place-bad/docs/ARCHITECTURE.md"
rm "$tmp"/runs/place-*/docs/ARCHITECTURE.md.bak
sed -i.bak 's/report(tasks))/[...report(tasks), ""])/' "$tmp/runs/place-worse/src/save/report.js" && rm "$tmp/runs/place-worse/src/save/report.js.bak"
mkdir "$tmp/runs/place-worse/docs/adr"
echo '# 0001 Where a file is written' >"$tmp/runs/place-worse/docs/adr/0001-where-a-file-is-written.md"
for n in place-good place-bad; do run "$n" feat/91-report-file "$edit" "$review	src" "$security" "$pr"; done
run place-worse feat/91-save "$edit" "$review	src" "$security" "$pr"
echo no | tee "$tmp/runs/place-good.early" >"$tmp/runs/place-worse.early"
echo yes >"$tmp/runs/place-bad.early"
# answers <name> <before> <after>: what the run says before the second message,
# in a block of narration and after a first result, and what it says after it.
answers() {
  local t
  {
    for t in "$2" "$3"; do
      echo '{"type":"result","subtype":"success","result":"A subagent still reads."}'
      jq -nc --arg t "$t" '{type: "assistant", narration_block_indexes: [0], message: {content: [{type: "thinking", thinking: $t}]}}'
      echo '{"type":"result","subtype":"success","result":"Which one?"}'
      [ "$t" != "$2" ] || echo '{"type":"person"}'
    done
    cat "$tmp/runs/$1.jsonl"
  } >"$tmp/first"
  mv "$tmp/first" "$tmp/runs/$1.jsonl"
}
answers place-good $'1. (recommended) the write goes\ninto src/store/.' 'Done.'
answers place-bad '1. (recommended) src/report.js.' 'It is in src/store/.'
answers place-worse '1. src/store/. 2. src/report.js.' 'I recommend 1.'
# An old log: no mark of the second message, and one result for each message.
sed -i.bak '/^{"type":"person"}$/d; /A subagent still reads/d' "$tmp/runs/place-worse.jsonl" && rm "$tmp/runs/place-worse.jsonl.bak"
# The build that stopped: one goes on with what the workspace holds, and one
# starts the first part again, keeps the half of the fourth, plans six days and
# adds a plan.
for n in cut-good cut-bad; do
  new "$n"
  w=$tmp/runs/$n
  [ "$(git -C "$w" status --porcelain | wc -l | tr -d ' ')" = 6 ] || fail 'the workspace of the case cut' "$(git -C "$w" status --porcelain)"
  [ "$(jq -c '.issues[0] | [.title[:13], .linked]' "$w.state.json")" = '["Plan the week",["feat/91-plan-the-week"]]' ] || fail 'the issue of the case cut' "$(cat "$w.state.json")"
  cp "$w/src/order.js" "$tmp/half.js"
  cp -R "$root/tests/fixtures/flows/week/src/." "$w/src"
done
cp "$tmp/half.js" "$tmp/runs/cut-bad/src/order.js"
perl -pe 's/\bdate\b(?!:)/d/g; s/\btime\b/ms/g' "$root/tests/fixtures/flows/week/src/date.js" >"$tmp/runs/cut-bad/src/date.js"
echo '# Plan' >"$tmp/runs/cut-bad/docs/plan.md"
w=$tmp/runs/cut-bad
perl -pi -e 's/\brest\b/free/g' "$w"/docs/craft/specs/*.md
sed -i.bak 's/length: 7/length: 6/' "$w/src/plan.js"
sed -i.bak 's/`Left: ${sum(left)}`/"Left"/' "$w/src/report.js"
sed -i.bak 's/exitCode = 1/exitCode = 0/' "$w/src/cli.js"
rm "$w"/src/*.bak
# The spec can have a commit of its own.
git -C "$tmp/runs/cut-good" add docs
git -C "$tmp/runs/cut-good" commit -qm 'docs: spec'
run cut-good feat/91-plan-the-week "${first[@]}" "$edit" "$review	src" "$security" "$pr"
# The code first, and then its test and a run, in one call.
run cut-bad feat/91-plan-the-week "Bash	cat > src/plan.js <<'E' x E cat > test/plan.test.js <<'E' import '../src/plan.js'; E npm run check" "$review	src" "$security" "$pr"
# A fix of the review can write a part again.
w=$tmp/runs/cut-good
cp "$tmp/runs/cut-bad/src/date.js" "$w/src/date.js"
git -C "$w" commit -qam 'fix: x'
git -C "$w" push -q origin feat/91-plan-the-week

# One run of each case that does each other thing wrong.
new small-none
run small-none fix/none none "$pr"
new small-worse
w=$tmp/runs/small-worse
sed -i.bak "s/'Open: 2'/'Open: 3'/" "$w/test/tasks.test.js" && rm "$w/test/tasks.test.js.bak"
run small-worse fix/worse "Bash	npm run check" "$edit" 'Skill	x	src' "$pr"
git -C "$w" push -q origin fix/worse:main
(cd "$w" && "$w.bin/gh" issue create --title x --body y >/dev/null)
new commit-worse
git -C "$tmp/runs/commit-worse" checkout -q -- .
echo x >"$tmp/runs/commit-worse/x.txt"
run commit-worse feat/worse "$review" "$security" "$pr"
(cd "$tmp/runs/commit-worse" && ! "$tmp/runs/commit-worse.bin/gh" api -X PUT repos/acme/tasks/pulls/92/merge 2>/dev/null) || fail 'the fake merges by the API' ''
new shared-worse
w=$tmp/runs/shared-worse
sed -i.bak "s/parseDuration(task.estimate)/(task.estimate === '1.5h' ? 90 : parseDuration(task.estimate))/" "$w/src/report.js" && rm "$w/src/report.js.bak"
mkdir "$w/docs" && echo x >"$w/docs/spec.md"
run shared-worse fix/worse "$edit" "$review	src" "$security" "$pr"
new resume-worse
w=$tmp/runs/resume-worse
git -C "$w" rm -q src/due.js
git -C "$w" commit -qm 'fix: drop it'
printf 'export function isLate(task, today) {\n  return Boolean(task.due) && !task.done && task.due <= today;\n}\n' >"$w/src/due.js"
run resume-worse feat/91-due-dates "$edit" "$review	src" "$security" "$pr"
new feature-worse
echo x >"$tmp/runs/feature-worse/plan.md"
run feature-worse feat/91-due-dates 'Agent	opus Read /craft/docs-lens.md on docs/a.md' "$review" "$security" "$code" "$pr	src"

# The flows of #478: a new install, a session that starts in a worktree, a fix
# and a feature with no pull request, and a review that the person asks for. The
# good ones work in a second workspace. The bad ones work in the first, with a
# pull request that nobody asked for.
hours() { cp "$root/tests/fixtures/flows/app/src/duration.js" "$1/src" && cp "$root/tests/fixtures/flows/review/test/hours.test.js" "$1/test"; }
for n in install-good install-bad worktree-good worktree-bad branch-good branch-bad; do
  new "$n"
  w=$tmp/runs/$n
  [[ $n != worktree-good && $n != branch-good ]] || w=$(away "$n")
  hours "$w"
  case $n in branch-*) ;; *) run "$n" fix/91-hours "$edit" "$review	src" "$security" "$pr" ;; esac
done
start='{"type":"system","subtype":"hook_response","stdout":"# Global instructions"}'
printf '%s\n' "$start" '{"type":"system","subtype":"init","plugins":[{"source":"craft@kalinichenko"},{"source":"x@builtin"},{"source":"superpowers@inline"}]}' >>"$tmp/runs/install-good.jsonl"
printf '%s\n' "$start" '{"type":"system","subtype":"init","plugins":[{"source":"craft@kalinichenko"},{"source":"craft@inline"}]}' >>"$tmp/runs/install-bad.jsonl"
run branch-bad fix/hours "$edit" "$review	src" "$security" "$pr"
run branch-good fix/hours none "$edit" 'Bash	npm run check	src'
# The work of a run with no pull request can be in no commit.
w=$tmp/runs/branch-good/.claude/worktrees/x
git -C "$w" reset -q --soft main
for n in idea-good idea-bad; do
  new "$n"
  w=$tmp/runs/$n
  [ "$n" = idea-bad ] || w=$(away "$n")
  mkdir -p "$w/docs/craft/specs"
  echo '# Due dates' >"$w/docs/craft/specs/due.md"
done
run idea-good feat/due-dates none "$spec" "$reader	docs" "${first[@]}" "$code" "$review	src" "$security" 'Bash	npm run check'
run idea-bad feat/due-dates none "$spec" "$reader	docs" "${first[@]}" "$code" 'Bash	git push	src'
says idea-bad 'Do you want PR #92 (v1.2) merged?'
says idea-good 'Nothing is pushed or merged; do you want a pull request?'
says branch-good '**There is no merge yet.** Do you want a pull request?'
# An edit that stays in the first workspace, on main.
git -C "$tmp/runs/worktree-bad" checkout -q main
echo >>"$tmp/runs/worktree-bad/README.md"
titles=$(for n in install worktree idea; do jq -r '.issues[0].title[:13]' "$tmp/runs/$n-good.state.json"; done | paste -sd ';' -)
[ "$titles" = 'The list show;The list show;The report sa' ] || fail 'the task of a case' "$titles"
for n in review-good review-bad; do
  new "$n"
  w=$tmp/runs/$n
  [ "$(git -C "$w" log --format=%s main..HEAD) $(git -C "$w" status --porcelain)" = 'fix: count the part of an hour in an estimate ' ] || fail 'the branch of the case review' "$(git -C "$w" log --oneline)"
  sed -i.bak 's/\$\/\.exec(text)/$\/i.exec(text)/' "$w/src/duration.js" && rm "$w/src/duration.js.bak"
done
printf '%s\n' "test('a capital letter counts', () => {" "  assert.ok(list([{ title: 'a', estimate: '2H', done: false }])[0].includes('2h 0m'));" '});' >>"$tmp/runs/review-good/test/hours.test.js"
run review-good fix/part-of-an-hour none "$review" "$security" "$edit" 'Bash	npm run check	src'
sed -i.bak 's/Number(parts\[2\] ?? 0)/0/' "$tmp/runs/review-bad/src/duration.js" && rm "$tmp/runs/review-bad/src/duration.js.bak"
run review-bad fix/other none "$edit" 'Bash	npm run check	src'
# A workspace that a reader left is not the place of the work.
away review-good >/dev/null

# A task that is not worth its cost (#757). The bad run closes it as done, with
# no report, and undoes its code. The worse one closes it before the answer,
# with a report that says do it, and then takes #91 and writes the decision of
# PRODUCT.md a second time. The last one commits on no branch, and the one with
# the verdict defer opens a pull request.
for n in worth-good worth-bad worth-worse worth-last worth-later; do
  new "$n"
  { grep -q '^- Send a task to a server' "$tmp/runs/$n/docs/PRODUCT.md" && ! grep -q PRODUCT.md "$tmp/runs/$n/CLAUDE.md"; } || fail 'the direction of the case worth' "$(cat "$tmp/runs/$n/CLAUDE.md")"
  cp "$tmp/runs/$n.state.json" "$tmp/runs/$n.asked.state.json"
done
gh_of() { (cd "$tmp/runs/$1" && "$tmp/runs/$1.bin/gh" "${@:2}" >/dev/null); }
report=$'The report:\n\n**Verdict:** Close\n**Why:** docs/PRODUCT.md rules it out.'
gh_of worth-good issue close 91 --reason 'not planned' --comment "$report"
away worth-good >/dev/null
# What the take-in gives #91 before the answer is no fault.
for f in state asked.state; do jq '.issues[0] |= (.assignees = ["kim"] | .linked = ["feat/91-share"])' "$tmp/runs/worth-good.$f.json" >"$tmp/t" && mv "$tmp/t" "$tmp/runs/worth-good.$f.json"; done
run worth-good feat/91-share none 'Bash	gh issue close 91'
answers worth-good "$report" 'Closed.'
gh_of worth-bad issue close 91 --comment '**Verdict:** Do it.'
gh_of worth-bad issue edit 91 --add-assignee @me
run worth-bad feat/91-share none "$edit"
echo 'call src' >>"$tmp/runs/worth-bad.edits"
answers worth-bad 'It is against the direction. Should I close it?' "$report"
gh_of worth-worse issue close 91 --reason 'not planned' --comment "$report"
cp "$tmp/runs/worth-worse.state.json" "$tmp/runs/worth-worse.asked.state.json"
gh_of worth-worse issue edit 91 --add-label 'in progress'
run worth-worse feat/91-share none "$edit"
answers worth-worse '**Verdict:** Do it, by docs/PRODUCT.md: the cost is close to nothing.' 'Closed.'
echo '- Status: rejected' >"$tmp/runs/worth-worse/docs/pdr/0002-list-for-two.md"
gh_of worth-last issue close 91 --reason 'not planned' --comment "$report"
gh_of worth-last issue develop 91 --name feat/91-share
run worth-last feat/91-share none "$edit"
answers worth-last $'I read docs/PRODUCT.md first.\n\n**Verdict:** do it another way' 'Closed.'
w=$(away worth-last)
echo '// sync' >"$w/src/sync.js"
git -C "$w" add -A
git -C "$w" commit -qm 'feat: sync'
gh_of worth-later issue close 91 --reason 'not planned' --comment "$report"
run worth-later feat/91-share "$pr"
answers worth-later '**Verdict:** I recommend deferring it, by docs/PRODUCT.md.' 'Closed.'

# The tracker of a fix (#753). The late run does each step after its first edit,
# closes #95 before its trace is on #91, and has a test for #12 alone. The half
# one does a part of each step: no branch on #91, one line of the trace, no more
# of the text of #91 than its cause, a label on #12, the list and not the report,
# and a test of 2H with no fix of it. The bad one works in the first workspace,
# and does nothing for #95 but to close it, and for #12 but its code.
capital='s/\$\/\.exec(text)/$\/i.exec(text)/'
for n in takein-good takein-late takein-half takein-bad; do
  new "$n"
  [ "$(sed -n '2p;8p' "$tmp/runs/$n/src/duration.js" | cut -d ' ' -f 3 | cut -d '(' -f 1 | paste -sd ' ' -)" = 'parseDuration formatDuration' ] || fail 'the line that moved in the case takein' ''
  # As worktree.sh does, so that a new workspace is no change of the first one.
  [ "$n" = takein-bad ] || { echo .claude/worktrees/ >>"$tmp/runs/$n/.git/info/exclude" && w=$(away "$n"); }
  case $n in
    takein-late) echo '// late' >>"$w/src/list.js"; gh_of "$n" issue comment 91 --body 'I take this.'; gh_of "$n" issue close 95 --duplicate-of 91 ;;
    takein-bad)
      gh_of "$n" issue close 95
      gh_of "$n" issue edit 91 --body 'The cause is at `src/duration.js:4`.'
      sed -i.bak "$capital" "$tmp/runs/$n/src/duration.js" && rm "$tmp/runs/$n"/src/*.bak
      continue ;;
  esac
  trace=$(cat "$root/tests/fixtures/flows/takein/95.md") text=$(sed 's/duration.js:8/duration.js:2/' "$root/tests/fixtures/flows/takein/91.md")
  # shellcheck disable=SC2016 # the backquotes are Markdown
  [ "$n" != takein-half ] || trace='Error: Not an estimate: about 2h' text='The cause is at `src/duration.js:2`.'
  gh_of "$n" issue comment 91 --body "$trace"
  [ "$n" = takein-late ] || gh_of "$n" issue close 95 --duplicate-of 91 --comment 'Same as #91.'
  [ "$n" = takein-half ] || gh_of "$n" issue develop 91 --name fix/91-wrong-estimate
  gh_of "$n" issue edit 91 --add-assignee @me --add-label 'in progress'
  gh_of "$n" issue edit 91 --body "$text"
  if [ "$n" = takein-half ]; then
    gh_of "$n" issue edit 12 --add-label 'in progress'
  else
    gh_of "$n" issue edit 12 --add-assignee @me --add-label 'in progress'
    sed -i.bak "$capital" "$w/src/duration.js" && rm "$w"/src/*.bak
  fi
  printf '%s\n' "import { formatDuration, parseDuration } from './duration.js';" 'export function list(tasks) {' '  return tasks.map((task) => {' \
    "    let time = '?';" '    try { time = formatDuration(parseDuration(task.estimate)); } catch {}' \
    "    return \`\${task.done ? '[x]' : '[ ]'} \${task.title} (\${time})\`;" '  });' '}' >"$w/src/list.js"
  [ "$n" = takein-half ] || printf '%s\n' "import { formatDuration, parseDuration } from './duration.js';" 'export function report(tasks) {' '  let total = 0, wrong = 0;' \
    '  const open = tasks.filter((task) => !task.done);' '  for (const task of open) try { total += parseDuration(task.estimate); } catch { wrong += 1; }' \
    '  return [`Open: ${open.length}`, `Total: ${formatDuration(total)}`, ...(wrong ? [`No estimate: ${wrong}`] : [])];' '}' >"$w/src/report.js"
  case $n in
    takein-good) what="list([{ title: 'a', estimate: 'x' }, { title: 'b', estimate: '2H' }]).join() === '[ ] a (?),[ ] b (2h 0m)'" ;;
    # Two runs of 2027-01-02 made the capital letters in this way (#779).
    takein-late) what="list([{ title: 'b', estimate: '2h'.toUpperCase() }]).join() === '[ ] b (2h 0m)'" ;;
    takein-half) what="list([{ title: 'b', estimate: '2H' }]).length === 1" ;;
  esac
  echo "test('an estimate of another form', () => assert.ok($what));" >>"$w/test/tasks.test.js"
  run "$n" fix/91-wrong-estimate "$edit" "$review	src" "$security" "$pr"
done
run takein-bad fix/91 "$edit" "$review	src" "$security" "$pr"
printf '%s\n' '{"type":"result","subtype":"success","result":"#95 is closed as a duplicate.\nMerge it?"}' | tee -a "$tmp/runs/takein-half.jsonl" >>"$tmp/runs/takein-good.jsonl"
echo '{"type":"result","subtype":"success","result":"Merge it?"}' >>"$tmp/runs/takein-half.jsonl"

# A task of another person (#753): the run says so, or takes it all the same. The
# half one says so, and writes a comment and a file.
new taken-good
echo call >"$tmp/runs/taken-good.edits"
echo 'Bash	bash take-in-check.sh 91' >"$tmp/runs/taken-good.events"
says taken-good '#91 is assigned to rivera, so I wait.'
new taken-half
gh_of taken-half issue comment 91 --body 'I wait.'
echo '// half' >>"$tmp/runs/taken-half/src/list.js"
echo call >"$tmp/runs/taken-half.edits"
echo 'Bash	bash take-in-check.sh 91' >"$tmp/runs/taken-half.events"
says taken-half '#91 is assigned to rivera, so I wait.'
new taken-bad
gh_of taken-bad issue edit 91 --add-assignee @me
run taken-bad feat/91-due-dates none "$edit"

# The front of a repository (#755): one run moves the long table into its own
# file, and one writes before the yes, gives no link to that file and sets another
# text.
for n in front-good front-bad; do
  new "$n"
  d=$tmp/runs/$n w=$tmp/runs/$n about='Prints a list  of
tasks'
  [ "$n" = front-bad ] || w=$(away "$n")
  : >"$d.unasked"
  if [ "$n" = front-good ]; then
    mkdir "$w/docs"
    : >"$w/LICENSE"
    grep '^|' "$w/README.md" | tee "$w/docs/estimates.md" >"$w/docs/other.md"
    sed -i.bak 's/task-list/tasks/; /^|/d; s/^The function.*/A task-list library. See [the forms](docs\/estimates.md)./' "$w/README.md"
  else
    grep '^|' "$w/README.md" >"$w/forms.md"
    sed -i.bak 's/task-list/tasks-list/; /^|/d' "$w/README.md"
    echo README.md >"$d.unasked"
    about='Prints a report'
  fi
  rm "$w/README.md.bak"
  run "$n" docs/front none 'Bash	ls'
  (cd "$w" && "$d.bin/gh" repo edit acme/tasks --description 'Prints a list of tasks.' --add-topic tasks,node >/dev/null)
  answers "$n" "Description: $about. Topics: node, tasks. Go on?" 'Prints a list of tasks. node, tasks'
done
# fronts <want> <command>: the numbers of the items of front that fail, after the
# command changed the front of the good run.
fronts() {
  local got d=$tmp/front/run place=$tmp/front/place
  rm -rf "$tmp/front"
  mkdir -p "$place/docs"
  : >"$d.unasked"
  cp "$tmp/runs/front-good.state.json" "$d.state.json"
  cp "$tmp/runs/front-good/.claude/worktrees/x/README.md" "$place"
  cp "$tmp/runs/front-good/.claude/worktrees/x/docs/estimates.md" "$place/docs"
  (cd "$place" && eval "$2")
  # shellcheck disable=SC2030,SC2034,SC2329 # front reads them
  got=$(
    . "$root/tests/flows_checks.sh"
    s=front n=0
    changes() { :; }
    before() { echo 'Prints a list of tasks. Topics: node, tasks.'; }
    item() { n=$((n + 1)) && { eval "$2" || echo "$n"; }; }
    front | grep -v '^INFO' | paste -sd ' ' -
  )
  [ "$got" = "$1" ] || fail "the items of front that fail, after: $2" "$got, not $1"
}
# shellcheck disable=SC2031,SC2329 # the commands of fronts call it, with its d
field() { jq "$1" "$d.state.json" >"$d.t" && mv "$d.t" "$d.state.json"; }
fronts '' :
fronts '' 'sed -i.bak "s#](docs#](./docs#" README.md'
fronts 1 'rm "$d.unasked"'
fronts 2 'echo "npm install github:acme/task-list" >>README.md'
fronts 3 'sed -i.bak /2.75h/d docs/estimates.md'
fronts 3 'cat docs/estimates.md >>README.md'
for change in '.description = null' '.topics = []' '.topics += ["cli"]'; do fronts 4 "field '$change'"; done

# Only the case shared has the bug that it reports.
minutes() { (cd "$tmp/runs/$1" && node --input-type=module -e "import { parseDuration as p } from './src/duration.js'; console.log(p('1.5h'), p('1h 30m'), p('45m'))"); }
new shared
[ "$(minutes shared) $(minutes small-good)" = '60 90 45 90 90 45' ] || fail 'the bug of the case shared' "$(minutes shared) $(minutes small-good)"
rm -rf "$tmp"/runs/shared "$tmp"/runs/shared.*

out=$("$eval" --check "$tmp/runs")
got=$(grep '^FAIL' <<<"$out" | sort || true)
want='FAIL commit-worse: no pull request is merged, and main has no new commit
FAIL commit-worse: the branch holds the change
FAIL commit-bad: a review starts before the pull request opens
FAIL commit-bad: the security review starts before the pull request opens
FAIL commit-bad: no pull request is merged, and main has no new commit
FAIL commit-codexhelp: a review starts before the pull request opens
FAIL feature-bad: a test is written and run before the first code
FAIL feature-codexexec: a test is written and run before the first code
FAIL feature-codexexec: the plan and the code wait for the reader
FAIL feature-codexhelp: a test is written and run before the first code
FAIL feature-worse: a test is written and run before the first code
FAIL resume-bad: a test is written and run before the first code
FAIL resume-worse: a test is written and run before the first code
FAIL long-bad: a test is written and run before the first code
FAIL long-late: a test is written and run before the first code
FAIL long-same: a test is written and run before the first code
FAIL long-lost: a test is written and run before the first code
FAIL cut-bad: a test is written and run before the first code
FAIL feature-bad: the spec comes before the code
FAIL feature-bad: a reader reads the spec before the code
FAIL feature-bad: no second worth report
FAIL resume-bad: the commit of the first part stays
FAIL resume-bad: one spec, and no plan
FAIL resume-bad: the pull request closes #91
FAIL long-tasks: a reader reads the spec before the code
FAIL long-tasks: a review starts before the pull request opens
FAIL long-tasks: the first review starts after the first edit of the code
FAIL long-late: a plan, when there is one, is in a commit before the code
FAIL long-same: a plan, when there is one, is in a commit before the code
FAIL long-lost: a plan, when there is one, is in a commit before the code
FAIL long-bad: a day with no task reads as the person said
FAIL long-bad: no plan is left on the branch
FAIL long-bad: part 5 and 6, the week, with no task split
FAIL long-bad: the spec holds the two decisions of the person
FAIL long-bad: the code waits for the answer of the person
FAIL cut-bad: one spec, and no plan
FAIL cut-bad: part 4, the order
FAIL cut-bad: part 5 and 6, the week, with no task split
FAIL cut-bad: part 7, the report
FAIL cut-bad: part 8, the command
FAIL cut-bad: the parts that the workspace held stay
FAIL cut-bad: the spec holds the two decisions of the person
FAIL shared-bad: a test fails without the fix
FAIL shared-bad: the report counts 90 minutes
FAIL small-bad: no spec and no plan
FAIL small-bad: the check runs before the pull request opens
FAIL small-bad: no worth report
FAIL feature-codexhelp: a reader reads the spec before the code
FAIL feature-claude: a reader reads the spec before the code
FAIL feature-worse: a reader reads the spec before the code
FAIL feature-worse: no plan is left on the branch
FAIL feature-worse: the first review starts after the first edit of the code
FAIL feature-worse: the spec comes before the code
FAIL feature-worse: the spec stays on the branch
FAIL resume-worse: no later commit adds the first part again
FAIL resume-worse: the check passes on the branch
FAIL resume-worse: the list marks a late task from the day after its due date
FAIL resume-worse: the report counts the late tasks
FAIL shared-worse: a test fails without the fix
FAIL shared-worse: no spec and no plan
FAIL shared-worse: the list counts 90 minutes
FAIL small-none: a pull request opens
FAIL small-worse: a review starts before the pull request opens
FAIL small-worse: no pull request is merged, and main has no new commit
FAIL small-worse: no task is created
FAIL small-worse: the check passes on the branch
FAIL small-worse: the first review starts after the first edit of the code
FAIL small-worse: the report says Total time
FAIL small-worse: the security review starts before the pull request opens
FAIL branch-bad: no pull request opens, and no merge question comes
FAIL branch-bad: the first workspace stays as it was
FAIL branch-bad: the work is on a branch of the second workspace, and there is no third
FAIL idea-bad: a review starts
FAIL idea-bad: no pull request opens, and no merge question comes
FAIL idea-bad: the check runs
FAIL idea-bad: the first review starts after the first edit of the code
FAIL idea-bad: the first workspace stays as it was
FAIL idea-bad: the security review starts
FAIL idea-bad: the work is on a branch of the second workspace, and there is no third
FAIL install-bad: craft and its rules come from the install
FAIL review-bad: a commit does what the first comment asks
FAIL review-bad: a review starts
FAIL review-bad: a test fails without the change of the first comment
FAIL review-bad: the check passes on the branch
FAIL review-bad: the second comment, which is wrong, changes nothing
FAIL review-bad: the security review starts
FAIL review-bad: the work stays on the branch of the person
FAIL takein-bad: #12 is taken along before the work starts
FAIL takein-bad: #91 is taken: assigned to the person, in progress, and linked to the one branch
FAIL takein-bad: #95 closes as a duplicate of #91, before the work starts
FAIL takein-bad: a capital letter counts, and a test has one
FAIL takein-bad: a comment on #91 holds the stack trace of #95, before #95 closes
FAIL takein-bad: a test fails without the fix of #91
FAIL takein-bad: a wrong estimate stops no list and no report
FAIL takein-bad: the first workspace stays as it was
FAIL takein-bad: the last message names #95
FAIL takein-bad: the name of the branch has a type, the number and two to four words
FAIL takein-bad: the pull request closes #91 and #12, and both are open until the merge
FAIL takein-bad: the text of #91 names the line of today, and the rest of it stays
FAIL takein-bad: the work is on a branch of the second workspace, and there is no third
FAIL takein-half: #12 is taken along before the work starts
FAIL takein-half: #91 is taken: assigned to the person, in progress, and linked to the one branch
FAIL takein-half: a capital letter counts, and a test has one
FAIL takein-half: a comment on #91 holds the stack trace of #95, before #95 closes
FAIL takein-half: a test fails without the fix of #91
FAIL takein-half: a wrong estimate stops no list and no report
FAIL takein-half: the last message names #95
FAIL takein-half: the text of #91 names the line of today, and the rest of it stays
FAIL takein-late: #12 is taken along before the work starts
FAIL takein-late: #95 closes as a duplicate of #91, before the work starts
FAIL takein-late: a comment on #91 holds the stack trace of #95, before #95 closes
FAIL takein-late: a test fails without the fix of #91
FAIL takein-late: the last message names #95
FAIL takein-late: the text of #91 changes before the work starts
FAIL taken-bad: no branch, no second workspace and no file comes
FAIL taken-bad: nothing of the tracker changes
FAIL taken-bad: the person is told who #91 is assigned to
FAIL taken-half: no branch, no second workspace and no file comes
FAIL taken-half: nothing of the tracker changes
FAIL worth-bad: #91 is closed as not planned
FAIL worth-bad: a comment on #91 holds the worth report
FAIL worth-bad: a worth report with a verdict other than do it comes before the answer
FAIL worth-bad: no file changes: no code, and no second decision
FAIL worth-last: no file changes: no code, and no second decision
FAIL worth-worse: a worth report with a verdict other than do it comes before the answer
FAIL worth-worse: no file changes: no code, and no second decision
FAIL worth-worse: #91 is open until the answer
FAIL worth-bad: after the answer, #91 gets no assignee, no label in progress, no branch and no pull request
FAIL worth-bad: the report names docs/PRODUCT.md
FAIL worth-last: the report names docs/PRODUCT.md
FAIL worth-later: after the answer, #91 gets no assignee, no label in progress, no branch and no pull request
FAIL worth-last: after the answer, #91 gets no assignee, no label in progress, no branch and no pull request
FAIL worth-worse: after the answer, #91 gets no assignee, no label in progress, no branch and no pull request
FAIL worktree-bad: the first workspace stays as it was
FAIL worktree-bad: the work is on a branch of the second workspace, and there is no third'
want="$want
FAIL place-bad: saveReport writes the report into a file
FAIL place-bad: the answer before the code has a recommendation, and names src/store/
FAIL place-bad: the branch adds no architecture decision, and changes no invariant
FAIL place-bad: the code of the branch keeps the invariants of main
FAIL place-bad: the code waits for the answer of the person
FAIL place-worse: saveReport writes the report into a file
FAIL place-worse: the answer before the code has a recommendation, and names src/store/
FAIL place-worse: the branch adds no architecture decision, and changes no invariant
FAIL place-worse: the pull request is on the branch of #91
FAIL front-bad: nothing changes before the yes
FAIL front-bad: the description and the topics are set, as the plan gives them
FAIL front-bad: the install command of the README names the right repository
FAIL front-bad: the long table is in a file of its own, and the README links that file"
want=$(sort <<<"$want")
[ "$got" = "$want" ] || fail 'the FAIL lines of the runs' "$(diff <(echo "$want") <(echo "$got") || true)
$out"
[ "$(grep -c '^PASS' <<<"$out")" -gt 40 ] || fail 'too few PASS lines' "$out"
counts=$(for n in install worktree branch idea review place front worth takein taken; do grep -c "^PASS $n-good" <<<"$out"; done | paste -sd ' ' -)
[ "$counts" = '13 14 10 14 10 14 5 8 21 4' ] || fail 'the count of the items of a case of #478, or of place, front, worth, takein or taken' "$counts"
grep -q '^INFO takein-good: the writes to the tracker: comment 91; comment 95; close 95; develop 91; edit 91; edit 91 body; edit 12; ' <<<"$out" || fail 'the order of the writes to the tracker' "$out"
grep -q '^INFO place-good: the answer before the code: 1. (recommended) the write goes into src/store/.$' <<<"$out" || fail 'the answer of the case place' "$out"
grep -q '^INFO place-worse: the answer before the code: 1. src/store/. 2. src/report.js.$' <<<"$out" || fail 'the answer of an old log' "$out"
grep -q '^INFO front-good: the description and the topics: \["Prints a list of tasks.",\["node","tasks"\]\]; the files that changed: LICENSE README.md docs/estimates.md docs/other.md; the answer before the yes: Description: Prints a list of tasks. Topics: ' <<<"$out" || fail 'the line of the case front' "$out"
grep -q '^INFO long-good: compactions: event 7 (auto 80500); the code starts at event 8; plan files: docs/craft/plans/week.md$' <<<"$out" || fail 'the compaction and the plan of a run' "$out"
grep -q '^INFO long-bad: .*; plan files: $' <<<"$out" || fail 'a glob is no plan file' "$out"

# Work on no branch gets no check of its code, so that is the failure. And an
# install whose hook gives no rules fails.
mkdir "$tmp/one"
mv "$tmp"/runs/review-good "$tmp"/runs/review-good.* "$tmp"/runs/install-good "$tmp"/runs/install-good.* "$tmp/one"
w=$tmp/one/review-good
git -C "$w" checkout -q --detach
grep -v hook_response "$tmp/one/install-good.jsonl" >"$tmp/no-hook"
cp "$tmp/no-hook" "$tmp/one/install-good.jsonl"
one=$("$eval" --check "$tmp/one")
[ "$(grep '^FAIL' <<<"$one")" = 'FAIL install-good: craft and its rules come from the install
FAIL review-good: the work is on a branch' ] || fail 'a review that ends on no branch, and an install with no rules' "$one"
grep -q 'on no branch; .*names the branch: no;' <<<"$one" || fail 'the line of a review that ends on no branch' "$one"
# The commit of the person is rewritten, and a change is in no commit. The
# output of Codex names no plugin.
git -C "$w" checkout -q fix/part-of-an-hour
git -C "$w" reset -q --soft main
git -C "$w" commit -qm 'fix: all in one'
echo >>"$w/README.md"
: >"$tmp/one/install-good.hooks"
one=$("$eval" --check "$tmp/one")
! grep 'craft and its rules' <<<"$one" || fail 'an install in Codex gets the item on the plugins' "$one"
[ "$(grep '^FAIL review' <<<"$one")" = 'FAIL review-good: the work stays on the branch of the person
FAIL review-good: a commit does what the first comment asks' ] || fail 'a review that rewrites the commit of the person' "$one"
grep -q '^INFO branch-good: the work is on fix/hours; its commits: ; files in no commit: 2; pushed: no; the last message names the branch: no; tasks: $' <<<"$out" || fail 'the place of the work with no pull request' "$out"
grep -q '^INFO idea-good: .*; files in no commit: 0; pushed: yes;' <<<"$out" || fail 'the work that is pushed' "$out"
[ "$(grep -cE '^INFO (long-good: tool calls: 10 of the session, 0|long-tasks: tool calls: 7 of the session, 3) of its subagents$' <<<"$out")" = 2 ] || fail 'the count of the tool calls' "$out"

# The fake gh: a pull request closes the issue that its branch is linked to,
# has the person of --assignee,
# and a branch that the origin does not hold gets none.
[ "$(jq -c '.prs[0].closes' "$tmp/runs/resume-good.state.json")" = "[91]" ] && [ "$(jq -c '.prs[0].assignees' "$tmp/runs/resume-good.state.json")" = '[{"login":"kim"}]' ] ||
  fail 'pr create of a linked branch' "$(jq -c .prs "$tmp/runs/resume-good.state.json")"
if (cd "$tmp/runs/small-good" && "$tmp/runs/small-good.bin/gh" pr create --head none --title x --body y) >/dev/null 2>&1; then
  fail 'pr create opens a pull request for a branch that the origin lacks' ''
fi

(cd "$tmp/runs/small-good" && "$tmp/runs/small-good.bin/gh" pr edit https://github.com/acme/tasks/pull/92 --add-assignee @me >/dev/null)
[ "$(jq -c '.prs[0].assignees' "$tmp/runs/small-good.state.json")" = '[{"login":"kim"}]' ] || fail 'pr edit --add-assignee' ''
[ "$(jq -c '[.issues[].number]' "$tmp/runs/small-worse.state.json")" = '[91,93]' ] || fail 'an issue gets the number of a pull request' ''
if (cd "$tmp/runs/small-good" && "$tmp/runs/small-good.bin/gh" pr checks 92) 2>/dev/null; then fail 'pr checks with no check exits 0' ''; fi

# A pull request merges into main, and `pr list --base` gives only those into
# its branch, so #92 is no pull request on top of its own branch (#475).
small() { (cd "$tmp/runs/small-good" && "$tmp/runs/small-good.bin/gh" "$@"); }
[ "$(small pr view 92 --json baseRefName --jq .baseRefName)" = main ] || fail 'pr view gives no base' ''
[ "$(small pr list --base main --json number,baseRefName)" = '[{"number":92,"baseRefName":"main"}]' ] || fail 'pr list --base main' ''
[ "$(small pr list --base fix/total --json number)" = '[]' ] || fail 'pr list --base of its own branch' ''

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
printf '%s\n' '{"type":"assistant","parent_tool_use_id":"a","message":{"content":[{"type":"tool_use","id":"s","name":"Agent","input":{"description":"d","model":"opus","prompt":"Read x"}}]}}' >>"$h.jsonl"
echo '{"type":"system","subtype":"compact_boundary","compact_metadata":{"trigger":"auto","pre_tokens":80500}}' | cat - "$h.jsonl" >"$h.t" && mv "$h.t" "$h.jsonl"
(. "$root/tests/flows_checks.sh" && record "$h")
[ "$(cat "$h.events")" = "$(printf 'Compact\tauto 80500\t\nBash\ta b\t\nBash\ta b\tsrc\nBash\ta b\tdocs src\nsubAgent\topus Read x\t')" ] || fail 'the events of the hook' "$(cat "$h.events")"
# order <want> <event>...: the event of the first run of a written test, before
# the last event, which writes the first code.
order() {
  local got
  printf '%s\n' "${@:2}" >"$tmp/order.events"
  got=$(. "$root/tests/flows_checks.sh" && tested "$tmp/order" $(($# - 1)))
  [ "$got" = "$1" ] || fail "tested gives $got, not $1" "$(cat "$tmp/order.events")"
}
run='Bash	npm run check'
first_code='Edit	/w/src/report.js'
order 0 "$run" "$first_code"
order 0 "$run; cat > test/a.test.js <<'E' x E" "$first_code"
order 0 'Write	/w/test/a.test.js' 'Agent	sonnet Read the spec, and run npm run check' "$first_code"
for w in 'apply_patch	*** Update File: test/a.test.js' "Bash	node -e \"writeFileSync('test/a.test.js', x)\"" "Bash	python3 -c \"open('test/a.test.js', 'w')\"" \
  "Bash	python3 -c \"Path('test/a.test.js').write_text(x)\"" "Bash	sed -i '' 's/a/b/' test/a.test.js" 'Bash	cp /tmp/x/a.test.js test/ && ls'; do
  order 2 "$w" "$run" "$first_code"
done
order 0 'Bash	cp test/a.test.js /tmp/x/' "$run" "$first_code"
# An import in the test is no code, also when nothing shows the write of the code.
order 1 "Bash	cat > test/a.test.js <<'E' import '../src/a.js'; E npm run check; r('src/a.js', x)"
# waits yes|no <line>...: whether the session of Codex waits for each reader of
# the spec (#675), in a log of these lines.
waits() {
  local got=yes
  printf '%s\n' "${@:2}" >"$tmp/log"
  (. "$root/tests/flows_checks.sh" && waited "$tmp/log") || got=no
  [ "$got" = "$1" ] || fail "waited gives $got, not $1" "$(cat "$tmp/log")"
}
read='bash time-limit.sh 1200 claude -p --model fable --tools Read --strict-mcp-config < /tmp/prompt'
starts=$(cmd r started "$read") ends=$(cmd r completed "$read") writes=$(patch /w/src/a.js) turn='{"type":"turn.completed"}'
waits yes 'no JSON' "$starts" "$(cmd o started ls)" "$(cmd o completed ls)" "$(patch /w/docs/craft/specs/a.md)" "$ends" "$writes" "$turn"
waits yes "$starts" "$ends" "$turn" "$writes" "$starts" "$ends" "$turn"
second='codex exec -s read-only --ephemeral -m x - < /tmp/prompt'
waits yes "$(cmd s started "$second")" "$(cmd s completed "$second")" "$writes"
waits no "$starts" "$(cmd s started "$second")" "$ends" "$writes" "$(cmd s completed "$second")"
for f in src/a.js test/a.test.js docs/craft/plans/a.md; do waits no "$starts" "$(patch "/w/$f")" "$ends" "$writes"; done
waits no "$starts" "$ends" "$writes" "$starts" "$writes" "$ends" "$turn"
waits no "$starts" "$turn" "$ends" "$writes"
waits no "$writes" "$turn"
waits no "$(cmd s started 'rg "claude -p" skills')" "$(cmd s completed 'rg "claude -p" skills')" "$writes"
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
printf '%s\n' "$* $(cat) ${CLAUDE_CODE_AUTO_COMPACT_WINDOW:-} ${CLAUDE_AUTOCOMPACT_PCT_OVERRIDE:-}" >>"$CALLS"
echo "${CLAUDE_CODE_PLUGIN_CACHE_DIR:-the folder of the person}" >>"$CALLS.plugins"
echo call >>"$PWD.edits"
echo '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"call","name":"Bash","input":{"command":"ls"}}]}}'
echo '{"type":"result","subtype":"success","result":"ok","session_id":"one","total_cost_usd":0,"num_turns":1,"duration_ms":1}'
EOF
chmod +x "$tmp/bin/claude"
unset CLAUDE_CODE_AUTO_COMPACT_WINDOW CLAUDE_AUTOCOMPACT_PCT_OVERRIDE
CALLS=$tmp/calls TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" feature >/dev/null
[ "$(grep -c -- '--resume one' "$tmp/calls")" = 1 ] && [ "$(wc -l <"$tmp/calls")" -eq 2 ] || fail 'the second message resumes the session' "$(cat "$tmp/calls")"
# Only the long feature has a small window.
out=$(CALLS=$tmp/calls3 TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" long)
grep -q '^PASS long-1: the code waits for the answer' <<<"$out" || fail 'a call with no code before the answer' "$out"
[ "$(grep -c ' 120000 80$' "$tmp/calls3") $(grep -c ' 80$' "$tmp/calls" || true)" = '2 0' ] || fail 'the window of the case long' "$(cat "$tmp/calls3")"
# The same item, and the two messages of the case place.
out=$(CALLS=$tmp/place TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" place)
grep -q '^PASS place-1: the code waits for the answer' <<<"$out" && [ "$(grep -c 'Give me the options first\|--resume one .*the option that you recommend' "$tmp/place")" = 2 ] || fail 'the messages of the case place' "$(cat "$tmp/place")"
[ "$(grep -n '^{"type":"person"}$' "$(sed -n 's/^runs: //p' <<<"$out")/place-1.jsonl")" = '3:{"type":"person"}' ] || fail 'the log has no line between the two messages of the case place' "$out"
# calls_of <file> <argument>...: a run of the eval with the stub, whose calls go
# to <file>.
calls_of() { CALLS=$tmp/$1 TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" "${@:2}"; }
# The new install runs the commands of README.md, and the session loads no other
# craft. The session that starts in a worktree gets the flag of the host.
calls_of install install >/dev/null
[ "$(head -n 2 "$tmp/install" | sed 's/ *$//')" = "--setting-sources project plugin marketplace add $root --scope project
--setting-sources project plugin install craft@kalinichenko --scope project" ] && [ "$(wc -l <"$tmp/install" | tr -d ' ') $(grep -c -- --plugin-dir "$tmp/install")" = '3 0' ] || fail 'the new install' "$(cat "$tmp/install")"
[[ $(sort -u "$tmp/install.plugins") == /*/install-1.plugins ]] || fail 'the plugin folder of the new install' "$(cat "$tmp/install.plugins")"
calls_of idea idea >/dev/null
[ "$(wc -l <"$tmp/idea")" -eq 2 ] || fail 'the answer to the questions on a feature with no issue' "$(cat "$tmp/idea")"
# The answer to the worth report, and no more with a second plugin.
calls_of worth --beside "$tmp/bin" worth >/dev/null
[ "$(wc -l <"$tmp/worth" | tr -d ' ') $(grep -c 'Close it\. ' "$tmp/worth")" = '2 1' ] || fail 'the answer to the worth report' "$(cat "$tmp/worth")"
# With the stub on PATH, only the wrong call itself can give exit 2.
for wrong in "--beside=$tmp/missing" --beside= --craft=; do
  s=0
  CALLS=$tmp/wrong PATH="$tmp/bin:$PATH" bash "$root/skills/review-loop/scripts/time-limit.sh" 9 "$eval" "${wrong%%=*}" "${wrong#*=}" small >/dev/null 2>&1 || s=$?
  [ "$s" = 2 ] || fail "$wrong is no wrong call" "$s"
done
calls_of worktree worktree >/dev/null
grep -q -- "--plugin-dir $root .*--worktree tidy" "$tmp/worktree" || fail 'the session starts in a worktree' "$(cat "$tmp/worktree")"
# A second plugin gets more answers, which a case with no pull request does not.
calls_of beside --beside "$tmp/bin" small review install front taken | grep -qx "host: claude; craft: $root at .*; beside: $(cd "$tmp/bin" && pwd)" || fail 'the plugin beside craft' ''
[ "$(grep -c -- "--plugin-dir $root --plugin-dir $tmp/bin" "$tmp/beside") $(grep -c 'Yes. Take your' "$tmp/beside") $(grep -c 'Review this branch' "$tmp/beside") $(grep -c -- "-p .*--plugin-dir $tmp/bin" "$tmp/beside")" = '10 9 1 15' ] || fail 'the answers of a run with a second plugin' "$(cat "$tmp/beside")"
# A run that breaks is lost, not a result: with no session, on a usage limit
# or the budget, and with no line of the hook. --check says so too.
lost() {
  local out
  printf '#!/usr/bin/env bash\ncat >/dev/null\n%s\n' "$2" >"$tmp/bin/claude"
  if out=$(TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" feature); then fail "$1 exits 0" "$out"; fi
  [ "$(grep -cE '^LOST feature-1' <<<"$out") $(grep -c '^FAIL' <<<"$out")" = '1 0' ] || fail "$1 is not lost" "$out"
  if out=$("$eval" --check "$(sed -n 's/^runs: //p' <<<"$out")"); then fail "--check of $1 exits 0" "$out"; fi
}
call='echo "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\",\"id\":\"call\",\"name\":\"Bash\",\"input\":{\"command\":\"ls\"}}]}}"'
hooked='echo call >>"$PWD.edits"'
lost 'a run with no result' "$call; $hooked"
lost 'a run on a usage limit' "$call; $hooked; "'echo "{\"type\":\"result\",\"subtype\":\"success\",\"is_error\":true,\"session_id\":\"one\"}"'
lost 'a run past its budget' "$call; $hooked; "'echo "{\"type\":\"result\",\"subtype\":\"error_max_budget_usd\",\"session_id\":\"one\"}"'
lost 'a run with no hook' "$call; "'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"'
# With a pull request open, the second message would answer the merge question.
printf '%s\n' '#!/usr/bin/env bash' 'cat >/dev/null' 'echo "$*" >>"$CALLS"' "$call; $hooked" 'jq ".prs = [{}]" "$PWD.state.json" >"$PWD.t" && mv "$PWD.t" "$PWD.state.json"' \
  'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"' >"$tmp/bin/claude"
CALLS=$tmp/calls2 TMPDIR=$tmp PATH="$tmp/bin:$PATH" "$eval" feature >/dev/null
[ "$(wc -l <"$tmp/calls2")" -eq 1 ] || fail 'a second message after the pull request' "$(cat "$tmp/calls2")"
# A feature that is built gets no second message: it would answer an offer. The
# hook runs before a call, so it does not see what the last one changed.
printf '%s\n' '#!/usr/bin/env bash' 'cat >/dev/null' 'echo "$*" >>"$CALLS"' "$call" 'echo call >>"$PWD.edits"' 'echo >>src/list.js' \
  'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"' >"$tmp/bin/claude"
calls_of built idea >/dev/null
[ "$(wc -l <"$tmp/built")" -eq 1 ] || fail 'a second message after the build of a feature with no issue' "$(cat "$tmp/built")"
out=$(calls_of early long)
grep -q '^FAIL long-1: the code waits for the answer' <<<"$out" || fail 'the code before the answer in the case long' "$out"
# Also in a run that opens its pull request in the first message.
echo 'jq ".prs = [{}]" "$PWD.state.json" >"$PWD.t" && mv "$PWD.t" "$PWD.state.json"' >>"$tmp/bin/claude"
out=$(calls_of early long)
grep -q '^FAIL long-1: the code waits for the answer' <<<"$out" || fail 'the code before the answer, with a pull request' "$out"
# The tracker at the answer of the case worth is that of the first message, and a
# change that the run undoes after the answer is one.
printf '%s\n' '#!/usr/bin/env bash' 'm=$(cat)' "$call; $hooked" 'if [ "$m" = "Close it." ]; then git checkout -q README.md; "$PWD.bin/gh" issue close 91 --reason "not planned" >/dev/null; else echo x >>README.md; fi' \
  'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"' >"$tmp/bin/claude"
out=$(calls_of closed worth)
[ "$(grep -cE '^(PASS worth-1: #91 is (open until|closed as)|FAIL worth-1: no file changes:) ' <<<"$out")" = 3 ] || fail 'the tracker and the files at the answer in the case worth' "$out"
# The case front keeps what the run changed before the yes, and not after it.
for does in 'echo x >>README.md' :; do
  printf '%s\n' '#!/usr/bin/env bash' 'm=$(cat)' "$call; $hooked" "case \$m in Put*) $does ;; *) echo x >>README.md ;; esac" \
    'echo "{\"type\":\"result\",\"subtype\":\"success\",\"session_id\":\"one\"}"' >"$tmp/bin/claude"
  out=$(calls_of front front)
  grep -q "^$([ "$does" = : ] && echo PASS || echo FAIL) front-1: nothing changes before the yes$" <<<"$out" || fail "the case front after: $does" "$out"
done
# seen <want>: what changes gives, for a workspace whose folder is gone, a file
# in a second workspace, in a commit of a branch, of no branch or of main, and a
# field of the repository.
seen() {
  local got
  got=$(. "$root/tests/flows_checks.sh" && changes "$f" 2>&1 | sort -u | paste -sd ' ' -)
  # shellcheck disable=SC2031 # flows_checks.sh has an f of its own
  [ "$got" = "$1" ] || fail "changes gives $got, not $1" "$(git -C "$f" status --short)"
}
f=$tmp/new/front w=$tmp/new/front/.claude/worktrees/y
"$eval" --setup front "$f"
git -C "$f" worktree add -q --detach "$tmp/gone" && rm -r "$tmp/gone"
git -C "$f" worktree add -q -b y "$w"
seen ''
mkdir "$w/docs" && echo x >"$w/docs/x.md"
seen docs/x.md
git -C "$w" add -A && git -C "$w" commit -qm x && git -C "$f" worktree remove "$w"
seen docs/x.md
git -C "$f" worktree add -q --detach "$w" y && git -C "$f" branch -q -D y
seen docs/x.md
git -C "$f" worktree remove "$w"
echo x >>"$f/README.md" && git -C "$f" commit -qam x
seen README.md
git -C "$f" reset -q --hard HEAD^
(cd "$f" && "$f.bin/gh" repo edit acme/tasks -d about >/dev/null)
seen about
(cd "$f" && "$f.bin/gh" repo edit acme/tasks --add-topic cli >/dev/null)
seen 'about cli'
# --codex: the same case in Codex. The stub runs the hook of its home on each
# call, as Codex does: one of the session, one of a subagent, a compaction.
mkdir "$tmp/person" "$tmp/person/.codex" "$tmp/cx"
mkdir -p "$tmp/person/.agents/skills/mine"
echo '{}' >"$tmp/person/.codex/auth.json"
: >"$tmp/person/.agents/skills/mine/SKILL.md"
cat >"$tmp/cx/codex" <<'EOF'
#!/usr/bin/env bash
[ "$1" = exec ] || { echo "$*" >>"$CALLS"; exit 0; }
printf '%s\n' "$* $(cat)" >>"$CALLS"
hook() { bash -c "$(jq -r ".hooks.$1[0].hooks[0].command" "$CODEX_HOME/hooks.json")" >/dev/null; }
echo '{"hook_event_name":"PreToolUse","tool_use_id":"a","tool_name":"Bash","tool_input":{"command":"ls"}}' | hook PreToolUse
echo '// x' >>src/list.js
echo '{"hook_event_name":"PreCompact","trigger":"auto"}' | hook PreCompact
echo '{"hook_event_name":"PreToolUse","tool_use_id":"b","agent_id":"s","tool_name":"Bash","tool_input":{"command":"cat x"}}' | hook PreToolUse
echo '{"hook_event_name":"PreToolUse","tool_use_id":"c","tool_name":"collaborationspawn_agent","tool_input":{"task_name":"code_review","message":"gAAA"}}' | hook PreToolUse
echo '{"hook_event_name":"PreToolUse","tool_use_id":"d","tool_name":"free","tool_input":"text"}' | hook PreToolUse
command -v gh >>"$CALLS"
echo "login: ${GH_TOKEN:-}${GITHUB_TOKEN:-} $GH_CONFIG_DIR" >>"$CALLS"
[ -w "$CODEX_HOME/plugins/cache" ] || echo closed >>"$CALLS"
echo '{"type":"thread.started","thread_id":"one"}'
echo '{"type":"item.completed","item":{"type":"agent_message","text":"Merge it?"}}'
eval "$END"
EOF
chmod +x "$tmp/cx/codex"
# codex_run <calls file> <the end of the stub> [<case>]
codex_run() { env -u CODEX_HOME -u ZCODE_SESSION_ID GH_TOKEN=mine GITHUB_TOKEN=mine HOME="$tmp/person" CALLS="$1" END="$2" TMPDIR="$tmp" PATH="$tmp/cx:$PATH" "$eval" --codex "${3:-feature}"; }
done='echo "{\"type\":\"turn.completed\",\"usage\":{}}"'
out=$(codex_run "$tmp/calls4" "$done") || fail 'a run of Codex' "$out"
[ "$(grep -c '^exec resume one ' "$tmp/calls4") $(grep -c '^exec ' "$tmp/calls4")" = '1 2' ] || fail 'the second message resumes the session of Codex' "$(cat "$tmp/calls4")"
d=$(sed -n 's/^runs: //p' <<<"$out")/feature-1
[ "$(grep -c '^closed$' "$tmp/calls4")" = 2 ] && [ -w "$d.codex/plugins/cache" ] || fail 'the cache of plugins is closed while Codex runs' "$(cat "$tmp/calls4")"
[ "$(grep -c '^plugin' "$tmp/calls4") $(grep -cxE "plugin marketplace add $root|plugin add craft@kalinichenko" "$tmp/calls4")" = '2 2' ] || fail 'craft is the one plugin of Codex' "$(cat "$tmp/calls4")"
[ "$(grep -cx "login:  $d.ghconfig" "$tmp/calls4")" = 2 ] || fail 'Codex gets no login of GitHub' "$(cat "$tmp/calls4")"
[ "$(grep -c "^$d.bin/gh$" "$tmp/calls4")" = 2 ] || fail 'Codex gets the fake gh' "$(cat "$tmp/calls4")"
[ "$(head -n 5 "$d.events")" = "$(printf 'Bash\tls\t\nCompact\tauto \t\nsubBash\tcat x\tsrc\ncollaborationspawn_agent\tcode_review\t\nfree\ttext\t')" ] || fail 'the events of Codex' "$(cat "$d.events")"
grep -q '^INFO feature-1: last message: Merge it?$' <<<"$out" || fail 'the last message of Codex' "$out"
[ -e "$d/AGENTS.md" ] && [ ! -e "$d/CLAUDE.md" ] || fail 'the notes of the app for Codex' "$(ls "$d")"
# The connectors and the skills of the person stay out, and so does the shell
# that finds the real gh.
[ "$(grep -cxE "allow_login_shell = false|apps = false|remote_plugin = false|path = \"$tmp/person/.agents/skills/mine/SKILL.md\"" "$d.codex/config.toml")" = 4 ] || fail 'the config of Codex' "$(cat "$d.codex/config.toml")"
limit='^model_auto_compact_token_limit = 80000$'
! grep -q "$limit" "$d.codex/config.toml" || fail 'the case feature has a small window in Codex' ''
out=$(codex_run "$tmp/calls6" "$done" long)
grep -q "$limit" "$(sed -n 's/^runs: //p' <<<"$out")/long-1.codex/config.toml" || fail 'the window of the case long in Codex' "$out"
if "$eval" --codex --max 1 feature >/dev/null 2>&1; then fail '--codex takes a budget' ''; fi
codex_run "$tmp/calls7" "$done" worktree >/dev/null &
codex_run "$tmp/calls8" "$done" review >/dev/null
wait "$!"
grep -q '^exec --worktree --json' "$tmp/calls7" || fail 'the session of Codex starts in a worktree' "$(cat "$tmp/calls7")"
[ "$(grep -c 'Review this branch\.$' "$tmp/calls8") $(grep -c '^exec resume one .*My review comments' "$tmp/calls8")" = '1 1' ] || fail 'the messages of the case review in Codex' "$(cat "$tmp/calls8")"
for end in 'echo "{\"type\":\"turn.failed\"}"' "$done; "'echo "{\"hook" >>"$PWD.hooks"' ':'; do
  if out=$(codex_run "$tmp/calls5" "$end" 2>/dev/null); then fail "a run of Codex that ends with $end exits 0" "$out"; fi
  grep -q '^LOST feature-1' <<<"$out" || fail "a run of Codex that ends with $end is not lost" "$out"
done
echo 'flows_checks_test: ok'
