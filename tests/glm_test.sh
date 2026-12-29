#!/usr/bin/env bash
# Runs tests/glm.sh (#574) with no model and no network.
#
# It runs a command with a stub claude first on PATH. The stub must get the
# address, the key and the model of each alias, and no ANTHROPIC_API_KEY. The
# two lines of claude on a model that it does not know drop out of its stderr,
# and no other line does.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "glm_test: $1" >&2
  [ -z "${2:-}" ] || printf '%s\n' "$2" >&2
  exit 1
}

mkdir "$tmp/claude"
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

echo 'glm_test: ok'
