# craft:docker

Every image that a Dockerfile or a compose file names is the newest stable
release, pinned exactly, on the smallest base that runs the app.

## When it starts

- You write or review a Dockerfile, a compose file, a `.dockerignore` or a
  container entrypoint script.
- You add or bump an image: `FROM`, `COPY --from`, `image:` under a service.
- You choose a base image, or set up Dependabot or Renovate for images.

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
- **A `.dockerignore`** that keeps secrets out.
- **An entrypoint script that ends with `exec`**, so the server gets SIGTERM.

## What it does not do

- **No rule for what the agent does without the skill.** In
  `tests/docker_eval.sh`, one task on a small Node API, 10 of 10 runs without
  the skill set `init: true` on the service, so that it stops on SIGTERM, and
  kept `.git`, the dependencies and the build output out of the build. They
  also found the release line that the project pins with no list of the files
  that can pin it (ADR 0009, #760).
