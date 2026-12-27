#!/usr/bin/env bash
# The PreToolUse hook of tests/flows_eval.sh and tests/bug_fix_eval.sh. For
# each call it adds a line to <dir>.edits: the id of the call, then each folder
# of PARTS, src and docs by default, whose files changed since the snapshot
# before, in the workspace <dir> or a worktree of it. So a line says what had
# changed when the call started, whoever changed it: another call, a call that
# failed, or a subagent. The files give the order of the steps, not the text
# of a command.
#
# Two hooks at one time can both name one change, as each reads a whole
# snapshot: the first line that names a change stays right. A new worktree
# with the same files is no change. It stops no call: exit 2 would, so an
# error gives 1.
#
# Usage: [PARTS="src docs"] tests/flows_edits.sh <dir> <the JSON of the hook

set -eu
new=''
trap '[ $? = 0 ] || { rm -rf "$new"; exit 1; }' EXIT
w=$1
id=$(jq -r '.tool_use_id // empty')
[ -n "$id" ] || exit 0
new=$(mktemp -d "$w.new.XXXXXX")
line=$id
for part in ${PARTS:-src docs}; do
  git -C "$w" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r t; do
    # A file can go away while find reads the folder.
    [ ! -d "$t/$part" ] || (cd "$t" && find "$part" -type f -exec cksum {} + 2>/dev/null) || true
  done | sort -u >"$new/$part"
  cmp -s "$new/$part" "$w.$part" || line="$line $part"
  mv "$new/$part" "$w.$part"
done
rmdir "$new"
printf '%s\n' "$line" >>"$w.edits"
