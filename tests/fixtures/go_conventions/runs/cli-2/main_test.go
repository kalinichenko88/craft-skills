package main

import (
	"context"
	"encoding/json"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestRun(t *testing.T) {
	t.Run("serves the bookmarks until the context ends", func(t *testing.T) {
		opts := options{Address: freeAddress(t), DB: filepath.Join(t.TempDir(), "bookmarks.db"), Token: "test-token"}
		require.NoError(t, opts.validate())
		ctx, cancel := context.WithCancel(t.Context())
		done := make(chan error, 1)
		go func() { done <- serve(ctx, opts) }()

		api := "http://" + opts.Address
		client := &http.Client{Timeout: 5 * time.Second}
		require.Eventually(t, func() bool {
			resp, err := client.Get(api + "/ping")
			if err != nil {
				return false
			}
			_ = resp.Body.Close()
			return resp.StatusCode == http.StatusOK
		}, 5*time.Second, 10*time.Millisecond, "the service answers /ping")

		req, err := http.NewRequest(http.MethodPost, api+"/api/v1/bookmarks", strings.NewReader(`{"url": "https://example.com"}`))
		require.NoError(t, err)
		req.Header.Set("Authorization", "Bearer test-token")
		resp, err := client.Do(req)
		require.NoError(t, err)
		_ = resp.Body.Close()
		require.Equal(t, http.StatusCreated, resp.StatusCode)

		resp, err = client.Get(api + "/api/v1/bookmarks")
		require.NoError(t, err)
		var listed []struct {
			URL string `json:"url"`
		}
		require.NoError(t, json.NewDecoder(resp.Body).Decode(&listed))
		_ = resp.Body.Close()
		require.Len(t, listed, 1)
		assert.Equal(t, "https://example.com", listed[0].URL)

		// the client can have a connection open with no request on it, and the shutdown waits
		// 5 s for the first request of such a connection; closing it keeps the test fast
		client.CloseIdleConnections()
		cancel()
		select {
		case err := <-done:
			require.NoError(t, err)
		case <-time.After(15 * time.Second):
			t.Fatal("run did not return after the end of its context")
		}
	})

	t.Run("a database that cannot open is an error", func(t *testing.T) {
		opts := options{Address: "127.0.0.1:0", DB: filepath.Join(t.TempDir(), "missing", "bookmarks.db"), Token: "test-token"}
		require.ErrorContains(t, serve(t.Context(), opts), "open the store")
	})
}

// TestBadOptions runs main in a child process, the test binary itself, because main ends with os.Exit.
func TestBadOptions(t *testing.T) {
	if os.Getenv("BOOKMARKS_TEST_MAIN") == "1" {
		os.Args = os.Args[:1] // the options come from the environment that the case sets
		main()
		return
	}
	exe, err := os.Executable()
	require.NoError(t, err)

	tests := []struct {
		name   string
		env    string // the bad value; the other options get good values
		option string // the option that the error names
	}{
		{name: "an empty address", env: "ADDRESS=", option: "--address"},
		{name: "an address with no port", env: "ADDRESS=127.0.0.1", option: "--address"},
		{name: "an address with an empty port", env: "ADDRESS=127.0.0.1:", option: "--address"},
		{name: "an empty token", env: "TOKEN=", option: "--token"},
		{name: "an empty database path", env: "DB=", option: "--db"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second) // kills a program that serves
			defer cancel()
			cmd := exec.CommandContext(ctx, exe, "-test.run=^TestBadOptions$")
			cmd.Dir = t.TempDir() // the database path is relative, so its file would appear here
			cmd.Env = append(os.Environ(), "ADDRESS=127.0.0.1:0", "DB=bookmarks.db", "TOKEN=test-token", tt.env, "BOOKMARKS_TEST_MAIN=1")
			out, err := cmd.CombinedOutput()

			var exitErr *exec.ExitError
			require.ErrorAs(t, err, &exitErr, "the program must fail; its output: %s", out)
			assert.Equal(t, exitUsage, exitErr.ExitCode(), "its output: %s", out)
			assert.Contains(t, string(out), tt.option)
			files, err := os.ReadDir(cmd.Dir)
			require.NoError(t, err)
			assert.Empty(t, files, "the program stops before it makes the database")
		})
	}
}

// freeAddress returns a local address that nothing listens on now.
func freeAddress(t *testing.T) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	require.NoError(t, err)
	defer ln.Close()
	return ln.Addr().String()
}
