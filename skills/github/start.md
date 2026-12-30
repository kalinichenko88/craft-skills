# A change with no issue starts in a worktree

Its row in `SKILL.md` sends you here before the first edit of the change. An
issue taken into work has its own way to a worktree, in `take-in.md`.

**The change starts in a worktree**, by default, so that two sessions in one
repository do not change the same files. This line is the explicit instruction
a harness's worktree tool waits for. Work where you are when one of these
holds:

- The person or the project's instructions say so: "here", "on main", "stay on
  this branch".
- The work is on changes that only this checkout holds, in a commit or not, or
  it goes on with the branch that is checked out.
- There is no `origin`, or it has no commit yet to start from. The script
  stops at both.

Else:

1. Name the branch for what the work is: `<type>/<two to four words>`, the
   type from *Commits* in `SKILL.md`, in English.
2. Run the script. For "a branch only", add `--here`: it makes the branch in
   the current checkout, and no worktree.

   ```bash
   bash <dir>/scripts/worktree.sh --no-issue fix/empty-csv-line
   ```

   It makes the branch from the newest commit of the remote's default branch,
   and prints the path to work in as its last line. It stops when a local
   branch has that name, and lists its commits that are on no remote. When
   the branch holds this work, run it again with `--local`; else take another
   name. At any other error that the list above does not name, give it to the
   person and stop, with no edit.
3. Move there, when the path is not the checkout that the session is in. In
   Claude Code, wait until each subagent that you sent returns, and then call
   `EnterWorktree` with the path. It refuses the folder that the session is
   in, so do not `cd` there first. In Codex, take the path as the `workdir` of
   every command, and patch each file under it.
4. Tell the person the branch. When you moved, tell them the path too: the
   files of the checkout that they look at do not change.
