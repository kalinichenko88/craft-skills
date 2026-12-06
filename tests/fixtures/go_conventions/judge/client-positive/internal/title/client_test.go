package title

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestClient_Fetch(t *testing.T) {
	const page = "https://example.com/a?b=c&d=e"
	tests := []struct {
		name      string
		status    int
		payload   string // the file of testdata/ that the API answers
		title     string
		err       string // in the error; empty for none
		temporary bool   // the error is worth a retry
	}{
		{name: "gives the title", status: http.StatusOK, payload: "title.json", title: "Example Domain"},
		{name: "an unknown field is an error", status: http.StatusOK, payload: "unknown_field.json", err: "decode the title"},
		{name: "a 503 is worth a retry", status: http.StatusServiceUnavailable, payload: "unavailable.json",
			err: "503 Service Unavailable", temporary: true},
		{name: "a 429 is worth a retry", status: http.StatusTooManyRequests, payload: "rate_limited.json",
			err: "429 Too Many Requests", temporary: true},
		{name: "a 401 is not", status: http.StatusUnauthorized, payload: "unauthorized.json", err: "401 Unauthorized"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			payload, err := os.ReadFile(filepath.Join("testdata", tt.payload))
			require.NoError(t, err)
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				assert.Equal(t, "/v1/title", r.URL.Path)
				assert.Equal(t, page, r.URL.Query().Get("url"))
				assert.Equal(t, "Bearer key", r.Header.Get("Authorization"))
				w.WriteHeader(tt.status)
				_, writeErr := w.Write(payload)
				assert.NoError(t, writeErr)
			}))
			defer srv.Close()

			title, err := newClient(Config{BaseURL: srv.URL, Key: "key"}).Fetch(t.Context(), page)
			if tt.err == "" {
				require.NoError(t, err)
				assert.Equal(t, tt.title, title)
				return
			}
			require.ErrorContains(t, err, tt.err)
			_, temporary := errors.AsType[*temporaryError](err)
			assert.Equal(t, tt.temporary, temporary, "the error is worth a retry")
		})
	}

	t.Run("a base url that does not parse is an error", func(t *testing.T) {
		_, err := newClient(Config{BaseURL: "://titles.example.com", Key: "key"}).Fetch(t.Context(), page)
		require.ErrorContains(t, err, "make the request for "+page)
	})

	t.Run("an error of the network is worth a retry", func(t *testing.T) {
		srv := httptest.NewServer(http.NotFoundHandler())
		srv.Close() // nothing listens on its address now
		_, err := newClient(Config{BaseURL: srv.URL, Key: "key"}).Fetch(t.Context(), page)
		_, temporary := errors.AsType[*temporaryError](err)
		assert.True(t, temporary, "the error: %v", err)
	})

	t.Run("a zero time limit takes its default", func(t *testing.T) {
		assert.Equal(t, 10*time.Second, newClient(Config{}).httpClient.Timeout)
	})
}
