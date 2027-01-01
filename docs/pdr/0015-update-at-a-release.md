# 0015 An install of craft follows the branch `release`, which only a release moves

- Status: accepted
- Level: project
- Date: 2026-11-22

## Updates

- 2026-12-06 #482: Rests on. Was: "(the research doc, *The demand and the cost*)". That section holds the counts of the tracker; the request of the user is in the first paragraph of the research doc.
- 2026-12-29 #690: Title. Was: "An update of craft reaches each host at a release, not at a push".
- 2026-12-29 #690: Decision. Was: "Claude Code, Codex and ZCode then update craft at a release. A push to `main` with no release updates no install, in Claude Code too, where each push was an update before."
- 2027-01-01 #690: Title. Was: "An update of craft reaches Claude Code and ZCode at a release, not at a push".
- 2027-01-01 #690: Decision. Was: "Codex compares no version at an upgrade: it takes `main` at its next start after each push, and #690 decides whether that stays. A new install takes `main` as it is, under the last version."

## Decision

We will give the plugin one `version`, the same in `.claude-plugin/plugin.json`,
in the plugin's entry of `.claude-plugin/marketplace.json` and in
`.codex-plugin/plugin.json`. The branch `release` holds the commit of the last
release. Only `/release` moves the two. Each host installs craft from
`kalinichenko88/craft-skills@release`. So a push to `main` with no release
reaches no install, an update and a new install take the text of the release,
and the version of an install names its text. An install whose marketplace has
no `@release` still takes `main`, until its user adds the marketplace again.
`make check` fails when the three fields differ.

## Rests on

- ZCode offers an update only when the `version` of the marketplace entry is
  above the version of the installed manifest, and a manifest with no
  `version` is `0.0.0` (S: `zai-org/ZCode` at `fec9759`,
  `apps/zcode-cli/packages/adapters/src/plugins/version-compare.ts` and
  `marketplace.ts:2393-2440`). ZCode reads no marketplace file of its own
  before `.claude-plugin/marketplace.json` (`marketplace.ts:2380-2385`).
- With no `version`, ZCode CLI 0.17.3 printed "already up to date (0.0.0)"
  after new commits, through GitHub on 2026-11-20 and through a local folder
  on 2026-11-22. With the three fields at 2.5.1 and then 2.5.2 in a local
  folder, it printed "Updated plugin craft@kalinichenko from 2.5.1 to 2.5.2",
  and the install held the new code (row 11 of
  `docs/research/2026-11-16-zcode-third-host.md`).
- Claude Code takes the `version` of the manifest, then the one of the
  marketplace entry, and the commit SHA only when neither is set
  ([Versions and updates](https://code.claude.com/docs/en/plugins/loading.md#versions-and-updates)).
  So no form gives ZCode a version and keeps each push for Claude Code.
- Codex compares the git revision of the marketplace, and after an upgrade
  installs its plugins again with no check of the version (S: `openai/codex`
  at `rust-v0.180.0`, `codex-rs/core-plugins/src/marketplace_upgrade.rs` and
  `manager.rs:3461`). On 2026-12-29 an installed copy named 2.15.0 was equal
  to `main` at `7cad377`, not to the tag `v2.15.0`.
- Each host takes a ref in the source of a marketplace and follows it. A push
  to `main` alone changed no install, and the move of the branch brought the
  update: Codex 0.180.0, Claude Code 2.1.358 and ZCode CLI 0.18.4, each in a
  config folder of its own, on 2027-01-01 (#690). The form in Settings →
  Plugins of ZCode was not run.
- Before the branch, an install took text with no release: 47 commits came
  between 2.15.0 and 3.0.0, and Codex took each push under 2.15.0.
  ZCode CLI 0.18.4 printed "already up to date" for the same version, and
  copied the new text of `main` all the same (2027-01-01).
- A release came every 1 to 4 days: 19 tags from 2026-10-22 to 2026-11-19.
- One user asked for craft in ZCode, as that user's project allows no other
  agent (the research doc, its first paragraph).

## Revisit when

A fix waits on `main` for more than 7 days with no release, twice; or a
person asks for the update of each push in Claude Code.

## Options considered

- One `version` in the three fields, moved by `/release`: chosen.
- No `version` in the Claude manifests, and a reinstall in ZCode after each
  release: Claude Code keeps each push, and a ZCode user runs
  `plugins uninstall --force` and `plugins install` by hand.
- A `version` in the marketplace entry only: Claude Code stops at the
  version too, and ZCode compares the entry with `0.0.0` at each check.
- The branch `release` for the three hosts: chosen on 2027-01-01 (#690). It
  costs one push in `/release`, a ruleset that refuses a force push and the
  deletion of the branch, and one move for each install made before it.
- Codex follows `main`, and Claude Code and ZCode take `main` at a new install:
  the choice before #690. Dropped, as a version did not name the text, and each
  push that changes a file of the plugin stops its hooks in Codex until the
  person trusts them again.
- A tag that moves, in place of the branch: Codex 0.180.0 installs the plugin
  again at each upgrade from an annotated tag, also with nothing new.
- A `ref` in `.agents/plugins/marketplace.json`, which only Codex reads: an
  install made before moves by itself. But the release comes only with the next
  push to `main`, and an install from a local checkout takes the release from
  GitHub, not the checkout.
- A branch for ZCode alone that carries the versions: a branch outside the
  ruleset of `main`, a second install command, and ZCode CLI 0.17.3 kept the
  `#ref` of a GitHub source but cloned the default branch on 2026-11-22.

## Links

#464, #463, #690, M7 · The skills work in ZCode,
`docs/research/2026-11-16-zcode-third-host.md`
