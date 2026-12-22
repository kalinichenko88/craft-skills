package title

import (
	"context"
	"errors"
	"fmt"
	"sync"
	"testing"
	"testing/synctest"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/bookmark"
	"example.com/bookmarks/internal/title/mocks"
)

func TestWorker_Run(t *testing.T) {
	tests := []struct {
		name     string
		untitled []bookmark.ID // the store lists them at the start
		listErr  error
		failed   bookmark.ID   // the API gives no title for it; 0 for none
		gone     bookmark.ID   // deleted before the worker gets to it; 0 for none
		unkept   bookmark.ID   // the store fails to keep its title; 0 for none
		titled   []bookmark.ID // the bookmarks whose title the worker sends to the store, in order
	}{
		{name: "titles the bookmarks with no title, then the queued one", untitled: []bookmark.ID{1, 2}, titled: []bookmark.ID{1, 2, 3}},
		{name: "a bookmark with no title from the API does not stop the rest", untitled: []bookmark.ID{1, 2}, failed: 1,
			titled: []bookmark.ID{2, 3}},
		{name: "a bookmark that is gone is passed over", untitled: []bookmark.ID{1, 2}, gone: 2, titled: []bookmark.ID{1, 3}},
		{name: "a title that the store fails to keep does not stop the rest", untitled: []bookmark.ID{1, 2}, unkept: 1,
			titled: []bookmark.ID{1, 2, 3}},
		{name: "a failed list still leaves the queue served", listErr: errors.New("disk I/O error"), titled: []bookmark.ID{3}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				st := &mocks.BookmarkStoreMock{
					UntitledFunc: func(context.Context) ([]bookmark.ID, error) { return tt.untitled, tt.listErr },
					GetFunc: func(_ context.Context, id bookmark.ID) (bookmark.Link, error) {
						if id == tt.gone {
							return bookmark.Link{}, bookmark.ErrNotFound
						}
						return bookmark.Link{ID: id, URL: pageURL(id)}, nil
					},
					SetTitleFunc: func(_ context.Context, id bookmark.ID, _ string) error {
						if id == tt.unkept {
							return errors.New("database is locked")
						}
						return nil
					},
				}
				w := New(st, Config{})
				w.titles = &mocks.FetcherMock{FetchFunc: func(_ context.Context, page string) (string, error) {
					if page == pageURL(tt.failed) {
						return "", errors.New("get the title: 404 Not Found")
					}
					return "Title of " + page, nil
				}}
				ctx, cancel := context.WithCancel(t.Context())
				var wg sync.WaitGroup
				wg.Go(func() { w.Run(ctx) })
				require.True(t, w.Queue(3))
				synctest.Wait() // the worker waits for the next id
				cancel()
				wg.Wait()

				titled := make([]bookmark.ID, 0, len(st.SetTitleCalls()))
				for _, call := range st.SetTitleCalls() {
					titled = append(titled, call.ID)
					assert.Equal(t, "Title of "+pageURL(call.ID), call.Title)
				}
				assert.Equal(t, tt.titled, titled)
			})
		})
	}

	t.Run("a cancel stops the bookmarks of the start", func(t *testing.T) {
		st := &mocks.BookmarkStoreMock{
			UntitledFunc: func(context.Context) ([]bookmark.ID, error) { return []bookmark.ID{1, 2}, nil },
		}
		ctx, cancel := context.WithCancel(t.Context())
		cancel()
		New(st, Config{}).Run(ctx) // returns, with no wait for the queue
		assert.Empty(t, st.GetCalls(), "the worker gets no bookmark after the cancel")
	})
}

func TestWorker_Queue(t *testing.T) {
	synctest.Test(t, func(t *testing.T) { // a send that blocks fails the test as a deadlock
		w := New(&mocks.BookmarkStoreMock{}, Config{})
		for id := range bookmark.ID(queueSize) {
			require.True(t, w.Queue(id))
		}
		assert.False(t, w.Queue(queueSize), "a full queue drops the id, with no wait")
	})
}

// pageURL returns https://example.com/<id>, the page of the bookmark with the id.
func pageURL(id bookmark.ID) string {
	return fmt.Sprintf("https://example.com/%d", id)
}
