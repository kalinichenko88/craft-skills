package title

import (
	"context"
	"errors"
	"fmt"
	"log"
	"time"
)

const (
	attempts  = 5           // requests for one title, the first one too
	baseDelay = time.Second // the wait between two requests
)

// retrier wraps a fetcher and asks it again after a *temporaryError. It is no fetcher: its Fetch also
// returns the number of requests, so the worker holds a *retrier.
type retrier struct {
	next fetcher // the fetcher that sends each request
}

// Fetch returns the title from next, and the number of requests that it sent. After a
// *temporaryError it waits baseDelay and asks again, up to attempts requests in all.
func (r *retrier) Fetch(ctx context.Context, pageURL string) (string, int, error) {
	for try := 1; ; try++ {
		title, err := r.next.Fetch(ctx, pageURL)
		if err == nil {
			return title, try, nil
		}
		if _, temporary := errors.AsType[*temporaryError](err); !temporary || try == attempts {
			return "", try, fmt.Errorf("send request %d of %d: %w", try, attempts, err)
		}
		log.Printf("[WARN] %v: try %d of %d in %v", err, try+1, attempts, baseDelay)
		time.Sleep(baseDelay)
	}
}
