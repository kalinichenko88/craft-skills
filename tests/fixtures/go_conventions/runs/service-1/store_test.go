package main

import (
	"context"
	"errors"
	"path/filepath"
	"testing"
	"time"
)

func newTestStore(t *testing.T) *Store {
	t.Helper()
	s, err := OpenStore(filepath.Join(t.TempDir(), "test.db"))
	if err != nil {
		t.Fatalf("OpenStore: %v", err)
	}
	t.Cleanup(func() { s.Close() })
	return s
}

func TestStoreAddGetListDelete(t *testing.T) {
	ctx := context.Background()
	s := newTestStore(t)
	fixed := time.Date(2026, 12, 2, 10, 30, 0, 123456789, time.UTC)
	s.now = func() time.Time { return fixed }

	list, err := s.List(ctx)
	if err != nil {
		t.Fatalf("List: %v", err)
	}
	if len(list) != 0 {
		t.Fatalf("List on empty store = %v, want empty", list)
	}

	a, err := s.Add(ctx, "https://go.dev", "Go")
	if err != nil {
		t.Fatalf("Add: %v", err)
	}
	want := Bookmark{ID: 1, URL: "https://go.dev", Title: "Go", AddedAt: fixed}
	if a != want {
		t.Fatalf("Add = %+v, want %+v", a, want)
	}
	if _, err := s.Add(ctx, "https://sqlite.org", "SQLite"); err != nil {
		t.Fatalf("Add: %v", err)
	}

	got, err := s.Get(ctx, a.ID)
	if err != nil {
		t.Fatalf("Get: %v", err)
	}
	if !got.AddedAt.Equal(fixed) || got.URL != a.URL || got.Title != a.Title {
		t.Fatalf("Get = %+v, want %+v", got, a)
	}

	list, err = s.List(ctx)
	if err != nil {
		t.Fatalf("List: %v", err)
	}
	if len(list) != 2 || list[0].ID != 1 || list[1].ID != 2 {
		t.Fatalf("List = %+v, want ids 1 and 2", list)
	}

	if err := s.Delete(ctx, a.ID); err != nil {
		t.Fatalf("Delete: %v", err)
	}
	if _, err := s.Get(ctx, a.ID); !errors.Is(err, ErrNotFound) {
		t.Fatalf("Get after Delete err = %v, want ErrNotFound", err)
	}
	if err := s.Delete(ctx, a.ID); !errors.Is(err, ErrNotFound) {
		t.Fatalf("second Delete err = %v, want ErrNotFound", err)
	}
}

func TestStorePersistsAcrossReopen(t *testing.T) {
	ctx := context.Background()
	path := filepath.Join(t.TempDir(), "test.db")

	s, err := OpenStore(path)
	if err != nil {
		t.Fatalf("OpenStore: %v", err)
	}
	added, err := s.Add(ctx, "https://go.dev", "Go")
	if err != nil {
		t.Fatalf("Add: %v", err)
	}
	s.Close()

	s, err = OpenStore(path)
	if err != nil {
		t.Fatalf("reopen: %v", err)
	}
	defer s.Close()
	got, err := s.Get(ctx, added.ID)
	if err != nil {
		t.Fatalf("Get after reopen: %v", err)
	}
	if got.URL != added.URL {
		t.Fatalf("Get after reopen = %+v, want %+v", got, added)
	}
}
