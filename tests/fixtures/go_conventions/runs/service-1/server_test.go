package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func newTestServer(t *testing.T) *httptest.Server {
	t.Helper()
	srv := httptest.NewServer(NewHandler(newTestStore(t)))
	t.Cleanup(srv.Close)
	return srv
}

func do(t *testing.T, method, url, body string) *http.Response {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatalf("NewRequest: %v", err)
	}
	if body != "" {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("%s %s: %v", method, url, err)
	}
	t.Cleanup(func() { resp.Body.Close() })
	return resp
}

func decode[T any](t *testing.T, resp *http.Response) T {
	t.Helper()
	var v T
	if err := json.NewDecoder(resp.Body).Decode(&v); err != nil {
		t.Fatalf("decode body: %v", err)
	}
	return v
}

func wantStatus(t *testing.T, resp *http.Response, status int) {
	t.Helper()
	if resp.StatusCode != status {
		t.Fatalf("%s %s status = %d, want %d",
			resp.Request.Method, resp.Request.URL.Path, resp.StatusCode, status)
	}
}

func TestBookmarkLifecycle(t *testing.T) {
	srv := newTestServer(t)

	resp := do(t, http.MethodGet, srv.URL+"/bookmarks", "")
	wantStatus(t, resp, http.StatusOK)
	if got := decode[[]Bookmark](t, resp); len(got) != 0 {
		t.Fatalf("initial list = %v, want []", got)
	}

	before := time.Now()
	resp = do(t, http.MethodPost, srv.URL+"/bookmarks",
		`{"url":"https://go.dev","title":"The Go Programming Language"}`)
	wantStatus(t, resp, http.StatusCreated)
	if ct := resp.Header.Get("Content-Type"); ct != "application/json" {
		t.Errorf("Content-Type = %q, want application/json", ct)
	}
	if loc := resp.Header.Get("Location"); loc != "/bookmarks/1" {
		t.Errorf("Location = %q, want /bookmarks/1", loc)
	}
	created := decode[Bookmark](t, resp)
	if created.ID != 1 || created.URL != "https://go.dev" ||
		created.Title != "The Go Programming Language" {
		t.Fatalf("created = %+v", created)
	}
	if created.AddedAt.Before(before.Add(-time.Second)) || created.AddedAt.After(time.Now().Add(time.Second)) {
		t.Fatalf("added_at = %v, want about now", created.AddedAt)
	}

	resp = do(t, http.MethodGet, srv.URL+"/bookmarks/1", "")
	wantStatus(t, resp, http.StatusOK)
	if got := decode[Bookmark](t, resp); !got.AddedAt.Equal(created.AddedAt) || got.URL != created.URL {
		t.Fatalf("get = %+v, want %+v", got, created)
	}

	resp = do(t, http.MethodGet, srv.URL+"/bookmarks", "")
	wantStatus(t, resp, http.StatusOK)
	if got := decode[[]Bookmark](t, resp); len(got) != 1 || got[0].ID != 1 {
		t.Fatalf("list = %+v, want one bookmark with id 1", got)
	}

	resp = do(t, http.MethodDelete, srv.URL+"/bookmarks/1", "")
	wantStatus(t, resp, http.StatusNoContent)

	resp = do(t, http.MethodGet, srv.URL+"/bookmarks/1", "")
	wantStatus(t, resp, http.StatusNotFound)
	if got := decode[map[string]string](t, resp); got["error"] == "" {
		t.Fatalf("404 body = %v, want an error message", got)
	}

	resp = do(t, http.MethodDelete, srv.URL+"/bookmarks/1", "")
	wantStatus(t, resp, http.StatusNotFound)
}

func TestAddRejectsBadInput(t *testing.T) {
	srv := newTestServer(t)
	cases := map[string]string{
		"not JSON":        `not json`,
		"empty body":      ``,
		"missing url":     `{"title":"x"}`,
		"blank url":       `{"url":"   ","title":"x"}`,
		"relative url":    `{"url":"/path","title":"x"}`,
		"other scheme":    `{"url":"ftp://example.com","title":"x"}`,
		"javascript url":  `{"url":"javascript:alert(1)","title":"x"}`,
		"unknown field":   `{"url":"https://go.dev","name":"x"}`,
		"wrong type":      `{"url":42}`,
		"trailing object": `{"url":"https://go.dev"}{"url":"https://go.dev"}`,
	}
	for name, body := range cases {
		t.Run(name, func(t *testing.T) {
			resp := do(t, http.MethodPost, srv.URL+"/bookmarks", body)
			wantStatus(t, resp, http.StatusBadRequest)
			if got := decode[map[string]string](t, resp); got["error"] == "" {
				t.Fatalf("body = %v, want an error message", got)
			}
		})
	}

	resp := do(t, http.MethodGet, srv.URL+"/bookmarks", "")
	if got := decode[[]Bookmark](t, resp); len(got) != 0 {
		t.Fatalf("list after bad input = %v, want []", got)
	}
}

func TestBadID(t *testing.T) {
	srv := newTestServer(t)
	for _, id := range []string{"abc", "0", "-1", "1.5", "99999999999999999999"} {
		for _, method := range []string{http.MethodGet, http.MethodDelete} {
			resp := do(t, method, srv.URL+"/bookmarks/"+id, "")
			wantStatus(t, resp, http.StatusBadRequest)
		}
	}
}

func TestMethodNotAllowed(t *testing.T) {
	srv := newTestServer(t)
	resp := do(t, http.MethodPut, srv.URL+"/bookmarks/1", `{}`)
	wantStatus(t, resp, http.StatusMethodNotAllowed)
}

func TestLoadConfig(t *testing.T) {
	env := func(m map[string]string) func(string) string {
		return func(k string) string { return m[k] }
	}

	cfg, err := loadConfig(nil, env(nil))
	if err != nil {
		t.Fatal(err)
	}
	if cfg != (Config{Addr: ":8080", DBPath: "bookmarks.db"}) {
		t.Errorf("defaults = %+v", cfg)
	}

	cfg, err = loadConfig(nil, env(map[string]string{
		"BOOKMARKS_ADDR": "127.0.0.1:9000", "BOOKMARKS_DB": "/tmp/b.db",
	}))
	if err != nil {
		t.Fatal(err)
	}
	if cfg != (Config{Addr: "127.0.0.1:9000", DBPath: "/tmp/b.db"}) {
		t.Errorf("from env = %+v", cfg)
	}

	cfg, err = loadConfig([]string{"-addr", ":7000", "-db", "x.db"},
		env(map[string]string{"BOOKMARKS_ADDR": ":9000"}))
	if err != nil {
		t.Fatal(err)
	}
	if cfg != (Config{Addr: ":7000", DBPath: "x.db"}) {
		t.Errorf("flags over env = %+v", cfg)
	}

	if _, err := loadConfig([]string{"-nope"}, env(nil)); err == nil {
		t.Error("unknown flag: want an error")
	}
}
