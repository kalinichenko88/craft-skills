package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/bookmark"
	"example.com/bookmarks/internal/title"
	"example.com/bookmarks/internal/title/mocks"
)

func Test_main(t *testing.T) {
	bin := buildMain(t)

	t.Run("--help exits with 0", func(t *testing.T) {
		out, err := mainCommand(t.Context(), t, bin, "--help").CombinedOutput()
		require.NoError(t, err, "the output: %s", out)
		assert.Contains(t, string(out), "--timeout.shutdown")
	})

	tests := []struct {
		name   string
		arg    string // the bad option, after good ones
		option string // the option that the error names
	}{
		{name: "an empty token", arg: "--token=", option: "--token"},
		{name: "an empty database path", arg: "--db=", option: "--db"},
		{name: "an address with no port", arg: "--address=127.0.0.1", option: "--address"},
		{name: "a proxy that is no address", arg: "--trusted-proxy=proxy", option: "--trusted-proxy"},
		{name: "a time limit of zero", arg: "--timeout.shutdown=0s", option: "--timeout.shutdown"},
		{name: "a time limit that is no time", arg: "--timeout.db=soon", option: "--timeout.db"},
		{name: "a header time limit not below the shutdown", arg: "--timeout.header=5s", option: "--timeout.header"},
		{name: "a title url with no key", arg: "--title.url=https://titles.example.com", option: "--title.key"},
		{name: "a title key with no url", arg: "--title.key=titlekey", option: "--title.url"},
		{name: "a title url that is not absolute", arg: "--title.url=titles.example.com", option: "--title.url"},
		{name: "a title time limit of zero", arg: "--title.timeout=0s", option: "--title.timeout"},
	}
	for _, tt := range tests {
		t.Run(tt.name+" exits with 2 and names the option", func(t *testing.T) {
			cmd := mainCommand(t.Context(), t, bin, tt.arg)
			out, err := cmd.CombinedOutput()
			exitErr, ok := errors.AsType[*exec.ExitError](err)
			require.True(t, ok, "the program must fail; its output: %s", out)
			assert.Equal(t, exitUsage, exitErr.ExitCode(), "the output: %s", out)
			assert.Contains(t, string(out), tt.option)
			assert.NoFileExists(t, filepath.Join(cmd.Dir, "bookmarks.db"), "the program stops before it opens the database")
		})
	}

	t.Run("serves on a free port until a cancel sends SIGINT, and exits with 0", func(t *testing.T) {
		titles := httptest.NewServer(http.NotFoundHandler()) // the API knows no page: the bookmark keeps no title
		defer titles.Close()
		ctx, cancel := context.WithCancel(t.Context())
		cmd := mainCommand(ctx, t, bin, "--debug", "--title.url="+titles.URL, "--title.key=titlekey")
		cmd.Cancel = func() error { return cmd.Process.Signal(os.Interrupt) }
		stdout, err := cmd.StdoutPipe()
		require.NoError(t, err)
		require.NoError(t, cmd.Start())
		addr, before := servedAddress(t, stdout)
		assert.Contains(t, before, "Token:", "the debug log shows the options")
		assert.NotContains(t, before, "secret", "the log hides the token")
		assert.NotContains(t, before, "titlekey", "the log hides the key of the title API")
		baseURL := "http://" + addr

		client := &http.Client{Timeout: 5 * time.Second}
		require.Eventually(t, func() bool {
			resp, getErr := client.Get(baseURL + "/ping")
			if getErr != nil {
				return false
			}
			return resp.Body.Close() == nil && resp.StatusCode == http.StatusOK
		}, 5*time.Second, 10*time.Millisecond, "the service answers /ping")

		body := strings.NewReader(`{"url": "https://example.com"}`)
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, baseURL+"/api/v1/bookmarks", body)
		require.NoError(t, err)
		req.SetBasicAuth("me", "secret")
		resp, err := client.Do(req)
		require.NoError(t, err)
		require.NoError(t, resp.Body.Close())
		require.Equal(t, http.StatusCreated, resp.StatusCode)

		resp, err = client.Get(baseURL + "/api/v1/bookmarks")
		require.NoError(t, err)
		var listed []bookmark.Link
		dec := json.NewDecoder(resp.Body)
		dec.DisallowUnknownFields()
		require.NoError(t, dec.Decode(&listed))
		require.NoError(t, resp.Body.Close())
		require.Len(t, listed, 1)
		assert.Equal(t, "https://example.com", listed[0].URL)

		cancel()
		require.ErrorIs(t, cmd.Wait(), context.Canceled, "Wait gives the end of the context, also after an exit with 0")
		assert.Equal(t, 0, cmd.ProcessState.ExitCode(), "SIGINT stops the service with exit code 0")
	})
}

func Test_run(t *testing.T) {
	busy, err := new(net.ListenConfig).Listen(t.Context(), "tcp", "127.0.0.1:0")
	require.NoError(t, err)
	defer func() { assert.NoError(t, busy.Close()) }()
	dir := t.TempDir()
	tests := []struct {
		name, address, db string
		err               string // the step that fails
	}{
		{name: "a database that cannot open is an error", address: "127.0.0.1:0",
			db: filepath.Join(dir, "missing", "bookmarks.db"), err: "open the database"},
		{name: "a busy address is an error", address: busy.Addr().String(), db: filepath.Join(dir, "bookmarks.db"), err: "listen on"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			require.ErrorContains(t, run(t.Context(), options{Address: tt.address, DB: tt.db, Token: "secret"}), tt.err)
		})
	}
}

func Test_watchShutdown(t *testing.T) {
	tests := []struct {
		name  string
		end   bool          // the context ends: the shutdown starts
		after time.Duration // the time from the start to the stop
		exits int
	}{
		{name: "a shutdown that hangs past the limit calls exit", end: true, after: time.Second + time.Nanosecond, exits: 1},
		{name: "a shutdown that ends in time does not", end: true, after: time.Second - time.Nanosecond},
		{name: "a stop with no shutdown does not", after: time.Hour},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				ctx, cancel := context.WithCancel(t.Context())
				defer cancel()
				exits := 0
				stop := watchShutdown(ctx, time.Second, func() { exits++ })
				if tt.end {
					cancel()
				}
				time.Sleep(tt.after) // the clock of the bubble moves at once
				stop()
				assert.Equal(t, tt.exits, exits, "the calls of exit")
			})
		})
	}
}

func Test_startWorker(t *testing.T) {
	tests := []struct {
		name string
		hang bool // the store does not return, as on a disk that hangs
		err  string
	}{
		{name: "the stop ends the worker and waits for it"},
		{name: "a worker that runs past the limit fails the stop", hang: true, err: "stop the title worker: it runs past 1s"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				release := make(chan struct{})
				st := &mocks.BookmarkStoreMock{UntitledFunc: func(context.Context) ([]bookmark.ID, error) {
					if tt.hang {
						<-release
					}
					return nil, nil
				}}
				stop := startWorker(t.Context(), title.New(st, title.Config{}), time.Second)
				err := stop()
				close(release) // synctest.Test waits for the worker to end
				if tt.err == "" {
					require.NoError(t, err)
					return
				}
				require.EqualError(t, err, tt.err)
			})
		})
	}
}

func Test_logPanic(t *testing.T) {
	assert.PanicsWithValue(t, "a bug", func() {
		defer logPanic()
		panic("a bug")
	}, "the panic goes on after the log")
}

// buildMain installs the program into a new temporary folder, and returns its path.
func buildMain(t *testing.T) string {
	t.Helper()
	dir := t.TempDir()
	install := exec.CommandContext(t.Context(), "go", "install", ".")
	install.Env = append(install.Environ(), "GOBIN="+dir)
	out, err := install.CombinedOutput()
	require.NoError(t, err, "go install: %s", out)
	return filepath.Join(dir, "bookmarks")
}

// mainCommand returns the command that runs the program bin in a new temporary folder, with good
// options, args after them, and an empty environment.
func mainCommand(ctx context.Context, t *testing.T, bin string, args ...string) *exec.Cmd {
	t.Helper()
	cmd := exec.CommandContext(ctx, bin, "--address=127.0.0.1:0", "--db=bookmarks.db", "--token=secret")
	cmd.Args = append(cmd.Args, args...)
	cmd.Dir = t.TempDir()
	cmd.Env = []string{} // the options of a test come from args alone
	return cmd
}

// servedAddress reads the log of the service up to the line that names the address it serves on,
// and returns the address and the lines before it.
func servedAddress(t *testing.T, r io.Reader) (addr, before string) {
	t.Helper()
	var seen []string
	lines := bufio.NewScanner(r)
	for lines.Scan() {
		if _, served, ok := strings.Cut(lines.Text(), "serve on "); ok {
			return served, strings.Join(seen, "\n")
		}
		seen = append(seen, lines.Text())
	}
	require.FailNow(t, "the log ends before the line of the address", "%v", lines.Err())
	return "", ""
}
