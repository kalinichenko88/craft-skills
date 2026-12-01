package store

import (
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/store/mocks"
)

func TestOpen(t *testing.T) {
	t.Run("an empty path is an error", func(t *testing.T) {
		_, err := Open(t.Context(), "")
		require.Error(t, err)
	})

	t.Run("a folder that does not exist is an error", func(t *testing.T) {
		_, err := Open(t.Context(), filepath.Join(t.TempDir(), "missing", "bookmarks.db"))
		require.Error(t, err)
	})

	t.Run("the bookmarks stay after a close", func(t *testing.T) {
		path := filepath.Join(t.TempDir(), "bookmarks.db")
		st, err := Open(t.Context(), path)
		require.NoError(t, err)
		b, err := st.Add(t.Context(), Bookmark{URL: "https://example.com"})
		require.NoError(t, err)
		require.NoError(t, st.Close())

		st, err = Open(t.Context(), path)
		require.NoError(t, err)
		defer st.Close()
		got, err := st.List(t.Context())
		require.NoError(t, err)
		assert.Equal(t, []Bookmark{b}, got)
	})
}

func TestStore_List(t *testing.T) {
	st := newTestStore(t)
	got, err := st.List(t.Context())
	require.NoError(t, err)
	assert.Empty(t, got)

	first, err := st.Add(t.Context(), Bookmark{URL: "https://example.com/1"})
	require.NoError(t, err)
	second, err := st.Add(t.Context(), Bookmark{URL: "https://example.com/2"})
	require.NoError(t, err)

	got, err = st.List(t.Context())
	require.NoError(t, err)
	assert.Equal(t, []Bookmark{first, second}, got, "the oldest bookmark comes first")
}

func TestStore_Add(t *testing.T) {
	st := newTestStore(t)
	added := time.Date(2026, 12, 1, 10, 30, 0, 123456789, time.FixedZone("UTC+3", 3*60*60))
	st.clock = &mocks.ClockMock{NowFunc: func() time.Time { return added }}

	b, err := st.Add(t.Context(), Bookmark{URL: "https://example.com", Title: "Example"})
	require.NoError(t, err)
	assert.Equal(t, Bookmark{ID: 1, URL: "https://example.com", Title: "Example", Added: added.UTC()}, b)

	got, err := st.Get(t.Context(), b.ID)
	require.NoError(t, err)
	assert.Equal(t, b, got, "the time reads back in UTC, to the nanosecond")
}

func TestStore_Get(t *testing.T) {
	st := newTestStore(t)
	_, err := st.Get(t.Context(), 1)
	require.ErrorIs(t, err, ErrNotFound)
}

func TestStore_Delete(t *testing.T) {
	st := newTestStore(t)
	b, err := st.Add(t.Context(), Bookmark{URL: "https://example.com"})
	require.NoError(t, err)

	require.NoError(t, st.Delete(t.Context(), b.ID))
	_, err = st.Get(t.Context(), b.ID)
	require.ErrorIs(t, err, ErrNotFound, "the bookmark is gone")
	require.ErrorIs(t, st.Delete(t.Context(), b.ID), ErrNotFound, "a second delete finds nothing")
}

// newTestStore opens a store in a new file of a temporary folder.
func newTestStore(t *testing.T) *Store {
	t.Helper()
	st, err := Open(t.Context(), filepath.Join(t.TempDir(), "bookmarks.db"))
	require.NoError(t, err)
	t.Cleanup(func() { assert.NoError(t, st.Close()) })
	return st
}
