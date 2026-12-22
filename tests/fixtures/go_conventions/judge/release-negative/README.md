# bookmarks

[![build](https://github.com/example/bookmarks/actions/workflows/build.yml/badge.svg)](https://github.com/example/bookmarks/actions/workflows/build.yml)
[![coverage](https://coveralls.io/repos/github/example/bookmarks/badge.svg)](https://coveralls.io/github/example/bookmarks)

bookmarks keeps your bookmarks in one SQLite file and serves them as a JSON
API over HTTP.

## Features

- A list of bookmarks, each with its URL, its title and the time it was added.
- Reads for each client, and changes only with the token.
- One file of SQLite, which a backup copies as it is.

## Quick start

```sh
docker run --rm -p 8080:8080 -e TOKEN=secret -v bookmarks:/data ghcr.io/example/bookmarks:main
curl -u :secret -d '{"url": "https://example.com"}' http://127.0.0.1:8080/api/v1/bookmarks
curl http://127.0.0.1:8080/api/v1/bookmarks
```

## Install

- Homebrew: `brew install --cask example/tap/bookmarks`
- A deb or an rpm package, or an archive, from the GitHub release of each version.
- The image: `docker pull ghcr.io/example/bookmarks:<version>`
- From the source: `go install example.com/bookmarks@latest`

## Usage

```sh
bookmarks --token secret --db /var/lib/bookmarks/bookmarks.db --address 127.0.0.1:8080
```

| Request | What it does |
| --- | --- |
| `GET /api/v1/bookmarks` | the bookmarks, the oldest first |
| `GET /api/v1/bookmarks/{id}` | one bookmark |
| `POST /api/v1/bookmarks` | adds `{"url": "...", "title": "..."}`, with the token as the password of basic auth |
| `DELETE /api/v1/bookmarks/{id}` | deletes a bookmark, with the token |

## Configuration

Each option has an environment variable too, in brackets. `bookmarks --help`
prints:

```text
Usage:
  bookmarks [OPTIONS]

Application Options:
      --address=          host:port to listen on (default: 127.0.0.1:8080)
                          [$ADDRESS]
      --db=               path of the database file (default: bookmarks.db)
                          [$DB]
      --token=            password of basic auth to add and delete bookmarks
                          [$TOKEN]
      --trusted-proxy=    address or network of a trusted proxy
                          [$TRUSTED_PROXIES]
      --debug             write the debug lines to the log too [$DEBUG]
      --version           print the version and exit

time limits:
      --timeout.header=   time to read the headers of a request (default: 3s)
                          [$TIMEOUT_HEADER]
      --timeout.read=     time to read a whole request (default: 10s)
                          [$TIMEOUT_READ]
      --timeout.write=    time to write a reply (default: 10s) [$TIMEOUT_WRITE]
      --timeout.idle=     time a keep-alive connection waits for its next
                          request (default: 1m) [$TIMEOUT_IDLE]
      --timeout.shutdown= time the requests in progress get to end at a stop
                          (default: 5s) [$TIMEOUT_SHUTDOWN]
      --timeout.db=       time a write waits for the lock of the database file
                          (default: 5s) [$TIMEOUT_DB]

Help Options:
  -h, --help              Show this help message
```

## Development

`make check` runs the format, the lint, the tests with `-race` and the check of
`go generate`. `make build` writes the binary to `.bin/`, and `make version`
prints its version. `make lint-install` installs the pinned golangci-lint.

## License

MIT
