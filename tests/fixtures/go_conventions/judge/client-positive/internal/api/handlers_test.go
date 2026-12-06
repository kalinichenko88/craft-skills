package api

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/api/mocks"
	"example.com/bookmarks/internal/bookmark"
)

const (
	savedJSON   = `{"id": 1, "url": "https://example.com", "title": "Example", "added": "2026-12-01T10:00:00Z"}`
	notFound    = `{"error": "no such bookmark"}`
	notNumber   = `{"error": "the id is not a number"}`
	unavailable = `{"error": "the bookmarks are not available now"}`
)

var saved = bookmark.Link{ID: 1, URL: "https://example.com", Title: "Example", Added: time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)}

func TestServer_handleList(t *testing.T) {
	tests := []struct {
		name      string
		bookmarks []bookmark.Link
		err       error
		code      int
		reply     string
	}{
		{name: "lists the bookmarks", bookmarks: []bookmark.Link{saved}, code: http.StatusOK, reply: "[" + savedJSON + "]"},
		{name: "no bookmarks is an empty list", code: http.StatusOK, reply: `[]`},
		{name: "a failed store gives 500 and hides its error", err: errors.New("disk I/O error"),
			code: http.StatusInternalServerError, reply: unavailable},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{ListFunc: func(context.Context) ([]bookmark.Link, error) { return tt.bookmarks, tt.err }}
			rec := httptest.NewRecorder()
			newTestServer(t, st).handleList(rec, httptest.NewRequest(http.MethodGet, "/api/v1/bookmarks", http.NoBody))
			assert.Equal(t, tt.code, rec.Code)
			assert.JSONEq(t, tt.reply, rec.Body.String())
		})
	}
}

func TestServer_handleGet(t *testing.T) {
	tests := []struct {
		name, id, reply string
		code            int
	}{
		{name: "gets a bookmark", id: "1", code: http.StatusOK, reply: savedJSON},
		{name: "an id with no bookmark is 404", id: "2", code: http.StatusNotFound, reply: notFound},
		{name: "an id with letters is 400", id: "one", code: http.StatusBadRequest, reply: notNumber},
		{name: "a failed store gives 500", id: "3", code: http.StatusInternalServerError, reply: unavailable},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{GetFunc: func(_ context.Context, id bookmark.ID) (bookmark.Link, error) {
				return saved, storeError(id)
			}}
			req := httptest.NewRequest(http.MethodGet, "/api/v1/bookmarks/"+tt.id, http.NoBody)
			req.SetPathValue("id", tt.id)
			rec := httptest.NewRecorder()
			newTestServer(t, st).handleGet(rec, req)
			assert.Equal(t, tt.code, rec.Code)
			assert.JSONEq(t, tt.reply, rec.Body.String())
		})
	}
}

func TestServer_handleAdd(t *testing.T) {
	bad := `{"error": "the body is not one bookmark in JSON"}`
	badURL := `{"error": "the url is not an absolute http or https url"}`
	tests := []struct {
		name, body string
		err        error // of the store
		code       int
		reply      string
		added      []bookmark.Link // what the store gets
	}{
		{name: "adds a bookmark", body: `{"url": "https://example.com", "title": "Example"}`, code: http.StatusCreated,
			reply: savedJSON, added: []bookmark.Link{{URL: "https://example.com", Title: "Example"}}},
		{name: "the title can be empty", body: `{"url": "https://example.com"}`, code: http.StatusCreated,
			reply: strings.Replace(savedJSON, "Example", "", 1), added: []bookmark.Link{{URL: "https://example.com"}}},
		{name: "a url with no scheme is 400", body: `{"url": "example.com"}`, code: http.StatusBadRequest, reply: badURL},
		{name: "a url with no host is 400", body: `{"url": "https://"}`, code: http.StatusBadRequest, reply: badURL},
		{name: "a url of another scheme is 400", body: `{"url": "ftp://example.com"}`, code: http.StatusBadRequest, reply: badURL},
		{name: "an unknown field is 400", body: `{"url": "https://example.com", "tag": "go"}`, code: http.StatusBadRequest, reply: bad},
		{name: "a second JSON value is 400", body: `{"url": "https://example.com"} {}`, code: http.StatusBadRequest, reply: bad},
		{name: "a body that is not JSON is 400", body: `url=https://example.com`, code: http.StatusBadRequest, reply: bad},
		{name: "a failed store gives 500", body: `{"url": "https://example.com"}`, err: errors.New("disk I/O error"),
			code: http.StatusInternalServerError, reply: unavailable, added: []bookmark.Link{{URL: "https://example.com"}}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{AddFunc: func(_ context.Context, b bookmark.Link) (bookmark.Link, error) {
				b.ID, b.Added = saved.ID, saved.Added
				return b, tt.err
			}}
			rec := httptest.NewRecorder()
			newTestServer(t, st).handleAdd(rec, httptest.NewRequest(http.MethodPost, "/api/v1/bookmarks", strings.NewReader(tt.body)))
			assert.Equal(t, tt.code, rec.Code)
			assert.JSONEq(t, tt.reply, rec.Body.String())
			require.Len(t, st.AddCalls(), len(tt.added), "the calls of the store")
			for i, b := range tt.added {
				assert.Equal(t, b, st.AddCalls()[i].B)
			}
		})
	}

	t.Run("a reply that does not reach the client leaves the bookmark kept", func(t *testing.T) {
		st := &mocks.BookmarkStoreMock{AddFunc: func(_ context.Context, b bookmark.Link) (bookmark.Link, error) { return b, nil }}
		rec := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodPost, "/api/v1/bookmarks", strings.NewReader(`{"url": "https://example.com"}`))
		newTestServer(t, st).handleAdd(&brokenWriter{ResponseWriter: rec}, req)
		assert.Equal(t, http.StatusCreated, rec.Code)
		assert.Len(t, st.AddCalls(), 1, "the store keeps the bookmark before the reply")
	})

	queued := []struct {
		name, body string
		full       bool // the queue drops each id
		queued     int  // the calls of Queue
	}{
		{name: "a bookmark with no title goes to the title queue", body: `{"url": "https://example.com"}`, queued: 1},
		{name: "a bookmark with a title does not", body: `{"url": "https://example.com", "title": "Example"}`},
		{name: "a full title queue leaves the bookmark kept", body: `{"url": "https://example.com"}`, full: true, queued: 1},
	}
	for _, tt := range queued {
		t.Run(tt.name, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{AddFunc: func(_ context.Context, b bookmark.Link) (bookmark.Link, error) {
				b.ID = saved.ID
				return b, nil
			}}
			titles := &mocks.TitleQueueMock{QueueFunc: func(bookmark.ID) bool {
				assert.Len(t, st.AddCalls(), 1, "the store keeps the bookmark before its id goes to the queue")
				return !tt.full
			}}
			srv, err := New(st, titles, Config{Token: "secret"})
			require.NoError(t, err)
			rec := httptest.NewRecorder()
			srv.handleAdd(rec, httptest.NewRequest(http.MethodPost, "/api/v1/bookmarks", strings.NewReader(tt.body)))
			assert.Equal(t, http.StatusCreated, rec.Code)
			require.Len(t, titles.QueueCalls(), tt.queued)
			for _, call := range titles.QueueCalls() {
				assert.Equal(t, saved.ID, call.ID)
			}
		})
	}
}

func TestServer_handleDelete(t *testing.T) {
	tests := []struct {
		name, id, reply string
		code            int
	}{
		{name: "deletes a bookmark", id: "1", code: http.StatusNoContent},
		{name: "an id with no bookmark is 404", id: "2", code: http.StatusNotFound, reply: notFound},
		{name: "an id with letters is 400", id: "one", code: http.StatusBadRequest, reply: notNumber},
		{name: "a failed store gives 500", id: "3", code: http.StatusInternalServerError, reply: unavailable},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			st := &mocks.BookmarkStoreMock{DeleteFunc: func(_ context.Context, id bookmark.ID) error { return storeError(id) }}
			req := httptest.NewRequest(http.MethodDelete, "/api/v1/bookmarks/"+tt.id, http.NoBody)
			req.SetPathValue("id", tt.id)
			rec := httptest.NewRecorder()
			newTestServer(t, st).handleDelete(rec, req)
			assert.Equal(t, tt.code, rec.Code)
			if tt.reply == "" {
				assert.Empty(t, rec.Body.String(), "a reply of 204 has no body")
				return
			}
			assert.JSONEq(t, tt.reply, rec.Body.String())
		})
	}
}

// storeError is the error of a store for an id: none for 1, not found for 2, and a failure else.
func storeError(id bookmark.ID) error {
	switch id {
	case 1:
		return nil
	case 2:
		return bookmark.ErrNotFound
	default:
		return errors.New("disk I/O error")
	}
}

// brokenWriter passes the status of a reply on, and fails each write of its body, as a lost
// connection does.
type brokenWriter struct {
	http.ResponseWriter
}

// Write fails, as a write to a lost connection does.
func (*brokenWriter) Write([]byte) (int, error) {
	return 0, errors.New("write: broken pipe")
}
