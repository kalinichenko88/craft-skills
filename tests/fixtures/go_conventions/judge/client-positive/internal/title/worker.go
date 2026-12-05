// Package title gives each bookmark with no title the title of its page, from the title API, in
// the background.
package title

import (
	"context"
	"fmt"
	"log"

	"example.com/bookmarks/internal/bookmark"
)

const queueSize = 100 // ids that wait for Run; Queue drops the next one

//go:generate go tool moq -out mocks/bookmark_store.go -pkg mocks -skip-ensure . bookmarkStore:BookmarkStoreMock
//go:generate go tool moq -out mocks/fetcher.go -pkg mocks -skip-ensure . fetcher:FetcherMock

// bookmarkStore keeps the bookmarks, and the titles that the worker gets for them.
type bookmarkStore interface {
	Untitled(ctx context.Context) ([]bookmark.ID, error)
	Get(ctx context.Context, id bookmark.ID) (bookmark.Link, error)
	SetTitle(ctx context.Context, id bookmark.ID, title string) error
}

// fetcher gets the title of the page at pageURL.
type fetcher interface {
	Fetch(ctx context.Context, pageURL string) (string, error)
}

// Worker sets the title of each bookmark that has none. Queue is safe for concurrent use, and Run
// runs once.
type Worker struct {
	bookmarks bookmarkStore    // where the bookmarks and their titles are
	titles    fetcher          // the title API, behind retries
	ids       chan bookmark.ID // the ids that Queue hands to Run
}

// New returns a Worker that keeps the titles in st, and gets them from the title API of cfg.
func New(st bookmarkStore, cfg Config) *Worker {
	return &Worker{
		bookmarks: st,
		titles:    &retrier{next: newClient(cfg)},
		ids:       make(chan bookmark.ID, queueSize),
	}
}

// Run sets the title of each bookmark that has none at the start, and then of each bookmark that
// Queue hands it, until ctx ends. A bookmark whose title it cannot get gives a warning, and stays
// with no title until the next start.
func (w *Worker) Run(ctx context.Context) {
	ids, err := w.bookmarks.Untitled(ctx)
	if err != nil {
		log.Printf("[WARN] %v", err)
	}
	for _, id := range ids {
		if ctx.Err() != nil {
			return
		}
		if err = w.fill(ctx, id); err != nil {
			log.Printf("[WARN] %v", err)
		}
	}
	for {
		select {
		case <-ctx.Done():
			return
		case id := <-w.ids:
			if err = w.fill(ctx, id); err != nil {
				log.Printf("[WARN] %v", err)
			}
		}
	}
}

// Queue hands the id of a bookmark to Run with no wait, and returns false when the queue is full
// and drops the id.
func (w *Worker) Queue(id bookmark.ID) bool {
	select {
	case w.ids <- id:
		return true
	default:
		return false
	}
}

// fill gets the title of the page of the bookmark with the id, and keeps it as its title.
func (w *Worker) fill(ctx context.Context, id bookmark.ID) error {
	b, err := w.bookmarks.Get(ctx, id)
	if err != nil {
		return fmt.Errorf("get bookmark %d: %w", id, err)
	}
	title, err := w.titles.Fetch(ctx, b.URL)
	if err != nil {
		return fmt.Errorf("fetch the title of bookmark %d: %w", id, err)
	}
	if err = w.bookmarks.SetTitle(ctx, id, title); err != nil {
		return fmt.Errorf("keep the title of bookmark %d: %w", id, err)
	}
	return nil
}
