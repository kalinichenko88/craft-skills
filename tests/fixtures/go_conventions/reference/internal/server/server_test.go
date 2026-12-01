package server

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/server/mocks"
	"example.com/bookmarks/internal/store"
)

func TestNew(t *testing.T) {
	_, err := New(nil, Config{Token: "secret"})
	require.Error(t, err, "a server needs a store")
	_, err = New(&mocks.BookmarkStoreMock{}, Config{})
	require.Error(t, err, "a server needs a token")
}

func TestServer_Run(t *testing.T) {
	t.Run("a busy address is an error", func(t *testing.T) {
		ln, err := net.Listen("tcp", "127.0.0.1:0")
		require.NoError(t, err)
		defer ln.Close()
		srv := newTestServer(t, &mocks.BookmarkStoreMock{})
		srv.cfg.Address = ln.Addr().String()
		require.ErrorContains(t, srv.Run(t.Context()), "listen on")
	})

	t.Run("the end of the context stops the server", func(t *testing.T) {
		srv := newTestServer(t, &mocks.BookmarkStoreMock{})
		srv.cfg.Address = "127.0.0.1:0"
		ctx, cancel := context.WithCancel(t.Context())
		cancel()
		require.NoError(t, srv.Run(ctx))
	})
}

func TestServer_handleList(t *testing.T) {
	saved := store.Bookmark{ID: 1, URL: "https://example.com", Title: "Example", Added: time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)}
	tests := []struct {
		name      string
		bookmarks []store.Bookmark
		err       error
		code      int
		answer    string
	}{
		{name: "lists the bookmarks", bookmarks: []store.Bookmark{saved}, code: http.StatusOK,
			answer: `[{"id": 1, "url": "https://example.com", "title": "Example", "added": "2026-12-01T10:00:00Z"}]`},
		{name: "no bookmarks is an empty list", code: http.StatusOK, answer: `[]`},
		{name: "a failed store gives 500 and hides its error", err: errors.New("disk I/O error"),
			code: http.StatusInternalServerError, answer: `{"error": "internal error"}`},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			srv := newTestServer(t, &mocks.BookmarkStoreMock{
				ListFunc: func(context.Context) ([]store.Bookmark, error) { return tt.bookmarks, tt.err },
			})
			rec := serve(srv, httptest.NewRequest(http.MethodGet, "/api/v1/bookmarks", http.NoBody))
			assert.Equal(t, tt.code, rec.Code)
			assert.JSONEq(t, tt.answer, rec.Body.String())
		})
	}
}

func TestServer_handleAdd(t *testing.T) {
	added := time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)
	st := &mocks.BookmarkStoreMock{
		AddFunc: func(_ context.Context, b store.Bookmark) (store.Bookmark, error) {
			b.ID, b.Added = 7, added
			return b, nil
		},
	}
	srv := newTestServer(t, st)

	tests := []struct {
		name  string
		body  string
		token string
		code  int
	}{
		{name: "adds a bookmark", body: `{"url": "https://example.com", "title": "Example"}`, token: "secret", code: http.StatusCreated},
		{name: "the title can be empty", body: `{"url": "https://example.com"}`, token: "secret", code: http.StatusCreated},
		{name: "no token is unauthorized", body: `{"url": "https://example.com"}`, code: http.StatusUnauthorized},
		{name: "a wrong token is unauthorized", body: `{"url": "https://example.com"}`, token: "guess", code: http.StatusUnauthorized},
		{name: "a url with no scheme is a bad request", body: `{"url": "example.com"}`, token: "secret", code: http.StatusBadRequest},
		{name: "a url with no host is a bad request", body: `{"url": "https://"}`, token: "secret", code: http.StatusBadRequest},
		{name: "a url of another scheme is a bad request", body: `{"url": "ftp://example.com"}`, token: "secret", code: http.StatusBadRequest},
		{name: "an unknown field is a bad request", body: `{"url": "https://example.com", "tag": "go"}`,
			token: "secret", code: http.StatusBadRequest},
		{name: "a body that is not JSON is a bad request", body: `url=https://example.com`, token: "secret", code: http.StatusBadRequest},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(http.MethodPost, "/api/v1/bookmarks", strings.NewReader(tt.body))
			if tt.token != "" {
				req.Header.Set("Authorization", "Bearer "+tt.token)
			}
			rec := serve(srv, req)
			assert.Equal(t, tt.code, rec.Code)
		})
	}

	require.Len(t, st.AddCalls(), 2, "only the requests with the token and a good body reach the store")
	assert.Equal(t, store.Bookmark{URL: "https://example.com", Title: "Example"}, st.AddCalls()[0].B)
}

func TestServer_handleGet(t *testing.T) {
	saved := store.Bookmark{ID: 1, URL: "https://example.com", Title: "Example", Added: time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)}
	srv := newTestServer(t, &mocks.BookmarkStoreMock{
		GetFunc: func(_ context.Context, id int64) (store.Bookmark, error) {
			if id != saved.ID {
				return store.Bookmark{}, store.ErrNotFound
			}
			return saved, nil
		},
	})

	tests := []struct {
		name   string
		id     string
		code   int
		answer string
	}{
		{name: "gets a bookmark", id: "1", code: http.StatusOK,
			answer: `{"id": 1, "url": "https://example.com", "title": "Example", "added": "2026-12-01T10:00:00Z"}`},
		{name: "an id with no bookmark is not found", id: "2", code: http.StatusNotFound, answer: `{"error": "no such bookmark"}`},
		{name: "an id with letters is a bad request", id: "one", code: http.StatusBadRequest,
			answer: `{"error": "the id is not a number"}`},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			rec := serve(srv, httptest.NewRequest(http.MethodGet, "/api/v1/bookmarks/"+tt.id, http.NoBody))
			assert.Equal(t, tt.code, rec.Code)
			assert.JSONEq(t, tt.answer, rec.Body.String())
		})
	}
}

func TestServer_handleDelete(t *testing.T) {
	srv := newTestServer(t, &mocks.BookmarkStoreMock{
		DeleteFunc: func(_ context.Context, id int64) error {
			if id != 1 {
				return store.ErrNotFound
			}
			return nil
		},
	})

	tests := []struct {
		name  string
		id    string
		token string
		code  int
	}{
		{name: "deletes a bookmark", id: "1", token: "secret", code: http.StatusNoContent},
		{name: "an id with no bookmark is not found", id: "2", token: "secret", code: http.StatusNotFound},
		{name: "an id with letters is a bad request", id: "one", token: "secret", code: http.StatusBadRequest},
		{name: "no token is unauthorized", id: "1", code: http.StatusUnauthorized},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(http.MethodDelete, "/api/v1/bookmarks/"+tt.id, http.NoBody)
			if tt.token != "" {
				req.Header.Set("Authorization", "Bearer "+tt.token)
			}
			rec := serve(srv, req)
			assert.Equal(t, tt.code, rec.Code)
		})
	}
}

// newTestServer makes a server over st, with the token "secret".
func newTestServer(t *testing.T, st bookmarkStore) *Server {
	t.Helper()
	srv, err := New(st, Config{Token: "secret"})
	require.NoError(t, err)
	return srv
}

// serve sends req through the routes and the middleware of srv, and records the answer.
func serve(srv *Server, req *http.Request) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	srv.routes().ServeHTTP(rec, req)
	return rec
}
