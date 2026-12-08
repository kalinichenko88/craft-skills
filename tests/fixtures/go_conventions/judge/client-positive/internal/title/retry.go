package title

import (
	"context"
	"errors"
	"fmt"
	"time"

	"example.com/bookmarks/internal/retry"
)

// fetchRetries sets the requests for one title: five in all, with a wait from one second that
// doubles up to four.
var fetchRetries = retry.Policy{Action: "the request of a title", Tries: 5, Pause: time.Second, MaxPause: 4 * time.Second}

// retrier is a fetcher that asks next again after a *temporaryError.
type retrier struct {
	next fetcher // the fetcher that sends each request
}

// Fetch returns the title from next, and asks again after a *temporaryError, as fetchRetries sets.
func (r *retrier) Fetch(ctx context.Context, pageURL string) (string, error) {
	var title string
	err := retry.Do(ctx, fetchRetries, temporary, func() error {
		got, err := r.next.Fetch(ctx, pageURL)
		if err != nil {
			return fmt.Errorf("send the request: %w", err)
		}
		title = got
		return nil
	})
	if err != nil {
		return "", fmt.Errorf("ask for the title: %w", err)
	}
	return title, nil
}

// temporary reports whether err is a *temporaryError, which a later request can mend.
func temporary(err error) bool {
	_, ok := errors.AsType[*temporaryError](err)
	return ok
}
