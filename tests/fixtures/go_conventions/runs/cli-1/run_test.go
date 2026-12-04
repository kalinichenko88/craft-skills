package main

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"slices"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

func writeFiles(t *testing.T, dir string, names ...string) {
	t.Helper()
	for _, n := range names {
		if err := os.WriteFile(filepath.Join(dir, n), nil, 0o644); err != nil {
			t.Fatal(err)
		}
	}
}

func TestMatchFiles(t *testing.T) {
	dir := t.TempDir()
	writeFiles(t, dir, "b.txt", "a.txt", "c.log")
	if err := os.Mkdir(filepath.Join(dir, "d.txt"), 0o755); err != nil {
		t.Fatal(err)
	}
	writeFiles(t, filepath.Join(dir, "d.txt"), "e.txt")

	got, err := MatchFiles(dir, "*.txt")
	if err != nil {
		t.Fatal(err)
	}
	want := []string{filepath.Join(dir, "a.txt"), filepath.Join(dir, "b.txt")}
	if !slices.Equal(got, want) {
		t.Errorf("got %v, want %v", got, want)
	}
}

func TestMatchFilesBadPattern(t *testing.T) {
	if _, err := MatchFiles(t.TempDir(), "["); err == nil {
		t.Error("got no error for a bad pattern")
	}
}

func TestMatchFilesMissingDir(t *testing.T) {
	if _, err := MatchFiles(filepath.Join(t.TempDir(), "none"), "*"); err == nil {
		t.Error("got no error for a missing folder")
	}
}

func TestRunAllLimitsConcurrency(t *testing.T) {
	for _, n := range []int{1, 3, 10} {
		files := make([]string, 20)
		for i := range files {
			files[i] = string(rune('a' + i))
		}
		var running, peak atomic.Int32
		results := RunAll(context.Background(), files, n, func(context.Context, string) error {
			cur := running.Add(1)
			for {
				p := peak.Load()
				if cur <= p || peak.CompareAndSwap(p, cur) {
					break
				}
			}
			time.Sleep(10 * time.Millisecond)
			running.Add(-1)
			return nil
		})
		if got := peak.Load(); got != int32(n) {
			t.Errorf("n=%d: peak concurrency %d", n, got)
		}
		for i, r := range results {
			if r.File != files[i] || r.Err != nil {
				t.Errorf("n=%d: result %d = %+v", n, i, r)
			}
		}
	}
}

func TestRunAllReportsEachFailure(t *testing.T) {
	boom := errors.New("boom")
	results := RunAll(context.Background(), []string{"ok1", "bad", "ok2"}, 2,
		func(_ context.Context, f string) error {
			if f == "bad" {
				return boom
			}
			return nil
		})
	if results[0].Err != nil || results[2].Err != nil || !errors.Is(results[1].Err, boom) {
		t.Errorf("got %+v", results)
	}
}

func TestRunAllStopsStartingAfterCancel(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	var mu sync.Mutex
	var started []string
	results := RunAll(ctx, []string{"a", "b", "c", "d"}, 1, func(ctx context.Context, f string) error {
		mu.Lock()
		started = append(started, f)
		mu.Unlock()
		cancel()
		<-ctx.Done()
		return ctx.Err()
	})
	if !slices.Equal(started, []string{"a"}) {
		t.Errorf("started %v, want only a", started)
	}
	for _, r := range results {
		if !errors.Is(r.Err, context.Canceled) {
			t.Errorf("%s: got %v, want context.Canceled", r.File, r.Err)
		}
	}
}
