package title

import (
	"context"
	"errors"
	"fmt"
	"log"
	"time"
)

const (
	attempts  = 5               // requests for one title, the first one too
	baseDelay = time.Second     // the wait after the first failed request
	maxDelay  = 4 * time.Second // the longest wait: each wait doubles the one before, up to it
)

// retrier is a fetcher that asks next again after a *temporaryError.
type retrier struct {
	next fetcher // the fetcher that sends each request
}

// Fetch returns the title from next. After a *temporaryError it waits and asks again, up to attempts
// requests in all, with a wait that starts at baseDelay and doubles up to maxDelay. The wait ends
// early when ctx ends, and Fetch then fails with the cause of the end.
func (r *retrier) Fetch(ctx context.Context, pageURL string) (string, error) {
	delay := baseDelay // each call starts from the base, so the delay resets once a call ends
	for try := 1; ; try++ {
		title, err := r.next.Fetch(ctx, pageURL)
		if err == nil {
			return title, nil
		}
		if _, temporary := errors.AsType[*temporaryError](err); !temporary || try == attempts {
			return "", fmt.Errorf("send request %d of %d: %w", try, attempts, err)
		}
		log.Printf("[WARN] %v: try %d of %d in %v", err, try+1, attempts, delay)
		select {
		case <-ctx.Done():
			return "", fmt.Errorf("wait to retry %s: %w", pageURL, errors.Join(err, context.Cause(ctx)))
		case <-time.After(delay): // the wait is over: ask again
		}
		delay = min(2*delay, maxDelay)
	}
}
