#!/usr/bin/env bash
# The PostToolUse hook of tests/flows_eval.sh. It adds "<id of the call> src"
# to <dir>.edits when the files of src/ changed since the call before, in the
# workspace <dir> or a worktree of it, and the same for the documents of docs/.
# So the order of the steps comes from the files, not from the text of a
# command. A change of a call that failed counts for the next call. A new
# worktree with the same files is no change.
#
# Usage: tests/flows_edits.sh <dir> <the JSON of the hook

set -eu
w=$1
id=$(jq -r '.tool_use_id // empty')
[ -n "$id" ] || exit 0
for part in src docs; do
  now=$(git -C "$w" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r t; do
    [ ! -d "$t/$part" ] || (cd "$t" && find "$part" -type f -exec cksum {} +)
  done | sort -u)
  [ "$now" = "$(cat "$w.$part")" ] || printf '%s %s\n' "$id" "$part" >>"$w.edits"
  printf '%s\n' "$now" >"$w.$part"
done
