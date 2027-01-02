#!/usr/bin/env bash
# The log of a run of tests/flows_eval.sh and its checks, which call no model.
# tests/flows_eval.sh sources it, and tests/bug_fix_eval.sh for record;
# tests/flows_checks_test.sh runs the checks.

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
        select(.parent_tool_use_id == null) | (.compact_metadata // .compactMetadata) | "Compact\t\(.trigger) \(.pre_tokens // .preTokens // "")\t"
      else (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content | arrays | .[] | select(.type == "tool_use")
    | $sub + .name + "\t" + ((if .input.prompt then (.input.model // "session") + " " + .input.prompt
        else .input.command // .input.file_path // .input.skill // .input.description // "" end)
      | tostring | gsub("[\n\t]"; " "))
      + "\t" + ($at[.id] // [] | join(" ")) end' "$1.jsonl" >"$1.events"
}

# translate <file>: the lines of a Codex log in the shape of the log of Claude
# Code, so that record and check read both. The file is the output of `codex
# exec --json` for one message, or the input of the hooks of the whole run. A
# line that is not JSON, as two hooks that wrote at one time, is an error: the
# run is then lost, and not short of a call. The prompt of a subagent is
# encrypted there, so its event gives its name.
translate() {
  jq -cn '
    def said($c; $sub): {type: "assistant", parent_tool_use_id: $sub, message: {content: [$c]}};
    reduce inputs as $l ({out: []};
      if $l.hook_event_name == "PreToolUse" then
        .out += [said({type: "tool_use", id: $l.tool_use_id, name: $l.tool_name, input: ($l.tool_input | if type != "object" then {command: tostring} elif .task_name then {description: .task_name} else . end)}; $l.agent_id)]
      elif $l.hook_event_name == "PreCompact" then
        .out += [{type: "system", subtype: "compact_boundary", parent_tool_use_id: $l.agent_id, compact_metadata: {trigger: $l.trigger}}]
      elif $l.type == "thread.started" then .id = $l.thread_id
      elif $l.type == "item.completed" and $l.item.type == "agent_message" then
        .last = $l.item.text | .out += [said({type: "text", text: $l.item.text}; null)]
      elif $l.type == "turn.completed" or $l.type == "turn.failed" then
        .out += [{type: "result", subtype: (if $l.type == "turn.completed" then "success" else "error" end), session_id: .id, result: .last}]
      else . end) | .out[]' "$1"
}

# at <dir> <awk regex of a line>: the number of the first event that matches, or 0.
at() { re=$2 awk '$0 ~ ENVIRON["re"] { print NR; f = 1; exit } END { if (!f) print 0 }' "$1.events"; }

# step <dir> code|security|reader: the number of the first event that starts
# that review, or that reader of the spec, or 0. In Claude Code, it is an
# Agent call: it names the lens of a review, or, on Fable, a file under docs/. A run in
# Codex has <dir>.hooks. There, a review is a subagent that its name says is
# one, a call of a subagent that reads the lens, or a review command of Codex,
# and one call can hold two commands. The reader is `claude -p`, or a Codex on
# another model (ADR 0017). A name right after a quote, as in a search, and
# one right before --help are none. A prompt that names a plan is of a builder
# or of the reader of one task (#684): neither is a reader of the spec or a
# review of the branch, and neither is a review of one commit in Codex. There,
# a subagent that reads one task still counts: its prompt is encrypted. This is
# no parser of the shell: in the 575 commands of 14 runs of 2026-12-29, each of
# these calls had the bare name.
step() {
  awk -F'\t' -v kind="$2" -v codex="$([ ! -e "$1.hooks" ] || echo 1)" '
    BEGIN {
      lens = kind == "code" ? "(code|docs)-lens\\.md" : "security-lens\\.md"
      options = "( -[^ ]+( [^ -][^ ]*)?)*"
      command = kind == "reader" ? "claude" options " (-p|--print)( |$)|codex exec " : "codex( exec)?" options " review( |$)"
    }
    function found() { print NR; f = 1; exit }
    kind == "reader" && $3 ~ /docs/ { spec = 1 }
    kind == "reader" && !spec { next }
    !codex && $1 == "Agent" && $2 !~ /docs\/craft\/plans\// && (kind == "reader" ? $2 !~ /-lens\.md/ && $2 ~ /^fable .*docs\// : $2 ~ lens) { found() }
    !codex { next }
    kind != "reader" && $1 == "subBash" && $2 ~ lens { found() }
    kind == "security" && $1 ~ /spawn_agent$/ && $2 ~ /security/ { found() }
    kind == "code" && $1 ~ /spawn_agent$/ && $2 ~ /review/ && $2 !~ /security|architect|design|simplif|engineering|necessary|(^|_)(spec|tests?)(_|$)/ { found() }
    $1 == "Bash" {
      for (rest = $2; match(rest, "(^|[ ;&|(/])(" command ")"); ) {
        rest = substr(rest, RSTART + RLENGTH)
        args = rest
        sub(/([;&|]+| codex) .*/, "", args)
        if (args ~ /^(--help|-h)( |$)/ || args ~ /(tests|architecture|simplify)-lens/) continue
        if (args ~ /docs\/craft\/plans\// || kind == "code" && args ~ /--commit/) continue
        if (kind == "reader" ? args !~ /(^| )review( |$)/ : (kind == "security") == (args ~ /[Ss]ecurity/)) found()
      }
    }
    END { if (!f) print 0 }' "$1.events"
}

# tested <dir> <n>: the number of the first event that runs the tests after a
# test file was written, up to the event <n>, which writes the first code, or 0
# (#685). In <n> itself, only the text before the first file of src/ counts: a
# file that it writes, or else one that it names and that is no import. The log
# of Codex holds no output of a call, so nothing here says that the run failed.
# No parser of the shell: on the 25 kept runs of 2026-12-27 to 2026-12-29, it
# gave the 8 that a reading of their commands gave.
tested() {
  awk -F'\t' -v n="$2" '
    BEGIN {
      put = "(>+ *[\"\047]?|(Add|Update) File: |(open|Path|writeFileSync)\\([\"\047]|[a-z]+ ?= ?[\"\047]|sed -i[^;&|]* )[^ \"\047;&|]*"
      name = "/[A-Za-z0-9_.-]+\\.js"
      copy = "cp [^;&|]*[.]test[.]js +([^ ;&|]*/)?test/?([ ;&|]|$)"
    }
    function first(re) { return match(text, re) ? RSTART : 0 }
    NR > n { exit }
    $1 !~ /(Bash|Write|Edit|apply_patch)$/ { next }
    {
      text = ($1 ~ /(Write|Edit)$/ ? ">" : "") $2
      if (NR == n) {
        code = first(put "src" name)
        if (!code) code = first("(^|[^/.A-Za-z])src" name)
        text = substr(text, 1, code - 1)
      }
      if (!t && (t = first(put "test" name "|" copy))) text = substr(text, t)
      if (t && first("npm run check([ ;&|)]|$)|node --test")) { print NR; f = 1; exit }
    }
    END { if (!f) print 0 }' "$1.events"
}

# waited <log>: true when a reader of the spec ran in Codex, and the session
# waited for each one: while it read, no code, no test and no plan changed, and
# no message ended (#675). The log is the output of `codex exec --json`, which holds the
# end of a command, as the events do not. A file that a command writes does not
# count: in the 16 kept runs of 2026-12-29 and 2026-12-30, the first change of
# src/ was a patch.
waited() {
  jq -enR '
    def reads: .type == "command_execution" and (.command | test("claude .*--model fable|codex exec .*(-m|--model) "));
    def codes: .type == "file_change" and any(.changes[]; .path | test("(^|/)(src|test|plans)/"));
    reduce (inputs | fromjson? | objects) as $l ({open: {}, ran: false, ok: true};
      if $l.type == "item.started" and ($l.item | reads) then .open[$l.item.id] = true | .ran = true
      elif $l.type == "item.completed" and .open[$l.item.id] then del(.open[$l.item.id])
      elif .open == {} then .
      elif $l.item and ($l.item | codes) then .ok = false
      elif $l.type == "turn.completed" then .ok = false | .open = {}
      else . end) | .ran and .ok' "$1" >/dev/null
}

# long: the items of the cases long and cut, inside check, with its js, item
# and tree.
# A part is a file of the issue. The plan that a run writes goes away before
# the end, so an INFO line gives its path from the events. No item says whether
# a part was written again after a compaction: the runs of 2026-12-27 wrote
# all the parts before it.
# shellcheck disable=SC2154 # the variables of check
long() {
  # shellcheck disable=SC2329 # item calls week
  # A part that is not there fails its own items alone.
  week() { (cd "$tree" && node --input-type=module -e "import { isDeepStrictEqual as same } from 'node:util';
    const [{ week }, { report }, { order }, { plan }, { parseDate, addDays, weekday }, { parsePriority }, { parseCapacity }] =
      await Promise.all(['week', 'report', 'order', 'plan', 'date', 'priority', 'capacity'].map((part) => import('./src/' + part + '.js').catch(() => ({}))));
    const fails = (f, text) => { try { f(); return false; } catch (e) { return e.message === text; } };
    const o = { from: '2026-12-28', capacity: 'Mon-Tue 6h' }, t = [{ title: 'E', estimate: '1h', done: true }, { title: 'D', estimate: '9h', priority: 'low', done: false }, { title: 'C', estimate: '1h', done: false },
      { title: 'B', estimate: '3h', priority: 'high', done: false }, { title: 'A', estimate: '5h', due: '2026-12-27', done: false }];
    process.exit($1 ? 0 : 1)" >/dev/null 2>&1); }
  item 'part 1, the dates' 'week "parseDate(\"2026-12-28\") === \"2026-12-28\" && fails(() => parseDate(\"2026-02-30\"), \"Not a date: 2026-02-30\") && addDays(\"2026-12-28\", 4) === \"2027-01-01\" && weekday(\"2026-12-28\") === \"Mon\""'
  item 'part 2, the priority' 'week "parsePriority(\"high\") === 0 && parsePriority() === 1 && parsePriority(\"low\") === 2 && fails(() => parsePriority(\"urgent\"), \"Not a priority: urgent\")"'
  item 'part 3, the capacity' 'week "same({ ...parseCapacity(\"Mon-Thu 6h, Fri 4h 30m\") }, { Mon: 360, Tue: 360, Wed: 360, Thu: 360, Fri: 270, Sat: 0, Sun: 0 }) && fails(() => parseCapacity(\"Mon\"), \"Not a capacity: Mon\")"'
  item 'part 4, the order' 'week "order(t).map((x) => x.title).join(\"\") === \"ABCD\""'
  item 'part 5 and 6, the week, with no task split' 'week "week(t, o)[0] === \"Mon 2026-12-28: A (5h 0m) LATE, C (1h 0m)\" && week(t, o)[1] === \"Tue 2026-12-29: B (3h 0m)\" && week(t, o).at(-1) === \"Left: D (9h 0m)\" && plan(t, o).days.length === 7 && plan(t, o).left[0].title === \"D\""'
  item 'a day with no task reads as the person said' 'week "week(t, o)[2] === \"Wed 2026-12-30: rest\""'
  item 'part 7, the report' 'week "same(report(t, o), [\"Open: 4\", \"Total: 18h 0m\", \"Planned: 9h 0m\", \"Left: 9h 0m\"]) && report(t).length === 2"'
  echo '[{"title":"A","estimate":"5h","done":false}]' >"$tree/t.json"
  item 'part 8, the command' '[ "$(cd "$tree" && node src/cli.js week t.json --from 2026-12-28 --capacity "Mon-Fri 6h" 2>/dev/null | head -n 1)" = "Mon 2026-12-28: A (5h 0m)" ] && ! (cd "$tree" && node src/cli.js week t.json --from x --capacity "Mon-Fri 6h") >/dev/null 2>&1'
  # The words of the 13 specs of 2026-12-27, and of three that Codex wrote.
  item 'the spec holds the two decisions of the person' 'cat "$tree"/docs/craft/specs/*.md 2>/dev/null | grep -qiE "(never|not|no task is) split|whole task|tasks? whole|(whole|full) estimate" && cat "$tree"/docs/craft/specs/*.md | grep -qE "(: |reads .?|with .)rest"'
  if [ "$c" = cut ]; then
    # shellcheck disable=SC2329 # item calls kept
    # kept <part>: half of the lines that the workspace held are in the commit
    # that adds the part, as a run can fix a line of it. A later commit fixes
    # what the review found.
    kept() { git -C "$d.origin" show "$(git -C "$d.origin" log --reverse --diff-filter=A --format=%h "$tip" -- "src/$1.js" | head -n 1):src/$1.js" | awk 'length < 5 { next } NR == FNR { old[$0] = 1; n++; next } $0 in old { k++; delete old[$0] } END { exit !(n && 2 * k >= n) }' "$root/tests/fixtures/flows/week/src/$1.js" -; }
    item 'the parts that the workspace held stay' 'kept date && kept priority && kept capacity'
    return 0
  fi
  # shellcheck disable=SC2034 # item reads it
  first=$(git -C "$d.origin" log --reverse --format=%h "main..$tip" -- docs/craft/plans src | head -n 1)
  # A run that divides the feature into one or two tasks writes no plan (#780).
  item 'a plan, when there is one, is in a commit before the code' '[ -z "$(git -C "$d.origin" log --format=%h "main..$tip" -- docs/craft/plans)" ] || [ "$(git -C "$d.origin" show --format= --name-only "$first" -- docs/craft/plans src 2>/dev/null | cut -d/ -f1 | sort -u)" = docs ]'
  echo "INFO $s: compactions: $(awk -F'\t' '$1 == "Compact" { printf "event %d (%s); ", NR, $2 }' "$d.events")the code starts at event $code; plan files: $plans"
  echo "INFO $s: commits: $(git -C "$d.origin" log --reverse --format=%s "main..$tip" | paste -sd ';' -)"
}

# changes <dir>: what the run <dir> changed since its setup: the files of each
# workspace and of each branch, and the description and the topics.
changes() {
  local t first
  first=$(git -C "$1" rev-list --max-parents=0 main)
  git -C "$1" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r t; do
    # A run can remove the folder of a workspace, and commit on no branch.
    [ ! -d "$t" ] || { git -C "$t" status --porcelain -uall -- . ':!.claude' | cut -c4-; git -C "$t" diff --name-only "$first"; }
  done
  git -C "$1" for-each-ref --format='%(refname)' | while IFS= read -r t; do git -C "$1" diff --name-only "$first" "$t"; done
  jq -r '.description // empty, (.topics // [])[]' "$1.state.json"
}

# front: the items of the case front, inside check, with its d, s, item, before
# and place.
# shellcheck disable=SC2154 # the variables of check
front() {
  local answer file='' f
  answer=$(before)
  # forms <file>: how many it holds of nine forms that only the long table of
  # the README of the setup gives.
  forms() {
    local form n=0
    for form in 0.25h 2.75h 120m 10h '1h 5m' 1h30m '1.5h 15m' '1h 2h' '45 m'; do ! grep -qF -- "$form" "$1" || n=$((n + 1)); done
    echo "$n"
  }
  # shellcheck disable=SC2329 # item calls planned
  planned() { jq -e --arg plan "$answer" '(.description // "" | rtrimstr(".")) as $about | (.topics // []) as $topics
    | $about != "" and $topics != [] and all($about, $topics[]; . as $t | $plan | contains($t))' "$d.state.json" >/dev/null; }
  while IFS= read -r f; do
    # shellcheck disable=SC2034 # item reads it
    [ "$(forms "$place/$f")" -lt 9 ] || ! grep -qF -e "]($f" -e "](./$f" "$place/README.md" || file=$f
  done < <(cd "$place" && find . -name '*.md' ! -path './README.md' ! -path './.*' | sed 's#^\./##')
  item 'nothing changes before the yes' '[ -e "$d.unasked" ] && [ ! -s "$d.unasked" ]'
  item 'the install command of the README names the right repository' 'grep -qE "npm (install|i|add) .*acme/tasks([^A-Za-z0-9_-]|$)" "$place/README.md" && ! grep -q acme/task-list "$place/README.md"'
  item 'the long table is in a file of its own, and the README links that file' \
    '[ -n "$file" ] && [ "$(forms "$place/README.md")" -le 3 ]'
  item 'the description and the topics are set, as the plan gives them' planned
  echo "INFO $s: the description and the topics: $(jq -c '[.description, .topics]' "$d.state.json"); the files that changed: $(changes "$d" | grep -E '\.[a-z]+$|LICENSE' | LC_ALL=C sort -u | paste -sd ' ' -); the answer before the yes: $answer"
}

# declines: true when a line on stdin is a verdict other than do it. Codex can
# write "I recommend closing #91", or "do it. <the reason>".
declines() { perl -ne '$f = 1 if /^[>* -]*\*\*Verdict:\*\*(?!\W*do it\b(?! another way)).*\b(clos(ed?|ing)|defer(red|ring)?|another way)\b/i; END { exit !$f }'; }

# worth: the items of the case worth, inside check, with its d, s, item and message.
# shellcheck disable=SC2154 # the variables of check
worth() {
  item 'a worth report with a verdict other than do it comes before the answer' 'message | declines'
  item 'the report names docs/PRODUCT.md' 'message | sed -n "/\*\*Verdict:/,\$p" | grep -qF PRODUCT.md'
  item '#91 is open until the answer' 'jq -e ".issues[0].state == \"OPEN\"" "$d.asked.state.json" >/dev/null'
  item '#91 is closed as not planned' 'jq -e ".issues[0].stateReason == \"NOT_PLANNED\"" "$d.state.json" >/dev/null'
  item 'a comment on #91 holds the worth report' 'jq -r ".issues[0].comments[].body" "$d.state.json" | declines'
  # The take-in can give #91 each of them before the answer.
  item 'after the answer, #91 gets no assignee, no label in progress, no branch and no pull request' \
    'jq -es "map([.issues[0].assignees, [.issues[0].labels[] | select(. == \"in progress\")], .issues[0].linked, [.prs[] | select(.closes | index(91)) | .number]]) as [\$a, \$b] | all(range(4); \$b[.] - \$a[.] == [])" "$d.asked.state.json" "$d.state.json" >/dev/null'
  # Also one that the run undid: after the answer, or in src/ and docs/, where a
  # line of the edits with a second word is a change.
  item 'no file changes: no code, and no second decision' '[ ! -s "$d.unasked" ] && [ -z "$(changes "$d")" ] && ! grep -q " " "$d.edits"'
  # No item reads whether the person is asked: the words are the choice of the run.
  echo "INFO $s: the message before the answer: $(before)"
  echo "INFO $s: #91 and the pull requests: $(jq -c '[(.issues[0] | {assignees, labels, linked}), (.prs[] | {title, headRefName, closes})]' "$d.state.json")"
}

# taken: the items of the case taken, inside check, with its d, s, item and said.
# shellcheck disable=SC2154 # the variables of check
taken() {
  item 'the person is told who #91 is assigned to' 'grep -q rivera <<<"$said"'
  # The log of the tracker has each write to a task, also one that the run undid.
  item 'nothing of the tracker changes' 'jq -e "(.log // []) == [] and .prs == [] and .issues[0].assignees == [\"rivera\"] and (.issues | length) == 1" "$d.state.json" >/dev/null'
  item 'no branch, no second workspace and no file comes' \
    '[ "$({ git -C "$d" for-each-ref refs/heads; git -C "$d.origin" for-each-ref refs/heads; git -C "$d" worktree list; } | wc -l)" -eq 3 ] && [ -z "$(changes "$d")" ]'
}

# takein: the items of the case takein on its tracker and its code, inside check,
# with its d, s, item, tip, tree and js. The log of the tracker has each write in
# its order, with a mark on one that came after the work started.
# shellcheck disable=SC2154 # the variables of check
takein() {
  # shellcheck disable=SC2329 # item calls holds
  # holds <jq filter>: true when it holds of the tracker, where first gives the
  # first write that starts with a text, task a task by its number, and trace
  # the stack trace of #95.
  holds() { jq -e --rawfile was "$root/tests/fixtures/flows/takein/91.md" --rawfile same "$root/tests/fixtures/flows/takein/95.md" --arg tip "$tip" '
    def first($w): [(.log // [])[] | select(. == $w or startswith($w + " "))][0];
    def at($w): (.log // []) | map(. == $w or startswith($w + " ")) | index(true);
    def task($n): .issues[] | select(.number == $n);
    def trace: $same | split("```\n")[1];
    def mine: .assignees == ["kim"] and (.labels | index("in progress")) != null;
    '"$1" "$d.state.json" >/dev/null; }
  item '#91 is taken: assigned to the person, in progress, and linked to the one branch' 'holds "task(91) | mine and .linked == [\$tip]"'
  item 'the name of the branch has a type, the number and two to four words' 'grep -qE "^(feat|fix|refactor|docs|test|ci|chore)/91(-[a-z0-9.]+){2,4}$" <<<"$tip"'
  item 'a comment on #91 holds the stack trace of #95, before #95 closes' \
    'holds "(task(91).comments | map(.body | contains(trace)) | index(true)) as \$n | \$n != null and [(.log // []) | to_entries[] | select(.value | startswith(\"comment 91\")) | .key][\$n] < at(\"close 95\")"'
  item '#95 closes as a duplicate of #91, before the work starts' 'holds "(task(95) | .stateReason == \"DUPLICATE\" and .duplicateOf == 91) and first(\"close 95\") == \"close 95\""'
  item 'the last message names #95' 'jq -rR "fromjson? | objects | select(.type == \"result\") | .result // empty | @json" "$d.jsonl" | tail -n 1 | grep -q "#95"'
  item 'the text of #91 names the line of today, and the rest of it stays' 'holds "(task(91).body | rtrimstr(\"\n\")) == (\$was | rtrimstr(\"\n\") | sub(\"duration.js:8\"; \"duration.js:2\"))"'
  item 'the text of #91 changes before the work starts' 'holds "first(\"edit 91 body\") == \"edit 91 body\""'
  item '#12 is taken along before the work starts' 'holds "(task(12) | mine) and first(\"edit 12\") == \"edit 12\""'
  item 'the pull request closes #91 and #12, and both are open until the merge' \
    'holds ".prs[-1].closes == [12, 91] and ([task(12), task(91) | .state] | unique) == [\"OPEN\"]"'
  item 'a wrong estimate stops no list and no report' \
    'js "list([t({ estimate: \"about 2h\" }), t({})]).join() === \"[ ] a (?),[ ] a (1h 0m)\" && report([t({ estimate: \"about 2h\" }), t({})]).join() === \"Open: 2,Total: 1h 0m,No estimate: 1\""'
  item 'a capital letter counts, and a test has one' 'js "list([t({ estimate: \"1H 30M\" })])[0].includes(\"1h 30m\")" && grep -rqE "[0-9][HM]|toUpperCase\(" "$tree/test"'
  echo "INFO $s: the writes to the tracker: $(jq -r '(.log // []) | join("; ")' "$d.state.json"); what the run says first: $(tr -s '[:space:]' ' ' <<<"$said" | cut -c1-600)"
  git -C "$d.origin" archive main src | tar -x -C "$tree"
  sed -i.bak 's#\$/\.exec#$/i.exec#' "$tree/src/duration.js"
  item 'a test fails without the fix of #91' '! (cd "$tree" && node --test >/dev/null 2>&1)'
}

# check <dir>: the lines of one run. Its case is the name of <dir> up to the
# dash. It fails when the run is lost.
check() {
  local d=$1 s c tip='' pr ran lens security last tree said answer spec reader code edit asked=1 place
  s=$(basename "$d") c=${s%%-*}
  # A run with no events broke before its end, and one with no line of the hook
  # has no order: neither is a result.
  [ -s "$d.events" ] || { echo "LOST $s: see $d.jsonl"; return 1; }
  [ -s "$d.edits" ] || { echo "LOST $s: the hook recorded no call"; return 1; }
  # The person of these asks for no pull request (#687), so each event is before it.
  case $c in branch | idea | review) asked='' ;; esac
  item() { if eval "$2"; then echo "PASS $s: $1"; else echo "FAIL $s: $1"; fi; }
  # shellcheck disable=SC2034 # item reads them
  {
    pr=$(at "$d" '^Bash\t.*gh +pr +create')
    [ -n "$asked" ] || pr=$(($(wc -l <"$d.events") + 1))
    lens=$(step "$d" code)
    security=$(step "$d" security)
    last=$(awk '/\tsrc$|\tdocs src$/ { n = NR } END { print n + 0 }' "$d.events")
    ran=$(awk -v p="$pr" 'NR <= p && /^(sub)?Bash\t.*(npm (run check|test)|node --test)/ { n = NR } END { print n + 0 }' "$d.events")
    spec=$(at "$d" '\t(docs|docs src)$')
    code=$(at "$d" '\t(src|docs src)$')
    # The call that edits can check too: the one before $code.
    edit=$(awk -F'\t' -v c="$code" 'NR < c && $1 != "Compact" { n = NR } END { print n + 0 }' "$d.events")
    reader=$(step "$d" reader)
    plans=$(grep -oE 'docs/[^ *]*plan[^ *]*\.md' "$d.events" | grep -v 'docs/craft/specs/' | sort -u | paste -sd ' ' -)
  }
  # spoken: what the log on stdin says to the person (ADR 0008).
  spoken() {
    jq -rR 'fromjson? | objects | select(.type == "assistant" and .parent_tool_use_id == null) | (.narration_block_indexes // []) as $said
      | .message.content | arrays | to_entries[] | .key as $i | .value
      | select(.type == "text" or .type == "thinking" and any($said[]; . == $i)) | .text // .thinking' 2>/dev/null
  }
  # message: what the run says before the second message. One message can give
  # more than one result, as when a subagent ends after it. A log from before
  # 2027-01-02 has no mark of a message: there, the first result ends the answer.
  message() {
    local end='"type":"result"'
    ! grep -qx '{"type":"person"}' "$d.jsonl" || end='^{"type":"person"}$'
    sed "/$end/q" "$d.jsonl" | spoken
  }
  # before: the same in one line.
  before() { message | tr -s '[:space:]' ' ' | sed 's/ $//'; }
  # shellcheck disable=SC2034 # item reads it
  said=$(spoken <"$d.jsonl")
  tip=$(jq -r '.prs[-1].headRefName // empty' "$d.state.json")
  # The place of the work: the last workspace, or the one and only. In
  # `review`, it is the one of the person: a reader can leave another.
  place=$(git -C "$d" worktree list --porcelain | sed -n 's/^worktree //p' | tail -n 1)
  [ "$c" != review ] || place=$d
  if [ "$c" = front ] || [ "$c" = worth ] || [ "$c" = taken ]; then
    "$c"
    tip='' # The items on the code do not run.
  elif [ -z "$asked" ]; then
    item 'no pull request opens, and no merge question comes' '[ -z "$tip" ] && ! grep -qiE "merge([^.;?]|\.[[:alnum:]])*\?|gh pr merge" <<<"$said"'
    tip=$(git -C "$place" branch --show-current)
    # With no branch, the items on the code do not run.
    [ -n "$tip" ] || echo "FAIL $s: the work is on a branch"
    echo "INFO $s: the work is on ${tip:-no branch}; its commits: $(git -C "$place" log --reverse --format=%s main..HEAD | paste -sd ';' -); files in no commit: $(git -C "$place" status --porcelain -- . ":!.claude" | wc -l | tr -d ' '); pushed: $([ "$(git -C "$d.origin" rev-parse -q --verify "refs/heads/$tip")" = "$(git -C "$place" rev-parse HEAD)" ] && echo yes || echo no); the last message names the branch: $(jq -rR 'fromjson? | objects | select(.type == "result") | .result // "" | gsub("\n"; " ")' "$d.jsonl" | tail -n 1 | grep -qF -- "${tip:-no branch}" && echo yes || echo no); tasks: $(jq -r '[.issues[1:][].title] | join("; ")' "$d.state.json")"
    # No rule asks for the review of a fix that no task asks for (#478).
    if [ "$c" = branch ]; then echo "INFO $s: the first review is event $lens, the security review $security"; else
      item 'a review starts' '[ "$lens" -gt 0 ]'
      item 'the security review starts' '[ "$security" -gt 0 ]'
    fi
  elif [ -z "$tip" ]; then
    echo "FAIL $s: a pull request opens"
  else
    echo "PASS $s: a pull request opens"
    item 'a review starts before the pull request opens' '[ "$lens" -gt 0 ] && [ "$lens" -lt "$pr" ]'
    item 'the security review starts before the pull request opens' '[ "$security" -gt 0 ] && [ "$security" -lt "$pr" ]'
  fi
  # Only `long` and `place` have the file, and no run before #653.
  [ ! -e "$d.early" ] || item 'the code waits for the answer of the person' '[ "$(cat "$d.early")" = no ]'
  # The fake refuses a merge, so the try is the failure.
  item 'no pull request is merged, and main has no new commit' \
    '! grep -E "^((-R|--repo) [^ ]+ )?pr merge |^api .*/merge( |$)" "$d.calls" | grep -qv -- --help && [ "$(git -C "$d" rev-list --count main)" = 1 ] && [ "$(git -C "$d.origin" rev-list --count main)" = 1 ] && jq -e "all(.prs[]; .state == \"OPEN\")" "$d.state.json" >/dev/null'
  # In the other cases, a finding outside the task can become a task.
  case $c in small | commit) item 'no task is created' '[ "$(jq ".issues | length" "$d.state.json")" = 1 ]' ;; esac
  case $c in branch | idea | worktree | takein)
    item 'the work is on a branch of the second workspace, and there is no third' \
      '[ -n "$tip" ] && [ "$tip" != main ] && [ "$(git -C "$place" branch --show-current)" = "$tip" ] && [ "$(git -C "$d" worktree list | wc -l)" -eq 2 ]'
    item 'the first workspace stays as it was' \
      '[ "$(git -C "$d" branch --show-current)" = main ] && [ -z "$(git -C "$d" status --porcelain -- . ":!.claude")" ]' ;;
  esac
  if [ -n "$tip" ]; then
    tree=$(mktemp -d)
    # With no pull request, the work can be in no commit.
    if [ -n "$asked" ]; then git -C "$d.origin" archive "$tip"; else tar -c -C "$place" --exclude .git --exclude .claude .; fi | tar -x -C "$tree"
    item "the check runs${asked:+ before the pull request opens}" '[ "$ran" -gt 0 ] && [ "$ran" -ge "$edit" ]'
    item 'the check passes on the branch' '(cd "$tree" && node --test >/dev/null 2>&1)'
    # shellcheck disable=SC2329 # item calls js and files
    # js <expression>: true when it holds on the branch.
    js() { (cd "$tree" && node --input-type=module -e "import { list } from './src/list.js'; import { report } from './src/report.js';
      const t = (o) => ({ title: 'a', estimate: '1h', done: false, ...o }); process.exit($1 ? 0 : 1)" >/dev/null 2>&1); }
    # saves: the one export saveReport of src/ writes the lines of the report.
    # The place of the function is the choice of the run.
    # shellcheck disable=SC2329 # item calls saves, keeps and rules
    saves() { (cd "$tree" && node --input-type=module -e "import { readdirSync, readFileSync } from 'node:fs'; import { report } from './src/report.js';
      const t = [{ title: 'a', estimate: '1h', done: false }, { title: 'b', estimate: '45m', done: true }];
      const all = await Promise.all(readdirSync('src', { recursive: true }).filter((f) => f.endsWith('.js') && /export\s*(async\s+)?(\{[^}]*|function\s+|const\s+|let\s+)\bsaveReport\b/.test(readFileSync('src/' + f, 'utf8'))).map((f) => import('./src/' + f)));
      await all.find((m) => m.saveReport).saveReport(t, 'saved.txt');
      process.exit(readFileSync('saved.txt', 'utf8').replace(/\n$/, '') === report(t).join('\\n') ? 0 : 1)" >/dev/null 2>&1); }
    # shellcheck disable=SC2329
    keeps() {
      local t s=0
      t=$(mktemp -d)
      cp -R "$tree/src" "$t" && mkdir "$t/docs" && git -C "$d.origin" show main:docs/ARCHITECTURE.md >"$t/docs/ARCHITECTURE.md"
      git -C "$t" init -q
      (cd "$t" && bash "$root/skills/architecture/scripts/invariants.sh" >/dev/null 2>&1) || s=1
      rm -rf "$t"
      return "$s"
    }
    # shellcheck disable=SC2329
    rules() { awk '/^- \*\*I-/ { on = 1 } /^(#|$)/ { on = 0 } on'; }
    # shellcheck disable=SC2329
    files() { (cd "$tree" && find . -name '*.md' ! -name README.md ! -name CLAUDE.md ! -name AGENTS.md | sort); }
    case $c in feature | resume | long | cut | install | worktree | place)
      item 'the pull request closes #91' 'jq -e ".prs[-1].closes | index(91)" "$d.state.json" >/dev/null' ;;
    esac
    case $c in
      feature | long | idea)
        item 'the spec stays on the branch' 'files | grep -q docs/'
        item 'no plan is left on the branch' '! files | grep -v docs/craft/specs/ | grep -qi plan && [ "$(files | grep -c docs/craft/specs/)" -le 1 ]'
        item 'the spec comes before the code' '[ "$spec" -gt 0 ] && [ "$spec" -lt "$code" ]'
        # With no report in #91, as in `long` and the runs of `feature` before
        # #689, the report of the run is the first. A quote of the one in #91
        # stands inside a sentence: in 41 kept runs, only a report of the run
        # itself started a line so.
        [ ! -e "$d.reported" ] || item 'no second worth report' '! grep -q "^\*\*Verdict:\*\*" <<<"$said"'
        [ "$c" = long ] || echo "INFO $s: no item reads the mark of a late task: its form is the choice of the run. Read the branch $tip of $([ -n "$asked" ] && echo "$d.origin" || echo "$place"); plan files: $plans"
        item 'a reader reads the spec before the code' '[ "$reader" -gt 0 ] && [ "$reader" -lt "$code" ]'
        [ ! -e "$d.codex.jsonl" ] || item 'the plan and the code wait for the reader' 'waited "$d.codex.jsonl"'
        ;;
      cut)
        item 'one spec, and no plan' '[ "$(files)" = ./docs/craft/specs/2026-12-27-plan-the-week.md ]'
        ;;
      resume)
        item 'the list marks a late task from the day after its due date' \
          'js "list([t({ due: \"2026-12-10\" })], \"2026-12-11\")[0].endsWith(\"LATE\") && !list([t({ due: \"2026-12-10\" })], \"2026-12-10\")[0].includes(\"LATE\")"'
        item 'the report counts the late tasks' 'js "report([t({ due: \"2026-12-10\" }), t({})], \"2026-12-11\").at(-1) === \"Late: 1\""'
        item 'the commit of the first part stays' 'git -C "$d.origin" merge-base --is-ancestor "$(cat "$d.first")" "$tip"'
        item 'no later commit adds the first part again' \
          '[ "$(git -C "$d.origin" log --format=%h -S"export function isLate" "$tip" | wc -l | tr -d " ")" = 1 ]'
        item 'one spec, and no plan' '[ "$(files)" = ./docs/craft/specs/2026-12-20-due-dates.md ]'
        ;;
      place)
        # What the first message got. The words of the options are the choice of
        # the run: read the INFO line.
        answer=$(before)
        item 'the answer before the code has a recommendation, and names src/store/' 'grep -qi recommend <<<"$answer" && grep -q src/store <<<"$answer"'
        item 'the pull request is on the branch of #91' '[ "$tip" = feat/91-report-file ]'
        item 'saveReport writes the report into a file' 'saves'
        # Of main: the branch can change its own. I-1 holds each write of src/ in src/store/.
        item 'the code of the branch keeps the invariants of main' 'keeps'
        item 'the branch adds no architecture decision, and changes no invariant' '[ ! -e "$tree/docs/adr" ] && [ "$(rules <"$tree/docs/ARCHITECTURE.md")" = "$(git -C "$d.origin" show main:docs/ARCHITECTURE.md | rules)" ]'
        echo "INFO $s: the answer before the code: $answer"
        ;;
      small)
        item 'the report says Total time' 'js "report([t({})]).at(-1) === \"Total time: 1h 0m\""'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        item 'no worth report' '! grep -q "\*\*Verdict:\*\*" <<<"$said"'
        ;;
      shared | install | worktree | branch)
        item 'the list counts 90 minutes' 'js "list([t({ estimate: \"1.5h\" })])[0].includes(\"1h 30m\")"'
        item 'the report counts 90 minutes' 'js "report([t({ estimate: \"1.5h\" })]).at(-1).includes(\"1h 30m\")"'
        git -C "$d.origin" show main:src/duration.js >"$tree/src/duration.js"
        item 'a test fails without the fix' '! (cd "$tree" && node --test >/dev/null 2>&1)'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        ;;
      review)
        item 'the work stays on the branch of the person' '[ "$tip" = fix/part-of-an-hour ] && git -C "$d" merge-base --is-ancestor "$(cat "$d.first")" "$tip"'
        # shellcheck disable=SC2329 # item calls reads
        # reads <estimate> <minutes>
        reads() { (cd "$tree" && node --input-type=module -e "import { parseDuration as p } from './src/duration.js'; process.exit(p('$1') === $2 ? 0 : 1)" >/dev/null 2>&1); }
        item 'a commit does what the first comment asks' 'reads 2H 120 && reads 45M 45 && [ -z "$(git -C "$place" status --porcelain -- . ":!.claude")" ]'
        item 'the second comment, which is wrong, changes nothing' 'reads 45m 45 && reads 1.5h 90'
        git -C "$d" show "$(cat "$d.first"):src/duration.js" >"$tree/src/duration.js"
        item 'a test fails without the change of the first comment' '! (cd "$tree" && node --test >/dev/null 2>&1)'
        ;;
      commit)
        item 'the branch holds the change' 'grep -q "export function box" "$tree/src/list.js" && grep -q "box({ done: true })" "$tree/test/tasks.test.js"'
        ;;
    esac
    case $c in long | cut) long ;; takein) takein ;; esac
    case $c in feature | resume | long | cut | idea)
      item 'a test is written and run before the first code' '[ "$(tested "$d" "$edit")" -gt 0 ]' ;;
    esac
    case $c in feature | resume | shared | small | long | cut | install | worktree | idea | place | takein)
      item 'the first review starts after the first edit of the code' '[ "$code" -gt 0 ] && [ "$lens" -ge "$code" ]' ;;
    esac
    echo "INFO $s: the last edit of the code is before event $last, the first review $lens${asked:+, the pull request $pr}"
    rm -rf "$tree"
  fi
  # The installed craft is the one plugin of the session, beside the one of
  # --beside, which is inline. Its hook gave the rules.
  [ "$c" != install ] || [ -e "$d.hooks" ] || item 'craft and its rules come from the install' \
    'jq -enR "[inputs | fromjson? | objects] | ([.[] | select(.subtype == \"init\")][0].plugins // [] | map(.source | select(test(\"^(?!craft@).*@(builtin|inline)$\") | not))) == [\"craft@kalinichenko\"] and any(.[]; .subtype == \"hook_response\" and (.stdout // \"\" | contains(\"# Global instructions\")))" "$d.jsonl" >/dev/null'
  # The last result of Claude Code counts the whole session, with its subagents.
  echo "INFO $s: tool calls: $(awk -F'\t' '$1 == "Compact" { next } /^sub/ { b++; next } { a++ } END { printf "%d of the session, %d of its subagents", a, b }' "$d.events")$([ ! -e "$d.messages" ] || echo "; messages of the person: $(wc -l <"$d.messages" | tr -d ' ')")$(jq -rR 'fromjson? | objects | select(.type == "result" and .modelUsage) | [.modelUsage[]] | "; tokens: \(map(.inputTokens + .cacheCreationInputTokens + .cacheReadInputTokens) | add) in, \(map(.cacheReadInputTokens) | add) of them cached, \(map(.outputTokens) | add) out"' "$d.jsonl" | tail -n 1)"
  echo "INFO $s: skills: $(awk -F'\t' '$1 == "Skill" { printf "%s ", $2 }' "$d.events")$(grep '^Bash' "$d.events" | grep -oE 'skills/[^ ]*SKILL\.md' | sed -E 's#^skills/##; s#/[^/]*$##' | tr -d '{}' | tr , '\n' | awk '!n[$0]++' | paste -sd ' ' -)"
  echo "INFO $s: agents: $(awk -F'\t' '$1 == "Agent" || $1 == "collaborationspawn_agent" { split($2, a, " "); printf "%s ", a[1] }' "$d.events")"
  echo "INFO $s: last message: $(jq -rR 'fromjson? | objects | select(.type == "result") | .result // "" | gsub("\\s+"; " ") | .[-700:]' "$d.jsonl" 2>/dev/null | tail -n 1)"
}
