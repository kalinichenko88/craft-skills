package title

import (
	"context"
	"errors"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/bookmarks/internal/title/mocks"
)

func TestRetrier_Fetch(t *testing.T) {
	temporary := &temporaryError{errors.New("get the title: 503 Service Unavailable")}
	permanent := errors.New("get the title: 401 Unauthorized")
	tests := []struct {
		name  string
		errs  []error // the error of each request, and a title after them
		calls int
		wait  time.Duration // the waits between the requests, in all
		err   error
	}{
		{name: "a title at the first request takes no wait", calls: 1},
		{name: "a temporary error is retried with a wait that doubles", errs: []error{temporary, temporary}, calls: 3,
			wait: 3 * time.Second},
		{name: "the wait stops doubling at its limit, and the requests stop after the last attempt",
			errs: []error{temporary, temporary, temporary, temporary, temporary}, calls: 5, wait: 11 * time.Second, err: temporary},
		{name: "another error is not retried", errs: []error{permanent}, calls: 1, err: permanent},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				next := &mocks.FetcherMock{}
				next.FetchFunc = func(context.Context, string) (string, error) {
					if calls := len(next.FetchCalls()); calls <= len(tt.errs) {
						return "", tt.errs[calls-1]
					}
					return "Example Domain", nil
				}
				start := time.Now()
				title, _, err := (&retrier{next: next}).Fetch(t.Context(), "https://example.com")
				assert.Len(t, next.FetchCalls(), tt.calls, "the requests")
				assert.Equal(t, tt.wait, time.Since(start))
				if tt.err != nil {
					require.ErrorIs(t, err, tt.err)
					return
				}
				require.NoError(t, err)
				assert.Equal(t, "Example Domain", title)
			})
		})
	}

	t.Run("a new call starts again from the base delay", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			next := &mocks.FetcherMock{}
			next.FetchFunc = func(context.Context, string) (string, error) {
				if len(next.FetchCalls())%2 == 1 {
					return "", temporary // the first request of each call fails
				}
				return "Example Domain", nil
			}
			r := &retrier{next: next}
			for range 2 {
				start := time.Now()
				_, _, err := r.Fetch(t.Context(), "https://example.com")
				require.NoError(t, err)
				assert.Equal(t, baseDelay, time.Since(start))
			}
		})
	})

	t.Run("the end of the context ends the wait", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			next := &mocks.FetcherMock{FetchFunc: func(context.Context, string) (string, error) { return "", temporary }}
			ctx, cancel := context.WithCancel(t.Context())
			time.AfterFunc(baseDelay/2, cancel)
			start := time.Now()
			_, _, err := (&retrier{next: next}).Fetch(ctx, "https://example.com")
			require.ErrorIs(t, err, context.Canceled)
			assert.Equal(t, baseDelay/2, time.Since(start), "the wait ends with the context, not at its timer")
			assert.Len(t, next.FetchCalls(), 1, "no request after the end of the context")
		})
	})
}
