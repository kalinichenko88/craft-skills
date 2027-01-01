---
name: release
description: Use when releasing the craft plugin from main.
disable-model-invocation: true
argument-hint: "[major|minor|patch]"
---

# Release

A release is a `vX.Y.Z` tag on `main`, the same `version` in
`.codex-plugin/plugin.json`, in `.claude-plugin/plugin.json` and in the
plugin's entry of `.claude-plugin/marketplace.json`, a section in
`CHANGELOG.md`, and a GitHub release whose notes give each breaking change and
the most visible changes of that section, and one sentence for each other
group. An install from `@release` follows the branch `release`, which only this
skill moves, to the commit of the tag (PDR 0015). Claude Code and ZCode also
compare that `version`.
`make check` fails when the three fields differ.

This skill is the only place `version` and `CHANGELOG.md` change; other pull
requests leave them alone. It releases what is already on `main`: merging
another pull request is a separate decision, never a step of the release,
except the table of the runs in step 3. The
release commit itself reaches `main` through a pull request of its own, as
every change does: the ruleset of `main` requires the checks.

Each command runs in a fresh shell, so `$last`, `$version`, `$base`,
`$merge`, `$report` and `$notes` below stand for values: write the real ones
(`v0.1.0`, `0.2.0`, a commit hash, a path) into every later command.

1. **Start from `main`.** Run `git fetch origin --tags`. Stop and say why if the
   branch is not `main` or the tree is dirty. When its one change is
   `tests/flows_runs.tsv`, it holds the rows of paid runs: offer the person to
   bring them to `main` as step 3 does. Behind `origin/main`: `git merge
   --ff-only origin/main`. Stop if that fails, or if `HEAD` is still not
   `origin/main` — local commits the remote does not have. `git rev-parse HEAD`
   is `$base`, the commit that the release covers.
2. **Read what is unreleased.** `last=$(git describe --tags --abbrev=0 --match 'v[0-9]*')`, then
   `git log --format='%h %s' "$last"..HEAD`.
   A log line is the short hash, a space and the subject; steps 4 and 5 read
   the subject. No commits since the tag: stop, there is nothing to release. If
   `jq -r .version .codex-plugin/plugin.json` is not `${last#v}`, stop: the field
   moved outside a release, and that has to be undone first. The same for
   `CHANGELOG.md`: if `grep -m1 '^## ' CHANGELOG.md` is not `## ${last#v} ...`,
   a section was written outside a release; stop.
3. **Run the cases that the release can change** (#652). This script calls no
   model:

   ```sh
   bash .claude/skills/release/scripts/due.sh
   ```

   For Claude Code and for Codex, it prints the cases of `tests/flows_eval.sh`
   that are due, each with the mean cost of a run, or `no price` when none is
   on record, as for each case in Codex. Its last heading names the evals of
   `craft:writing` and of the conventions skills. With no case and no eval in
   the list, go on to step 4. Else show the person the whole list, also when
   the release starts again at step 1 and the person answered for a part of it
   before: a text can have changed since. Ask one question for each of these two
   that has an entry:

   - **The cases.** Say that one that fails runs two more times, and that one
     in Codex spends the weekly limit there, and its reader of a spec spends
     Claude. A yes is for their price and for the merge of their table. A case
     with a no stays due, and the release does not wait for it.
   - **The evals under the last heading.** Name the pull request that changed
     the text, and say whether the eval ran on the text as it is now, there or
     in this release. Give a price only when an earlier pull request names
     one. After a yes, run it as its row in `CONTRIBUTING.md` says, with `$last`
     as the base where the row names one, and show the person the result: the
     person decides whether the release goes on.

   Run what got a yes, and take each other case out of its `run:` command. Run
   one command after the other, with no other eval or review at the same time.
   Each `run:` command writes the rows of its cases to
   `tests/flows_runs.tsv`, and prints two kinds of lines to tell the person:

   - `LOST`, with no `WAIT` for the same case: a run broke off, as at a used-up
     limit. The case stays due, and the release does not wait for it.
   - `WAIT`: the case failed in two runs or more, also when a third one broke
     off. Show each `FAIL` line of it.

   When the table changed, bring it to `main`, whatever else `main` got in the
   meantime: commit it alone on a branch, as
   `test(scenarios): record the last runs of the flows eval`, open its pull
   request with no review, wait for its checks, and merge it, each as
   `craft:github` says, with no *Finishing*. Then run `git switch main`. After
   a line `WAIT`, the release stops here. Else start again at step 1, as a new
   commit of `main` can make a case due. When the table did not change, go on
   to step 4.
4. **Pick the level.** `$ARGUMENTS` when it is `major`, `minor` or `patch`;
   empty, the highest that applies; anything else, stop and say it is not a
   level. A subject's type is everything before its first `:` —
   `feat(github)!` is type `feat`, scope `github`, breaking:

   | Level | When |
   | --- | --- |
   | major | a type ends in `!` |
   | minor | a type is `feat` |
   | patch | anything else, reverts included |

   Bump `${last#v}` by that level — a minor resets the patch, a major resets
   both.

   Then read what the repository gained. It has no limit, and it stops no
   release: when a part of it fails, say which, and go on with what is left.
   `$report` is a new file in the scratchpad:

   ```sh
   bash .claude/skills/release/scripts/growth.sh "$last" >"$report"
   ```

   With no report, go on to the yes. Else add the clones of code:

   ```sh
   { echo; bash skills/debt/scripts/clones.sh .; } >>"$report"
   ```

   Then send one `Agent` call with `model: "opus"` and this prompt:

   ```
   Read .claude/skills/release/growth-lens.md and do what it says.
   Ref: <the tag>
   Report: <the file>
   You are one reviewer that another agent runs: start no skill, change no file, and file nothing.
   ```

   Read the proof of each `cut` answer in the tree, and drop an answer that
   the tree does not bear out.

   Show the subjects, the level and the new version. Then show the table of
   the net lines, the two lines that count the copies and the documents with
   no name, each answer of the reader that is not `bought`, and the count of
   each answer after the drops. Wait for a yes: it is for the level.
5. **Write the changelog section.** Insert it into `CHANGELOG.md` above the
   previous version's `## ` heading, under a heading `## $version - YYYY-MM-DD`
   with today's date. One line per subject from step 2, in `git log` order,
   grouped by type under `### Added` (`feat`), `### Changed` (every other type)
   and `### Fixed` (`fix`), in that order; leave out a group with no lines. A
   line is the scope in parentheses, then the subject without its type:
   `feat(github): check the citations (#24)` becomes `- (github) check the
   citations (#24)`. Every line has a scope. A subject with no scope gets one
   from the files its commit changes, `git show --name-only --format= <hash>`.
   Each file gives the area it belongs to:

   | Files | Area |
   | --- | --- |
   | `skills/<name>/`, and `docs/<name>/` when `skills/<name>/` exists | the skill without `-conventions`: `typescript` |
   | `.claude/skills/<name>/` | `<name>`: `release` |
   | `scenarios/<name>/` | the skill `<name>`: `github` |
   | any other file in `scenarios/` | `scenarios` |
   | `rules.md` | `rules` |
   | `hooks/` | `hooks` |
   | `.github/workflows/` | `ci` |
   | `.codex-plugin/`, `.agents/` | `codex` |
   | `tests/<name>_eval.sh` | the areas of the skills whose use it counts: `tests/skill_load_eval.sh` gives `go`, `react` and `typescript` |
   | any other test, and a fixture of a test | the area of the code the test runs: `tests/rules_test.sh` runs `hooks/rules.sh`, so `hooks` |

   Any other file gives no area: the root `README.md`, `CHANGELOG.md`, the
   `Makefile`, `.gitattributes`, `.claude-plugin/`. A manifest's description
   that only lists a new skill gives no area too. The scope is the areas in
   alphabetical order, comma-separated: `(react, typescript)`. Four or more
   areas, or none, give `(plugin)`. Breaking subjects (`!`) get `(breaking)` at
   the end of the line.
6. **Bump and check.** Set the three fields:

   ```sh
   for f in .codex-plugin/plugin.json .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
     tmp=$(mktemp) && jq --arg v "$version" 'if .plugins then .plugins[0].version = $v else .version = $v end' "$f" >"$tmp" && mv "$tmp" "$f" || exit 1
   done
   ```

   Then `make check`, and `grep "^## $version - " CHANGELOG.md` for the heading
   of step 5. If the loop or one of the two fails, restore the four files and
   stop.
7. **Merge through a pull request, then tag the merge commit.** Commit on a
   branch and push it:

   ```sh
   git switch -C "chore/release-$version"
   git commit -m "chore(release): bump the version to $version" -- .codex-plugin/plugin.json .claude-plugin/plugin.json .claude-plugin/marketplace.json CHANGELOG.md
   git push -u origin "chore/release-$version"
   ```

   After the push succeeds, in a separate command, with no review, as it
   changes only the version and the changelog:
   `gh pr create --assignee @me --title "chore(release): bump the version to $version" --body "The version in the Claude and Codex manifests and the $version section of CHANGELOG.md."`.
   Wait for its checks with `bash skills/github/scripts/checks.sh <PR>`, and
   stop when it fails. It can wait for twenty minutes: when the shell moves it
   to the background, wait for its end. When the person drops the release there, close it:
   `gh pr close <PR> --delete-branch`, then `git switch main`. When the checks
   pass, run `git fetch origin main`. If `origin/main` is not `$base`, `main`
   moved, and the section misses its new commits: close the release the same
   way, and start again at step 1; step 5 writes the section again. Otherwise
   merge as `merge.md` of `craft:github` says, with no *Finishing*, as the
   release closes no issue. `<commit>` is the release commit, the subject is
   `chore(release): bump the version to <version> (#<PR>)`, and the body:

   ```
   - Set the version to <version> in the Claude and Codex manifests
   - Add the <version> section to CHANGELOG.md
   ```

   A squash merge makes a new commit, so the tag goes on the commit that the
   merge put on `main`: `gh pr view <PR> --json mergeCommit --jq .mergeCommit.oid`
   is `$merge`. Run `git fetch origin main`. If `git rev-parse "$merge^"` is
   not `$base`, commits landed between the check and the merge: the release
   holds them, but its section, and maybe its level, do not. Stop before the
   tag, and show the person `git log --oneline "$base..$merge^"` with the
   level that step 4 gives for them: the person decides how to correct the
   release. Otherwise:

   ```sh
   git tag -a "v$version" -m "v$version" "$merge" &&
     git push --atomic origin "v$version" "${merge}:refs/heads/release" &&
     git switch main && git merge --ff-only origin/main
   ```

   When the push is refused, stop and show the person why: never force it.
8. **Write the notes and publish the GitHub release.** The notes are for a
   user of the plugin; `CHANGELOG.md` keeps every line. Write them with
   `craft:writing`, from the new section and the pull requests that it names,
   to `$notes`, a new file in the scratchpad. `gh release view v3.0.0` shows
   the form:

   - One sentence in bold: what the release gives.
   - `> **Breaking.**` for every line of the section with `(breaking)`: what
     stops working, and what a user has to do.
   - `## Highlights`: the most visible changes for a user, one item each, with
     the numbers of the pull requests.
   - `## Also in this release`: one sentence for each other group of changes,
     as the ones of one skill. The work on tests, evals and documents of the
     project is one group.
   - A link to the section of `CHANGELOG.md` at the tag `v$version`.

   Leave out a part that has nothing in it. Show the person the text and wait
   for a yes. Then:

   ```sh
   grep -q '[^[:space:]]' "$notes" && gh release create "v$version" --verify-tag --title "v$version" --notes-file "$notes"
   ```

   It is one shell line, so an empty or missing file stops the create: start
   this step again, with a new yes. Nothing in this file may read as a dollar sign
   followed by a digit: Claude Code replaces those with the skill's arguments
   before the model reads it. Without `--verify-tag`, a tag missing on the
   remote does not stop `gh`: it tags the default branch's HEAD and publishes
   the release there. With it, `gh` stops: run the tag push from step 7, then
   run this again. A failed `gh release create` leaves nothing to undo: fix the
   cause and run it again.
9. **Report** the new tag, the pull request, the release URL and the update steps from the
   README's *Update* section, the trust in `/hooks` included. Before it, file
   the `cut` answers of step 4 that the tree bears out, at most the three
   that remove the most lines, each as an issue through `craft:github`: its
   `filing.md` gives the label. The report names them, and each other answer
   that is not `bought`.
