# craft:docker

Every image that a Dockerfile or a compose file names is the newest stable
release, pinned exactly, on the smallest base that runs the app.

## When it starts

- You write or review a Dockerfile, a compose file, a `.dockerignore` or a
  container entrypoint script.
- You add or bump an image: `FROM`, `COPY --from`, `image:` under a service.
- You choose a base image, or set up Dependabot or Renovate for images.
- A container takes ten seconds to stop.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **A version looked up today, not recalled**, on the line that the project's
  runtime pin chooses. Never a pre-release.
- **An exact pin**, as `node:<x.y.z>-alpine`, and Renovate or Dependabot to
  bump it.
- **No surprise migrations.** An image that the task is not about keeps its
  major and its variant, and a database keeps the major and the distribution
  of its volume.
- **The smallest base that runs the app.**
- **A `.dockerignore`** that keeps secrets, `.git` and build output out.
- **A clean stop.** The server gets SIGTERM.

## What it does not do

- **No step that sets `init: true` in compose.** In `tests/docker_eval.sh`,
  one task on a small Node API with a compose file, 10 of 10 runs without the
  skill set it on the service. The skill gives the step for an image that runs
  with no compose file (ADR 0009, #760).
- **No list of the files that pin a runtime.** In the same 10 runs, each
  session found the Node line of the project.
