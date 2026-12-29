# 0021 A new user learns craft from a page and a post on the author's blog, not from a site of its own

- Status: accepted
- Level: project
- Date: 2026-12-07

## Updates

- 2026-12-28 #336: Decision. Was: "When both are live, the repository's homepage points to the page, and craft goes to the Claude plugin directory and to awesome-claude-code."
- 2026-12-28 #641: Rests on. Was: "Scenario pictures exist for 2 of the 12 skills".
- 2026-12-29 #690: Options considered. Was: "it shows `main` while an install holds a release (PDR 0015)".
- 2026-12-30 #688: Rests on. Was: "Scenario pictures exist for 2 of the 13 skills".

## Decision

We will show craft to new users through a project page and one post on
kalinichenko.dev, the author's blog, not through a site of its own on a
subdomain. The page says whom craft is for and what it does, with the two
overview pictures and the three hosts, and sends the reader to the README to
install. The post shows one scenario from an issue to the merge, with its date
and the craft version. The README and the README of each skill stay the
source of the details. When both are live, the repository's homepage points
to the page, and craft goes to awesome-claude-code. craft does not go to the
Claude plugin directory while that directory takes command hooks and scripts
only from a Verified organization: craft keeps its hooks and its scripts.
Until then the plugin keeps the name `craft` (ADR 0002), which the directory
holds for a connector of another owner.

## Rests on

- Few people find craft now. On 2026-12-07 it had 4 stars and 0 forks, and
  of its 317 issues one was by another person. In the 14 days to that date,
  GitHub traffic showed 48 unique visitors, and the only referrers were
  github.com (4 unique) and Google (1 unique), by `gh api`.
- A site of its own brings no readers by itself: vaultmd, another project of
  the author, has one at `vaultmd.kalinichenko.dev`, and on 2026-12-07 its
  repository had 0 stars and one referrer in 14 days.
- A site of its own is a second copy of a text that changes often: from
  2026-10-06 to 2026-12-05, `README.md` changed in 69 commits (PDR 0019)
  and `skills/*/README.md` in 86, by `git log`.
- Scenario pictures exist for 2 of the 14 skills, 9 files in `docs/github/`
  and `docs/roadmap/`; a site that shows each skill with pictures needs about
  30 to 50 more.
- The blog already has a projects section of 4 pages that lists the related
  posts by tag, an RSS feed and posts about Claude Code, and no page or post
  about craft.
- On 2026-12-07 both product readers, Fable and Codex, each with a web
  search, gave "do it another way" with this option first. The person chose
  it the same day.
- The Claude plugin directory does not take craft as it is. On 2026-12-28
  its Validate read `main` at `b2a3dbb` and gave 4 blocking findings that do
  not depend on the name: it takes command hooks, scripts, manifest fields
  outside its lists and a plugin that it cannot read completely only from a
  Verified organization (#336). On that day the public checklist
  (https://claude.com/docs/plugins/pre-submission-checklist.md) did not
  give this rule: only Validate shows it. `hooks/hooks.json` has 6 command
  hooks, 4 of which give craft's rules to each session and subagent, and
  `hooks/` and `skills/` hold 28 scripts. The person chose the same day to
  keep both, as what sets craft apart, and to put the directory off. A
  request for the Verified status "needs a paid plan and a proven domain,
  and a person at Anthropic decides it"
  (https://claude.com/docs/directory/publish.md).
- A new name opens no channel while the directory is closed. The same
  Validate said that `craft` is the name of a connector in the directory,
  and that only its owner can publish under it. On 2026-12-28, 12 other
  plugin manifests on GitHub had the name `craft`, by `gh api`, and no
  person is known who looked for craft and found another plugin (#502).

## Revisit when

In the 14 days after the post, kalinichenko.dev brings at least 20 unique
visitors to the repository by its traffic referrers, or people other than
the author open 5 issues.

For the Claude plugin directory and the name `craft`: the organization is
Verified, or a new run of Validate on `main` gives no blocking finding. A
submission then needs another name of the plugin, and a fix or an appeal
for each other finding that the scan refuses (#336).

## Options considered

- A page and a post on the blog: chosen by the person.
- A site of its own on a subdomain, with each skill and its pictures: 2 to 4
  days, 30 to 50 new pictures, and a second copy to keep true at each
  release, with no proof that it brings readers.
- A documentation site on GitHub Pages, built from the README files: no
  second copy, but 1 to 2 days for the build and CI, no readers by itself,
  and it shows `main` while an install in Claude Code or ZCode holds a
  release (PDR 0015). The
  first step when the condition to revisit comes.
- Nothing: no work, and the README already says what craft is, whom it is
  for and how to start, but a new user has no way to find craft.
- The Claude plugin directory when the page and the post are live, the
  choice until 2026-12-28: the directory takes command hooks and scripts
  only from a Verified organization, and craft without them is another
  product.
- A new name of the plugin and the repository in the release that drops
  superpowers (#502): 93 files in the first rename (#220), a rerun of the
  evals that name the prefix, and a move by hand in each host that does
  not read a `renames` map and in each file of a user that holds the
  prefix, for a directory that stays closed.

## Links

PDR 0015, PDR 0019, PDR 0020, ADR 0002, #336, #502,
[kalinichenko88/kalinichenko88.github.io#117](https://github.com/kalinichenko88/kalinichenko88.github.io/issues/117)
