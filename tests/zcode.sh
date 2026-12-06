#!/usr/bin/env bash
# Runs one turn of an eval in the ZCode CLI on a GLM model, with craft from
# this checkout (#574), in place of one turn of `claude -p`. This measures
# the host: tests/glm.sh runs an eval on GLM through `claude -p`.
#
# Each store is a folder of its own (ZCODE_STORAGE_DIR), with its session
# database in <store>/cli/db/db.sqlite: ZCODE_SESSION_DB_PATH, as the CLI
# keeps its database in ~/.zcode/cli/db/ for any store. The first run of a
# store adds this checkout as a marketplace and installs craft from it. The
# session still lists the skills of ~/.zcode/skills and ~/.agents/skills.
#
# The run gets a profile with the key of ZAI_API_KEY and GLM_MODEL as its
# model, in <store>.provider.json, which it deletes at its end; the CLI gets
# no ZAI_API_KEY. The provider config of the app bundle has no GLM-5.4: with
# it, a profile that names GLM-5.4 is answered by glm-5.3 with no error. So
# the run takes the copy that the desktop downloads, or
# ZCODE_BUILTIN_PROVIDER_CONFIG_FILE.
#
# It prints the turn in the stream-json of `claude -p`, so the checks of an
# eval read it with no change: an assistant line for each text and each tool
# call of the session and its subagents, with the model of model_usage, and
# a result line with the session id, for the next turn's [session id].
# ZCode gives no cost: total_cost_usd is null.
#
# Usage: ZAI_API_KEY=<key> [GLM_MODEL=GLM-5.4] tests/zcode.sh <store> <work dir> <prompt> [session id]

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
[ $# -eq 3 ] || [ $# -eq 4 ] || { echo "usage: $0 <store> <work dir> <prompt> [session id]" >&2; exit 2; }
[ -n "${ZAI_API_KEY:-}" ] || { echo "$0: no ZAI_API_KEY" >&2; exit 2; }
cli=${ZCODE_CLI:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}
[ -f "$cli" ] || { echo "$0: no ZCode CLI at $cli; set ZCODE_CLI" >&2; exit 2; }
store=$(mkdir -p "$1" && cd "$1" && pwd) work=$2 prompt=$3 session=${4:-}
# shellcheck disable=SC2012 # the newest by time; the paths are ZCode's own, with no space
builtin=${ZCODE_BUILTIN_PROVIDER_CONFIG_FILE:-$(ls -t "$HOME"/.zcode/v2/runtime/provider/*/*/endpoint-*/zcode-builtin.json 2>/dev/null | head -n 1)}
[ -n "$builtin" ] || { echo "$0: no downloaded provider config; start the ZCode desktop once" >&2; exit 2; }

db=$store/cli/db/db.sqlite
zcode() { ZCODE_STORAGE_DIR=$store ZCODE_SESSION_DB_PATH=$db node "$cli" "$@"; }
# immutable: no CLI writes the database between two runs.
sql() { sqlite3 "file:$db?immutable=1" "$1"; }
if [ ! -f "$store/cli/plugins/installed_plugins.json" ]; then
  zcode plugins marketplace add "$root" >/dev/null
  zcode plugins install craft@kalinichenko >/dev/null
fi
before=0
[ ! -f "$db" ] || before=$(sql 'select coalesce(max(time_created), 0) from part')

profile=$store.provider.json out=$store.out.json
trap 'rm -f "$profile" "$out"' EXIT
(umask 077 && jq -n --arg m "${GLM_MODEL:-GLM-5.4}" '{schemaVersion: 1, config: {
  providerConfigRules: {providerRules: [{providerId: "zai-eval", templateId: "zai-api", enabled: true,
    config: {group: "standard-personal", access: {type: "zhipu-coding-plan-api-key", apiKey: env.ZAI_API_KEY}}}]},
  modelConfigRules: {providerModelRules: [], manualProviderModelRules: []},
  defaultModelSelection: {providerId: "zai-eval", modelId: $m}}}' >"$profile")
unset ZAI_API_KEY
status=0
ZCODE_BUILTIN_PROVIDER_CONFIG_FILE=$builtin ZCODE_PERSONAL_PROVIDER_CONFIG_FILE=$profile \
  zcode --prompt "$prompt" --json --cwd "$work" ${session:+--resume "$session"} >"$out" || status=$?

[ ! -f "$db" ] || sql "select json_object('type', 'assistant', 'parent_tool_use_id', s.parent_id,
    'message', json_object('model', coalesce((select u.model_id from model_usage u
      where u.assistant_message_id = m.id order by u.started_at desc limit 1), json_extract(m.data, '\$.modelId')),
    'content', json_array(case json_extract(p.data, '\$.type')
      when 'text' then json_object('type', 'text', 'text', json_extract(p.data, '\$.text'))
      else json_object('type', 'tool_use', 'name', json_extract(p.data, '\$.tool'),
        'input', json(coalesce(json_extract(p.data, '\$.state.input'), '{}'))) end)))
  from part p join message m on m.id = p.message_id join session s on s.id = p.session_id
  where p.time_created > $before and json_extract(m.data, '\$.role') = 'assistant'
    and json_extract(p.data, '\$.type') in ('text', 'tool')
  order by p.time_created, p.sequence"
jq -ec --argjson status "$status" '{type: "result", subtype: (if $status == 0 then "success" else "error" end),
  is_error: ($status != 0), result: (.response // ""), session_id: .sessionId, total_cost_usd: null}' "$out" 2>/dev/null ||
  jq -nc --argjson status "$status" '{type: "result", subtype: "error", is_error: true, result: "", total_cost_usd: null, exit_code: $status}'
