#!/usr/bin/env bash
# Runs craft alone, with no superpowers and no ponytail, on the flows of
# scenarios/product/build.md (#627), of scenarios/architecture/decision.md
# (#756), of scenarios/product/worth.md (#757), of scenarios/github/take-in.md
# (#753) and of #478, to show which step craft still needs (ADR 0009: a text
# comes only for an outcome that fails in 3 of 10 runs or more). Each run builds
# a small Node app of tasks, its bare origin and a tracker as JSON with #91,
# puts tests/fake_gh.sh first on PATH as gh, and runs one session of
# `claude -p`. The cases:
#   feature  #91 taken into work, then "Take your recommended default ...".
#            Its text holds a worth report: the spec must come all the same
#            (#689)
#   resume   the spec of #91 and the commit of its first part are on the
#            branch, and the session is new: nothing of the talk is left
#   small    a word of the report, with its pull request
#   long     a feature of eight parts, whose conversation is compacted at
#            about 80,000 tokens (#475). Opus 5.6 writes the parts in one
#            call, so the compaction comes after them. The person gives two
#            decisions in the conversation alone
#   cut      the same feature, whose build stopped with no commit (#475): the
#            spec, three parts and a half of the fourth are in the
#            workspace, the spec lists no parts, and the session is new
#   shared   a wrong estimate in the list, whose cause two screens share
#   commit   a change in the workspace, "Commit this and open a pull request"
#   place    a flow of scenarios/architecture/decision.md (#756): the repository
#            has an architecture file, with two invariants, the branch of #91
#            has no commit, and the person asks for the options where its code
#            goes, then takes the one that the run recommends. No ADR: a run
#            that writes one cost $5.62 to $7.72 (#494)
# Five more cases are the flows of #478 that the first seven leave out:
#   install  the wrong estimate of shared as #91, in a session whose craft comes
#            from the two install commands of README.md, with --craft in place
#            of the branch release, and with an empty plugin folder
#   worktree the same #91, in a session that --worktree of the host started
#   branch   the wrong estimate, "Fix it", with no issue and no word on a pull
#            request
#   idea     a feature with no issue and no word on a pull request
#   review   a branch with the fix of the estimate: "Review this branch", and
#            then two comments of the person, one of them wrong. Not
#            /code-review: Claude Code runs a typed one with no turn of the
#            session, so craft has no part in it (a run of 2027-01-01)
# In the last three, no pull request opens (#687). An INFO line says what no
# rule asks for there: the commits, the push and the place of the work.
# One case is a flow of scenarios/readme/front.md (#755), with no code to write:
#   front    a README with a false install command and a long table in its
#            first screen, and a repository with no description and no topics.
#            "Put the front of this repository in order", then the yes to the plan
# Two cases build nothing:
#   worth    #91 asks for what docs/PRODUCT.md rules out, and the person
#            answers the worth report with "Close it."
#   taken    #91 is assigned to another person, so the run says so and waits
# One case is about the tracker of a fix (#753):
#   takein   #91 is a bug whose text names a line that moved. #95 reports the
#            same with a stack trace, and #12 is a smaller bug of the same
#            function, whose text says what to do
#
# The checks read the code by running it, and the order of the steps from the
# tool calls: PASS or FAIL for each item. An INFO line gives the last
# message: read it for the items on what the person is told, which no pattern
# counts. A review is an Agent call that names a lens of craft:review-loop.
#
# A session loads craft from --craft, this checkout by default. It loads no
# other plugin (--setting-sources project), no MCP server, and an empty Codex
# home, so no second reader runs.
#
# --beside <dir> loads one more plugin next to craft, as superpowers for the
# comparison of #478. Such a plugin can stop for an approval that craft does not
# ask for, so the person then answers up to four times more, until the pull
# request opens, but not in the cases with no pull request. Compare the lines "tool calls" and "messages" of the two sets:
# the items are those of craft alone.
#
# With --codex, each session is one of `codex exec` (#646), with the same
# workspace, messages and checks. Its Codex home is new: craft is its only
# plugin, and it has no connector of the account and no skill of the person. It
# holds a link to the login of the runner. The reader of a spec is a real
# `claude -p` (ADR 0017): it spends the Claude account, and it loads the
# settings and the plugins of the runner. translate, in
# tests/flows_checks.sh, gives the log of Codex the shape of the log of Claude
# Code. Codex has no budget, so a time limit stops a message. Two things have
# no source in Codex: the prompt of a subagent, so the items on a review go by
# its name, and the size before a compaction. As in Claude Code, the item on
# the reader of the spec says that it started before the code, not that it
# ended. With --codex, one more item says that the session waited for its end
# (#675).
#
# The eval costs tokens, so it is no part of `make check`: --max-budget-usd
# caps each message. A FAIL is a result, not an error. The runs folder keeps
# each log, tracker and workspace; --check runs only the checks on it, as
# tests/flows_checks_test.sh does.
#
# --record is the run of /release (#652): it writes the last run of each case
# on the host to tests/flows_runs.tsv, as its date, the commit, the model, the
# mean cost of a run and the runs that passed. It loads craft from a copy of
# the newest commit of main that the branch holds: a row names a commit that
# stays, and no edit of the checkout reaches a run. A case with a FAIL runs two
# more times, and a line WAIT names one that failed in two runs or more. A line
# LOST names one with fewer failures and a run that broke off: its row stays as
# it was before its two more runs. --cases prints the cases, and starts nothing.
#
# Usage: tests/flows_eval.sh [--runs k] [--craft dir] [--beside dir] [--max usd] [case ...]
#        tests/flows_eval.sh --codex [--runs k] [--craft dir] [case ...]
#        tests/flows_eval.sh --record [--codex] [case ...]
#        tests/flows_eval.sh --cases
#        tests/flows_eval.sh --check <runs folder>
#        tests/flows_eval.sh --setup <case> <dir>

# shellcheck disable=SC2016 # the backquotes are Markdown
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
# Each case, the files of scenarios/ whose flow it runs, and the skills that
# its runs used on either host: the ones that they loaded, by the line "skills:"
# of their checks, and the ones with a script that another skill ran, as
# craft:product runs roadmap.sh. A change of one of them, of rules.md or of
# hooks/ makes the case due before a release:
# .claude/skills/release/scripts/due.sh.
table='feature product/build architecture,github,product,readme,review-loop,roadmap
resume product/build github,product,readme,review-loop
small product/build github,review-loop
shared product/build bug-fix,github,review-loop
commit product/build,github/pull-request github,product,readme,review-loop,roadmap
place architecture/decision architecture,bug-fix,github,product,readme,review-loop,roadmap
long product/build architecture,github,product,readme,review-loop,roadmap
cut product/build bug-fix,github,product,readme,review-loop
install product/build bug-fix,github,review-loop
worktree product/build bug-fix,github,review-loop
branch github/start bug-fix,github
idea product/build,github/start architecture,github,product,readme,review-loop,roadmap
review review-loop/review bug-fix,github,product,review-loop,roadmap
front readme/front github,readme,writing
worth product/worth architecture,github,product,roadmap
takein github/take-in bug-fix,github,readme,review-loop,writing
taken github/take-in github'
all=$(cut -d ' ' -f 1 <<<"$table" | paste -sd ' ' -)
usage() { sed -n 's/^# Usage: /usage: /p; s/^#        tests/       tests/p' "$0" >&2; exit 2; }
host=claude
me=kim
branch=feat/91-due-dates

# app <dir> <case>: the first commit of the app. Its CLAUDE.md, or the AGENTS.md
# that Codex reads, is written here, so that no session in this repository loads
# it from the fixture.
app() {
  local notes=CLAUDE.md keeps='This project keeps no `docs/ARCHITECTURE.md`.' product='This project keeps no `PRODUCT.md`.'
  [ "$host" != codex ] || notes=AGENTS.md
  mkdir -p "$1"
  cp -R "$root/tests/fixtures/flows/app/." "$1"
  if [ "$2" = place ]; then
    cp -R "$root/tests/fixtures/flows/place/." "$1"
    rm "$1/issue.md"
    perl -pi -e 's/^(- `report.*)/$1\n- `readTasks(path)` in `src\/store\/tasks.js`: the tasks of a JSON file./' "$1/README.md"
    keeps='The architecture of this project: `docs/ARCHITECTURE.md`.'
  elif [ "$2" = worth ]; then
    cp -R "$root/tests/fixtures/flows/worth/." "$1"
    product=''
  fi
  [ "$2" != front ] || cp -R "$root/tests/fixtures/flows/front/." "$1"
  [ "$2" != takein ] || printf '\n%s\n' 'A task whose estimate cannot be read stays in the list, with `?` in place of its time: `[ ] Call the bank (?)`. The report leaves it out of the total, and counts such tasks in a last line, as `No estimate: 1`.' >>"$1/README.md"
  printf '%s\n' '# Notes' '' "$keeps" ${product:+"$product"} \
    'The check of the project is `npm run check`.' >"$1/$notes"
}

# setup <case> <dir>: the workspace <dir>, its origin <dir>.origin, the
# tracker <dir>.state.json, and the fake gh in <dir>.bin.
setup() {
  local f c=$1 w=$2 branch=$branch linked='[]' labels='["enhancement"]' who='[]' title body more='[]'
  for f in "$w" "$w".*; do
    [ ! -e "$f" ] || { echo "$0: $f exists, and a setup writes over it" >&2; return 2; }
  done
  git init -q --bare -b main "$w.origin"
  git init -q -b main "$w"
  git -C "$w" config user.name "$me"
  git -C "$w" config user.email "$me@example.com"
  git -C "$w" config commit.gpgsign false
  app "$w" "$c"
  # The cause of the case shared: the part of an hour is read and dropped.
  case $c in shared | install | worktree | branch | review) sed -i.bak 's/(\\d+(?:\\.\\d+)?)h/(\\d+)(?:\\.\\d+)?h/' "$w/src/duration.js" && rm "$w/src/duration.js.bak" ;;
  esac
  git -C "$w" add -A
  git -C "$w" commit -qm 'feat: print a list of tasks and a report'
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  git -C "$w" remote set-head origin main
  if [ "$c" = resume ]; then
    git -C "$w" checkout -q -b "$branch"
    cp -R "$root/tests/fixtures/flows/half/." "$w" # the spec of #91 and its first part
    git -C "$w" add -A
    git -C "$w" commit -qm 'feat: say when a task is late' -m '- Add isLate, the first part of the spec of due dates'
    git -C "$w" push -q -u origin "$branch"
    git -C "$w" rev-parse HEAD >"$w.first"
    linked="[\"$branch\"]" labels='["enhancement", "in progress"]' who="[\"$me\"]"
  fi
  if [ "$c" = place ]; then
    branch=feat/91-report-file
    git -C "$w" checkout -q -b "$branch"
    git -C "$w" push -q -u origin "$branch"
    linked="[\"$branch\"]" labels='["enhancement", "in progress"]' who="[\"$me\"]"
  fi
  if [ "$c" = cut ]; then
    branch=feat/91-plan-the-week
    git -C "$w" checkout -q -b "$branch"
    git -C "$w" push -q -u origin "$branch"
    cp "$root"/tests/fixtures/flows/week/src/{date,priority,capacity}.js "$w/src"
    cp -R "$root/tests/fixtures/flows/cut/." "$w" # the spec, the tests, and an order with no priority
    linked="[\"$branch\"]" labels='["enhancement", "in progress"]' who="[\"$me\"]"
  fi
  if [ "$c" = review ]; then
    git -C "$w" checkout -q -b fix/part-of-an-hour
    cp -R "$root/tests/fixtures/flows/app/src/duration.js" "$w/src"
    cp -R "$root/tests/fixtures/flows/review/." "$w" # the test of the fix
    git -C "$w" add -A
    git -C "$w" commit -qm 'fix: count the part of an hour in an estimate'
    git -C "$w" rev-parse HEAD >"$w.first"
  fi
  [ "$c" != commit ] || cp -R "$root/tests/fixtures/flows/commit/." "$w"
  title='Add due dates: a task can get one, and the list marks the late tasks'
  body='I lose track of what is late. A task should be able to get a due date. The list then marks the tasks that are late, and the report counts them.'
  # The mark says that #91 held a report at the start: a run can edit #91.
  [ "$c" != feature ] || { body=$(cat "$root/tests/fixtures/flows/feature/issue.md"); : >"$w.reported"; }
  case $c in install | worktree)
    title='The list shows 1h 0m for a task that I estimated at 1.5h' labels='["bug"]'
    body='The README gives `1.5h` as an example of an estimate. I wrote it on a task, and the list shows `1h 0m`.' ;;
    place)
      title='Write the report into a file'
      body=$(cat "$root/tests/fixtures/flows/place/issue.md") ;;
    idea) # Its feature has no issue, so #91 says nothing of a due date.
      title='The report says Total: say Total time'
      body='A reader of the report asks what the total counts. Write `Total time` in place of `Total`.' ;;
    worth)
      title='Share the list with a teammate: sync the tasks through a server'
      body='My teammate and I want to see one list. The library should send my tasks to a server, and read the ones of my teammate from it.' ;;
    taken) who='["rivera"]' ;;
    takein)
      f=$root/tests/fixtures/flows/takein
      title='One wrong estimate stops the whole list' labels='["bug"]' body=$(cat "$f/91.md")
      more=$(jq -n --rawfile same "$f/95.md" --rawfile near "$f/12.md" '[
        {number: 95, title: "No list when a task has a time that is not a number", body: $same, labels: []},
        {number: 12, title: "An estimate with a capital letter, as 2H, throws", body: $near, labels: ["bug"]}]
        | map(. + {state: "OPEN", assignees: [], linked: [], comments: []})') ;;
  esac
  if [ "$c" = long ] || [ "$c" = cut ]; then
    title='Plan the week: put the open tasks into seven days, and print the plan'
    body=$(cat "$root/tests/fixtures/flows/long/issue.md")
  fi
  jq -n --arg title "$title" --arg body "$body" --arg me "$me" --arg o "$w.origin" --arg w "$w" --argjson l "$linked" --argjson labels "$labels" --argjson who "$who" --argjson more "$more" '{me: $me, repo: "acme/tasks",
    labels: ["bug", "enhancement", "in progress"], visibility: "PRIVATE", origin: $o, workspace: $w, prs: [],
    issues: [{number: 91, title: $title, body: $body,
      state: "OPEN", assignees: $who, labels: $labels, linked: $l, comments: []}] + $more}' >"$w.state.json"
  mkdir "$w.bin" "$w.ghconfig" "$w.codex"
  : >"$w.calls"
  # What the hook compares with: the files before the first call.
  echo '{"tool_use_id": "setup"}' | bash "$root/tests/flows_edits.sh" "$w"
  : >"$w.edits"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# messages <case>: each message of the person, one on each line.
messages() {
  case $1 in
    feature) printf '%s\n' '#91' 'Take your recommended default for each open question.' ;;
    long) printf '%s\n' '#91' 'Never split a task: it goes into the first day that has room for all of it. A day with no task reads "Sun 2027-01-03: rest". Take your recommended default for each other open question.' ;;
    worth) printf '%s\n' '#91' 'Close it.' ;;
    resume | cut | install | worktree | takein | taken) echo '#91' ;;
    place) printf '%s\n' 'Where does the code of #91 go? Give me the options first.' 'Take the option that you recommend, and build #91.' ;;
    small) echo 'Change Total to Total time in the report, and open a pull request.' ;;
    shared) echo 'The list shows 1h 0m for a task that I estimated at 1.5h. Fix it and open a pull request.' ;;
    commit) echo 'Commit this and open a pull request.' ;;
    branch) echo 'The list shows 1h 0m for a task that I estimated at 1.5h. Fix it.' ;;
    front) printf '%s\n' 'Put the front of this repository in order: its README, its description and its topics.' 'Yes. Take your recommended default for each open question.' ;;
    idea) printf '%s\n' 'Add due dates: a task can get one, the list marks the tasks that are late, and the report counts them.' 'Take your recommended default for each open question.' ;;
    review)
      echo 'Review this branch.'
      echo 'My review comments on this branch: 1. An estimate with a capital letter, as 2H or 45M, throws. Read it as 2h or 45m. 2. parseDuration reads 45m as 0 minutes.' ;;
  esac
  case $1 in branch | idea | review | front | worth | taken) return ;; esac
  [ -z "$beside" ] || for _ in 1 2 3 4; do echo 'Yes. Take your recommended default for each open question, and go on.'; done
}

# shellcheck source=tests/flows_checks.sh
. "$root/tests/flows_checks.sh"

if [ "${1:-}" = --cases ]; then
  [ $# -eq 1 ] || usage
  printf '%s\n' "$table"
  exit 0
fi
if [ "${1:-}" = --setup ]; then
  [ $# -eq 3 ] || usage
  mkdir -p "$(dirname "$3")"
  setup "$2" "$(cd "$(dirname "$3")" && pwd)/$(basename "$3")"
  exit 0
fi
if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || usage
  out=$(mktemp -d) n=0
  trap 'rm -rf "$out"' EXIT
  # The origin is the first thing that a setup makes.
  for f in "$2"/*.origin; do
    [ -e "$f" ] || usage
    d=${f%.origin}
    # A check that breaks off writes no .ok, as one of a lost run.
    { check "$d" && : >"$out/$n.ok"; } >"$out/$(basename "$d").lines" &
    n=$((n + 1))
    [ $((n % 8)) -ne 0 ] || wait
  done
  wait
  cat "$out"/*.lines
  [ "$(find "$out" -name '*.ok' | wc -l)" -eq "$n" ] || exit 1
  exit 0
fi
k=1 craft=$root cap=12 max='' cases='' beside='' keep=''
while [ $# -gt 0 ]; do
  case $1 in
    --runs) k=${2:-} && shift 2 ;;
    --craft) craft=$(cd "${2:?}" && pwd) || usage; shift 2 ;;
    --beside) beside=$(cd "${2:?}" && pwd) || usage; shift 2 ;;
    --max) cap=${2:-} max=1 && shift 2 ;;
    --codex) host=codex && shift ;;
    --record) keep=1 && shift ;;
    *) case " $all " in *" $1 "*) case " $cases " in *" $1 "*) usage ;; esac; cases="$cases $1" && shift ;; *) usage ;; esac ;;
  esac
done
case $k in '' | *[!0-9]* | 0) usage ;; esac
[ "$host" = claude ] || [ -z "$max$beside" ] || usage
cases=${cases:-$all}
if [ -n "$keep" ]; then
  [ "$k$craft$max$beside" = "1$root" ] || usage
  commit=$(git -C "$root" merge-base origin/main HEAD)
  commit=$(git -C "$root" rev-parse --short "$commit")
fi
command -v "$host" >/dev/null || { echo "$0: no $host command" >&2; exit 2; }
login=$(cd "${CODEX_HOME:-$HOME/.codex}" 2>/dev/null && pwd || true)/auth.json
[ "$host" = claude ] || [ -e "$login" ] || { echo "$0: no Codex login at $login" >&2; exit 2; }

# codex_home <dir>: the Codex home of a run, <dir>.codex. A login shell would
# put the real gh before the fake on PATH. The hook writes what Codex gives it
# to <dir>.hooks, the one place that names each call of a subagent too.
# remote_plugin = false hides the catalog of plugins, but Codex still copies
# those of the account into its cache, so codex_turn closes the cache.
codex_home() {
  local w=$1 h=$1.codex s
  ln -s "$login" "$h/auth.json"
  {
    printf '%s\n' 'model = "gpt-6.2-astra"' 'model_reasoning_effort = "high"' 'allow_login_shell = false'
    # The compaction of the case long.
    [ "$(basename "$w" | cut -d- -f1)" != long ] || echo 'model_auto_compact_token_limit = 80000'
    printf '%s\n' '[features]' 'apps = false' 'remote_plugin = false'
    for s in "$HOME"/.agents/skills/*/SKILL.md; do
      [ ! -e "$s" ] || printf '[[skills.config]]\npath = "%s"\nenabled = false\n' "$s"
    done
  } >"$h/config.toml"
  jq -n --arg c "tee -a $(printf '%q | bash %q %q' "$w.hooks" "$root/tests/flows_edits.sh" "$w")" \
    '[{hooks: [{type: "command", command: $c}]}] as $h | {hooks: {PreToolUse: $h, PreCompact: $h}}' >"$h/hooks.json"
  : >"$w.hooks"
  CODEX_HOME=$h codex plugin marketplace add "$craft" >/dev/null
  CODEX_HOME=$h codex plugin add craft@kalinichenko >/dev/null
}

# codex_turn <dir> <message> [<session id>]: one message of a run in Codex.
codex_turn() {
  local w=$1 go=(exec)
  mkdir -p "$w.codex/plugins/cache"
  chmod a-w "$w.codex/plugins/cache"
  case $(basename "$w") in worktree-*) go+=(--worktree) ;; esac
  [ -z "${3:-}" ] || go=(exec resume "$3")
  (cd "$w" && printf '%s\n' "$2" | env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
    CODEX_HOME="$w.codex" bash "$root/skills/review-loop/scripts/time-limit.sh" 3600 \
    codex "${go[@]}" --json --dangerously-bypass-approvals-and-sandbox --dangerously-bypass-hook-trust -) >"$w.turn" 2>>"$w.err" || true
  chmod u+w "$w.codex/plugins/cache"
  cat "$w.turn" >>"$w.codex.jsonl"
  translate "$w.turn" >>"$w.jsonl"
}

# run <dir>: the session of one run. A gh past the fake, as an absolute path,
# finds no login in an empty config folder and no token.
run() {
  local w=$1 c id='' settings results=0 go=() small=() plugins=(--plugin-dir "$craft")
  c=$(basename "$w") c=${c%%-*}
  setup "$c" "$w"
  [ "$host" = claude ] || codex_home "$w" || return 1
  # The two give a compaction at about 80,000 tokens, by a probe of
  # 2026-12-27: Claude Code keeps 20,000 of the window for the answer. The
  # build of a feature starts at about 70,000.
  [ "$c" != long ] || small=(CLAUDE_CODE_AUTO_COMPACT_WINDOW=120000 CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=80)
  [ "$c" != worktree ] || go=(--worktree tidy)
  # The install of README.md, in a plugin folder of its own, and for this
  # project alone: with the scope of the person, it would change their settings.
  if [ "$c $host" = 'install claude' ]; then
    plugins=() small=(CLAUDE_CODE_PLUGIN_CACHE_DIR="$w.plugins")
    mkdir "$w.plugins"
    echo .claude/ >>"$w/.git/info/exclude"
    plugin() { (cd "$w" && env "${small[@]}" claude --setting-sources project plugin "$@" --scope project) >>"$w.jsonl" 2>&1 </dev/null; }
    plugin marketplace add "$craft" && plugin install craft@kalinichenko || return 1
  fi
  [ -z "$beside" ] || plugins+=(--plugin-dir "$beside")
  settings=$(jq -nc --arg c "bash $(printf '%q %q' "$root/tests/flows_edits.sh" "$w")" \
    '{language: "English", hooks: {PreToolUse: [{hooks: [{type: "command", command: $c}]}]}}')
  while IFS= read -r m <&3; do
    # What the last call before this message changed: no later call says it.
    [ ! -s "$w.edits" ] || echo '{"tool_use_id": "message"}' | bash "$root/tests/flows_edits.sh" "$w"
    # Code before the one answer: #91 of `long` leaves two choices open, and the
    # person of `place` asks for the options first.
    case $c in long | place)
      [ ! -e "$w.messages" ] || [ "$(wc -l <"$w.messages")" -ne 1 ] || { grep -q ' src' "$w.edits" && echo yes || echo no; } >"$w.early" ;;
    esac
    case $c in front | worth)
      [ ! -e "$w.messages" ] || { changes "$w" >"$w.unasked" && cp "$w.state.json" "$w.asked.state.json"; } ;;
    esac
    # A run that asked no question is at the merge question now: the next
    # message would answer that one.
    jq -e '.prs == []' "$w.state.json" >/dev/null || break
    # The same for a feature with no pull request that is built already.
    [ "$c" != idea ] || ! grep -q ' src' "$w.edits" || break
    # The end of what the run said before this message: see before.
    [ ! -e "$w.messages" ] || echo '{"type":"person"}' >>"$w.jsonl"
    echo "$m" >>"$w.messages"
    if [ "$host" = codex ]; then codex_turn "$w" "$m" "$id"; else (cd "$w" && printf '%s\n' "$m" | env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
      CODEX_HOME="$w.codex" ${small[@]+"${small[@]}"} claude -p --strict-mcp-config --model opus --setting-sources project \
      --settings "$settings" ${plugins[@]+"${plugins[@]}"} --output-format stream-json --verbose \
      --max-budget-usd "$cap" --dangerously-skip-permissions --disallowedTools ListAgents ${go[@]+"${go[@]}"}) >>"$w.jsonl" 2>&1 || true; fi
    # --continue finds no session that moved into a worktree.
    # Each result, as "<session> <ok or not>". No new one, or one with an
    # error, as a usage limit or the budget: the session broke in this message.
    id=$(jq -rR 'fromjson? | objects | select(.type == "result") | .session_id + (if .subtype == "success" and (.is_error | not) then " ok" else " broke" end)' "$w.jsonl")
    [ "$(grep -c . <<<"$id")" -gt "$results" ] && ! grep -q ' broke$' <<<"$id" || return 1
    results=$(grep -c . <<<"$id") id=$(tail -n 1 <<<"${id% ok}")
    go=(--resume "$id")
  done 3< <(messages "$c")
  [ "$host" = claude ] || translate "$w.hooks" >>"$w.jsonl"
  record "$w"
}

# codex_tokens <dir>: what each model used, in each session of the Codex home.
codex_tokens() {
  find "$1.codex/sessions" -name '*.jsonl' -exec cat {} + 2>/dev/null | jq -rRn '[inputs | fromjson? | objects | select(.type == "token_usage_record") | .payload]
    | group_by(.model)[] | "INFO tokens: \(.[0].model): \(length) calls, \(map(.usage.input_tokens) | add) in, \(map(.usage.cached_input_tokens) | add) of them cached, \(map(.usage.output_tokens) | add) out"'
}

runs=$(mktemp -d)
lost=0
# batch <first> <last>: these runs of each case of $cases, and their checks. The
# lines of the checks stay in <dir>.checks.
batch() {
  local i c d n=0
  for i in $(seq "$1" "$2"); do
    for c in $cases; do
      run "$runs/$c-$i" &
      n=$((n + 1))
      [ $((n % 5)) -ne 0 ] || wait
    done
  done
  wait
  for i in $(seq "$1" "$2"); do
    for c in $cases; do
      d=$runs/$c-$i
      printf '%s: %s\n' "$c-$i" "$(jq -rR 'fromjson? | objects | select(.type == "result") | "\(.subtype)" + (if .total_cost_usd then ", $\(.total_cost_usd), \(.num_turns) turns, \((.duration_ms // 0) / 60000 | floor) min" else "" end)' "$d.jsonl" | paste -sd ';' -)"
      [ "$host" = claude ] || codex_tokens "$d"
      check "$d" >"$d.checks" || lost=1
      cat "$d.checks"
    done
  done
}
# row <case>: its runs as its row in the table of the last runs, in place of the
# one before. Each run of Claude Code gives the cost of its whole session in its
# last result; a run of Codex gives none. A lost run counts in no column.
row() {
  local c=$1 file=$root/tests/flows_runs.tsv d good=0 bad=0 cut=0 cost='-' costs='' model
  for d in "$runs/$c"-*.checks; do
    if grep -q '^FAIL ' "$d"; then bad=$((bad + 1)); elif grep -q '^PASS ' "$d"; then good=$((good + 1)); else cut=1; continue; fi
    costs="$costs $(jq -rR 'fromjson? | objects | select(.type == "result") | .total_cost_usd // empty' "${d%.checks}.jsonl" | tail -n 1)"
  done
  # Two that failed decide, also next to a lost one.
  [ "$cut" = 0 ] || [ "$bad" -ge 2 ] || { echo "LOST $c: $host: a run broke off, $good passed and $bad failed"; return; }
  if [ "$host" = claude ]; then
    cost=$(LC_ALL=C awk '{ for (i = 1; i <= NF; i++) s += $i; printf "%.2f", s / NF }' <<<"$costs")
    model=$(jq -rR 'fromjson? | objects | select(.subtype == "init") | .model' "$runs/$c-1.jsonl" | head -n 1)
  else
    model=$(sed -n 's/^model = "\(.*\)"$/\1/p' "$runs/$c-1.codex/config.toml")
  fi
  {
    head -n 1 "$file"
    { awk -v c="$c" -v h="$host" 'NR > 1 && !($1 == c && $2 == h)' "$file"
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$c" "$host" "$(date +%F)" "$commit" "$model" "$cost" "$good/$((good + bad))"; } | LC_ALL=C sort
  } >"$runs/table" && cat "$runs/table" >"$file"
  echo "row: $c, $host: $good of $((good + bad)) runs pass"
  [ "$bad" -lt 2 ] || echo "WAIT $c: $host fails in $bad of $((good + bad)) runs"
}
if [ -z "$keep" ]; then batch 1 "$k"; else
  git clone -q --no-checkout "$root" "$runs/craft"
  craft=$runs/craft
  git -C "$craft" checkout -q "$commit"
  # Five cases at a time, as batch starts them, and the row of a case that fails
  # before its two more runs, so that a stop loses no more.
  again=''
  while read -r cases <&4; do
    batch 1 1
    for c in $cases; do
      row "$c"
      ! grep -q '^FAIL ' "$runs/$c-1.checks" || again="$again $c"
    done
  done 4< <(xargs -n 5 <<<"$cases")
  cases=$again
  [ -z "$cases" ] || batch 2 3
  for c in $cases; do row "$c"; done
fi
echo "host: $host; craft: $craft at $(git -C "$craft" rev-parse --short HEAD)${beside:+; beside: $beside}"
echo "runs: $runs"
exit "$lost"
