#!/usr/bin/env bash
# Injects rules.md as the base prompt. A plugin has no slot for a CLAUDE.md or
# AGENTS.md, and hookSpecificOutput.additionalContext is the one shape Claude
# Code and Codex both read on SessionStart and SubagentStart; Claude drops plain
# stdout on SubagentStart. Escaped in bash so the hook needs no jq.
# Claude Code caps one additionalContext at 10,000 characters, and
# tests/rules_test.sh keeps rules.md under it (ADR 0004).

rules=$(<"$(dirname "$0")/../rules.md")
rules=${rules//$'\r'/} # a clone made before .gitattributes keeps CRLF
# An Explore subagent of Claude Code only reads, so it gets no rules (PDR
# 0012). The host gives the agent type on stdin; any other input, an empty
# one too, gives the rules, and so does an input of Codex, which has a
# turn_id. hooks.json has no matcher for it: its entry runs for each type.
if [ "$1" = SubagentStart ]; then
  IFS= read -r -d '' input || true
  [[ $input == *'"agent_type":"Explore"'* && $input != *'"turn_id":'* ]] && exit 0
fi
rules=${rules//\\/\\\\}
rules=${rules//\"/\\\"}
rules=${rules//$'\n'/\\n}
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' \
  "$1" "$rules"
