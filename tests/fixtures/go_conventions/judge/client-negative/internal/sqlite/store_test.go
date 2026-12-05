package sqlite

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/bookmark"
	"example.com/bookmarks/internal/sqlite/mocks"
)

func TestNew(t *testing.T) {
	t.Run("makes the file with mode 0600", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "bookmarks.db")
		newTestStore(t, path)
		info, err := os.Stat(path)
		require.NoError(t, err)
		assert.Equal(t, os.FileMode(0o600), info.Mode().Perm())
	})

	t.Run("a folder that does not exist is an error", func(t *testing.T) {
		_, err := New(t.Context(), filepath.Join(t.TempDir(), "missing", "bookmarks.db"), time.Second)
		require.ErrorIs(t, err, os.ErrNotExist)
	})

	t.Run("a file that is not a database is an error", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "bookmarks.db")
		require.NoError(t, os.WriteFile(path, []byte("bookmarks, as text and not as SQLite"), 0o600))
		_, err := New(t.Context(), path, time.Second)
		require.ErrorContains(t, err, "make the table in "+path)
	})

	t.Run("the bookmarks stay after a close", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "bookmarks.db")
		st, err := New(t.Context(), path, time.Second)
		require.NoError(t, err)
		b, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com"})
		require.NoError(t, err)
		require.NoError(t, st.Close())

		got, err := newTestStore(t, path).List(t.Context())
		require.NoError(t, err)
		assert.Equal(t, []bookmark.Link{b}, got)
	})
}

func TestStore_List(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	got, err := st.List(t.Context())
	require.NoError(t, err)
	assert.Equal(t, []bookmark.Link{}, got, "no bookmarks is an empty list, not nil")

	first, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com/1"})
	require.NoError(t, err)
	second, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com/2"})
	require.NoError(t, err)
	got, err = st.List(t.Context())
	require.NoError(t, err)
	assert.Equal(t, []bookmark.Link{first, second}, got, "the oldest bookmark comes first")

	_, err = closedStore(t).List(t.Context())
	require.ErrorContains(t, err, "select the bookmarks")
}

func TestStore_Add(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	added := time.Date(2026, 12, 1, 10, 30, 0, 123456789, time.FixedZone("UTC+3", 3*60*60))
	st.clock = &mocks.ClockMock{NowFunc: func() time.Time { return added }}

	b, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com", Title: "Example"})
	require.NoError(t, err)
	assert.Equal(t, bookmark.Link{ID: 1, URL: "https://example.com", Title: "Example", Added: added.UTC()}, b)
	got, err := st.Get(t.Context(), b.ID)
	require.NoError(t, err)
	assert.Equal(t, b, got, "the time reads back in UTC, to the nanosecond")

	_, err = st.Add(t.Context(), bookmark.Link{URL: "ftp://example.com"})
	require.ErrorContains(t, err, "CHECK constraint failed", "the table takes only http and https urls")

	_, err = closedStore(t).Add(t.Context(), bookmark.Link{URL: "https://example.com"})
	require.ErrorContains(t, err, "insert the bookmark of https://example.com")
}

func TestStore_Get(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	_, err := st.Get(t.Context(), 1)
	require.ErrorIs(t, err, bookmark.ErrNotFound)

	_, err = closedStore(t).Get(t.Context(), 1)
	require.ErrorContains(t, err, "select bookmark 1")
}

func TestStore_Delete(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	b, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com"})
	require.NoError(t, err)

	require.NoError(t, st.Delete(t.Context(), b.ID))
	_, err = st.Get(t.Context(), b.ID)
	require.ErrorIs(t, err, bookmark.ErrNotFound, "the bookmark is gone")
	require.ErrorIs(t, st.Delete(t.Context(), b.ID), bookmark.ErrNotFound, "a second delete finds nothing")

	require.ErrorContains(t, closedStore(t).Delete(t.Context(), b.ID), "delete bookmark 1")
}

func TestStore_Untitled(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	untitled, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com/1"})
	require.NoError(t, err)
	_, err = st.Add(t.Context(), bookmark.Link{URL: "https://example.com/2", Title: "Two"})
	require.NoError(t, err)

	ids, err := st.Untitled(t.Context())
	require.NoError(t, err)
	assert.Equal(t, []bookmark.ID{untitled.ID}, ids)

	_, err = closedStore(t).Untitled(t.Context())
	require.ErrorContains(t, err, "select the bookmarks with no title")
}

func TestStore_SetTitle(t *testing.T) {
	st := newTestStore(t, filepath.Join(t.TempDir(), "bookmarks.db"))
	b, err := st.Add(t.Context(), bookmark.Link{URL: "https://example.com"})
	require.NoError(t, err)

	require.NoError(t, st.SetTitle(t.Context(), b.ID, "Example Domain"))
	got, err := st.Get(t.Context(), b.ID)
	require.NoError(t, err)
	assert.Equal(t, "Example Domain", got.Title)
	ids, err := st.Untitled(t.Context())
	require.NoError(t, err)
	assert.Empty(t, ids, "a bookmark with a title is not listed")

	require.NoError(t, st.SetTitle(t.Context(), b.ID+1, "Gone"), "a bookmark that is gone gives no error")
	require.ErrorContains(t, closedStore(t).SetTitle(t.Context(), 1, "Example"), "set the title of bookmark 1")
}

func TestStore_retry(t *testing.T) {
	locked := lockedError(t)
	other := errors.New("disk I/O error")
	tests := []struct {
		name  string
		errs  []error // the error of each run of the write, and nil after them
		runs  int
		pause time.Duration // the pauses in all
		err   error
	}{
		{name: "a write that ends well runs once", runs: 1},
		{name: "a locked write runs again after a pause that doubles", errs: []error{locked, locked}, runs: 3, pause: 300 * time.Millisecond},
		{name: "a write that stays locked stops after three runs", errs: []error{locked, locked, locked}, runs: 3,
			pause: 300 * time.Millisecond, err: locked},
		{name: "a write with another error runs once", errs: []error{other}, runs: 1, err: other},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				var st Store
				runs := 0
				start := time.Now()
				err := st.retry(t.Context(), func() error {
					runs++
					if runs > len(tt.errs) {
						return nil
					}
					return tt.errs[runs-1]
				})
				assert.Equal(t, tt.err, err)
				assert.Equal(t, tt.runs, runs, "the runs of the write")
				assert.Equal(t, tt.pause, time.Since(start), "a pause comes before each run again")
			})
		})
	}

	t.Run("the end of the context stops the pause", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			var st Store
			ctx, cancel := context.WithCancel(t.Context())
			err := st.retry(ctx, func() error {
				cancel()
				return locked
			})
			require.ErrorIs(t, err, context.Canceled)
			assert.ErrorContains(t, err, "wait to retry the locked database")
		})
	})
}

// newTestStore opens a store at path, and closes it at the end of the test.
func newTestStore(t *testing.T, path string) *Store {
	t.Helper()
	st, err := New(t.Context(), path, time.Second)
	require.NoError(t, err)
	t.Cleanup(func() { assert.NoError(t, st.Close()) })
	return st
}

// closedStore returns a store whose database is closed, so that each call of it fails.
func closedStore(t *testing.T) *Store {
	t.Helper()
	st, err := New(t.Context(), filepath.Join(t.TempDir(), "bookmarks.db"), time.Second)
	require.NoError(t, err)
	require.NoError(t, st.Close())
	return st
}

// lockedError returns the error of a write to a database whose write lock another connection holds.
func lockedError(t *testing.T) error {
	t.Helper()
	path := filepath.Join(t.TempDir(), "bookmarks.db")
	st, err := New(t.Context(), path, time.Millisecond)
	require.NoError(t, err)
	defer func() { assert.NoError(t, st.Close()) }()
	// a second store on the file, as another process opens it
	other, err := New(t.Context(), path, time.Millisecond)
	require.NoError(t, err)
	defer func() { assert.NoError(t, other.Close()) }()
	tx, err := other.db.BeginTxx(t.Context(), nil)
	require.NoError(t, err)
	defer func() { assert.NoError(t, tx.Rollback()) }()
	_, err = tx.ExecContext(t.Context(), "DELETE FROM bookmarks") // a write holds the lock to the end of tx
	require.NoError(t, err)

	_, err = st.db.ExecContext(t.Context(), "INSERT INTO bookmarks (url, title, added) VALUES ('https://example.com', '', 0)")
	require.Error(t, err)
	require.True(t, st.locked(err), "the store runs the write again on this error: %v", err)
	return fmt.Errorf("insert into the locked database: %w", err)
}
