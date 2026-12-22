# The build and the release

Read this before you write or change a Makefile, a workflow, a Dockerfile
or a GoReleaser config, and before you push a version tag. `craft:docker`
holds for the image, and *GitHub Actions* of `craft:github` for each
workflow: this file gives the Go part. The steps go in the order of the
work.

1. The Makefile has the targets `build`, `test`, `race`, `lint`, `fmt`,
   `generate`, `version` and `clean`, beside `check` and `lint-install` of
   *The check of a module*, and a service adds `docker`. A person and each
   workflow then build, test and stamp the version in one way.
2. `make build` writes each binary to `.bin/`, which `.gitignore` holds: it
   writes to a temporary name first, and `mv` renames that file over the old
   binary. A build that fails then leaves the old binary whole.
3. `main` declares `var revision string`, and the build stamps it with
   `-ldflags "-X main.revision=$(REVISION)"`. The Makefile makes `REVISION`
   from the tag, or else the branch, then the short hash and the time of the
   commit in UTC, joined with hyphens, as `v1.2.0-3f9c2ab-20261222T101500Z`.
   The time comes from git, as
   `TZ=UTC git log -1 --format=%cd --date=format-local:%Y%m%dT%H%M%SZ`, and
   never from the clock: two builds of one commit then give one version.
   CI gives the tag or the branch in `REF`, as its checkout has no branch.
4. The program prints that version with `--version`, and a test builds the
   binary and runs it with `--version`: a change that loses the flag then
   fails the test.
5. CI is one workflow, `build`, with one job: the tests with `-race`, the
   build and the check of its version, the lint, and the upload of the
   coverage, whose failure fails no build, as with `continue-on-error: true`
   on its step. The check runs the binary with `--version` and matches its
   output against the form of step 3, as
   `grep -Eqx '.+-[0-9a-f]{7,}-[0-9]{8}T[0-9]{6}Z'`, so that a build that
   lost the stamp fails.
6. Each workflow sets `permissions: contents: read` at its top, and a job
   that needs more, as the release, widens it for itself alone. Each
   checkout sets `persist-credentials: false`. A step of an action then
   cannot push with the token of the workflow. A workflow on a
   `workflow_run` trigger runs only after a run that a push started, as
   GitHub gives it the write token of the repository also after a run for
   a pull request from a fork, whose branch can have the name `main`. The
   condition of each of its jobs is an expression with no `${{ }}`, which
   joins `github.event.workflow_run.event == 'push'` to each other part
   with `&&`, with each `||` inside brackets, as
   `github.event.workflow_run.event == 'push' && (<a> || <b>)`. A job that
   needs a job that keeps this rule can instead have a condition with no
   `always()` and no `!` before a status function, as `!cancelled()`, or
   none: GitHub skips a job whose needed job it skipped, unless such a
   function runs it. A `${{ }}` with other text around it makes a string,
   which GitHub reads as true.
7. `go.mod` is the one source of the Go version: its `toolchain` line, or
   else its `go` line. `actions/setup-go` takes it with
   `go-version-file: go.mod`, the Go image of step 9 has it, and the machine
   of a program needs the same Go. This step holds in place of rule 2 of
   *GitHub Actions* in `craft:github`, which pins CI no lower than the
   machine: CI can then test a library on an older Go than the machine has,
   as step 1 of `library.md` keeps its `go` line a release behind. Run
   `bash <dir>/scripts/go-version.sh` in the module, where `<dir>` is this
   skill's base directory. When it prints `mismatch:`, give that line to the
   person in the report: the person moves the line of `go.mod`, or the Go of
   the machine.
8. CI runs the tests with `TZ` set to a zone other than UTC, as
   `Asia/Kathmandu`, whose offset is 5:45: a test that assumes UTC then
   fails in CI, not on the machine of a user.
9. Each image of the Dockerfile has its exact tag and its digest. The Go
   image of the build stage has the Go version of step 7, as
   `golang:1.27.4@sha256:<digest>` for `go 1.27.4` and no `toolchain`
   line. Here the digest goes past `craft:docker`, which pins a tagged
   image by its tag alone.
10. The image gets its version from CI in the build argument `REVISION`,
    which `make -s version` gives, and the build stage stamps it as step 3
    says: the image and the binary then report one version.
11. A workflow `docker` follows each run of `build` that a push to `main` or
    of a `v*` tag started and that passed, through `workflow_run`. It
    builds `linux/amd64` and `linux/arm64` on native runners, as
    `ubuntu-24.04` and `ubuntu-24.04-arm`, with no emulation, pushes each
    image by its digest, and joins the two under one tag with
    `docker buildx imagetools create`. The trigger has no `branches`
    filter, and the condition of its first job checks `head_branch` and
    the event, as step 6 says: the filter matches the branch of the run that
    the trigger follows ([GitHub](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onworkflow_runbranchesbranches-ignore)),
    and a run of a tag push has the tag as its branch, so a filter of
    `main` builds no image of a tag.
12. On a `vX.Y.Z` tag, a workflow `release` runs GoReleaser v2 with
    `goreleaser/goreleaser-action`. GoReleaser publishes the GitHub release
    with the archives, the deb and rpm packages, and a Homebrew cask.
13. The builds of `.goreleaser.yaml` set `CGO_ENABLED=0`, for `linux` and
    `darwin` on `amd64` and `arm64`, and stamp `main.revision` with the
    `REVISION` that the workflow takes from `make -s version`: a binary of
    the release then has the version of step 3.
14. The deb and rpm packages of a daemon carry its systemd unit, and the
    scripts of the install and of the removal, as a `postinstall` that makes
    the user of the service and a `preremove` that stops the service.
15. After each change of `.goreleaser.yaml`, run `goreleaser check`, or
    `go run github.com/goreleaser/goreleaser/v2@latest check` where
    GoReleaser is not installed, and fix each error that it gives. A wrong
    key then fails here, and not at the first tag.
16. The README goes in this order: the name, the intro, the features, a
    quick start, the install, the usage, the configuration with all the
    options, the development, and the license. The configuration
    holds the options block that `--help` prints, and a test checks that
    the two are the same, so that the README names each option that the
    program has, and no other.
17. A public repository has a `LICENSE` file, as `craft:readme` says, and
    the licence is the person's choice: until the person names one, the
    README says that the code has no licence yet, and the report asks the
    person for it.
18. An application keeps a `CHANGELOG.md`, and a library writes its notes in
    its GitHub releases. A new entry goes at the top, under its version and
    its date, with no `Unreleased` section, and sorts its bullets under
    `New Features`, `Bug Fixes` and `Improvements`.
