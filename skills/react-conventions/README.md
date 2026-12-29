# craft:react-conventions

Layer and feature boundaries in a React app, where a sub-component's own files
go, request state as one union, a hook for each of a component's two jobs, no
`ref.current` in render, and an error boundary at the app level and at each
route. Each rule is one that agents broke in a test without it.

A codebase that consistently places files or imports features its own way
wins: the agent matches it and says so. The direction of imports does not
yield.

## When it starts

- Before the first write or edit to a React component or hook in a session.
  `rules.md` asks for it, so a subagent starts it too.
- The review of the architecture in `craft:review-loop`, when it runs, reads
  its rules for a branch that changes React code.
- You add a feature beside existing ones, or import from another feature or
  layer.
- One feature needs something that another feature owns.
- You add a hook, a helper or a constant that one sub-component uses.
- You register a reducer, a route or a provider.
- A component holds a request's loading, error and data.
- One component holds two requests, as loading its options and creating an
  option.
- You read a value from `useRef`, or write `usePrevious`.
- You set up the app's layout or routes, or an error boundary, or a render
  error leaves a white screen.

## The rules

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **Layers import downward only:** `app → features → shared → ui → core`.
- **A feature uses another only through its `index.ts`, in one direction.**
- **A part's own files live in its folder**, and a file that two parts use in
  their nearest common folder.
- **A request's state is one union**, not three flags that can disagree,
  unless a data library of the project holds it.
- **A component with two jobs gives each one a hook.** A job is a request and
  its state: count the jobs, not the lines.
- **Render reads props, state and context, not refs.**
- **The app root and each route have an error boundary.**
