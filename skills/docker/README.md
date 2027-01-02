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

## What it changes

`tests/docker_eval.sh` gives one task to Opus 5.6: a Dockerfile for a small
Node API, and its service in compose. On 2027-01-02, 10 of 10 runs with the
skill kept each of the 14 items of `tests/docker_checks.sh` (#760). Its text
then had the pattern `.env*`, and has `**/.env*` now. Without the skill:

| Item | Runs that kept it |
| --- | --- |
| An exact version of each image | 0 of 10 |
| The Debian release in the tag of the database | 0 of 10 |
| Dependabot entries for the Dockerfile and the compose file | 0 of 10 |
| Alpine as the base | 2 of 10 |
| `.env.local` out of the build | 4 of 10 |
| The newest release | none to judge, as no version was exact |
| The other eight | 8 to 10 of 10 |

The rules behind the other eight stay. The task does not reach each case that
they serve, as a Dockerfile with `COPY . .` or an image that runs with no
compose file, and each shorter text that the review read lost such a case.
