# craft:typescript-conventions

House TypeScript style. A codebase that consistently does otherwise wins: the
agent matches it and says so.

## When it starts

- Before the first write or edit to a TypeScript file (`.ts`, `.tsx`, `.mts`,
  `.cts`) in a session. `rules.md` asks for it, so a subagent starts it too.
- The review of the architecture in `craft:review-loop`, when it runs, reads
  its rules for a branch that changes a TypeScript file.
- You write or review TypeScript: declare an object shape, place a type, an
  enum or a schema that several files use, name a new file or a constant,
  write a callback, reach for a dependency.
- You set up lint rules for a new TypeScript project.

## The rules

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **Types:** `type`, not `interface`, but for declaration merging;
  `strict: true` and no `any`; a check of each item of an array that comes from
  outside, by a guard or a schema.
- **Shape of the code:** braced bodies, a blank line before `return`, a name
  for each render condition.
- **Names and files:** CONSTANT_CASE for data written out at the top level of
  a module, camelCase for any other `const`, PascalCase for a component,
  kebab-case files, one entity per file. A type that several files use goes to
  `models/`, a schema to `schemas/`.
- **The runtime before a dependency:** `Intl`, `structuredClone` or `fetch`,
  at the version that the project pins.

## Recommended lint rules

The skill asks for a blank line before `return`. To make ESLint enforce it in
a project, add this rule from `@stylistic`:

```js
'@stylistic/padding-line-between-statements': [
  'error',
  { blankLine: 'always', prev: '*', next: 'return' },
],
```

It does not touch a `return` that is the only statement in its block.
