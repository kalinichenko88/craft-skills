#!/usr/bin/env bash
# Runs the two runners on GLM (#574) with no model and no network.
#
# tests/glm.sh runs a command with a stub claude first on PATH. The stub
# must get the address, the key and the model of each alias, and no
# ANTHROPIC_API_KEY. The two lines of claude on a model that it does not
# know drop out of its stderr, and no other line does.
#
# tests/zcode.sh runs with a stub node first on PATH in place of the ZCode
# CLI. The stub installs no plugin, writes a session database with a main
# session and a subagent, and records what the run gives it. The test checks
# the stream-json of each turn, the resume of turn 2 with only its own
# parts, the result of a failed run, the parts of a stopped run that its
# CLI left in the WAL, the newest provider config that the
# desktop downloads, the model of the profile, and the key: only in the
# profile, never in the CLI's environment, and gone at the end. Without
# sqlite3, it skips tests/zcode.sh and says so.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "glm_test: $1" >&2
  [ -z "${2:-}" ] || printf '%s\n' "$2" >&2
  exit 1
}

mkdir "$tmp/claude" "$tmp/bin" "$tmp/work"
cat >"$tmp/claude/claude" <<'EOF'
#!/usr/bin/env bash
echo "$ANTHROPIC_BASE_URL $ANTHROPIC_AUTH_TOKEN ${ANTHROPIC_API_KEY-none} $ANTHROPIC_DEFAULT_OPUS_MODEL $ANTHROPIC_DEFAULT_FABLE_MODEL" \
  "$ANTHROPIC_DEFAULT_SONNET_MODEL $ANTHROPIC_DEFAULT_HAIKU_MODEL $ANTHROPIC_SMALL_FAST_MODEL $*"
echo '[claude-code:unrecognized_model] {"model":"glm-x"}' >&2
echo '⚠ claude.ai connectors are disabled because ANTHROPIC_API_KEY or another auth source is set' >&2
echo 'a real error' >&2
exit 7
EOF
chmod +x "$tmp/claude/claude"
# Sorted: the stderr of claude comes through a filter, which can write after
# the next line of the command.
out=$(PATH="$tmp/claude:$PATH" ANTHROPIC_API_KEY=sk-ant ZAI_API_KEY=test.key GLM_MODEL=glm-x \
  bash "$root/tests/glm.sh" bash -c 'claude -p hi 2>&1; echo "exit $?"' | LC_ALL=C sort)
[ "$out" = 'a real error
exit 7
https://api.z.ai/api/anthropic test.key none glm-x glm-x glm-x glm-x glm-x -p hi' ] || fail 'glm.sh does not run claude on the GLM model with its own stderr' "$out"

command -v sqlite3 >/dev/null || { echo 'glm_test: tests/zcode.sh not run, no sqlite3'; echo 'glm_test: ok'; exit 0; }
# The configs that the desktop downloads: the run takes the newest.
p=$tmp/home/.zcode/v2/runtime/provider/darwin-aarch64
mkdir -p "$p/old/endpoint-1" "$p/new/endpoint-1"
touch -t 202601010000 "$p/old/endpoint-1/zcode-builtin.json"
touch "$tmp/cli.cjs" "$p/new/endpoint-1/zcode-builtin.json"
cat >"$tmp/bin/node" <<'EOF'
#!/usr/bin/env bash
set -eu
shift # the path of the CLI
s=$ZCODE_STORAGE_DIR
case $1 in plugins)
  echo "$*" >>"$s/plugins.log"
  mkdir -p "$s/cli/plugins" && echo '{}' >"$s/cli/plugins/installed_plugins.json"
  exit 0 ;;
esac
[ -z "${ZAI_API_KEY:-}" ] || echo "the CLI got ZAI_API_KEY" >>"$s/faults"
[ "$ZCODE_SESSION_DB_PATH" = "$s/cli/db/db.sqlite" ] || echo "db: $ZCODE_SESSION_DB_PATH" >>"$s/faults"
[ "$ZCODE_BUILTIN_PROVIDER_CONFIG_FILE" = "${s%/*}/home/.zcode/v2/runtime/provider/darwin-aarch64/new/endpoint-1/zcode-builtin.json" ] || echo "builtin: $ZCODE_BUILTIN_PROVIDER_CONFIG_FILE" >>"$s/faults"
jq -r '.config | .providerConfigRules.providerRules[0] as $r
  | "\($r.config.access.apiKey) \(.defaultModelSelection.modelId) \(.defaultModelSelection.providerId == $r.providerId)"' \
  "$ZCODE_PERSONAL_PROVIDER_CONFIG_FILE" >"$s/key.seen"
echo "$*" >>"$s/args.log"
case $2 in fail*) exit 3 ;; esac
mkdir -p "$s/cli/db"
# A stopped turn, as one that SIGINT ends, leaves its rows in the WAL.
wal=
[ "$2" != stopped ] || wal=1
q() { sqlite3 "$ZCODE_SESSION_DB_PATH" ${wal:+'.dbconfig no_ckpt_on_close on' 'pragma journal_mode=wal'} "$1" >/dev/null; }
part() { q "insert into part values ('$1', '$2', '$3', $4, '$5', 0)"; }
if [[ $* != *'--resume s1' ]]; then
  q "create table session (id text, parent_id text);
    create table message (id text, session_id text, time_created integer, data text);
    create table part (id text, message_id text, session_id text, time_created integer, data text, sequence integer);
    create table model_usage (assistant_message_id text, model_id text, started_at integer);
    insert into session values ('s1', null), ('s2', 's1');
    insert into message values ('m1', 's1', 1000, '{\"role\":\"user\"}'),
      ('m2', 's1', 1001, '{\"role\":\"assistant\",\"modelId\":\"GLM-5.4\"}'),
      ('m3', 's2', 1002, '{\"role\":\"assistant\",\"modelId\":\"GLM-5.4\"}');
    insert into model_usage values ('m2', 'glm-retry', 0), ('m2', 'GLM-5.4', 1), ('m3', 'glm-5.3', 2)"
  # Out of order: the output follows the time of each part.
  part p5 m2 s1 1004 '{"type":"text","text":"first"}'
  part p1 m1 s1 1000 '{"type":"text","text":"the prompt"}'
  part p2 m2 s1 1001 '{"type":"tool","tool":"Bash","state":{"status":"completed","input":{"command":"gh issue list"}}}'
  part p3 m3 s2 1002 '{"type":"tool","tool":"Read","state":{"input":{"file_path":"a.md"}}}'
  part p4 m2 s1 1003 '{"type":"reasoning","text":"hidden"}'
  [ -z "$wal" ] || exit 130
  echo '{"sessionId":"s1","response":"first"}'
else
  q "insert into message values ('m4', 's1', 2000, '{\"role\":\"assistant\",\"modelId\":\"GLM-5.4\"}')"; q "insert into model_usage values ('m4', 'GLM-5.4', 3)"
  part p6 m4 s1 2000 '{"type":"text","text":"second"}'
  echo '{"sessionId":"s1","response":"second"}'
fi
EOF
chmod +x "$tmp/bin/node"

zc() {
  env -u ZCODE_BUILTIN_PROVIDER_CONFIG_FILE PATH="$tmp/bin:$PATH" HOME="$tmp/home" ZAI_API_KEY=test.key ZCODE_CLI="$tmp/cli.cjs" \
    bash "$root/tests/zcode.sh" "$@"
}
store=$tmp/store

out=$(zc "$store" "$tmp/work" 'turn one')
[ "$out" = '{"type":"assistant","parent_tool_use_id":null,"message":{"model":"GLM-5.4","content":[{"type":"tool_use","name":"Bash","input":{"command":"gh issue list"}}]}}
{"type":"assistant","parent_tool_use_id":"s1","message":{"model":"glm-5.3","content":[{"type":"tool_use","name":"Read","input":{"file_path":"a.md"}}]}}
{"type":"assistant","parent_tool_use_id":null,"message":{"model":"GLM-5.4","content":[{"type":"text","text":"first"}]}}
{"type":"result","subtype":"success","is_error":false,"result":"first","session_id":"s1","total_cost_usd":null}' ] ||
  fail 'turn 1 is not the stream-json of its parts' "$out"
[ "$(cat "$store/plugins.log")" = "plugins marketplace add $root
plugins install craft@kalinichenko" ] || fail 'the first run of a store does not install craft from the checkout' "$(cat "$store/plugins.log")"

out=$(zc "$store" "$tmp/work" 'turn two' "$(jq -r 'select(.session_id) | .session_id' <<<"$out")")
[ "$out" = '{"type":"assistant","parent_tool_use_id":null,"message":{"model":"GLM-5.4","content":[{"type":"text","text":"second"}]}}
{"type":"result","subtype":"success","is_error":false,"result":"second","session_id":"s1","total_cost_usd":null}' ] ||
  fail 'turn 2 does not give only its own parts' "$out"
[ "$(wc -l <"$store/plugins.log")" -eq 2 ] || fail 'the second run of a store installs craft again'
[ "$(cat "$store/args.log")" = "--prompt turn one --json --cwd $tmp/work
--prompt turn two --json --cwd $tmp/work --resume s1" ] ||
  fail 'turn 2 does not resume the session of turn 1, or turn 1 resumes one' "$(cat "$store/args.log")"

out=$(GLM_MODEL=glm-y zc "$tmp/failed" "$tmp/work" 'fail')
[ "$out" = '{"type":"result","subtype":"error","is_error":true,"result":"","session_id":null,"total_cost_usd":null}' ] ||
  fail 'a failed run gives no error result' "$out"

out=$(zc "$tmp/stopped" "$tmp/work" 'stopped' 2>/dev/null) || true
[ "$out" = '{"type":"assistant","parent_tool_use_id":null,"message":{"model":"GLM-5.4","content":[{"type":"tool_use","name":"Bash","input":{"command":"gh issue list"}}]}}
{"type":"assistant","parent_tool_use_id":"s1","message":{"model":"glm-5.3","content":[{"type":"tool_use","name":"Read","input":{"file_path":"a.md"}}]}}
{"type":"assistant","parent_tool_use_id":null,"message":{"model":"GLM-5.4","content":[{"type":"text","text":"first"}]}}
{"type":"result","subtype":"error","is_error":true,"result":"","session_id":null,"total_cost_usd":null}' ] ||
  fail 'a stopped turn loses the parts that its CLI left in the WAL' "$out"

faults=$(cat "$tmp"/*/faults 2>/dev/null || true)
[ -z "$faults" ] || fail 'the CLI got a wrong environment' "$faults"
[ "$(cat "$store/key.seen" "$tmp/failed/key.seen")" = 'test.key GLM-5.4 true
test.key glm-y true' ] || fail 'the profile does not hold the key, the model and its provider'
left=$(find "$tmp" -name '*.provider.json' -o -name '*.out.json')
[ -z "$left" ] || fail 'a run leaves its profile or its output' "$left"
grep -rqF test.key "$tmp/store" "$tmp/failed" --exclude key.seen && fail 'the key is in a file of the store'

echo 'glm_test: ok'
