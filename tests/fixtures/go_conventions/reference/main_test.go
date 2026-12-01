package main

import (
	"context"
	"encoding/json"
	"net"
	"net/http"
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
		ctx, cancel := context.WithCancel(t.Context())
		done := make(chan error, 1)
		go func() { done <- run(ctx, opts) }()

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
		require.ErrorContains(t, run(t.Context(), opts), "open the store")
	})
}

// freeAddress returns a local address that nothing listens on now.
func freeAddress(t *testing.T) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	require.NoError(t, err)
	defer ln.Close()
	return ln.Addr().String()
}
