#!/usr/bin/env bash
# Runs a command that starts `claude -p`, as an eval, on a GLM model through
# the Anthropic-compatible address of Z.ai (#574). Claude Code reads the
# address, the key and the model of each alias from the environment, so the
# eval's own --model opus, fable, sonnet or haiku reaches GLM_MODEL, and no
# eval changes. With no wrapper, each eval runs on the models of Anthropic.
# This measures the model, not ZCode: tests/zcode.sh runs the ZCode CLI.
#
# The key comes only from ZAI_API_KEY, a Z.ai Coding Plan API key. Each
# session of the command gets it as ANTHROPIC_AUTH_TOKEN, so a tool call of
# the session can read it.
#
# On a model that it does not know, and with a key that takes precedence
# over the claude.ai login, claude prints a line of each on stderr, which an
# eval keeps in its stream-json log. A claude first on PATH drops the two.
#
# Usage: ZAI_API_KEY=<key> [GLM_MODEL=glm-5.4] tests/glm.sh <command> [args...]

set -eu

[ $# -gt 0 ] || { echo "usage: ZAI_API_KEY=<key> [GLM_MODEL=glm-5.4] $0 <command> [args...]" >&2; exit 2; }
[ -n "${ZAI_API_KEY:-}" ] || { echo "$0: no ZAI_API_KEY" >&2; exit 2; }
m=${GLM_MODEL:-glm-5.4}
unset ANTHROPIC_API_KEY
export ANTHROPIC_BASE_URL=https://api.z.ai/api/anthropic ANTHROPIC_AUTH_TOKEN="$ZAI_API_KEY" \
  ANTHROPIC_DEFAULT_OPUS_MODEL="$m" ANTHROPIC_DEFAULT_FABLE_MODEL="$m" \
  ANTHROPIC_DEFAULT_SONNET_MODEL="$m" ANTHROPIC_DEFAULT_HAIKU_MODEL="$m" ANTHROPIC_SMALL_FAST_MODEL="$m"
real=$(command -v claude) || { echo "$0: no claude command" >&2; exit 2; }
bin=$(mktemp -d)
trap 'rm -rf "$bin"' EXIT
printf '#!/usr/bin/env bash\nexec %q "$@" 2> >(grep -vE %q >&2)\n' "$real" \
  '^\[claude-code:unrecognized_model\] |claude\.ai connectors are disabled because' >"$bin/claude"
chmod +x "$bin/claude"
PATH=$bin:$PATH "$@"
