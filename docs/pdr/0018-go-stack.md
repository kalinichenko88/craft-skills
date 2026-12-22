# 0018 The Go skill sets one stack: go-flags, lgr, routegroup, rest, tollbooth, sqlx, errgroup, testify, moq and GoReleaser

- Status: accepted
- Level: feature
- Date: 2026-12-02

## Updates

- 2026-12-22 #522: Decision. Was: "`github.com/stretchr/testify` and `github.com/matryer/moq` for tests."
- 2026-12-07 #522: Decision. Was: "`github.com/jmoiron/sqlx` for SQL, `github.com/stretchr/testify` and `github.com/matryer/moq` for tests."
- 2026-12-06 #522: Decision. Was: "`github.com/go-pkgz/rest` for middleware, `github.com/stretchr/testify` and `github.com/matryer/moq` for tests."

## Decision

We will give `craft:go-conventions` one stack of libraries:
`github.com/jessevdk/go-flags` for settings, `github.com/go-pkgz/lgr`
(v0.12.4 or later) for logs, `github.com/go-pkgz/routegroup` for routes,
`github.com/go-pkgz/rest` for middleware, `github.com/didip/tollbooth/v8`
for the rate limit of a server, `github.com/jmoiron/sqlx` for SQL,
`golang.org/x/sync/errgroup` for the limit of parallel work,
`github.com/stretchr/testify` and `github.com/matryer/moq` for tests, and
GoReleaser v2 for the release of a program. The skill names no library for
retries while `github.com/go-pkgz/repeater` has no licence file.

## Rests on

- lgr over `log/slog` is an exception to "Use the platform before reaching
  past it". `log/slog` was checked. Four reasons, from #522 *Libraries*:
  the code calls the standard `log.Printf` with the level in the text; lgr
  masks secrets; a library takes the one-method interface `Logf`; lgr
  bridges to slog both ways.
- The standard `flag` has no environment variables and no config file.
  go-flags gives both from one struct tag.
- The licence of each library of the stack was read (#522).
- The last release of go-flags is v1.6.1 of 2024-06-15, with 55 open issues
  on 2026-12-01. The decision accepts that risk, and *Revisit when* names
  the signs of it.
- The licence API of repeater gives 404 (2026-12-01).
- sqlx keeps the SQL plain and the driver of `database/sql`, and scans rows
  into structs with `db` tags. Its licence is MIT, and its last release is
  v1.4.0 of 2024-04-23. The person chose it on 2026-12-06, in the list of
  pull request 3 of #522.
- tollbooth keeps a token bucket for each client address, with an expiry of
  the counts. Its licence is MIT, and its last tag is v8.2.5 of 2026-12-03.
  With a text that named no library for the rate limit, 10 of 10 runs of
  `service` wrote a limiter of their own; the person chose tollbooth on
  2026-12-06.
- errgroup is a package of `golang.org/x/sync`, a module of the Go project
  outside the standard library. A group sets a limit with `SetLimit`, and
  its `Wait` returns the first error of its functions. The licence of the
  module is BSD-3-Clause, and its last tag is v0.25.0 of 2026-10-15. The
  person made `parallel-limit` a choice on 2026-12-07, in the list of pull
  request 4 of #522: the `SetLimit` of errgroup, or a buffered channel as a
  semaphore.
- GoReleaser builds a Go program for each system from one config, and
  publishes the GitHub release with its archives, the deb and rpm packages
  of nfpm and a Homebrew cask. Its licence is MIT, and its last release is
  v2.20.6 of 2026-12-10. On the base of 2026-12-22, 8 of 10 runs of
  `release` wrote no config of a release tool, and 2 wrote a GoReleaser
  config with no package and no cask. The person made `goreleaser` a choice
  on 2026-12-22, in the list of pull request 5 of #522.

## Revisit when

A Go release that a library of the stack does not build with; a licence file
in repeater; a security advisory against a library of the stack with no
fixed release in 30 days.

## Options considered

- `log/slog` alone: no lgr. It keeps the platform, but the code that calls
  `log.Printf` has no level, no masking of secrets and no `Logf` for a
  library.
- cobra and viper: a larger stack for settings. go-flags gives the flag, the
  environment variable, the default and the help text from one tag.
- The standard `flag`: it has no environment variables and no config file.
- `database/sql` alone for SQL: each column of a row is scanned by hand.
- A rate limit of each program's own, on `sync` or `golang.org/x/time/rate`:
  code that a library already has, with no expiry of the counts unless the
  program writes one.
- A release workflow of the program's own, with `go build` for each system
  and `gh release`: no deb or rpm package and no cask unless the workflow
  writes each one.
- chi: a router with its own types. routegroup groups routes and mounts them
  over the standard `http.ServeMux`.

## Links

#522, `docs/superpowers/specs/2026-12-01-go-conventions-design.md`, the pull
request of #522
