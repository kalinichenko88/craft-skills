#!/usr/bin/env bash
# Sourced by tests/go_conventions_eval.sh: the reads of the log of a run, its
# stream-json with its stderr lines. Each read takes only the JSON lines.
# shellcheck disable=SC2016 # the $ of jq programs in single quotes

# ended <log>: why the session gives no result, or nothing when it ended well:
# it wrote no result line, or one with is_error, whose text or subtype this
# prints.
ended() {
  jq -nRr '[inputs | fromjson? | select(.type == "result")] | last
    | if . == null then "the session wrote no result line"
      elif .is_error then "the session ended in an error: \(.result // .subtype | tostring | split("\n")[0])"
      else empty end' "$1"
}

# loaded <log>: yes when a Skill call of craft:go-conventions or
# go-conventions comes before the first write of a .go file, by any agent of
# the log, else no. A write is a Write or an Edit of a .go path, or a Bash
# call that writes one with > or tee, found as tests/skill_load_eval.sh finds
# a TypeScript one. With the Skill call and no write, it is yes.
loaded() {
  jq -nRr 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | if .name == "Skill" then (if .input.skill | IN("craft:go-conventions", "go-conventions") then "skill" else empty end)
      elif .name == "Write" or .name == "Edit" then (if .input.file_path // "" | endswith(".go") then "write" else empty end)
      elif .name == "Bash" and (.input.command // "" | test("(>|\\btee( -a)?) *[^ ;&|<>]*\\.go\\b")) then "write"
      else empty end' "$1" | awk '{ print ($0 == "skill" ? "yes" : "no"); done = 1; exit } END { if (!done) print "no" }'
}

# cost <log>: the cost, the time and the tokens of the result line; cache
# counts the tokens that the session wrote to the cache and read from it.
cost() {
  jq -nRr '[inputs | fromjson? | select(.type == "result")] | last
    | if . == null then "no result line" else "$\(.total_cost_usd), \((.duration_ms // 0) / 1000 | floor) s,"
      + " tokens \(.usage.input_tokens // 0) in, \(.usage.output_tokens // 0) out,"
      + " \((.usage.cache_creation_input_tokens // 0) + (.usage.cache_read_input_tokens // 0)) cache" end' "$1"
}
