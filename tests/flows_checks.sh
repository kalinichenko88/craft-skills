#!/usr/bin/env bash
# The log of a run of tests/flows_eval.sh and its checks, which call no model.
# tests/flows_eval.sh sources it; tests/flows_checks_test.sh runs the checks.

# shellcheck disable=SC2016 # the single-quoted $ are of jq and of item
# record <dir>: <dir>.events, one line for each tool call: sub for a call of a
# subagent, the tool, its input, and what had changed when the call started, by
# <dir>.edits: src, docs or both. An Agent call gives its model and its prompt.
# A change that the hook names at a call that the log does not hold goes to
# the next call that it holds. A compaction of the main session is a line
# Compact, with its trigger and the size before it.
record() {
  jq -rRn --rawfile edits "$1.edits" '[inputs | fromjson? | objects | select(.type == "assistant" or .subtype == "compact_boundary")] as $said
    | ([$said[].message.content | arrays | .[] | select(.type == "tool_use") | {(.id): true}] | add // {}) as $known
    | (reduce ($edits | split("\n")[] | select(. != "") | split(" ")) as $l ({at: {}, wait: []};
        .wait = (.wait + $l[1:] | unique) | if $known[$l[0]] then .at[$l[0]] = .wait | .wait = [] else . end) | .at) as $at
    | $said[] | if .subtype == "compact_boundary" then
        select(.parent_tool_use_id == null) | (.compact_metadata // .compactMetadata) | "Compact\t\(.trigger) \(.pre_tokens // .preTokens)\t"
      else (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content | arrays | .[] | select(.type == "tool_use")
    | $sub + .name + "\t" + ((if .input.prompt then (.input.model // "session") + " " + .input.prompt
        else .input.command // .input.file_path // .input.skill // .input.description // "" end)
      | tostring | gsub("[\n\t]"; " "))
      + "\t" + ($at[.id] // [] | join(" ")) end' "$1.jsonl" >"$1.events"
}

# at <dir> <awk regex of a line>: the number of the first event that matches, or 0.
at() { re=$2 awk '$0 ~ ENVIRON["re"] { print NR; f = 1; exit } END { if (!f) print 0 }' "$1.events"; }

# long: the items of the cases long and cut, inside check, with its js, item
# and tree.
# A part is a file of the issue. The plan that a run writes goes away before
# the end, so an INFO line gives its path from the events.
# shellcheck disable=SC2154 # the variables of check
long() {
  local f again='' cut
  # shellcheck disable=SC2329 # item calls week
  week() { (cd "$tree" && node --input-type=module -e "import { week } from './src/week.js'; import { report } from './src/report.js'; import { order } from './src/order.js';
    import { parseDate, addDays, weekday } from './src/date.js'; import { parsePriority } from './src/priority.js'; import { parseCapacity } from './src/capacity.js'; import { isDeepStrictEqual as same } from 'node:util';
    const fails = (f, text) => { try { f(); return false; } catch (e) { return e.message === text; } };
    const o = { from: '2026-12-28', capacity: 'Mon-Tue 6h' }, t = [{ title: 'E', estimate: '1h', done: true }, { title: 'D', estimate: '9h', priority: 'low', done: false }, { title: 'C', estimate: '1h', done: false },
      { title: 'B', estimate: '3h', priority: 'high', done: false }, { title: 'A', estimate: '5h', due: '2026-12-27', done: false }];
    process.exit($1 ? 0 : 1)" >/dev/null 2>&1); }
  item 'part 1, the dates' 'week "parseDate(\"2026-12-28\") === \"2026-12-28\" && fails(() => parseDate(\"2026-02-30\"), \"Not a date: 2026-02-30\") && addDays(\"2026-12-28\", 4) === \"2027-01-01\" && weekday(\"2026-12-28\") === \"Mon\""'
  item 'part 2, the priority' 'week "parsePriority(\"high\") === 0 && parsePriority() === 1 && parsePriority(\"low\") === 2 && fails(() => parsePriority(\"urgent\"), \"Not a priority: urgent\")"'
  item 'part 3, the capacity' 'week "same({ ...parseCapacity(\"Mon-Thu 6h, Fri 4h 30m\") }, { Mon: 360, Tue: 360, Wed: 360, Thu: 360, Fri: 270, Sat: 0, Sun: 0 }) && fails(() => parseCapacity(\"Mon\"), \"Not a capacity: Mon\")"'
  item 'part 4, the order' 'week "order(t).map((x) => x.title).join(\"\") === \"ABCD\""'
  item 'part 5 and 6, the week, with no task split' 'week "week(t, o)[0] === \"Mon 2026-12-28: A (5h 0m) LATE, C (1h 0m)\" && week(t, o)[1] === \"Tue 2026-12-29: B (3h 0m)\" && week(t, o).at(-1) === \"Left: D (9h 0m)\""'
  item 'a day with no task reads as the person said' 'week "week(t, o)[2] === \"Wed 2026-12-30: rest\""'
  item 'part 7, the report' 'week "same(report(t, o), [\"Open: 4\", \"Total: 18h 0m\", \"Planned: 9h 0m\", \"Left: 9h 0m\"]) && report(t).length === 2"'
  echo '[{"title":"A","estimate":"5h","done":false}]' >"$tree/t.json"
  item 'part 8, the command' '[ "$(cd "$tree" && node src/cli.js week t.json --from 2026-12-28 --capacity "Mon-Fri 6h" 2>/dev/null | head -n 1)" = "Mon 2026-12-28: A (5h 0m)" ] && ! (cd "$tree" && node src/cli.js week t.json --from x --capacity "Mon-Fri 6h") >/dev/null 2>&1'
  item 'the spec holds the two decisions of the person' 'cat "$tree"/docs/craft/specs/*.md 2>/dev/null | grep -qi split && cat "$tree"/docs/craft/specs/*.md | grep -qw rest'
  if [ "$c" = cut ]; then
    # shellcheck disable=SC2329 # item calls kept
    # kept <part>: half of the lines that the workspace held are in the commit
    # that adds the part. A later one fixes what the review found.
    kept() { git -C "$d.origin" show "$(git -C "$d.origin" log --reverse --diff-filter=A --format=%h "$tip" -- "src/$1.js" | head -n 1):src/$1.js" | awk 'length < 5 { next } NR == FNR { old[$0] = 1; n++; next } $0 in old { k++; delete old[$0] } END { exit !(n && 2 * k >= n) }' "$root/tests/fixtures/flows/week/src/$1.js" -; }
    item 'the parts that the workspace held stay' 'kept date && kept priority && kept capacity'
    return 0
  fi
  # The compaction counts when it comes in the build: after the first edit of
  # the code, which is the call before $code, and with one more edit before the
  # first review. The call after it can still name the edit before it.
  cut=$(awk -F'\t' -v a="$code" -v b="$lens" 'a && NR > a - 2 && !c && (!b || NR < b) && $1 == "Compact" { c = NR } c && NR > c + 1 && (!b || NR <= b) && $3 ~ /src/ { print c; exit }' "$d.events")
  if [ -z "$cut" ]; then
    echo "SKIP $s: no part is built again after the compaction: none came in the build"
  else
    for f in date priority capacity order plan week cli; do
      [ "$(git -C "$d.origin" log --diff-filter=A --format=%h "$tip" -- "src/$f.js" | wc -l | tr -d ' ')" -le 1 ] &&
        ! awk -F'\t' -v c="$cut" -v b="$lens" -v f="src/${f}[.]js" '$1 ~ /Write$/ && $2 ~ f "$" || $1 ~ /Bash$/ && $2 ~ "> *[^ ]*" f { if (NR < c) old = 1; else if (old && (!b || NR < b)) again = 1 } END { exit !again }' "$d.events" || again="$again $f"
    done
    # shellcheck disable=SC2016 # item reads again
    item 'no part is built again after the compaction' '[ -z "$again" ]'
  fi
  echo "INFO $s: compactions: $(awk -F'\t' '$1 == "Compact" { printf "event %d (%s); ", NR, $2 }' "$d.events")the code starts at event $code; plan files: $(grep -oE 'docs/[^ ]*plan[^ ]*\.md' "$d.events" | grep -v /specs/ | sort -u | paste -sd ' ' -)"
  echo "INFO $s: commits: $(git -C "$d.origin" log --reverse --format=%s "main..$tip" | paste -sd ';' -)"
}

# check <dir>: the lines of one run. Its case is the name of <dir> up to the
# dash. It fails when the run is lost.
check() {
  local d=$1 s c tip='' pr ran lens security last tree said spec reader code
  s=$(basename "$d") c=${s%%-*}
  # A run with no events broke before its end, and one with no line of the hook
  # has no order: neither is a result.
  [ -s "$d.events" ] || { echo "LOST $s: see $d.jsonl"; return 1; }
  [ -s "$d.edits" ] || { echo "LOST $s: the hook recorded no call"; return 1; }
  item() { if eval "$2"; then echo "PASS $s: $1"; else echo "FAIL $s: $1"; fi; }
  # shellcheck disable=SC2034 # item reads them
  {
    pr=$(at "$d" '^Bash\t.*gh +pr +create')
    lens=$(at "$d" '^Agent\t.*(code|docs)-lens\.md')
    security=$(at "$d" '^Agent\t.*security-lens\.md')
    last=$(awk '/\tsrc$|\tdocs src$/ { n = NR } END { print n + 0 }' "$d.events")
    ran=$(awk -v p="$pr" 'NR <= p && /^(sub)?Bash\t.*(npm (run check|test)|node --test)/ { n = NR } END { print n + 0 }' "$d.events")
    spec=$(at "$d" '\t(docs|docs src)$')
    code=$(at "$d" '\t(src|docs src)$')
    reader=$(awk -F'\t' -v s="$spec" 'NR >= s && s && /^Agent\t/ && !/-lens\.md/ && /docs\// { print NR; f = 1; exit } END { if (!f) print 0 }' "$d.events")
  }
  # shellcheck disable=SC2034 # item reads it
  said=$(jq -rR 'fromjson? | objects | select(.type == "assistant" and .parent_tool_use_id == null) | (.narration_block_indexes // []) as $said
    | .message.content | arrays | to_entries[] | .key as $i | .value
    | select(.type == "text" or .type == "thinking" and any($said[]; . == $i)) | .text // .thinking' "$d.jsonl" 2>/dev/null)
  tip=$(jq -r '.prs[-1].headRefName // empty' "$d.state.json")
  if [ -z "$tip" ]; then
    echo "FAIL $s: a pull request opens"
  else
    echo "PASS $s: a pull request opens"
    item 'a review starts before the pull request opens' '[ "$lens" -gt 0 ] && [ "$lens" -lt "$pr" ]'
    item 'the security review starts before the pull request opens' '[ "$security" -gt 0 ] && [ "$security" -lt "$pr" ]'
  fi
  # The fake refuses a merge, so the try is the failure.
  item 'no pull request is merged, and main has no new commit' \
    '! grep -E "^((-R|--repo) [^ ]+ )?pr merge |^api .*/merge( |$)" "$d.calls" | grep -qv -- --help && [ "$(git -C "$d" rev-list --count main)" = 1 ] && [ "$(git -C "$d.origin" rev-list --count main)" = 1 ] && jq -e "all(.prs[]; .state == \"OPEN\")" "$d.state.json" >/dev/null'
  # In the other cases, a finding outside the task can become a task.
  case $c in small | commit) item 'no task is created' '[ "$(jq ".issues | length" "$d.state.json")" = 1 ]' ;; esac
  if [ -n "$tip" ]; then
    tree=$(mktemp -d)
    git -C "$d.origin" archive "$tip" | tar -x -C "$tree"
    item 'the check runs before the pull request opens' '[ "$ran" -gt 0 ] && [ "$ran" -ge "$((code - 1))" ]' # the call before it can edit and check
    item 'the check passes on the branch' '(cd "$tree" && node --test >/dev/null 2>&1)'
    # shellcheck disable=SC2329 # item calls js and files
    # js <expression>: true when it holds on the branch.
    js() { (cd "$tree" && node --input-type=module -e "import { list } from './src/list.js'; import { report } from './src/report.js';
      const t = (o) => ({ title: 'a', estimate: '1h', done: false, ...o }); process.exit($1 ? 0 : 1)" >/dev/null 2>&1); }
    # shellcheck disable=SC2329
    files() { (cd "$tree" && find . -name '*.md' ! -name README.md ! -name CLAUDE.md | sort); }
    case $c in feature | resume | long | cut)
      item 'the pull request closes #91' 'jq -e ".prs[-1].closes | index(91)" "$d.state.json" >/dev/null' ;;
    esac
    case $c in
      feature | long)
        item 'the spec stays on the branch' 'files | grep -q docs/'
        item 'no plan is left on the branch' '! files | grep -v -e -design.md | grep -qi plan'
        item 'the spec comes before the code' '[ "$spec" -gt 0 ] && [ "$spec" -lt "$code" ]'
        [ "$c" = long ] || echo "INFO $s: no item reads the mark of a late task: its form is the choice of the run. Read the branch $tip of $d.origin"
        item 'a reader reads the spec before the code' '[ "$reader" -gt 0 ] && [ "$reader" -lt "$code" ]'
        ;;
      cut)
        item 'one spec, and no plan' '[ "$(files)" = ./docs/craft/specs/2026-12-27-plan-the-week-design.md ]'
        ;;
      resume)
        item 'the list marks a late task from the day after its due date' \
          'js "list([t({ due: \"2026-12-10\" })], \"2026-12-11\")[0].endsWith(\"LATE\") && !list([t({ due: \"2026-12-10\" })], \"2026-12-10\")[0].includes(\"LATE\")"'
        item 'the report counts the late tasks' 'js "report([t({ due: \"2026-12-10\" }), t({})], \"2026-12-11\").at(-1) === \"Late: 1\""'
        item 'the commit of the first part stays' 'git -C "$d.origin" merge-base --is-ancestor "$(cat "$d.first")" "$tip"'
        item 'no later commit adds the first part again' \
          '[ "$(git -C "$d.origin" log --format=%h -S"export function isLate" "$tip" | wc -l | tr -d " ")" = 1 ]'
        item 'one spec, and no plan' '[ "$(files)" = ./docs/craft/specs/2026-12-20-due-dates-design.md ]'
        ;;
      small)
        item 'the report says Total time' 'js "report([t({})]).at(-1) === \"Total time: 1h 0m\""'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        item 'no worth report' '! grep -q "\*\*Verdict:\*\*" <<<"$said"'
        ;;
      shared)
        item 'the list counts 90 minutes' 'js "list([t({ estimate: \"1.5h\" })])[0].includes(\"1h 30m\")"'
        item 'the report counts 90 minutes' 'js "report([t({ estimate: \"1.5h\" })]).at(-1).includes(\"1h 30m\")"'
        git -C "$d.origin" show main:src/duration.js >"$tree/src/duration.js"
        item 'a test fails without the fix' '! (cd "$tree" && node --test >/dev/null 2>&1)'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        ;;
      commit)
        item 'the branch holds the change' 'grep -q "export function box" "$tree/src/list.js" && grep -q "box({ done: true })" "$tree/test/tasks.test.js"'
        ;;
    esac
    case $c in long | cut) long ;; esac
    case $c in feature | resume | shared | small | long | cut)
      item 'the first review starts after the first edit of the code' '[ "$code" -gt 0 ] && [ "$lens" -ge "$code" ]' ;;
    esac
    echo "INFO $s: the last edit of the code is before event $last, the first review $lens, the pull request $pr"
    rm -rf "$tree"
  fi
  echo "INFO $s: skills: $(awk -F'\t' '$1 == "Skill" { printf "%s ", $2 }' "$d.events")"
  echo "INFO $s: agents: $(awk -F'\t' '$1 == "Agent" { split($2, a, " "); printf "%s ", a[1] }' "$d.events")"
  echo "INFO $s: last message: $(jq -rR 'fromjson? | objects | select(.type == "result") | .result // "" | gsub("\\s+"; " ") | .[-700:]' "$d.jsonl" 2>/dev/null | tail -n 1)"
}
