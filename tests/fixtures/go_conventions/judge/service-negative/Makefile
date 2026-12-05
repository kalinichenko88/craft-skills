GOLANGCI_LINT_VERSION := v2.15.0
# the folder that lint-install puts golangci-lint in; it must be first on PATH
GOLANGCI_LINT_DIR ?= $(shell go env GOPATH)/bin
# the name and the checksum of each Go file, to see what go generate changes
GO_SUMS = find . -name '*.go' -type f -exec cksum {} + | sort

.PHONY: check test lint-install

check:
	@[ "$$(golangci-lint version --short)" = "$(GOLANGCI_LINT_VERSION:v%=%)" ] || \
	  { echo "golangci-lint on PATH is not $(GOLANGCI_LINT_VERSION): run make lint-install, with $(GOLANGCI_LINT_DIR) first on PATH"; exit 1; }
	golangci-lint fmt --diff
	golangci-lint run --max-issues-per-linter=0 --max-same-issues=0
	$(MAKE) test
	@before=$$($(GO_SUMS)); go generate ./... || exit 1; \
	  [ "$$($(GO_SUMS))" = "$$before" ] || { echo "go generate changed files: commit what it writes"; exit 1; }

test:
	go test -race -count=1 -timeout=5m ./...

# the released binary, as the install docs of golangci-lint give it
lint-install:
	script=$$(curl -sSfL https://raw.githubusercontent.com/golangci/golangci-lint/$(GOLANGCI_LINT_VERSION)/install.sh) && \
	  printf '%s\n' "$$script" | sh -s -- -b $(GOLANGCI_LINT_DIR) $(GOLANGCI_LINT_VERSION)
