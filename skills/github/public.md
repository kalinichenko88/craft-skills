# A write to a public repository

*Public repositories* in `SKILL.md` sends you here.

`PUBLIC` means that everybody can read the text, and search engines index it.
In a public repository, a case from a private source goes in only as its shape
and its counts. A source is public only when anybody can open it without a
login: a public repository, docs, a package page, a CVE record. Every other
source is private:

- A repository for which `gh repo view <owner/name> --json visibility` prints
  `PRIVATE` or `INTERNAL`, or fails. A local checkout of one.
- A work tracker, a wiki or a chat.
- A log, a file or notes that the person gives you for the work, with their
  consent too: do not offer to publish them.
- The data of a person or a customer.

Two texts are not a private source for the text that a repository gets: the
repository's own content, as its paths, numbers and code, and a text that the
person asks you to put there unasked, as a post or an issue that they dictate,
except a detail in it from a source that is not their own.

From a private source, leave out each detail that names the source or its
content:

| Leave out | Write instead |
| --- | --- |
| The repository, the organization, a URL, a local path | "a private tracker with 100 open issues" |
| Issue and PR numbers, titles, quotes | The count and the shape: "two issues that cite the same `path:line`" |
| File paths, branch names, identifiers, code | The same case with neutral names: `src/a.ts:42`, `parseOrderCsv` → `parseRows` |
| People and customers | The role: "a customer", "a teammate" |

Record a fixture from a public source when one has the shape, for example the
issues of the repository you write to. When only a private source has the
shape, keep its structure and every character the case depends on —
whitespace, markup, order, a keyword — and replace the rest of its text as the
table says. Write in the PR description that the fixture is a rewritten
private payload, without a name of the source.

An edit does not remove the old text. GitHub keeps the old body of an issue, a
PR or a comment in its edit history, and an old title in the timeline. After a
force push, the PR timeline still shows the old commit's SHA, and the commit
stays readable by it. So check before the write. When private text went out,
tell the person what went out and where. The person decides what to do.
