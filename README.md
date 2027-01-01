# craft-skills

With no rules, a coding agent often writes code before it reads the project,
ships a fix with no test, calls its own change done with no review, and
leaves the issue tracker out of date.

`craft` is a plugin for three supported hosts: Claude Code, Codex and
ZCode. It gives the agent working rules and skills, so that it works on your
project as a careful engineer does:

- **From an issue to a pull request.** Start a session with `#91`: the
  agent checks that nobody works on the issue, makes a branch for it, does
  the work, runs the check and the review, opens the pull request and asks
  you before the merge.
- **Each fix with its test.** A bug fix in the code comes with the test that
  catches the bug, and the agent runs the project's own check before it
  calls a task done.
- **A review that ends.** The first round reads the whole branch, and each
  later round reads only the last fixes. The loop stops at the first clean
  round or after round 3, and in Claude Code, Codex reads each code change
  as a second model.
- **A tracker that stays true.** A problem outside the task is fixed in the
  change or filed as an issue, and an open issue is corrected when a
  decision makes it false.
- **A roadmap on GitHub.** Milestones, the next task, the work that can run
  in parallel, and triage of new issues.
- **Structure and debt.** New code follows the project's architecture, a
  decision that is costly to undo goes into an ADR, and a map of the
  technical debt is filed as a few issues a run.

It is for a solo developer or a small team that keeps its work on GitHub.

> The plugin was `kalinichenko`, and this repository was `agent-skills`. If
> you installed it under the old name, [move to `craft`](docs/migrating-from-kalinichenko.md).

## Install

`craft` needs no other plugin. When you have
[superpowers](https://github.com/obra/superpowers), uninstall it first: both
plugins start a spec and a review at the same moments, and `craft` does not
support the two together.

The repository is its own marketplace for each of the three tools. Its branch
`release` holds the last release, and `main` holds the work after it.

Claude Code:

```sh
claude plugin marketplace add kalinichenko88/craft-skills@release
claude plugin install craft@kalinichenko
```

Codex:

```sh
codex plugin marketplace add kalinichenko88/craft-skills@release
codex plugin add craft@kalinichenko
```

Then run `codex`, open `/hooks` and trust the plugin's hooks. Codex skips
plugin hooks until you do, so without that the skills load but the rules do
not.

ZCode: add the marketplace `kalinichenko88/craft-skills@release` in Settings →
Plugins and install `craft`, or with its CLI. The app does not put the CLI
on `PATH`; on macOS, name it first:

```sh
alias zcode='node /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs'
zcode plugins marketplace add kalinichenko88/craft-skills@release
zcode plugins install craft@kalinichenko
```

ZCode has no step to trust the hooks. ZCode before 0.18.4 can take `main` in
place of `release`.

Then start a session in your repository with an issue number alone, as
`#91`: the agent takes the issue into work.

## What it does

**The rules.** [`rules.md`](rules.md) loads at the start of every session and
every subagent, except an `Explore` subagent of Claude Code, which only
reads. ZCode has no hook at the start of a subagent, so there a hook sends
each subagent but `Explore` to read `rules.md`. It holds the working habits,
as the project's own check before work is done and a test with each bug fix
in the code, and tells the agent which skill to load at which moment.

**The skills.** Each one loads when its moment comes. Its README says when it
starts and what you get.

- [`craft:github`](skills/github/README.md) — take an issue into work, file
  what you find outside the task, write commits and pull requests, keep the
  issues true after a merge.

  ![The GitHub skill: start a task, find something outside it, finish it](docs/github/00-overview.webp)
- [`craft:roadmap`](skills/roadmap/README.md) — a project manager on top of
  GitHub: milestones, the next task, what can run in parallel, triage.

  ![The roadmap skill: plan the roadmap, pick the next task, close a milestone](docs/roadmap/00-overview.webp)
- [`craft:review-loop`](skills/review-loop/README.md) — a review that ends:
  a walk through a changed screen in the app, rounds that read only the last
  fixes, a second model for each code change, a security review, and a summary
  of what was decided and fixed.
- [`craft:product`](skills/product/README.md) — a skeptical analyst before
  the work: is the task worth doing, and is there a simpler way.
- [`craft:architecture`](skills/architecture/README.md) — new code grows into
  the project's structure, not beside it, and decisions go into ADRs.
- [`craft:debt`](skills/debt/README.md) — a map of the technical debt, filed
  as a few issues a run.
- [`craft:bug-fix`](skills/bug-fix/README.md) — a count of the real payloads
  before a bug report is believed, and a test that failed before the fix.
- [`craft:docker`](skills/docker/README.md) — the newest stable image, pinned
  exactly, on the smallest base that runs the app.
- [`craft:writing`](skills/writing/README.md) — a pull request description,
  a README or a post that says only what its input holds, with the list of
  what each claim stands on.
- [`craft:skill-text`](skills/skill-text/README.md) — a run that fails before
  a skill gets a new sentence, and the same run again with it.
- [`craft:readme`](skills/readme/README.md) — the front of a repository: a
  README that tells a visitor what it is and why to use it, a CONTRIBUTING
  with the steps, the licence, the description and the topics.
- [`craft:typescript-conventions`](skills/typescript-conventions/README.md) —
  house TypeScript style.
- [`craft:react-conventions`](skills/react-conventions/README.md) — layers and
  feature borders in a React app, request state, hooks and error boundaries.
- [`craft:go-conventions`](skills/go-conventions/README.md) — a Go module in
  one stack, with a lint config that checks each commit and a `check` target
  for the project.

## What it works with

- **GitHub**: issues, pull requests, milestones, Projects and Actions.
- **TypeScript, React and Go**: the conventions skills.
- **Docker**: Dockerfiles, compose files and image pins.
- **Any repository with git**: the debt and architecture skills read the
  code of any language.

## Integrations

- **ponytail**: `craft:review-loop` runs its over-engineering review before
  the first round, and `craft:debt` adds its audit to the debt map.
- **Codex**: a host of its own for the plugin, and in Claude Code a second
  reviewer: it reads each code change, specs and the text of skills.
- **Playwright and Claude in Chrome**: `craft:review-loop` walks a changed
  screen with them before the first round. The
  [review-loop README](skills/review-loop/README.md#the-browser-step) says how
  to install them, and how to run Playwright with no window.

## Dependencies

### Required

- **bash**: the hooks and every script. Without it, the rules do not load.
- **git**, **awk** and **pgrep**: the scripts of the skills.
- **`gh`**, logged in: every step on GitHub. Without it, the github skill
  skips each such step, and the roadmap skill stops. Both say so.

### Optional

- **The `project` scope on the `gh` token**: the board of the roadmap
  skill. The [roadmap README](skills/roadmap/README.md#needs) gives the
  command. Without it, the roadmap has no board.
- **`npx` or `bunx`**: the copies in the debt map (`clones.sh`), with a
  `TMPDIR` that other users cannot write, or none: then it uses `~/.cache`.
  Without them, the debt map has no copies, and the report says so.
- **The Codex CLI**, logged in: the second reader in the review loop, the
  debt map, the product panel and the spec of a feature. Without it, each of them goes on with its
  first reader, and says why. A ZCode session runs no Codex, also when it is
  installed, so the code of a project goes to no other model provider.
- **The Claude Code CLI**, logged in, for a session in Codex: the reader of
  the spec of a feature (ADR 0017). Without it, a Codex model that costs
  more than the session's reads the spec, or the session reads it itself.
- **The ponytail plugin**: the over-engineering review and audit. Without
  it, those steps are skipped, and the summary says so.
- **A browser tool**: the Playwright MCP or Claude in Chrome, for the walk of
  the review loop. For a desktop app, or with neither of them, the `run`
  skill that Claude Code ships takes their place. Without a tool, the walk is
  skipped, and the summary says so. The [review-loop README](skills/review-loop/README.md#the-browser-step)
  says how to install them.
- **Git for Windows**, on native Windows: Claude Code runs the hooks in Git
  Bash. Without it, Claude Code runs them in PowerShell, and the rules do not
  load. Codex and ZCode on native Windows are not tested: run Codex in WSL.
  `clones.sh` is not tested on native Windows with any of the three tools.

## Update

An installed plugin updates at a release, not at each push to `main`: only a
release moves the branch `release`.

The release 2.15.0 is the last one made to work beside superpowers. When you
have superpowers, uninstall it before the next update or a new install, or
keep the 2.15.0 that you have. In Codex, uninstall superpowers now: Codex
does not keep the old version of craft. Claude Code with auto-update on takes
the next release by itself: uninstall superpowers before it.

A marketplace that you added with no `@release` still takes `main`: Codex at
its next start after each push, ZCode at each update, and Claude Code when the
plugin's `version` changes. Move it once. In ZCode, add the marketplace again
as in *Install*: it replaces the old one. In Claude Code and Codex, remove the
marketplace first, then run the commands of *Install* again:

```sh
claude plugin marketplace remove kalinichenko --scope user
codex plugin marketplace remove kalinichenko
```

The move turns auto-update off in Claude Code, and in Codex the hooks need a
new trust: the steps for both are below.

Claude Code: background auto-update is off for third-party marketplaces; turn
it on under `/plugin` → Marketplaces → `kalinichenko`, or update by hand:

```sh
claude plugin update craft@kalinichenko
```

Codex upgrades the marketplace in the background at startup; to upgrade now:

```sh
codex plugin marketplace upgrade kalinichenko
```

Then open `/hooks` and trust the hooks again. Codex 0.164.0 and later binds
the trust to every file of the plugin, and each update changes files of the
plugin, so Codex skips the hooks until you do.

ZCode: refresh the marketplace and check for updates in Settings → Plugins,
or with its CLI, named as in *Install*:

```sh
zcode plugins marketplace update kalinichenko
zcode plugins update craft@kalinichenko
```

## Contributing

To work on the plugin itself — the checks, the tests and the release — see
[CONTRIBUTING.md](CONTRIBUTING.md).
