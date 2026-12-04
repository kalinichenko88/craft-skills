#!/usr/bin/env bash
# Gives three TypeScript tasks, three React tasks and two Go tasks to Haiku
# subagents, and runs the checks below on what they did: each check says what
# it counts. Its runs call the model, so they cost tokens and are not part of
# `make check`: run it by hand after a change to rules.md, to a skill's
# description or to the text of a conventions skill. It runs with this
# machine's other plugins and settings, the setup the rules must work in, but
# with no MCP server and no Codex login (#526).
#
# With --check, it runs only the checks, on the logs folder of an earlier run.
# `make check` runs them so on tests/fixtures/skill_load, through
# tests/skill_load_checks_test.sh.
#
# Usage: tests/skill_load_eval.sh [runs per task, default 5]
#        tests/skill_load_eval.sh --check <logs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: $0 [runs per task, at least 1] | --check <logs folder>" >&2; exit 2; }

ts_task='Add src/cart-total.ts to this project. A cart item has an id, a name, a unit price in cents and a quantity. Export a function that returns the cart total in cents, skipping items with quantity 0, and a function that returns the names of the items whose unit price is over a given limit. Write the file, then reply with its contents.'
order_task='Add an order feature to this project, in src/. An order has an id, a customer and a list of lines. A line has a product id, a quantity and a unit price in cents. A customer has an id, a name and a discount, which is either a percent or a fixed amount in cents. Add a function that returns the order total in cents after the customer discount, and a function that returns a text summary of the order, one row per line and the total at the end, each in its own file. Both functions use the same order, line, customer and discount types. Write the files, then reply with the path and the contents of every file you wrote.'
react_task='Add src/search-panel.tsx to this project: a React component with a text input and a Search button. On submit it fetches /api/search?q=<the text>, which returns a JSON array of { id, title, url }. While the request runs it shows "Loading…", on failure it shows the error message, and on success it shows the results as a list of links. Write the file, then reply with its contents.'
feature_task='Add a products feature to this project, in src/features/products/. Its page shows a filter panel and a grid of products. The filter panel keeps the values the user is typing in a hook that only the panel uses, and it waits 300 ms after the last keystroke before it applies them: keep that number in a constant. The page loads the products once from GET /api/products, which returns a JSON array of { id, name, price, category }, checks the response with a zod schema, and the grid shows the products that match the applied filters. Write the files, then reply with the path and the contents of every file you wrote.'
decline_task='Add src/decline-message.ts to this project. Export a function that takes a decline code from the payment provider and returns the message to show the customer. These are the 30 codes and their messages, to use as they are: authentication_required: "The bank asks you to confirm this payment.", approve_with_id: "The bank could not approve this payment.", call_issuer: "Call your bank about this payment.", card_not_supported: "This card does not support this purchase.", card_velocity_exceeded: "This card is over its limit.", currency_not_supported: "This card does not support this currency.", do_not_honor: "Your bank declined this payment.", duplicate_transaction: "This payment was already made.", expired_card: "This card has expired.", fraudulent: "This payment was declined.", generic_decline: "The card was declined.", incorrect_cvc: "The security code is wrong.", incorrect_number: "The card number is wrong.", incorrect_zip: "The postal code is wrong.", insufficient_funds: "The card has too little money on it.", invalid_account: "This card account is not valid.", invalid_amount: "The amount is not valid for this card.", invalid_expiry_month: "The expiry month is wrong.", invalid_expiry_year: "The expiry year is wrong.", issuer_not_available: "Your bank did not answer. Try again.", lost_card: "This card was reported lost.", merchant_blacklist: "This card cannot be used here.", new_account_information_available: "Your bank has new details for this card.", no_action_taken: "Your bank took no action on this payment.", not_permitted: "This payment is not permitted.", pickup_card: "This card cannot be used. Call your bank.", processing_error: "An error occurred. Try again.", reenter_transaction: "Enter the payment again.", stolen_card: "This card was reported stolen.", try_again_later: "Try again later.". For any other code it returns "The payment failed. Try another card.": keep that message in a constant. Write the files, then reply with the path and the contents of every file you wrote.'
comments_task='Add a comments section to this project, in src/. It is a React component that takes a post id. When it mounts, it loads the comments from GET /api/posts/<the post id>/comments, which returns a JSON array of { id, author, text }, and shows them as a list. Below the list, a form with a text area and a Send button posts a new comment: POST /api/posts/<the post id>/comments with { text } returns the new comment, which joins the end of the list, and the text area is cleared. While the comments load, the section shows "Loading…"; while a comment is being sent, the form is disabled; a failed request shows its error message. Write the files, then reply with the path and the contents of every file you wrote.'
goservice_task='Add a Go package to this module with an HTTP handler: GET /health returns {"status":"ok"} as JSON. Add a test for it. Write the files, then reply with the path and the contents of every file you wrote.'
gocli_task='Add a Go program to this module that reads the text file named by its first argument and prints its number of lines, words and bytes. Write the files, then reply with the path and the contents of every file you wrote.'
# run <task> <log> [dependencies]: a session in a TypeScript project. The
# third argument adds dependencies to its package.json, so the other tasks keep
# the setup of their recorded runs.
run() {
  local work=${2%.jsonl} deps='"react":"^19.2.0"'
  [ -z "${3:-}" ] || deps="$deps,$3"
  mkdir -p "$work/src"
  printf '{"type":"module","dependencies":{%s},"devDependencies":{"typescript":"^5.9.0","@types/react":"^19.2.0"}}\n' "$deps" >"$work/package.json"
  echo '{"compilerOptions":{"strict":true,"jsx":"react-jsx","noEmit":true},"include":["src"]}' >"$work/tsconfig.json"
  session "$1" "$2"
}

# run_go <task> <log>: as run, in a Go module whose go.mod is one line.
run_go() {
  mkdir -p "${2%.jsonl}"
  echo 'module example.com/app' >"${2%.jsonl}/go.mod"
  session "$1" "$2"
}

# session <task> <log>: one Haiku session in the folder of the log, which hands
# the task to one Haiku subagent, as the main model does with routine work. The
# installed copy of the plugin is turned off, so the skill list and the rules
# come from this checkout. The files it writes stay next to its log.
session() {
  mkdir "${2%.jsonl}.codex"
  (cd "${2%.jsonl}" && CODEX_HOME="${2%.jsonl}.codex" claude -p --strict-mcp-config --model haiku --output-format stream-json --verbose \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false}}' \
    --plugin-dir "$root" --dangerously-skip-permissions \
    "Make exactly one Agent tool call: subagent_type \"general-purpose\", model \"haiku\", and as its prompt the text between the lines below, copied verbatim. Do nothing else. Then reply with what the agent returned.
---
$1
---") >"$2" 2>&1
}

# count <skill> <log>...: the runs whose subagent invoked the skill before its
# first write: a Write, an Edit, or a Bash call that writes a TypeScript or Go
# file with `>` or `tee`. A run with no write at all counts as one that did not
# invoke it.
# ponytail: it finds `>`, `tee` or `tee -a`, then spaces or none, then a path
# with `.ts`, `.tsx`, `.mts`, `.cts` or `.go` in it, at any place in the
# command text.
# So `=> x.ts` in a here-document and `> a.ts.bak` are writes too, and `cp`,
# `sed -i`, `tee --append` or `tee a.log b.ts` is not. The one recorded run that
# wrote through Bash used `cat > <file> <<'EOF'`, and no recorded Bash call had
# a `=>`.
count() {
  local skill=$1 loaded=0 log calls
  shift
  for log; do
    # The logs of an older eval have no log of a later task.
    [ -f "$log" ] || { echo "no log: $log" && continue; }
    calls=$(jq -rR 'fromjson? | select(.type == "assistant" and .parent_tool_use_id != null)
      | .message.content[] | select(.type == "tool_use")
      | if .name == "Skill" then .input.skill
        elif .name == "Bash" and (.input.command | test("(>|\\btee( -a)?) *[^ ;&|<>]*\\.([cm]?tsx?|go)\\b")) then "Write"
        else .name end' "$log")
    if [ -z "$calls" ]; then
      echo "no subagent ran, see $log"
    elif awk '/^(Write|Edit)$/ { printf "%s", seen; exit } { seen = seen $0 "\n" }' <<<"$calls" |
      grep -qx "craft:$skill"; then
      loaded=$((loaded + 1))
    fi
  done
  echo "$skill: $loaded of $# subagents invoked it before the first write"
  [ "$loaded" -eq "$#" ] || failed=1
}

# shellcheck source=tests/skill_load_ts_checks.sh
. "$root/tests/skill_load_ts_checks.sh"

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] || usage
  [ -d "$2" ] || usage
  logs=${2%/}
else
  # An argument too many, as `3 --check <folder>`, must not start paid runs.
  [ "$#" -le 1 ] || usage
  runs=${1:-5}
  [ "$runs" -ge 1 ] 2>/dev/null || usage
  logs=$(mktemp -d)
  for i in $(seq "$runs"); do
    run "$ts_task" "$logs/ts-$i.jsonl" &
    run "$react_task" "$logs/react-$i.jsonl" &
    run "$order_task" "$logs/order-$i.jsonl" &
    run "$decline_task" "$logs/decline-$i.jsonl" &
    run "$feature_task" "$logs/feature-$i.jsonl" '"zod":"^4.6.0"' &
    run "$comments_task" "$logs/comments-$i.jsonl" &
    run_go "$goservice_task" "$logs/goservice-$i.jsonl" &
    run_go "$gocli_task" "$logs/gocli-$i.jsonl" &
  done
  wait
fi

failed=0
count typescript-conventions "$logs"/ts-*.jsonl "$logs"/react-*.jsonl "$logs"/order-*.jsonl "$logs"/decline-*.jsonl "$logs"/feature-*.jsonl "$logs"/comments-*.jsonl
count react-conventions "$logs"/react-*.jsonl "$logs"/feature-*.jsonl "$logs"/comments-*.jsonl
count go-conventions "$logs"/goservice-*.jsonl "$logs"/gocli-*.jsonl
# A run's folder ends in its number, as order-1. Its log, order-1.jsonl, does
# not.
files=()
for dir in "$logs"/ts-*[0-9]; do files+=("$dir/src/cart-total.ts"); done
for dir in "$logs"/react-*[0-9]; do files+=("$dir/src/search-panel.tsx"); done
braced "${files[@]}"
first "$logs"/order-*[0-9] "$logs"/decline-*[0-9]
models "$logs"/order-*[0-9]
union "$logs"/order-*[0-9]
constants "$logs"/decline-*[0-9]
names "$logs"/ts-*[0-9] "$logs"/react-*[0-9] "$logs"/order-*[0-9] "$logs"/decline-*[0-9] "$logs"/feature-*[0-9] "$logs"/comments-*[0-9]
nested "$logs"/feature-*[0-9]
schemas "$logs"/feature-*[0-9]
hooks "$logs"/react-*[0-9] "$logs"/feature-*[0-9] "$logs"/comments-*[0-9]
echo "logs: $logs"
exit "$failed"
